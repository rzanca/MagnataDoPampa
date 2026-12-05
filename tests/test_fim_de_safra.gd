extends SceneTree

const GameManagerScript = preload("res://core/GameManager.gd")

var _failures: Array[String] = []
var _last_hud: Dictionary = {}

func _initialize() -> void:
	var gm: GameManagerScript = GameManagerScript.new()
	gm.name = "GameManagerFimDeSafraQA"
	root.add_child(gm)
	await process_frame
	gm.achievements_file_path = "user://qa_fds_trophies.json"
	gm.autosave_file_path = "user://qa_fds_autosave.json"
	for node_name: String in ["board_view", "hud", "setup_screen"]:
		var n: Node = gm.get(node_name)
		if n != null:
			gm.set(node_name, null)
			if n.get_parent() != null:
				n.get_parent().remove_child(n)
			n.free()
	gm.hud_state_synced.connect(func(data: Dictionary) -> void: _last_hud = data)

	await _run(gm)

	if _failures.is_empty():
		print("FIM DE SAFRA TESTS PASSED")
		quit(0)
	else:
		for f: String in _failures:
			print("FIM DE SAFRA QA FAIL: " + f)
		quit(1)

func _check(cond: bool, label: String) -> void:
	if not cond:
		_failures.append(label)

func _configs(count: int) -> Array[Dictionary]:
	var colors: Array[String] = ["#E11D48", "#10B981", "#FACC15", "#2563EB"]
	var out: Array[Dictionary] = []
	for i: int in range(count):
		out.append({
			"name": "Bot%d" % (i + 1), "is_bot": true, "peer_id": 0,
			"pawn_id": "cuia", "pawn_name": "Peão", "pawn_code": "CU",
			"color_hex": colors[i % colors.size()],
			"team_id": -1, "team_name": "", "team_color_hex": ""
		})
	return out

func _first_property(gm: GameManagerScript) -> int:
	for i: int in range(gm.tiles.size()):
		if str(gm.tiles[i].get("type", "")) == "PROPERTY":
			return i
	return -1

