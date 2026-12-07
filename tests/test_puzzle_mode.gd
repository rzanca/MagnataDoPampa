extends SceneTree

const GameManagerScript = preload("res://core/GameManager.gd")
const PuzzleScenarioScript = preload("res://core/PuzzleScenarioResource.gd")

var _qa_progress_path: String = "user://qa_puzzle_progress.cfg"
var _failures: Array[String] = []
var _puzzle_events: Array[Dictionary] = []
var _last_hud_snapshot: Dictionary = {}

func _initialize() -> void:
	var probe_path: String = "user://qa_puzzle_probe.tmp"
	var probe_f: FileAccess = FileAccess.open(probe_path, FileAccess.WRITE)
	if probe_f != null:
		probe_f.close()
		var abs_probe: String = ProjectSettings.globalize_path(probe_path)
		if abs_probe != "" and FileAccess.file_exists(abs_probe):
			DirAccess.remove_absolute(abs_probe)
	else:
		_qa_progress_path = "res://builds/qa_puzzle_progress.cfg"
	var abs_qa_path: String = ProjectSettings.globalize_path(_qa_progress_path)
	if abs_qa_path != "" and FileAccess.file_exists(abs_qa_path):
		DirAccess.remove_absolute(abs_qa_path)

	var gm: GameManagerScript = GameManagerScript.new()
	gm.name = "GameManagerPuzzleQA"
	root.add_child(gm)
	await process_frame

	gm.achievements_file_path = "res://builds/qa_puzzle_trophies.json"
	gm.autosave_file_path = "res://builds/qa_puzzle_autosave.json"
	gm.puzzle_progress_file_path = _qa_progress_path

	for node_name: String in ["board_view", "hud", "setup_screen", "intro_screen", "match_loading_overlay"]:
		var n: Node = gm.get(node_name)
		if n != null:
			gm.set(node_name, null)
			if n.get_parent() != null:
				n.get_parent().remove_child(n)
			n.free()

	gm.puzzle_completed.connect(_on_puzzle_completed)
	gm.hud_state_synced.connect(_on_hud_state_synced)

	await _test_atomic_load_and_residual_cleanup(gm)
	await _test_dice_queue_and_uniform_building(gm)
	await _test_victory_aliases_and_progress_persistence(gm)
	await _test_defeat_max_turns_and_bankruptcy(gm)
	await _test_instant_restart_and_snapshot(gm)
	await _test_builtin_scenarios_sanity(gm)
	await _test_tres_loading_and_independence()
	await _test_puzzle_technical_overrides(gm)

	if FileAccess.file_exists(abs_qa_path):
		DirAccess.remove_absolute(abs_qa_path)

	if _failures.is_empty():
		print("PUZZLE MODE TESTS PASSED")
		quit(0)
	else:
		for f: String in _failures:
			print("PUZZLE MODE QA FAIL: " + f)
		quit(1)

func _on_puzzle_completed(scenario_id: String, success: bool, stars: int) -> void:
	_puzzle_events.append({
		"scenario_id": scenario_id,
		"success": success,
		"stars": stars
	})

func _on_hud_state_synced(snapshot: Dictionary) -> void:
	_last_hud_snapshot = snapshot.duplicate(true)

func _check(cond: bool, label: String) -> void:
	if not cond:
		_failures.append(label)

func _make_dummy_configs() -> Array[Dictionary]:
	return [
		{
			"name": "Dummy1",
			"is_bot": false,
			"peer_id": 1,
			"pawn_id": "cuia",
			"pawn_name": "Cuia",
			"pawn_code": "CU",
			"color_hex": "#E11D48",
			"team_id": -1,
			"team_name": "",
			"team_color_hex": ""
		},
		{
			"name": "Dummy2",
			"is_bot": true,
			"peer_id": 0,
			"pawn_id": "chapeu",
			"pawn_name": "Chapéu",
			"pawn_code": "CH",
			"color_hex": "#10B981",
			"team_id": -1,
			"team_name": "",
			"team_color_hex": ""
		}
	]

