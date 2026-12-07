extends SceneTree

const GameManagerScript = preload("res://core/GameManager.gd")
const BotAIScript = preload("res://core/BotAI.gd")
const TradeAndAuctionHelper = preload("res://ui/shared/TradeAndAuctionHelper.gd")

var _failures: Array[String] = []
var _last_hud: Dictionary = {}
var _logged_events: Array[String] = []
var _trade_events: Array[Dictionary] = []

func _initialize() -> void:
	var gm: GameManagerScript = GameManagerScript.new()
	gm.name = "GameManagerPassePorteiraQA"
	root.add_child(gm)
	await process_frame
	gm.achievements_file_path = "user://qa_passe_porteira_trophies.json"
	gm.autosave_file_path = "user://qa_passe_porteira_autosave.json"
	for node_name: String in ["board_view", "hud", "setup_screen"]:
		var n: Node = gm.get(node_name)
		if n != null:
			gm.set(node_name, null)
			if n.get_parent() != null:
				n.get_parent().remove_child(n)
			n.free()
	gm.hud_state_synced.connect(func(data: Dictionary) -> void: _last_hud = data)
	gm.match_event_logged.connect(func(msg: String) -> void: _logged_events.append(msg))
	gm.trade_multi_executed.connect(_on_trade_multi_executed)

	await _run(gm)

	if gm.get_parent() != null:
		gm.get_parent().remove_child(gm)
	gm.free()

	if _failures.is_empty():
		print("PASSE PORTEIRA TESTS PASSED")
		quit(0)
	else:
		for f: String in _failures:
			print("PASSE PORTEIRA QA FAIL: " + f)
		quit(1)

func _on_trade_multi_executed(
	sender_id: int,
	target_id: int,
	offer_tiles: Array[int],
	request_tiles: Array[int],
	cash_delta: int,
	partnership: bool,
	offer_passes: int,
	request_passes: int
) -> void:
	_trade_events.append({
		"sender_id": sender_id,
		"target_id": target_id,
		"offer_tiles": offer_tiles.duplicate(),
		"request_tiles": request_tiles.duplicate(),
		"cash_delta": cash_delta,
		"partnership": partnership,
		"offer_passes": offer_passes,
		"request_passes": request_passes
	})

func _check(cond: bool, label: String) -> void:
	if not cond:
		_failures.append(label)

func _configs(count: int, all_humans: bool = true) -> Array[Dictionary]:
	var colors: Array[String] = ["#E11D48", "#10B981", "#FACC15", "#2563EB"]
	var out: Array[Dictionary] = []
	for i: int in range(count):
		var is_bot: bool = (not all_humans) and (i > 0)
		out.append({
			"name": "Estanceiro%d" % (i + 1),
			"is_bot": is_bot,
			"peer_id": 0 if is_bot else 1,
			"pawn_id": "cuia",
			"pawn_name": "Cuia",
			"pawn_code": "CU",
			"color_hex": colors[i % colors.size()],
			"team_id": -1,
			"team_name": "",
			"team_color_hex": ""
		})
	return out

func _find_property_tiles(gm: GameManagerScript) -> Array[int]:
	var out: Array[int] = []
	for i: int in range(gm.tiles.size()):
		if str(gm.tiles[i].get("type", "")) == "PROPERTY":
			out.append(i)
	out.sort_custom(func(a: int, b: int) -> bool:
		return int(gm.tiles[a].get("price", 0)) < int(gm.tiles[b].get("price", 0))
	)
	return out

func _assign_tile_owner(gm: GameManagerScript, tile_idx: int, owner_id: int) -> void:
	for p: Dictionary in gm.players:
		(p["properties"] as Array).erase(tile_idx)
	var owner_p: Dictionary = gm._get_player_by_id(owner_id)
	if not owner_p.is_empty():
		var props: Array = owner_p["properties"]
		if not (tile_idx in props):
			props.append(tile_idx)
		gm.property_owners[tile_idx] = owner_id
	gm.property_buildings.erase(tile_idx)
	gm.mortgaged_tiles.erase(tile_idx)

