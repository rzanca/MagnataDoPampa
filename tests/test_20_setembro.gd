extends SceneTree

const GameManagerScript = preload("res://core/GameManager.gd")

var _failures: Array[String] = []


func _initialize() -> void:
	var gm: GameManagerScript = GameManagerScript.new()
	gm.name = "GameManager20SetembroQA"
	root.add_child(gm)
	await process_frame
	gm.achievements_file_path = "user://qa_20set_trophies.json"
	gm.autosave_file_path = "user://qa_20set_autosave.json"
	for node_name: String in ["board_view", "hud", "setup_screen"]:
		var n: Node = gm.get(node_name) as Node
		if n != null:
			gm.set(node_name, null)
			if n.get_parent() != null:
				n.get_parent().remove_child(n)
			n.free()

	_run(gm)

	if _failures.is_empty():
		print("20 DE SETEMBRO TESTS PASSED")
		quit(0)
	else:
		for f: String in _failures:
			print("20 SETEMBRO QA FAIL: " + f)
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
				"name": "Estanceiro%d" % (i + 1),
				"is_bot": true,
				"peer_id": 0,
				"pawn_id": "cuia",
				"pawn_name": "Cuia",
				"pawn_code": "CU",
				"color_hex": colors[i % colors.size()],
				"team_id": (i % 2) if teams else -1,
				"team_name": ("Time %d" % (i % 2)) if teams else "",
				"team_color_hex": colors[i % colors.size()] if teams else ""
			}
		)
	return out


func _mark_all_lots_owned(gm: GameManagerScript, owner_id: int) -> void:
	for i: int in range(gm.tiles.size()):
		var tt: String = str(gm.tiles[i].get("type", ""))
		if tt == "PROPERTY" or tt == "COMPANY":
			gm.property_owners[i] = owner_id


func _run(gm: GameManagerScript) -> void:
	# 1. Com lote livre -> convoca leilão 1x na rodada; 2a visita cai para rateio
	gm.set_rules_mode("classic")
	gm.setup_match(_configs(3, false))
	var p0: Dictionary = gm.players[0]
	var p1: Dictionary = gm.players[1]
	gm._last_20_setembro_turn_key = -1
	gm._trigger_20_setembro_event(p0, 20)
	_check(gm._is_auction_active(), "com lote livre 20 de Setembro abre leilão")
	_check(gm._auction_round_flag == gm.current_round, "marca _auction_round_flag na rodada")
	gm._process(5.5)
	_check(not gm._is_auction_active(), "leilão encerra após relógio")

	# Sem dupla coleta no mesmo turno do mesmo jogador
	var m0_before: int = int(p0["money"])
	gm._trigger_20_setembro_event(p0, 20)
	_check(
		int(p0["money"]) == m0_before and not gm._is_auction_active(),
		"sem dupla coleta no mesmo turno"
	)

	# Segundo jogador na mesma rodada não abre outro leilão -> faz rateio soma zero
	var p1_before: int = int(p1["money"])
	var p0_before: int = int(p0["money"])
	var p2_before: int = int(gm.players[2]["money"])
	gm._last_20_setembro_turn_key = -1
	gm._trigger_20_setembro_event(p1, 20)
	_check(not gm._is_auction_active(), "não abre 2o leilão na mesma rodada")
	_check(int(p1["money"]) == p1_before + 40, "rateio soma +20 por rival solvente (+40)")
	_check(
		int(p0["money"]) == p0_before - 20 and int(gm.players[2]["money"]) == p2_before - 20,
		"rivais debitados exatamente em 20 Pilas"
	)

	# 2. Sem lote livre e sem rivais solventes -> fallback reduzido (+25 Pilas)
	gm.setup_match(_configs(3, false))
	_mark_all_lots_owned(gm, int(gm.players[0]["id"]))
	gm.players[1]["money"] = 10
	gm.players[2]["money"] = 0
	var p0_fall_before: int = int(gm.players[0]["money"])
	gm._last_20_setembro_turn_key = -1
	gm._trigger_20_setembro_event(gm.players[0], 20)
	_check(not gm._is_auction_active(), "sem lote livre não abre leilão")
	_check(
		int(gm.players[0]["money"]) == p0_fall_before + 25,
		"fallback sem rivais solventes credita +25 Pilas"
	)

	# 3. Modo times 2x2: aliado não paga aliado e carteira compartilhada
	# é creditada corretamente uma única vez
	gm.setup_match(_configs(4, true))
	_mark_all_lots_owned(gm, int(gm.players[0]["id"]))
	var t0_before: int = int(gm._team_wallets[0])
	var t1_before: int = int(gm._team_wallets[1])
	gm._last_20_setembro_turn_key = -1
	gm._trigger_20_setembro_event(gm.players[0], 20)
	_check(
		int(gm._team_wallets[0]) == t0_before + 20,
		"equipe 0 recebe +20 de 1 equipe rival (aliado não paga)"
	)
	_check(
		int(gm._team_wallets[1]) == t1_before - 20,
		"equipe 1 paga exatamente -20 na carteira compartilhada"
	)
	_check(
		int(gm.players[0]["money"]) == int(gm.players[2]["money"]),
		"aliados mantêm saldo compartilhado sincronizado"
	)
