extends Node

enum NetMode { LOCAL, HOST, CLIENT }
enum TransportMode { NONE, ENET, WEBRTC } # WEBRTC = Transporte Web (Room Relay WSS)

const DEFAULT_PORT: int = 7777
const MAX_CLIENTS: int = 5 # Host (peer 1) + até 5 clientes remotos = 6 jogadores máx.
const DEFAULT_SIGNALING_URL: String = "wss://magnata-do-pampa-signaling.onrender.com"
const SIGNALING_CONNECT_TIMEOUT_SEC: float = 55.0
const PREWARM_TIMEOUT_SEC: float = 45.0
const PREWARM_TTL_MSEC: int = 600000
const PING_INTERVAL_SEC: float = 5.0

signal network_status_changed(mode: int, status_text: String, connected_peers: Array[Dictionary])
signal web_room_code_changed(room_code: String)
signal lobby_synced(lobby_data: Dictionary)
signal peer_joined_room(peer_id: int, peer_name: String)
signal peer_left_room(peer_id: int, peer_name: String)
signal peer_rejoined(peer_id: int, peer_name: String)
signal connection_failed_error(message: String)
signal host_disconnected(reason: String)
signal ping_updated(rtt_ms: int)
signal prewarm_status_changed(state: String, detail: String)
signal reaction_received(peer_id: int, reaction_id: String)
signal tactical_ping_received(sender_player_id: int, tile_idx: int, ping_type: String)

signal client_action_received(sender_peer_id: int, session_id: int, action_name: String, params: Dictionary)
signal client_lobby_pref_received(sender_peer_id: int, pawn_idx: int, color_idx: int, player_name: String)
signal remote_match_started(session_id: int, snapshot: Dictionary)
signal remote_state_received(session_id: int, snapshot: Dictionary)
signal remote_event_received(session_id: int, event_type: String, payload: Dictionary)

var net_mode: NetMode = NetMode.LOCAL
var transport_mode: TransportMode = TransportMode.NONE
var local_player_name: String = "Jogador 1"
var current_port: int = DEFAULT_PORT
var current_address: String = "127.0.0.1"
var current_signaling_url: String = DEFAULT_SIGNALING_URL
var current_room_code: String = ""
var active_session_id: int = 0
var last_rtt_ms: int = -1
var last_tactical_ping_targets: Array[int] = []
var _tactical_ping_dispatches: Array[Dictionary] = []

var _enet_peer: ENetMultiplayerPeer = null

var _ws: WebSocketPeer = null
var _ws_opened: bool = false
var _ws_connect_elapsed: float = 0.0
var _ws_pending_role: String = "" # "host" | "client" | "reconnect"
var _ws_pending_room_code: String = ""
var _ws_relay_mode: bool = false
var _ws_local_peer_id: int = 1
var _ws_data_connected: bool = false
var _ping_elapsed: float = 0.0

var _reconnect_token: String = ""
var _last_reconnect_room: String = ""
var _last_reconnect_url: String = ""
var _last_reconnect_name: String = ""

var _room_peers: Dictionary[int, Dictionary] = {}
var _peer_order: Array[int] = []
var _spectator_peers: Dictionary[int, bool] = {}
var _signals_connected: bool = false
var _prewarm_in_flight: bool = false
var _last_prewarm_url: String = ""
var _last_prewarm_ok_msec: int = 0

func _ready() -> void:
	_connect_multiplayer_signals()

func _exit_tree() -> void:
	disconnect_network("")

func _process(delta: float) -> void:
	if _ws != null:
		_poll_signaling_socket(delta)
	elif transport_mode == TransportMode.ENET and is_client() and _enet_peer != null:
		_ping_elapsed += delta
		if _ping_elapsed >= PING_INTERVAL_SEC:
			_ping_elapsed = 0.0
			var peer_obj: ENetPacketPeer = _enet_peer.get_peer(1)
			if peer_obj != null:
				last_rtt_ms = roundi(peer_obj.get_statistic(ENetPacketPeer.PEER_ROUND_TRIP_TIME))
				ping_updated.emit(last_rtt_ms)

func _connect_multiplayer_signals() -> void:
	if _signals_connected or multiplayer == null:
		return
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected_to_server)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)
	_signals_connected = true

# --- Consultas de Estado e Transporte ---

func is_online() -> bool:
	return net_mode != NetMode.LOCAL and (_enet_peer != null or _ws != null)

func is_host() -> bool:
	return net_mode == NetMode.HOST and (_enet_peer != null or _ws != null)

func is_client() -> bool:
	return net_mode == NetMode.CLIENT and (_enet_peer != null or _ws != null)

func is_webrtc() -> bool:
	return transport_mode == TransportMode.WEBRTC

func is_enet() -> bool:
	return transport_mode == TransportMode.ENET

func get_transport_label() -> String:
	match transport_mode:
		TransportMode.WEBRTC:
			return "WEB WSS"
		TransportMode.ENET:
			return "LAN P2P"
		_:
			return "LOCAL"

func get_room_code() -> String:
	return current_room_code

func get_lan_endpoint_label() -> String:
	if transport_mode != TransportMode.ENET:
		return ""
	return "%s:%d" % [current_address, current_port]

func is_session_established() -> bool:
	if net_mode == NetMode.LOCAL:
		return false
	if transport_mode == TransportMode.ENET:
		if net_mode == NetMode.HOST:
			return _enet_peer != null
		return _enet_peer != null and _enet_peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED
	if transport_mode == TransportMode.WEBRTC:
		if net_mode == NetMode.HOST:
			return current_room_code != ""
		return _ws_data_connected and _ws_local_peer_id >= 2
	return false

func get_local_peer_id() -> int:
	if not is_online():
		return 1
	if transport_mode == TransportMode.WEBRTC:
		return _ws_local_peer_id
	if multiplayer == null or not multiplayer.has_multiplayer_peer():
		return 1
	return multiplayer.get_unique_id()

func get_connected_peers_list() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for pid: int in _peer_order:
		if _room_peers.has(pid):
			var pd: Dictionary = (_room_peers[pid] as Dictionary).duplicate(true)
			pd["is_spectator"] = bool(_spectator_peers.get(pid, false))
			result.append(pd)
	return result

func set_peer_spectator(peer_id: int, is_spectator: bool) -> void:
	if peer_id <= 0:
		return
	if is_spectator:
		_spectator_peers[peer_id] = true
	else:
		_spectator_peers.erase(peer_id)
	if _room_peers.has(peer_id):
		(_room_peers[peer_id] as Dictionary)["is_spectator"] = is_spectator

