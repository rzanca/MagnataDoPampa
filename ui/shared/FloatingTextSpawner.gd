extends Control

const UIStyleTokens = preload("res://ui/shared/UIStyleTokens.gd")

const GAIN_COLOR: Color = Color(UIStyleTokens.DS_PRIMARY) # #D4A017 Ouro Campeiro
const LOSS_COLOR: Color = Color(UIStyleTokens.DS_SECONDARY) # #8A1C14 Vermelho Lenço Farroupilha
const OUTLINE_COLOR: Color = Color(0.04, 0.05, 0.04, 0.96)
const SHADOW_COLOR: Color = Color(0.0, 0.0, 0.0, 0.85)

const TOAST_TOTAL_DURATION: float = 2.5
const TOAST_FADE_IN: float = 0.18
const TOAST_FADE_OUT: float = 0.28
const TOAST_HOLD: float = TOAST_TOTAL_DURATION - TOAST_FADE_IN - TOAST_FADE_OUT
const MAX_ACTIVE_TOASTS: int = 2

const FLOAT_RISE_PX: float = 60.0
const FLOAT_DURATION: float = 1.2

const DESKTOP_TOAST_MAX_W: float = 480.0
const DESKTOP_TOAST_FONT_SIZE: int = 16
const DESKTOP_TOAST_TOP_Y: float = 18.0

const ANDROID_TOAST_TOP_Y: float = 70.0
const ANDROID_TOAST_WIDTH_RATIO: float = 0.90
const ANDROID_TOAST_FONT_SIZE: int = 14

var _is_mobile: bool = false
var _toasts_enabled: bool = true
var _bold_font: SystemFont = null
var _board_view: Node = null
var _fallback_rect: Rect2 = Rect2()
var _last_balances: Dictionary[int, int] = {}
var _toast_container: VBoxContainer = null
var _last_stagger_frame: int = -1
var _spawn_stagger_count: int = 0

func _ready() -> void:
	name = "FloatingTextSpawner"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	z_index = 50
	_ensure_toast_container()
	resized.connect(_layout_toast_container)
	call_deferred("_layout_toast_container")

func setup(is_mobile: bool, bold_font: SystemFont = null) -> void:
	_is_mobile = is_mobile
	_bold_font = bold_font if bold_font != null else UIStyleTokens.create_bold_font()
	_layout_toast_container()

func set_mobile_mode(is_mobile: bool) -> void:
	_is_mobile = is_mobile
	_layout_toast_container()

func set_toasts_enabled(enabled: bool) -> void:
	_toasts_enabled = enabled
	if not enabled and _toast_container != null:
		for child: Node in _toast_container.get_children():
			child.queue_free()

func set_board_view(board_view: Node) -> void:
	_board_view = board_view

func set_fallback_rect(rect: Rect2) -> void:
	_fallback_rect = rect

func reset_tracking() -> void:
	_last_balances.clear()
	_spawn_stagger_count = 0
	if _toast_container != null:
		for child: Node in _toast_container.get_children():
			child.queue_free()

func bind_core_manager(core_manager: Node) -> void:
	if core_manager == null:
		return
	if core_manager.has_signal("player_balance_changed"):
		var bal_cb: Callable = Callable(self, "_on_player_balance_changed")
		if not core_manager.is_connected("player_balance_changed", bal_cb):
			core_manager.connect("player_balance_changed", bal_cb)

func sync_players_balances(players: Array[Dictionary]) -> void:
	for p: Dictionary in players:
		var pid: int = int(p.get("id", -1))
		if pid < 0:
			continue
		var new_balance: int = int(p.get("money", 0))
		if _last_balances.has(pid):
			var delta: int = new_balance - _last_balances[pid]
			if delta != 0:
				_on_player_balance_changed(pid, new_balance, delta)
		else:
			_last_balances[pid] = new_balance

func _on_match_event_logged(event_text: String) -> void:
	if not _toasts_enabled or not is_inside_tree():
		return
	var trimmed: String = event_text.strip_edges()
	if trimmed.is_empty():
		return
	if not is_visible_in_tree():
		return
	spawn_toast(trimmed)

