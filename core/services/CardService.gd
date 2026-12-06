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
	if seasons_enabled:
		return true
	var ctype: String = str(card.get("type", ""))
	if ctype == "SEASONAL_PAY" or ctype == "SEASONAL_GAIN":
		return false
	var req_season: String = str(card.get("season", ""))
	if req_season != "":
		return false
	return true


func filter_allowed_cards(all_cards: Array[Dictionary], seasons_enabled: bool) -> Array[Dictionary]:
	var filtered: Array[Dictionary] = []
	for c: Dictionary in all_cards:
		if is_seasonal_card_allowed(c, seasons_enabled):
			filtered.append(c)
	return filtered


func resolve_seasonal_card_amount(
	card: Dictionary, seasons_enabled: bool, current_season_id: String
) -> Dictionary:
	var match_s: String = str(card.get("season_match", ""))
	var is_match: bool = seasons_enabled and match_s != "" and current_season_id == match_s
	var base_amt: int = int(card.get("amount", 0))
	var eff_amt: int = int(card.get("season_amount", base_amt)) if is_match else base_amt
	return {"amount": eff_amt, "matched": is_match, "season": match_s}


func describe_chance_card_effect(
	card: Dictionary, seasons_enabled: bool, current_season_id: String, pass_go_bonus: int
) -> Dictionary:
	var ctype: String = str(card.get("type", ""))
	var badge: String = "SORTE OU AZAR"
	var tone: String = "chance"
	match ctype:
		"GAIN_MONEY":
			badge = "+ RECEITA • +P$ %d" % int(card.get("amount", 0))
			tone = "positive"
		"SEASONAL_GAIN":
			var s_info: Dictionary = resolve_seasonal_card_amount(
				card, seasons_enabled, current_season_id
			)
			var s_amt: int = int(s_info.get("amount", 0))
			var s_lbl: String = (
				"+ SAFRA SAZONAL ATIVA" if bool(s_info.get("matched", false)) else "+ SAZONAL"
			)
			badge = "%s • +P$ %d" % [s_lbl, s_amt]
			tone = "positive"
		"COLLECT_FROM_ALL":
			badge = "+ RECEITA • +P$ %d DE CADA JOGADOR" % int(card.get("amount", 0))
			tone = "positive"
		"PAY_MONEY":
			badge = "- DESPESA • -P$ %d" % int(card.get("amount", 0))
			tone = "negative"
		"SEASONAL_PAY":
			var p_info: Dictionary = resolve_seasonal_card_amount(
				card, seasons_enabled, current_season_id
			)
			var p_amt: int = int(p_info.get("amount", 0))
			var p_lbl: String = (
				"- CLIMA SAZONAL ATIVO" if bool(p_info.get("matched", false)) else "- SAZONAL"
			)
			badge = "%s • -P$ %d" % [p_lbl, p_amt]
			tone = "negative"
		"REPAIR_BUILDINGS":
			var h_cost: int = int(card.get("house_cost", 25))
			var ht_cost: int = int(card.get("hotel_cost", 100))
			badge = "- MANUTENÇÃO • P$ %d/CASA • P$ %d/HOTEL" % [h_cost, ht_cost]
			tone = "negative"
		"MOVE_TO_START":
			badge = "➜ MOVIMENTO • GALPÃO CENTRAL (+P$ %d)" % pass_go_bonus
			tone = "move"
		"MOVE_STEPS":
			var st: int = int(card.get("steps", 1))
			var dir_txt: String = (
				"AVANCE %d CASA(S)" % st if st > 0 else "RECUE %d CASA(S)" % absi(st)
			)
			badge = "➜ MOVIMENTO • %s" % dir_txt
			tone = "move"
		"GO_TO_JAIL":
			badge = "⚖ XADREZ • VÁ DIRETO PARA A CELA"
			tone = "jail"
		"GET_OUT_OF_JAIL_FREE":
			badge = "★ CARTA ESPECIAL • SAIR LIVRE DO XADREZ"
			tone = "special"
	return {"badge": badge, "tone": tone}
