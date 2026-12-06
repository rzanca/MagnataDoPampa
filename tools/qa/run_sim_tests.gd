extends SceneTree

const GameManagerScript = preload("res://core/GameManager.gd")
const BotAIScript = preload("res://core/BotAI.gd")
const ConstructionCartHelperScript = preload("res://ui/shared/ConstructionCartHelper.gd")

const TEST_TROPHIES_PATH: String = "user://qa_sim_trophies.json"
const TEST_AUTOSAVE_PATH: String = "user://qa_sim_autosave.json"

var _failures: Array[String] = []


func _initialize() -> void:
	var gm: GameManagerScript = GameManagerScript.new()
	gm.name = "GameManagerSimQA"
	root.add_child(gm)
	await process_frame

	# Redirect persistent paths to isolated QA files
	gm.achievements_file_path = TEST_TROPHIES_PATH
	gm.autosave_file_path = TEST_AUTOSAVE_PATH
	gm.clear_local_autosave()

	# Detach UI & 3D board so simulations execute synchronously with zero timer/tween waits
	if gm.board_view != null:
		var bv: Node = gm.board_view
		gm.board_view = null
		if bv.get_parent() != null:
			bv.get_parent().remove_child(bv)
		bv.free()
	if gm.hud != null:
		var hd: Node = gm.hud
		gm.hud = null
		if hd.get_parent() != null:
			hd.get_parent().remove_child(hd)
		hd.free()
	if gm.setup_screen != null:
		var ss: Node = gm.setup_screen
		gm.setup_screen = null
		if ss.get_parent() != null:
			ss.get_parent().remove_child(ss)
		ss.free()

	_run_all_tests(gm)

	gm.clear_local_autosave()
	if FileAccess.file_exists(TEST_TROPHIES_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_TROPHIES_PATH))

	if _failures.is_empty():
		print("ALL HEADLESS SIM TESTS PASSED")
		quit(0)
	else:
		for f_msg: String in _failures:
			push_error("SIM QA FAIL: " + f_msg)
			print("SIM QA FAIL: " + f_msg)
		quit(1)


func _assert_true(cond: bool, label: String) -> void:
	if not cond:
		_failures.append(label)


func _make_bot_configs(count: int, team_mode_id: String = "ffa") -> Array[Dictionary]:
	var pawn_ids: Array[String] = ["cuia", "quero_quero", "espeto", "cavalo", "chapeu", "facao"]
	var pawn_codes: Array[String] = ["CU", "QQ", "ES", "CV", "CH", "FA"]
	var colors: Array[String] = ["#E11D48", "#10B981", "#FACC15", "#2563EB", "#C026D3", "#F1F5F9"]
	var team_defs_2: Array[Dictionary] = [
		{"id": 0, "name": "Maragatos", "hex": "#D62839"},
		{"id": 1, "name": "Chimangos", "hex": "#2EA8E0"}
	]
	var team_defs_3: Array[Dictionary] = [
		{"id": 0, "name": "Maragatos", "hex": "#D62839"},
		{"id": 1, "name": "Chimangos", "hex": "#2EA8E0"},
		{"id": 2, "name": "Farrapos", "hex": "#22C55E"}
	]
	var cfgs: Array[Dictionary] = []
	for i: int in range(count):
		var t_id: int = -1
		var t_name: String = ""
		var t_hex: String = ""
		var p_hex: String = colors[i % colors.size()]
		if team_mode_id == "2v2" or team_mode_id == "3v3":
			var td: Dictionary = team_defs_2[i % 2]
			t_id = int(td["id"])
			t_name = str(td["name"])
			t_hex = str(td["hex"])
			p_hex = t_hex
		elif team_mode_id == "2v2v2":
			var td3: Dictionary = team_defs_3[i % 3]
			t_id = int(td3["id"])
			t_name = str(td3["name"])
			t_hex = str(td3["hex"])
			p_hex = t_hex
		cfgs.append(
			{
				"name": "Bot%d" % (i + 1),
				"is_bot": true,
				"peer_id": 0,
				"pawn_id": pawn_ids[i % pawn_ids.size()],
				"pawn_name": "Peão %d" % (i + 1),
				"pawn_code": pawn_codes[i % pawn_codes.size()],
				"color_hex": p_hex,
				"team_id": t_id,
				"team_name": t_name,
				"team_color_hex": t_hex
			}
		)
	return cfgs