func _on_player_balance_changed(player_id: int, new_balance: int, delta: int) -> void:
	_last_balances[player_id] = new_balance
	if delta == 0 or not is_inside_tree() or not is_visible_in_tree():
		return
	var screen_pos: Vector2 = _resolve_player_screen_pos(player_id)
	spawn_floating_number(delta, screen_pos)

func spawn_toast(event_text: String, tone: String = "default") -> PanelContainer:
	if not is_inside_tree():
		return null
	_ensure_toast_container()
	_layout_toast_container()

	while _toast_container.get_child_count() >= MAX_ACTIVE_TOASTS:
		var oldest: Node = _toast_container.get_child(0)
		_toast_container.remove_child(oldest)
		oldest.queue_free()

	var toast_panel: PanelContainer = PanelContainer.new()
	toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast_panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER

	var border_hex: String = UIStyleTokens.DS_PRIMARY
	var bg_col: Color = Color(0.06, 0.12, 0.09, 0.94)
	match tone:
		"negative":
			border_hex = "#FF6B6B"
			bg_col = Color(0.20, 0.08, 0.09, 0.94)
		"chance":
			border_hex = "#F5CA5C"
			bg_col = Color(0.16, 0.14, 0.06, 0.94)
		"build":
			border_hex = "#FFD166"
			bg_col = Color(0.08, 0.18, 0.13, 0.94)
		"turn":
			border_hex = "#4EA8DE"
			bg_col = Color(0.07, 0.13, 0.19, 0.93)
		"warning":
			border_hex = "#F57F17"
			bg_col = Color(0.18, 0.12, 0.06, 0.94)
		_:
			border_hex = UIStyleTokens.DS_PRIMARY
			bg_col = Color(0.06, 0.12, 0.09, 0.94)

	var style: StyleBoxFlat = UIStyleTokens.make_panel_style(
		UIStyleTokens.BG_CARD_DARK,
		border_hex,
		UIStyleTokens.ds_radius(10),
		1
	)
	style.bg_color = bg_col
	style.content_margin_left = 14.0
	style.content_margin_right = 14.0
	style.content_margin_top = 8.0
	style.content_margin_bottom = 8.0
	style.shadow_size = 8
	style.shadow_color = Color(0.0, 0.0, 0.0, 0.45)
	toast_panel.add_theme_stylebox_override("panel", style)

	var max_w: float = _get_toast_max_width()
	toast_panel.custom_minimum_size = Vector2(minf(260.0, max_w), 0.0)

	var lbl: Label = Label.new()
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.text = event_text
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.max_lines_visible = 2
	lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	lbl.custom_minimum_size = Vector2(maxf(180.0, max_w - 28.0), 0.0)
	if _bold_font != null:
		lbl.add_theme_font_override("font", _bold_font)
	lbl.add_theme_font_size_override("font_size", ANDROID_TOAST_FONT_SIZE if _is_mobile else DESKTOP_TOAST_FONT_SIZE)
	lbl.add_theme_color_override("font_color", Color(UIStyleTokens.TEXT_PRIMARY))
	lbl.add_theme_color_override("font_outline_color", OUTLINE_COLOR)
	lbl.add_theme_constant_override("outline_size", 2)
	toast_panel.add_child(lbl)

	toast_panel.modulate = Color(1.0, 1.0, 1.0, 0.0)
	_toast_container.add_child(toast_panel)

	var tw: Tween = create_tween()
	tw.tween_property(toast_panel, "modulate:a", 1.0, TOAST_FADE_IN).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_interval(TOAST_HOLD)
	tw.tween_property(toast_panel, "modulate:a", 0.0, TOAST_FADE_OUT).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void:
		if is_instance_valid(toast_panel):
			toast_panel.queue_free()
	)
	return toast_panel

