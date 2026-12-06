extends SceneTree

const GameManagerScript = preload("res://core/GameManager.gd")
const GameHUDScript = preload("res://ui/GameHUD.gd")
const FloatingTextSpawnerScript = preload("res://ui/shared/FloatingTextSpawner.gd")

var _failures: Array[String] = []


func _initialize() -> void:
	_test_hud_toast_dedupe()
	await _test_team_balance_float_dedupe()
	await _test_core_mission_and_network_toast_dedupe()

	if _failures.is_empty():
		print("TOAST DEDUPE TESTS PASSED")
		quit(0)
	else:
		for f: String in _failures:
			print("TOAST DEDUPE FAIL: " + f)
		quit(1)


func _check(cond: bool, msg: String) -> void:
	if not cond:
		_failures.append(msg)


func _test_hud_toast_dedupe() -> void:
	var hud: GameHUDScript = GameHUDScript.new()
	root.add_child(hud)
	hud.reset_toast_dedupe_state()

	# Mesmo event_id bloqueia segunda chamada mesmo após intervalo
	_check(
		hud.should_accept_toast("20 de Setembro!", "+P$ 40", "chance", 101, 1000),
		"(hud) aceita primeiro toast event_id=101"
	)
	_check(
		not hud.should_accept_toast("20 de Setembro!", "+P$ 40", "chance", 101, 4000),
		"(hud) dedupa mesmo event_id=101"
	)

	# Sem event_id: chave normalizada bloqueia dentro de 1500ms e aceita após >1500ms
	_check(
		hud.should_accept_toast("Leilão Aberto!", "Pelotas", "turn", -1, 5000),
		"(hud) aceita primeiro toast por chave"
	)
	_check(
		not hud.should_accept_toast("  leilão aberto! ", "pelotas", "TURN", -1, 5900),
		"(hud) bloqueia duplicata dentro de 1.5s"
	)
	_check(
		hud.should_accept_toast("Leilão Aberto!", "Pelotas", "turn", -1, 6600),
		"(hud) aceita após janela de 1.5s expirar"
	)

	# show_event_toast contagem real via HUD anexado
	hud.reset_toast_dedupe_state()
	hud.show_event_toast("Estação: Verão!", "Efeito ativo", "chance", 77, true)
	hud.show_event_toast("Estação: Verão!", "Efeito ativo", "chance", 77, true)
	_check(
		hud.get_accepted_toast_count() == 1,
		"(hud) show_event_toast com event_id repetido exibe apenas 1x"
	)

	hud.queue_free()


func _test_team_balance_float_dedupe() -> void:
	var spawner: FloatingTextSpawnerScript = FloatingTextSpawnerScript.new()
	root.add_child(spawner)
	spawner.setup(false)
	await process_frame

	# 1. FFA: 2 jogadores alteram saldo -> 2 floats
	spawner.reset_tracking()
	var ffa_init: Array[Dictionary] = [
		{"id": 0, "money": 2558, "team_id": -1}, {"id": 1, "money": 2558, "team_id": -1}
	]
	spawner.sync_players_balances(ffa_init)
	_check(spawner.get_last_sync_float_count() == 0, "(ffa) sync inicial não gera floats")
	var ffa_next: Array[Dictionary] = [
		{"id": 0, "money": 2358, "team_id": -1}, {"id": 1, "money": 2758, "team_id": -1}
	]
	spawner.sync_players_balances(ffa_next)
	_check(
		spawner.get_last_sync_float_count() == 2,
		(
			"(ffa) 2 alterações individuais geram 2 floats (recebido %d)"
			% spawner.get_last_sync_float_count()
		)
	)

	# 2. Modo 2x2: saldo compartilhado atualizado nos 2 colegas -> APENAS 1 float por equipe!
	spawner.reset_tracking()
	var t2x2_init: Array[Dictionary] = [
		{"id": 0, "money": 2558, "team_id": 0},
		{"id": 1, "money": 2558, "team_id": 0},
		{"id": 2, "money": 2558, "team_id": 1},
		{"id": 3, "money": 2558, "team_id": 1}
	]
	spawner.sync_players_balances(t2x2_init)
	var t2x2_delta: Array[Dictionary] = [
		{"id": 0, "money": 2758, "team_id": 0},
		{"id": 1, "money": 2758, "team_id": 0},
		{"id": 2, "money": 2558, "team_id": 1},
		{"id": 3, "money": 2558, "team_id": 1}
	]
	spawner.sync_players_balances(t2x2_delta)
	_check(
		spawner.get_last_sync_float_count() == 1,
		(
			"(2x2) crédito compartilhado em 2 colegas gera apenas 1 float (recebido %d)"
			% spawner.get_last_sync_float_count()
		)
	)

	# 3. Modo 3x3: crédito no time 0 (3 colegas) + débito no time 1 (3 colegas)
	# -> 2 floats totais (1 por equipe)
	spawner.reset_tracking()
	var t3x3_init: Array[Dictionary] = [
		{"id": 0, "money": 2558, "team_id": 0},
		{"id": 1, "money": 2558, "team_id": 0},
		{"id": 2, "money": 2558, "team_id": 0},
		{"id": 3, "money": 2558, "team_id": 1},
		{"id": 4, "money": 2558, "team_id": 1},
		{"id": 5, "money": 2558, "team_id": 1}
	]
	spawner.sync_players_balances(t3x3_init)
	var t3x3_delta: Array[Dictionary] = [
		{"id": 0, "money": 2758, "team_id": 0},
		{"id": 1, "money": 2758, "team_id": 0},
		{"id": 2, "money": 2758, "team_id": 0},
		{"id": 3, "money": 2358, "team_id": 1},
		{"id": 4, "money": 2358, "team_id": 1},
		{"id": 5, "money": 2358, "team_id": 1}
	]
	spawner.sync_players_balances(t3x3_delta)
	_check(
		spawner.get_last_sync_float_count() == 2,
		(
			"(3x3) transferência entre 2 equipes de 3 membros gera 2 floats (recebido %d)"
			% spawner.get_last_sync_float_count()
		)
	)

	spawner.queue_free()