func is_peer_spectator(peer_id: int) -> bool:
	return bool(_spectator_peers.get(peer_id, false))

func get_spectator_peer_ids() -> Array[int]:
	var ids: Array[int] = []
	for pid: int in _spectator_peers.keys():
		if bool(_spectator_peers.get(pid, false)):
			ids.append(pid)
	ids.sort()
	return ids

func get_local_ip_hint() -> String:
	var addrs: PackedStringArray = IP.get_local_addresses()
	for addr: String in addrs:
		if addr.begins_with("192.168."):
			return addr
	for addr: String in addrs:
		if addr.begins_with("10."):
			return addr
	for addr: String in addrs:
		if addr.begins_with("172."):
			var parts: PackedStringArray = addr.split(".")
			if parts.size() == 4 and parts[1].is_valid_int():
				var second: int = int(parts[1])
				if second >= 16 and second <= 31:
					return addr
	return "127.0.0.1"

func lock_room(locked: bool) -> void:
	if not is_host():
		return
	if transport_mode == TransportMode.WEBRTC and _ws != null and _ws.get_ready_state() == WebSocketPeer.STATE_OPEN:
		_send_ws_json({
			"type": "lock_room",
			"locked": locked
		})
	elif transport_mode == TransportMode.ENET and _enet_peer != null:
		_enet_peer.refuse_new_connections = locked

func can_reconnect_web_room() -> bool:
	return _reconnect_token != "" and _last_reconnect_room != "" and _last_reconnect_url != ""

func clear_reconnect_credentials() -> void:
	_reconnect_token = ""
	_last_reconnect_room = ""
	_last_reconnect_url = ""
	_last_reconnect_name = ""

# --- Transporte 1: P2P LAN / Desktop via ENet ---

func host_room(port: int, host_name: String) -> Error:
	if OS.has_feature("web"):
		var web_err_msg: String = "ENet (UDP) não está disponível no navegador. Use a aba Servidor Web (Online)."
		connection_failed_error.emit(web_err_msg)
		return ERR_UNAVAILABLE

	disconnect_network("")
	var safe_port: int = clampi(port, 1024, 65535)
	var clean_name: String = host_name.strip_edges()
	if clean_name == "":
		clean_name = "Anfitrião"

	var server_peer: ENetMultiplayerPeer = ENetMultiplayerPeer.new()
	var err: Error = server_peer.create_server(safe_port, MAX_CLIENTS)
	if err != OK:
		connection_failed_error.emit("Não foi possível abrir a porta %d (código %d)." % [safe_port, int(err)])
		return err

	_enet_peer = server_peer
	multiplayer.multiplayer_peer = _enet_peer
	net_mode = NetMode.HOST
	transport_mode = TransportMode.ENET
	current_port = safe_port
	current_address = get_local_ip_hint()
	current_room_code = ""
	local_player_name = clean_name
	active_session_id = _next_session_id()
	last_rtt_ms = -1

	_room_peers.clear()
	_peer_order.clear()
	_room_peers[1] = {
		"peer_id": 1,
		"name": clean_name,
		"is_host": true,
		"status": "connected"
	}
	_peer_order.append(1)

	web_room_code_changed.emit("")
	var status_msg: String = "LAN ENet • Hospedando na porta %d (IP local: %s) • 1/6 estanceiro conectado" % [safe_port, current_address]
	network_status_changed.emit(int(net_mode), status_msg, get_connected_peers_list())
	return OK

func join_room(address: String, port: int, client_name: String) -> Error:
	if OS.has_feature("web"):
		var web_err_msg: String = "ENet (UDP) não está disponível no navegador. Use a aba Servidor Web (Online)."
		connection_failed_error.emit(web_err_msg)
		return ERR_UNAVAILABLE

	disconnect_network("")
	var clean_addr: String = address.strip_edges()
	if clean_addr == "":
		clean_addr = "127.0.0.1"
	var safe_port: int = clampi(port, 1024, 65535)
	var clean_name: String = client_name.strip_edges()
	if clean_name == "":
		clean_name = "Estanceiro"

	var client_peer: ENetMultiplayerPeer = ENetMultiplayerPeer.new()
	var err: Error = client_peer.create_client(clean_addr, safe_port)
	if err != OK:
		connection_failed_error.emit("Erro ao conectar em %s:%d (código %d)." % [clean_addr, safe_port, int(err)])
		return err

	_enet_peer = client_peer
	multiplayer.multiplayer_peer = _enet_peer
	net_mode = NetMode.CLIENT
	transport_mode = TransportMode.ENET
	current_address = clean_addr
	current_port = safe_port
	current_room_code = ""
	local_player_name = clean_name
	active_session_id = 0
	last_rtt_ms = -1
	_ping_elapsed = 0.0
	_room_peers.clear()
	_peer_order.clear()

	web_room_code_changed.emit("")
	network_status_changed.emit(int(net_mode), "LAN ENet • Conectando a %s:%d..." % [clean_addr, safe_port], get_connected_peers_list())
	return OK

# --- Transporte 2: Multiplayer Web via Relay WSS (Topologia Estrela: 1 Host + até 5 Clientes) ---

func host_web_room(signaling_url: String, host_name: String, _turn_cfg: Dictionary = {}) -> Error:
	disconnect_network("")
	clear_reconnect_credentials()

	var clean_ws_url: String = _normalize_signaling_url(signaling_url)
	var clean_name: String = host_name.strip_edges()
	if clean_name == "":
		clean_name = "Anfitrião"

	if not _is_valid_ws_url(clean_ws_url):
		connection_failed_error.emit("URL do servidor inválida. Use ws:// ou wss:// (ex.: %s)." % DEFAULT_SIGNALING_URL)
		return ERR_INVALID_PARAMETER

	var ws: WebSocketPeer = WebSocketPeer.new()
	ws.inbound_buffer_size = 1048576
	ws.outbound_buffer_size = 1048576
	ws.max_queued_packets = 2048
	var ws_err: Error = ws.connect_to_url(clean_ws_url)
	if ws_err != OK:
		connection_failed_error.emit("Servidor Web inacessível (%s). Verifique a conexão ou use Modo Local / LAN ENet." % clean_ws_url)
		return ws_err

	_ws = ws
	_ws_opened = false
	_ws_connect_elapsed = 0.0
	_ws_pending_role = "host"
	_ws_pending_room_code = ""
	_ws_relay_mode = true
	_ws_local_peer_id = 1
	_ws_data_connected = true
	_ping_elapsed = 0.0
	last_rtt_ms = -1

	net_mode = NetMode.HOST
	transport_mode = TransportMode.WEBRTC
	current_signaling_url = clean_ws_url
	current_room_code = ""
	local_player_name = clean_name
	active_session_id = _next_session_id()

	_room_peers.clear()
	_peer_order.clear()
	_room_peers[1] = {
		"peer_id": 1,
		"name": clean_name,
		"is_host": true,
		"status": "connected"
	}
	_peer_order.append(1)

	web_room_code_changed.emit("")
	network_status_changed.emit(int(net_mode), "Servidor Web • Acordando servidor %s (pode levar até ~45s no primeiro acesso)..." % clean_ws_url, get_connected_peers_list())
	return OK

