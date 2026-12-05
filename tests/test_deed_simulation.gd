extends SceneTree

const GameManagerScript = preload("res://core/GameManager.gd")
const TradeAndAuctionHelper = preload("res://ui/shared/TradeAndAuctionHelper.gd")

var _failures: Array[String] = []

func _initialize() -> void:
	var gm: GameManagerScript = GameManagerScript.new()
	gm.name = "GameManagerDeedSimulationQA"
	root.add_child(gm)
	await process_frame
	gm.achievements_file_path = "user://qa_deed_sim_trophies.json"
	gm.autosave_file_path = "user://qa_deed_sim_autosave.json"
	for node_name: String in ["board_view", "hud", "setup_screen"]:
		var n: Node = gm.get(node_name)
		if n != null:
			gm.set(node_name, null)
			if n.get_parent() != null:
				n.get_parent().remove_child(n)
			n.free()

	_test_six_level_projections(gm.tiles)
	_test_uniform_costs_and_payback(gm.tiles)
	_test_mortgage_and_group_block(gm.tiles)
	_test_bank_scarcity_inference_and_gm(gm)
	_test_gamemanager_inspection_and_teams(gm)

	if _failures.is_empty():
		print("DEED SIMULATION TESTS PASSED")
		quit(0)
	else:
		for f: String in _failures:
			print("DEED SIMULATION QA FAIL: " + f)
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

func _assign_tile_owner(gm: GameManagerScript, tile_idx: int, owner_id: int) -> void:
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

func _test_six_level_projections(tiles_data: Array) -> void:
	# Índice inválido e tile não-PROPERTY
	var bad_sim: Dictionary = TradeAndAuctionHelper.calculate_deed_simulation(-1, 3, tiles_data, {}, {}, {})
	_check(int(bad_sim["target_rent"]) == 0 and int(bad_sim["target_level"]) == 3 and not bool(bad_sim["is_buildable"]), "índice inválido retorna dicionário zerado")

	var go_sim: Dictionary = TradeAndAuctionHelper.calculate_deed_simulation(0, 2, tiles_data, {}, {}, {})
	_check(int(go_sim["target_rent"]) == 0 and int(go_sim["unmortgage_cost"]) == 0 and not bool(go_sim["is_buildable"]), "casa START retorna simulação não-construível")

	# Grupo MARROM: tile 1 (Beco do Chimarrão, rent [2, 10, 30, 90, 160, 250]) e tile 3
	# 1) Sem monopólio (dono 0 no tile 1, dono 1 no tile 3)
	var owners_no_mono: Dictionary = {1: 0, 3: 1}
	var sims_no_mono: Array[Dictionary] = TradeAndAuctionHelper.calculate_all_deed_simulations(1, tiles_data, {}, owners_no_mono, {})
	_check(sims_no_mono.size() == 6, "calculate_all_deed_simulations retorna 6 degraus")
	_check(int(sims_no_mono[0]["target_rent"]) == 2 and int(sims_no_mono[0]["rent_delta"]) == 0, "sem monopólio degrau 0 mantém aluguel base P$ 2")
	_check(int(sims_no_mono[3]["target_rent"]) == 90 and int(sims_no_mono[3]["rent_delta"]) == 88, "sem monopólio projeta aluguel teórico do degrau 3")
	for lvl: int in range(6):
		_check(not bool(sims_no_mono[lvl]["is_buildable"]), "sem monopólio degrau %d não construível" % lvl)

	# 2) Com monopólio (dono 0 nos tiles 1 e 3)
	var owners_mono: Dictionary = {1: 0, 3: 0}
	var sims_mono: Array[Dictionary] = TradeAndAuctionHelper.calculate_all_deed_simulations(1, tiles_data, {}, owners_mono, {})
	_check(int(sims_mono[0]["target_rent"]) == 4 and int(sims_mono[0]["rent_delta"]) == 0, "com monopólio degrau 0 dobra aluguel base para P$ 4")
	_check(not bool(sims_mono[0]["is_buildable"]), "degrau 0 nunca é construível")
	var expected_rents: Array[int] = [4, 10, 30, 90, 160, 250]
	for lvl: int in range(1, 6):
		_check(int(sims_mono[lvl]["target_rent"]) == expected_rents[lvl], "degrau %d target_rent == %d" % [lvl, expected_rents[lvl]])
		_check(int(sims_mono[lvl]["rent_delta"]) == expected_rents[lvl] - 4, "degrau %d rent_delta == %d" % [lvl, expected_rents[lvl] - 4])
		_check(bool(sims_mono[lvl]["is_buildable"]), "com monopólio degrau %d é construível" % lvl)

	# 3) Com construções já existentes (tile 1 nível 2 => current_rent = 30, tile 3 nível 2)
	var bld_lvl2: Dictionary = {1: 2, 3: 2}
	var sims_from2: Array[Dictionary] = TradeAndAuctionHelper.calculate_all_deed_simulations(1, tiles_data, bld_lvl2, owners_mono, {})
	_check(int(sims_from2[0]["current_level"]) == 2, "current_level reportado como 2")
	_check(int(sims_from2[0]["rent_delta"]) == 4 - 30 and not bool(sims_from2[0]["is_buildable"]), "degrau 0 abaixo do atual tem rent_delta negativo")
	_check(int(sims_from2[1]["rent_delta"]) == 10 - 30 and not bool(sims_from2[1]["is_buildable"]), "degrau 1 abaixo do atual não é construível")
	_check(int(sims_from2[2]["rent_delta"]) == 0 and not bool(sims_from2[2]["is_buildable"]), "degrau igual ao atual tem rent_delta 0 e is_buildable false")
	_check(int(sims_from2[3]["rent_delta"]) == 60 and bool(sims_from2[3]["is_buildable"]), "degrau 3 acima do atual tem rent_delta +60 e is_buildable true")
	_check(int(sims_from2[5]["rent_delta"]) == 220 and bool(sims_from2[5]["is_buildable"]), "degrau 5 acima do atual tem rent_delta +220 e is_buildable true")

