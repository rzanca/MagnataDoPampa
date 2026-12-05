extends SceneTree

const GameManagerScript = preload("res://core/GameManager.gd")
const TradeAndAuctionHelper = preload("res://ui/shared/TradeAndAuctionHelper.gd")

var _failures: Array[String] = []
var _logged_events: Array[String] = []

func _initialize() -> void:
	var gm: GameManagerScript = GameManagerScript.new()
	gm.name = "GameManagerTradeParityQA"
	root.add_child(gm)
	await process_frame
	gm.achievements_file_path = "user://qa_trade_parity_trophies.json"
	gm.autosave_file_path = "user://qa_trade_parity_autosave.json"
	for node_name: String in ["board_view", "hud", "setup_screen"]:
		var n: Node = gm.get(node_name)
		if n != null:
			gm.set(node_name, null)
			if n.get_parent() != null:
				n.get_parent().remove_child(n)
			n.free()
	gm.match_event_logged.connect(func(msg: String) -> void: _logged_events.append(msg))

	_test_helper_valuations_and_steps()
	_test_helper_parity_tiers()
	_test_authoritative_rival_red_block(gm)
	_test_authoritative_allied_team_trade(gm)
	_test_multi_lot_trade_parity(gm)

	if _failures.is_empty():
		print("TRADE PARITY TESTS PASSED")
		quit(0)
	else:
		for f: String in _failures:
			print("TRADE PARITY QA FAIL: " + f)
		quit(1)

func _check(cond: bool, label: String) -> void:
	if not cond:
		_failures.append(label)

func _configs(count: int, teams: bool) -> Array[Dictionary]:
	var colors: Array[String] = ["#E11D48", "#10B981", "#FACC15", "#2563EB"]
	var out: Array[Dictionary] = []
	for i: int in range(count):
		out.append({
			"name": "Estanceiro%d" % (i + 1),
			"is_bot": true,
			"peer_id": 0,
			"pawn_id": "cuia",
			"pawn_name": "Peão",
			"pawn_code": "CU",
			"color_hex": colors[i % colors.size()],
			"team_id": (i % 2) if teams else -1,
			"team_name": ("Galpão %d" % (i % 2)) if teams else "",
			"team_color_hex": colors[i % 2] if teams else ""
		})
	return out

func _find_property_tiles_by_price(gm: GameManagerScript) -> Array[int]:
	var indices: Array[int] = []
	for i: int in range(gm.tiles.size()):
		if str(gm.tiles[i].get("type", "")) == "PROPERTY":
			indices.append(i)
	indices.sort_custom(func(a: int, b: int) -> bool:
		return int(gm.tiles[a].get("price", 0)) < int(gm.tiles[b].get("price", 0))
	)
	return indices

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

func _test_helper_valuations_and_steps() -> void:
	var steps: Array[int] = TradeAndAuctionHelper.TRADE_CASH_STEPS
	_check(steps.size() == 3 and steps[0] == 50 and steps[1] == 100 and steps[2] == 250, "TRADE_CASH_STEPS == [50, 100, 250]")

	var cash: int = 0
	cash = TradeAndAuctionHelper.apply_cash_step(cash, 50, 320)
	_check(cash == 50, "escada +50")
	cash = TradeAndAuctionHelper.apply_cash_step(cash, 100, 320)
	_check(cash == 150, "escada +100 acumulado")
	cash = TradeAndAuctionHelper.apply_cash_step(cash, 250, 320)
	_check(cash == 320, "escada +250 com clamp no max_limit")
	cash = TradeAndAuctionHelper.apply_cash_step(cash, 0, 320)
	_check(cash == 0, "escada step 0 faz reset para 0")

	var mock_tiles: Array = [
		{"type": "GO", "price": 0},
		{"type": "PROPERTY", "price": 200},
		{"type": "PROPERTY", "price": 175}
	]
	var mort_map: Dictionary = {1: false, 2: true}
	_check(TradeAndAuctionHelper.calculate_property_valuation(-1, mock_tiles, mort_map) == 0, "valuation idx < 0 retorna 0")
	_check(TradeAndAuctionHelper.calculate_property_valuation(99, mock_tiles, mort_map) == 0, "valuation idx fora do intervalo retorna 0")
	_check(TradeAndAuctionHelper.calculate_property_valuation(1, mock_tiles, mort_map) == 200, "valuation normal retorna preço cheio")
	_check(TradeAndAuctionHelper.calculate_property_valuation(2, mock_tiles, mort_map) == 87, "valuation hipotecada aplica floori(50%)")

	var pos_cash_vals: Dictionary = TradeAndAuctionHelper.calculate_trade_side_valuations(2, 1, 100, mock_tiles, mort_map)
	_check(int(pos_cash_vals["val_offer"]) == 187 and int(pos_cash_vals["val_request"]) == 200, "valuations com cash_delta > 0")

	var neg_cash_vals: Dictionary = TradeAndAuctionHelper.calculate_trade_side_valuations(1, 2, -50, mock_tiles, mort_map)
	_check(int(neg_cash_vals["val_offer"]) == 200 and int(neg_cash_vals["val_request"]) == 137, "valuations com cash_delta < 0")