func _test_atomic_load_and_residual_cleanup(gm: GameManagerScript) -> void:
	# Sujar estado anterior com partida dinâmica e propriedades/casas
	gm.set_rules_mode("dynamic")
	gm.setup_match(_make_dummy_configs())
	gm.property_owners[11] = 0
	gm.property_buildings[11] = 4
	gm.mortgaged_tiles[12] = true
	gm.bank_houses_left = 20
	gm.bank_hotels_left = 8
	gm.current_round = 7

	var sc: PuzzleScenarioResource = PuzzleScenarioScript.new()
	sc.scenario_id = "qa_atomic"
	sc.title = "QA Atomic"
	sc.description = "Teste carga atômica"
	sc.max_turns = 3
	sc.initial_cash = {0: 777, 1: 888}
	sc.initial_ownership = {6: 0, 8: 0, 9: 0, 14: 1}
	sc.initial_buildings = {6: 2, 8: 5}
	sc.initial_mortgages = {9: true}
	sc.initial_positions = {0: 10, 1: 20}
	sc.deterministic_dice_queue = [Vector2i(1, 2), Vector2i(3, 4)]
	sc.target_objectives = [
		{"type": "cash_above", "amount": 9999, "label": "Meta alta"}
	]

	_puzzle_events.clear()
	gm.load_puzzle_scenario(sc)

	_check(gm.is_puzzle_mode(), "(a) is_puzzle_mode() == true")
	_check(not gm.property_owners.has(11), "(a) propriedade residual 11 limpa")
	_check(not gm.mortgaged_tiles.has(12), "(a) hipoteca residual 12 limpa")
	_check(gm.current_round == 1, "(a) rodada reiniciada para 1")
	_check(int(gm.players[0]["money"]) == 777, "(a) cash jogador 0 == 777")
	_check(int(gm.players[1]["money"]) == 888, "(a) cash jogador 1 == 888")
	_check(int(gm.players[0]["position"]) == 10, "(a) posição jogador 0 == 10")
	_check(int(gm.players[1]["position"]) == 20, "(a) posição jogador 1 == 20")
	_check(int(gm.property_owners.get(6, -1)) == 0 and int(gm.property_owners.get(14, -1)) == 1, "(a) ownership aplicado corretamente")
	_check(int(gm.property_buildings.get(6, 0)) == 2 and int(gm.property_buildings.get(8, 0)) == 5, "(a) buildings aplicados corretamente")
	_check(gm.bank_houses_left == 30, "(a) bank_houses_left descontado para 30 (32 - 2)")
	_check(gm.bank_hotels_left == 11, "(a) bank_hotels_left descontado para 11 (12 - 1)")
	_check(bool(gm.mortgaged_tiles.get(9, false)), "(a) hipoteca inicial aplicada no lote 9")
	_check(not bool(gm.mortgaged_tiles.get(6, false)), "(a) lote 6 sem hipoteca")
	_check(gm.players.size() == 2 and bool(gm.players[1]["is_bot"]), "(a) rival bot criado quando player_configs vazio")

