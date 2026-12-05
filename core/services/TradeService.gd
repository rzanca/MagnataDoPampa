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
		var grp_tiles: Array = group_tile_cache.get(group_name, []) as Array
		for raw_idx: Variant in grp_tiles:
			if int(property_buildings.get(int(raw_idx), 0)) > 0:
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
	var players: Array[Dictionary] = board_state.get("players", []) as Array[Dictionary]
	var property_owners: Dictionary[int, int] = (
		board_state.get("property_owners", {}) as Dictionary[int, int]
	)
	var property_buildings: Dictionary[int, int] = (
		board_state.get("property_buildings", {}) as Dictionary[int, int]
	)
	var tiles: Array[Dictionary] = board_state.get("tiles", []) as Array[Dictionary]
	var group_tile_cache: Dictionary[String, Array] = (
		board_state.get("group_tile_cache", {}) as Dictionary[String, Array]
	)

	var err_reason: String = ""
	if (
		sender_id == target_id
		or sender_id < 0
		or target_id < 0
		or sender_id >= players.size()
		or target_id >= players.size()
	):
		err_reason = "Participantes inválidos."
	elif rules_mode == "classic" and (offer_passes > 0 or request_passes > 0):
		err_reason = "Passes de Porteira bloqueados no Clássico."
	else:
		for idx: int in offer_tiles:
			if not can_trade_tile(
				idx, sender_id, property_owners, property_buildings, tiles, group_tile_cache
			):
				err_reason = "Lote ofertado indisponível ou com obras."
				break
		if err_reason == "":
			for idx: int in request_tiles:
				if not can_trade_tile(
					idx, target_id, property_owners, property_buildings, tiles, group_tile_cache
				):
					err_reason = "Lote pedido indisponível ou com obras."
					break
		if err_reason == "":
			var sender_cash: int = int(players[sender_id].get("money", 0))
			var target_cash: int = int(players[target_id].get("money", 0))
			if cash_delta > 0 and cash_delta > sender_cash:
				err_reason = "Ofertante sem caixa suficiente."
			elif cash_delta < 0 and absi(cash_delta) > target_cash:
				err_reason = "Alvo sem caixa suficiente."

	if err_reason != "":
		return {"ok": false, "reason": err_reason}
	return {"ok": true}
