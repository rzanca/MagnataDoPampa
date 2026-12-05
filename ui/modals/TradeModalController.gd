class_name TradeModalController
extends RefCounted

const PlatformProfileAdapter = preload("res://ui/shared/PlatformProfileAdapter.gd")
const TradeAndAuctionHelper = preload("res://ui/shared/TradeAndAuctionHelper.gd")

const DESKTOP_MODAL_SIZE: Vector2 = Vector2(920.0, 620.0)
const MOBILE_ACTION_MIN_H: float = 72.0

var is_open: bool = false
var target_player_id: int = -1
var offer_tiles: Array[int] = []
var request_tiles: Array[int] = []
var cash_delta: int = 0
var offer_passes: int = 0
var request_passes: int = 0


func is_mobile_layout(tree: SceneTree) -> bool:
	return PlatformProfileAdapter.resolve_is_mobile(tree)


func compute_modal_rect(vp_size: Vector2, tree: SceneTree) -> Rect2:
	if is_mobile_layout(tree):
		var sheet_h: float = vp_size.y * 0.82
		return Rect2(0.0, vp_size.y - sheet_h, vp_size.x, sheet_h)
	var w: float = minf(DESKTOP_MODAL_SIZE.x, vp_size.x - 40.0)
	var h: float = minf(DESKTOP_MODAL_SIZE.y, vp_size.y - 40.0)
	return Rect2((vp_size.x - w) * 0.5, (vp_size.y - h) * 0.5, w, h)


func get_action_button_min_height(tree: SceneTree) -> float:
	if is_mobile_layout(tree):
		return MOBILE_ACTION_MIN_H
	return 44.0


func reset_selection(new_target_id: int = -1) -> void:
	target_player_id = new_target_id
	offer_tiles.clear()
	request_tiles.clear()
	cash_delta = 0
	offer_passes = 0
	request_passes = 0


func toggle_offer_tile(tile_idx: int) -> void:
	if tile_idx in offer_tiles:
		offer_tiles.erase(tile_idx)
	else:
		offer_tiles.append(tile_idx)


func toggle_request_tile(tile_idx: int) -> void:
	if tile_idx in request_tiles:
		request_tiles.erase(tile_idx)
	else:
		request_tiles.append(tile_idx)


func set_offer_passes(count: int, max_passes: int) -> int:
	offer_passes = clampi(count, 0, maxi(0, max_passes))
	if offer_passes > 0:
		request_passes = 0
	return offer_passes


func set_request_passes(count: int, max_passes: int) -> int:
	request_passes = clampi(count, 0, maxi(0, max_passes))
	if request_passes > 0:
		offer_passes = 0
	return request_passes


func compute_balance_summary(
	tiles: Array[Dictionary], mortgaged_map: Dictionary = {}
) -> Dictionary:
	return (
		TradeAndAuctionHelper
		. calculate_multi_trade_side_valuations(
			offer_tiles,
			request_tiles,
			cash_delta,
			tiles,
			mortgaged_map,
			offer_passes,
			request_passes,
		)
	)
