extends SceneTree

const GameManagerScript = preload("res://core/GameManager.gd")

var _failures: Array[String] = []
var _last_synced: Dictionary = {}


func _initialize() -> void:
	var gm: GameManagerScript = GameManagerScript.new()
	gm.name = "GameManagerAuctionQA"
	root.add_child(gm)
	await process_frame
	gm.achievements_file_path = "user://qa_auction_trophies.json"
	gm.autosave_file_path = "user://qa_auction_autosave.json"
	for node_name: String in ["board_view", "hud", "setup_screen"]:
		var n: Node = gm.get(node_name) as Node
		if n != null:
			gm.set(node_name, null)
			if n.get_parent() != null:
				n.get_parent().remove_child(n)
			n.free()
	gm.auction_state_synced.connect(func(data: Dictionary) -> void: _last_synced = data)

	_run(gm)

	if _failures.is_empty():
		print("AUCTION SYSTEM TESTS PASSED")
		quit(0)
	else:
		for f: String in _failures:
			print("AUCTION QA FAIL: " + f)
		quit(1)


func _check(cond: bool, label: String) -> void:
	if not cond:
		_failures.append(label)


func _configs(count: int, teams: bool) -> Array[Dictionary]:
	var colors: Array[String] = ["#E11D48", "#10B981", "#FACC15", "#2563EB"]
	var out: Array[Dictionary] = []
	for i: int in range(count):
		out.append(
			{
				"name": "Bot%d" % (i + 1),
				"is_bot": true,
				"peer_id": 0,
				"pawn_id": "cuia",
				"pawn_name": "Peão",
				"pawn_code": "CU",
				"color_hex": colors[i % colors.size()],
				"team_id": (i % 2) if teams else -1,
				"team_name": ("Time %d" % (i % 2)) if teams else "",
				"team_color_hex": colors[i % 2] if teams else ""
			}
		)
	return out


func _free_tile(gm: GameManagerScript) -> int:
	for i: int in range(gm.tiles.size()):
		var t_type: String = str(gm.tiles[i].get("type", ""))
		if (t_type == "PROPERTY" or t_type == "COMPANY") and not gm.property_owners.has(i):
			return i
	return -1


