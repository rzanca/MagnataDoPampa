extends RefCounted

const TradeAndAuctionHelper = preload("res://ui/shared/TradeAndAuctionHelper.gd")

const PROFILE_AGRESSIVO: String = "AGRESSIVO"
const PROFILE_CONSERVADOR: String = "CONSERVADOR"
const PROFILE_MONOPOLISTA: String = "MONOPOLISTA"
const PROFILE_IMOBILIARIO: String = "IMOBILIARIO"
const PROFILE_ESPECULADOR: String = "ESPECULADOR"

const ALL_PROFILES: Array[String] = [
	PROFILE_AGRESSIVO,
	PROFILE_CONSERVADOR,
	PROFILE_MONOPOLISTA,
	PROFILE_IMOBILIARIO,
	PROFILE_ESPECULADOR
]


func assign_hidden_profiles(bot_count: int) -> Array[String]:
	var assigned: Array[String] = []
	var pool: Array[String] = []
	for i: int in range(bot_count):
		if pool.is_empty():
			pool = ALL_PROFILES.duplicate()
			pool.shuffle()
		var next_profile: String = str(pool.pop_back())
		assigned.append(next_profile)
	return assigned


func get_buy_reserve(profile: String) -> int:
	match profile:
		PROFILE_AGRESSIVO:
			return 140
		PROFILE_CONSERVADOR:
			return 520
		PROFILE_MONOPOLISTA:
			return 340
		PROFILE_IMOBILIARIO:
			return 260
		PROFILE_ESPECULADOR:
			return 210
		_:
			return 420


func get_build_reserve(profile: String) -> int:
	match profile:
		PROFILE_AGRESSIVO:
			return 180
		PROFILE_CONSERVADOR:
			return 600
		PROFILE_MONOPOLISTA:
			return 240
		PROFILE_IMOBILIARIO:
			return 150
		PROFILE_ESPECULADOR:
			return 300
		_:
			return 450


func get_unmortgage_reserve(profile: String) -> int:
	match profile:
		PROFILE_AGRESSIVO:
			return 220
		PROFILE_CONSERVADOR:
			return 640
		PROFILE_MONOPOLISTA:
			return 260
		PROFILE_IMOBILIARIO:
			return 190
		PROFILE_ESPECULADOR:
			return 320
		_:
			return 500


func should_use_jail_free_card(player: Dictionary, board_state: Dictionary) -> bool:
	if not bool(player.get("in_jail", false)):
		return false
	if int(player.get("jail_free_cards", 0)) <= 0:
		return false

	var profile: String = str(player.get("bot_profile", PROFILE_CONSERVADOR))
	var jail_turns: int = int(player.get("jail_turns", 0))
	var unowned_buyables: int = int(board_state.get("unowned_buyables", 0))

	match profile:
		PROFILE_AGRESSIVO:
			return unowned_buyables > 2 or jail_turns >= 1
		PROFILE_CONSERVADOR:
			return jail_turns >= 2 or unowned_buyables >= 12
		PROFILE_MONOPOLISTA:
			return unowned_buyables >= 6 or jail_turns >= 1
		PROFILE_IMOBILIARIO:
			return unowned_buyables >= 8 or jail_turns >= 2
		PROFILE_ESPECULADOR:
			return unowned_buyables >= 4 or int(player.get("money", 0)) >= 400
		_:
			return jail_turns >= 1


func should_pay_bail(player: Dictionary, bail_cost: int, board_state: Dictionary) -> bool:
	if not bool(player.get("in_jail", false)):
		return false
	var money: int = int(player.get("money", 0))
	if money < bail_cost:
		return false

	var profile: String = str(player.get("bot_profile", PROFILE_CONSERVADOR))
	var jail_turns: int = int(player.get("jail_turns", 0))
	var unowned_buyables: int = int(board_state.get("unowned_buyables", 0))
	var money_after: int = money - bail_cost

	match profile:
		PROFILE_AGRESSIVO:
			if unowned_buyables > 4 and money_after >= 140:
				return true
			return jail_turns >= 1 and money_after >= 220
		PROFILE_CONSERVADOR:
			if jail_turns >= 2 and money_after >= 320:
				return true
			return unowned_buyables >= 15 and money_after >= 750
		PROFILE_MONOPOLISTA:
			if unowned_buyables >= 6 and money_after >= 220:
				return true
			return jail_turns >= 2 and money_after >= 180
		PROFILE_IMOBILIARIO:
			if unowned_buyables >= 10 and money_after >= 260:
				return true
			return jail_turns >= 2 and money_after >= 240
		PROFILE_ESPECULADOR:
			if unowned_buyables >= 5 and money_after >= 180:
				return true
			return jail_turns >= 1 and money_after >= 300
		_:
			return jail_turns >= 2 and money_after >= 300


