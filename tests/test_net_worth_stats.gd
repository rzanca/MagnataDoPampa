extends SceneTree

const GameManagerScript = preload("res://core/GameManager.gd")

var _failures: Array[String] = []
var _captured_victory: Dictionary = {}
var _match_finished_count: int = 0

func _initialize() -> void:
	var gm: GameManagerScript = GameManagerScript.new()
	gm.name = "GameManagerNetWorthStatsQA"
	root.add_child(gm)
	await process_frame
	gm.achievements_file_path = "res://builds/qa_net_worth_stats_trophies.json"
	gm.autosave_file_path = "res://builds/qa_net_worth_stats_autosave.json"
	for node_name: String in ["board_view", "hud", "setup_screen", "intro_screen", "match_loading_overlay"]:
		var n: Node = gm.get(node_name)
		if n != null:
			gm.set(node_name, null)
			if n.get_parent() != null:
				n.get_parent().remove_child(n)
			n.free()

	gm.match_finished.connect(_on_match_finished)

	_test_net_worth_formula_and_mortgage(gm)
	_test_round_by_round_ffa_history(gm)
	_test_team_consolidation_modes(gm)
	_test_causos_and_bot_secrecy(gm)
	_test_victory_analytics_and_autosave(gm)
	_test_hud_strategic_extras(gm)

	gm.clear_local_autosave()
	if _failures.is_empty():
		print("NET WORTH STATS TESTS PASSED")
		quit(0)
	else:
		for f: String in _failures:
			print("NET WORTH STATS QA FAIL: " + f)
		quit(1)

func _on_match_finished(victory_info: Dictionary) -> void:
	_match_finished_count += 1
	_captured_victory = victory_info.duplicate(true)

func _check(cond: bool, label: String) -> void:
	if not cond:
		_failures.append(label)

func _make_ffa_configs(count: int, bot_flags: Array[bool] = []) -> Array[Dictionary]:
	var colors: Array[String] = ["#E11D48", "#10B981", "#FACC15", "#2563EB", "#8B5CF6", "#F97316"]
	var out: Array[Dictionary] = []
	for i: int in range(count):
		var is_b: bool = bot_flags[i] if i < bot_flags.size() else true
		out.append({
			"name": "Estanceiro%d" % (i + 1),
			"is_bot": is_b,
			"peer_id": 0 if is_b else 1,
			"pawn_id": "cuia",
			"pawn_name": "Cuia de Chimarrão",
			"pawn_code": "CU",
			"color_hex": colors[i % colors.size()],
			"team_id": -1,
			"team_name": "",
			"team_color_hex": ""
		})
	return out

func _make_team_configs(team_count: int, per_team: int) -> Array[Dictionary]:
	var colors: Array[String] = ["#E11D48", "#10B981", "#FACC15", "#2563EB", "#8B5CF6", "#F97316"]
	var team_names: Array[String] = ["Pampa Sul", "Coxilha Norte", "Fronteira Oeste"]
	var out: Array[Dictionary] = []
	var idx: int = 0
	for t_id: int in range(team_count):
		for _m: int in range(per_team):
			out.append({
				"name": "Peão%d" % (idx + 1),
				"is_bot": (idx > 0),
				"peer_id": 0 if idx > 0 else 1,
				"pawn_id": "cuia",
				"pawn_name": "Cuia de Chimarrão",
				"pawn_code": "CU",
				"color_hex": colors[t_id % colors.size()],
				"team_id": t_id,
				"team_name": team_names[t_id],
				"team_color_hex": colors[t_id % colors.size()]
			})
			idx += 1
	return out

func _assign_tile(gm: GameManagerScript, tile_idx: int, owner_id: int) -> void:
	for p: Dictionary in gm.players:
		(p["properties"] as Array).erase(tile_idx)
	var owner_p: Dictionary = gm._get_player_by_id(owner_id)
	if not owner_p.is_empty():
		var props: Array = owner_p["properties"]
		if not (tile_idx in props):
			props.append(tile_idx)
		gm.property_owners[tile_idx] = owner_id
	else:
		gm.property_owners.erase(tile_idx)
	gm.property_buildings.erase(tile_idx)
	gm.mortgaged_tiles.erase(tile_idx)