func join_web_room(signaling_url: String, room_code: String, client_name: String, _turn_cfg: Dictionary = {}) -> Error:
	disconnect_network("")
	clear_reconnect_credentials()

	var clean_ws_url: String = _normalize_signaling_url(signaling_url)
	var clean_code: String = _sanitize_room_code(room_code)
	var clean_name: String = client_name.strip_edges()
	if clean_name == "":
		clean_name = "Estanceiro"

	if clean_code.length() < 4:
		connection_failed_error.emit("Informe um Código de Sala válido (mínimo 4 caracteres).")
		return ERR_INVALID_PARAMETER

	if not _is_valid_ws_url(clean_ws_url):
		connection_failed_error.emit("URL do servidor inválida. Use ws:// ou wss:// (ex.: %s)." % DEFAULT_SIGNALING_URL)
		return ERR_INVALID_PARAMETER

	var ws: WebSocketPeer = WebSocketPeer.new()
	ws.inbound_buffer_size = 1048576
	ws.outbound_buffer_size = 1048576
	ws.max_queued_packets = 2048
	var ws_err: Error = ws.connect_to_url(clean_ws_url)
	if ws_err != OK:
		connection_failed_error.emit("Servidor Web inacessível (%s). Verifique a conexão ou use Modo Local / LAN ENet." % clean_ws_url)
		return ws_err

	_ws = ws
	_ws_opened = false
	_ws_connect_elapsed = 0.0
	_ws_pending_role = "client"
	_ws_pending_room_code = clean_code
	_ws_relay_mode = true
	_ws_local_peer_id = 0
	_ws_data_connected = false
	_ping_elapsed = 0.0
	last_rtt_ms = -1

	net_mode = NetMode.CLIENT
	transport_mode = TransportMode.WEBRTC
	current_signaling_url = clean_ws_url
	current_room_code = clean_code
	local_player_name = clean_name
	active_session_id = 0
	_room_peers.clear()
	_peer_order.clear()

	web_room_code_changed.emit(clean_code)
	network_status_changed.emit(int(net_mode), "Servidor Web • Entrando na sala %s..." % clean_code, get_connected_peers_list())
	return OK

func try_reconnect_web_room() -> Error:
	if not can_reconnect_web_room():
		return ERR_UNAVAILABLE
	var saved_token: String = _reconnect_token
	var saved_room: String = _last_reconnect_room
	var saved_url: String = _last_reconnect_url
	var saved_name: String = _last_reconnect_name if _last_reconnect_name != "" else local_player_name

	disconnect_network("")
	_reconnect_token = saved_token
	_last_reconnect_room = saved_room
	_last_reconnect_url = saved_url
	_last_reconnect_name = saved_name

	var ws: WebSocketPeer = WebSocketPeer.new()
	ws.inbound_buffer_size = 1048576
	ws.outbound_buffer_size = 1048576
	ws.max_queued_packets = 2048
	var ws_err: Error = ws.connect_to_url(saved_url)
	if ws_err != OK:
		return ws_err

	_ws = ws
	_ws_opened = false
	_ws_connect_elapsed = 0.0
	_ws_pending_role = "reconnect"
	_ws_pending_room_code = saved_room
	_ws_relay_mode = true
	_ws_local_peer_id = 0
	_ws_data_connected = false
	_ping_elapsed = 0.0

	net_mode = NetMode.CLIENT
	transport_mode = TransportMode.WEBRTC
	current_signaling_url = saved_url
	current_room_code = saved_room
	local_player_name = saved_name

	network_status_changed.emit(int(net_mode), "Reconectando à sala %s..." % saved_room, get_connected_peers_list())
	return OK

func _sanitize_room_code(raw_code: String) -> String:
	var upper: String = raw_code.strip_edges().to_upper()
	var out: String = ""
	for i: int in range(upper.length()):
		var ch: String = upper.substr(i, 1)
		if (ch >= "A" and ch <= "Z") or (ch >= "0" and ch <= "9"):
			out += ch
	return out.substr(0, 6)

func _normalize_signaling_url(raw_url: String) -> String:
	var s: String = raw_url.strip_edges()
	while s.ends_with("/"):
		s = s.substr(0, s.length() - 1)
	if s.begins_with("https://"):
		s = "wss://" + s.substr(8)
	elif s.begins_with("http://"):
		s = "ws://" + s.substr(7)
	if s == "":
		return DEFAULT_SIGNALING_URL
	return s

func prewarm_signaling_server(raw_url: String = "") -> void:
	if DisplayServer.get_name() == "headless":
		return
	var ws_url: String = _normalize_signaling_url(raw_url)
	if not _is_valid_ws_url(ws_url):
		return
	var health_url: String = ""
	if ws_url.begins_with("wss://"):
		health_url = "https://" + ws_url.substr(6) + "/health"
	elif ws_url.begins_with("ws://"):
		health_url = "http://" + ws_url.substr(5) + "/health"
	if health_url == "" or _prewarm_in_flight:
		return
	var now_ms: int = Time.get_ticks_msec()
	if _last_prewarm_url == health_url and _last_prewarm_ok_msec > 0 and (now_ms - _last_prewarm_ok_msec) < PREWARM_TTL_MSEC:
		prewarm_status_changed.emit("ready", "Servidor Web aquecido e pronto.")
		return

	_prewarm_in_flight = true
	_last_prewarm_url = health_url
	prewarm_status_changed.emit("warming", "Acordando servidor Web...")
	var req: HTTPRequest = HTTPRequest.new()
	req.timeout = PREWARM_TIMEOUT_SEC
	add_child(req)
	req.request_completed.connect(func(res: int, code: int, _hdrs: PackedStringArray, _body: PackedByteArray) -> void:
		_prewarm_in_flight = false
		if res == HTTPRequest.RESULT_SUCCESS and code >= 200 and code < 300:
			_last_prewarm_ok_msec = Time.get_ticks_msec()
			prewarm_status_changed.emit("ready", "Servidor Web pronto para criar/entrar em salas.")
		else:
			_last_prewarm_ok_msec = 0
			_last_prewarm_url = ""
			prewarm_status_changed.emit("sleeping", "Servidor Web ainda acordando (pode levar ~30s ao conectar).")
		if is_instance_valid(req):
			req.queue_free()
	)
	var err: Error = req.request(health_url)
	if err != OK:
		_prewarm_in_flight = false
		_last_prewarm_url = ""
		prewarm_status_changed.emit("error", "Falha ao consultar servidor Web.")
		req.queue_free()