func should_buy_property(
	player: Dictionary, tile: Dictionary, tile_index: int, board_state: Dictionary
) -> bool:
	var tile_type: String = str(tile.get("type", ""))
	if tile_type != "PROPERTY" and tile_type != "COMPANY":
		return false

	var price: int = int(tile.get("price", 0))
	var money: int = int(player.get("money", 0))
	if money < price:
		return false

	var profile: String = str(player.get("bot_profile", PROFILE_CONSERVADOR))
	var money_after: int = money - price
	var reserve: int = get_buy_reserve(profile)
	var player_id: int = int(player.get("id", -1))
	var ping_sig: Dictionary = _get_team_ping_signal(player_id, tile_index, board_state)
	var tile_ping: String = str(ping_sig.get("tile_ping", ""))
	var team_save: bool = bool(ping_sig.get("team_save", false))

	if tile_type == "COMPANY":
		if tile_ping == "buy" or tile_ping == "focus":
			reserve = maxi(60, reserve - 180)
			if money_after >= maxi(60, reserve):
				return true
		elif tile_ping == "block":
			if money_after >= maxi(80, reserve - 180):
				return true
		elif team_save:
			reserve += 220
		match profile:
			PROFILE_ESPECULADOR:
				return (
					money_after
					>= (
						320
						if (
							team_save
							and tile_ping != "buy"
							and tile_ping != "focus"
							and tile_ping != "block"
						)
						else 100
					)
				)
			PROFILE_AGRESSIVO:
				return money_after >= reserve
			PROFILE_MONOPOLISTA:
				return money_after >= reserve + 260
			PROFILE_IMOBILIARIO:
				return money_after >= reserve + 200
			_:
				return money_after >= reserve + 140

	var group_name: String = str(tile.get("group", ""))
	var tiles_arr: Array[Dictionary] = _extract_tiles(board_state)
	var owners_map: Dictionary = board_state.get("property_owners", {})
	var teams_map: Dictionary = board_state.get("player_teams", {})

	var group_total: int = 0
	var owned_by_self: int = 0
	var owned_by_opponents: int = 0
	var rival_side_counts: Dictionary[int, int] = {}
	for i: int in range(tiles_arr.size()):
		var t: Dictionary = tiles_arr[i]
		if str(t.get("type", "")) == "PROPERTY" and str(t.get("group", "")) == group_name:
			group_total += 1
			if i == tile_index:
				continue
			if owners_map.has(i):
				var owner_id: int = int(owners_map[i])
				if _is_same_side(owner_id, player_id, teams_map):
					owned_by_self += 1
				else:
					owned_by_opponents += 1
					var side_key: int = _get_side_key(owner_id, teams_map)
					rival_side_counts[side_key] = int(rival_side_counts.get(side_key, 0)) + 1

	var max_single_rival: int = 0
	for cnt: int in rival_side_counts.values():
		max_single_rival = maxi(max_single_rival, cnt)

	var completes_monopoly: bool = group_total > 0 and owned_by_self == group_total - 1
	var blocks_opponent: bool = group_total > 0 and max_single_rival == group_total - 1

	if completes_monopoly:
		var complete_floor: int = 120
		if profile == PROFILE_MONOPOLISTA or profile == PROFILE_AGRESSIVO:
			complete_floor = 30
		elif profile == PROFILE_IMOBILIARIO:
			complete_floor = 60
		elif profile == PROFILE_ESPECULADOR:
			complete_floor = 80
		return money_after >= complete_floor

	if tile_ping == "buy" or tile_ping == "focus":
		reserve = maxi(60, reserve - 180)
		if money_after >= maxi(60, reserve):
			return true
	elif tile_ping == "block":
		if owned_by_opponents > 0 or blocks_opponent or money_after >= maxi(80, reserve - 180):
			return true
	elif team_save and not completes_monopoly:
		reserve += 220

	if blocks_opponent:
		var block_floor: int = 280
		if profile == PROFILE_MONOPOLISTA:
			block_floor = 60
		elif profile == PROFILE_AGRESSIVO:
			block_floor = 100
		elif profile == PROFILE_ESPECULADOR:
			block_floor = 140
		elif profile == PROFILE_IMOBILIARIO:
			block_floor = 200
		return money_after >= block_floor

	if owned_by_self > 0:
		var synergy_discount: int = 140 if profile == PROFILE_MONOPOLISTA else 80
		return money_after >= maxi(60, reserve - synergy_discount)

	match profile:
		PROFILE_IMOBILIARIO:
			# Prefere terrenos de custo de construção eficiente (até P$ 240)
			if price <= 240:
				return money_after >= maxi(140, reserve - 60)
			return money_after >= reserve + 120
		PROFILE_ESPECULADOR:
			# Foca terrenos mais valiosos de retorno alto
			if price >= 220:
				return money_after >= maxi(110, reserve - 80)
			return money_after >= reserve + 80
		PROFILE_MONOPOLISTA:
			# Se grupo já está dividido por adversário, evita imobilizar caixa sem bloquear
			if owned_by_opponents > 0:
				return money_after >= reserve + 180
			return money_after >= reserve
		_:
			return money_after >= reserve


func choose_building_to_buy(
	player: Dictionary,
	buildable_tiles: Array[int],
	tiles: Array[Dictionary],
	buildings: Dictionary[int, int],
	round_number: int = 1,
	market_push: bool = false,
	house_cost_multiplier: float = 1.0
) -> int:
	if buildable_tiles.is_empty():
		return -1

	var profile: String = str(player.get("bot_profile", PROFILE_CONSERVADOR))
	var money: int = int(player.get("money", 0))
	var base_reserve: int = get_build_reserve(profile)
	var round_discount: int = mini(140, maxi(0, round_number - 3) * 20)
	if market_push:
		round_discount += 45
	var reserve: int = maxi(80, base_reserve - round_discount)

	var best_tile: int = -1
	var best_score: float = -999999.0

	for tile_idx: int in buildable_tiles:
		if tile_idx < 0 or tile_idx >= tiles.size():
			continue
		var tile: Dictionary = tiles[tile_idx]
		var raw_cost: int = maxi(1, int(tile.get("house_cost", 50)))
		var house_cost: int = maxi(10, roundi(float(raw_cost) * house_cost_multiplier))
		if money - house_cost < reserve:
			continue

		var current_lvl: int = buildings.get(tile_idx, 0)
		var rent_list: Array = tile.get("rent", [])
		var max_idx: int = maxi(0, rent_list.size() - 1)
		var cur_rent: int = (
			int(rent_list[mini(current_lvl, max_idx)]) if rent_list.size() > 0 else 0
		)
		var next_rent: int = (
			int(rent_list[mini(current_lvl + 1, max_idx)]) if rent_list.size() > 0 else 0
		)
		var rent_gain: float = float(next_rent - cur_rent)
		var roi: float = rent_gain / float(house_cost)

		var score: float = 0.0
		match profile:
			PROFILE_IMOBILIARIO:
				score = roi * 100.0 + rent_gain * 0.2
			PROFILE_AGRESSIVO:
				score = rent_gain * 2.0 + float(tile_idx)
			PROFILE_MONOPOLISTA:
				score = rent_gain * 1.5 - float(current_lvl) * 15.0
			PROFILE_ESPECULADOR:
				score = float(next_rent) + float(tile_idx) * 4.0
			_:
				score = roi * 60.0 - float(house_cost) * 0.5

		if best_tile == -1 or score > best_score:
			best_score = score
			best_tile = tile_idx

	return best_tile


func choose_tile_to_unmortgage(
	player: Dictionary,
	unmortgageable_tiles: Array[int],
	tiles: Array[Dictionary],
	interest_rate: float,
	property_owners: Dictionary[int, int],
	teams_map: Dictionary = {},
	urgent_mortgage_tiles: Dictionary = {},
	fim_de_safra_active: bool = false
) -> int:
	if unmortgageable_tiles.is_empty():
		return -1

	var profile: String = str(player.get("bot_profile", PROFILE_CONSERVADOR))
	var player_id: int = int(player.get("id", -1))
	var money: int = int(player.get("money", 0))
	var reserve: int = get_unmortgage_reserve(profile)
	if fim_de_safra_active and not urgent_mortgage_tiles.is_empty():
		reserve = maxi(50, floori(float(reserve) * 0.4))

	var best_tile: int = -1
	var best_score: int = -1

	for tile_idx: int in unmortgageable_tiles:
		if tile_idx < 0 or tile_idx >= tiles.size():
			continue
		var tile: Dictionary = tiles[tile_idx]
		var mortgage_val: int = (
			int(tile["mortgage"])
			if tile.has("mortgage")
			else floori(float(tile.get("price", 0)) * 0.5)
		)
		var redeem_cost: int = roundi(float(mortgage_val) * (1.0 + interest_rate))
		var in_monopoly: bool = _is_in_complete_monopoly(
			player_id, tile_idx, tiles, property_owners, teams_map
		)

		var effective_reserve: int = reserve
		if in_monopoly and (profile == PROFILE_MONOPOLISTA or profile == PROFILE_IMOBILIARIO):
			effective_reserve = maxi(100, reserve - 100)

		var rounds_left: int = -1
		if fim_de_safra_active and urgent_mortgage_tiles.has(tile_idx):
			rounds_left = int(urgent_mortgage_tiles[tile_idx])
			if rounds_left <= 2:
				effective_reserve = mini(effective_reserve, 25)

		if money - redeem_cost < effective_reserve:
			continue

		var price: int = int(tile.get("price", 0))
		var score: int = price + (500 if in_monopoly else 0)
		if profile == PROFILE_ESPECULADOR and str(tile.get("type", "")) == "COMPANY":
			score += 250
		if rounds_left >= 0:
			# Menos rodadas restantes = mais urgente (domina o score).
			score += 100000 + (5 - clampi(rounds_left, 0, 5)) * 10000

		if score > best_score:
			best_score = score
			best_tile = tile_idx

	return best_tile


