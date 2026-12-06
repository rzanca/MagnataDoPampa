class_name PropertyService
extends RefCounted

const BANK_MAX_HOUSES: int = 32
const BANK_MAX_HOTELS: int = 12


func _find_player_team_id(player_id: int, players: Array[Dictionary]) -> int:
	if player_id < 0:
		return -1
	if player_id < players.size():
		var direct: Dictionary = players[player_id]
		if int(direct.get("id", player_id)) == player_id:
			return int(direct.get("team_id", -1))
	for p: Dictionary in players:
		if int(p.get("id", -1)) == player_id:
			return int(p.get("team_id", -1))
	return -1


func _is_allied_owner(tile_owner: int, player_id: int, players: Array[Dictionary]) -> bool:
	if tile_owner < 0 or player_id < 0:
		return false
	if tile_owner == player_id:
		return true
	var owner_team: int = _find_player_team_id(tile_owner, players)
	var player_team: int = _find_player_team_id(player_id, players)
	return owner_team >= 0 and owner_team == player_team


func has_color_monopoly(
	owner_id: int,
	group_name: String,
	group_tile_cache: Dictionary[String, Array],
	property_owners: Dictionary[int, int],
	players: Array[Dictionary],
) -> bool:
	if owner_id < 0 or group_name == "":
		return false
	var group_tiles: Array = group_tile_cache.get(group_name, []) as Array
	if group_tiles.is_empty():
		return false
	for raw_idx: Variant in group_tiles:
		var idx: int = int(raw_idx)
		var tile_owner: int = int(property_owners.get(idx, -1))
		if not _is_allied_owner(tile_owner, owner_id, players):
			return false
	return true


func has_mortgaged_in_group(
	group_name: String,
	group_tile_cache: Dictionary[String, Array],
	mortgaged_tiles: Dictionary[int, bool],
) -> bool:
	var group_tiles: Array = group_tile_cache.get(group_name, []) as Array
	for raw_idx: Variant in group_tiles:
		if bool(mortgaged_tiles.get(int(raw_idx), false)):
			return true
	return false


func can_build_uniformly(
	tile_idx: int,
	target_level: int,
	group_tile_cache: Dictionary[String, Array],
	tiles: Array[Dictionary],
	property_buildings: Dictionary[int, int],
) -> bool:
	if tile_idx < 0 or tile_idx >= tiles.size():
		return false
	var group_name: String = str(tiles[tile_idx].get("group", ""))
	var group_tiles: Array = group_tile_cache.get(group_name, []) as Array
	for raw_idx: Variant in group_tiles:
		var idx: int = int(raw_idx)
		var lvl: int = int(property_buildings.get(idx, 0))
		if target_level - lvl > 1:
			return false
	return true


func can_sell_uniformly(
	tile_idx: int,
	target_level: int,
	group_tile_cache: Dictionary[String, Array],
	tiles: Array[Dictionary],
	property_buildings: Dictionary[int, int],
) -> bool:
	if tile_idx < 0 or tile_idx >= tiles.size():
		return false
	var group_name: String = str(tiles[tile_idx].get("group", ""))
	var group_tiles: Array = group_tile_cache.get(group_name, []) as Array
	for raw_idx: Variant in group_tiles:
		var idx: int = int(raw_idx)
		var lvl: int = int(property_buildings.get(idx, 0))
		if lvl - target_level > 1:
			return false
	return true