func _test_dice_queue_and_uniform_building(gm: GameManagerScript) -> void:
	var sc: PuzzleScenarioResource = PuzzleScenarioScript.new()
	sc.scenario_id = "qa_dice_build"
	sc.title = "QA Dice & Build"
	sc.description = "Fila de dados e obra uniforme"
	sc.max_turns = 3
	sc.initial_cash = {0: 500, 1: 1000}
	sc.initial_ownership = {1: 0, 3: 0}
	sc.initial_buildings = {}
	sc.initial_mortgages = {}
	sc.initial_positions = {0: 0, 1: 10}
	# Roll 1: 1+2 = 3 (casa 3 -> Vila da Bombacha, própria); Roll 2: 2+5 = 7 (casa 10 -> Xadrez visita)
	sc.deterministic_dice_queue = [Vector2i(1, 2), Vector2i(2, 5)]
	sc.target_objectives = [
		{"type": "min_buildings", "count": 4, "label": "4 casas"}
	]

	gm.load_puzzle_scenario(sc)
	await gm.roll_dice()
	_check(int(gm.players[0]["position"]) == 3, "(b) primeiro roll consumiu Vector2i(1, 2) levando da casa 0 à casa 3")

	# Testar construção uniforme no grupo MARROM (1 e 3, house_cost = 50):
	gm.build_on_property(1)
	_check(int(gm.property_buildings.get(1, 0)) == 1, "(b) 1a casa construída no lote 1")
	# Tentar construir 2a casa no lote 1 antes do lote 3 ter 1 casa deve ser recusado
	gm.build_on_property(1)
	_check(int(gm.property_buildings.get(1, 0)) == 1, "(b) regra uniforme bloqueia diferença > 1 casa no grupo")
	# Construir no lote 3 agora é permitido
	gm.build_on_property(3)
	_check(int(gm.property_buildings.get(3, 0)) == 1, "(b) construção equilibrada aceita no lote 3")

	# Carrinho desequilibrado deve falhar
	var bad_cart: bool = gm.apply_construction_cart({1: 3, 3: 1})
	_check(not bad_cart, "(b) carrinho com diferença > 1 recusado")

	# Verificar consumo do segundo par da fila
	gm.end_turn()
	# Avançar turno do bot manualmente para evitar wait assíncrono de bot
	gm._bot_turn_token += 1
	gm._is_bot_thinking = false
	gm.current_player_index = 0
	gm.current_state = gm.TurnState.WAITING_ROLL
	await gm.roll_dice()
	_check(int(gm.players[0]["position"]) == 10, "(b) segundo roll consumiu Vector2i(2, 5) levando da casa 3 à casa 10")
	var snap_after: Dictionary = gm.get_puzzle_snapshot()
	_check((snap_after["dice_queue"] as Array).is_empty(), "(b) fila de dados esvaziada na ordem estrita")

func _test_victory_aliases_and_progress_persistence(gm: GameManagerScript) -> void:
	var sc: PuzzleScenarioResource = PuzzleScenarioScript.new()
	sc.scenario_id = "qa_victory_alias"
	sc.title = "QA Victory & Alias"
	sc.description = "Alias gold->AMARELO e vitória"
	sc.max_turns = 2
	sc.initial_cash = {0: 350, 1: 1000}
	sc.initial_ownership = {26: 0, 27: 0} # 26, 27 AMARELO (falta 29 Cascata do Caracol P$ 280)
	sc.initial_positions = {0: 27, 1: 10}
	sc.deterministic_dice_queue = [Vector2i(1, 1)] # 27 + 2 = 29
	sc.target_objectives = [
		{"type": "own_color_group", "group": "gold", "label": "Monopólio Ouro"},
		{"type": "net_worth_above", "amount": 850, "label": "Patrimônio >= 850"},
		{"type": "survive_without_bankruptcy", "label": "Sem falir"}
	]

	_puzzle_events.clear()
	gm.load_puzzle_scenario(sc)
	_check(_puzzle_events.is_empty(), "(c) não vence antes de comprar o último lote")

	await gm.roll_dice()
	_check(int(gm.players[0]["position"]) == 29, "(c) avançou para casa 29 Cascata do Caracol")
	gm.buy_current_property()

	# Cash: 350 - 280 = 70; imóveis: 260 + 260 + 280 = 800; net worth = 870 >= 850
	_check(_puzzle_events.size() == 1, "(c) emitiu puzzle_completed exatamente 1 vez")
	if _puzzle_events.size() >= 1:
		var ev: Dictionary = _puzzle_events[0]
		_check(str(ev["scenario_id"]) == "qa_victory_alias", "(c) scenario_id correto no sinal")
		_check(bool(ev["success"]) == true, "(c) success == true")
		var stars: int = int(ev["stars"])
		_check(stars >= 1 and stars <= 3, "(c) stars entre 1 e 3")

	var prog: Dictionary = PuzzleScenarioScript.load_progress(_qa_progress_path)
	var saved_entry: Dictionary = prog.get("qa_victory_alias", {}) as Dictionary
	_check(prog.has("qa_victory_alias") and bool(saved_entry.get("completed", false)), "(c) progresso salvo em ConfigFile QA")
	var saved_stars: int = int(saved_entry.get("stars", 0))
	_check(saved_stars >= 1 and saved_stars <= 3, "(c) estrelas salvas válidas")

	# Garantir que salvar 1 estrela depois não rebaixa o recorde de 3 estrelas
	PuzzleScenarioScript.save_scenario_progress("qa_victory_alias", 1, _qa_progress_path)
	var prog_after: Dictionary = PuzzleScenarioScript.load_progress(_qa_progress_path)
	var saved_after_entry: Dictionary = prog_after.get("qa_victory_alias", {}) as Dictionary
	_check(int(saved_after_entry.get("stars", 0)) == saved_stars, "(c) preserva maior número de estrelas")

