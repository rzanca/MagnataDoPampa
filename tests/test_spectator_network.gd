extends SceneTree

const GameManagerScript = preload("res://core/GameManager.gd")
const NetworkManagerScript = preload("res://core/NetworkManager.gd")

var _failures: Array[String] = []
var _last_hud: Dictionary = {}
var _received_pings: Array[Dictionary] = []

func _initialize() -> void:
	var gm: GameManagerScript = GameManagerScript.new()
	gm.name = "GameManagerSpectatorNetworkQA"
	root.add_child(gm)
	await process_frame
	gm.achievements_file_path = "user://qa_spec_trophies.json"
	gm.autosave_file_path = "user://qa_spec_autosave.json"
	for node_name: String in ["board_view", "hud", "setup_screen"]:
		var n: Node = gm.get(node_name)
		if n != null:
			gm.set(node_name, null)
			if n.get_parent() != null:
				n.get_parent().remove_child(n)
			n.free()
	gm.hud_state_synced.connect(func(data: Dictionary) -> void: _last_hud = data)
	if gm.network != null:
		gm.network.tactical_ping_received.connect(_on_tactical_ping_received)

	_run(gm)

	if gm.network != null:
		gm.network._ws = null
		gm.network.disconnect_network("")
		gm.network.set_process(true)
	if gm.get_parent() != null:
		gm.get_parent().remove_child(gm)
	gm.free()

	if _failures.is_empty():
		print("SPECTATOR NETWORK TESTS PASSED")
		quit(0)
	else:
		for f: String in _failures:
			print("SPECTATOR NETWORK QA FAIL: " + f)
		quit(1)

func _on_tactical_ping_received(sender_player_id: int, tile_idx: int, ping_type: String) -> void:
	_received_pings.append({
		"sender_player_id": sender_player_id,
		"tile_idx": tile_idx,
		"ping_type": ping_type
	})

func _check(cond: bool, label: String) -> void:
	if not cond:
		_failures.append(label)

func _ffa_configs(count: int, all_humans: bool = true) -> Array[Dictionary]:
	var colors: Array[String] = ["#E11D48", "#10B981", "#FACC15", "#2563EB"]
	var out: Array[Dictionary] = []
	for i: int in range(count):
		var is_bot: bool = (not all_humans) and (i > 0)
		out.append({
			"name": "Estanceiro %d" % (i + 1),
			"is_bot": is_bot,
			"peer_id": 0 if is_bot else (i + 1),
			"pawn_id": "cuia",
			"pawn_name": "Cuia",
			"pawn_code": "CU",
			"color_hex": colors[i % colors.size()],
			"team_id": -1,
			"team_name": "",
			"team_color_hex": ""
		})
	return out

func _team_configs(team_ids: Array[int], bot_mask: Array[bool] = [], peer_ids: Array[int] = []) -> Array[Dictionary]:
	var team_colors: Dictionary[int, String] = {
		0: "#E11D48",
		1: "#2563EB",
		2: "#10B981"
	}
	var out: Array[Dictionary] = []
	for i: int in range(team_ids.size()):
		var tid: int = team_ids[i]
		var is_bot: bool = bot_mask[i] if i < bot_mask.size() else false
		var net_pid: int = peer_ids[i] if i < peer_ids.size() else 1
		out.append({
			"name": "Jogador %d" % (i + 1),
			"is_bot": is_bot,
			"peer_id": 0 if is_bot else net_pid,
			"pawn_id": "cuia",
			"pawn_name": "Cuia",
			"pawn_code": "CU",
			"color_hex": str(team_colors.get(tid, "#D4A017")),
			"team_id": tid,
			"team_name": "Equipe %d" % (tid + 1),
			"team_color_hex": str(team_colors.get(tid, "#D4A017"))
		})
	return out

func _give_property(gm: GameManagerScript, pid: int, tile_idx: int, building_level: int = 0) -> void:
	var p: Dictionary = gm._get_player_by_id(pid)
	gm.property_owners[tile_idx] = pid
	var props: Array = p["properties"] as Array
	if not (tile_idx in props):
		props.append(tile_idx)
	if building_level >= 5:
		gm.property_buildings[tile_idx] = 5
		gm.bank_hotels_left = maxi(0, int(gm.bank_hotels_left) - 1)
	elif building_level > 0:
		gm.property_buildings[tile_idx] = building_level
		gm.bank_houses_left = maxi(0, int(gm.bank_houses_left) - building_level)