func _is_valid_ws_url(url_str: String) -> bool:
	return url_str.begins_with("ws://") or url_str.begins_with("wss://")

# --- Sinalização e Room Relay WebSocket ---

func _poll_signaling_socket(delta: float) -> void:
	if _ws == null:
		return
	_ws.poll()
	var state: WebSocketPeer.State = _ws.get_ready_state()

	if state == WebSocketPeer.STATE_CONNECTING:
		_ws_connect_elapsed += delta
		if _ws_connect_elapsed >= SIGNALING_CONNECT_TIMEOUT_SEC:
			var failed_url: String = current_signaling_url
			disconnect_network("Servidor Web indisponível (tempo esgotado).")
			connection_failed_error.emit("Servidor Web inacessível em %s (tempo esgotado). Verifique sua internet ou jogue em Modo Local / LAN ENet." % failed_url)
		return

	if state == WebSocketPeer.STATE_OPEN:
		if not _ws_opened:
			_ws_opened = true
			_ping_elapsed = 0.0
			if _ws_pending_role == "host":
				_send_ws_json({
					"type": "create_room",
					"name": local_player_name,
					"max_clients": MAX_CLIENTS
				})
			elif _ws_pending_role == "client":
				_send_ws_json({
					"type": "join_room",
					"room_code": _ws_pending_room_code,
					"name": local_player_name
				})
			elif _ws_pending_role == "reconnect":
				_send_ws_json({
					"type": "reconnect_room",
					"room_code": _ws_pending_room_code,
					"reconnect_token": _reconnect_token,
					"name": local_player_name
				})

		_ping_elapsed += delta
		if _ping_elapsed >= PING_INTERVAL_SEC:
			_ping_elapsed = 0.0
			_send_ws_json({
				"type": "ping_rtt",
				"ts": Time.get_ticks_msec()
			})

		while _ws != null and _ws.get_available_packet_count() > 0:
			var pkt: PackedByteArray = _ws.get_packet()
			var text: String = pkt.get_string_from_utf8()
			_handle_signaling_message(text)
		return

	if state == WebSocketPeer.STATE_CLOSED:
		var was_opened: bool = _ws_opened
		var was_host: bool = is_host()
		var was_client: bool = is_client()
		var had_room: bool = (current_room_code != "")
		var failed_url: String = current_signaling_url
		_ws = null
		_ws_opened = false
		if not was_opened:
			disconnect_network("Servidor Web inacessível.")
			connection_failed_error.emit("Não foi possível conectar ao servidor Web (%s). Verifique se está ativo ou use Modo Local / LAN ENet." % failed_url)
		elif was_client:
			disconnect_network("Conexão com a sala no servidor Web foi encerrada.")
			host_disconnected.emit("A conexão com a sala no servidor Web foi encerrada.")
		elif was_host and not had_room:
			disconnect_network("Conexão encerrada antes de criar a sala.")
			connection_failed_error.emit("Conexão encerrada antes de gerar o Código da Sala.")
		elif was_host and had_room:
			disconnect_network("Conexão do Host com o servidor Web caiu.")
			host_disconnected.emit("A conexão do Host com o servidor Web foi perdida.")

func _send_ws_json(data: Dictionary) -> void:
	if _ws == null or _ws.get_ready_state() != WebSocketPeer.STATE_OPEN:
		return
	var err: Error = _ws.send_text(JSON.stringify(data))
	if err != OK:
		push_warning("NetworkManager: falha ao enviar pacote WS (erro %d)." % int(err))

