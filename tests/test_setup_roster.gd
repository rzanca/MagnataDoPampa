extends SceneTree

const SetupScreenScript = preload("res://ui/SetupScreen.gd")

var _failures: Array[String] = []
var _emitted_configs: Array[Dictionary] = []


func _initialize() -> void:
	var ss: SetupScreenScript = SetupScreenScript.new()
	ss.name = "SetupScreenRosterQA"
	ss.start_match_requested.connect(
		func(cfgs: Array[Dictionary]) -> void: _emitted_configs = cfgs.duplicate(true)
	)
	root.add_child(ss)
	await process_frame

	_run(ss)

	ss.queue_free()
	await process_frame

	if _failures.is_empty():
		print("SETUP ROSTER TESTS PASSED")
		quit(0)
	else:
		for f: String in _failures:
			print("SETUP ROSTER QA FAIL: " + f)
		quit(1)


func _check(cond: bool, label: String) -> void:
	if not cond:
		_failures.append(label)


func _run(ss: SetupScreenScript) -> void:
	# 1. Todos os 6 slots sempre visíveis na Etapa 3
	_check(ss._slot_rows.size() == 6, "6 cartões construídos")
	for i: int in range(6):
		_check(ss._slot_rows[i].visible, "slot %d sempre visível" % i)

	# 2. Subconjunto arbitrário ativo (>=2): ex. slots 0, 3, 5
	ss._set_player_count(2)
	ss._toggle_slot_active(3)
	ss._toggle_slot_active(5)
	ss._toggle_slot_active(1)  # desativa slot 1 -> restam 0, 3, 5 (3 ativos)
	_check(ss._get_active_slot_count() == 3, "contagem ativa == 3 para [0, 3, 5]")
	_emitted_configs.clear()
	ss._on_start_pressed()
	_check(_emitted_configs.size() == 3, "start_match_requested entrega apenas 3 ativos")

	# Não permite desativar abaixo de 2
	ss._toggle_slot_active(3)  # agora 2 ativos (0, 5)
	_check(ss._get_active_slot_count() == 2, "reduz até 2 ativos")
	ss._toggle_slot_active(5)  # deve bloquear
	_check(ss._get_active_slot_count() == 2, "não reduz abaixo de 2 ativos")

	# 3. Formatos 2x2 e 3x3 e 2x2x2 e FFA
	ss.set_team_mode("2v2")
	_check(ss._get_active_slot_count() == 4, "2x2 ativa 4 estanceiros")
	_emitted_configs.clear()
	ss._on_start_pressed()
	_check(_emitted_configs.size() == 4, "2x2 emite 4 configs")

	ss.set_team_mode("3v3")
	_check(ss._get_active_slot_count() == 6, "3x3 ativa 6 estanceiros")
	_emitted_configs.clear()
	ss._on_start_pressed()
	_check(_emitted_configs.size() == 6, "3x3 emite 6 configs")

	# Desativar 1 slot em 3x3 ajusta para Livre automaticamente
	ss._toggle_slot_active(4)
	_check(
		ss.get_team_mode() == "ffa" and ss._get_active_slot_count() == 5,
		"desativar em 3x3 muda para Livre com 5"
	)

	# Regras da partida: leilão periódico no house_rules
	ss._set_rules_mode("classic")
	_check(
		int(ss.get_house_rules().get("auction_interval_rounds", -1)) == 0,
		"Clássico no lobby padrão 0"
	)
	ss._set_rules_mode("dynamic")
	_check(
		int(ss.get_house_rules().get("auction_interval_rounds", -1)) == 3,
		"Dinâmica no lobby padrão 3"
	)