func _test_helper_parity_tiers() -> void:
	# Faixa Verde (<= 20%)
	var p_green: Dictionary = TradeAndAuctionHelper.evaluate_trade_parity(160, 200, false)
	_check(str(p_green["tier"]) == "green", "20% exato é tier green")
	_check(str(p_green["label"]) == "Acordo Justo", "label green = Acordo Justo")
	_check((p_green["color"] as Color).is_equal_approx(Color("#2E7D32")), "cor green = #2E7D32")
	_check(bool(p_green["is_acceptable"]) and not bool(p_green["is_team_trade"]), "green aceitável e não-equipe")

	# Faixa Amarela (20.1% - 50%)
	var p_yellow_low: Dictionary = TradeAndAuctionHelper.evaluate_trade_parity(799, 1000, false)
	_check(str(p_yellow_low["tier"]) == "yellow", "20.1% é tier yellow")
	_check(str(p_yellow_low["label"]) == "Proposta Desigual", "label yellow = Proposta Desigual")
	_check((p_yellow_low["color"] as Color).is_equal_approx(Color("#F57F17")), "cor yellow = #F57F17")
	_check(bool(p_yellow_low["is_acceptable"]) and not bool(p_yellow_low["is_team_trade"]), "yellow 20.1% aceitável")

	var p_yellow_edge: Dictionary = TradeAndAuctionHelper.evaluate_trade_parity(100, 200, false)
	_check(str(p_yellow_edge["tier"]) == "yellow" and bool(p_yellow_edge["is_acceptable"]), "50% exato é tier yellow aceitável")

	# Faixa Vermelha (> 50%)
	var p_red: Dictionary = TradeAndAuctionHelper.evaluate_trade_parity(60, 400, false)
	_check(str(p_red["tier"]) == "red", "85% é tier red")
	_check(str(p_red["label"]) == "Proposta Inaceitável", "label red = Proposta Inaceitável")
	_check((p_red["color"] as Color).is_equal_approx(Color("#B71C1C")), "cor red = #B71C1C")
	_check(not bool(p_red["is_acceptable"]) and not bool(p_red["is_team_trade"]), "red bloqueia proposta")

	# Parceria de Galpão (Aliados)
	var p_team: Dictionary = TradeAndAuctionHelper.evaluate_trade_parity(400, 0, true)
	_check(str(p_team["tier"]) == "team", "aliados usam tier team")
	_check(str(p_team["label"]) == "Parceria de Galpão", "label team = Parceria de Galpão")
	_check((p_team["color"] as Color).is_equal_approx(Color("#D4A017")), "cor team = #D4A017")
	_check(bool(p_team["is_acceptable"]) and bool(p_team["is_team_trade"]), "team libera repasse assimétrico")

	# Contrapartida rival vs aliado
	_check(not bool(TradeAndAuctionHelper.evaluate_trade_counterpart(1, -1, 0, false)["valid"]), "rival bloqueia doação unilateral sem caixa")
	_check(bool(TradeAndAuctionHelper.evaluate_trade_counterpart(1, -1, 0, true)["valid"]), "aliado permite repasse unilateral de oferta")
	_check(bool(TradeAndAuctionHelper.evaluate_trade_counterpart(-1, 2, 0, true)["valid"]), "aliado permite pedido unilateral de escritura")
	_check(not bool(TradeAndAuctionHelper.evaluate_trade_counterpart(-1, -1, 100, true)["valid"]), "aliado bloqueia troca sem escrituras")