func _test_defeat_max_turns_and_bankruptcy(gm: GameManagerScript) -> void:
	# 1) Derrota ao esgotar max_turns
	var sc_turns: PuzzleScenarioResource = PuzzleScenarioScript.new()
	sc_turns.scenario_id = "qa_fail_turns"
	sc_turns.title = "QA Fail Turns"
	sc_turns.description = "Esgotar turnos"
	sc_turns.max_turns = 1
	sc_turns.initial_cash = {0: 300, 1: 1000}
	sc_turns.initial_positions = {0: 0, 1: 10}
	sc_turns.deterministic_dice_queue = [Vector2i(1, 1)]
	sc_turns.target_objectives = [
		{"type": "cash_above", "amount": 5000, "label": "Inalcançável"}
	]

	_puzzle_events.clear()
	gm.load_puzzle_scenario(sc_turns)
	gm.current_state = gm.TurnState.MANAGEMENT
	gm.end_turn()
	_check(_puzzle_events.size() == 1, "(d) emitiu puzzle_completed ao esgotar max_turns")
	if _puzzle_events.size() >= 1:
		_check(not bool(_puzzle_events[0]["success"]) and int(_puzzle_events[0]["stars"]) == 0, "(d) derrota por max_turns emite success=false, stars=0")

	# 2) Derrota por falência ao cair no Imposto (casa 4: TAX 200) com caixa 50 e sem bens
	var sc_bank: PuzzleScenarioResource = PuzzleScenarioScript.new()
	sc_bank.scenario_id = "qa_fail_bankrupt"
	sc_bank.title = "QA Fail Bankrupt"
	sc_bank.description = "Falência por imposto"
	sc_bank.max_turns = 3
	sc_bank.initial_cash = {0: 50, 1: 1000}
	sc_bank.initial_positions = {0: 0, 1: 10}
	sc_bank.deterministic_dice_queue = [Vector2i(2, 2)] # 0 + 4 = 4 (Imposto da Erva-Mate: P$ 200)
	sc_bank.target_objectives = [
		{"type": "cash_above", "amount": 500, "label": "Caixa >= 500"},
		{"type": "survive_without_bankruptcy", "label": "Sobreviver"}
	]

	_puzzle_events.clear()
	gm.load_puzzle_scenario(sc_bank)
	await gm.roll_dice()
	_check(bool(gm.players[0]["bankrupt"]), "(d) jogador 0 faliu no imposto sem ativos")
	_check(_puzzle_events.size() == 1, "(d) emitiu puzzle_completed na falência")
	if _puzzle_events.size() >= 1:
		_check(not bool(_puzzle_events[0]["success"]) and int(_puzzle_events[0]["stars"]) == 0, "(d) derrota por falência emite success=false, stars=0")