func _run(gm: GameManagerScript) -> void:
	gm.set_rules_mode("dynamic")
	gm.setup_match(_configs(3, false))
	var tile_idx: int = _free_tile(gm)
	_check(tile_idx >= 0, "existe lote livre")
	var price: int = int(gm.tiles[tile_idx].get("price", 100))
	_check(gm.start_periodic_land_auction(tile_idx), "leilão inicia")
	_check(
		int(gm._auction_state.get("min_bid", 0)) == floori(float(price) * 0.5),
		"lance inicial = floori(50%)"
	)
	_check(
		is_equal_approx(float(_last_synced.get("time_remaining_seconds", -1.0)), 5.0),
		"relógio inicia em 5s"
	)
	for key: String in [
		"property_id",
		"current_bid",
		"highest_bidder_id",
		"time_remaining_seconds",
		"is_allied_winning"
	]:
		_check(_last_synced.has(key), "payload contém " + key)

	var ids: Array[int] = []
	for p: Dictionary in gm.players:
		ids.append(int(p["id"]))
	var opening: int = int(gm._auction_state["min_bid"])
	gm._process(3.0)
	_check(float(gm._auction_state["time_remaining_seconds"]) < 2.5, "relógio decresce")
	gm.submit_auction_bid(ids[1], opening)
	_check(
		is_equal_approx(float(gm._auction_state["time_remaining_seconds"]), 5.0),
		"lance válido reinicia relógio para 5s"
	)
	var before_cur: int = int(gm._auction_state["current_bid"])
	gm.submit_auction_bid(ids[1], before_cur + 20)
	_check(int(gm._auction_state["current_bid"]) == before_cur, "líder não cobre a si mesmo")
	gm._process(2.0)
	gm.submit_auction_bid(ids[2], opening + 20)
	_check(
		int(gm._auction_state["highest_bidder_id"]) == ids[2],
		"lance +20 aceito fora de ordem de turno"
	)
	_check(
		is_equal_approx(float(gm._auction_state["time_remaining_seconds"]), 5.0),
		"anti-snipe reinicia 5s"
	)

	var money_before: int = int((gm._get_player_by_id(ids[2]))["money"])
	var winning: int = int(gm._auction_state["current_bid"])
	gm._process(5.1)
	_check(not gm._is_auction_active(), "relógio zerado encerra leilão")
	_check(gm.property_owners.get(tile_idx, -1) == ids[2], "posse transferida ao vencedor")
	_check(
		int((gm._get_player_by_id(ids[2]))["money"]) == money_before - winning,
		"saldo debitado exatamente"
	)

	# Proteção de equipe 2x2
	gm.setup_match(_configs(4, true))
	var t2: int = _free_tile(gm)
	_check(gm.start_periodic_land_auction(t2), "leilão em equipes inicia")
	var pids: Array[int] = []
	for p2: Dictionary in gm.players:
		pids.append(int(p2["id"]))
	gm.submit_auction_bid(pids[0], int(gm._auction_state["min_bid"]))
	var allied_id: int = -1
	for pid: int in pids:
		if pid != pids[0] and gm.are_allied_players(pid, pids[0]):
			allied_id = pid
	_check(allied_id >= 0, "aliado existe")
	var bid_now: int = int(gm._auction_state["current_bid"])
	gm.submit_auction_bid(allied_id, bid_now + 20)
	_check(int(gm._auction_state["current_bid"]) == bid_now, "aliado não cobre lance do time")
	gm.pass_auction_turn(allied_id)
	_check(gm._is_auction_bidder_eligible(allied_id), "aliado não passa quando equipe lidera")
	_check(
		(
			bool(gm._build_auction_payload().get("is_allied_winning", false))
			== gm._auction_side_is_winning(gm._get_auction_current_bidder_id())
		),
		"is_allied_winning coerente"
	)

	# Humano solo vs bots: nunca age nem exibe foco como bot, e token re-agenda sem duplicar
	var solo_cfgs: Array[Dictionary] = _configs(3, false)
	solo_cfgs[0]["name"] = "Humano"
	solo_cfgs[0]["is_bot"] = false
	gm.setup_match(solo_cfgs)
	var t_solo: int = _free_tile(gm)
	_check(gm.start_periodic_land_auction(t_solo), "leilão solo inicia")
	var human_id: int = int(gm.players[0]["id"])
	var elig_solo: Array = gm._auction_state.get("eligible_ids", []) as Array
	for idx_e: int in range(elig_solo.size()):
		if int(elig_solo[idx_e]) != human_id:
			gm._auction_state["turn_bidder_index"] = idx_e
			break
	_check(gm._get_human_auction_actor_id() == human_id, "humano solo nunca age como bot")
	var viewer_view: Dictionary = gm._auction_state_for_viewer(gm._get_auction_viewer_player_id())
	var viewer_elig: Array = viewer_view.get("eligible_ids", []) as Array
	var viewer_focus: int = int(viewer_view.get("turn_bidder_index", -1))
	_check(
		viewer_focus >= 0 and int(viewer_elig[viewer_focus]) == human_id,
		"viewer solo aponta turn_bidder_index para humano"
	)
	var tok_before: int = gm._auction_bot_token
	gm._maybe_step_auction_bot()
	_check(gm._auction_bot_token > tok_before, "bot token incrementa ao re-agendar")

	# Sem lances: expira sem venda
	gm.setup_match(_configs(3, false))
	var t3: int = _free_tile(gm)
	gm.start_periodic_land_auction(t3)
	gm._process(5.1)
	_check(
		not gm._is_auction_active() and not gm.property_owners.has(t3),
		"sem lances o lote permanece livre"
	)

	# T11: Regra de partida (0/3/5), colisão com 20 de Setembro, 0 lotes livres, cliente de rede
	gm.set_rules_mode("classic")
	_check(
		int(gm.get_house_rules().get("auction_interval_rounds", -1)) == 0,
		"Clássico tem padrão 0 (desligado)"
	)
	gm.setup_match(_configs(3, false))
	for _r_i: int in range(2):
		for p_c: Dictionary in gm.players:
			gm._advance_round_if_complete(int(p_c["id"]))
	_check(not gm._pending_periodic_auction, "intervalo 0 nunca agenda leilão periódico")

	gm.set_rules_mode("dynamic")
	gm.set_house_rules({"auction_interval_rounds": 5})
	gm.setup_match(_configs(3, false))
	_check(gm.get_next_periodic_auction_round() == 5, "próximo leilão na rodada 5")
	for _r_step: int in range(4):
		for p_d: Dictionary in gm.players:
			gm._advance_round_if_complete(int(p_d["id"]))
	_check(gm.current_round == 5 and gm._pending_periodic_auction, "intervalo 5 agenda na rodada 5")
	_check(
		not gm._is_auction_active(),
		"20 de Setembro não duplica leilão quando periódico já está pendente"
	)
	gm._trigger_20_setembro_event(gm.players[0], 20)
	_check(
		not gm._is_auction_active(), "20 de Setembro cai para rateio quando periódico está pendente"
	)

	# Sem lote livre -> não agenda
	gm.setup_match(_configs(3, false))
	gm.set_house_rules({"auction_interval_rounds": 3})
	for ti: int in range(gm.tiles.size()):
		var tt: String = str(gm.tiles[ti].get("type", ""))
		if tt == "PROPERTY" or tt == "COMPANY":
			gm.property_owners[ti] = int(gm.players[0]["id"])
	_check(gm.get_next_periodic_auction_round() == 0, "sem lote livre next_auction_round == 0")
	for _r_j: int in range(2):
		for p_f: Dictionary in gm.players:
			gm._advance_round_if_complete(int(p_f["id"]))
	_check(not gm._pending_periodic_auction, "sem lote livre não agenda leilão periódico")

	# Cliente de rede nunca inicia leilão local
	gm.setup_match(_configs(3, false))
	gm._applying_remote_state = true
	for _r_k: int in range(2):
		for p_r: Dictionary in gm.players:
			gm._advance_round_if_complete(int(p_r["id"]))
	_check(not gm._pending_periodic_auction, "cliente/aplicação remota não agenda leilão local")
	gm._applying_remote_state = false