func _test_authoritative_rival_red_block(gm: GameManagerScript) -> void:
	gm.set_rules_mode("classic")
	gm.setup_match(_configs(3, false))
	gm.current_player_index = 0
	gm.current_state = gm.TurnState.MANAGEMENT

	var sorted_props: Array[int] = _find_property_tiles_by_price(gm)
	_check(sorted_props.size() >= 4, "tabuleiro possui lotes suficientes")
	var cheap_tile: int = sorted_props[0] # P$ 60
	var expensive_tile: int = sorted_props[sorted_props.size() - 1] # P$ 400

	var sender_id: int = int(gm.players[0]["id"])
	var rival_id: int = int(gm.players[1]["id"])
	_assign_tile_owner(gm, cheap_tile, sender_id)
	_assign_tile_owner(gm, expensive_tile, rival_id)

	var sender_money_before: int = int(gm.players[0]["money"])
	var rival_money_before: int = int(gm.players[1]["money"])
	_logged_events.clear()

	# Tentativa abusiva (P$ 60 por P$ 400 => >50% disparidade => Vermelha)
	var ok_red: bool = gm.execute_trade(rival_id, cheap_tile, expensive_tile, 0)
	_check(not ok_red, "execute_trade bloqueia proposta Vermelha entre rivais")
	_check(int(gm.property_owners.get(cheap_tile, -1)) == sender_id, "escritura ofertada permanece com remetente após bloqueio")
	_check(int(gm.property_owners.get(expensive_tile, -1)) == rival_id, "escritura pedida permanece com rival após bloqueio")
	_check(int(gm.players[0]["money"]) == sender_money_before and int(gm.players[1]["money"]) == rival_money_before, "saldos intactos após bloqueio Vermelho")

	var found_balanca_log: bool = false
	for ev: String in _logged_events:
		if ev.find("Balança Campeira") >= 0:
			found_balanca_log = true
			break
	_check(found_balanca_log, "bloqueio emite log autoritativo da Balança Campeira")

	# Também garante que BotAI rejeita categoricamente oferta Vermelha mesmo quando favorecido
	var bot_accepts_red_gift: bool = gm.bot_ai.evaluate_bot_trade_offer(
		gm.players[1],
		gm.players[0],
		expensive_tile,
		cheap_tile,
		500,
		gm._build_bot_board_state(),
		2,
		true,
		0
	)
	_check(not bot_accepts_red_gift, "BotAI rival rejeita categoricamente oferta tier red")