func validate_construction_cart(
	cart: Dictionary,
	player_id: int,
	player_money: int,
	bank_houses_left: int,
	bank_hotels_left: int,
	board_state: Dictionary,
	season_discount: float = 1.0,
) -> Dictionary:
	var tiles: Array[Dictionary] = board_state.get("tiles", []) as Array[Dictionary]
	var group_tile_cache: Dictionary[String, Array] = (
		board_state.get("group_tile_cache", {}) as Dictionary[String, Array]
	)
	var property_owners: Dictionary[int, int] = (
		board_state.get("property_owners", {}) as Dictionary[int, int]
	)
	var property_buildings: Dictionary[int, int] = (
		board_state.get("property_buildings", {}) as Dictionary[int, int]
	)
	var mortgaged_tiles: Dictionary[int, bool] = (
		board_state.get("mortgaged_tiles", {}) as Dictionary[int, bool]
	)
	var players: Array[Dictionary] = board_state.get("players", []) as Array[Dictionary]

	var sim_buildings: Dictionary[int, int] = property_buildings.duplicate()
	var houses_delta: int = 0
	var hotels_delta: int = 0
	var total_cost: int = 0
	var touched_groups: Dictionary[String, bool] = {}
	var err_reason: String = ""

	for raw_idx: Variant in cart.keys():
		var idx: int = int(raw_idx)
		var add_count: int = int(cart[raw_idx])
		if add_count <= 0 or idx < 0 or idx >= tiles.size():
			err_reason = "Carrinho inválido."
			break
		var tile: Dictionary = tiles[idx]
		if str(tile.get("type", "")) != "PROPERTY":
			err_reason = "Apenas terrenos podem receber obras."
			break
		if int(property_owners.get(idx, -1)) != player_id:
			err_reason = "Lote não pertence ao jogador."
			break
		var group_name: String = str(tile.get("group", ""))
		if not has_color_monopoly(
			player_id, group_name, group_tile_cache, property_owners, players
		):
			err_reason = "Monopólio necessário."
			break
		if has_mortgaged_in_group(group_name, group_tile_cache, mortgaged_tiles):
			err_reason = "Grupo possui lote hipotecado."
			break
		var cur_lvl: int = int(sim_buildings.get(idx, 0))
		var new_lvl: int = cur_lvl + add_count
		if new_lvl > 5:
			err_reason = "Limite máximo de 1 Estância."
			break
		if cur_lvl < 4 and new_lvl == 5:
			houses_delta += 4 - cur_lvl
			hotels_delta += 1
			houses_delta -= 4
		elif new_lvl <= 4:
			houses_delta += add_count
		else:
			hotels_delta += 1
			houses_delta -= 4
		sim_buildings[idx] = new_lvl
		touched_groups[group_name] = true
		var unit_cost: int = roundi(float(int(tile.get("house_cost", 0))) * season_discount)
		total_cost += unit_cost * add_count

	if err_reason != "":
		return {"ok": false, "reason": err_reason}

	for grp: String in touched_groups.keys():
		var grp_tiles: Array = group_tile_cache.get(grp, []) as Array
		var min_l: int = 99
		var max_l: int = -1
		for raw_idx: Variant in grp_tiles:
			var lvl: int = int(sim_buildings.get(int(raw_idx), 0))
			min_l = mini(min_l, lvl)
			max_l = maxi(max_l, lvl)
		if max_l - min_l > 1:
			return {"ok": false, "reason": "Construção deve ser uniforme no grupo."}

	if houses_delta > bank_houses_left or hotels_delta > bank_hotels_left:
		return {"ok": false, "reason": "Estoque do banco insuficiente."}
	if total_cost > player_money:
		return {"ok": false, "reason": "Saldo insuficiente."}

	return {
		"ok": true,
		"total_cost": total_cost,
		"houses_delta": houses_delta,
		"hotels_delta": hotels_delta,
	}


func validate_target_levels_cart(
	raw_target_levels: Dictionary,
	player_id: int,
	player_money: int,
	bank_houses_left: int,
	bank_hotels_left: int,
	board_state: Dictionary,
	unit_buy_costs: Dictionary[int, int] = {},
	unit_sell_values: Dictionary[int, int] = {},
	season_discount: float = 1.0,
) -> Dictionary:
	var tiles: Array[Dictionary] = board_state.get("tiles", []) as Array[Dictionary]
	var group_tile_cache: Dictionary[String, Array] = (
		board_state.get("group_tile_cache", {}) as Dictionary[String, Array]
	)
	var property_owners: Dictionary[int, int] = (
		board_state.get("property_owners", {}) as Dictionary[int, int]
	)
	var property_buildings: Dictionary[int, int] = (
		board_state.get("property_buildings", {}) as Dictionary[int, int]
	)
	var mortgaged_tiles: Dictionary[int, bool] = (
		board_state.get("mortgaged_tiles", {}) as Dictionary[int, bool]
	)
	var players: Array[Dictionary] = board_state.get("players", []) as Array[Dictionary]

	var target_levels: Dictionary[int, int] = {}
	for k: Variant in raw_target_levels.keys():
		var tid: int = int(k)
		if tid < 0 or tid >= tiles.size():
			return {"ok": false, "log_msg": ""}
		target_levels[tid] = clampi(int(raw_target_levels[k]), 0, 5)

	if target_levels.is_empty():
		return {"ok": false, "log_msg": ""}

	var touched_groups: Dictionary[String, bool] = {}
	for tid: int in target_levels.keys():
		var tile: Dictionary = tiles[tid]
		var g_name: String = str(tile.get("group", ""))
		var is_valid_tile: bool = (
			str(tile.get("type", "")) == "PROPERTY"
			and _is_allied_owner(int(property_owners.get(tid, -1)), player_id, players)
			and has_color_monopoly(player_id, g_name, group_tile_cache, property_owners, players)
		)
		if not is_valid_tile:
			return {"ok": false, "log_msg": ""}
		touched_groups[g_name] = true

	var net_cost: int = 0
	var houses_delta: int = 0
	var hotels_delta: int = 0
	var changes_count: int = 0
	var fail_log: String = ""
	var failed: bool = false

	for g_name: String in touched_groups.keys():
		var any_mort: bool = has_mortgaged_in_group(g_name, group_tile_cache, mortgaged_tiles)
		var g_tiles: Array = group_tile_cache.get(g_name, []) as Array
		var min_lvl: int = 99
		var max_lvl: int = -1
		for raw_g_idx: Variant in g_tiles:
			var g_idx: int = int(raw_g_idx)
			var old_lvl: int = clampi(int(property_buildings.get(g_idx, 0)), 0, 5)
			var new_lvl: int = int(target_levels.get(g_idx, old_lvl))
			if any_mort and new_lvl > old_lvl:
				fail_log = (
					"Carrinho recusado: desipoteque todo o grupo %s antes de construir." % g_name
				)
				failed = true
				break
			min_lvl = mini(min_lvl, new_lvl)
			max_lvl = maxi(max_lvl, new_lvl)
			if new_lvl != old_lvl:
				changes_count += 1
				var tile: Dictionary = tiles[g_idx]
				var fallback_buy: int = roundi(
					float(int(tile.get("house_cost", 0))) * season_discount
				)
				var h_cost: int = int(unit_buy_costs.get(g_idx, fallback_buy))
				var fallback_sell: int = floori(float(int(tile.get("house_cost", 0))) * 0.5)
				var sell_unit: int = int(unit_sell_values.get(g_idx, fallback_sell))
				if new_lvl > old_lvl:
					net_cost += (new_lvl - old_lvl) * h_cost
				else:
					net_cost -= (old_lvl - new_lvl) * sell_unit

				var old_h: int = old_lvl if old_lvl <= 4 else 0
				var old_ht: int = 1 if old_lvl >= 5 else 0
				var new_h: int = new_lvl if new_lvl <= 4 else 0
				var new_ht: int = 1 if new_lvl >= 5 else 0
				houses_delta += new_h - old_h
				hotels_delta += new_ht - old_ht

		if failed:
			break
		if max_lvl - min_lvl > 1:
			fail_log = (
				"Carrinho recusado: mantenha o equilíbrio entre os terrenos do grupo %s." % g_name
			)
			failed = true
			break

	if not failed and changes_count == 0:
		failed = true
	elif (
		not failed and (bank_houses_left - houses_delta < 0 or bank_hotels_left - hotels_delta < 0)
	):
		fail_log = "Carrinho recusado: estoque insuficiente de casas/hotéis no Banco (32C / 12H)."
		failed = true
	elif not failed and net_cost > 0 and player_money - net_cost < 0:
		fail_log = "Carrinho recusado: saldo insuficiente para confirmar as obras."
		failed = true

	if failed:
		return {"ok": false, "log_msg": fail_log}

	return {
		"ok": true,
		"net_cost": net_cost,
		"houses_delta": houses_delta,
		"hotels_delta": hotels_delta,
		"changes_count": changes_count,
		"target_levels": target_levels,
	}


