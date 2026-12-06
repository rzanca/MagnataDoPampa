class_name EconomyService
extends RefCounted

const STARTING_CASH: int = 2558
const PASS_GO_BONUS: int = 200
const FIM_DE_SAFRA_START_ROUND: int = 25
const FIM_DE_SAFRA_MORTGAGE_LIMIT_ROUNDS: int = 5
const PASSE_PORTEIRA_VALUATION: int = 150


func is_fim_de_safra_active(
	rules_mode: String, fim_de_safra_enabled: bool, current_round: int
) -> bool:
	if rules_mode == "classic":
		return false
	return fim_de_safra_enabled and current_round >= FIM_DE_SAFRA_START_ROUND


func get_fim_de_safra_tax_percent(
	rules_mode: String, fim_de_safra_enabled: bool, current_round: int
) -> int:
	if not is_fim_de_safra_active(rules_mode, fim_de_safra_enabled, current_round):
		return 0
	var rounds_over: int = current_round - FIM_DE_SAFRA_START_ROUND
	var steps: int = floori(float(rounds_over) / 3.0) + 1
	return mini(steps * 10, 50)


func get_fim_de_safra_snapshot(
	rules_mode: String,
	fim_de_safra_enabled: bool,
	current_round: int,
	mortgaged_tiles: Dictionary[int, bool] = {},
	property_owners: Dictionary[int, int] = {},
	mortgaged_properties_rounds: Dictionary[int, int] = {},
) -> Dictionary:
	var active: bool = is_fim_de_safra_active(rules_mode, fim_de_safra_enabled, current_round)
	var tax_pct: int = get_fim_de_safra_tax_percent(rules_mode, fim_de_safra_enabled, current_round)
	var countdowns: Dictionary = {}
	if active:
		for tid: int in mortgaged_tiles.keys():
			if not bool(mortgaged_tiles.get(tid, false)) or not property_owners.has(tid):
				continue
			var start_r: int = maxi(
				int(mortgaged_properties_rounds.get(tid, current_round)), FIM_DE_SAFRA_START_ROUND
			)
			var elapsed: int = maxi(0, current_round - start_r)
			countdowns[tid] = clampi(
				FIM_DE_SAFRA_MORTGAGE_LIMIT_ROUNDS - elapsed, 0, FIM_DE_SAFRA_MORTGAGE_LIMIT_ROUNDS
			)
	return {
		"enabled": fim_de_safra_enabled and rules_mode != "classic",
		"active": active,
		"is_active": active,
		"start_round": FIM_DE_SAFRA_START_ROUND,
		"tax_percent": tax_pct,
		"mortgage_limit_rounds": FIM_DE_SAFRA_MORTGAGE_LIMIT_ROUNDS,
		"rounds_active": maxi(0, current_round - FIM_DE_SAFRA_START_ROUND + 1) if active else 0,
		"mortgage_countdowns": countdowns,
	}


func compute_mortgage_value(tile_price: int) -> int:
	return floori(float(tile_price) * 0.5)


func compute_unmortgage_cost_from_mortgage(mortgage_val: int, interest_rate: float = 0.10) -> int:
	return roundi(float(mortgage_val) * (1.0 + interest_rate))


func compute_unmortgage_cost(tile_price: int, interest_rate: float = 0.10) -> int:
	var mortgage_val: int = compute_mortgage_value(tile_price)
	return compute_unmortgage_cost_from_mortgage(mortgage_val, interest_rate)


func compute_building_sell_value(house_cost: int) -> int:
	return floori(float(house_cost) * 0.5)


func compute_properties_liquidation_value(
	player_id: int,
	tiles: Array[Dictionary],
	property_owners: Dictionary[int, int],
	property_buildings: Dictionary[int, int],
	mortgaged_tiles: Dictionary[int, bool],
) -> int:
	var total: int = 0
	for tile_idx: int in property_owners.keys():
		if int(property_owners.get(tile_idx, -1)) != player_id:
			continue
		if tile_idx < 0 or tile_idx >= tiles.size():
			continue
		var tile: Dictionary = tiles[tile_idx]
		var price: int = int(tile.get("price", 0))
		if bool(mortgaged_tiles.get(tile_idx, false)):
			total += compute_mortgage_value(price)
		else:
			total += price
		var b_count: int = int(property_buildings.get(tile_idx, 0))
		if b_count > 0:
			var house_cost: int = int(tile.get("house_cost", 0))
			total += b_count * compute_building_sell_value(house_cost)
	return total


func compute_liquidation_max(
	player_money: int,
	player_id: int,
	tiles: Array[Dictionary],
	property_owners: Dictionary[int, int],
	property_buildings: Dictionary[int, int],
	mortgaged_tiles: Dictionary[int, bool],
) -> int:
	var max_cash: int = player_money
	for tile_idx: int in property_owners.keys():
		if int(property_owners.get(tile_idx, -1)) != player_id:
			continue
		if tile_idx < 0 or tile_idx >= tiles.size():
			continue
		var tile: Dictionary = tiles[tile_idx]
		var b_count: int = int(property_buildings.get(tile_idx, 0))
		if b_count > 0:
			var house_cost: int = int(tile.get("house_cost", 0))
			max_cash += b_count * compute_building_sell_value(house_cost)
		if not bool(mortgaged_tiles.get(tile_idx, false)):
			max_cash += compute_mortgage_value(int(tile.get("price", 0)))
	return max_cash