func _test_uniform_costs_and_payback(tiles_data: Array) -> void:
	# Grupo Marrom (tiles 1 e 3, house_cost = 50): A=0, B=0 simulando nível 3
	var owners_brown: Dictionary = {1: 0, 3: 0}
	var sim_brown_3: Dictionary = TradeAndAuctionHelper.calculate_deed_simulation(1, 3, tiles_data, {}, owners_brown, {})
	_check(int(sim_brown_3["incremental_cost"]) == 150, "Marrom A=0->3 incremental_cost == 150")
	_check(int(sim_brown_3["group_uniform_cost"]) == 250, "Marrom A=0,B=0->3 group_uniform_cost == 250")
	# rent_delta = 90 - 4 = 86; payback = 150 / 86
	var expected_pb: float = 150.0 / 86.0
	_check(absf(float(sim_brown_3["payback_visits"]) - expected_pb) < 0.0001, "payback_visits calculado como incremental_cost / rent_delta")

	# Grupo de 3 lotes: AZUL_CLARO (tiles 6, 8, 9; house_cost = 50), simulando Estância (5) no tile 6
	var owners_blue: Dictionary = {6: 0, 8: 0, 9: 0}
	var sim_blue_5: Dictionary = TradeAndAuctionHelper.calculate_deed_simulation(6, 5, tiles_data, {}, owners_blue, {})
	# tile 6 -> 5 (250), tile 8 -> 4 (200), tile 9 -> 4 (200) => 650
	_check(int(sim_blue_5["incremental_cost"]) == 250, "Azul Claro 3 lotes nível 5 incremental_cost == 250")
	_check(int(sim_blue_5["group_uniform_cost"]) == 650, "Azul Claro 3 lotes nível 5 exige pares no 4 (group_uniform_cost == 650)")
	_check(bool(sim_blue_5["is_buildable"]), "Azul Claro nível 5 construível com banco cheio")

	# Multiplicador de Outono (0.8): house_cost 50 -> 40
	var sim_autumn: Dictionary = TradeAndAuctionHelper.calculate_deed_simulation(1, 3, tiles_data, {}, owners_brown, {}, -1, -1, {}, 0.8)
	_check(int(sim_autumn["incremental_cost"]) == 120 and int(sim_autumn["group_uniform_cost"]) == 200, "house_cost_multiplier 0.8 reduz custo da obra de 50 para 40")

