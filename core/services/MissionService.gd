class_name MissionService
extends RefCounted

const SECRET_MISSION_REWARD: int = 600


func is_mission_satisfied(
	mission_id: String,
	player_id: int,
	players: Array[Dictionary],
	tiles: Array[Dictionary],
	property_owners: Dictionary[int, int],
	property_buildings: Dictionary[int, int],
	mortgaged_tiles: Dictionary[int, bool],
	group_tile_cache: Dictionary[String, Array],
) -> bool:
	if player_id < 0 or player_id >= players.size():
		return false
	var p: Dictionary = players[player_id]
	var team_id: int = int(p.get("team_id", -1))

	var owned_count: int = 0
	var unmortgaged_count: int = 0
	var buildings_total: int = 0
	var has_hotel: bool = false
	var utilities_count: int = 0
	var distinct_groups: Dictionary[String, bool] = {}

	for raw_idx: Variant in property_owners.keys():
		var idx: int = int(raw_idx)
		var owner: int = int(property_owners.get(idx, -1))
		var same_side: bool = owner == player_id
		if not same_side and team_id >= 0 and owner >= 0 and owner < players.size():
			same_side = int(players[owner].get("team_id", -1)) == team_id
		if not same_side or idx < 0 or idx >= tiles.size():
			continue
		owned_count += 1
		if not bool(mortgaged_tiles.get(idx, false)):
			unmortgaged_count += 1
		var b: int = int(property_buildings.get(idx, 0))
		buildings_total += b
		if b >= 5:
			has_hotel = true
		var t: Dictionary = tiles[idx]
		var t_type: String = str(t.get("type", ""))
		if t_type == "COMPANY" or t_type == "RAILROAD" or t_type == "STATION":
			utilities_count += 1
		var grp: String = str(t.get("group", ""))
		if grp != "":
			distinct_groups[grp] = true

	var matched: bool = false
	match mission_id:
		"CONSTRUCTOR":
			matched = buildings_total >= 4
		"MAGNATE":
			matched = int(p.get("money", 0)) >= 4000
		"BARON":
			matched = owned_count >= 6
		"UTILITY_KING":
			matched = utilities_count >= 2
		"ESTANCIA_REAL":
			matched = has_hotel
		"TERRAS_DIVERSAS":
			matched = distinct_groups.size() >= 4
		"SETE_ESCRITURAS":
			matched = unmortgaged_count >= 5
		"LANDLORD":
			for grp: String in group_tile_cache.keys():
				var grp_tiles: Array = group_tile_cache.get(grp, []) as Array
				if grp_tiles.is_empty():
					continue
				var all_ours: bool = true
				for raw_i: Variant in grp_tiles:
					var ow: int = int(property_owners.get(int(raw_i), -1))
					var ok: bool = ow == player_id
					if not ok and team_id >= 0 and ow >= 0 and ow < players.size():
						ok = int(players[ow].get("team_id", -1)) == team_id
					if not ok:
						all_ours = false
						break
				if all_ours:
					matched = true
					break
	return matched


func filter_visible_objectives(
	missions_by_player: Dictionary, viewer_id: int, players: Array[Dictionary]
) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if viewer_id < 0 or viewer_id >= players.size():
		return result
	var viewer_team: int = int(players[viewer_id].get("team_id", -1))
	for raw_pid: Variant in missions_by_player.keys():
		var pid: int = int(raw_pid)
		if pid != viewer_id:
			if viewer_team < 0 or pid < 0 or pid >= players.size():
				continue
			if int(players[pid].get("team_id", -1)) != viewer_team:
				continue
		var entry: Dictionary = missions_by_player[raw_pid] as Dictionary
		result.append(entry.duplicate(true))
	return result


func check_career_trophy_eligibility(
	trophy_id: String, winner_net_worth: int, is_team_mode: bool, rules_mode: String
) -> bool:
	match trophy_id:
		"primeiro_galpao":
			return true
		"rei_da_soja":
			return winner_net_worth >= 10000
		"esquadrao_pampa":
			return is_team_mode
		"campeao_inverno":
			return rules_mode == "dynamic" or rules_mode == "express"
	return false