func compute_rent_for_tile(
	tile_idx: int,
	dice_sum: int,
	tiles: Array[Dictionary],
	group_tile_cache: Dictionary[String, Array],
	property_owners: Dictionary[int, int],
	property_buildings: Dictionary[int, int],
	mortgaged_tiles: Dictionary[int, bool],
	players: Array[Dictionary],
	season_id: String = "",
	default_company_mult: int = 10,
) -> int:
	if tile_idx < 0 or tile_idx >= tiles.size() or bool(mortgaged_tiles.get(tile_idx, false)):
		return 0
	var owner_id: int = int(property_owners.get(tile_idx, -1))
	if owner_id < 0:
		return 0
	var tile: Dictionary = tiles[tile_idx]
	var t_type: String = str(tile.get("type", ""))
	var rent: int = 0
	if t_type == "COMPANY":
		rent = maxi(1, dice_sum) * int(tile.get("multiplier", default_company_mult))
		if season_id == "PRIMAVERA":
			rent = roundi(float(rent) * 1.20)
	elif t_type == "RAILROAD" or t_type == "STATION":
		var count: int = 0
		for raw_idx: Variant in property_owners.keys():
			var idx: int = int(raw_idx)
			if int(property_owners.get(idx, -1)) == owner_id and idx < tiles.size():
				var st: String = str(tiles[idx].get("type", ""))
				if st == t_type and not bool(mortgaged_tiles.get(idx, false)):
					count += 1
		var rents: Array = tile.get("rents", tile.get("rent", [25, 50, 100, 200])) as Array
		var r_idx: int = clampi(count - 1, 0, rents.size() - 1)
		rent = int(rents[r_idx]) if not rents.is_empty() else 25
	else:
		var prop_rents: Array = tile.get("rent", tile.get("rents", [0])) as Array
		var max_rent_idx: int = maxi(0, prop_rents.size() - 1)
		var b_lvl: int = clampi(int(property_buildings.get(tile_idx, 0)), 0, max_rent_idx)
		var base_rent: int = int(prop_rents[b_lvl]) if not prop_rents.is_empty() else 0
		var grp: String = str(tile.get("group", ""))
		if (
			b_lvl == 0
			and has_color_monopoly(owner_id, grp, group_tile_cache, property_owners, players)
		):
			rent = base_rent * 2
		else:
			rent = base_rent
		if season_id == "PRIMAVERA" and (grp == "MARROM" or grp == "AZUL_CLARO" or grp == "ROSA"):
			rent = roundi(float(rent) * 1.20)
		elif season_id == "VERAO" and (grp == "LARANJA" or grp == "VERMELHO" or grp == "AMARELO"):
			rent = roundi(float(rent) * 1.25)
		elif season_id == "INVERNO" and b_lvl == 0:
			rent = maxi(1, roundi(float(rent) * 0.90))
	return rent
