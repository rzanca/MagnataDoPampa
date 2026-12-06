class_name HudSnapshotBuilder
extends RefCounted


func sanitize_player_entry(player: Dictionary) -> Dictionary:
	var out: Dictionary = player.duplicate(true)
	# Sigilo absoluto de perfis de bots: nunca expor perfil interno na HUD/rede
	out.erase("bot_profile")
	out.erase("ai_profile")
	out.erase("bot_archetype")
	if bool(out.get("is_bot", false)):
		var raw_name: String = str(out.get("name", "Bot"))
		if not raw_name.begins_with("[BOT]"):
			out["name"] = "[BOT] " + raw_name
	return out


func build_bank_stock_info(
	houses_left: int, hotels_left: int, max_houses: int = 32, max_hotels: int = 12
) -> Dictionary:
	return {
		"houses_left": houses_left,
		"hotels_left": hotels_left,
		"max_houses_bank": max_houses,
		"max_hotels_bank": max_hotels,
		"is_houses_scarce": houses_left <= 4,
		"is_hotels_scarce": hotels_left <= 2,
	}


func build_base_snapshot(state: Dictionary) -> Dictionary:
	var raw_players: Variant = state.get("players", [])
	var clean_players: Array[Dictionary] = []
	if raw_players is Array:
		for p: Variant in raw_players as Array:
			if p is Dictionary:
				clean_players.append(sanitize_player_entry(p as Dictionary))
	var out: Dictionary = state.duplicate(true)
	out["players"] = clean_players
	return out
