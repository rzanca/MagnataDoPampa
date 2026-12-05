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
	rules_mode: String, fim_de_safra_enabled: bool, current_round: int
) -> Dictionary:
	var active: bool = is_fim_de_safra_active(rules_mode, fim_de_safra_enabled, current_round)
	var tax_pct: int = get_fim_de_safra_tax_percent(rules_mode, fim_de_safra_enabled, current_round)
	return {
		"enabled": fim_de_safra_enabled and rules_mode != "classic",
		"active": active,
		"start_round": FIM_DE_SAFRA_START_ROUND,
		"tax_percent": tax_pct,
		"mortgage_limit_rounds": FIM_DE_SAFRA_MORTGAGE_LIMIT_ROUNDS,
	}


func compute_mortgage_value(tile_price: int) -> int:
	return floori(float(tile_price) * 0.5)


func compute_unmortgage_cost(tile_price: int, interest_rate: float = 0.10) -> int:
	var mortgage_val: int = compute_mortgage_value(tile_price)
	return roundi(float(mortgage_val) * (1.0 + interest_rate))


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


func compute_team_net_worth(
	team_id: int,
	players: Array[Dictionary],
	team_wallets: Dictionary[int, int],
	tiles: Array[Dictionary],
	property_owners: Dictionary[int, int],
	property_buildings: Dictionary[int, int],
	mortgaged_tiles: Dictionary[int, bool],
) -> int:
	var total: int = int(team_wallets.get(team_id, 0))
	for p: Dictionary in players:
		if int(p.get("team_id", -1)) != team_id:
			continue
		var pid: int = int(p.get("id", -1))
		total += compute_properties_liquidation_value(
			pid, tiles, property_owners, property_buildings, mortgaged_tiles
		)
	return total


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