func _test_instant_restart_and_snapshot(gm: GameManagerScript) -> void:
	var sc: PuzzleScenarioResource = PuzzleScenarioScript.new()
	sc.scenario_id = "qa_restart"
	sc.title = "QA Restart"
	sc.description = "Teste de reinício"
	sc.max_turns = 2
	sc.initial_cash = {0: 450, 1: 1000}
	sc.initial_ownership = {1: 0, 3: 0}
	sc.initial_buildings = {1: 1}
	sc.initial_positions = {0: 0, 1: 10}
	sc.deterministic_dice_queue = [Vector2i(1, 2), Vector2i(2, 3)]
	sc.target_objectives = [
		{"type": "min_buildings", "count": 4, "label": "4 casas"}
	]

	gm.load_puzzle_scenario(sc)
	_check(_last_hud_snapshot.has("puzzle"), "(e) hud_state_synced contém chave 'puzzle'")
	var puz_snap_0: Dictionary = _last_hud_snapshot.get("puzzle", {})
	_check(bool(puz_snap_0.get("is_puzzle_mode", false)), "(e) snapshot['puzzle']['is_puzzle_mode'] == true")
	_check(int(puz_snap_0.get("turns_remaining", -1)) == 2, "(e) turns_remaining inicial == 2")

	# Modificar estado: rolar, construir, gastar caixa
	await gm.roll_dice()
	gm.build_on_property(3)
	_check(int(gm.players[0]["money"]) == 400, "(e) caixa descontou 50 após construção")
	_check(gm.bank_houses_left == 30, "(e) estoque de casas do banco == 30")

	var orphans_before: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var t0: int = Time.get_ticks_usec()
	gm.restart_current_puzzle()
	var elapsed_sec: float = float(Time.get_ticks_usec() - t0) / 1000000.0
	var orphans_after: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))

	_check(elapsed_sec < 1.0, "(e) restart_current_puzzle() executou em < 1.0s (%.4fs)" % elapsed_sec)
	_check(orphans_after <= orphans_before, "(e) restart_current_puzzle() não gerou nós órfãos (%d -> %d)" % [orphans_before, orphans_after])
	_check(int(gm.players[0]["money"]) == 450, "(e) caixa restaurado para 450")
	_check(int(gm.players[0]["position"]) == 0, "(e) posição restaurada para 0")
	_check(gm.bank_houses_left == 31, "(e) estoque de casas restaurado para 31")
	_check(int(gm.property_buildings.get(1, 0)) == 1 and not gm.property_buildings.has(3), "(e) construções restauradas")
	var snap_restored: Dictionary = gm.get_puzzle_snapshot()
	_check(int(snap_restored.get("turns_remaining", -1)) == 2, "(e) turns_remaining restaurado para 2")
	_check((snap_restored.get("dice_queue", []) as Array).size() == 2, "(e) fila de dados restaurada para 2 pares")

func _test_builtin_scenarios_sanity(gm: GameManagerScript) -> void:
	var builtins: Array[PuzzleScenarioResource] = PuzzleScenarioScript.build_builtin_scenarios()
	_check(builtins.size() == 4, "(e) build_builtin_scenarios retorna 4 cenários oficiais")

	# Validar que todos os 4 carregam sem auto-vitória imediata e que cada um é vencível
	for sc: PuzzleScenarioResource in builtins:
		_puzzle_events.clear()
		gm.load_puzzle_scenario(sc)
		_check(_puzzle_events.is_empty(), "(e) cenário %s não auto-vence ao carregar" % sc.scenario_id)

	# Simular vitória no Desafio #01
	_puzzle_events.clear()
	gm.load_puzzle_scenario(builtins[0])
	await gm.roll_dice() # 0 + (1+2) = 3
	gm.buy_current_property()
	_check(_puzzle_events.size() == 1 and bool(_puzzle_events[0]["success"]), "(e) Desafio #01 vencível")

	# Simular vitória no Desafio #02
	_puzzle_events.clear()
	gm.load_puzzle_scenario(builtins[1])
	await gm.roll_dice() # 36 + (1+3) = 0 (+200 Pilas)
	var ok_p2: bool = gm.apply_construction_cart({6: 1, 8: 1, 9: 1})
	_check(ok_p2 and _puzzle_events.size() == 1 and bool(_puzzle_events[0]["success"]), "(e) Desafio #02 vencível")

	# Simular vitória no Desafio #03
	_puzzle_events.clear()
	gm.load_puzzle_scenario(builtins[2])
	await gm.roll_dice() # 19 + (3+4) = 26
	gm.toggle_mortgage(26)
	_check(_puzzle_events.size() == 1 and bool(_puzzle_events[0]["success"]), "(e) Desafio #03 vencível")

	# Simular vitória no Desafio #04
	_puzzle_events.clear()
	gm.load_puzzle_scenario(builtins[3])
	var ok_p4: bool = gm.apply_construction_cart({37: 4, 39: 4})
	_check(ok_p4 and _puzzle_events.size() == 1 and bool(_puzzle_events[0]["success"]), "(e) Desafio #04 vencível")