func _handle_signaling_message(raw_text: String) -> void:
	var parsed: Variant = JSON.parse_string(raw_text)
	if not (parsed is Dictionary):
		return
	var msg: Dictionary = parsed
	var msg_type: String = str(msg.get("type", ""))

	match msg_type:
		"pong_rtt":
			var sent_ts: int = int(msg.get("ts", 0))
			if sent_ts > 0:
				last_rtt_ms = maxi(1, Time.get_ticks_msec() - sent_ts)
				ping_updated.emit(last_rtt_ms)

		"room_created":
			if not is_host() or transport_mode != TransportMode.WEBRTC:
				return
			_ws_relay_mode = true
			current_room_code = str(msg.get("room_code", "")).strip_edges().to_upper()
			web_room_code_changed.emit(current_room_code)
			_emit_host_status()

		"room_joined", "room_rejoined":
			if not is_client() or transport_mode != TransportMode.WEBRTC:
				return
			var assigned_id: int = int(msg.get("peer_id", 0))
			if assigned_id < 2:
				disconnect_network("Peer ID inválido recebido do servidor.")
				connection_failed_error.emit("Servidor Web retornou identificador inválido.")
				return
			current_room_code = str(msg.get("room_code", current_room_code)).strip_edges().to_upper()
			_ws_local_peer_id = assigned_id
			var tok: String = str(msg.get("reconnect_token", "")).strip_edges()
			if tok != "":
				_reconnect_token = tok
				_last_reconnect_room = current_room_code
				_last_reconnect_url = current_signaling_url
				_last_reconnect_name = local_player_name
			web_room_code_changed.emit(current_room_code)

			_ws_relay_mode = true
			_ws_data_connected = true
			network_status_changed.emit(
				int(net_mode),
				"Servidor Web • Conectado à sala %s! Sincronizando mesa..." % current_room_code,
				get_connected_peers_list()
			)
			if msg_type == "room_joined":
				_send_ws_json({
					"type": "relay",
					"target_id": 1,
					"kind": "register_peer",
					"name": local_player_name
				})

		"peer_joined":
			if not is_host() or transport_mode != TransportMode.WEBRTC:
				return
			var remote_id: int = int(msg.get("peer_id", 0))
			var remote_name: String = str(msg.get("name", "Estanceiro %d" % remote_id)).strip_edges()
			if remote_name == "":
				remote_name = "Estanceiro %d" % remote_id
			if remote_id < 2:
				return
			if _peer_order.size() >= (MAX_CLIENTS + 1) and not _room_peers.has(remote_id):
				return

			if not _room_peers.has(remote_id):
				_peer_order.append(remote_id)
			_room_peers[remote_id] = {
				"peer_id": remote_id,
				"name": remote_name,
				"is_host": false,
				"status": "connected"
			}
			_ws_relay_mode = true
			_ws_data_connected = true
			_emit_host_status()

		"peer_rejoined":
			if not is_host() or transport_mode != TransportMode.WEBRTC:
				return
			var rej_id: int = int(msg.get("peer_id", 0))
			var rej_name: String = str(msg.get("name", "Estanceiro %d" % rej_id)).strip_edges()
			if rej_id < 2:
				return
			if not _room_peers.has(rej_id):
				_peer_order.append(rej_id)
			_room_peers[rej_id] = {
				"peer_id": rej_id,
				"name": rej_name,
				"is_host": false,
				"status": "connected"
			}
			_emit_host_status()
			peer_rejoined.emit(rej_id, rej_name)

		"peer_left":
			if not is_host() or transport_mode != TransportMode.WEBRTC:
				return
			var left_id: int = int(msg.get("peer_id", 0))
			if left_id >= 2 and _room_peers.has(left_id):
				var p_info: Dictionary = _room_peers[left_id]
				var left_name: String = str(p_info.get("name", "Jogador"))
				_room_peers.erase(left_id)
				_peer_order.erase(left_id)
				_spectator_peers.erase(left_id)
				_emit_host_status()
				peer_left_room.emit(left_id, left_name)

		"host_left":
			if is_client() and transport_mode == TransportMode.WEBRTC:
				var reason_str: String = str(msg.get("reason", "O Host encerrou a sala."))
				clear_reconnect_credentials()
				disconnect_network(reason_str)
				host_disconnected.emit(reason_str)

		"relay":
			if transport_mode == TransportMode.WEBRTC:
				_handle_relay_message(msg)

		"error":
			var err_text: String = str(msg.get("message", "Erro na sala do servidor Web."))
			clear_reconnect_credentials()
			disconnect_network(err_text)
			connection_failed_error.emit(err_text)

# --- Encerramento e Sessão ---

func flush_and_disconnect(reason: String = "") -> void:
	if _ws != null and _ws.get_ready_state() == WebSocketPeer.STATE_OPEN:
		var tree: SceneTree = get_tree()
		for _i: int in range(2):
			if _ws != null:
				_ws.poll()
			if tree != null:
				await tree.process_frame
	elif _enet_peer != null:
		var tree_e: SceneTree = get_tree()
		if tree_e != null:
			await tree_e.process_frame
	disconnect_network(reason)

func disconnect_network(reason: String = "") -> void:
	var was_online: bool = (net_mode != NetMode.LOCAL or _enet_peer != null or _ws != null)
	active_session_id += 1
	net_mode = NetMode.LOCAL
	transport_mode = TransportMode.NONE
	current_room_code = ""
	last_rtt_ms = -1
	_ping_elapsed = 0.0
	_ws_opened = false
	_ws_connect_elapsed = 0.0
	_ws_pending_role = ""
	_ws_pending_room_code = ""
	_ws_relay_mode = false
	_ws_local_peer_id = 1
	_ws_data_connected = false

	_room_peers.clear()
	_peer_order.clear()
	_spectator_peers.clear()
	last_tactical_ping_targets.clear()
	_tactical_ping_dispatches.clear()

	if _ws != null:
		if _ws.get_ready_state() == WebSocketPeer.STATE_OPEN or _ws.get_ready_state() == WebSocketPeer.STATE_CONNECTING:
			_ws.close(1000, "client_disconnect")
		_ws = null

	if _enet_peer != null:
		_enet_peer.close()
		_enet_peer = null

	if multiplayer != null and multiplayer.multiplayer_peer != null:
		multiplayer.multiplayer_peer = null

	if was_online:
		web_room_code_changed.emit("")
		var msg: String = reason if reason != "" else "Desconectado (Modo Local)."
		network_status_changed.emit(int(net_mode), msg, get_connected_peers_list())

func begin_new_match_session() -> int:
	active_session_id = _next_session_id()
	_spectator_peers.clear()
	return active_session_id

func _next_session_id() -> int:
	var t_ms: int = Time.get_ticks_msec()
	var candidate: int = maxi(active_session_id + 1, t_ms)
	if candidate == active_session_id:
		candidate += 1
	return candidate

# --- Broadcasts do Host Autoritativo (ENet LAN ou Web Relay WSS) ---

func _encode_relay_var(data: Variant) -> String:
	var raw: PackedByteArray = var_to_bytes(data)
	return Marshalls.raw_to_base64(raw)

func _decode_relay_var(b64_str: String) -> Variant:
	if b64_str == "":
		return null
	var raw: PackedByteArray = Marshalls.base64_to_raw(b64_str)
	if raw.is_empty():
		return null
	return bytes_to_var(raw)

func _has_connected_remote_peers() -> bool:
	for pid: int in _peer_order:
		if pid >= 2 and _room_peers.has(pid):
			var info: Dictionary = _room_peers[pid]
			if str(info.get("status", "connected")) == "connected":
				return true
	return false