func choose_liquidation_action(
	player: Dictionary,
	sellable_tiles: Array[int],
	mortgageable_tiles: Array[int],
	tiles: Array[Dictionary],
	buildings: Dictionary[int, int],
	property_owners: Dictionary[int, int],
	teams_map: Dictionary = {}
) -> Dictionary:
	if int(player.get("money", 0)) >= 0:
		return {"action": "NONE", "tile_index": -1}

	var profile: String = str(player.get("bot_profile", PROFILE_CONSERVADOR))
	var player_id: int = int(player.get("id", -1))

	# 1) Primeiro tenta hipotecar propriedades livres de construção (protegendo monopólios se possível)
	if not mortgageable_tiles.is_empty():
		var chosen_m: int = -1
		var lowest_priority: int = 999999
		for tile_idx: int in mortgageable_tiles:
			if tile_idx < 0 or tile_idx >= tiles.size():
				continue
			var tile: Dictionary = tiles[tile_idx]
			var price: int = int(tile.get("price", 0))
			var in_monopoly: bool = _is_in_complete_monopoly(
				player_id, tile_idx, tiles, property_owners, teams_map
			)
			var priority: int = price + (1000 if in_monopoly else 0)
			if profile == PROFILE_ESPECULADOR and str(tile.get("type", "")) == "COMPANY":
				priority += 400
			if priority < lowest_priority:
				lowest_priority = priority
				chosen_m = tile_idx
		if chosen_m >= 0:
			return {"action": "MORTGAGE", "tile_index": chosen_m}

	# 2) Se não há o que hipotecar, vende construções equilibradamente
	if not sellable_tiles.is_empty():
		var chosen_s: int = -1
		var lowest_score: int = 999999
		for tile_idx: int in sellable_tiles:
			if tile_idx < 0 or tile_idx >= tiles.size():
				continue
			var house_cost: int = int(tiles[tile_idx].get("house_cost", 50))
			var lvl: int = buildings.get(tile_idx, 0)
			var score: int = house_cost * 10 - lvl
			if score < lowest_score:
				lowest_score = score
				chosen_s = tile_idx
		if chosen_s >= 0:
			return {"action": "SELL_BUILDING", "tile_index": chosen_s}

	return {"action": "NONE", "tile_index": -1}


func get_flavor_message(event_key: String, bot_name: String) -> String:
	# Frases neutras e variadas para jamais revelar o perfil interno do bot
	match event_key:
		"JAIL_CARD":
			return "%s apresentou o Salvo-Conduto e saiu livre do Xadrez." % bot_name
		"BAIL":
			return "%s pagou a fiança para voltar logo à estrada." % bot_name
		"BUY":
			return "%s decidiu investir e fechou negócio na escritura." % bot_name
		"DECLINE":
			return "%s avaliou a oferta e preferiu passar a compra." % bot_name
		"BUILD":
			return "%s aplicou recursos e ampliou suas construções." % bot_name
		"UNMORTGAGE":
			return "%s quitou a hipoteca para reativar a propriedade." % bot_name
		"LIQUIDATE":
			return "%s reorganizou o caixa para cobrir o saldo negativo." % bot_name
		"END_TURN":
			return "%s finalizou as jogadas e passou a vez." % bot_name
		_:
			return "%s seguiu na rodada." % bot_name