func _run(gm: GameManagerScript) -> void:
	# (a) Transicao para espectador mantendo soma zero e aliado vivo em 2x2, 3x3, 2x2x2 e FFA
	# 2x2
	gm.setup_match(_team_configs([0, 0, 1, 1], [false, false, false, false], [1, 2, 3, 4]))
	var init_houses_2v2: int = int(gm.bank_houses_left)
	_give_property(gm, 0, 1, 2)
	_give_property(gm, 1, 3, 1)
	gm._team_wallets[0] = 1800
	gm.players[0]["money"] = 1800
	gm.players[1]["money"] = 1800
	var ok_2v2: bool = bool(gm.handle_player_bankruptcy(0, 2, true))
	_check(ok_2v2, "a(2v2): handle_player_bankruptcy retornou true")
	_check(bool(gm.is_player_spectator(0)), "a(2v2): jogador 0 entrou em modo espectador")
	_check(not bool(gm.is_player_spectator(1)), "a(2v2): aliado 1 nao entrou em modo espectador")
	_check(bool(gm.players[0].get("bankrupt", false)), "a(2v2): jogador 0 marcado como falido")
	_check(not bool(gm.players[1].get("bankrupt", false)), "a(2v2): aliado 1 permanece vivo")
	_check(int(gm.property_owners.get(1, -1)) == 2, "a(2v2): escritura do falido transferida ao credor 2")
	_check(int(gm.property_owners.get(3, -1)) == 1, "a(2v2): escritura do aliado 1 preservada")
	_check(not gm.property_buildings.has(1), "a(2v2): construcoes do falido removidas")
	_check(int(gm.property_buildings.get(3, 0)) == 1, "a(2v2): construcao do aliado 1 preservada")
	_check(int(gm.bank_houses_left) == init_houses_2v2 - 1, "a(2v2): 2 casas do falido devolvidas ao banco (soma zero)")
	_check(int(gm._team_wallets.get(0, 0)) == 1800 and int(gm.players[1].get("money", 0)) == 1800, "a(2v2): caixa do aliado vivo preservado sem dinheiro residual")
	_check(bool(gm._match_active) and gm.current_state != gm.TurnState.GAME_OVER, "a(2v2): partida segue ativa")

	# 3x3
	gm.setup_match(_team_configs([0, 0, 0, 1, 1, 1], [false, false, false, false, false, false], [1, 2, 5, 3, 4, 6]))
	_give_property(gm, 0, 1, 1)
	_give_property(gm, 1, 3, 0)
	_check(bool(gm.handle_player_bankruptcy(0, 3, true)), "a(3v3): falencia individual retornou true")
	_check(bool(gm.is_player_spectator(0)), "a(3v3): jogador 0 virou espectador")
	_check(int(gm.property_owners.get(1, -1)) == 3, "a(3v3): propriedade 1 foi ao credor 3")
	_check(int(gm.property_owners.get(3, -1)) == 1, "a(3v3): propriedade 3 do aliado 1 preservada")
	_check(gm.current_state != gm.TurnState.GAME_OVER, "a(3v3): partida segue ativa")

	# 2x2x2 (individual e equipe inteira)
	gm.setup_match(_team_configs([0, 0, 1, 1, 2, 2], [false, false, false, false, false, false], [1, 2, 3, 4, 5, 6]))
	_give_property(gm, 0, 1, 0)
	_check(bool(gm.handle_player_bankruptcy(0, 4, true)), "a(2v2v2): falencia individual retornou true")
	_check(bool(gm.is_player_spectator(0)) and not bool(gm.is_player_spectator(1)), "a(2v2v2): apenas jogador 0 virou espectador")
	_check(bool(gm.handle_player_bankruptcy(2, 4, false)), "a(2v2v2): falencia da Equipe 1 retornou true")
	_check(bool(gm.is_player_spectator(2)) and bool(gm.is_player_spectator(3)), "a(2v2v2): ambos membros da Equipe 1 viraram espectadores")
	_check(gm.current_state != gm.TurnState.GAME_OVER, "a(2v2v2): partida segue ativa com 2 equipes restantes")

	# FFA 3+ jogadores
	gm.setup_match(_ffa_configs(3, true))
	var init_hotels_ffa: int = int(gm.bank_hotels_left)
	_give_property(gm, 0, 1, 5)
	_check(bool(gm.handle_player_bankruptcy(0, 1, false)), "a(FFA): falencia do jogador 0 retornou true")
	_check(bool(gm.is_player_spectator(0)), "a(FFA): jogador 0 entrou em modo espectador")
	_check(int(gm.bank_hotels_left) == init_hotels_ffa, "a(FFA): hotel devolvido ao banco")
	_check(int(gm.property_owners.get(1, -1)) == 1, "a(FFA): propriedade transferida ao credor 1")
	_check(gm.current_state != gm.TurnState.GAME_OVER, "a(FFA): partida segue ativa com 2 jogadores")

	# (b) Manutencao do peer conectado em NetworkManager + saida voluntaria limpa sem [BOT]
	gm.setup_match(_team_configs([0, 0, 1, 1, 2, 2], [false, false, false, false, false, false], [1, 2, 3, 4, 5, 6]))
	gm.network.set_process(false)
	gm.network._ws = WebSocketPeer.new()
	gm.network.net_mode = NetworkManagerScript.NetMode.HOST
	gm.network.transport_mode = NetworkManagerScript.TransportMode.WEBRTC
	gm.network.active_session_id = 4321
	gm._active_net_session_id = 4321
	gm.network._room_peers.clear()
	gm.network._peer_order.clear()
	gm.network._room_peers[1] = {"peer_id": 1, "name": "Host", "is_host": true, "status": "connected"}
	gm.network._peer_order.append(1)
	gm.network._apply_registered_peer(2, "Jogador 2")
	gm.network._apply_registered_peer(3, "Jogador 3")
	gm.network._apply_registered_peer(4, "Jogador 4")
	gm.network._on_peer_connected(5)
	gm.network._apply_registered_peer(6, "Jogador 6")

	_check(bool(gm.handle_player_bankruptcy(1, 3, true)), "b: jogador 1 (peer 2) faliu individualmente")
	_check(bool(gm.network.is_peer_spectator(2)), "b: NetworkManager marcou peer 2 como espectador")
	_check(2 in gm.network.get_spectator_peer_ids(), "b: get_spectator_peer_ids contem 2")

	var peers_list: Array[Dictionary] = gm.network.get_connected_peers_list()
	var found_peer2_spec: bool = false
	var found_peer3_alive: bool = false
	for pd: Dictionary in peers_list:
		var p_id: int = int(pd.get("peer_id", 0))
		if p_id == 2:
			found_peer2_spec = bool(pd.get("is_spectator", false))
		elif p_id == 3:
			found_peer3_alive = not bool(pd.get("is_spectator", true))
	_check(peers_list.size() == 6 and found_peer2_spec and found_peer3_alive, "b: get_connected_peers_list preserva todos os peers com is_spectator correto")

	var cash_before_leave: int = int(gm._team_wallets.get(0, 0))
	var turn_before_leave: int = int(gm.current_player_index)
	gm._on_network_client_action(2, 4321, "SPECTATOR_LEAVE", {})
	_check(not bool(gm.is_player_spectator(1)), "b: SPECTATOR_LEAVE remove jogador 1 de _spectator_players")
	_check(not bool(gm.network.is_peer_spectator(2)), "b: SPECTATOR_LEAVE desmarca peer 2 como espectador")
	_check(not bool(gm.players[1].get("is_bot", true)), "b: SPECTATOR_LEAVE nao converte espectador em [BOT]")
	_check(int(gm._team_wallets.get(0, 0)) == cash_before_leave and int(gm.current_player_index) == turn_before_leave, "b: SPECTATOR_LEAVE sem penalidade ou alteracao de turno/caixa")

	_check(bool(gm.handle_player_bankruptcy(2, 4, false)), "b: Equipe 1 (peers 3 e 4) faliu")
	_check(bool(gm.is_player_spectator(2)) and bool(gm.network.is_peer_spectator(3)), "b: peer 3 marcado como espectador")
	gm._on_network_peer_left(3, "Jogador 3")
	_check(not bool(gm.is_player_spectator(2)), "b: _on_network_peer_left remove espectador 2")
	_check(int(gm.players[2].get("peer_id", -1)) == 0, "b: _on_network_peer_left zera peer_id do espectador")
	_check(not bool(gm.players[2].get("is_bot", true)), "b: _on_network_peer_left de espectador nao converte em [BOT]")
	_check(not bool(gm.network.is_peer_spectator(3)), "b: _on_network_peer_left limpa _spectator_peers para peer 3")

	gm.network._on_peer_disconnected(5)
	_check(not (5 in gm.network.get_spectator_peer_ids()), "b: _on_peer_disconnected limpa peer 5")

	# (c) Pings taticos de espectador, isolamento contra rivais e bloqueio em FFA
	gm.setup_match(_team_configs([0, 0, 0, 1, 1, 1], [false, false, false, false, false, false], [1, 2, 5, 3, 4, 6]))
	gm.network.net_mode = NetworkManagerScript.NetMode.HOST
	gm.network.transport_mode = NetworkManagerScript.TransportMode.WEBRTC
	gm.network.active_session_id = 7777
	gm._active_net_session_id = 7777
	gm.network._room_peers.clear()
	gm.network._peer_order.clear()
	for p_reg: int in [1, 2, 3, 4, 5, 6]:
		gm.network._peer_order.append(p_reg)
		gm.network._room_peers[p_reg] = {"peer_id": p_reg, "name": "P%d" % p_reg, "is_host": (p_reg == 1), "status": "connected"}

	_check(bool(gm.handle_player_bankruptcy(1, 3, true)), "c: jogador 1 (peer 2) vira espectador na Equipe 0")
	_received_pings.clear()
	gm.network.clear_tactical_ping_dispatches()
	gm._on_network_client_action(2, 7777, "tactical_ping", {"tile_idx": 3, "ping_type": "focus"})
	var spec_targets_1: Array[int] = gm.network.last_tactical_ping_targets.duplicate()
	_check(spec_targets_1 == [5], "c: ping de espectador peer 2 entrega apenas ao aliado remoto [5] (recebido: %s)" % [str(spec_targets_1)])
	_check(not (3 in spec_targets_1) and not (4 in spec_targets_1) and not (6 in spec_targets_1), "c: zero vazamento para rivais [3, 4, 6]")
	_check(_received_pings.size() == 1 and int(_received_pings[0].get("sender_player_id", -1)) == 1, "c: Host aliado (Equipe 0) recebeu ping do espectador 1")

	_check(bool(gm.handle_player_bankruptcy(0, 3, true)), "c: Host (jogador 0, peer 1) vira espectador na Equipe 0 com aliado 2 vivo")
	_received_pings.clear()
	gm.network.clear_tactical_ping_dispatches()
	var host_spec_sent: bool = bool(gm.send_tactical_ping(1, "buy"))
	_check(host_spec_sent, "c: Host espectador com aliado vivo envia ping tatico com sucesso")
	var host_spec_targets: Array[int] = gm.network.last_tactical_ping_targets.duplicate()
	_check(host_spec_targets.size() == 2 and (2 in host_spec_targets) and (5 in host_spec_targets), "c: ping do Host espectador alcanca apenas aliados [2, 5] (recebido: %s)" % [str(host_spec_targets)])
	_check(not (3 in host_spec_targets) and not (4 in host_spec_targets) and not (6 in host_spec_targets), "c: ping do Host espectador nao vaza para rivais")

	# Filtro allowed_team_peers em NetworkManager
	var raw_targets: Array[int] = [2, 3, 4, 5]
	var allowed_peers: Array[int] = [2, 5]
	var filtered_net: Array[int] = gm.network.send_tactical_ping_to_peers(raw_targets, 7777, 0, 1, "save", allowed_peers)
	_check(filtered_net == [2, 5], "c: NetworkManager.send_tactical_ping_to_peers filtra estritamente por allowed_team_peers")
	var compat_targets: Array[int] = [2, 3]
	var compat_net: Array[int] = gm.network.send_tactical_ping_to_peers(compat_targets, 7777, 0, 1, "buy")
	_check(compat_net == [2, 3], "c: compatibilidade de 5 argumentos preservada em send_tactical_ping_to_peers")

	# Equipe totalmente falida em 2x2x2 nao envia ping
	gm.setup_match(_team_configs([0, 0, 1, 1, 2, 2], [false, false, false, false, false, false], [1, 2, 3, 4, 5, 6]))
	gm.network.active_session_id = 8888
	gm._active_net_session_id = 8888
	_check(bool(gm.handle_player_bankruptcy(2, 4, false)), "c: Equipe 1 falida por completo em 2x2x2")
	gm.network.clear_tactical_ping_dispatches()
	_received_pings.clear()
	gm._on_network_client_action(3, 8888, "tactical_ping", {"tile_idx": 1, "ping_type": "block"})
	_check(gm.network.get_tactical_ping_dispatches().is_empty() and _received_pings.is_empty(), "c: espectador sem aliado vivo nao pode enviar ping")

	gm.network._ws = null
	gm.network.disconnect_network("")
	gm.network.set_process(true)

	# Bloqueio em FFA
	gm.setup_match(_ffa_configs(3, false))
	_check(bool(gm.handle_player_bankruptcy(0, 1, false)), "c(FFA): jogador 0 entrou como espectador")
	_check(not bool(gm._can_player_send_tactical_ping(0)), "c(FFA): _can_player_send_tactical_ping(0) == false")
	_check(not bool(gm.send_tactical_ping(1, "buy", 0)), "c(FFA): send_tactical_ping de espectador retorna false")

	# (d) hud_state_synced, snapshot de rede e modo somente leitura em _build_deed_inspection_info
	gm.setup_match(_team_configs([0, 0, 1, 1], [false, true, true, true], [1, 0, 0, 0]))
	_give_property(gm, 1, 1, 0)
	_check(bool(gm.handle_player_bankruptcy(0, 2, true)), "d: humano local falido individualmente em 2x2 com bot aliado")
	_check(bool(gm.is_local_player_spectator()), "d: is_local_player_spectator() == true")
	_check((_last_hud.get("spectators", []) as Array) == [0], "d: hud_state_synced['spectators'] == [0]")
	_check(bool(_last_hud.get("is_local_spectator", false)), "d: hud_state_synced['is_local_spectator'] == true")
	_check(int(_last_hud.get("local_player_id", -1)) == 0, "d: hud_state_synced['local_player_id'] == 0")
	_check(_last_hud.has("current_tile_index") and _last_hud.has("current_tile_type") and _last_hud.has("current_tile_owner_id") and _last_hud.has("current_tile_name"), "d: hud_state_synced inclui metadados da casa atual")
	var allies_snap: Array = _last_hud.get("spectator_allies", []) as Array
	_check(allies_snap.size() == 1 and str((allies_snap[0] as Dictionary).get("name", "")).ends_with("[BOT]"), "d: spectator_allies lista bot aliado com [BOT]")

	var deed_info: Dictionary = gm._build_deed_inspection_info(1)
	_check(bool(deed_info.get("is_read_only_spectator", false)), "d: _build_deed_inspection_info marca is_read_only_spectator == true")
	_check(bool(deed_info.get("can_spectator_ping", false)), "d: _build_deed_inspection_info marca can_spectator_ping == true em times com aliado vivo")
	for ro_flag: String in ["is_owner_active", "can_buy_tile", "can_build", "can_sell_building", "can_mortgage", "can_offer_in_trade", "can_propose_trade", "can_open_build_cart", "can_auction_owned"]:
		_check(not bool(deed_info.get(ro_flag, true)), "d: flag de escrita '%s' forcada para false em modo espectador" % ro_flag)

	var net_snap: Dictionary = gm._build_network_snapshot()
	_check((net_snap.get("spectators", []) as Array) == [0], "d: _build_network_snapshot inclui spectators")
	gm._spectator_players.clear()
	gm._apply_network_snapshot(net_snap, false)
	_check(gm.get_spectator_players() == [0], "d: _apply_network_snapshot restaura _spectator_players")
