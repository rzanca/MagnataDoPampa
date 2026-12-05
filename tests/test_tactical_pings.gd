extends SceneTree

const GameManagerScript = preload("res://core/GameManager.gd")
const NetworkManagerScript = preload("res://core/NetworkManager.gd")
const BotAIScript = preload("res://core/BotAI.gd")
const Board3DScript = preload("res://entities/Board3D.gd")

var _failures: Array[String] = []
var _last_hud: Dictionary = {}
var _received_pings: Array[Dictionary] = []

func _initialize() -> void:
	var gm: GameManagerScript = GameManagerScript.new()
	gm.name = "GameManagerTacticalPingsQA"
	root.add_child(gm)
	await process_frame
	gm.achievements_file_path = "user://qa_tp_trophies.json"
	gm.autosave_file_path = "user://qa_tp_autosave.json"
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

	await _run(gm)

	if gm.network != null:
		gm.network._ws = null
		gm.network.disconnect_network("")
		gm.network.set_process(true)
	if gm.get_parent() != null:
		gm.get_parent().remove_child(gm)
	gm.free()

	if _failures.is_empty():
		print("TACTICAL PINGS TESTS PASSED")
		quit(0)
	else:
		for f: String in _failures:
			print("TACTICAL PINGS QA FAIL: " + f)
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

func _ffa_configs(count: int) -> Array[Dictionary]:
	var colors: Array[String] = ["#E11D48", "#10B981", "#FACC15", "#2563EB"]
	var out: Array[Dictionary] = []
	for i: int in range(count):
		out.append({
			"name": "Estanceiro %d" % (i + 1),
			"is_bot": false,
			"peer_id": 1,
			"pawn_id": "cuia",
			"pawn_name": "Cuia",
			"pawn_code": "CU",
			"color_hex": colors[i % colors.size()],
			"team_id": -1,
			"team_name": "",
			"team_color_hex": ""
		})
	return out

func _team_configs(team_ids: Array[int], all_humans: bool = true, peer_ids: Array[int] = []) -> Array[Dictionary]:
	var team_colors: Dictionary[int, String] = {
		0: "#E11D48",
		1: "#2563EB",
		2: "#10B981"
	}
	var out: Array[Dictionary] = []
	for i: int in range(team_ids.size()):
		var tid: int = team_ids[i]
		var pid_net: int = 1
		if i < peer_ids.size():
			pid_net = peer_ids[i]
		var is_bot: bool = (not all_humans) and (i % 2 == 1)
		out.append({
			"name": "Jogador %d" % (i + 1),
			"is_bot": is_bot,
			"peer_id": 0 if is_bot else pid_net,
			"pawn_id": "cuia",
			"pawn_name": "Cuia",
			"pawn_code": "CU",
			"color_hex": str(team_colors.get(tid, "#D4A017")),
			"team_id": tid,
			"team_name": "Equipe %d" % (tid + 1),
			"team_color_hex": str(team_colors.get(tid, "#D4A017"))
		})
	return out