func choose_bot_trade_proposal(
	proposer: Dictionary,
	all_players: Array[Dictionary],
	board_state: Dictionary,
	round_number: int,
	market_push: bool
) -> Dictionary:
	var empty_result: Dictionary = {}
	if bool(proposer.get("bankrupt", false)) or not bool(proposer.get("is_bot", false)):
		return empty_result
	var proposer_money: int = int(proposer.get("money", 0))
	if proposer_money < 0:
		return empty_result

	var tiles_arr: Array[Dictionary] = _extract_tiles(board_state)
	if tiles_arr.is_empty():
		return empty_result
	var owners_map: Dictionary = board_state.get("property_owners", {})
	var buildings_map: Dictionary = board_state.get("property_buildings", {})
	var mortgaged_map: Dictionary = board_state.get("mortgaged_tiles", {})
	var teams_map: Dictionary = board_state.get("player_teams", {})

	var proposer_id: int = int(proposer.get("id", -1))
	var profile: String = str(proposer.get("bot_profile", PROFILE_CONSERVADOR))
	var proposer_props: Array[int] = _get_side_properties(
		proposer_id, owners_map, tiles_arr.size(), teams_map
	)

	# Lista de propriedades ofertáveis da equipe/jogador proposer (sem construções no grupo e sem quebrar monopólio próprio contra rivais)
	var offerable: Array[int] = []
	for tid: int in proposer_props:
		if _group_has_any_building(tid, tiles_arr, buildings_map):
			continue
		if _is_in_complete_monopoly(proposer_id, tid, tiles_arr, owners_map, teams_map):
			continue
		offerable.append(tid)

	var best_proposal: Dictionary = {}
	var best_score: float = -1.0

	var proposer_reserve: int = maxi(100, get_buy_reserve(profile) - (80 if market_push else 30))
	if profile == PROFILE_MONOPOLISTA or profile == PROFILE_AGRESSIVO:
		proposer_reserve = maxi(80, proposer_reserve - 40)

	for target_var: Variant in all_players:
		if not (target_var is Dictionary):
			continue
		var target: Dictionary = target_var
		var target_id: int = int(target.get("id", -1))
		if target_id == proposer_id or bool(target.get("bankrupt", false)):
			continue
		# Negociação automática ocorre apenas entre bots (nunca força troca em jogador humano)
		if not bool(target.get("is_bot", false)):
			continue

		var is_allied: bool = _is_same_side(proposer_id, target_id, teams_map)
		if is_allied:
			# Parceria de Galpão: consolida escrituras do mesmo grupo na mão de um único parceiro da equipe sem ping-pong
			for direct_var: Variant in proposer.get("properties", []):
				var ally_off_tile: int = int(direct_var)
				if ally_off_tile < 0 or ally_off_tile >= tiles_arr.size():
					continue
				if int(owners_map.get(ally_off_tile, -1)) != proposer_id:
					continue
				if _group_has_any_building(ally_off_tile, tiles_arr, buildings_map):
					continue
				var ally_off_data: Dictionary = tiles_arr[ally_off_tile]
				if str(ally_off_data.get("type", "")) != "PROPERTY":
					continue
				var ally_group: String = str(ally_off_data.get("group", ""))
				if ally_group == "":
					continue
				var self_direct_info: Dictionary = _count_direct_group_owned(
					proposer_id, ally_group, tiles_arr, owners_map
				)
				var ally_direct_info: Dictionary = _count_direct_group_owned(
					target_id, ally_group, tiles_arr, owners_map
				)
				var self_direct: int = int(self_direct_info.get("direct", 0))
				var ally_direct: int = int(ally_direct_info.get("direct", 0))
				if self_direct <= 0 or ally_direct <= 0:
					continue
				var should_consolidate_to_ally: bool = (
					(ally_direct > self_direct)
					or (ally_direct == self_direct and target_id < proposer_id)
				)
				if not should_consolidate_to_ally:
					continue
				var ally_vals: Dictionary = TradeAndAuctionHelper.calculate_trade_side_valuations(
					ally_off_tile, -1, 0, tiles_arr, mortgaged_map
				)
				var ally_parity: Dictionary = TradeAndAuctionHelper.evaluate_trade_parity(
					int(ally_vals.get("val_offer", 0)), int(ally_vals.get("val_request", 0)), true
				)
				if not bool(ally_parity.get("is_acceptable", false)):
					continue
				if _evaluate_bot_trade_offer_with_tiles(
					target,
					proposer,
					ally_off_tile,
					-1,
					0,
					tiles_arr,
					owners_map,
					buildings_map,
					mortgaged_map,
					teams_map,
					round_number,
					market_push,
					0
				):
					var team_score: float = 110.0 + float(ally_direct * 35)
					if team_score > best_score:
						best_score = team_score
						best_proposal = {
							"target_id": target_id,
							"offer_tile": ally_off_tile,
							"request_tile": -1,
							"cash_delta": 0,
							"completes_monopoly": false
						}
			continue

		if proposer_money < 120:
			continue

		var target_props: Array = target.get("properties", [])
		if target_props.is_empty():
			continue

		for req_var: Variant in target_props:
			var req_tile: int = int(req_var)
			if req_tile < 0 or req_tile >= tiles_arr.size():
				continue
			var req_data: Dictionary = tiles_arr[req_tile]
			if str(req_data.get("type", "")) != "PROPERTY":
				continue
			if _group_has_any_building(req_tile, tiles_arr, buildings_map):
				continue
			if _is_in_complete_monopoly(target_id, req_tile, tiles_arr, owners_map, teams_map):
				continue

			var req_group: String = str(req_data.get("group", ""))
			var g_stats: Dictionary = _get_group_ownership_stats(
				proposer_id, req_group, tiles_arr, owners_map, teams_map
			)
			var g_total: int = int(g_stats["total"])
			var g_self: int = int(g_stats["self"])
			if g_total <= 0 or g_self <= 0:
				continue

			var completes_proposer: bool = g_self == g_total - 1
			# Só busca peça fora de monopólio iminente em rodadas mais avançadas ou Feira de Negócios
			if not completes_proposer and not (market_push or round_number >= 4):
				continue

			var req_val_for_proposer: float = _estimate_tile_strategic_value(
				req_tile, proposer_id, tiles_arr, owners_map, mortgaged_map, true, teams_map
			)

			# Candidato A: Troca cruzada (escritura + ajuste justo em dinheiro)
			for off_tile: int in offerable:
				if off_tile == req_tile:
					continue
				var off_data: Dictionary = tiles_arr[off_tile]
				var off_group: String = str(off_data.get("group", ""))
				if off_group != "" and off_group == req_group:
					continue

				var off_val_for_proposer: float = _estimate_tile_strategic_value(
					off_tile, proposer_id, tiles_arr, owners_map, mortgaged_map, false, teams_map
				)
				var off_val_for_target: float = _estimate_tile_strategic_value(
					off_tile, target_id, tiles_arr, owners_map, mortgaged_map, true, teams_map
				)
				var req_val_for_target: float = _estimate_tile_strategic_value(
					req_tile, target_id, tiles_arr, owners_map, mortgaged_map, false, teams_map
				)

				# Complemento justo em dinheiro (múltiplo de P$ 10, com margem amigável para aceitação mútua)
				var raw_diff: float = req_val_for_target - off_val_for_target
				var fair_cash_f: float = raw_diff * 1.08 if raw_diff >= 0.0 else raw_diff * 0.82
				var cash_delta: int = roundi(fair_cash_f / 10.0) * 10
				if completes_proposer and cash_delta < 0 and fair_cash_f > -40.0:
					cash_delta = 0

				var max_pay: int = proposer_money - proposer_reserve
				var target_money: int = int(target.get("money", 0))
				var max_ask: int = maxi(0, target_money - 160)
				cash_delta = clampi(cash_delta, -max_ask, maxi(0, max_pay))

				if cash_delta > 0 and proposer_money - cash_delta < proposer_reserve:
					continue
				if cash_delta < 0 and target_money - absi(cash_delta) < 120:
					continue

				var cand_vals: Dictionary = TradeAndAuctionHelper.calculate_trade_side_valuations(
					off_tile, req_tile, cash_delta, tiles_arr, mortgaged_map
				)
				var cand_parity: Dictionary = TradeAndAuctionHelper.evaluate_trade_parity(
					int(cand_vals.get("val_offer", 0)), int(cand_vals.get("val_request", 0)), false
				)
				if (
					not bool(cand_parity.get("is_acceptable", false))
					or str(cand_parity.get("tier", "")) == "red"
				):
					continue

				# Checa se é vantajoso para o proposer
				var proposer_gain: float = (
					req_val_for_proposer - off_val_for_proposer - float(cash_delta)
				)
				if proposer_gain < 25.0:
					continue

				# Valida aceitação independente pelo bot alvo
				if _evaluate_bot_trade_offer_with_tiles(
					target,
					proposer,
					off_tile,
					req_tile,
					cash_delta,
					tiles_arr,
					owners_map,
					buildings_map,
					mortgaged_map,
					teams_map,
					round_number,
					market_push,
					0
				):
					var cash_efficiency_bonus: float = 95.0 if cash_delta <= 0 else 25.0
					var candidate_score: float = (
						proposer_gain
						+ cash_efficiency_bonus
						+ (240.0 if completes_proposer else 40.0)
					)
					if candidate_score > best_score:
						best_score = candidate_score
						best_proposal = {
							"target_id": target_id,
							"offer_tile": off_tile,
							"request_tile": req_tile,
							"cash_delta": cash_delta,
							"completes_monopoly": completes_proposer
						}

			# Candidato B: Compra direta em dinheiro com ágio justo (quando fecha monopólio e há folga de caixa)
			if completes_proposer and (market_push or round_number >= 2):
				var req_val_target: float = _estimate_tile_strategic_value(
					req_tile, target_id, tiles_arr, owners_map, mortgaged_map, false, teams_map
				)
				var premium_mult: float = 1.32 if market_push else 1.44
				var offer_cash: int = roundi((req_val_target * premium_mult) / 10.0) * 10
				var req_book_val: int = TradeAndAuctionHelper.calculate_property_valuation(
					req_tile, tiles_arr, mortgaged_map
				)
				if req_book_val > 0:
					offer_cash = mini(offer_cash, req_book_val * 2)
				offer_cash = maxi(60, offer_cash)
				var cash_vals: Dictionary = TradeAndAuctionHelper.calculate_trade_side_valuations(
					-1, req_tile, offer_cash, tiles_arr, mortgaged_map
				)
				var cash_parity: Dictionary = TradeAndAuctionHelper.evaluate_trade_parity(
					int(cash_vals.get("val_offer", 0)), int(cash_vals.get("val_request", 0)), false
				)
				if (
					not bool(cash_parity.get("is_acceptable", false))
					or str(cash_parity.get("tier", "")) == "red"
				):
					continue
				if proposer_money - offer_cash >= proposer_reserve:
					var proposer_cash_gain: float = req_val_for_proposer - float(offer_cash)
					if proposer_cash_gain >= 20.0:
						if _evaluate_bot_trade_offer_with_tiles(
							target,
							proposer,
							-1,
							req_tile,
							offer_cash,
							tiles_arr,
							owners_map,
							buildings_map,
							mortgaged_map,
							teams_map,
							round_number,
							market_push,
							0
						):
							var cash_score: float = proposer_cash_gain + 180.0
							if cash_score > best_score:
								best_score = cash_score
								best_proposal = {
									"target_id": target_id,
									"offer_tile": -1,
									"request_tile": req_tile,
									"cash_delta": offer_cash,
									"completes_monopoly": true
								}

	return best_proposal


