class_name DeedDetailModalController
extends RefCounted

const PlatformProfileAdapter = preload("res://ui/shared/PlatformProfileAdapter.gd")
const UIStyleTokens = preload("res://ui/shared/UIStyleTokens.gd")

const DESKTOP_PANEL_WIDTH: float = 480.0
const MOBILE_SHEET_HEIGHT: float = 520.0
const MOBILE_ACTION_MIN_H: float = 72.0
const MOBILE_TIER_BTN_SIZE: Vector2 = Vector2(72.0, 64.0)

var selected_tile_idx: int = -1
var selected_tier: int = 0
var is_open: bool = false


func is_mobile_layout(tree: SceneTree) -> bool:
	return PlatformProfileAdapter.resolve_is_mobile(tree)


func compute_modal_rect(vp_size: Vector2, tree: SceneTree) -> Rect2:
	if is_mobile_layout(tree):
		var sheet_h: float = minf(MOBILE_SHEET_HEIGHT, vp_size.y * 0.78)
		return Rect2(0.0, vp_size.y - sheet_h, vp_size.x, sheet_h)
	var panel_w: float = minf(DESKTOP_PANEL_WIDTH, vp_size.x * 0.42)
	var panel_h: float = minf(680.0, vp_size.y - 48.0)
	return Rect2(
		vp_size.x - panel_w - 20.0,
		(vp_size.y - panel_h) * 0.5,
		panel_w,
		panel_h,
	)


func get_action_button_min_height(tree: SceneTree) -> float:
	if is_mobile_layout(tree):
		return MOBILE_ACTION_MIN_H
	return 42.0


func get_tier_button_size(tree: SceneTree) -> Vector2:
	if is_mobile_layout(tree):
		return MOBILE_TIER_BTN_SIZE
	return Vector2(64.0, 44.0)


func format_action_label(base_label: String, desktop_shortcut: String, tree: SceneTree) -> String:
	if is_mobile_layout(tree) or desktop_shortcut == "":
		return base_label
	return "%s [%s]" % [base_label, desktop_shortcut]


func build_triple_mortgage_state(is_mortgaged: bool, unmortgage_cost: int) -> Dictionary:
	return {
		"is_mortgaged": is_mortgaged,
		"art_alpha": 0.45 if is_mortgaged else 1.0,
		"show_hatch_banner": is_mortgaged,
		"banner_text": "HIPOTECADA • SEM ALUGUEL" if is_mortgaged else "",
		"primary_action_label": "Desipotecar (P$ %d)" % unmortgage_cost if is_mortgaged else "",
	}


func select_simulation_tier(simulation_levels: Array[Dictionary], tier_index: int) -> Dictionary:
	selected_tier = clampi(tier_index, 0, maxi(0, simulation_levels.size() - 1))
	if simulation_levels.is_empty():
		return {}
	return simulation_levels[selected_tier]


func open_deed(tile_idx: int, current_level: int = 0) -> void:
	selected_tile_idx = tile_idx
	selected_tier = clampi(current_level, 0, 5)
	is_open = true


func close_deed() -> void:
	is_open = false