func _handle_relay_message(msg: Dictionary) -> void:
	var from_id: int = int(msg.get("from_id", 0))
	var kind: String = str(msg.get("kind", ""))
	var session_id: int = int(msg.get("session_id", 0))
	var b64_str: String = str(msg.get("b64", ""))

	if kind == "reaction":
		var r_id: String = str(msg.get("name", "")).strip_edges()
		if r_id != "":
			reaction_received.emit(from_id, r_id)
			if is_host() and from_id >= 2:
				# Retransmitir reação para os demais clientes na sala
				for pid: int in _peer_order:
					if pid >= 2 and pid != from_id:
						_send_ws_json({
							"type": "relay",
							"target_id": pid,
							"kind": "reaction",
							"session_id": active_session_id,
							"name": "%d:%s" % [from_id, r_id]
						})
		return

	if is_host():
		if from_id < 2:
			return
		match kind:
			"register_peer":
				_apply_registered_peer(from_id, str(msg.get("name", "")))
			"lobby_pref":
				_apply_lobby_pref(from_id, int(msg.get("pawn_idx", -1)), int(msg.get("color_idx", -1)), str(msg.get("name", "")))
			"request_action":
				var decoded: Variant = _decode_relay_var(b64_str)
				if decoded is Dictionary:
					var act_dict: Dictionary = decoded
					var raw_params: Variant = act_dict.get("params", {})
					var params_dict: Dictionary = raw_params if (raw_params is Dictionary) else {}
					_apply_request_action(from_id, session_id, str(act_dict.get("action_name", "")), params_dict)
	elif is_client():
		if from_id != 1:
			return
		match kind:
			"sync_lobby":
				var decoded_lobby: Variant = _decode_relay_var(b64_str)
				if decoded_lobby is Dictionary:
					_apply_sync_lobby(session_id, decoded_lobby as Dictionary)
			"match_started":
				var decoded_start: Variant = _decode_relay_var(b64_str)
				if decoded_start is Dictionary:
					_apply_match_started(session_id, decoded_start as Dictionary)
			"state_snapshot":
				var decoded_snap: Variant = _decode_relay_var(b64_str)
				if decoded_snap is Dictionary:
					_apply_state_snapshot(session_id, decoded_snap as Dictionary)
			"match_event":
				var decoded_ev: Variant = _decode_relay_var(b64_str)
				if decoded_ev is Dictionary:
					var ev_dict: Dictionary = decoded_ev
					var raw_payload: Variant = ev_dict.get("payload", {})
					var payload_dict: Dictionary = raw_payload if (raw_payload is Dictionary) else {}
					_apply_match_event(session_id, str(ev_dict.get("event_type", "")), payload_dict)

func _can_send_host_rpc() -> bool:
	if not is_host():
		return false
	if transport_mode == TransportMode.WEBRTC:
		return _ws != null and _ws.get_ready_state() == WebSocketPeer.STATE_OPEN and _has_connected_remote_peers()
	if multiplayer == null or not multiplayer.has_multiplayer_peer():
		return false
	if multiplayer.multiplayer_peer.get_connection_status() != MultiplayerPeer.CONNECTION_CONNECTED:
		return false
	return not multiplayer.get_peers().is_empty()

func _can_send_client_rpc() -> bool:
	if not is_client() or active_session_id <= 0:
		return false
	if transport_mode == TransportMode.WEBRTC:
		return _ws_data_connected and _ws != null and _ws.get_ready_state() == WebSocketPeer.STATE_OPEN
	if multiplayer == null or not multiplayer.has_multiplayer_peer():
		return false
	return multiplayer.multiplayer_peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED

func send_reaction(reaction_id: String) -> void:
	if not is_online():
		return
	var clean_id: String = reaction_id.strip_edges().substr(0, 20)
	if clean_id == "":
		return
	var my_pid: int = get_local_peer_id()
	if transport_mode == TransportMode.WEBRTC:
		if _ws != null and _ws.get_ready_state() == WebSocketPeer.STATE_OPEN:
			if is_host():
				_send_ws_json({
					"type": "relay",
					"target_id": 0,
					"kind": "reaction",
					"session_id": active_session_id,
					"name": "1:%s" % clean_id
				})
			else:
				_send_ws_json({
					"type": "relay",
					"target_id": 1,
					"kind": "reaction",
					"session_id": active_session_id,
					"name": clean_id
				})
	else:
		if is_host():
			_rpc_send_reaction.rpc(my_pid, clean_id)
		elif multiplayer != null and multiplayer.has_multiplayer_peer():
			_rpc_send_reaction.rpc_id(1, my_pid, clean_id)

func broadcast_lobby_state(lobby_data: Dictionary) -> void:
	if not is_host():
		return
	var payload: Dictionary = lobby_data.duplicate(true)
	payload["peers"] = get_connected_peers_list()
	payload["port"] = current_port
	payload["host_ip"] = current_address
	payload["room_code"] = current_room_code
	payload["transport"] = int(transport_mode)
	lobby_synced.emit(payload)
	if _can_send_host_rpc():
		if transport_mode == TransportMode.WEBRTC:
			_send_ws_json({
				"type": "relay",
				"target_id": 0,
				"kind": "sync_lobby",
				"session_id": active_session_id,
				"b64": _encode_relay_var(payload)
			})
		else:
			_rpc_sync_lobby.rpc(active_session_id, payload)

func broadcast_match_started(session_id: int, snapshot: Dictionary) -> void:
	if not is_host():
		return
	active_session_id = session_id
	if _can_send_host_rpc():
		if transport_mode == TransportMode.WEBRTC:
			_send_ws_json({
				"type": "relay",
				"target_id": 0,
				"kind": "match_started",
				"session_id": session_id,
				"b64": _encode_relay_var(snapshot)
			})
		else:
			_rpc_match_started.rpc(session_id, snapshot)

func send_match_started_to_peer(target_peer_id: int, session_id: int, snapshot: Dictionary) -> void:
	if not is_host() or target_peer_id <= 1:
		return
	if _can_send_host_rpc():
		if transport_mode == TransportMode.WEBRTC:
			_send_ws_json({
				"type": "relay",
				"target_id": target_peer_id,
				"kind": "match_started",
				"session_id": session_id,
				"b64": _encode_relay_var(snapshot)
			})
		elif target_peer_id in multiplayer.get_peers():
			_rpc_match_started.rpc_id(target_peer_id, session_id, snapshot)

func broadcast_state_snapshot(session_id: int, snapshot: Dictionary) -> void:
	if not is_host():
		return
	if _can_send_host_rpc():
		if transport_mode == TransportMode.WEBRTC:
			_send_ws_json({
				"type": "relay",
				"target_id": 0,
				"kind": "state_snapshot",
				"session_id": session_id,
				"b64": _encode_relay_var(snapshot)
			})
		else:
			_rpc_state_snapshot.rpc(session_id, snapshot)

func broadcast_match_event(session_id: int, event_type: String, payload: Dictionary) -> void:
	if not is_host():
		return
	if _can_send_host_rpc():
		if transport_mode == TransportMode.WEBRTC:
			_send_ws_json({
				"type": "relay",
				"target_id": 0,
				"kind": "match_event",
				"session_id": session_id,
				"b64": _encode_relay_var({"event_type": event_type, "payload": payload})
			})
		else:
			_rpc_match_event.rpc(session_id, event_type, payload)