func _test_core_mission_and_network_toast_dedupe() -> void:
	var gm: GameManagerScript = GameManagerScript.new()
	gm.name = "GameManagerToastQA"
	root.add_child(gm)
	await process_frame
	for node_name: String in [
		"board_view", "setup_screen", "intro_screen", "match_loading_overlay"
	]:
		var n: Node = gm.get(node_name) as Node
		if n != null:
			gm.set(node_name, null)
			n.queue_free()

	var hud: GameHUDScript = gm.hud
	_check(hud != null, "(core) GameManager criou HUD")
	if hud == null:
		return

	# Hotseat 2x2: missão secreta da equipe concluída com 2 humanos locais só pode gerar 1 toast
	gm._reset_match_state()
	gm.set_rules_mode("dynamic")
	gm.set_dynamic_options(
		{
			"secret_missions": true,
			"seasons_enabled": false,
			"initial_draft": false,
			"round_limit": 0,
			"monopoly_goal": 0,
			"net_worth_goal": 0
		}
	)
	var team_cfgs: Array[Dictionary] = [
		{
			"name": "Hum1",
			"is_bot": false,
			"peer_id": 1,
			"pawn_id": "cuia",
			"pawn_name": "Cuia",
			"pawn_code": "CU",
			"color_hex": "#E11D48",
			"team_id": 0,
			"team_name": "Sul",
			"team_color_hex": "#E11D48"
		},
		{
			"name": "Hum2",
			"is_bot": false,
			"peer_id": 1,
			"pawn_id": "chapeu",
			"pawn_name": "Chapéu",
			"pawn_code": "CH",
			"color_hex": "#E11D48",
			"team_id": 0,
			"team_name": "Sul",
			"team_color_hex": "#E11D48"
		},
		{
			"name": "Bot1",
			"is_bot": true,
			"peer_id": 0,
			"pawn_id": "cavalo",
			"pawn_name": "Cavalo",
			"pawn_code": "CA",
			"color_hex": "#10B981",
			"team_id": 1,
			"team_name": "Norte",
			"team_color_hex": "#10B981"
		},
		{
			"name": "Bot2",
			"is_bot": true,
			"peer_id": 0,
			"pawn_id": "espeto",
			"pawn_name": "Espeto",
			"pawn_code": "ES",
			"color_hex": "#10B981",
			"team_id": 1,
			"team_name": "Norte",
			"team_color_hex": "#10B981"
		}
	]
	gm.setup_match(team_cfgs)
	gm._match_active = true
	await process_frame
	hud.reset_toast_dedupe_state()
	gm.players[0]["money"] = 4200
	gm._secret_missions[0] = {
		"id": "MAGNATE",
		"title": "Cofre Cheio",
		"desc": "Acumule P$ 4.000 ou mais em caixa vivo.",
		"reward": 600,
		"completed": false
	}
	gm._secret_missions[1] = {
		"id": "MAGNATE",
		"title": "Cofre Cheio",
		"desc": "Acumule P$ 4.000 ou mais em caixa vivo.",
		"reward": 600,
		"completed": false
	}
	gm._evaluate_secret_missions()
	_check(
		hud.get_accepted_toast_count() == 1,
		(
			"(2x2 hotseat) missão secreta gera exatamente 1 toast local (recebido %d)"
			% hud.get_accepted_toast_count()
		)
	)

	# Eco remoto "TOAST" com mesmo event_id deve exibir só 1 vez
	hud.reset_toast_dedupe_state()
	gm.network.net_mode = gm.network.NetMode.CLIENT
	gm.network._ws = WebSocketPeer.new()
	gm._active_net_session_id = 55
	gm._on_network_remote_event_received(
		55,
		"TOAST",
		{
			"title": "Leilão Aberto!",
			"detail": "Bagé",
			"tone": "turn",
			"event_id": 909,
			"is_hero": true
		}
	)
	gm._on_network_remote_event_received(
		55,
		"TOAST",
		{
			"title": "Leilão Aberto!",
			"detail": "Bagé",
			"tone": "turn",
			"event_id": 909,
			"is_hero": true
		}
	)
	_check(
		hud.get_accepted_toast_count() == 1,
		(
			"(rede client) eco de TOAST repetido exibe apenas 1x (recebido %d)"
			% hud.get_accepted_toast_count()
		)
	)
	gm.network._ws = null
	gm.network.net_mode = gm.network.NetMode.LOCAL

	gm.queue_free()