func spawn_floating_number(delta: int, screen_pos: Vector2) -> Label:
	if delta == 0 or not is_inside_tree():
		return null

	var is_gain: bool = delta > 0
	var text_str: String = ("+" + UIStyleTokens.format_pila(delta)) if is_gain else UIStyleTokens.format_pila(delta)
	var text_col: Color = GAIN_COLOR if is_gain else LOSS_COLOR

	var lbl: Label = Label.new()
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.text = text_str
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if _bold_font != null:
		lbl.add_theme_font_override("font", _bold_font)
	lbl.add_theme_font_size_override("font_size", 20 if _is_mobile else 24)
	lbl.add_theme_color_override("font_color", text_col)
	lbl.add_theme_color_override("font_outline_color", OUTLINE_COLOR)
	lbl.add_theme_constant_override("outline_size", 5)
	lbl.add_theme_color_override("font_shadow_color", SHADOW_COLOR)
	lbl.add_theme_constant_override("shadow_offset_x", 1)
	lbl.add_theme_constant_override("shadow_offset_y", 2)
	lbl.z_index = 60

	add_child(lbl)
	lbl.reset_size()

	var frame_id: int = Engine.get_process_frames()
	if frame_id != _last_stagger_frame:
		_last_stagger_frame = frame_id
		_spawn_stagger_count = 0
	var stagger_idx: int = _spawn_stagger_count
	_spawn_stagger_count += 1

	var offset_x: float = (float(stagger_idx % 3) - 1.0) * 24.0 if stagger_idx > 0 else 0.0
	var offset_y: float = -float(stagger_idx) * 20.0
	var lbl_size: Vector2 = lbl.get_combined_minimum_size()
	var start_pos: Vector2 = Vector2(
		screen_pos.x - lbl_size.x * 0.5 + offset_x,
		screen_pos.y - lbl_size.y * 0.5 + offset_y
	)
	lbl.position = start_pos
	lbl.modulate = Color(1.0, 1.0, 1.0, 1.0)

	var tw: Tween = create_tween()
	tw.set_parallel(true)
	tw.tween_property(lbl, "position:y", start_pos.y - FLOAT_RISE_PX, FLOAT_DURATION).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "modulate:a", 0.0, FLOAT_DURATION).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(func() -> void:
		if is_instance_valid(lbl):
			lbl.queue_free()
	)
	return lbl

func _resolve_player_screen_pos(player_id: int) -> Vector2:
	if _board_view != null and is_instance_valid(_board_view) and _board_view.has_method("get_player_token_screen_position"):
		var pos_v: Variant = _board_view.call("get_player_token_screen_position", player_id)
		if pos_v is Vector2:
			var token_pos: Vector2 = pos_v
			if token_pos.x >= 0.0 and token_pos.y >= 0.0:
				return token_pos
	if _fallback_rect.size.x > 0.0 and _fallback_rect.size.y > 0.0:
		return _fallback_rect.position + _fallback_rect.size * 0.5
	var vp_rect: Rect2 = get_viewport_rect()
	return vp_rect.size * 0.5

func _ensure_toast_container() -> void:
	if _toast_container != null and is_instance_valid(_toast_container):
		return
	_toast_container = VBoxContainer.new()
	_toast_container.name = "TopToastContainer"
	_toast_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_container.add_theme_constant_override("separation", 6)
	_toast_container.alignment = BoxContainer.ALIGNMENT_BEGIN
	add_child(_toast_container)

func _get_toast_max_width() -> float:
	var vp_w: float = get_viewport_rect().size.x
	if vp_w <= 0.0:
		vp_w = 540.0 if _is_mobile else 1920.0
	if _is_mobile:
		return clampf(vp_w * ANDROID_TOAST_WIDTH_RATIO, 240.0, 520.0)
	return minf(DESKTOP_TOAST_MAX_W, maxf(280.0, vp_w - 40.0))

func _layout_toast_container() -> void:
	if _toast_container == null or not is_instance_valid(_toast_container):
		return
	var vp_w: float = get_viewport_rect().size.x
	if vp_w <= 0.0:
		vp_w = 540.0 if _is_mobile else 1920.0
	var toast_w: float = _get_toast_max_width()
	var top_y: float = ANDROID_TOAST_TOP_Y if _is_mobile else DESKTOP_TOAST_TOP_Y
	_toast_container.position = Vector2((vp_w - toast_w) * 0.5, top_y)
	_toast_container.custom_minimum_size = Vector2(toast_w, 0.0)
	_toast_container.size = Vector2(toast_w, 0.0)
