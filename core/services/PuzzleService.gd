class_name PuzzleService
extends RefCounted

const GROUP_ALIASES: Dictionary[String, String] = {
	"gold": "AMARELO",
	"yellow": "AMARELO",
	"brown": "MARROM",
	"blue": "AZUL",
	"green": "VERDE",
	"red": "VERMELHO",
	"orange": "LARANJA",
	"purple": "ROXO",
	"cyan": "CIANO",
}


func normalize_group_alias(raw_group: String) -> String:
	var key: String = raw_group.strip_edges().to_lower()
	if GROUP_ALIASES.has(key):
		return str(GROUP_ALIASES[key])
	return raw_group.strip_edges().to_upper()


func evaluate_objectives(
	objectives: Array[Dictionary],
	player_id: int,
	player_money: int,
	player_net_worth: int,
	player_bankrupt: bool,
	tiles: Array[Dictionary],
	property_owners: Dictionary[int, int],
	property_buildings: Dictionary[int, int],
	group_tile_cache: Dictionary[String, Array],
) -> Array[Dictionary]:
	var results: Array[Dictionary] = []
	for obj: Dictionary in objectives:
		var o_type: String = str(obj.get("type", ""))
		var label: String = str(obj.get("label", o_type))
		var met: bool = false
		match o_type:
			"cash_above":
				met = player_money >= int(obj.get("amount", 0))
			"net_worth_above":
				met = player_net_worth >= int(obj.get("amount", 0))
			"survive_without_bankruptcy":
				met = not player_bankrupt
			"min_buildings":
				var total_b: int = 0
				for raw_idx: Variant in property_owners.keys():
					var idx: int = int(raw_idx)
					if int(property_owners.get(idx, -1)) == player_id:
						total_b += int(property_buildings.get(idx, 0))
				met = total_b >= int(obj.get("count", 0))
			"own_color_group":
				var grp: String = normalize_group_alias(str(obj.get("group", "")))
				var grp_tiles: Array = group_tile_cache.get(grp, []) as Array
				met = not grp_tiles.is_empty()
				for raw_idx: Variant in grp_tiles:
					if int(property_owners.get(int(raw_idx), -1)) != player_id:
						met = false
						break
			"own_any_in_group":
				var any_grp: String = normalize_group_alias(str(obj.get("group", "")))
				var any_tiles: Array = group_tile_cache.get(any_grp, []) as Array
				for raw_idx: Variant in any_tiles:
					if int(property_owners.get(int(raw_idx), -1)) == player_id:
						met = true
						break
		(
			results
			. append(
				{
					"type": o_type,
					"label": label,
					"met": met,
					"tile_count": tiles.size(),
				}
			)
		)
	return results


func are_all_objectives_met(results: Array[Dictionary]) -> bool:
	if results.is_empty():
		return false
	for r: Dictionary in results:
		if not bool(r.get("met", false)):
			return false
	return true


func compute_stars(turns_used: int, max_turns: int) -> int:
	if max_turns <= 0:
		return 1
	if turns_used <= maxi(1, floori(float(max_turns) * 0.5)):
		return 3
	if turns_used < max_turns:
		return 2
	return 1