func _test_authoritative_allied_team_trade(gm: GameManagerScript) -> void:
	gm.set_rules_mode("classic")
	var cfgs: Array[Dictionary] = _configs(4, true)
	gm.setup_match(cfgs)
	gm.current_player_index = 0
	gm.current_state = gm.TurnState.MANAGEMENT

	var sender_id: int = int(gm.players[0]["id"])
	var ally_id: int = -1
	for p: Dictionary in gm.players:
		var pid: int = int(p["id"])
		if pid != sender_id and gm.are_allied_players(sender_id, pid):
			ally_id = pid
			break
	_check(ally_id >= 0 and gm.is_team_mode(), "modo 2x2 configurado com aliado válido")

	var sorted_props: Array[int] = _find_property_tiles_by_price(gm)
	var deed_to_pass: int = sorted_props[sorted_props.size() - 1]
	_assign_tile_owner(gm, deed_to_pass, sender_id)

	var team_id: int = gm.get_player_team_id(sender_id)
	var wallet_before: int = int(gm._team_wallets.get(team_id, 0))
	var sender_money_before: int = int(gm._get_player_by_id(sender_id)["money"])
	var ally_money_before: int = int(gm._get_player_by_id(ally_id)["money"])

	# Repasse assimétrico unilateral entre aliados (com cash_delta residual 150 que deve ser ignorado no caixa compartilhado)
	var ok_ally: bool = gm.execute_trade(ally_id, deed_to_pass, -1, 150)
	_check(ok_ally, "execute_trade aprova repasse assimétrico Parceria de Galpão em 2x2")
	_check(int(gm.property_owners.get(deed_to_pass, -1)) == ally_id, "escritura transferida para o aliado")
	_check(not (deed_to_pass in (gm._get_player_by_id(sender_id)["properties"] as Array)), "escritura removida do remetente")
	_check(deed_to_pass in (gm._get_player_by_id(ally_id)["properties"] as Array), "escritura adicionada ao aliado")
	_check(int(gm._team_wallets.get(team_id, -1)) == wallet_before, "caixa compartilhado da equipe intacto")
	_check(int(gm._get_player_by_id(sender_id)["money"]) == sender_money_before and int(gm._get_player_by_id(ally_id)["money"]) == ally_money_before, "saldos individuais sincronizados sem distorção")

	# Verifica também inclusão de parity no _pending_trade_offer para alvo humano
	var rival_human_id: int = -1
	for p2: Dictionary in gm.players:
		var pid2: int = int(p2["id"])
		if not gm.are_allied_players(sender_id, pid2):
			p2["is_bot"] = false
			rival_human_id = pid2
			break
	var prop_a: int = sorted_props[1]
	var prop_b: int = sorted_props[2]
	_assign_tile_owner(gm, prop_a, sender_id)
	_assign_tile_owner(gm, prop_b, rival_human_id)
	var ok_pending: bool = gm.execute_trade(rival_human_id, prop_a, prop_b, 0)
	_check(ok_pending and gm._pending_trade_offer.has("parity"), "_pending_trade_offer inclui dicionário parity")
	gm._pending_trade_offer.clear()

