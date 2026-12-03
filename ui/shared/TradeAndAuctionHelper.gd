extends RefCounted

const UIStyleTokens = preload("res://ui/shared/UIStyleTokens.gd")

const TRADE_CASH_STEPS: Array[int] = [50, 100, 250]
const PASSE_PORTEIRA_VALUATION: int = 150
const BANK_MAX_HOUSES: int = 32
const BANK_MAX_HOTELS: int = 12

static func apply_cash_step(current_cash: int, step: int, max_limit: int) -> int:
	if step == 0:
		return 0
	return clampi(current_cash + step, 0, maxi(0, max_limit))

static func normalize_tile_list(raw_tiles: Variant, fallback_single: int = -1) -> Array[int]:
	var out: Array[int] = []
	var seen: Dictionary[int, bool] = {}
	if raw_tiles is Array:
		for item: Variant in (raw_tiles as Array):
			var tid: int = int(item)
			if tid >= 0 and not seen.has(tid):
				seen[tid] = true
				out.append(tid)
	if out.is_empty() and fallback_single >= 0:
		out.append(fallback_single)
	return out

static func calculate_property_valuation(tile_idx: int, tiles_data: Array, mortgaged_map: Dictionary) -> int:
	if tile_idx < 0 or tile_idx >= tiles_data.size():
		return 0
	var raw_tile: Variant = tiles_data[tile_idx]
	if not (raw_tile is Dictionary):
		return 0
	var tile: Dictionary = raw_tile
	var price: int = int(tile.get("price", 0))
	if bool(mortgaged_map.get(tile_idx, false)):
		return floori(float(price) * 0.5)
	return price

static func calculate_properties_valuation(tile_indices: Array[int], tiles_data: Array, mortgaged_map: Dictionary) -> int:
	var total: int = 0
	var seen: Dictionary[int, bool] = {}
	for tile_idx: int in tile_indices:
		if tile_idx < 0 or seen.has(tile_idx):
			continue
		seen[tile_idx] = true
		total += calculate_property_valuation(tile_idx, tiles_data, mortgaged_map)
	return total

static func calculate_multi_trade_side_valuations(
	offer_tiles: Array[int],
	request_tiles: Array[int],
	cash_delta: int,
	tiles_data: Array,
	mortgaged_map: Dictionary,
	offer_passes: int = 0,
	request_passes: int = 0
) -> Dictionary:
	var val_offer: int = calculate_properties_valuation(offer_tiles, tiles_data, mortgaged_map) + maxi(0, cash_delta) + maxi(0, offer_passes) * PASSE_PORTEIRA_VALUATION
	var val_request: int = calculate_properties_valuation(request_tiles, tiles_data, mortgaged_map) + maxi(0, -cash_delta) + maxi(0, request_passes) * PASSE_PORTEIRA_VALUATION
	return {
		"val_offer": val_offer,
		"val_request": val_request
	}

static func evaluate_trade_parity_multi(
	offer_tiles: Array[int],
	request_tiles: Array[int],
	cash_delta: int,
	tiles_data: Array,
	mortgaged_map: Dictionary,
	is_allied: bool = false,
	offer_passes: int = 0,
	request_passes: int = 0
) -> Dictionary:
	var vals: Dictionary = calculate_multi_trade_side_valuations(
		offer_tiles,
		request_tiles,
		cash_delta,
		tiles_data,
		mortgaged_map,
		offer_passes,
		request_passes
	)
	var val_offer: int = int(vals["val_offer"])
	var val_request: int = int(vals["val_request"])
	var parity: Dictionary = evaluate_trade_parity(val_offer, val_request, is_allied)
	parity["val_offer"] = val_offer
	parity["val_request"] = val_request
	return parity

static func calculate_trade_side_valuations(
	offer_tile: int,
	request_tile: int,
	cash_delta: int,
	tiles_data: Array,
	mortgaged_map: Dictionary
) -> Dictionary:
	return calculate_multi_trade_side_valuations(
		normalize_tile_list(null, offer_tile),
		normalize_tile_list(null, request_tile),
		cash_delta,
		tiles_data,
		mortgaged_map
	)