func _setup_clean_match(gm: GameManagerScript, configs: Array[Dictionary], rules_mode: String = "classic") -> void:
	gm._reset_match_state()
	gm.set_rules_mode(rules_mode)
	gm.set_dynamic_options({
		"initial_draft": false,
		"seasons_enabled": false,
		"secret_missions": false,
		"round_limit": 0,
		"monopoly_goal": 0,
		"net_worth_goal": 0
	})
	gm.set_house_rules({
		"auction_on_decline": false,
		"starting_cash": 2558,
		"rent_in_jail": true,
		"fim_de_safra": false
	})
	gm.setup_match(configs)
	gm._match_active = true

func _test_net_worth_formula_and_mortgage(gm: GameManagerScript) -> void:
	_setup_clean_match(gm, _make_ffa_configs(2, [false, true]), "classic")
	var p0: Dictionary = gm.players[0]
	_check(gm._compute_player_net_worth(p0) == 2558, "(a) patrimônio inicial exato P$ 2.558")

	# Comprar lote 1 (Beco do Chimarrão, price = 60, house_cost = 50)
	p0["position"] = 1
	gm.current_player_index = 0
	gm.current_state = gm.TurnState.EVALUATING
	gm.buy_current_property()
	_check(int(p0["money"]) == 2498, "(a) saldo após compra P$ 60 == 2498")
	_check(gm._compute_player_net_worth(p0) == 2558, "(a) patrimônio mantém soma exata após compra de lote")

	# Hipotecar lote 1: cash + floori(60*0.5) = 2498 + 30 = 2528; valor lote hipotecado = 30 -> soma = 2558
	gm.current_state = gm.TurnState.MANAGEMENT
	gm.toggle_mortgage(1)
	_check(bool(gm.mortgaged_tiles.get(1, false)), "(a) lote 1 hipotecado")
	_check(int(p0["money"]) == 2528, "(a) saldo após hipoteca == 2528")
	_check(gm._compute_player_net_worth(p0) == 2558, "(a) patrimônio após hipoteca mantém soma exata (2528 + 30)")

	# Desipotecar lote 1: redeem = roundi(30 * 1.1) = 33 -> cash = 2495; juros = 3; valor lote = 60 -> soma = 2555
	gm.toggle_mortgage(1)
	_check(not bool(gm.mortgaged_tiles.get(1, false)), "(a) lote 1 desipotecado")
	_check(int(p0["money"]) == 2495, "(a) saldo após desipoteca == 2495")
	_check(gm._compute_player_net_worth(p0) == 2555, "(a) patrimônio após desipoteca == 2555")
	_check(int(gm._total_mortgage_interest_paid.get(0, 0)) == 3, "(a) juros de hipoteca registrado == 3")

	# Monopólio MARROM (1 e 3, price 60 cada, house_cost = 50) + 1 casa em cada via apply_construction_cart
	_assign_tile(gm, 3, 0)
	var cash_before_build: int = int(p0["money"])
	var build_ok: bool = gm.apply_construction_cart({1: 1, 3: 1})
	_check(build_ok, "(a) construção de 1 casa em cada lote MARROM aceita")
	_check(int(p0["money"]) == cash_before_build - 100, "(a) custo da obra descontado == 100")
	# Valor de liquidação esperado: 2495 - 100 = 2395 cash + 60 + 60 lotes + 2 * floori(50*0.5) = 50 -> 2565
	var expected_nw: int = (cash_before_build - 100) + 60 + 60 + (2 * floori(50.0 * 0.5))
	_check(gm._compute_player_net_worth(p0) == expected_nw, "(a) patrimônio com benfeitorias aplica floori(house_cost*0.5)")

	# Checar valor direto de _compute_properties_liquidation_value com preço ímpar/misto (tile 12 price=150 hipotecado -> 75, tile 37 price=350 lvl 2 -> 350 + 2*100 = 550)
	_assign_tile(gm, 12, 1)
	gm.mortgaged_tiles[12] = true
	_assign_tile(gm, 37, 1)
	gm.property_buildings[37] = 2
	var liq_mix: int = gm._compute_properties_liquidation_value(([12, 37] as Array[int]))
	_check(liq_mix == 75 + 350 + 200, "(a) _compute_properties_liquidation_value mistura hipotecada + construída exata")