func send_match_event_to_peer(target_peer_id: int, session_id: int, event_type: String, payload: Dictionary) -> void:
	if not is_host() or target_peer_id <= 1:
		return
	if _can_send_host_rpc():
		if transport_mode == TransportMode.WEBRTC:
			if _room_peers.has(target_peer_id):
				_send_ws_json({
					"type": "relay",
					"target_id": target_peer_id,
					"kind": "match_event",
					"session_id": session_id,
					"b64": _encode_relay_var({"event_type": event_type, "payload": payload})
				})
		elif target_peer_id in multiplayer.get_peers():
			_rpc_match_event.rpc_id(target_peer_id, session_id, event_type, payload)

func get_tactical_ping_dispatches() -> Array[Dictionary]:
	var copy_list: Array[Dictionary] = []
	for item: Dictionary in _tactical_ping_dispatches:
		copy_list.append(item.duplicate(true))
	return copy_list

func clear_tactical_ping_dispatches() -> void:
	last_tactical_ping_targets.clear()
	_tactical_ping_dispatches.clear()

func send_tactical_ping_action(tile_idx: int, ping_type: String) -> void:
	send_action_to_host("tactical_ping", {"tile_idx": tile_idx, "ping_type": ping_type})

func send_spectator_leave_action() -> void:
	send_action_to_host("SPECTATOR_LEAVE", {})

func send_tactical_ping_to_peers(target_peer_ids: Array[int], session_id: int, sender_player_id: int, tile_idx: int, ping_type: String, allowed_team_peers: Array[int] = []) -> Array[int]:
	var enforce_team_filter: bool = not allowed_team_peers.is_empty()
	var filtered: Array[int] = []
	for pid: int in target_peer_ids:
		if pid >= 2 and not (pid in filtered):
			if enforce_team_filter and not (pid in allowed_team_peers):
				continue
			filtered.append(pid)
	last_tactical_ping_targets.clear()
	last_tactical_ping_targets.append_array(filtered)
	_tactical_ping_dispatches.append({
		"targets": filtered.duplicate(),
		"sender_player_id": sender_player_id,
		"tile_idx": tile_idx,
		"ping_type": ping_type
	})
	if is_host():
		var payload: Dictionary = {
			"sender_player_id": sender_player_id,
			"tile_idx": tile_idx,
			"ping_type": ping_type
		}
		for pid: int in filtered:
			send_match_event_to_peer(pid, session_id, "TACTICAL_PING", payload)
	return filtered

func emit_local_tactical_ping(sender_player_id: int, tile_idx: int, ping_type: String) -> void:
	tactical_ping_received.emit(sender_player_id, tile_idx, ping_type)

func send_action_to_host(action_name: String, params: Dictionary = {}) -> void:
	if not _can_send_client_rpc():
		return
	if transport_mode == TransportMode.WEBRTC:
		_send_ws_json({
			"type": "relay",
			"target_id": 1,
			"kind": "request_action",
			"session_id": active_session_id,
			"b64": _encode_relay_var({"action_name": action_name, "params": params})
		})
	else:
		_rpc_request_action.rpc_id(1, active_session_id, action_name, params)

func send_lobby_pref_to_host(pawn_idx: int, color_idx: int, player_name: String = "") -> void:
	if not is_client():
		return
	if transport_mode == TransportMode.WEBRTC:
		if _ws_data_connected and _ws != null and _ws.get_ready_state() == WebSocketPeer.STATE_OPEN:
			_send_ws_json({
				"type": "relay",
				"target_id": 1,
				"kind": "lobby_pref",
				"pawn_idx": pawn_idx,
				"color_idx": color_idx,
				"name": player_name
			})
		return
	if multiplayer == null or not multiplayer.has_multiplayer_peer():
		return
	if multiplayer.multiplayer_peer.get_connection_status() != MultiplayerPeer.CONNECTION_CONNECTED:
		return
	_rpc_set_lobby_pref.rpc_id(1, pawn_idx, color_idx, player_name)

func update_peer_display_name(peer_id: int, clean_name: String) -> void:
	if peer_id == 1:
		local_player_name = clean_name
		if _room_peers.has(1):
			(_room_peers[1] as Dictionary)["name"] = clean_name
		_emit_host_status()
	elif _room_peers.has(peer_id):
		(_room_peers[peer_id] as Dictionary)["name"] = clean_name
		_emit_host_status()

# --- Callbacks do MultiplayerAPI (ENet LAN) ---

func _on_peer_connected(peer_id: int) -> void:
	if not is_host():
		return
	_spectator_peers.erase(peer_id)
	var existing_name: String = "Estanceiro %d" % (_peer_order.size() + 1)
	if _room_peers.has(peer_id):
		existing_name = str((_room_peers[peer_id] as Dictionary).get("name", existing_name))
	else:
		_peer_order.append(peer_id)
	_room_peers[peer_id] = {
		"peer_id": peer_id,
		"name": existing_name,
		"is_host": false,
		"status": "connected"
	}
	_emit_host_status()

func _on_peer_disconnected(peer_id: int) -> void:
	if not is_host():
		return
	var left_name: String = "Jogador"
	if _room_peers.has(peer_id):
		left_name = str((_room_peers[peer_id] as Dictionary).get("name", "Jogador"))
		_room_peers.erase(peer_id)
	_peer_order.erase(peer_id)
	_spectator_peers.erase(peer_id)
	_emit_host_status()
	peer_left_room.emit(peer_id, left_name)

func _on_connected_to_server() -> void:
	if not is_client():
		return
	_ws_data_connected = true
	var status_msg: String = "Conectado ao Host %s:%d! Sincronizando sala..." % [current_address, current_port]
	network_status_changed.emit(int(net_mode), status_msg, get_connected_peers_list())
	_rpc_register_peer.rpc_id(1, local_player_name)

func _on_connection_failed() -> void:
	var prev_transport: TransportMode = transport_mode
	var failed_target: String = current_room_code if prev_transport == TransportMode.WEBRTC else "%s:%d" % [current_address, current_port]
	disconnect_network("Falha ao conectar em %s." % failed_target)
	if prev_transport == TransportMode.WEBRTC:
		connection_failed_error.emit("Não foi possível conectar ao servidor Web (%s). Verifique sua internet ou tente novamente." % current_signaling_url)
	else:
		connection_failed_error.emit("Não foi possível conectar em %s. Verifique IP, porta e firewall." % failed_target)