static func evaluate_trade_parity(val_offer: int, val_request: int, is_allied: bool) -> Dictionary:
	var disparity_ratio: float = float(absi(val_offer - val_request)) / maxf(float(maxi(val_offer, val_request)), 1.0)
	var tier: String = "red"
	var label: String = "Proposta Inaceitável"
	var color: Color = Color("#B71C1C")
	var is_acceptable: bool = false
	var is_team_trade: bool = false

	if is_allied:
		tier = "team"
		label = "Parceria de Galpão"
		color = Color("#D4A017")
		is_acceptable = true
		is_team_trade = true
	elif disparity_ratio <= 0.20 + 0.000001:
		tier = "green"
		label = "Acordo Justo"
		color = Color("#2E7D32")
		is_acceptable = true
		is_team_trade = false
	elif disparity_ratio <= 0.50 + 0.000001:
		tier = "yellow"
		label = "Proposta Desigual"
		color = Color("#F57F17")
		is_acceptable = true
		is_team_trade = false

	return {
		"disparity_ratio": disparity_ratio,
		"tier": tier,
		"label": label,
		"color": color,
		"is_acceptable": is_acceptable,
		"is_team_trade": is_team_trade
	}

static func evaluate_multi_trade_counterpart(
	offer_tiles: Array[int],
	request_tiles: Array[int],
	cash_delta: int,
	is_allied: bool = false,
	offer_passes: int = 0,
	request_passes: int = 0
) -> Dictionary:
	var norm_offer: Array[int] = normalize_tile_list(offer_tiles)
	var norm_request: Array[int] = normalize_tile_list(request_tiles)
	var safe_off_p: int = maxi(0, offer_passes)
	var safe_req_p: int = maxi(0, request_passes)
	if norm_offer.is_empty() and norm_request.is_empty() and safe_off_p == 0 and safe_req_p == 0:
		return {
			"valid": false,
			"reason": "Selecione pelo menos uma escritura ou Passe de Porteira (transferência só em dinheiro é bloqueada)."
		}
	for tid: int in norm_offer:
		if tid in norm_request:
			return {
				"valid": false,
				"reason": "Não é possível oferecer e solicitar o mesmo lote simultaneamente."
			}
	if is_allied:
		return {
			"valid": true,
			"reason": ""
		}
	var has_offer_side: bool = (not norm_offer.is_empty()) or safe_off_p > 0
	var has_req_side: bool = (not norm_request.is_empty()) or safe_req_p > 0
	if has_req_side and not has_offer_side and cash_delta <= 0:
		return {
			"valid": false,
			"reason": "Inclua escritura/Passe de Porteira em troca ou ofereça Pilas."
		}
	if has_offer_side and not has_req_side and cash_delta >= 0:
		return {
			"valid": false,
			"reason": "Ao entregar lote(s)/Passe(s) sem pedir item, informe um valor em Pilas a receber."
		}
	return {
		"valid": true,
		"reason": ""
	}

static func evaluate_trade_counterpart(
	offer_tile: int,
	request_tile: int,
	cash_delta: int,
	is_allied: bool = false
) -> Dictionary:
	return evaluate_multi_trade_counterpart(
		normalize_tile_list(null, offer_tile),
		normalize_tile_list(null, request_tile),
		cash_delta,
		is_allied
	)

static func format_trade_sides_multi(
	offer_names: Array[String],
	request_names: Array[String],
	cash_delta: int,
	offer_passes: int = 0,
	request_passes: int = 0
) -> Dictionary:
	var sender_items: Array[String] = []
	var target_items: Array[String] = []
	for o_name: String in offer_names:
		if o_name != "":
			sender_items.append(o_name)
	if offer_passes > 0:
		sender_items.append("🎫 %d Passe(s) de Porteira" % offer_passes)
	if cash_delta > 0:
		sender_items.append(UIStyleTokens.format_brl(cash_delta))
	for r_name: String in request_names:
		if r_name != "":
			target_items.append(r_name)
	if request_passes > 0:
		target_items.append("🎫 %d Passe(s) de Porteira" % request_passes)
	if cash_delta < 0:
		target_items.append(UIStyleTokens.format_brl(absi(cash_delta)))

	return {
		"sender_text": " + ".join(sender_items) if not sender_items.is_empty() else "Nada ofertado",
		"target_text": " + ".join(target_items) if not target_items.is_empty() else "Nada pedido"
	}

static func format_trade_sides(
	offer_name: String,
	request_name: String,
	cash_delta: int
) -> Dictionary:
	var o_list: Array[String] = []
	if offer_name != "":
		o_list.append(offer_name)
	var r_list: Array[String] = []
	if request_name != "":
		r_list.append(request_name)
	return format_trade_sides_multi(o_list, r_list, cash_delta)

const AUCTION_QUICK_INCREMENTS: Array[int] = [20, 50, 100]
const AUCTION_MIN_TOUCH_HEIGHT: float = 48.0