func _test_round_by_round_ffa_history(gm: GameManagerScript) -> void:
	_setup_clean_match(gm, _make_ffa_configs(3, [false, true, true]), "classic")
	# Rodada 0 inicial já registrada no setup_match -> _init_match_stats()
	_check(gm._last_snapshot_round == 0, "(b) _last_snapshot_round inicial == 0")
	for pid: int in range(3):
		var arr: Array = gm._net_worth_history.get(pid, [])
		_check(arr.size() == 1 and int(arr[0]) == 2558, "(b) rodada 0 registrada para jogador %d" % pid)

	# Evitar duplicação ao chamar snapshot para rodada já registrada
	gm._record_net_worth_snapshot(0)
	_check((gm._net_worth_history[0] as Array).size() == 1, "(b) chamada repetida para rodada 0 não duplica")

	# Simular compra de lote pelo jogador 0 antes de encerrar rodada 1 e ganho de P$ 200 do jogador 1
	_assign_tile(gm, 37, 0) # price = 350
	gm._adjust_player_money(gm.players[0], -350) # net worth mantém 2558
	gm._adjust_player_money(gm.players[1], 200)  # net worth sobe para 2758

	# Avançar rodada 1 -> 2 via _advance_round_if_complete
	gm._advance_round_if_complete(0)
	gm._advance_round_if_complete(1)
	_check(gm.current_round == 1, "(b) ainda na rodada 1 antes do último jogador agir")
	gm._advance_round_if_complete(2)
	_check(gm.current_round == 2, "(b) avançou para rodada 2 após todos os ativos agirem")
	_check(gm._last_snapshot_round == 2, "(b) _last_snapshot_round atualizado para 2")
	_check((gm._net_worth_history[0] as Array).size() == 2 and int((gm._net_worth_history[0] as Array)[1]) == 2558, "(b) jogador 0 rodada 2 == 2558")
	_check((gm._net_worth_history[1] as Array).size() == 2 and int((gm._net_worth_history[1] as Array)[1]) == 2758, "(b) jogador 1 rodada 2 == 2758")

	# Avançar rodada 2 -> 3
	gm._adjust_player_money(gm.players[2], -500)
	for pid: int in range(3):
		gm._advance_round_if_complete(pid)
	_check(gm.current_round == 3, "(b) avançou para rodada 3")
	_check((gm._net_worth_history[2] as Array).size() == 3 and int((gm._net_worth_history[2] as Array)[2]) == 2058, "(b) jogador 2 rodada 3 == 2058")

