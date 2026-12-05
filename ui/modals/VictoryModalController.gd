class_name VictoryModalController
extends RefCounted

const PlatformProfileAdapter = preload("res://ui/shared/PlatformProfileAdapter.gd")

const DESKTOP_MODAL_SIZE: Vector2 = Vector2(1380.0, 820.0)
const MOBILE_ACTION_MIN_H: float = 72.0
const SHARE_IMAGE_PATH: String = "user://share_match.png"

var is_open: bool = false
var last_victory_info: Dictionary = {}


func is_mobile_layout(tree: SceneTree) -> bool:
	return PlatformProfileAdapter.resolve_is_mobile(tree)


func compute_modal_rect(vp_size: Vector2, tree: SceneTree) -> Rect2:
	if is_mobile_layout(tree):
		return Rect2(8.0, 8.0, vp_size.x - 16.0, vp_size.y - 16.0)
	var w: float = minf(DESKTOP_MODAL_SIZE.x, vp_size.x - 40.0)
	var h: float = minf(DESKTOP_MODAL_SIZE.y, vp_size.y - 40.0)
	return Rect2((vp_size.x - w) * 0.5, (vp_size.y - h) * 0.5, w, h)


func get_action_button_min_height(tree: SceneTree) -> float:
	if is_mobile_layout(tree):
		return MOBILE_ACTION_MIN_H
	return 44.0


func format_action_label(base_label: String, desktop_shortcut: String, tree: SceneTree) -> String:
	if is_mobile_layout(tree) or desktop_shortcut == "":
		return base_label
	return "%s [%s]" % [base_label, desktop_shortcut]


func mask_bot_display_name(raw_name: String, is_bot: bool) -> String:
	if is_bot and not raw_name.begins_with("[BOT]"):
		return "[BOT] " + raw_name
	return raw_name


func open_victory(victory_info: Dictionary) -> void:
	last_victory_info = victory_info.duplicate(true)
	is_open = true


func close_victory() -> void:
	is_open = false


func get_share_output_path() -> String:
	return SHARE_IMAGE_PATH