func _test_multi_lot_trade_parity(gm: GameManagerScript) -> void:
	# a) Helper multi-lotes soma escrituras + Pilas corretamente
	var mock_tiles: Array = [
		{"type": "GO", "price": 0},
		{"type": "PROPERTY", "price": 100},
		{"type": "PROPERTY", "price": 120},
		{"type": "PROPERTY", "price": 260}
	]
	var mock_off: Array[int] = [1, 2]
	var mock_req: Array[int] = [3]
	var multi_vals: Dictionary = TradeAndAuctionHelper.calculate_multi_trade_side_valuations(
		mock_off, mock_req, 50, mock_tiles, {}
	)
	_check(int(multi_vals["val_offer"]) == 270 and int(multi_vals["val_request"]) == 260, "calculate_multi_trade_side_valuations soma 2 lotes + cash")

	# b) execute_trade_multi bloqueia oferta Vermelha entre rivais
	gm.set_rules_mode("classic")
	gm.setup_match(_configs(3, false))
	gm.current_player_index = 0
	gm.current_state = gm.TurnState.MANAGEMENT

	var sorted_props: Array[int] = _find_property_tiles_by_price(gm)
	var cheap1: int = sorted_props[0]
	var cheap2: int = sorted_props[1]
	var expensive: int = sorted_props[sorted_props.size() - 1]
	var p0_id: int = int(gm.players[0]["id"])
	var p1_id: int = int(gm.players[1]["id"])
	_assign_tile_owner(gm, cheap1, p0_id)
	_assign_tile_owner(gm, cheap2, p0_id)
	_assign_tile_owner(gm, expensive, p1_id)

	var p0_money_before: int = int(gm.players[0]["money"])
	var p1_money_before: int = int(gm.players[1]["money"])
	var off_cheaps: Array[int] = [cheap1, cheap2]
	var req_exp: Array[int] = [expensive]
	var red_multi_ok: bool = gm.execute_trade_multi(p1_id, off_cheaps, req_exp, 0)
	_check(not red_multi_ok, "execute_trade_multi bloqueia proposta Vermelha multi-lote entre rivais")
	_check(int(gm.property_owners.get(cheap1, -1)) == p0_id and int(gm.property_owners.get(cheap2, -1)) == p0_id, "lotes ofertados permanecem intactos após bloqueio multi-lote")
	_check(int(gm.property_owners.get(expensive, -1)) == p1_id, "lote pedido permanece intacto após bloqueio multi-lote")

	# e) BotAI rejeita proposta multi-lote Vermelha
	var bot_red_multi: bool = gm.bot_ai.evaluate_bot_multi_trade_offer(
		gm.players[1],
		gm.players[0],
		off_cheaps,
		req_exp,
		0,
		gm._build_bot_board_state(),
		2,
		true,
		0
	)
	_check(not bot_red_multi, "BotAI rejeita proposta multi-lote tier red")

	# c) execute_trade_multi executa transferência atômica equilibrada (2 lotes + Pilas por lote caro)
	gm.players[1]["is_bot"] = false
	var val_c1: int = int(gm.tiles[cheap1].get("price", 0))
	var val_c2: int = int(gm.tiles[cheap2].get("price", 0))
	var val_exp: int = int(gm.tiles[expensive].get("price", 0))
	var cash_needed: int = maxi(0, val_exp - (val_c1 + val_c2))
	var bal_ok: bool = gm.execute_trade_multi(p1_id, off_cheaps, req_exp, cash_needed)
	_check(bal_ok and not gm._pending_trade_offer.is_empty(), "execute_trade_multi cria oferta equilibrada multi-lote")
	var offer_id: int = int(gm._pending_trade_offer.get("offer_id", -1))
	gm.respond_to_trade_offer(offer_id, true)
	_check(int(gm.property_owners.get(cheap1, -1)) == p1_id and int(gm.property_owners.get(cheap2, -1)) == p1_id, "ambos os lotes ofertados transferidos ao destinatário")
	_check(int(gm.property_owners.get(expensive, -1)) == p0_id, "lote pedido transferido ao remetente")
	_check(int(gm.players[0]["money"]) == p0_money_before - cash_needed and int(gm.players[1]["money"]) == p1_money_before + cash_needed, "caixa ajustado corretamente após aceite multi-lote")

	# d) execute_trade_multi consolida 2 lotes entre aliados (2x2) sem alterar caixa da equipe
	gm.set_rules_mode("classic")
	gm.setup_match(_configs(4, true))
	gm.current_player_index = 0
	gm.current_state = gm.TurnState.MANAGEMENT
	var sender_id: int = int(gm.players[0]["id"])
	var ally_id: int = -1
	for p: Dictionary in gm.players:
		var pid: int = int(p["id"])
		if pid != sender_id and gm.are_allied_players(sender_id, pid):
			ally_id = pid
			break
	_assign_tile_owner(gm, cheap1, sender_id)
	_assign_tile_owner(gm, cheap2, sender_id)
	var team_id: int = gm.get_player_team_id(sender_id)
	var wallet_before: int = int(gm._team_wallets.get(team_id, 0))
	var empty_req: Array[int] = []
	var ok_ally_multi: bool = gm.execute_trade_multi(ally_id, off_cheaps, empty_req, 0)
	_check(ok_ally_multi, "execute_trade_multi aprova consolidação de 2 lotes entre aliados")
	_check(int(gm.property_owners.get(cheap1, -1)) == ally_id and int(gm.property_owners.get(cheap2, -1)) == ally_id, "2 lotes consolidados para o aliado")
	_check(int(gm._team_wallets.get(team_id, -1)) == wallet_before, "caixa da equipe intacto após consolidação multi-lote")