func _run(gm: GameManagerScript) -> void:
	# (a) Concessao na Parceria Campeira (Estancia Dinamica)
	gm.set_rules_mode("dynamic")
	gm.setup_match(_configs(3, true))
	gm.current_player_index = 0
	gm.current_state = gm.TurnState.MANAGEMENT
	var props: Array[int] = _find_property_tiles(gm)
	_check(props.size() >= 6, "a: tabuleiro possui propriedades suficientes")
	var t_a: int = props[0]
	var t_b: int = props[1]
	var p0_id: int = int(gm.players[0]["id"])
	var p1_id: int = int(gm.players[1]["id"])
	_assign_tile_owner(gm, t_a, p0_id)
	_assign_tile_owner(gm, t_b, p1_id)
	var val_a: int = int(gm.tiles[t_a].get("price", 0))
	var val_b: int = int(gm.tiles[t_b].get("price", 0))
	var cash_eq: int = val_b - val_a
	_logged_events.clear()
	var off_a: Array[int] = [t_a]
	var req_b: Array[int] = [t_b]
	var ok_partner: bool = bool(gm.execute_trade_multi(p1_id, off_a, req_b, cash_eq, true))
	_check(ok_partner and not gm._pending_trade_offer.is_empty(), "a: execute_trade_multi com partnership=true cria oferta")
	var offer_id_a: int = int(gm._pending_trade_offer.get("offer_id", -1))
	gm.respond_to_trade_offer(offer_id_a, true)
	_check(int(gm.players[0].get("passes_porteira", -1)) == 2, "a: remetente recebeu +2 passes_porteira")
	_check(int(gm.players[1].get("passes_porteira", -1)) == 2, "a: destinatario recebeu +2 passes_porteira")
	var found_partner_log: bool = false
	for ev: String in _logged_events:
		if ev.find("🤝 Parceria Campeira firmada: cada estanceiro recebeu 2 Passes de Porteira!") >= 0:
			found_partner_log = true
			break
	_check(found_partner_log, "a: match_event_logged registrou concessao dos 2 Passes de Porteira")

	# (b) Bloqueio fora da Estancia Dinamica (classic e express)
	for blocked_mode: String in ["classic", "express"]:
		gm.set_rules_mode(blocked_mode)
		gm.setup_match(_configs(3, true))
		gm.current_player_index = 0
		gm.current_state = gm.TurnState.MANAGEMENT
		_check(not bool(gm.is_passe_porteira_enabled()), "b(%s): is_passe_porteira_enabled() == false" % blocked_mode)
		_assign_tile_owner(gm, t_a, p0_id)
		_assign_tile_owner(gm, t_b, p1_id)
		var ok_blk_p: bool = bool(gm.execute_trade_multi(p1_id, off_a, req_b, cash_eq, true))
		_check(ok_blk_p, "b(%s): parceria sem passes conclui normalmente" % blocked_mode)
		gm.respond_to_trade_offer(int(gm._pending_trade_offer.get("offer_id", -1)), true)
		_check(int(gm.players[0].get("passes_porteira", -1)) == 0 and int(gm.players[1].get("passes_porteira", -1)) == 0, "b(%s): Parceria Campeira mantem passes_porteira == 0" % blocked_mode)
		_check(not bool(gm.use_passe_porteira()), "b(%s): use_passe_porteira() retorna false" % blocked_mode)
		gm.players[0]["passes_porteira"] = 2
		gm.players[1]["passes_porteira"] = 2
		_check(not bool(gm.execute_trade_multi(p1_id, off_a, req_b, cash_eq, false, 1, 0)), "b(%s): execute_trade_multi bloqueia offer_passes > 0" % blocked_mode)
		_check(not bool(gm.execute_trade_multi(p1_id, off_a, req_b, cash_eq, false, 0, 1)), "b(%s): execute_trade_multi bloqueia request_passes > 0" % blocked_mode)

	# (c) Anulacao de aluguel rival e opcao de pagar (Estancia Dinamica)
	gm.set_rules_mode("dynamic")
	gm.setup_match(_configs(3, true))
	var t_rent: int = props[2]
	_assign_tile_owner(gm, t_rent, p1_id)
	gm.players[0]["passes_porteira"] = 2
	gm.current_player_index = 0
	gm.players[0]["position"] = t_rent
	var p0_money_before: int = int(gm.players[0]["money"])
	var p1_money_before: int = int(gm.players[1]["money"])
	_logged_events.clear()
	await gm.evaluate_tile(gm.players[0], gm.tiles[t_rent], t_rent, 7)
	_check(bool(gm.can_use_passe_porteira()), "c: can_use_passe_porteira() == true apos cair em propriedade rival")
	_check(bool(_last_hud.get("can_use_passe_porteira", false)), "c: _last_hud['can_use_passe_porteira'] == true")
	_check(bool(gm.use_passe_porteira()), "c: use_passe_porteira() retorna true")
	_check(int(gm.players[0].get("passes_porteira", -1)) == 1, "c: decrementou 1 ficha (restam 1)")
	_check(int(gm.players[0]["money"]) == p0_money_before and int(gm.players[1]["money"]) == p1_money_before, "c: saldos de inquilino e dono intactos")
	var found_use_log: bool = false
	for ev: String in _logged_events:
		if ev.find("utilizou 1 Passe de Porteira") >= 0:
			found_use_log = true
			break
	_check(found_use_log, "c: match_event_logged registrou uso do Passe de Porteira")
	_check(gm.current_state == gm.TurnState.MANAGEMENT, "c: transita para TurnState.MANAGEMENT apos usar Passe")

	# Opcao de pagar aluguel pendente (pay_pending_rent)
	await gm.evaluate_tile(gm.players[0], gm.tiles[t_rent], t_rent, 7)
	_check(bool(gm.can_use_passe_porteira()), "c: nova queda entra em estado pendente com 1 Passe restante")
	var expected_rent: int = int(gm._pending_rent_charge.get("rent_amount", 0))
	_check(expected_rent > 0, "c: aluguel pendente > 0")
	_check(bool(gm.pay_pending_rent()), "c: pay_pending_rent() retorna true")
	_check(int(gm.players[0].get("passes_porteira", -1)) == 1, "c: pay_pending_rent preserva passe restante")
	_check(int(gm.players[0]["money"]) == p0_money_before - expected_rent, "c: inquilino pagou o aluguel pendente")
	_check(int(gm.players[1]["money"]) == p1_money_before + expected_rent, "c: proprietario recebeu o aluguel pendente")
	_check(not bool(gm.can_use_passe_porteira()), "c: can_use_passe_porteira() == false apos pagar")
	_check(gm.current_state == gm.TurnState.MANAGEMENT, "c: transita para TurnState.MANAGEMENT apos pagar aluguel")

	# (d) Transferencia atomica em execute_trade_multi e sinal trade_multi_executed
	gm.set_rules_mode("dynamic")
	gm._dynamic_secret_missions = false
	gm.setup_match(_configs(3, true))
	gm.current_player_index = 0
	gm.current_state = gm.TurnState.MANAGEMENT
	var t_cheap: int = props[0]
	var t_other: int = props[3]
	_assign_tile_owner(gm, t_cheap, p0_id)
	_assign_tile_owner(gm, t_other, p1_id)
	gm.players[0]["passes_porteira"] = 1
	gm.players[1]["passes_porteira"] = 2
	var empty_tiles: Array[int] = []
	var off_cheap: Array[int] = [t_cheap]
	var req_other: Array[int] = [t_other]
	_check(not bool(gm.execute_trade_multi(p1_id, off_cheap, empty_tiles, 0, false, 2, 0)), "d: bloqueia offer_passes > saldo do remetente")
	_check(not bool(gm.execute_trade_multi(p1_id, empty_tiles, req_other, 0, false, 0, 3)), "d: bloqueia request_passes > saldo do destinatario")
	_check(int(gm.players[0].get("passes_porteira", -1)) == 1 and int(gm.players[1].get("passes_porteira", -1)) == 2, "d: saldos de passes intactos apos bloqueios")

	var price_cheap: int = int(gm.tiles[t_cheap].get("price", 0))
	var price_other: int = int(gm.tiles[t_other].get("price", 0))
	# Remetente entrega t_cheap + 1 Passe (150); pede t_other + cash ajustado para fechar exatamente
	var offer_total: int = price_cheap + TradeAndAuctionHelper.PASSE_PORTEIRA_VALUATION
	var cash_delta_d: int = price_other - offer_total
	var p0_m_before_d: int = int(gm.players[0]["money"])
	var p1_m_before_d: int = int(gm.players[1]["money"])
	_trade_events.clear()
	var ok_d: bool = bool(gm.execute_trade_multi(p1_id, off_cheap, req_other, cash_delta_d, true, 1, 0))
	_check(ok_d and not gm._pending_trade_offer.is_empty(), "d: proposta valida com lote + passe + cash criada")
	gm.respond_to_trade_offer(int(gm._pending_trade_offer.get("offer_id", -1)), true)
	# +2 passes pela Parceria Campeira alem da transferencia de 1 passe (0 -> 2 para p0; 2+1+2=5 para p1)
	_check(int(gm.players[0].get("passes_porteira", -1)) == 2, "d: p0 ficou com 2 passes (1-1+2 parceria)")
	_check(int(gm.players[1].get("passes_porteira", -1)) == 5, "d: p1 ficou com 5 passes (2+1+2 parceria)")
	_check(int(gm.property_owners.get(t_cheap, -1)) == p1_id and int(gm.property_owners.get(t_other, -1)) == p0_id, "d: escrituras transferidas atomicamente")
	_check(int(gm.players[0]["money"]) == p0_m_before_d - cash_delta_d and int(gm.players[1]["money"]) == p1_m_before_d + cash_delta_d, "d: Pilas ajustados atomicamente")
	_check(_trade_events.size() == 1, "d: sinal trade_multi_executed emitido 1 vez")
	if _trade_events.size() == 1:
		var ev_d: Dictionary = _trade_events[0]
		_check(int(ev_d["sender_id"]) == p0_id, "d: arg 1 sender_id")
		_check(int(ev_d["target_id"]) == p1_id, "d: arg 2 target_id")
		_check((ev_d["offer_tiles"] as Array) == [t_cheap], "d: arg 3 offer_tiles")
		_check((ev_d["request_tiles"] as Array) == [t_other], "d: arg 4 request_tiles")
		_check(int(ev_d["cash_delta"]) == cash_delta_d, "d: arg 5 cash_delta")
		_check(bool(ev_d["partnership"]) == true, "d: arg 6 partnership")
		_check(int(ev_d["offer_passes"]) == 1, "d: arg 7 offer_passes")
		_check(int(ev_d["request_passes"]) == 0, "d: arg 8 request_passes")

	# (e) Balanca Campeira (TradeAndAuctionHelper)
	_check(TradeAndAuctionHelper.PASSE_PORTEIRA_VALUATION == 150, "e: PASSE_PORTEIRA_VALUATION == 150")
	var mock_tiles: Array = [
		{"type": "GO", "price": 0},
		{"type": "PROPERTY", "price": 100},
		{"type": "PROPERTY", "price": 250}
	]
	var off_e: Array[int] = [1]
	var req_e: Array[int] = [2]
	var parity_e: Dictionary = TradeAndAuctionHelper.evaluate_trade_parity_multi(off_e, req_e, 0, mock_tiles, {}, false, 2, 1)
	# offer = 100 + 2*150 = 400; request = 250 + 1*150 = 400 -> 0% disparidade (green)
	_check(int(parity_e.get("val_offer", -1)) == 400, "e: val_offer soma offer_passes * 150 (100 + 300 = 400)")
	_check(int(parity_e.get("val_request", -1)) == 400, "e: val_request soma request_passes * 150 (250 + 150 = 400)")
	_check(str(parity_e.get("tier", "")) == "green" and float(parity_e.get("disparity_pct", -1.0)) <= 0.01, "e: disparidade calculada apos somar passes")

	# (f) Heuristica BotAI e sigilo [BOT]
	var bot_ai: BotAIScript = BotAIScript.new()
	_check(bool(bot_ai.should_use_passe_porteira({"passes_porteira": 1, "money": 500}, 100)), "f: Bot usa passe com rent_due >= 100")
	_check(bool(bot_ai.should_use_passe_porteira({"passes_porteira": 1, "money": 50}, 80)), "f: Bot usa passe com rent_due > money")
	_check(not bool(bot_ai.should_use_passe_porteira({"passes_porteira": 1, "money": 500}, 80)), "f: Bot nao usa passe com rent_due < 100 e caixa folgado")
	_check(not bool(bot_ai.should_use_passe_porteira({"passes_porteira": 0, "money": 50}, 200)), "f: Bot nao usa passe quando passes_porteira == 0")

	var sim_tiles: Array[Dictionary] = [
		{"type": "GO", "price": 0},
		{"type": "PROPERTY", "name": "Lote A", "group": "g1", "price": 150},
		{"type": "PROPERTY", "name": "Lote B", "group": "g2", "price": 220},
		{"type": "PROPERTY", "name": "Lote C", "group": "g2", "price": 220},
		{"type": "PROPERTY", "name": "Lote D", "group": "g1", "price": 150}
	]
	var bot_rec: Dictionary = {"id": 1, "money": 800, "passes_porteira": 0, "bot_profile": BotAIScript.PROFILE_CONSERVADOR}
	var prop_hum: Dictionary = {"id": 0, "money": 800, "passes_porteira": 2}
	var b_state: Dictionary = {
		"tiles": sim_tiles,
		"property_owners": {1: 0, 2: 1},
		"property_buildings": {},
		"mortgaged_tiles": {},
		"player_teams": {}
	}
	var off_bot_arr: Array[int] = [1]
	var req_bot_arr: Array[int] = [2]
	_check(not bool(bot_ai.evaluate_bot_multi_trade_offer(bot_rec, prop_hum, off_bot_arr, req_bot_arr, 0, b_state, 2, false, 0, 0, 0)), "f: Bot recusa lote 150 por lote 220 sem passe")
	_check(bool(bot_ai.evaluate_bot_multi_trade_offer(bot_rec, prop_hum, off_bot_arr, req_bot_arr, 0, b_state, 2, false, 0, 1, 0)), "f: Bot computa +150 do passe ofertado e aceita (300 vs 220)")

	gm.set_rules_mode("dynamic")
	gm.setup_match(_configs(3, false))
	gm._sync_hud()
	var hud_players: Array = _last_hud.get("players", []) as Array
	_check(hud_players.size() == 3, "f: _last_hud['players'] possui 3 jogadores")
	for hp_var: Variant in hud_players:
		if hp_var is Dictionary:
			var hp: Dictionary = hp_var as Dictionary
			_check(hp.has("passes_porteira"), "f: _last_hud['players'] inclui passes_porteira")
			_check(not hp.has("bot_profile"), "f: _last_hud['players'] nao expoe bot_profile")
	var hud_json: String = JSON.stringify(_last_hud)
	for prof: String in BotAIScript.ALL_PROFILES:
		_check(hud_json.find(prof) == -1, "f: _last_hud nao expoe perfil interno %s" % prof)

	# (g) Governanca UI
	var hud_file: FileAccess = FileAccess.open("res://ui/GameHUD.gd", FileAccess.READ)
	_check(hud_file != null, "g: abriu res://ui/GameHUD.gd")
	if hud_file != null:
		var hud_src: String = hud_file.get_as_text()
		hud_file.close()
		_check(hud_src.find("PlatformConfig") == -1, "g: GameHUD.gd nao contem PlatformConfig")