func _test_team_consolidation_modes(gm: GameManagerScript) -> void:
	var topologies: Array[Dictionary] = [
		{ "mode": "2v2", "teams": 2, "per_team": 2 },
		{ "mode": "3v3", "teams": 2, "per_team": 3 },
		{ "mode": "2v2v2", "teams": 3, "per_team": 2 }
	]
	for topo: Dictionary in topologies:
		var teams_n: int = int(topo["teams"])
		var per_t: int = int(topo["per_team"])
		var expected_mode: String = str(topo["mode"])
		_setup_clean_match(gm, _make_team_configs(teams_n, per_t), "classic")
		_check(gm.get_team_mode() == expected_mode and gm.is_team_mode(), "(c) modo %s detectado" % expected_mode)
		_check(gm._team_net_worth_history.size() == teams_n, "(c) %s possui %d séries de equipe" % [expected_mode, teams_n])

		# Caixa compartilhado inicial = 2558 por equipe (não multiplicado por per_t!)
		var t0_name: String = gm._get_player_team_label(gm.players[0], 0)
		var t0_hist: Array = gm._team_net_worth_history.get(t0_name, [])
		_check(t0_hist.size() == 1 and int(t0_hist[0]) == 2558, "(c) %s rodada 0 da equipe == 2558 sem duplicar caixa" % expected_mode)

		# Individual na rodada 0 divide caixa compartilhado por alive_cnt (2558 / per_t)
		var expected_ind_0: int = floori(2558.0 / float(per_t))
		var p0_hist: Array = gm._net_worth_history.get(0, [])
		_check(p0_hist.size() == 1 and int(p0_hist[0]) == expected_ind_0, "(c) %s individual rodada 0 == %d" % [expected_mode, expected_ind_0])

		# Jogador 0 compra tile 1 (60) usando wallet da equipe 0 -> wallet 2498; Jogador 1 (mesmo time) recebe tile 3 (60) sem mudar wallet
		_assign_tile(gm, 1, 0)
		gm._adjust_player_money(gm.players[0], -60) # team wallet = 2498
		_assign_tile(gm, 3, 1) # mesma equipe 0
		# Avançar 1 rodada completa
		for p: Dictionary in gm.players:
			gm._advance_round_if_complete(int(p["id"]))
		var team0_nw: int = gm._compute_team_net_worth(0)
		# team wallet (2498) + tile 1 (60) + tile 3 (60) = 2618 (sem duplicar!)
		_check(team0_nw == 2618, "(c) %s _compute_team_net_worth == 2618 sem duplicar caixa nem escrituras" % expected_mode)
		_check((gm._team_net_worth_history[t0_name] as Array).size() == 2 and int((gm._team_net_worth_history[t0_name] as Array)[1]) == 2618, "(c) %s histórico da equipe registrou 2618" % expected_mode)

		var expected_ind_p0: int = floori(2498.0 / float(per_t)) + 60
		_check(int((gm._net_worth_history[0] as Array)[1]) == expected_ind_p0, "(c) %s individual jogador 0 == %d" % [expected_mode, expected_ind_p0])

