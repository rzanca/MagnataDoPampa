class_name CardService
extends RefCounted

const FERIADAO_RATEIO_PER_RIVAL: int = 20
const FERIADAO_FALLBACK_GIFT: int = 25


func shuffle_deck(all_cards: Array[Dictionary]) -> Array[Dictionary]:
	var deck: Array[Dictionary] = []
	for c: Dictionary in all_cards:
		deck.append(c.duplicate(true))
	deck.shuffle()
	return deck


func draw_next_card(deck: Array[Dictionary], all_cards: Array[Dictionary]) -> Dictionary:
	if deck.is_empty():
		var refreshed: Array[Dictionary] = shuffle_deck(all_cards)
		for c: Dictionary in refreshed:
			deck.append(c)
	if deck.is_empty():
		return {}
	var card: Dictionary = deck.pop_front() as Dictionary
	return card


func compute_20_setembro_rateio(active_rivals_count: int) -> int:
	if active_rivals_count <= 0:
		return FERIADAO_FALLBACK_GIFT
	return active_rivals_count * FERIADAO_RATEIO_PER_RIVAL


func is_seasonal_card_allowed(card: Dictionary, seasons_enabled: bool) -> bool:
	var req_season: String = str(card.get("season", ""))
	if req_season == "":
		return true
	return seasons_enabled