func _test_mortgage_and_group_block(tiles_data: Array) -> void:
	# Tile 37: price = 350 => unmortgage_cost = floori(350 * 0.5 * 1.1 + eps) = floori(192.5) = 192
	var owners_dark: Dictionary = {37: 0, 39: 0}
	var mort_37: Dictionary = {37: true}
	var sim_37: Dictionary = TradeAndAuctionHelper.calculate_deed_simulation(37, 0, tiles_data, {}, owners_dark, mort_37)
	_check(int(sim_37["unmortgage_cost"]) == 192, "desipoteca de P$ 350 retorna floori(192.5) == 192")
	_check(int(sim_37["target_rent"]) == 70 and int(sim_37["rent_delta"]) == 70, "lote hipotecado tem aluguel atual P$ 0 e delta igual ao target_rent")

	var sim_37_lvl1: Dictionary = TradeAndAuctionHelper.calculate_deed_simulation(37, 1, tiles_data, {}, owners_dark, mort_37)
	_check(not bool(sim_37_lvl1["is_buildable"]), "lote próprio hipotecado bloqueia construção")

	# Tile 12 (COMPANY): price = 150 => unmortgage_cost = floori(150 * 0.5 * 1.1 + eps) = floori(82.5) = 82
	var sim_12: Dictionary = TradeAndAuctionHelper.calculate_deed_simulation(12, 0, tiles_data, {}, {12: 0}, {12: true})
	_check(int(sim_12["unmortgage_cost"]) == 82, "desipoteca de companhia P$ 150 retorna floori(82.5) == 82")

	# Outro lote do grupo hipotecado bloqueia construção no lote desimpedido
	var owners_brown: Dictionary = {1: 0, 3: 0}
	var mort_partner: Dictionary = {3: true}
	var sim_1_blocked: Dictionary = TradeAndAuctionHelper.calculate_deed_simulation(1, 1, tiles_data, {}, owners_brown, mort_partner)
	_check(not bool(sim_1_blocked["is_buildable"]), "lote parceiro hipotecado no grupo bloqueia construção (is_buildable == false)")

func _test_bank_scarcity_inference_and_gm(gm: GameManagerScript) -> void:
	# Inferência por buildings_map (chamada de 6 argumentos): 32 casas ocupadas em outros lotes
	# 8 lotes com 4 casas cada = 32 casas (tiles 11,13,14, 16,18,19, 21,23)
	var bld_32_houses: Dictionary = {
		11: 4, 13: 4, 14: 4,
		16: 4, 18: 4, 19: 4,
		21: 4, 23: 4
	}
	var owners_brown: Dictionary = {1: 0, 3: 0}
	var sim_no_houses_1: Dictionary = TradeAndAuctionHelper.calculate_deed_simulation(1, 1, gm.tiles, bld_32_houses, owners_brown, {})
	_check(not bool(sim_no_houses_1["is_buildable"]), "inferência via buildings_map bloqueia casa quando 32 casas estão ocupadas")
	var sim_no_houses_5: Dictionary = TradeAndAuctionHelper.calculate_deed_simulation(1, 5, gm.tiles, bld_32_houses, owners_brown, {})
	_check(not bool(sim_no_houses_5["is_buildable"]), "inferência bloqueia hotel a partir de nível 0 quando faltam casas intermediárias")

	# 12 hotéis ocupados em outros lotes (nível 5 em 12 propriedades), nenhuma casa ocupada
	var bld_12_hotels: Dictionary = {
		6: 5, 8: 5, 9: 5,
		11: 5, 13: 5, 14: 5,
		16: 5, 18: 5, 19: 5,
		21: 5, 23: 5, 24: 5
	}
	var sim_no_hotels_5: Dictionary = TradeAndAuctionHelper.calculate_deed_simulation(1, 5, gm.tiles, bld_12_hotels, owners_brown, {})
	_check(not bool(sim_no_hotels_5["is_buildable"]), "inferência via buildings_map bloqueia hotel quando 12 hotéis estão ocupados")
	var sim_hotels_full_houses_ok: Dictionary = TradeAndAuctionHelper.calculate_deed_simulation(1, 4, gm.tiles, bld_12_hotels, owners_brown, {})
	_check(bool(sim_hotels_full_houses_ok["is_buildable"]), "com 12 hotéis ocupados mas casas livres, nível 4 ainda é construível")

	# Via GameManager._build_deed_inspection_info com bank_houses_left = 0 e bank_hotels_left = 0
	gm.set_rules_mode("classic")
	gm.setup_match(_configs(2, false))
	gm.current_player_index = 0
	gm.current_state = gm.TurnState.MANAGEMENT
	var p0_id: int = int(gm.players[0]["id"])
	_assign_tile_owner(gm, 1, p0_id)
	_assign_tile_owner(gm, 3, p0_id)

	gm.bank_houses_left = 0
	gm.bank_hotels_left = 12
	var info_no_houses: Dictionary = gm._build_deed_inspection_info(1)
	var sims_gm_nh: Array = info_no_houses["simulation_levels"]
	_check(sims_gm_nh.size() == 6 and not bool((sims_gm_nh[1] as Dictionary)["is_buildable"]), "GameManager repassa bank_houses_left == 0 bloqueando degrau 1")

	gm.bank_houses_left = 32
	gm.bank_hotels_left = 0
	var info_no_hotels: Dictionary = gm._build_deed_inspection_info(1)
	var sims_gm_nhot: Array = info_no_hotels["simulation_levels"]
	_check(bool((sims_gm_nhot[4] as Dictionary)["is_buildable"]) and not bool((sims_gm_nhot[5] as Dictionary)["is_buildable"]), "GameManager repassa bank_hotels_left == 0 bloqueando apenas degrau 5")