func compute_properties_liquidation_value_for_props(
	prop_ids: Array[int],
	tiles: Array[Dictionary],
	property_buildings: Dictionary[int, int],
	mortgaged_tiles: Dictionary[int, bool],
) -> int:
	var total: int = 0
	for tid: int in prop_ids:
		if tid < 0 or tid >= tiles.size():
			continue
		var tile: Dictionary = tiles[tid]
		var price: int = int(tile.get("price", 0))
		if bool(mortgaged_tiles.get(tid, false)):
			total += compute_mortgage_value(price)
		else:
			total += price
		var b_lvl: int = clampi(int(property_buildings.get(tid, 0)), 0, 5)
		if b_lvl > 0:
			total += b_lvl * compute_building_sell_value(int(tile.get("house_cost", 50)))
	return total


func compute_max_liquidatable_cash_for_props(
	prop_ids: Array[int],
	tiles: Array[Dictionary],
	property_buildings: Dictionary[int, int],
	mortgaged_tiles: Dictionary[int, bool],
) -> int:
	var total: int = 0
	for tid: int in prop_ids:
		if tid < 0 or tid >= tiles.size():
			continue
		var tile: Dictionary = tiles[tid]
		var lvl: int = int(property_buildings.get(tid, 0))
		if lvl > 0:
			total += compute_building_sell_value(int(tile.get("house_cost", 50))) * lvl
		if not bool(mortgaged_tiles.get(tid, false)):
			var m_val: int = (
				int(tile["mortgage"])
				if tile.has("mortgage")
				else compute_mortgage_value(int(tile.get("price", 0)))
			)
			total += m_val
	return total


func compute_team_net_worth(
	team_id: int,
	players: Array[Dictionary],
	team_wallets: Dictionary[int, int],
	tiles: Array[Dictionary],
	property_owners: Dictionary[int, int],
	property_buildings: Dictionary[int, int],
	mortgaged_tiles: Dictionary[int, bool],
) -> int:
	if team_id < 0:
		return 0
	var has_alive: bool = false
	var team_props: Array[int] = []
	var used_player_props: bool = false
	for p: Dictionary in players:
		if int(p.get("team_id", -1)) != team_id:
			continue
		if not bool(p.get("bankrupt", false)):
			has_alive = true
		if p.has("properties"):
			used_player_props = true
			for tid_v: Variant in p.get("properties", []) as Array:
				var tid: int = int(tid_v)
				if not (tid in team_props):
					team_props.append(tid)
	if not has_alive:
		return 0
	var props_total: int = 0
	if used_player_props:
		props_total = compute_properties_liquidation_value_for_props(
			team_props, tiles, property_buildings, mortgaged_tiles
		)
	else:
		for p: Dictionary in players:
			if int(p.get("team_id", -1)) != team_id:
				continue
			var pid: int = int(p.get("id", -1))
			props_total += compute_properties_liquidation_value(
				pid, tiles, property_owners, property_buildings, mortgaged_tiles
			)
	return int(team_wallets.get(team_id, 0)) + props_total


func compute_individual_net_worth(
	player: Dictionary,
	players: Array[Dictionary],
	is_team: bool,
	team_wallets: Dictionary[int, int],
	tiles: Array[Dictionary],
	property_buildings: Dictionary[int, int],
	mortgaged_tiles: Dictionary[int, bool],
) -> int:
	if player.is_empty() or bool(player.get("bankrupt", false)):
		return 0
	var own_props: Array[int] = []
	for tid_v: Variant in player.get("properties", []) as Array:
		own_props.append(int(tid_v))
	var props_val: int = compute_properties_liquidation_value_for_props(
		own_props, tiles, property_buildings, mortgaged_tiles
	)
	var tid: int = int(player.get("team_id", -1))
	if not is_team or tid < 0:
		return int(player.get("money", 0)) + props_val
	var alive_cnt: int = 0
	for member: Dictionary in players:
		if int(member.get("team_id", -1)) == tid and not bool(member.get("bankrupt", false)):
			alive_cnt += 1
	var wallet_cash: int = int(team_wallets.get(tid, int(player.get("money", 0))))
	var cash_share: int = floori(float(wallet_cash) / float(maxi(1, alive_cnt)))
	return cash_share + props_val


func compute_player_net_worth(
	player_id: int,
	players: Array[Dictionary],
	team_wallets: Dictionary[int, int],
	tiles: Array[Dictionary],
	property_owners: Dictionary[int, int],
	property_buildings: Dictionary[int, int],
	mortgaged_tiles: Dictionary[int, bool],
) -> int:
	if player_id < 0 or player_id >= players.size():
		return 0
	var p: Dictionary = players[player_id]
	var team_id: int = int(p.get("team_id", -1))
	var cash: int = int(p.get("money", 0))
	if team_id >= 0:
		var alive_mates: int = 0
		for mate: Dictionary in players:
			if int(mate.get("team_id", -1)) == team_id and not bool(mate.get("bankrupt", false)):
				alive_mates += 1
		if alive_mates > 0 and not bool(p.get("bankrupt", false)):
			cash = floori(float(int(team_wallets.get(team_id, cash))) / float(alive_mates))
		elif bool(p.get("bankrupt", false)):
			cash = 0
	return (
		cash
		+ compute_properties_liquidation_value(
			player_id, tiles, property_owners, property_buildings, mortgaged_tiles
		)
	)


func check_passe_porteira_usable(
	rules_mode: String, pending_rent: Dictionary, passes_count: int
) -> bool:
	if rules_mode == "classic":
		return false
	if pending_rent.is_empty():
		return false
	return passes_count > 0