func _test_causos_and_bot_secrecy(gm: GameManagerScript) -> void:
	_setup_clean_match(gm, _make_ffa_configs(3, [false, true, true]), "classic")
	# Garantir que player 1 e 2 são bots com bot_profile preenchido
	_check(str(gm.players[1].get("bot_profile", "")) != "", "(d) bot 1 tem perfil interno atribuído")

	# 1) Dice stats 2..12
	for s: int in range(2, 13):
		_check(int(gm._dice_roll_frequencies.get(s, -1)) == 0, "(d) dado %d inicializado com 0" % s)
	gm._record_dice_roll(7)
	gm._record_dice_roll(7)
	gm._record_dice_roll(12)
	gm._record_dice_roll(2)
	gm._record_dice_roll(99) # inválido deve ser ignorado

	# 2) Highest rent: jogador 2 (bot) paga aluguel de P$ 400 ao jogador 1 (bot) em tile 39, depois jogador 1 paga P$ 150 ao jogador 0
	_assign_tile(gm, 39, 1)
	gm._settle_rival_rent(gm.players[2], gm.players[1], gm.tiles[39], 39, 400)
	_assign_tile(gm, 14, 0)
	gm._settle_rival_rent(gm.players[1], gm.players[0], gm.tiles[14], 14, 150)
	_check(int(gm._highest_rent_paid.get("amount", 0)) == 400, "(d) maior aluguel registrado == 400")
	_check(int(gm._highest_rent_paid.get("payer_id", -1)) == 2 and int(gm._highest_rent_paid.get("receiver_id", -1)) == 1, "(d) pagador e recebedor do maior aluguel corretos")

	# 3) Mortgage interest: jogador 0 hipoteca tile 14 (price=160, m_val=80) e desipoteca (redeem=roundi(80*1.1)=88 -> juros=8)
	gm.current_player_index = 0
	gm.current_state = gm.TurnState.MANAGEMENT
	gm.toggle_mortgage(14)
	gm.toggle_mortgage(14)
	_check(int(gm._total_mortgage_interest_paid.get(0, 0)) == 8, "(d) juros de desipoteca == 8 Pilas (10% de 80)")

	# 4) Lowest cash recovered (excluindo falidos)
	# Jogador 0 cai para 120 na rodada 1 e se mantém vivo -> deve aparecer com 120 na rodada 1
	var p0_cur_cash: int = int(gm.players[0]["money"])
	gm._adjust_player_money(gm.players[0], -(p0_cur_cash - 120))
	# Jogador 2 cai para 50 na rodada 1 e depois FALI -> deve ser EXCLUÍDO de causos["lowest_cash_recovered"]
	var p2_cur_cash: int = int(gm.players[2]["money"])
	gm._adjust_player_money(gm.players[2], -(p2_cur_cash - 50))
	gm._adjust_player_money(gm.players[2], -500)  # negativo (-450), sem bens -> força falência
	gm._check_bankruptcy(gm.players[2], true, -1)
	_check(bool(gm.players[2].get("bankrupt", false)), "(d) jogador 2 faliu conforme esperado")

	var analytics: Dictionary = gm._build_match_analytics(gm.current_round)
	var causos: Dictionary = analytics.get("causos", {}) as Dictionary
	var hr: Dictionary = causos.get("highest_rent", {}) as Dictionary
	_check(int(hr.get("amount", 0)) == 400, "(d) analytics causos.highest_rent.amount == 400")
	_check(str(hr.get("payer_name", "")).ends_with("[BOT]"), "(d) payer_name mascarado com [BOT]")
	_check(str(hr.get("receiver_name", "")).ends_with("[BOT]"), "(d) receiver_name mascarado com [BOT]")
	_check(str(hr.get("tile_name", "")) == str(gm.tiles[39].get("name", "")), "(d) tile_name preenchido")

	var d_stats: Dictionary = causos.get("dice_stats", {}) as Dictionary
	_check(int(d_stats.get(7, 0)) == 2 and int(d_stats.get(12, 0)) == 1 and int(d_stats.get(2, 0)) == 1, "(d) dice_stats 2..12 exato")
	_check(not d_stats.has(99), "(d) soma inválida ignorada em dice_stats")

	var low_rec: Dictionary = causos.get("lowest_cash_recovered", {}) as Dictionary
	var low_rds: Dictionary = causos.get("lowest_cash_rounds", {}) as Dictionary
	_check(low_rec.has(0) and int(low_rec[0]) == 120, "(d) jogador 0 vivo em lowest_cash_recovered == 120")
	_check(int(low_rds.get(0, -1)) == 1, "(d) jogador 0 lowest_cash_rounds == 1")
	_check(not low_rec.has(2) and not low_rds.has(2), "(d) jogador 2 falido excluído de lowest_cash_recovered")

	var mort_int: Dictionary = causos.get("mortgage_interest", {}) as Dictionary
	_check(int(mort_int.get(0, 0)) == 8, "(d) analytics mortgage_interest == 8")

	# Verificar sigilo absoluto [BOT] em players_meta
	var hidden_profiles: Array[String] = ["AGRESSIVO", "CONSERVADOR", "MONOPOLISTA", "IMOBILIARIO", "ESPECULADOR"]
	var meta_arr: Array = analytics.get("players_meta", []) as Array
	_check(meta_arr.size() == 3, "(d) players_meta possui 3 entradas")
	for m_v: Variant in meta_arr:
		var m: Dictionary = m_v as Dictionary
		_check(not m.has("bot_profile"), "(d) players_meta não expõe bot_profile")
		var m_name: String = str(m.get("name", ""))
		if bool(m.get("is_bot", false)):
			_check(m_name.ends_with("[BOT]"), "(d) bot '%s' mascarado com [BOT]" % m_name)
		for prof: String in hidden_profiles:
			_check(not m_name.contains(prof), "(d) nome público não vaza arquétipo %s" % prof)