func should_use_passe_porteira(player_data: Dictionary, rent_due: int) -> bool:
	if int(player_data.get("passes_porteira", 0)) <= 0 or rent_due <= 0:
		return false
	return (rent_due >= 100) or (rent_due > int(player_data.get("money", 0)))


func evaluate_bot_trade_offer(
	receiver: Dictionary,
	proposer: Dictionary,
	offer_tile: int,
	request_tile: int,
	cash_delta: int,
	board_state: Dictionary,
	round_number: int,
	market_push: bool,
	rent_waiver_rounds: int = 0
) -> bool:
	return evaluate_bot_multi_trade_offer(
		receiver,
		proposer,
		TradeAndAuctionHelper.normalize_tile_list(null, offer_tile),
		TradeAndAuctionHelper.normalize_tile_list(null, request_tile),
		cash_delta,
		board_state,
		round_number,
		market_push,
		rent_waiver_rounds
	)


func evaluate_bot_multi_trade_offer(
	receiver: Dictionary,
	proposer: Dictionary,
	offer_tiles: Array[int],
	request_tiles: Array[int],
	cash_delta: int,
	board_state: Dictionary,
	round_number: int,
	market_push: bool,
	rent_waiver_rounds: int = 0,
	offer_passes: int = 0,
	request_passes: int = 0
) -> bool:
	var tiles_arr: Array[Dictionary] = _extract_tiles(board_state)
	var owners_map: Dictionary = board_state.get("property_owners", {})
	var buildings_map: Dictionary = board_state.get("property_buildings", {})
	var mortgaged_map: Dictionary = board_state.get("mortgaged_tiles", {})
	var teams_map: Dictionary = board_state.get("player_teams", {})
	return _evaluate_bot_multi_trade_offer_with_tiles(
		receiver,
		proposer,
		offer_tiles,
		request_tiles,
		cash_delta,
		tiles_arr,
		owners_map,
		buildings_map,
		mortgaged_map,
		teams_map,
		round_number,
		market_push,
		rent_waiver_rounds,
		offer_passes,
		request_passes
	)


func _evaluate_bot_trade_offer_with_tiles(
	receiver: Dictionary,
	proposer: Dictionary,
	offer_tile: int,
	request_tile: int,
	cash_delta: int,
	tiles_arr: Array[Dictionary],
	owners_map: Dictionary,
	buildings_map: Dictionary,
	mortgaged_map: Dictionary,
	teams_map: Dictionary,
	round_number: int,
	market_push: bool,
	rent_waiver_rounds: int
) -> bool:
	return _evaluate_bot_multi_trade_offer_with_tiles(
		receiver,
		proposer,
		TradeAndAuctionHelper.normalize_tile_list(null, offer_tile),
		TradeAndAuctionHelper.normalize_tile_list(null, request_tile),
		cash_delta,
		tiles_arr,
		owners_map,
		buildings_map,
		mortgaged_map,
		teams_map,
		round_number,
		market_push,
		rent_waiver_rounds
	)


