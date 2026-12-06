class_name TurnFlowService
extends RefCounted

const MAX_CONSECUTIVE_DOUBLES: int = 3
const JAIL_BAIL_COST: int = 50


func evaluate_dice_roll(d1: int, d2: int, prev_doubles: int) -> Dictionary:
	var is_double: bool = d1 == d2
	var next_doubles: int = (prev_doubles + 1) if is_double else 0
	var send_to_jail: bool = is_double and next_doubles >= MAX_CONSECUTIVE_DOUBLES
	return {
		"d1": d1,
		"d2": d2,
		"sum": d1 + d2,
		"is_double": is_double,
		"doubles_count": 0 if send_to_jail else next_doubles,
		"send_to_jail": send_to_jail,
	}


func compute_next_position(current_pos: int, steps: int, board_size: int = 40) -> Dictionary:
	if board_size <= 0:
		return {
			"new_position": 0,
			"passed_go": false,
		}
	var raw_pos: int = current_pos + steps
	var passed_go: bool = steps > 0 and raw_pos >= board_size
	var wrapped_pos: int = posmod(raw_pos, board_size)
	return {
		"new_position": wrapped_pos,
		"passed_go": passed_go,
	}


func can_pay_jail_bail(
	player_cash: int,
	in_jail: bool,
	turn_state: int,
	waiting_roll_state: int,
	management_state: int = -1,
	jail_turns: int = 1,
	bail_cost: int = JAIL_BAIL_COST
) -> bool:
	if not in_jail:
		return false
	if (
		turn_state != waiting_roll_state
		and (management_state < 0 or turn_state != management_state)
	):
		return false
	if jail_turns < 1:
		return false
	return player_cash >= bail_cost


func find_next_alive_player_index(players: Array[Dictionary], current_idx: int) -> int:
	var count: int = players.size()
	if count <= 0:
		return 0
	for offset: int in range(1, count + 1):
		var candidate: int = posmod(current_idx + offset, count)
		if not bool(players[candidate].get("bankrupt", false)):
			return candidate
	return current_idx