func _test_gamemanager_inspection_and_teams(gm: GameManagerScript) -> void:
	# Modo Times 2x2: player 0 e player 2 são aliados (team_id 0)
	gm.set_rules_mode("classic")
	gm.setup_match(_configs(4, true))
	gm.current_player_index = 0
	gm.current_state = gm.TurnState.MANAGEMENT

	var p0_id: int = int(gm.players[0]["id"])
	var ally_id: int = -1
	for p: Dictionary in gm.players:
		var pid: int = int(p["id"])
		if pid != p0_id and gm.are_allied_players(p0_id, pid):
			ally_id = pid
			break
	_check(ally_id >= 0, "modo 2x2 possui aliado válido")

	_assign_tile_owner(gm, 1, p0_id)
	_assign_tile_owner(gm, 3, ally_id)

	var team_info: Dictionary = gm._build_deed_inspection_info(1)
	var sims: Array = team_info["simulation_levels"]
	_check(sims.size() == 6, "_build_deed_inspection_info retorna 6 simulation_levels para PROPERTY")
	_check(int(team_info["group_owned_count"]) == 2 and int(team_info["group_total_count"]) == 2, "group_owned_count conta posse compartilhada do aliado (2/2)")
	_check(int(team_info["current_rent"]) == 4, "current_rent reflete monopólio compartilhado entre aliados (P$ 4)")
	_check(bool((sims[0] as Dictionary)["target_rent"] == 4), "simulation_levels[0] reflete monopólio de time")
	_check(bool((sims[1] as Dictionary)["is_buildable"]), "simulation_levels[1] libera construção em monopólio de time")
	_check(not bool(team_info["can_buy_tile"]) and str(team_info["buy_tile_label"]) == "", "tile já possuído não permite compra")

	# Tile livre na posição do jogador em EVALUATING libera can_buy_tile
	gm.players[0]["is_bot"] = false
	gm.players[0]["position"] = 6
	gm.current_state = gm.TurnState.EVALUATING
	var buyable_info: Dictionary = gm._build_deed_inspection_info(6)
	_check(bool(buyable_info["can_buy_tile"]), "can_buy_tile true quando jogador humano está sobre lote livre em EVALUATING")
	_check(str(buyable_info["buy_tile_label"]) == "Comprar (P$ 100)", "buy_tile_label formatado como 'Comprar (P$ 100)'")

	# Tile não-PROPERTY retorna simulation_levels vazio e current_rent 0
	var comp_info: Dictionary = gm._build_deed_inspection_info(5)
	_check((comp_info["simulation_levels"] as Array).is_empty() and int(comp_info["current_rent"]) == 0, "tile COMPANY retorna simulation_levels vazio e current_rent 0")
