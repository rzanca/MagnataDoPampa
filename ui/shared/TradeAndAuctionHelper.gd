extends RefCounted

const UIStyleTokens = preload("res://ui/shared/UIStyleTokens.gd")

const TRADE_CASH_STEPS: Array[int] = [50, 100, 250]

static func apply_cash_step(current_cash: int, step: int, max_limit: int) -> int:
	if step == 0:
		return 0
	return clampi(current_cash + step, 0, maxi(0, max_limit))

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

static func calculate_trade_side_valuations(
	offer_tile: int,
	request_tile: int,
	cash_delta: int,
	tiles_data: Array,
	mortgaged_map: Dictionary
) -> Dictionary:
	var val_offer: int = calculate_property_valuation(offer_tile, tiles_data, mortgaged_map) + maxi(0, cash_delta)
	var val_request: int = calculate_property_valuation(request_tile, tiles_data, mortgaged_map) + maxi(0, -cash_delta)
	return {
		"val_offer": val_offer,
		"val_request": val_request
	}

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

static func evaluate_trade_counterpart(
	offer_tile: int,
	request_tile: int,
	cash_delta: int,
	is_allied: bool = false
) -> Dictionary:
	if offer_tile < 0 and request_tile < 0:
		return {
			"valid": false,
			"reason": "Selecione pelo menos uma escritura (troca unilateral só em dinheiro é bloqueada)."
		}
	if is_allied:
		return {
			"valid": true,
			"reason": ""
		}
	if request_tile >= 0 and offer_tile < 0 and cash_delta <= 0:
		return {
			"valid": false,
			"reason": "Inclua uma escritura em troca ou ofereça dinheiro positivo pelo imóvel pedido."
		}
	if offer_tile >= 0 and request_tile < 0 and cash_delta >= 0:
		return {
			"valid": false,
			"reason": "Ao entregar um lote sem pedir outro, peça um valor em dinheiro (negativo) como pagamento."
		}
	return {
		"valid": true,
		"reason": ""
	}

static func format_trade_sides(
	offer_name: String,
	request_name: String,
	cash_delta: int
) -> Dictionary:
	var sender_items: Array[String] = []
	var target_items: Array[String] = []
	if offer_name != "":
		sender_items.append(offer_name)
	if cash_delta > 0:
		sender_items.append(UIStyleTokens.format_brl(cash_delta))
	if request_name != "":
		target_items.append(request_name)
	if cash_delta < 0:
		target_items.append(UIStyleTokens.format_brl(absi(cash_delta)))

	return {
		"sender_text": " + ".join(sender_items) if not sender_items.is_empty() else "Nada ofertado",
		"target_text": " + ".join(target_items) if not target_items.is_empty() else "Nada pedido"
	}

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