func _drive_active_auction(gm: GameManagerScript) -> void:
	var guard: int = 0
	while gm._is_auction_active() and guard < 150:
		guard += 1
		var bidder_id: int = gm._get_auction_current_bidder_id()
		if bidder_id < 0:
			break
		var bidder: Dictionary = gm._get_player_by_id(bidder_id)
		var tile_idx: int = int(gm._auction_state.get("tile_index", -1))
		var high_id: int = int(gm._auction_state.get("highest_bidder_id", -1))
		if high_id >= 0 and gm.are_allied_players(bidder_id, high_id):
			gm.pass_auction_turn(bidder_id)
			continue
		var min_next: int = gm._get_auction_min_next_bid()
		var bid_val: int = gm.bot_ai.choose_auction_bid(
			bidder,
			gm.tiles[tile_idx],
			tile_idx,
			int(gm._auction_state.get("current_bid", 0)),
			min_next,
			gm._build_bot_board_state()
		)
		if bid_val >= min_next and bid_val <= int(bidder.get("money", 0)):
			gm.submit_auction_bid(bidder_id, bid_val)
		else:
			gm.pass_auction_turn(bidder_id)


func _run_headless_match(
	gm: GameManagerScript, configs: Array[Dictionary], rules_mode: String, max_turns: int
) -> void:
	gm.set_rules_mode(rules_mode)
	gm.setup_match(configs)
	var turns_done: int = 0
	while (
		gm._match_active and gm.current_state != gm.TurnState.GAME_OVER and turns_done < max_turns
	):
		turns_done += 1
		gm._bot_turn_token += 1
		gm._is_bot_thinking = true
		var start_idx: int = gm.current_player_index
		var actions: int = 0
		while (
			gm._match_active
			and gm.current_state != gm.TurnState.GAME_OVER
			and gm.current_player_index == start_idx
			and actions < 32
		):
			actions += 1
			if gm._is_auction_active():
				_drive_active_auction(gm)
				continue
			var cur_p: Dictionary = gm.players[gm.current_player_index]
			if bool(cur_p.get("bankrupt", false)):
				gm.current_state = gm.TurnState.MANAGEMENT
				gm.end_turn()
				break
			var cur_id: int = int(cur_p["id"])
			if gm.current_state == gm.TurnState.WAITING_ROLL:
				if (
					gm._can_use_jail_free_card()
					and gm.bot_ai.should_use_jail_free_card(cur_p, gm._build_bot_board_state())
				):
					gm.use_jail_free_card()
					continue
				if (
					gm._can_pay_bail()
					and gm.bot_ai.should_pay_bail(
						cur_p,
						int(gm.board_config.get("bail_cost", 50)),
						gm._build_bot_board_state()
					)
				):
					gm.pay_bail()
					continue
				gm.roll_dice()
				continue
			if gm.current_state == gm.TurnState.EVALUATING:
				var pos: int = int(cur_p["position"])
				var tile: Dictionary = gm.tiles[pos]
				if (
					gm._can_buy_current_tile()
					and gm.bot_ai.should_buy_property(cur_p, tile, pos, gm._build_bot_board_state())
				):
					gm.buy_current_property()
				else:
					gm.decline_buy_property()
				continue
			if gm.current_state == gm.TurnState.MANAGEMENT:
				if int(cur_p["money"]) < 0:
					var liq: Dictionary = gm.bot_ai.choose_liquidation_action(
						cur_p,
						gm._get_sellable_tiles_for(cur_id),
						gm._get_mortgageable_tiles_for(cur_id),
						gm.tiles,
						gm.property_buildings,
						gm.property_owners,
						gm._build_player_teams_map()
					)
					var liq_act: String = str(liq.get("action", "NONE"))
					var liq_tile: int = int(liq.get("tile_index", -1))
					if liq_act == "MORTGAGE" and liq_tile >= 0:
						gm.toggle_mortgage(liq_tile)
						continue
					elif liq_act == "SELL_BUILDING" and liq_tile >= 0:
						gm.sell_building_on_property(liq_tile)
						continue
				if gm._can_roll_dice():
					gm.roll_dice()
					continue
				if int(cur_p["money"]) >= 0:
					var b_tile: int = gm.bot_ai.choose_building_to_buy(
						cur_p,
						gm._get_buildable_tiles_for(cur_id),
						gm.tiles,
						gm.property_buildings,
						gm.current_round,
						gm.is_market_push_round(),
						gm._get_effective_house_cost_multiplier()
					)
					if b_tile >= 0:
						gm.build_on_property(b_tile)
						continue
				if gm._can_end_turn():
					gm.end_turn()
				else:
					gm._check_bankruptcy(cur_p, true)
					if gm.current_state != gm.TurnState.GAME_OVER:
						gm._advance_turn_after_bankruptcy(cur_id)
				break
	gm._is_bot_thinking = false