func _evaluate_bot_multi_trade_offer_with_tiles(
	receiver: Dictionary,
	proposer: Dictionary,
	offer_tiles: Array[int],
	request_tiles: Array[int],
	cash_delta: int,
	tiles_arr: Array[Dictionary],
	owners_map: Dictionary,
	buildings_map: Dictionary,
	mortgaged_map: Dictionary,
	teams_map: Dictionary,
	round_number: int,
	market_push: bool,
	rent_waiver_rounds: int,
	offer_passes: int = 0,
	request_passes: int = 0
) -> bool:
	if bool(receiver.get("bankrupt", false)) or bool(proposer.get("bankrupt", false)):
		return false
	if offer_passes < 0 or request_passes < 0:
		return false
	var safe_off_p: int = maxi(0, offer_passes)
	var safe_req_p: int = maxi(0, request_passes)
	if (
		int(proposer.get("passes_porteira", 0)) < safe_off_p
		or int(receiver.get("passes_porteira", 0)) < safe_req_p
	):
		return false
	var receiver_id: int = int(receiver.get("id", -1))
	var proposer_id: int = int(proposer.get("id", -1))
	if receiver_id < 0 or proposer_id < 0 or receiver_id == proposer_id:
		return false

	var norm_offer: Array[int] = TradeAndAuctionHelper.normalize_tile_list(offer_tiles)
	var norm_req: Array[int] = TradeAndAuctionHelper.normalize_tile_list(request_tiles)
	var is_allied: bool = _is_same_side(receiver_id, proposer_id, teams_map)
	var counterpart: Dictionary = TradeAndAuctionHelper.evaluate_multi_trade_counterpart(
		norm_offer, norm_req, cash_delta, is_allied, safe_off_p, safe_req_p
	)
	if not bool(counterpart.get("valid", false)):
		return false

	if is_allied:
		for off_tid: int in norm_offer:
			if (
				off_tid >= tiles_arr.size()
				or not _is_same_side(int(owners_map.get(off_tid, -1)), proposer_id, teams_map)
			):
				return false
			if int(owners_map.get(off_tid, -1)) == receiver_id:
				return false
			if _group_has_any_building(off_tid, tiles_arr, buildings_map):
				return false
		for req_tid: int in norm_req:
			if (
				req_tid >= tiles_arr.size()
				or not _is_same_side(int(owners_map.get(req_tid, -1)), receiver_id, teams_map)
			):
				return false
			if int(owners_map.get(req_tid, -1)) == proposer_id:
				return false
			if _group_has_any_building(req_tid, tiles_arr, buildings_map):
				return false

		var allied_vals: Dictionary = TradeAndAuctionHelper.calculate_multi_trade_side_valuations(
			norm_offer, norm_req, 0, tiles_arr, mortgaged_map, safe_off_p, safe_req_p
		)
		var allied_parity: Dictionary = TradeAndAuctionHelper.evaluate_trade_parity(
			int(allied_vals.get("val_offer", 0)), int(allied_vals.get("val_request", 0)), true
		)
		if not bool(allied_parity.get("is_acceptable", false)):
			return false

		if not bool(proposer.get("is_bot", false)):
			return true
		if safe_off_p > 0 and safe_req_p == 0 and norm_req.is_empty():
			return true
		if not norm_offer.is_empty() and norm_req.is_empty():
			return true
		if not norm_req.is_empty() and norm_offer.is_empty():
			for req_ally_t: int in norm_req:
				var req_ally_group: String = str(tiles_arr[req_ally_t].get("group", ""))
				if req_ally_group == "":
					continue
				var recv_direct_info: Dictionary = _count_direct_group_owned(
					receiver_id, req_ally_group, tiles_arr, owners_map
				)
				var recv_total: int = int(recv_direct_info.get("total", 0))
				var recv_direct: int = int(recv_direct_info.get("direct", 0))
				if recv_total > 0 and recv_direct >= recv_total:
					return false
			return true
		for off_ally_t: int in norm_offer:
			var off_g_ally: String = str(tiles_arr[off_ally_t].get("group", ""))
			if (
				int(
					_count_direct_group_owned(receiver_id, off_g_ally, tiles_arr, owners_map).get(
						"direct", 0
					)
				)
				> 0
			):
				return true
		for req_ally_t2: int in norm_req:
			var req_g_ally: String = str(tiles_arr[req_ally_t2].get("group", ""))
			if (
				int(
					_count_direct_group_owned(proposer_id, req_g_ally, tiles_arr, owners_map).get(
						"direct", 0
					)
				)
				> 0
			):
				return true
		return false

	for req_tid: int in norm_req:
		if (
			req_tid >= tiles_arr.size()
			or not _is_same_side(int(owners_map.get(req_tid, -1)), receiver_id, teams_map)
		):
			return false
		if _group_has_any_building(req_tid, tiles_arr, buildings_map):
			return false
		# Nunca entrega terreno de um monopólio que o destinatário já completou
		if _is_in_complete_monopoly(receiver_id, req_tid, tiles_arr, owners_map, teams_map):
			return false

	for off_tid: int in norm_offer:
		if (
			off_tid >= tiles_arr.size()
			or not _is_same_side(int(owners_map.get(off_tid, -1)), proposer_id, teams_map)
		):
			return false
		if _group_has_any_building(off_tid, tiles_arr, buildings_map):
			return false

	var receiver_money: int = int(receiver.get("money", 0))
	var proposer_money: int = int(proposer.get("money", 0))
	if cash_delta > 0 and proposer_money < cash_delta:
		return false
	if cash_delta < 0 and receiver_money < absi(cash_delta):
		return false

	var rival_vals: Dictionary = TradeAndAuctionHelper.calculate_multi_trade_side_valuations(
		norm_offer, norm_req, cash_delta, tiles_arr, mortgaged_map, safe_off_p, safe_req_p
	)
	var rival_parity: Dictionary = TradeAndAuctionHelper.evaluate_trade_parity(
		int(rival_vals.get("val_offer", 0)), int(rival_vals.get("val_request", 0)), false
	)
	if (
		not bool(rival_parity.get("is_acceptable", false))
		or str(rival_parity.get("tier", "")) == "red"
	):
		return false

	var receiver_money_after: int = receiver_money + cash_delta
	if cash_delta <= 0 and receiver_money_after < 100:
		return false

	var profile: String = str(receiver.get("bot_profile", PROFILE_CONSERVADOR))
	var received_val: float = (
		float(cash_delta) + float(safe_off_p * TradeAndAuctionHelper.PASSE_PORTEIRA_VALUATION)
	)
	var receiver_completes_monopoly: bool = false
	var offered_group_counts: Dictionary[String, int] = {}
	for off_tid: int in norm_offer:
		received_val += _estimate_tile_strategic_value(
			off_tid, receiver_id, tiles_arr, owners_map, mortgaged_map, true, teams_map
		)
		var off_data: Dictionary = tiles_arr[off_tid]
		if str(off_data.get("type", "")) == "PROPERTY":
			var off_g: String = str(off_data.get("group", ""))
			if off_g != "":
				offered_group_counts[off_g] = int(offered_group_counts.get(off_g, 0)) + 1
	for off_g_key: String in offered_group_counts.keys():
		var off_stats: Dictionary = _get_group_ownership_stats(
			receiver_id, off_g_key, tiles_arr, owners_map, teams_map
		)
		if (
			int(off_stats["total"]) > 0
			and (
				int(off_stats["self"]) + int(offered_group_counts[off_g_key])
				>= int(off_stats["total"])
			)
		):
			receiver_completes_monopoly = true
			break

	var given_val: float = float(safe_req_p * TradeAndAuctionHelper.PASSE_PORTEIRA_VALUATION)
	var requested_group_counts: Dictionary[String, int] = {}
	for req_tid: int in norm_req:
		given_val += _estimate_tile_strategic_value(
			req_tid, receiver_id, tiles_arr, owners_map, mortgaged_map, false, teams_map
		)
		var req_data: Dictionary = tiles_arr[req_tid]
		if str(req_data.get("type", "")) == "PROPERTY":
			var req_g: String = str(req_data.get("group", ""))
			if req_g != "":
				requested_group_counts[req_g] = int(requested_group_counts.get(req_g, 0)) + 1

	# Caso especial: humano está vendendo lote(s)/Passe(s) para o Bot por dinheiro (norm_req e safe_req_p vazios, cash_delta < 0)
	if (
		norm_req.is_empty()
		and safe_req_p == 0
		and (not norm_offer.is_empty() or safe_off_p > 0)
		and cash_delta < 0
	):
		var buy_reserve: int = get_buy_reserve(profile)
		if receiver_money_after < buy_reserve and not receiver_completes_monopoly:
			return false
		var purchase_cost: float = float(absi(cash_delta))
		var offer_strategic: float = float(
			safe_off_p * TradeAndAuctionHelper.PASSE_PORTEIRA_VALUATION
		)
		for off_tid: int in norm_offer:
			offer_strategic += _estimate_tile_strategic_value(
				off_tid, receiver_id, tiles_arr, owners_map, mortgaged_map, true, teams_map
			)
		var max_pay_ratio: float = 1.15 if receiver_completes_monopoly else 0.98
		return offer_strategic * max_pay_ratio >= purchase_cost

	# Penalidade se a entrega completa o monopólio do proposer (amenizada se receiver também completa monopólio ou precisa de caixa)
	var gives_proposer_monopoly: bool = false
	for req_g_key: String in requested_group_counts.keys():
		var p_stats: Dictionary = _get_group_ownership_stats(
			proposer_id, req_g_key, tiles_arr, owners_map, teams_map
		)
		if (
			int(p_stats["total"]) > 0
			and (
				int(p_stats["self"]) + int(requested_group_counts[req_g_key])
				>= int(p_stats["total"])
			)
		):
			gives_proposer_monopoly = true
			break

	if gives_proposer_monopoly and not receiver_completes_monopoly:
		var mono_tax: float = 0.24
		if profile == PROFILE_CONSERVADOR:
			mono_tax = 0.34
		elif profile == PROFILE_AGRESSIVO or profile == PROFILE_ESPECULADOR:
			mono_tax = 0.16
		elif profile == PROFILE_IMOBILIARIO:
			mono_tax = 0.20
		if market_push:
			mono_tax *= 0.65
		elif round_number >= 5:
			mono_tax *= 0.78
		given_val *= (1.0 + mono_tax)

	# Se o destinatário está com caixa apertado (< P$ 450), valoriza liquidez em dinheiro vivo
	if cash_delta > 0 and receiver_money < 450:
		received_val += float(cash_delta) * 0.22

	if rent_waiver_rounds > 0:
		var proposer_owned: int = 0
		var receiver_owned: int = 0
		for owner_val: Variant in owners_map.values():
			var opid: int = int(owner_val)
			if _is_same_side(opid, proposer_id, teams_map):
				proposer_owned += 1
			elif _is_same_side(opid, receiver_id, teams_map):
				receiver_owned += 1
		var pact_bonus: float = 45.0 if receiver_owned <= proposer_owned + 1 else 15.0
		received_val += pact_bonus

	var required_margin: float = 1.05
	match profile:
		PROFILE_CONSERVADOR:
			required_margin = 1.14
		PROFILE_MONOPOLISTA:
			required_margin = 0.94 if receiver_completes_monopoly else 1.10
		PROFILE_AGRESSIVO:
			required_margin = 0.98
		PROFILE_IMOBILIARIO:
			required_margin = 0.96 if receiver_completes_monopoly else 1.06
		PROFILE_ESPECULADOR:
			required_margin = 1.02

	if market_push:
		required_margin = maxf(0.92, required_margin - 0.08)

	return received_val >= given_val * required_margin