static func auction_opening_bid(face_value: int) -> int:
	return maxi(1, floori(float(face_value) * 0.5))

static func auction_quick_bid_amounts(current_bid: int, min_next_bid: int) -> Array[int]:
	var base: int = current_bid if current_bid > 0 else min_next_bid
	var result: Array[int] = []
	for inc: int in AUCTION_QUICK_INCREMENTS:
		result.append(base + inc)
	return result

static func format_quick_bid_label(increment: int, resulting_bid: int) -> String:
	return "+P$ %d (%s)" % [increment, UIStyleTokens.format_brl(resulting_bid)]

static func format_auction_clock(time_remaining_seconds: float) -> String:
	return "%.1fs" % maxf(0.0, time_remaining_seconds)

static func format_auction_status(
	current_bid: int,
	min_bid: int,
	highest_bidder_name: String,
	time_remaining_seconds: float = -1.0
) -> String:
	var clock_suffix: String = ""
	if time_remaining_seconds >= 0.0:
		clock_suffix = " • ⏱ %s" % format_auction_clock(time_remaining_seconds)
	if current_bid <= 0 or highest_bidder_name == "":
		return "Nenhum lance ainda • Lance inicial mínimo: %s%s" % [UIStyleTokens.format_brl(min_bid), clock_suffix]
	return "Maior lance: %s por %s%s" % [UIStyleTokens.format_brl(current_bid), highest_bidder_name, clock_suffix]

static func _empty_deed_simulation(clamped_target: int, unmortgage_cost: int = 0) -> Dictionary:
	return {
		"target_rent": 0,
		"rent_delta": 0,
		"incremental_cost": 0,
		"group_uniform_cost": 0,
		"payback_visits": 0.0,
		"is_buildable": false,
		"unmortgage_cost": unmortgage_cost,
		"target_level": clamped_target,
		"current_level": 0
	}

