class_name AuctionService
extends RefCounted

const AUCTION_CLOCK_SECONDS: float = 5.0
const INITIAL_BID_RATIO: float = 0.50
const ANTI_SNIPE_MIN_SECONDS: float = 2.0


func compute_starting_bid(tile_price: int) -> int:
	return maxi(10, floori(float(tile_price) * INITIAL_BID_RATIO))


func create_auction_state(
	tile_idx: int,
	starting_bid: int,
	eligible_bidders: Array[int],
	is_bank_foreclosure: bool = false,
) -> Dictionary:
	return {
		"active": true,
		"tile_index": tile_idx,
		"starting_bid": starting_bid,
		"highest_bid": 0,
		"highest_bidder": -1,
		"eligible_bidders": eligible_bidders.duplicate(),
		"passed_bidders": [],
		"time_left": AUCTION_CLOCK_SECONDS,
		"is_bank_foreclosure": is_bank_foreclosure,
	}


func compute_min_next_bid(auction_state: Dictionary, min_increment: int = 10) -> int:
	var cur: int = int(auction_state.get("current_bid", auction_state.get("highest_bid", 0)))
	var min_open: int = int(auction_state.get("min_bid", auction_state.get("starting_bid", 20)))
	return min_open if cur <= 0 else (cur + maxi(1, min_increment))


func validate_bid(
	auction_state: Dictionary,
	bidder_id: int,
	amount: int,
	bidder_cash: int,
	min_increment: int = 1,
) -> Dictionary:
	if not bool(auction_state.get("active", false)):
		return {"ok": false, "reason": "Leilão inativo."}
	var eligible: Array = (
		auction_state.get("eligible_ids", auction_state.get("eligible_bidders", [])) as Array
	)
	if not eligible.has(bidder_id):
		return {"ok": false, "reason": "Jogador não elegível."}
	var required: int = compute_min_next_bid(auction_state, min_increment)
	if amount < required:
		return {"ok": false, "reason": "Lance mínimo é P$ %d." % required}
	if amount > bidder_cash:
		return {"ok": false, "reason": "Saldo insuficiente para cobrir lance."}
	return {"ok": true}


func apply_bid(auction_state: Dictionary, bidder_id: int, amount: int) -> Dictionary:
	var updated: Dictionary = auction_state.duplicate(true)
	if updated.has("current_bid"):
		updated["current_bid"] = amount
	if updated.has("highest_bid") or not updated.has("current_bid"):
		updated["highest_bid"] = amount
	if updated.has("highest_bidder_id"):
		updated["highest_bidder_id"] = bidder_id
	if updated.has("highest_bidder") or not updated.has("highest_bidder_id"):
		updated["highest_bidder"] = bidder_id
	if updated.has("time_remaining_seconds"):
		var rem: float = float(updated.get("time_remaining_seconds", AUCTION_CLOCK_SECONDS))
		if rem < ANTI_SNIPE_MIN_SECONDS:
			updated["time_remaining_seconds"] = ANTI_SNIPE_MIN_SECONDS
	if updated.has("time_left") or not updated.has("time_remaining_seconds"):
		var time_left: float = float(updated.get("time_left", AUCTION_CLOCK_SECONDS))
		if time_left < ANTI_SNIPE_MIN_SECONDS:
			updated["time_left"] = ANTI_SNIPE_MIN_SECONDS
	return updated


func apply_pass(auction_state: Dictionary, bidder_id: int) -> Dictionary:
	var updated: Dictionary = auction_state.duplicate(true)
	if updated.has("passed_ids"):
		var passed_ids: Array = updated.get("passed_ids", []) as Array
		if not passed_ids.has(bidder_id):
			passed_ids.append(bidder_id)
		updated["passed_ids"] = passed_ids
	if updated.has("eligible_ids"):
		var elig_ids: Array = updated.get("eligible_ids", []) as Array
		elig_ids.erase(bidder_id)
		updated["eligible_ids"] = elig_ids
	if updated.has("passed_bidders") or not updated.has("passed_ids"):
		var passed: Array = updated.get("passed_bidders", []) as Array
		if not passed.has(bidder_id):
			passed.append(bidder_id)
		updated["passed_bidders"] = passed
	return updated


func tick_clock(auction_state: Dictionary, delta: float) -> Dictionary:
	var updated: Dictionary = auction_state.duplicate(true)
	if updated.has("time_remaining_seconds"):
		var next_rem: float = maxf(
			0.0, float(updated.get("time_remaining_seconds", AUCTION_CLOCK_SECONDS)) - delta
		)
		updated["time_remaining_seconds"] = next_rem
	if updated.has("time_left") or not updated.has("time_remaining_seconds"):
		var next_time: float = maxf(0.0, float(updated.get("time_left", 0.0)) - delta)
		updated["time_left"] = next_time
	return updated


func should_trigger_periodic_auction(
	rules_mode: String, interval_rounds: int, current_round: int
) -> bool:
	if rules_mode == "classic" or interval_rounds <= 0 or current_round <= 1:
		return false
	return (current_round % interval_rounds) == 0