func _on_server_disconnected() -> void:
	disconnect_network("O Host encerrou a sala ou a conexão caiu.")
	host_disconnected.emit("A conexão com o Host foi encerrada.")

func _emit_host_status() -> void:
	var connected_count: int = 0
	for pid: int in _peer_order:
		if _room_peers.has(pid):
			connected_count += 1
	var msg: String = ""
	if transport_mode == TransportMode.WEBRTC:
		var code_str: String = current_room_code if current_room_code != "" else "..."
		msg = "Servidor Web (WSS) • Sala: %s • %d/6 conectados" % [code_str, connected_count]
	else:
		var suffix: String = "estanceiro conectado" if connected_count == 1 else "estanceiros conectados"
		msg = "LAN ENet • Porta %d (IP: %s) • %d/6 %s" % [current_port, current_address, connected_count, suffix]
	network_status_changed.emit(int(net_mode), msg, get_connected_peers_list())

# --- Lógica Compartilhada + RPCs (ENet / Web Relay WSS) ---

func _apply_registered_peer(sender_id: int, peer_name: String) -> void:
	if not is_host() or sender_id <= 1:
		return
	_spectator_peers.erase(sender_id)
	var clean_name: String = peer_name.strip_edges()
	if clean_name == "":
		clean_name = "Estanceiro %d" % (_peer_order.size() + 1)
	if clean_name.length() > 22:
		clean_name = clean_name.substr(0, 22)
	if not _room_peers.has(sender_id):
		_peer_order.append(sender_id)
	_room_peers[sender_id] = {
		"peer_id": sender_id,
		"name": clean_name,
		"is_host": false,
		"status": "connected"
	}
	_emit_host_status()
	peer_joined_room.emit(sender_id, clean_name)

func _apply_sync_lobby(session_id: int, lobby_data: Dictionary) -> void:
	if not is_client():
		return
	active_session_id = session_id
	_room_peers.clear()
	_peer_order.clear()
	_spectator_peers.clear()
	var peers_raw: Variant = lobby_data.get("peers", [])
	if peers_raw is Array:
		for item: Variant in (peers_raw as Array):
			if item is Dictionary:
				var pd: Dictionary = item
				var pid: int = int(pd.get("peer_id", 0))
				if pid > 0:
					_room_peers[pid] = pd.duplicate(true)
					_peer_order.append(pid)
					if bool(pd.get("is_spectator", false)):
						_spectator_peers[pid] = true
	var synced_code: String = str(lobby_data.get("room_code", current_room_code)).strip_edges().to_upper()
	if synced_code != "" and synced_code != current_room_code:
		current_room_code = synced_code
		web_room_code_changed.emit(current_room_code)
	var count: int = _peer_order.size()
	var status_msg: String = ""
	if transport_mode == TransportMode.WEBRTC:
		status_msg = "Servidor Web (WSS) • Sala %s • %d/6 na mesa — aguardando Host iniciar" % [current_room_code, count]
	else:
		status_msg = "LAN ENet • Conectado a %s:%d • %d/6 na mesa — aguardando Host iniciar" % [current_address, current_port, count]
	network_status_changed.emit(int(net_mode), status_msg, get_connected_peers_list())
	lobby_synced.emit(lobby_data)

func _apply_match_started(session_id: int, snapshot: Dictionary) -> void:
	if not is_client():
		return
	active_session_id = session_id
	remote_match_started.emit(session_id, snapshot)

func _apply_state_snapshot(session_id: int, snapshot: Dictionary) -> void:
	if not is_client() or session_id != active_session_id:
		return
	remote_state_received.emit(session_id, snapshot)

func _apply_match_event(session_id: int, event_type: String, payload: Dictionary) -> void:
	if not is_client() or session_id != active_session_id:
		return
	if event_type == "TACTICAL_PING":
		tactical_ping_received.emit(
			int(payload.get("sender_player_id", -1)),
			int(payload.get("tile_idx", -1)),
			str(payload.get("ping_type", ""))
		)
		return
	remote_event_received.emit(session_id, event_type, payload)

func _apply_request_action(sender_id: int, session_id: int, action_name: String, params: Dictionary) -> void:
	if not is_host() or sender_id <= 1 or session_id != active_session_id:
		return
	client_action_received.emit(sender_id, session_id, action_name, params)

func _apply_lobby_pref(sender_id: int, pawn_idx: int, color_idx: int, player_name: String) -> void:
	if not is_host() or sender_id <= 1:
		return
	client_lobby_pref_received.emit(sender_id, pawn_idx, color_idx, player_name)

@rpc("any_peer", "reliable")
func _rpc_register_peer(peer_name: String) -> void:
	if not is_host():
		return
	_apply_registered_peer(multiplayer.get_remote_sender_id(), peer_name)

@rpc("authority", "reliable")
func _rpc_sync_lobby(session_id: int, lobby_data: Dictionary) -> void:
	_apply_sync_lobby(session_id, lobby_data)

@rpc("authority", "reliable")
func _rpc_match_started(session_id: int, snapshot: Dictionary) -> void:
	_apply_match_started(session_id, snapshot)

@rpc("authority", "reliable")
func _rpc_state_snapshot(session_id: int, snapshot: Dictionary) -> void:
	_apply_state_snapshot(session_id, snapshot)

@rpc("authority", "reliable")
func _rpc_match_event(session_id: int, event_type: String, payload: Dictionary) -> void:
	_apply_match_event(session_id, event_type, payload)

@rpc("any_peer", "reliable")
func _rpc_request_action(session_id: int, action_name: String, params: Dictionary) -> void:
	if not is_host():
		return
	_apply_request_action(multiplayer.get_remote_sender_id(), session_id, action_name, params)

@rpc("any_peer", "reliable")
func _rpc_set_lobby_pref(pawn_idx: int, color_idx: int, player_name: String = "") -> void:
	if not is_host():
		return
	_apply_lobby_pref(multiplayer.get_remote_sender_id(), pawn_idx, color_idx, player_name)

@rpc("any_peer", "unreliable")
func _rpc_send_reaction(sender_pid: int, reaction_id: String) -> void:
	var actual_id: int = multiplayer.get_remote_sender_id()
	if actual_id <= 0:
		actual_id = sender_pid
	reaction_received.emit(actual_id, reaction_id)
	if is_host() and actual_id >= 2:
		for pid: int in multiplayer.get_peers():
			if pid != actual_id:
				_rpc_send_reaction.rpc_id(pid, actual_id, reaction_id)
