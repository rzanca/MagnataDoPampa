class_name PuzzleService
extends RefCounted

const GROUP_ALIASES: Dictionary[String, String] = {
	"gold": "AMARELO",
	"ouro": "AMARELO",
	"yellow": "AMARELO",
	"brown": "MARROM",
	"light_blue": "AZUL_CLARO",
	"sky": "AZUL_CLARO",
	"lightblue": "AZUL_CLARO",
	"pink": "ROSA",
	"orange": "LARANJA",
	"red": "VERMELHO",
	"green": "VERDE",
	"dark_blue": "AZUL_ESCURO",
	"blue": "AZUL_ESCURO",
	"darkblue": "AZUL_ESCURO",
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
		(
			results
			. append(
				_evaluate_single_objective(
					obj,
					player_id,
					player_money,
					player_net_worth,
					player_bankrupt,
					tiles,
					property_owners,
					property_buildings,
					group_tile_cache,
				)
			)
		)
	return results


func _evaluate_single_objective(
	obj: Dictionary,
	player_id: int,
	player_money: int,
	player_net_worth: int,
	player_bankrupt: bool,
	tiles: Array[Dictionary],
	property_owners: Dictionary[int, int],
	property_buildings: Dictionary[int, int],
	group_tile_cache: Dictionary[String, Array],
) -> Dictionary:
	var o_type: String = str(obj.get("type", "")).strip_edges()
	var label: String = str(obj.get("label", ""))
	var met: bool = false
	match o_type:
		"cash_above":
			var target_cash: int = _extract_int_target(obj, "amount")
			met = (not player_bankrupt) and (player_money >= target_cash)
			if label == "":
				label = "Caixa vivo >= P$ %d" % target_cash
		"net_worth_above":
			var target_nw: int = _extract_int_target(obj, "amount")
			met = (not player_bankrupt) and (player_net_worth >= target_nw)
			if label == "":
				label = "Patrimônio líquido >= P$ %d" % target_nw
		"survive_without_bankruptcy":
			met = not player_bankrupt
			if label == "":
				label = "Sobreviver sem falência"
		"min_buildings":
			var target_b: int = _extract_int_target(obj, "count")
			var total_b: int = _count_player_buildings(
				player_id, property_owners, property_buildings
			)
			met = (not player_bankrupt) and (total_b >= target_b)
			if label == "":
				label = "Construções >= %d" % target_b
		"own_color_group":
			var norm_grp: String = normalize_group_alias(_extract_str_target(obj))
			met = (
				(not player_bankrupt)
				and _owns_all_in_group(
					player_id, norm_grp, tiles, property_owners, group_tile_cache
				)
			)
			if label == "":
				label = "Dominar grupo %s" % norm_grp
		"own_any_in_group":
			var norm_any_grp: String = normalize_group_alias(_extract_str_target(obj))
			met = (
				(not player_bankrupt)
				and _owns_any_in_group(
					player_id, norm_any_grp, tiles, property_owners, group_tile_cache
				)
			)
			if label == "":
				label = "Possuir lote do grupo %s" % norm_any_grp
		_:
			if label == "":
				label = o_type
	return {
		"type": o_type,
		"label": label,
		"met": met,
		"tile_count": tiles.size(),
	}


func _extract_int_target(obj: Dictionary, primary_key: String) -> int:
	if obj.has(primary_key):
		return int(obj.get(primary_key, 0))
	if obj.has("amount"):
		return int(obj.get("amount", 0))
	if obj.has("target"):
		return int(obj.get("target", 0))
	return int(obj.get("value", 0))


func _extract_str_target(obj: Dictionary) -> String:
	return str(obj.get("group", obj.get("target", obj.get("value", ""))))


func _count_player_buildings(
	player_id: int,
	property_owners: Dictionary[int, int],
	property_buildings: Dictionary[int, int],
) -> int:
	var total_b: int = 0
	for raw_idx: Variant in property_owners.keys():
		var idx: int = int(raw_idx)
		if int(property_owners.get(idx, -1)) == player_id:
			total_b += clampi(int(property_buildings.get(idx, 0)), 0, 5)
	return total_b


func _resolve_group_tiles(
	grp: String, tiles: Array[Dictionary], group_tile_cache: Dictionary[String, Array]
) -> Array:
	if grp == "":
		return []
	if group_tile_cache.has(grp):
		var cached: Array = group_tile_cache.get(grp, []) as Array
		if not cached.is_empty():
			return cached
	var fallback: Array = []
	for idx: int in range(tiles.size()):
		var t: Dictionary = tiles[idx]
		if str(t.get("type", "")) == "PROPERTY":
			if normalize_group_alias(str(t.get("group", ""))) == grp:
				fallback.append(idx)
	return fallback


func _owns_all_in_group(
	player_id: int,
	grp: String,
	tiles: Array[Dictionary],
	property_owners: Dictionary[int, int],
	group_tile_cache: Dictionary[String, Array],
) -> bool:
	var grp_tiles: Array = _resolve_group_tiles(grp, tiles, group_tile_cache)
	if grp_tiles.is_empty():
		return false
	for raw_idx: Variant in grp_tiles:
		if int(property_owners.get(int(raw_idx), -1)) != player_id:
			return false
	return true


func _owns_any_in_group(
	player_id: int,
	grp: String,
	tiles: Array[Dictionary],
	property_owners: Dictionary[int, int],
	group_tile_cache: Dictionary[String, Array],
) -> bool:
	var grp_tiles: Array = _resolve_group_tiles(grp, tiles, group_tile_cache)
	for raw_idx: Variant in grp_tiles:
		if int(property_owners.get(int(raw_idx), -1)) == player_id:
			return true
	return false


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