func _run(gm: GameManagerScript) -> void:
	# 1) Bloqueio absoluto no Clássico
	gm.set_rules_mode("classic")
	gm.set_house_rules({"fim_de_safra": true})
	gm.setup_match(_configs(3))
	gm.current_round = 30
	_check(not bool(gm.is_fim_de_safra_active()), "classic: is_fim_de_safra_active sempre false")
	_check(int(gm.get_fim_de_safra_tax_percent()) == 0, "classic: imposto 0%")
	_check(int(gm._get_effective_pass_go_bonus()) >= 200, "classic: bônus do Galpão preservado")
	var snap_classic: Dictionary = gm.get_fim_de_safra_snapshot()
	_check(not bool(snap_classic.get("enabled", true)), "classic: snapshot enabled=false")
	_check(not bool(snap_classic.get("is_active", true)), "classic: snapshot is_active=false")

	# 2) Casa 0 e ativação
	gm.set_rules_mode("dynamic")
	gm.set_dynamic_options({"initial_draft": false, "secret_missions": false})
	gm.set_house_rules({"fim_de_safra": true})
	gm.setup_match(_configs(3))
	gm.current_round = 24
	_check(not bool(gm.is_fim_de_safra_active()), "rodada 24 inativo")
	_check(int(gm._get_effective_pass_go_bonus()) >= 200, "rodada 24: bônus normal (>=200)")
	gm.current_round = 25
	_check(bool(gm.is_fim_de_safra_active()), "rodada 25 ativo")
	_check(int(gm._get_effective_pass_go_bonus()) == 0, "rodada 25: bônus suspenso")
	gm.current_round = 40
	_check(int(gm._get_effective_pass_go_bonus()) == 0, "rodada 40: bônus suspenso")

	# 3) Imposto progressivo
	var expected: Dictionary = {25: 10, 27: 10, 28: 20, 30: 20, 31: 30, 34: 40, 37: 50, 60: 50}
	for r: int in expected.keys():
		gm.current_round = r
		_check(int(gm.get_fim_de_safra_tax_percent()) == int(expected[r]), "imposto rodada %d == %d%%" % [r, int(expected[r])])

	# 3b) Retenção entre inquilino e proprietário
	gm.setup_match(_configs(3))
	gm.current_round = 28
	var t_idx: int = _first_property(gm)
	_check(t_idx >= 0, "existe propriedade")
	var owner_p: Dictionary = gm.players[1]
	var tenant_p: Dictionary = gm.players[0]
	var owner_id: int = int(owner_p["id"])
	gm.property_owners[t_idx] = owner_id
	gm.property_buildings[t_idx] = 4
	if not (t_idx in (owner_p["properties"] as Array)):
		(owner_p["properties"] as Array).append(t_idx)
	var tile: Dictionary = gm.tiles[t_idx]
	var rent: int = int(gm._calculate_rent(tile, t_idx, owner_id, 7))
	_check(rent >= 50, "aluguel alto o bastante para imposto > 0")
	var owner_before: int = int(owner_p["money"])
	var tenant_before: int = int(tenant_p["money"])
	await gm.evaluate_tile(tenant_p, tile, t_idx, 7)
	var tax: int = floori(float(rent) * 0.20)
	_check(tax > 0, "imposto retido > 0")
	_check(int(tenant_p["money"]) == tenant_before - rent, "inquilino paga aluguel integral")
	_check(int(owner_p["money"]) == owner_before + rent - tax, "proprietário recebe líquido (rent - 20%)")

	# 4) Snapshot + desapropriação por hipoteca vencida
	gm.setup_match(_configs(3))
	var t2: int = _first_property(gm)
	var o2: Dictionary = gm.players[1]
	var o2_id: int = int(o2["id"])
	gm.property_owners[t2] = o2_id
	if not (t2 in (o2["properties"] as Array)):
		(o2["properties"] as Array).append(t2)
	gm.mortgaged_tiles[t2] = true
	gm.mortgaged_properties_rounds[t2] = 20
	gm.current_round = 27
	gm._sync_hud()
	var fds: Dictionary = _last_hud.get("fim_de_safra", {}) as Dictionary
	_check(_last_hud.has("fim_de_safra"), "hud_state_synced contém fim_de_safra")
	_check(bool(fds.get("enabled", false)) and bool(fds.get("is_active", false)), "snapshot enabled/is_active")
	_check(int(fds.get("tax_percent", -1)) == 10, "snapshot tax_percent == 10 na rodada 27")
	_check(int(fds.get("rounds_active", -1)) == 3, "snapshot rounds_active == 3 na rodada 27")
	var cds: Dictionary = fds.get("mortgage_countdowns", {}) as Dictionary
	_check(cds.has(t2) and int(cds[t2]) == 3, "countdown == 3 (rodada 27, hipoteca contada desde 25)")

	gm.current_round = 29
	gm._process_fim_de_safra_foreclosures()
	_check(gm.property_owners.has(t2), "rodada 29: ainda não desapropriado")
	var ids: Array[int] = []
	for p: Dictionary in gm.players:
		ids.append(int(p["id"]))
	for i: int in range(ids.size() - 1):
		gm._acted_in_current_round[ids[i]] = true
	gm._advance_round_if_complete(ids[ids.size() - 1])
	_check(int(gm.current_round) == 30, "rodada virou para 30")
	_check(not gm.property_owners.has(t2), "5ª rodada: lote desapropriado")
	_check(not gm.mortgaged_tiles.has(t2) and not gm.mortgaged_properties_rounds.has(t2), "estado de hipoteca limpo")
	_check(not (t2 in (o2["properties"] as Array)), "removido de properties do dono")
	_check(bool(gm._is_auction_active()) and int(gm._auction_state.get("tile_index", -1)) == t2, "leilão bancário disparado")

	# Autosave/rede preservam mortgaged_properties_rounds
	gm.setup_match(_configs(3))
	gm.mortgaged_properties_rounds[5] = 26
	var net_snap: Dictionary = gm._build_network_snapshot()
	_check((net_snap.get("mortgaged_properties_rounds", {}) as Dictionary).size() == 1, "snapshot de rede persiste rodadas de hipoteca")
	_check(bool((net_snap.get("house_rules", {}) as Dictionary).has("fim_de_safra")), "snapshot de rede inclui house_rules.fim_de_safra")