func _test_victory_analytics_and_autosave(gm: GameManagerScript) -> void:
	# Primeiro validar round-trip de autosave antes de finalizar partida
	_setup_clean_match(gm, _make_team_configs(2, 2), "classic")
	gm._record_dice_roll(8)
	_assign_tile(gm, 1, 0)
	gm._adjust_player_money(gm.players[0], -60)
	for p: Dictionary in gm.players:
		gm._advance_round_if_complete(int(p["id"]))
	gm.current_state = gm.TurnState.MANAGEMENT
	gm.toggle_mortgage(1)
	gm.toggle_mortgage(1) # juros = 3
	gm._settle_rival_rent(gm.players[2], gm.players[0], gm.tiles[1], 1, 50)

	var save_ok: bool = gm.save_local_autosave()
	_check(save_ok, "(e) save_local_autosave retornou true")
	var pre_team_hist: Dictionary = gm._team_net_worth_history.duplicate(true)
	var pre_dice: Dictionary = gm._dice_roll_frequencies.duplicate(true)
	var pre_hr: Dictionary = gm._highest_rent_paid.duplicate(true)

	gm._reset_match_state()
	var resume_ok: bool = gm.resume_local_autosave()
	_check(resume_ok, "(e) resume_local_autosave retornou true")
	_check(int(gm._dice_roll_frequencies.get(8, 0)) == int(pre_dice.get(8, -1)), "(e) autosave preservou dice_roll_frequencies")
	_check(int(gm._highest_rent_paid.get("amount", 0)) == int(pre_hr.get("amount", -1)), "(e) autosave preservou highest_rent_paid")
	_check(int(gm._total_mortgage_interest_paid.get(0, 0)) == 3, "(e) autosave preservou total_mortgage_interest_paid")
	_check(gm._team_net_worth_history.size() == pre_team_hist.size(), "(e) autosave preservou team_net_worth_history")
	_check(gm._net_worth_history.size() == 4, "(e) autosave preservou net_worth_history de 4 jogadores")

	# Agora disparar vitória e validar match_finished + victory_info["analytics"]
	_captured_victory.clear()
	var before_count: int = _match_finished_count
	gm._inc_match_stat(0, "builds_made", 4)
	gm._inc_match_stat(1, "rent_collected", 350)
	gm._trigger_victory(gm.players[0], "Teste de Vitória!", "Teste Unitário")
	_check(_match_finished_count == before_count + 1, "(e) sinal match_finished emitido")
	_check(_captured_victory.has("analytics"), "(e) victory_info contém chave analytics")

	var an: Dictionary = _captured_victory.get("analytics", {}) as Dictionary
	_check(an.has("net_worth_history"), "(e) analytics.net_worth_history presente")
	_check(an.has("team_net_worth_history"), "(e) analytics.team_net_worth_history presente")
	_check(int(an.get("rounds_total", 0)) == gm.current_round, "(e) analytics.rounds_total == current_round")
	_check(bool(an.get("is_team_mode", false)) == true, "(e) analytics.is_team_mode == true")
	_check(an.has("causos"), "(e) analytics.causos presente")
	_check(an.has("team_roles"), "(e) analytics.team_roles presente")

	var roles: Dictionary = an.get("team_roles", {}) as Dictionary
	_check(roles.has("p0") and roles.has("p1") and roles.has("p2") and roles.has("p3"), "(e) team_roles cobre todos os jogadores p0..p3")
	_check(str(roles.get("p0", "")) == "Construtor-Chefe", "(e) p0 recebeu papel Construtor-Chefe")
	_check(str(roles.get("p1", "")) == "Barão do Aluguel", "(e) p1 recebeu papel Barão do Aluguel")