func _run(gm: GameManagerScript) -> void:
	# (a) Bloqueio FFA
	_received_pings.clear()
	gm.setup_match(_ffa_configs(3))
	gm._sync_hud()
	_check(not bool(gm.is_team_mode()), "a: FFA is_team_mode() == false")
	_check(not bool(_last_hud.get("is_team_mode", true)), "a: FFA hud_state_synced['is_team_mode'] == false")
	_check(not bool(gm.send_tactical_ping(1, "buy")), "a: FFA send_tactical_ping retorna false")
	_check(_received_pings.is_empty(), "a: FFA nenhum tactical_ping_received emitido")

	# (b) Emissao correta em 2x2, 3x3 e 2x2x2
	var team_cases: Array[Dictionary] = [
		{"expected_mode": "2v2", "teams": [0, 0, 1, 1]},
		{"expected_mode": "3v3", "teams": [0, 0, 0, 1, 1, 1]},
		{"expected_mode": "2v2v2", "teams": [0, 0, 1, 1, 2, 2]}
	]
	var valid_pings: Array[String] = ["block", "buy", "save", "focus"]
	for tc: Dictionary in team_cases:
		var exp_mode: String = str(tc["expected_mode"])
		var raw_teams: Array = tc["teams"] as Array
		var typed_teams: Array[int] = []
		for t_val: Variant in raw_teams:
			typed_teams.append(int(t_val))
		_received_pings.clear()
		gm.setup_match(_team_configs(typed_teams, true))
		gm._sync_hud()
		_check(str(gm.get_team_mode()) == exp_mode, "b(%s): get_team_mode() == %s" % [exp_mode, exp_mode])
		_check(bool(gm.is_team_mode()), "b(%s): is_team_mode() == true" % exp_mode)
		_check(bool(_last_hud.get("is_team_mode", false)), "b(%s): hud_state_synced['is_team_mode'] == true" % exp_mode)
		for p_type: String in valid_pings:
			var ok_ping: bool = bool(gm.send_tactical_ping(1, p_type))
			_check(ok_ping, "b(%s): send_tactical_ping(1, '%s') == true" % [exp_mode, p_type])
		_check(_received_pings.size() == valid_pings.size(), "b(%s): 4 sinais locais recebidos" % exp_mode)
		_check(not bool(gm.send_tactical_ping(1, "invalid_ping")), "b(%s): ping_type invalido retorna false" % exp_mode)
		_check(not bool(gm.send_tactical_ping(-1, "buy")), "b(%s): tile_idx -1 retorna false" % exp_mode)
		_check(not bool(gm.send_tactical_ping(gm.tiles.size(), "buy")), "b(%s): tile_idx fora do intervalo retorna false" % exp_mode)

	# (c) Isolamento rigoroso de pacotes (Sigilo Tatico)
	var net_teams: Array[int] = [0, 0, 1, 1]
	var net_peers: Array[int] = [1, 2, 3, 4]
	gm.setup_match(_team_configs(net_teams, true, net_peers))
	gm.network.set_process(false)
	gm.network._ws = WebSocketPeer.new()
	gm.network.net_mode = NetworkManagerScript.NetMode.HOST
	gm.network.transport_mode = NetworkManagerScript.TransportMode.WEBRTC
	gm.network.active_session_id = 1234
	gm._active_net_session_id = 1234
	gm.network.clear_tactical_ping_dispatches()

	_received_pings.clear()
	var host_sent: bool = bool(gm.send_tactical_ping(1, "buy"))
	_check(host_sent, "c: Host (Equipe 0, peer 1) envia ping com sucesso")
	var targets_t0: Array[int] = gm.network.last_tactical_ping_targets.duplicate()
	_check(targets_t0 == [2], "c: Equipe 0 envia apenas para [2] (recebido: %s)" % [str(targets_t0)])
	_check(not (3 in targets_t0) and not (4 in targets_t0), "c: Equipe 0 nao vaza para peers 3/4")
	_check(_received_pings.size() == 1 and int(_received_pings[0]["sender_player_id"]) == 0, "c: Host local (Equipe 0) recebe tactical_ping_received da Equipe 0")

	_received_pings.clear()
	gm.network.clear_tactical_ping_dispatches()
	gm._on_network_client_action(3, 1234, "tactical_ping", {"tile_idx": 3, "ping_type": "block"})
	var targets_t1: Array[int] = gm.network.last_tactical_ping_targets.duplicate()
	_check(targets_t1 == [4], "c: Equipe 1 (peer 3) envia apenas para [4] (recebido: %s)" % [str(targets_t1)])
	_check(not (1 in targets_t1) and not (2 in targets_t1), "c: Equipe 1 nao vaza para peers 1/2")
	_check(_received_pings.is_empty(), "c: Host local (Equipe 0) NAO recebe tactical_ping_received da Equipe 1")

	gm.network._ws = null
	gm.network.disconnect_network("")
	gm.network.set_process(true)

	# (d) Heuristica de Bot aliado e sigilo [BOT]
	var bot_ai: BotAIScript = BotAIScript.new()
	var sim_tiles: Array[Dictionary] = [
		{"type": "START", "name": "Galpao"},
		{"type": "PROPERTY", "name": "Estancia A", "group": "pampa", "price": 200},
		{"type": "PROPERTY", "name": "Estancia B", "group": "pampa", "price": 200}
	]
	var bot_player_low: Dictionary = {
		"id": 1,
		"money": 600,
		"bot_profile": BotAIScript.PROFILE_CONSERVADOR
	}
	var base_board: Dictionary = {
		"tiles": sim_tiles,
		"property_owners": {},
		"player_teams": {0: 0, 1: 0, 2: 1, 3: 1},
		"team_tactical_pings": {}
	}
	_check(not bool(bot_ai.should_buy_property(bot_player_low, sim_tiles[1], 1, base_board)), "d: Conservador sem ping nao compra com folga de 400")

	var buy_board: Dictionary = base_board.duplicate(true)
	buy_board["team_tactical_pings"] = {0: [{"tile_idx": 1, "ping_type": "buy", "sender_id": 0, "round": 1}]}
	_check(bool(bot_ai.should_buy_property(bot_player_low, sim_tiles[1], 1, buy_board)), "d: Ping 'buy' na equipe incentiva compra do Bot aliado")

	var block_board: Dictionary = base_board.duplicate(true)
	block_board["team_tactical_pings"] = {0: [{"tile_idx": 1, "ping_type": "block", "sender_id": 0, "round": 1}]}
	_check(bool(bot_ai.should_buy_property(bot_player_low, sim_tiles[1], 1, block_board)), "d: Ping 'block' na equipe incentiva bloqueio do Bot aliado")

	var bot_player_mid: Dictionary = {
		"id": 1,
		"money": 800,
		"bot_profile": BotAIScript.PROFILE_CONSERVADOR
	}
	_check(bool(bot_ai.should_buy_property(bot_player_mid, sim_tiles[1], 1, base_board)), "d: Conservador sem 'save' compra com folga de 600")
	var save_board: Dictionary = base_board.duplicate(true)
	save_board["team_tactical_pings"] = {0: [{"tile_idx": 2, "ping_type": "save", "sender_id": 0, "round": 1}]}
	_check(not bool(bot_ai.should_buy_property(bot_player_mid, sim_tiles[1], 1, save_board)), "d: Ping 'save' na equipe aumenta reserva/cautela do Bot aliado")

	gm.setup_match(_team_configs([0, 0, 1, 1], false))
	gm._sync_hud()
	var net_snap: Dictionary = gm._build_network_snapshot()
	var snap_players: Array = net_snap.get("players", []) as Array
	var all_profiles_hidden: bool = true
	for sp_var: Variant in snap_players:
		if sp_var is Dictionary:
			if str((sp_var as Dictionary).get("bot_profile", "")) != "":
				all_profiles_hidden = false
	_check(all_profiles_hidden, "d: _build_network_snapshot zera bot_profile de todos os jogadores")
	var snap_json: String = JSON.stringify(net_snap)
	var hud_json: String = JSON.stringify(_last_hud)
	for prof_name: String in BotAIScript.ALL_PROFILES:
		_check(snap_json.find(prof_name) == -1, "d: snapshot nao expoe perfil interno %s" % prof_name)
		_check(hud_json.find(prof_name) == -1, "d: hud_state_synced nao expoe perfil interno %s" % prof_name)

	# (e) Spawn e desalocacao em Board3D sem vazamento de nos
	var board: Board3DScript = Board3DScript.new()
	board.name = "Board3DTacticalPingsQA"
	root.add_child(board)
	await process_frame
	board.build_board(gm.tiles)
	board.spawn_tactical_ping(1, "focus", Color("#D4A017"), 0.25)
	var spawned_nodes: Array[Node] = get_nodes_in_group("tactical_ping_fx")
	_check(spawned_nodes.size() == 1, "e: tactical_ping_fx spawnou exatamente 1 no na SceneTree")
	if not spawned_nodes.is_empty():
		_check(spawned_nodes[0].name.begins_with("TacticalPingFX_1"), "e: nome do no spawnado eh TacticalPingFX_1")
	await create_timer(0.50).timeout
	await process_frame
	_check(get_nodes_in_group("tactical_ping_fx").is_empty(), "e: tactical_ping_fx vazio apos 0.50s (zero vazamento)")
	if board.get_parent() != null:
		board.get_parent().remove_child(board)
	board.free()

	# (f) Verificacao estatica de governanca UI
	var hud_file: FileAccess = FileAccess.open("res://ui/GameHUD.gd", FileAccess.READ)
	_check(hud_file != null, "f: conseguiu abrir res://ui/GameHUD.gd")
	if hud_file != null:
		var hud_src: String = hud_file.get_as_text()
		hud_file.close()
		_check(hud_src.find("PlatformConfig") == -1, "f: GameHUD.gd nao referencia PlatformConfig")
		_check(hud_src.find("PlatformProfileAdapter.resolve_is_mobile") != -1, "f: GameHUD.gd usa PlatformProfileAdapter.resolve_is_mobile")
