extends RefCounted

const UIStyleTokens = preload("res://ui/shared/UIStyleTokens.gd")

static func evaluate_trade_counterpart(offer_tile: int, request_tile: int, cash_delta: int) -> Dictionary:
	if offer_tile < 0 and request_tile < 0:
		return {
			"valid": false,
			"reason": "Selecione pelo menos uma escritura (troca unilateral só em dinheiro é bloqueada)."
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