func _test_hud_strategic_extras(gm: GameManagerScript) -> void:
	# 1. FFA + Estância Dinâmica + Missões Secretas (nunca vazar missão de rival!)
	gm._reset_match_state()
	gm.set_rules_mode("dynamic")
	gm.set_dynamic_options({
		"initial_draft": false,
		"seasons_enabled": true,
		"secret_missions": true,
		"round_limit": 20,
		"monopoly_goal": 2,
		"net_worth_goal": 6000
	})
	gm.set_house_rules({
		"auction_on_decline": false,
		"starting_cash": 2558,
		"rent_in_jail": true,
		"fim_de_safra": false,
		"auction_interval_rounds": 4
	})
	gm.setup_match(_make_ffa_configs(3, [false, true, true]))
	gm._match_active = true
	var buyables_total: int = gm._count_unowned_buyables()
	_assign_tile(gm, 1, 0)
	_assign_tile(gm, 3, 1)

	# Injeta missão local e missão de rival distinta para testar zero vazamento
	gm._secret_missions[0] = {"id": "LOCAL_M", "title": "Missão Local Secreta", "desc": "Objetivo do humano", "reward": 600, "completed": false}
	gm._secret_missions[1] = {"id": "RIVAL_M", "title": "SEGREDO_RIVAL_PROIBIDO", "desc": "Não deve aparecer", "reward": 600, "completed": false}

	var ffa_snap: Dictionary = gm.get_hud_strategic_extras()
	_check(int(ffa_snap.get("free_lots", -1)) == buyables_total - 2, "(f) free_lots reflete contagem exata de terrenos livres")
	_check(int(ffa_snap.get("max_houses_bank", 0)) == int(gm.board_config.get("max_houses_bank", 32)), "(f) max_houses_bank lido do board_config")
	_check(int(ffa_snap.get("max_hotels_bank", 0)) == int(gm.board_config.get("max_hotels_bank", 12)), "(f) max_hotels_bank lido do board_config")
	_check(int(ffa_snap.get("next_auction_round", 0)) == 4, "(f) next_auction_round == 4 no intervalo 4")

	var ffa_pnw: Dictionary = ffa_snap.get("player_net_worths", {}) as Dictionary
	_check(int(ffa_pnw.get(0, -1)) == gm._compute_individual_net_worth(gm.players[0]), "(f) player_net_worths[0] bate com _compute_individual_net_worth")

	var objs: Array = ffa_snap.get("active_objectives", []) as Array
	var obj_ids: Array[String] = []
	var leaked_rival: bool = false
	for ov: Variant in objs:
		if ov is Dictionary:
			var od: Dictionary = ov as Dictionary
			obj_ids.append(str(od.get("id", "")))
			if str(od.get("detail", "")).contains("SEGREDO_RIVAL_PROIBIDO"):
				leaked_rival = true
	_check("bankruptcy" in obj_ids and "round_limit" in obj_ids and "net_worth_goal" in obj_ids and "monopoly_goal" in obj_ids, "(f) active_objectives inclui metas configuradas")
	_check("secret_mission" in obj_ids, "(f) active_objectives inclui missão secreta local")
	_check(not leaked_rival, "(f) active_objectives nunca vaza missão secreta de rival")

	# 2. Modo 2x2: team_net_worth bate com _compute_team_net_worth
	_setup_clean_match(gm, _make_team_configs(2, 2), "classic")
	_assign_tile(gm, 1, 0)
	_assign_tile(gm, 3, 1)
	var team_snap: Dictionary = gm.get_hud_strategic_extras()
	var tnw_dict: Dictionary = team_snap.get("team_net_worth", {}) as Dictionary
	_check(int(tnw_dict.get(0, -1)) == gm._compute_team_net_worth(0), "(f) team_net_worth[0] bate com _compute_team_net_worth")
	_check(int(tnw_dict.get(1, -1)) == gm._compute_team_net_worth(1), "(f) team_net_worth[1] bate com _compute_team_net_worth")