func _get_side_key(player_id: int, teams_map: Dictionary) -> int:
	if not teams_map.is_empty():
		var tid: int = int(teams_map.get(player_id, -1))
		if tid >= 0:
			return 1000 + tid
	return player_id


func _get_side_properties(
	player_id: int, owners_map: Dictionary, tiles_count: int, teams_map: Dictionary
) -> Array[int]:
	var props: Array[int] = []
	for tid: int in range(tiles_count):
		if owners_map.has(tid) and _is_same_side(int(owners_map[tid]), player_id, teams_map):
			props.append(tid)
	return props


func _is_same_side(pid_a: int, pid_b: int, teams_map: Dictionary) -> bool:
	if pid_a < 0 or pid_b < 0:
		return false
	if pid_a == pid_b:
		return true
	if teams_map.is_empty():
		return false
	var ta: int = int(teams_map.get(pid_a, -1))
	var tb: int = int(teams_map.get(pid_b, -1))
	return ta >= 0 and ta == tb


func _estimate_tile_strategic_value(
	tile_idx: int,
	viewer_id: int,
	tiles: Array[Dictionary],
	owners_map: Dictionary,
	mortgaged_map: Dictionary,
	is_acquiring: bool,
	teams_map: Dictionary = {}
) -> float:
	if tile_idx < 0 or tile_idx >= tiles.size():
		return 0.0
	var tile: Dictionary = tiles[tile_idx]
	var base_price: float = float(int(tile.get("price", 100)))
	var is_mort: bool = bool(mortgaged_map.get(tile_idx, false))
	var val: float = base_price * (0.62 if is_mort else 1.0)

	var t_type: String = str(tile.get("type", ""))
	if t_type != "PROPERTY":
		return val * 0.95

	var g_name: String = str(tile.get("group", ""))
	var stats: Dictionary = _get_group_ownership_stats(
		viewer_id, g_name, tiles, owners_map, teams_map
	)
	var total: int = int(stats["total"])
	var owned_self: int = int(stats["self"])
	if total <= 0:
		return val

	if is_acquiring:
		if owned_self == total - 1:
			# Fechar monopólio tem altíssimo valor estratégico
			val *= 1.85
		elif owned_self > 0:
			val *= 1.28
	else:
		if owned_self >= total:
			val *= 2.40
		elif owned_self >= 2:
			val *= 1.22
		else:
			# Peça solta em grupo fragmentado vale menos para manter parada
			val *= 0.94

	return val


func _get_group_ownership_stats(
	player_id: int,
	group_name: String,
	tiles: Array[Dictionary],
	owners_map: Dictionary,
	teams_map: Dictionary = {}
) -> Dictionary:
	var total: int = 0
	var self_count: int = 0
	if group_name == "":
		return {"total": 0, "self": 0}
	for i: int in range(tiles.size()):
		var t: Dictionary = tiles[i]
		if str(t.get("type", "")) == "PROPERTY" and str(t.get("group", "")) == group_name:
			total += 1
			if owners_map.has(i) and _is_same_side(int(owners_map[i]), player_id, teams_map):
				self_count += 1
	return {"total": total, "self": self_count}


func _count_direct_group_owned(
	player_id: int, group_name: String, tiles: Array[Dictionary], owners_map: Dictionary
) -> Dictionary:
	var total: int = 0
	var direct: int = 0
	if group_name == "":
		return {"total": 0, "direct": 0}
	for i: int in range(tiles.size()):
		var t: Dictionary = tiles[i]
		if str(t.get("type", "")) == "PROPERTY" and str(t.get("group", "")) == group_name:
			total += 1
			if int(owners_map.get(i, -1)) == player_id:
				direct += 1
	return {"total": total, "direct": direct}