static func calculate_deed_simulation(
	tile_idx: int,
	target_level: int,
	tiles_data: Array,
	buildings_map: Dictionary,
	owners_map: Dictionary,
	mortgaged_map: Dictionary,
	bank_houses_left: int = -1,
	bank_hotels_left: int = -1,
	player_teams: Dictionary = {},
	house_cost_multiplier: float = 1.0
) -> Dictionary:
	var clamped_target: int = clampi(target_level, 0, 5)
	if tile_idx < 0 or tile_idx >= tiles_data.size():
		return _empty_deed_simulation(clamped_target, 0)
	var raw_tile: Variant = tiles_data[tile_idx]
	if not (raw_tile is Dictionary):
		return _empty_deed_simulation(clamped_target, 0)

	var tile: Dictionary = raw_tile
	var tile_type: String = str(tile.get("type", ""))
	var price: int = int(tile.get("price", 0))
	var is_mortgaged: bool = bool(mortgaged_map.get(tile_idx, false))
	var unmortgage_cost: int = floori(float(price) * 0.5 * 1.1 + 0.000001) if is_mortgaged else 0

	if tile_type != "PROPERTY":
		return _empty_deed_simulation(clamped_target, unmortgage_cost)

	var group_name: String = str(tile.get("group", ""))
	var group_indices: Array[int] = []
	if group_name != "":
		for idx: int in range(tiles_data.size()):
			var raw_item: Variant = tiles_data[idx]
			if not (raw_item is Dictionary):
				continue
			var item: Dictionary = raw_item
			if str(item.get("type", "")) == "PROPERTY" and str(item.get("group", "")) == group_name:
				group_indices.append(idx)

	var owner_id: int = int(owners_map.get(tile_idx, -1))
	var owner_team: int = int(player_teams.get(owner_id, -1)) if owner_id >= 0 else -1
	var all_same_side: bool = (owner_id >= 0) and (not group_indices.is_empty())
	var any_group_mortgaged: bool = false

	for g_idx: int in group_indices:
		var g_owner: int = int(owners_map.get(g_idx, -1))
		var g_team: int = int(player_teams.get(g_owner, -1)) if g_owner >= 0 else -1
		var same_side: bool = g_owner >= 0 and (g_owner == owner_id or (owner_team >= 0 and g_team == owner_team))
		if not same_side:
			all_same_side = false
		if bool(mortgaged_map.get(g_idx, false)):
			any_group_mortgaged = true

	var has_monopoly: bool = (owner_id >= 0) and (not group_indices.is_empty()) and all_same_side

	var raw_rent: Variant = tile.get("rent", [])
	var rent_list: Array = raw_rent if (raw_rent is Array) else []
	var base_rent: int = int(rent_list[0]) if rent_list.size() > 0 else 0
	var cur_lvl: int = clampi(int(buildings_map.get(tile_idx, 0)), 0, 5)

	var current_rent: int = 0
	if not is_mortgaged:
		if cur_lvl == 0:
			current_rent = base_rent * 2 if has_monopoly else base_rent
		elif rent_list.size() > 0:
			current_rent = int(rent_list[mini(cur_lvl, rent_list.size() - 1)])

	var target_rent: int = 0
	if clamped_target == 0:
		target_rent = base_rent * 2 if has_monopoly else base_rent
	elif rent_list.size() > 0:
		target_rent = int(rent_list[mini(clamped_target, rent_list.size() - 1)])

	var rent_delta: int = target_rent - current_rent

	var raw_house_cost: int = int(tile.get("house_cost", 50))
	var eff_house_cost: int = maxi(20, roundi(float(raw_house_cost) * house_cost_multiplier)) if house_cost_multiplier < 1.0 else raw_house_cost
	var incremental_cost: int = maxi(0, clamped_target - cur_lvl) * eff_house_cost

	var group_uniform_cost: int = 0
	var net_houses_delta: int = 0
	var net_hotels_delta: int = 0
	for g_idx: int in group_indices:
		var g_cur: int = clampi(int(buildings_map.get(g_idx, 0)), 0, 5)
		var g_req: int = maxi(g_cur, clamped_target) if g_idx == tile_idx else maxi(g_cur, maxi(0, clamped_target - 1))
		group_uniform_cost += maxi(0, g_req - g_cur) * eff_house_cost
		var old_h: int = g_cur if g_cur <= 4 else 0
		var old_hot: int = 1 if g_cur >= 5 else 0
		var new_h: int = g_req if g_req <= 4 else 0
		var new_hot: int = 1 if g_req >= 5 else 0
		net_houses_delta += (new_h - old_h)
		net_hotels_delta += (new_hot - old_hot)

	var required_houses: int = maxi(net_houses_delta, (4 - cur_lvl) if (clamped_target == 5 and cur_lvl < 4) else 0)

	var used_houses: int = 0
	var used_hotels: int = 0
	if bank_houses_left < 0 or bank_hotels_left < 0:
		for b_key: Variant in buildings_map.keys():
			var b_lvl: int = int(buildings_map[b_key])
			if b_lvl >= 5:
				used_hotels += 1
			elif b_lvl >= 1:
				used_houses += b_lvl

	var avail_houses: int = maxi(0, BANK_MAX_HOUSES - used_houses) if bank_houses_left < 0 else bank_houses_left
	var avail_hotels: int = maxi(0, BANK_MAX_HOTELS - used_hotels) if bank_hotels_left < 0 else bank_hotels_left

	var is_buildable: bool = false
	if clamped_target > 0 and clamped_target > cur_lvl:
		var tier_stock_ok: bool = (avail_hotels >= 1) if clamped_target == 5 else (avail_houses >= maxi(1, net_houses_delta))
		is_buildable = (
			has_monopoly
			and (not any_group_mortgaged)
			and (avail_houses >= required_houses)
			and (avail_hotels >= maxi(0, net_hotels_delta))
			and tier_stock_ok
		)

	var payback_visits: float = float(incremental_cost) / maxf(float(rent_delta), 1.0) if (incremental_cost > 0 and rent_delta > 0) else 0.0

	return {
		"target_rent": target_rent,
		"rent_delta": rent_delta,
		"incremental_cost": incremental_cost,
		"group_uniform_cost": group_uniform_cost,
		"payback_visits": payback_visits,
		"is_buildable": is_buildable,
		"unmortgage_cost": unmortgage_cost,
		"target_level": clamped_target,
		"current_level": cur_lvl
	}

static func calculate_all_deed_simulations(
	tile_idx: int,
	tiles_data: Array,
	buildings_map: Dictionary,
	owners_map: Dictionary,
	mortgaged_map: Dictionary,
	bank_houses_left: int = -1,
	bank_hotels_left: int = -1,
	player_teams: Dictionary = {},
	house_cost_multiplier: float = 1.0
) -> Array[Dictionary]:
	var simulations: Array[Dictionary] = []
	for lvl: int in range(6):
		simulations.append(calculate_deed_simulation(
			tile_idx,
			lvl,
			tiles_data,
			buildings_map,
			owners_map,
			mortgaged_map,
			bank_houses_left,
			bank_hotels_left,
			player_teams,
			house_cost_multiplier
		))
	return simulations