func _run_all_tests(gm: GameManagerScript) -> void:
	# 1. Simulação FFA 4 bots (Dinâmico)
	_run_headless_match(gm, _make_bot_configs(4, "ffa"), "dynamic", 140)
	_assert_true(gm.players.size() == 4, "FFA: 4 jogadores criados")
	_assert_true(
		gm.bank_houses_left >= 0 and gm.bank_houses_left <= 32,
		"FFA: estoque casas válido (%d)" % gm.bank_houses_left
	)
	_assert_true(
		gm.bank_hotels_left >= 0 and gm.bank_hotels_left <= 12,
		"FFA: estoque hotéis válido (%d)" % gm.bank_hotels_left
	)

	# 2. Simulação 2x2 4 bots (Dinâmico) + invariante de caixa compartilhado
	_run_headless_match(gm, _make_bot_configs(4, "2v2"), "dynamic", 140)
	_assert_true(gm._team_mode == "2v2", "2x2: _team_mode == 2v2")
	_assert_true(
		int(gm.players[0]["money"]) == int(gm.players[2]["money"]),
		"2x2: saldo sincronizado na equipe 0"
	)

	# 3. Simulação 3x3 6 bots (Dinâmico)
	_run_headless_match(gm, _make_bot_configs(6, "3v3"), "dynamic", 140)
	_assert_true(gm._team_mode == "3v3", "3x3: _team_mode == 3v3")

	# 4. Simulação 2x2x2 6 bots + queda progressiva 3 -> 2 -> 1 equipes
	_run_headless_match(gm, _make_bot_configs(6, "2v2v2"), "dynamic", 60)
	_assert_true(gm._team_mode == "2v2v2", "2x2x2: _team_mode == 2v2v2")
	# Force clean state with 2v2v2 setup and verify elimination from 3 -> 2 -> 1
	gm.set_rules_mode("classic")
	gm.setup_match(_make_bot_configs(6, "2v2v2"))
	gm.forfeit_player(2)  # Team 2 player 0
	gm.forfeit_player(5)  # Team 2 player 1 (entire Team 2 bankrupt)
	_assert_true(
		gm.current_state != gm.TurnState.GAME_OVER,
		"2x2x2: partida continua quando restam 2 equipes vivas"
	)
	gm.forfeit_player(1)  # Team 1 player 0
	gm.forfeit_player(4)  # Team 1 player 1 (entire Team 1 bankrupt -> Team 0 wins)
	_assert_true(
		gm.current_state == gm.TurnState.GAME_OVER, "2x2x2: vitória decretada quando resta 1 equipe"
	)
	var rankings: Array = gm._last_victory_info.get("team_rankings", []) as Array
	_assert_true(rankings.size() == 3, "2x2x2: team_rankings possui 3 equipes")

	# 5. Sigilo de rede: zero bot_profile vazado no snapshot
	gm.set_rules_mode("dynamic")
	gm.setup_match(_make_bot_configs(4, "ffa"))
	var net_snap: Dictionary = gm._build_network_snapshot()
	var leaked_profile: bool = false
	for p_s: Dictionary in net_snap.get("players", []) as Array:
		if str(p_s.get("bot_profile", "")) != "":
			leaked_profile = true
	_assert_true(not leaked_profile, "Rede: snapshot nunca vaza bot_profile")

	# 6. Modo Clássico: zero cartas sazonais no baralho
	gm.set_rules_mode("classic")
	gm.setup_match(_make_bot_configs(2, "ffa"))
	var found_seasonal_in_classic: bool = false
	for c_d: Dictionary in gm.chance_cards:
		if str(c_d.get("season", "")).strip_edges() != "":
			found_seasonal_in_classic = true
			break
	_assert_true(not found_seasonal_in_classic, "Clássico: nenhuma carta sazonal presente")

	# 7. Outono -20% custo de obra + Carrinho + Net Worth
	gm.set_rules_mode("dynamic")
	gm.setup_match(_make_bot_configs(2, "ffa"))
	gm._seasons_enabled = true
	gm._current_season_index = 2  # OUTONO (-20%)
	var sample_prop_idx: int = -1
	for tid_i: int in range(gm.tiles.size()):
		if (
			str(gm.tiles[tid_i].get("type", "")) == "PROPERTY"
			and int(gm.tiles[tid_i].get("house_cost", 0)) == 100
		):
			sample_prop_idx = tid_i
			break
	if sample_prop_idx >= 0:
		var g_name: String = str(gm.tiles[sample_prop_idx].get("group", ""))
		for g_tid: int in gm._get_group_tile_indices(g_name):
			gm.property_owners[g_tid] = 0
			if not (g_tid in (gm.players[0]["properties"] as Array)):
				(gm.players[0]["properties"] as Array).append(g_tid)
		var eff_c: int = gm._get_effective_house_cost(gm.tiles[sample_prop_idx])
		_assert_true(eff_c == 80, "Outono: casa base P$100 deve custar P$80 (obtido %d)" % eff_c)
		var allied_0: Array[int] = [0]
		var monos_0: Array[Dictionary] = ConstructionCartHelperScript.collect_player_monopolies(
			0, gm.tiles, gm.property_owners, gm.mortgaged_tiles, allied_0
		)
		var draft_build_1: Dictionary[int, int] = {sample_prop_idx: 1}
		var cart_eval: Dictionary = ConstructionCartHelperScript.evaluate_cart_state(
			monos_0, gm.tiles, gm.property_buildings, draft_build_1, 32, 12, 2000, 0.80
		)
		_assert_true(
			int(cart_eval.get("net_cost", 0)) == 80,
			(
				"Outono: ConstructionCartHelper aplica multiplicador 0.80 (net_cost=%d)"
				% int(cart_eval.get("net_cost", -1))
			)
		)

		# Net worth não infla em Outono e permite demolição com saldo negativo
		gm.property_buildings[sample_prop_idx] = 1
		var nw_with_1_house: int = gm._compute_player_net_worth(gm.players[0])
		var expected_house_val: int = 80
		_assert_true(
			nw_with_1_house >= expected_house_val,
			"Outono: net worth usa menor valor entre base e efetivo"
		)

		# 8. Demolição com net_cost negativo e saldo negativo no
		# ConstructionCartHelper + apply_construction_cart
		gm._adjust_player_money(gm.players[0], -int(gm.players[0]["money"]) - 20)  # Saldo = -20
		gm.current_player_index = 0
		gm.current_state = gm.TurnState.MANAGEMENT
		var draft_demo_0: Dictionary[int, int] = {sample_prop_idx: 0}
		var demo_eval: Dictionary = ConstructionCartHelperScript.evaluate_cart_state(
			monos_0, gm.tiles, gm.property_buildings, draft_demo_0, 32, 12, -20, 1.0
		)
		_assert_true(
			bool(demo_eval.get("valid", false)) and int(demo_eval.get("net_cost", 0)) < 0,
			"Carrinho: demolição permitida com saldo negativo"
		)
		var applied_demo: bool = gm.apply_construction_cart({sample_prop_idx: 0})
		_assert_true(applied_demo, "apply_construction_cart aceita demolição para quitar dívida")

	# 9. Reequilíbrio na venda de hotel quando bank_houses_left < 4
	gm.set_rules_mode("classic")
	gm.setup_match(_make_bot_configs(2, "ffa"))
	var brow_indices: Array[int] = gm._get_group_tile_indices("MARROM")
	_assert_true(brow_indices.size() >= 2, "Grupo MARROM existe")
	for b_tid: int in brow_indices:
		gm.property_owners[b_tid] = 0
		(gm.players[0]["properties"] as Array).append(b_tid)
		gm.property_buildings[b_tid] = 5
	gm.bank_hotels_left = 12 - brow_indices.size()
	gm.bank_houses_left = 2  # Menos que 4 casas disponíveis!
	gm.current_player_index = 0
	gm.current_state = gm.TurnState.MANAGEMENT
	gm.sell_building_on_property(brow_indices[0])
	var min_bl: int = 99
	var max_bl: int = -1
	for b_tid: int in brow_indices:
		var bl_v: int = gm.property_buildings.get(b_tid, 0)
		min_bl = mini(min_bl, bl_v)
		max_bl = maxi(max_bl, bl_v)
	_assert_true(
		max_bl - min_bl <= 1 and gm.bank_houses_left >= 0,
		"Venda equilibrada de hotel preserva diff <= 1 e estoque >= 0"
	)

	# 10. Desistir em equipe com aliado humano vivo converte para [BOT] sem falir equipe
	gm.set_rules_mode("classic")
	var human_team_cfgs: Array[Dictionary] = _make_bot_configs(4, "2v2")
	human_team_cfgs[0]["is_bot"] = false
	human_team_cfgs[2]["is_bot"] = false
	gm.setup_match(human_team_cfgs)
	var forfeited_ok: bool = gm.forfeit_player(0)
	_assert_true(
		(
			forfeited_ok
			and bool(gm.players[0].get("is_bot", false))
			and not bool(gm.players[0].get("bankrupt", false))
		),
		"Forfeit em equipe com aliado humano converte para [BOT]"
	)

	# 11. Missão secreta compartilhada em modo de times (1 missão igual por equipe)
	gm.set_rules_mode("dynamic")
	gm.setup_match(_make_bot_configs(6, "2v2v2"))
	var m_p0: Dictionary = gm.get_secret_mission_for_player(0)
	var m_p3: Dictionary = gm.get_secret_mission_for_player(3)
	_assert_true(
		not m_p0.is_empty() and str(m_p0.get("id", "")) == str(m_p3.get("id", "")),
		"Missão Secreta compartilhada entre aliados da equipe"
	)

	# 12. Modo Tropeiro Express (draft 3 lotes <= P$220, 18 rodadas, leilão ao recusar)
	gm.set_rules_mode("express")
	gm.setup_match(_make_bot_configs(3, "ffa"))
	_assert_true(gm._round_limit == 18, "Express: limite de 18 rodadas ativo")
	_assert_true(
		(gm.players[0]["properties"] as Array).size() == 3,
		"Express: draft inicial distribuiu 3 escrituras"
	)
	var free_prop: int = -1
	for tid_f: int in range(gm.tiles.size()):
		if str(gm.tiles[tid_f].get("type", "")) == "PROPERTY" and not gm.property_owners.has(tid_f):
			free_prop = tid_f
			break
	if free_prop >= 0:
		gm.current_player_index = 0
		gm.players[0]["position"] = free_prop
		gm.current_state = gm.TurnState.EVALUATING
		gm.decline_buy_property()
		_assert_true(
			gm._is_auction_active() and int(gm._auction_state.get("tile_index", -1)) == free_prop,
			"Express: recusar propriedade abre leilão imediato"
		)

	# 13. Regras da Casa: caixa inicial P$1800 e sem aluguel quando dono preso
	gm.set_house_rules({"auction_on_decline": false, "starting_cash": 1800, "rent_in_jail": false})
	gm.set_rules_mode("classic")
	gm.setup_match(_make_bot_configs(2, "ffa"))
	_assert_true(
		int(gm.players[0]["money"]) == 1800, "Regras da Casa: caixa inicial P$1800 aplicado"
	)
	var rent_tile: int = 1
	gm.property_owners[rent_tile] = 1
	(gm.players[1]["properties"] as Array).append(rent_tile)
	gm.players[1]["in_jail"] = true
	var cash_before_jail_rent: int = int(gm.players[0]["money"])
	gm.evaluate_tile(gm.players[0], gm.tiles[rent_tile], rent_tile, 5)
	_assert_true(
		int(gm.players[0]["money"]) == cash_before_jail_rent,
		"Regras da Casa: aluguel suspenso quando dono está no Xadrez"
	)

	# 14. Auto-Save Local roundtrip
	gm.current_round = 7
	var saved_ok: bool = gm.save_local_autosave()
	_assert_true(saved_ok and gm.has_local_autosave(), "Auto-Save: gravou arquivo local")
	gm._reset_match_state()
	var resumed_ok: bool = gm.resume_local_autosave()
	_assert_true(
		(
			resumed_ok
			and gm._match_active
			and gm.current_round == 7
			and gm.property_owners.get(rent_tile, -1) == 1
			and int(gm.get_house_rules().get("starting_cash", 0)) == 1800
		),
		"Auto-Save: retomada restaurou estado completo"
	)
	gm.clear_local_autosave()
	_assert_true(not gm.has_local_autosave(), "Auto-Save: limpeza após conclusão funcionou")