func _group_has_any_building(
	tile_idx: int, tiles: Array[Dictionary], buildings_map: Dictionary
) -> bool:
	if tile_idx < 0 or tile_idx >= tiles.size():
		return false
	if int(buildings_map.get(tile_idx, 0)) > 0:
		return true
	var g_name: String = str(tiles[tile_idx].get("group", ""))
	if g_name == "":
		return false
	for i: int in range(tiles.size()):
		var t: Dictionary = tiles[i]
		if str(t.get("type", "")) == "PROPERTY" and str(t.get("group", "")) == g_name:
			if int(buildings_map.get(i, 0)) > 0:
				return true
	return false


func _is_in_complete_monopoly(
	player_id: int,
	tile_idx: int,
	tiles: Array[Dictionary],
	owners_map: Dictionary,
	teams_map: Dictionary = {}
) -> bool:
	if tile_idx < 0 or tile_idx >= tiles.size():
		return false
	var tile: Dictionary = tiles[tile_idx]
	if str(tile.get("type", "")) != "PROPERTY":
		return false
	var group_name: String = str(tile.get("group", ""))
	if group_name == "":
		return false
	var count: int = 0
	for i: int in range(tiles.size()):
		var t: Dictionary = tiles[i]
		if str(t.get("type", "")) == "PROPERTY" and str(t.get("group", "")) == group_name:
			count += 1
			if not _is_same_side(int(owners_map.get(i, -1)), player_id, teams_map):
				return false
	return count > 0


func choose_auction_bid(
	bot: Dictionary,
	tile: Dictionary,
	tile_index: int,
	current_bid: int,
	min_next_bid: int,
	board_state: Dictionary
) -> int:
	if bool(bot.get("bankrupt", false)):
		return 0
	var money: int = int(bot.get("money", 0))
	if money < min_next_bid:
		return 0

	var bot_id: int = int(bot.get("id", -1))
	var profile: String = str(bot.get("bot_profile", PROFILE_CONSERVADOR))
	var tiles_arr: Array[Dictionary] = _extract_tiles(board_state)
	var owners_map: Dictionary = board_state.get("property_owners", {})
	var mortgaged_map: Dictionary = board_state.get("mortgaged_tiles", {})
	var teams_map: Dictionary = board_state.get("player_teams", {})

	var base_price: int = int(tile.get("price", 100))
	var strategic_val: float = _estimate_tile_strategic_value(
		tile_index, bot_id, tiles_arr, owners_map, mortgaged_map, true, teams_map
	)
	if strategic_val <= 0.0:
		strategic_val = float(base_price)

	var mult: float = 1.05
	match profile:
		PROFILE_AGRESSIVO:
			mult = 1.24
		PROFILE_CONSERVADOR:
			mult = 0.88
		PROFILE_MONOPOLISTA:
			mult = 1.28
		PROFILE_IMOBILIARIO:
			mult = 1.12
		PROFILE_ESPECULADOR:
			mult = 1.15

	var reserve: int = maxi(80, floori(float(get_buy_reserve(profile)) * 0.7))
	var max_by_cash: int = maxi(0, money - reserve)
	var max_willing: int = mini(max_by_cash, roundi((strategic_val * mult) / 10.0) * 10)
	var ping_sig: Dictionary = _get_team_ping_signal(bot_id, tile_index, board_state)
	var tile_ping: String = str(ping_sig.get("tile_ping", ""))
	var team_save: bool = bool(ping_sig.get("team_save", false))
	if tile_ping == "buy" or tile_ping == "block" or tile_ping == "focus":
		max_willing = mini(money, roundi((float(max_willing) * 1.2) / 10.0) * 10)
	elif team_save:
		max_willing = roundi((float(max_willing) * 0.8) / 10.0) * 10
	if min_next_bid > max_willing:
		return 0

	# Incrementos rápidos do leilão (+20 / +50 / +100): agressivos sobem mais forte quando há folga de valuation.
	if current_bid <= 0:
		return mini(money, min_next_bid)
	var headroom: int = max_willing - current_bid
	var step: int = 20
	if (profile == PROFILE_AGRESSIVO or profile == PROFILE_MONOPOLISTA) and headroom >= 200:
		step = 100
	elif (
		(
			profile == PROFILE_AGRESSIVO
			or profile == PROFILE_MONOPOLISTA
			or profile == PROFILE_ESPECULADOR
		)
		and headroom >= 100
	):
		step = 50
	var target: int = current_bid + step
	if target > max_willing:
		target = min_next_bid
	return mini(money, maxi(min_next_bid, target))


# Micro-pausa humanizada de avaliação (0.6s a 1.2s) antes de cobrir ou desistir em leilão.
func get_auction_think_delay() -> float:
	return randf_range(0.6, 1.2)


func _get_team_ping_signal(player_id: int, tile_index: int, board_state: Dictionary) -> Dictionary:
	var result: Dictionary = {"tile_ping": "", "team_save": false}
	if player_id < 0:
		return result
	var raw_teams: Variant = board_state.get("player_teams", {})
	if not (raw_teams is Dictionary):
		return result
	var teams_map: Dictionary = raw_teams as Dictionary
	var team_id: int = -1
	if teams_map.is_typed_key():
		var teams_key_type: int = teams_map.get_typed_key_builtin()
		if teams_key_type == TYPE_INT:
			team_id = int(teams_map.get(player_id, -1))
		elif teams_key_type == TYPE_STRING:
			team_id = int(teams_map.get(str(player_id), -1))
	elif teams_map.has(player_id):
		team_id = int(teams_map[player_id])
	elif teams_map.has(str(player_id)):
		team_id = int(teams_map[str(player_id)])
	if team_id < 0:
		return result
	var raw_pings: Variant = board_state.get("team_tactical_pings", {})
	if not (raw_pings is Dictionary):
		return result
	var pings_map: Dictionary = raw_pings as Dictionary
	var raw_team_list: Variant = []
	if pings_map.is_typed_key():
		var pings_key_type: int = pings_map.get_typed_key_builtin()
		if pings_key_type == TYPE_INT:
			raw_team_list = pings_map.get(team_id, [])
		elif pings_key_type == TYPE_STRING:
			raw_team_list = pings_map.get(str(team_id), [])
	elif pings_map.has(team_id):
		raw_team_list = pings_map[team_id]
	elif pings_map.has(str(team_id)):
		raw_team_list = pings_map[str(team_id)]
		return result
	var team_list: Array = raw_team_list as Array
	var tile_ping: String = ""
	var team_save: bool = false
	for item: Variant in team_list:
		if not (item is Dictionary):
			continue
		var entry: Dictionary = item as Dictionary
		var p_type: String = str(entry.get("ping_type", "")).strip_edges().to_lower()
		if p_type == "save":
			team_save = true
		if int(entry.get("tile_idx", -1)) == tile_index and p_type != "":
			tile_ping = p_type
	result["tile_ping"] = tile_ping
	result["team_save"] = team_save
	return result


func _extract_tiles(board_state: Dictionary) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var raw: Variant = board_state.get("tiles", [])
	if raw is Array:
		for item: Variant in raw:
			if item is Dictionary:
				result.append(item)
	return result
