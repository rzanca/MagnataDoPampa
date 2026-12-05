class_name PropertyService
extends RefCounted

const BANK_MAX_HOUSES: int = 32
const BANK_MAX_HOTELS: int = 12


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
	var owner_team: int = -1
	if owner_id < players.size():
		owner_team = int(players[owner_id].get("team_id", -1))
	for raw_idx: Variant in group_tiles:
		var idx: int = int(raw_idx)
		var tile_owner: int = int(property_owners.get(idx, -1))
		if tile_owner < 0:
			return false
		if tile_owner == owner_id:
			continue
		if owner_team >= 0 and tile_owner < players.size():
			if int(players[tile_owner].get("team_id", -1)) == owner_team:
				continue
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


func compute_rent_for_tile(
	tile_idx: int,
	dice_sum: int,
	tiles: Array[Dictionary],
	group_tile_cache: Dictionary[String, Array],
	property_owners: Dictionary[int, int],
	property_buildings: Dictionary[int, int],
	mortgaged_tiles: Dictionary[int, bool],
	players: Array[Dictionary],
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
		rent = maxi(1, dice_sum) * int(tile.get("multiplier", 10))
	elif t_type == "RAILROAD" or t_type == "STATION":
		var count: int = 0
		for raw_idx: Variant in property_owners.keys():
			var idx: int = int(raw_idx)
			if int(property_owners.get(idx, -1)) == owner_id and idx < tiles.size():
				var st: String = str(tiles[idx].get("type", ""))
				if st == t_type and not bool(mortgaged_tiles.get(idx, false)):
					count += 1
		var rents: Array = tile.get("rents", [25, 50, 100, 200]) as Array
		var r_idx: int = clampi(count - 1, 0, rents.size() - 1)
		rent = int(rents[r_idx]) if not rents.is_empty() else 25
	else:
		var b_lvl: int = int(property_buildings.get(tile_idx, 0))
		var prop_rents: Array = tile.get("rents", [0]) as Array
		var base_rent: int = int(prop_rents[clampi(b_lvl, 0, prop_rents.size() - 1)])
		var grp: String = str(tile.get("group", ""))
		if (
			b_lvl == 0
			and has_color_monopoly(owner_id, grp, group_tile_cache, property_owners, players)
		):
			rent = base_rent * 2
		else:
			rent = base_rent
	return rent