func _test_tres_loading_and_independence() -> void:
	_check(PuzzleScenarioScript.BUILTIN_SCENARIO_PATHS.size() == 4, "(f) BUILTIN_SCENARIO_PATHS possui 4 caminhos")
	for path: String in PuzzleScenarioScript.BUILTIN_SCENARIO_PATHS:
		_check(ResourceLoader.exists(path), "(f) arquivo .tres existe: %s" % path)
		var loaded_raw: Resource = ResourceLoader.load(path)
		_check(loaded_raw != null and loaded_raw is PuzzleScenarioResource, "(f) ResourceLoader.load carregou PuzzleScenarioResource: %s" % path)
		var copy_a: PuzzleScenarioResource = PuzzleScenarioScript.load_scenario_from_path(path)
		var copy_b: PuzzleScenarioResource = PuzzleScenarioScript.load_scenario_from_path(path)
		_check(copy_a != null and copy_b != null and copy_a != copy_b, "(f) load_scenario_from_path retorna instâncias distintas: %s" % path)
		if copy_a != null and copy_b != null:
			var orig_turns: int = copy_b.max_turns
			copy_a.max_turns = 999
			_check(copy_b.max_turns == orig_turns, "(f) mutação em cópia não afeta outras instâncias: %s" % path)

	var builtins: Array[PuzzleScenarioResource] = PuzzleScenarioScript.build_builtin_scenarios()
	_check(builtins.size() == 4, "(f) build_builtin_scenarios retorna 4 cenários")
	if builtins.size() == 4:
		_check(builtins[0].scenario_id == "puz_01_primeiro_monopolio" and builtins[0].max_turns == 2 and int(builtins[0].initial_cash.get(0, 0)) == 500 and int(builtins[0].initial_ownership.get(1, -1)) == 0, "(f) puz_01 paridade")
		_check(builtins[1].scenario_id == "puz_02_obra_equilibrada" and builtins[1].max_turns == 2 and int(builtins[1].initial_cash.get(0, 0)) == 350 and builtins[1].initial_ownership.size() == 3, "(f) puz_02 paridade")
		_check(builtins[2].scenario_id == "puz_03_cerco_de_bage" and builtins[2].max_turns == 2 and int(builtins[2].initial_cash.get(0, 0)) == 420 and int(builtins[2].initial_ownership.get(24, -1)) == 1, "(f) puz_03 paridade")
		_check(builtins[3].scenario_id == "puz_04_estancia_real" and builtins[3].max_turns == 3 and int(builtins[3].initial_buildings.get(37, 0)) == 3 and int(builtins[3].initial_buildings.get(39, 0)) == 3, "(f) puz_04 paridade")


func _test_puzzle_technical_overrides(gm: GameManagerScript) -> void:
	var sc: PuzzleScenarioResource = PuzzleScenarioScript.new()
	sc.scenario_id = "qa_tech_overrides"
	sc.title = "QA Overrides"
	sc.description = "Teste overrides técnicos"
	sc.max_turns = 3
	sc.rules_mode = "dynamic"
	sc.seasons_enabled = true
	sc.starting_round = 25
	sc.fim_de_safra_enabled = true
	sc.auction_on_decline = true
	sc.initial_cash = {0: 500, 1: 1000}
	sc.initial_ownership = {1: 0}
	sc.initial_mortgages = {1: true}
	sc.initial_positions = {0: 0, 1: 10}
	sc.initial_passes = {0: 2}
	sc.initial_mortgage_rounds = {1: 25}
	sc.deterministic_dice_queue = [Vector2i(1, 2)]
	sc.target_objectives = [
		{"type": "cash_above", "amount": 9999, "label": "Meta alta"}
	]

	gm.load_puzzle_scenario(sc)
	_check(gm.is_fim_de_safra_active(), "(g) is_fim_de_safra_active() == true")
	_check(gm.is_passe_porteira_enabled(), "(g) is_passe_porteira_enabled() == true")
	_check(gm.current_round == 25, "(g) current_round == 25")
	_check(int(gm.players[0].get("passes_porteira", 0)) == 2, "(g) players[0]['passes_porteira'] == 2")
	_check(gm._seasons_enabled == true, "(g) _seasons_enabled == true")
	_check(bool(gm._house_rules.get("auction_on_decline", false)) == true, "(g) _house_rules['auction_on_decline'] == true")
	_check(int(gm.mortgaged_properties_rounds.get(1, 0)) == 25, "(g) mortgaged_properties_rounds[1] == 25")
