class_name TradeService
extends RefCounted

const PASSE_PORTEIRA_VALUATION: int = 150


func can_trade_tile(
	tile_idx: int,
	expected_owner_id: int,
	property_owners: Dictionary[int, int],
	property_buildings: Dictionary[int, int],
	tiles: Array[Dictionary],
	group_tile_cache: Dictionary[String, Array],
) -> bool:
	if int(property_owners.get(tile_idx, -1)) != expected_owner_id:
		return false
	if tile_idx < 0 or tile_idx >= tiles.size():
		return false
	var group_name: String = str(tiles[tile_idx].get("group", ""))
	if group_name != "":
		if group_tile_cache.has(group_name):
			var grp_tiles: Array = group_tile_cache.get(group_name, []) as Array
			for raw_idx: Variant in grp_tiles:
				if int(property_buildings.get(int(raw_idx), 0)) > 0:
					return false
		else:
			for idx: int in range(tiles.size()):
				if str(tiles[idx].get("group", "")) == group_name:
					if int(property_buildings.get(idx, 0)) > 0:
						return false
	elif int(property_buildings.get(tile_idx, 0)) > 0:
		return false
	return true


func compute_side_valuation(
	tile_indices: Array[int],
	cash: int,
	passes: int,
	tiles: Array[Dictionary],
	mortgaged_tiles: Dictionary[int, bool],
) -> int:
	var total: int = maxi(0, cash) + maxi(0, passes) * PASSE_PORTEIRA_VALUATION
	for idx: int in tile_indices:
		if idx < 0 or idx >= tiles.size():
			continue
		var price: int = int(tiles[idx].get("price", 0))
		if bool(mortgaged_tiles.get(idx, false)):
			total += floori(float(price) * 0.5)
		else:
			total += price
	return total


func evaluate_parity(offer_value: int, request_value: int) -> Dictionary:
	var diff: int = offer_value - request_value
	var max_side: int = maxi(1, maxi(offer_value, request_value))
	var ratio: float = float(absi(diff)) / float(max_side)
	var label: String = "Equilibrada"
	if ratio > 0.25:
		label = "Favorável ao Ofertante" if diff < 0 else "Generosa"
	return {
		"offer_value": offer_value,
		"request_value": request_value,
		"delta": diff,
		"ratio": ratio,
		"label": label,
	}


func validate_multi_trade(
	sender_id: int,
	target_id: int,
	offer_tiles: Array[int],
	request_tiles: Array[int],
	cash_delta: int,
	offer_passes: int,
	request_passes: int,
	board_state: Dictionary,
	rules_mode: String,
) -> Dictionary:
	var raw_players: Variant = board_state.get("players", [])
	var players: Array = raw_players as Array if raw_players is Array else []
	var property_owners: Dictionary[int, int] = _to_int_int_dict(
		board_state.get("property_owners", {})
	)
	var property_buildings: Dictionary[int, int] = _to_int_int_dict(
		board_state.get("property_buildings", {})
	)
	var tiles: Array[Dictionary] = _to_dict_array(board_state.get("tiles", []))
	var group_tile_cache: Dictionary[String, Array] = _to_group_cache(
		board_state.get("group_tile_cache", {})
	)

	var sender: Dictionary = _find_player(players, sender_id)
	var target: Dictionary = _find_player(players, target_id)
	var passes_allowed: bool = bool(
		board_state.get(
			"passe_porteira_enabled", rules_mode != "classic" and rules_mode != "express"
		)
	)

	var err_reason: String = ""
	if sender_id == target_id or sender.is_empty() or target.is_empty():
		err_reason = "Participantes inválidos."
	elif bool(sender.get("bankrupt", false)) or bool(target.get("bankrupt", false)):
		err_reason = "Troca negada: participante falido."
	elif offer_passes < 0 or request_passes < 0:
		err_reason = "Quantidade de Passes de Porteira inválida."
	elif (offer_passes > 0 or request_passes > 0) and not passes_allowed:
		err_reason = "Passes de Porteira bloqueados no Clássico."
	elif offer_passes > 0 and int(sender.get("passes_porteira", 0)) < offer_passes:
		err_reason = "Você não possui %d Passe(s) de Porteira." % offer_passes
	elif request_passes > 0 and int(target.get("passes_porteira", 0)) < request_passes:
		err_reason = (
			"%s não possui %d Passe(s) de Porteira."
			% [str(target.get("name", "Alvo")), request_passes]
		)
	else:
		var seen_offer: Dictionary[int, bool] = {}
		for idx: int in offer_tiles:
			if seen_offer.has(idx):
				err_reason = "Lote ofertado duplicado."
				break
			seen_offer[idx] = true
			if not can_trade_tile(
				idx, sender_id, property_owners, property_buildings, tiles, group_tile_cache
			):
				err_reason = "Lote ofertado indisponível ou com obras."
				break
		if err_reason == "":
			var seen_req: Dictionary[int, bool] = {}
			for idx: int in request_tiles:
				if seen_req.has(idx) or seen_offer.has(idx):
					err_reason = "Lote pedido duplicado ou em ambos os lados."
					break
				seen_req[idx] = true
				if not can_trade_tile(
					idx, target_id, property_owners, property_buildings, tiles, group_tile_cache
				):
					err_reason = "Lote pedido indisponível ou com obras."
					break
		if err_reason == "":
			var sender_cash: int = int(sender.get("money", 0))
			var target_cash: int = int(target.get("money", 0))
			if cash_delta > 0 and cash_delta > sender_cash:
				err_reason = "Ofertante sem caixa suficiente."
			elif cash_delta < 0 and absi(cash_delta) > target_cash:
				err_reason = "Alvo sem caixa suficiente."

	if err_reason != "":
		return {"ok": false, "reason": err_reason}
	return {"ok": true}


func _find_player(players_list: Array, player_id: int) -> Dictionary:
	for i: int in range(players_list.size()):
		var raw_p: Variant = players_list[i]
		if raw_p is Dictionary:
			var p_dict: Dictionary = raw_p as Dictionary
			if int(p_dict.get("id", i)) == player_id:
				return p_dict
	return {}


func _to_int_int_dict(raw: Variant) -> Dictionary[int, int]:
	if raw is Dictionary[int, int]:
		return raw as Dictionary[int, int]
	var out: Dictionary[int, int] = {}
	if raw is Dictionary:
		var src: Dictionary = raw as Dictionary
		for k: Variant in src.keys():
			out[int(k)] = int(src[k])
	return out


func _to_dict_array(raw: Variant) -> Array[Dictionary]:
	if raw is Array[Dictionary]:
		return raw as Array[Dictionary]
	var out: Array[Dictionary] = []
	if raw is Array:
		var src: Array = raw as Array
		for item: Variant in src:
			if item is Dictionary:
				out.append(item as Dictionary)
	return out


func _to_group_cache(raw: Variant) -> Dictionary[String, Array]:
	if raw is Dictionary[String, Array]:
		return raw as Dictionary[String, Array]
	var out: Dictionary[String, Array] = {}
	if raw is Dictionary:
		var src: Dictionary = raw as Dictionary
		for k: Variant in src.keys():
			var val: Variant = src[k]
			if val is Array:
				out[str(k)] = val as Array
	return out
