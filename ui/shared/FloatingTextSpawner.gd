extends Control

const UIStyleTokens = preload("res://ui/shared/UIStyleTokens.gd")

const GAIN_COLOR: Color = Color(UIStyleTokens.DS_PRIMARY) # #D4A017 Ouro Campeiro
const LOSS_COLOR: Color = Color(UIStyleTokens.DS_SECONDARY) # #8A1C14 Vermelho Lenço Farroupilha
const OUTLINE_COLOR: Color = Color(0.04, 0.05, 0.04, 0.96)
const SHADOW_COLOR: Color = Color(0.0, 0.0, 0.0, 0.85)

const TOAST_FADE_IN: float = 0.22
const TOAST_FADE_OUT: float = 0.28
const MAX_ACTIVE_TOASTS: int = 2
const MAX_ACTIVE_HERO_TOASTS: int = 1

const FLOAT_RISE_PX: float = 60.0
const FLOAT_DURATION: float = 1.2

const DESKTOP_TOAST_MAX_W: float = 520.0
const DESKTOP_TOAST_TITLE_SIZE: int = 20
const DESKTOP_TOAST_HERO_TITLE_SIZE: int = 22
const DESKTOP_TOAST_DETAIL_SIZE: int = 14
const DESKTOP_TOAST_TOP_Y: float = 18.0

const ANDROID_TOAST_TOP_Y: float = 70.0
const ANDROID_TOAST_WIDTH_RATIO: float = 0.90
const ANDROID_TOAST_TITLE_SIZE: int = 16
const ANDROID_TOAST_HERO_TITLE_SIZE: int = 18
const ANDROID_TOAST_DETAIL_SIZE: int = 12

signal floating_number_spawned(delta: int, player_id: int)
signal rich_toast_spawned(title: String, detail: String, tone: String, is_hero: bool)

var _is_mobile: bool = false
var _toasts_enabled: bool = true
var _bold_font: SystemFont = null
var _board_view: Node = null
var _fallback_rect: Rect2 = Rect2()
var _last_balances: Dictionary[int, int] = {}
var _last_team_balances: Dictionary[int, int] = {}
var _toast_container: VBoxContainer = null
var _hero_toast_container: VBoxContainer = null
var _last_stagger_frame: int = -1
var _spawn_stagger_count: int = 0
var _last_sync_float_count: int = 0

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
	if not enabled:
		if _toast_container != null:
			for child: Node in _toast_container.get_children():
				child.queue_free()
		if _hero_toast_container != null:
			for child: Node in _hero_toast_container.get_children():
				child.queue_free()

func set_board_view(board_view: Node) -> void:
	_board_view = board_view

func set_fallback_rect(rect: Rect2) -> void:
	_fallback_rect = rect
	_layout_toast_container()

func reset_tracking() -> void:
	_last_balances.clear()
	_last_team_balances.clear()
	_spawn_stagger_count = 0
	_last_sync_float_count = 0
	if _toast_container != null:
		for child: Node in _toast_container.get_children():
			child.queue_free()
	if _hero_toast_container != null:
		for child: Node in _hero_toast_container.get_children():
			child.queue_free()

func get_last_sync_float_count() -> int:
	return _last_sync_float_count

func get_active_compact_toast_count() -> int:
	return _toast_container.get_child_count() if (_toast_container != null and is_instance_valid(_toast_container)) else 0

func get_active_hero_toast_count() -> int:
	return _hero_toast_container.get_child_count() if (_hero_toast_container != null and is_instance_valid(_hero_toast_container)) else 0

func bind_core_manager(core_manager: Node) -> void:
	if core_manager == null:
		return
	if core_manager.has_signal("player_balance_changed"):
		var bal_cb: Callable = Callable(self, "_on_player_balance_changed")
		if not core_manager.is_connected("player_balance_changed", bal_cb):
			core_manager.connect("player_balance_changed", bal_cb)

func sync_players_balances(players: Array[Dictionary]) -> void:
	_last_sync_float_count = 0
	var emitted_teams: Dictionary[int, bool] = {}
	for p: Dictionary in players:
		var pid: int = int(p.get("id", -1))
		if pid < 0:
			continue
		var new_balance: int = int(p.get("money", 0))
		var tid: int = int(p.get("team_id", -1))
		if tid >= 0:
			if not _last_team_balances.has(tid):
				_last_team_balances[tid] = new_balance
				_last_balances[pid] = new_balance
				continue
			var team_delta: int = new_balance - int(_last_team_balances[tid])
			_last_balances[pid] = new_balance
			if team_delta != 0 and not emitted_teams.has(tid):
				emitted_teams[tid] = true
				_last_team_balances[tid] = new_balance
				_emit_balance_float(pid, team_delta)
			continue
		if _last_balances.has(pid):
			var delta: int = new_balance - int(_last_balances[pid])
			if delta != 0:
				_last_balances[pid] = new_balance
				_emit_balance_float(pid, delta)
		else:
			_last_balances[pid] = new_balance

func _emit_balance_float(player_id: int, delta: int) -> void:
	if delta == 0:
		return
	_last_sync_float_count += 1
	floating_number_spawned.emit(delta, player_id)
	if not is_inside_tree() or not is_visible_in_tree():
		return
	var screen_pos: Vector2 = _resolve_player_screen_pos(player_id)
	spawn_floating_number(delta, screen_pos)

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
	if delta == 0:
		return
	floating_number_spawned.emit(delta, player_id)
	if not is_inside_tree() or not is_visible_in_tree():
		return
	var screen_pos: Vector2 = _resolve_player_screen_pos(player_id)
	spawn_floating_number(delta, screen_pos)

func spawn_toast(event_text: String, tone: String = "default") -> PanelContainer:
	return spawn_rich_toast(event_text, "", tone, false)

func _tone_visual_spec(tone: String) -> Dictionary:
	match tone.strip_edges().to_lower():
		"negative":
			return {"accent": "#FF6B6B", "glyph": "▼", "bg": Color(0.22, 0.08, 0.09, 0.96), "title_col": Color("#FFD6D6")}
		"chance":
			return {"accent": "#F5CA5C", "glyph": "★", "bg": Color(0.18, 0.14, 0.05, 0.96), "title_col": Color("#FFF1BA")}
		"build":
			return {"accent": "#FFD166", "glyph": "⌂", "bg": Color(0.08, 0.18, 0.13, 0.96), "title_col": Color("#FFF3C4")}
		"turn":
			return {"accent": "#4EA8DE", "glyph": "✦", "bg": Color(0.07, 0.14, 0.21, 0.96), "title_col": Color("#DDF2FF")}
		"warning":
			return {"accent": "#F57F17", "glyph": "⚠", "bg": Color(0.20, 0.12, 0.05, 0.96), "title_col": Color("#FFE0B2")}
		_:
			return {"accent": "#52B788", "glyph": "▲", "bg": Color(0.06, 0.14, 0.10, 0.96), "title_col": Color("#E4FFF2")}

func spawn_rich_toast(title: String, detail: String, tone: String = "positive", is_hero: bool = false) -> PanelContainer:
	if not _toasts_enabled or not is_inside_tree():
		return null
	var clean_title: String = title.strip_edges()
	var clean_detail: String = detail.strip_edges()
	if clean_title == "" and clean_detail == "":
		return null
	_ensure_toast_container()
	_layout_toast_container()

	var target_box: VBoxContainer = _hero_toast_container if is_hero else _toast_container
	var cap: int = MAX_ACTIVE_HERO_TOASTS if is_hero else MAX_ACTIVE_TOASTS
	while target_box.get_child_count() >= cap:
		var oldest: Node = target_box.get_child(0)
		target_box.remove_child(oldest)
		oldest.queue_free()

	var spec: Dictionary = _tone_visual_spec(tone)
	var accent_hex: String = str(spec["accent"])
	var bg_col: Color = spec["bg"]
	var glyph_txt: String = str(spec["glyph"])
	var title_col: Color = spec["title_col"]

	var toast_panel: PanelContainer = PanelContainer.new()
	toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast_panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER

	var style: StyleBoxFlat = UIStyleTokens.make_panel_style(
		UIStyleTokens.BG_CARD_DARK,
		accent_hex,
		UIStyleTokens.ds_radius(12 if is_hero else 10),
		2 if is_hero else 1
	)
	style.bg_color = bg_col
	style.content_margin_left = 14.0 if is_hero else 12.0
	style.content_margin_right = 16.0 if is_hero else 14.0
	style.content_margin_top = 12.0 if is_hero else 9.0
	style.content_margin_bottom = 12.0 if is_hero else 9.0
	style.shadow_size = 16 if is_hero else 12
	style.shadow_color = Color(0.0, 0.0, 0.0, 0.58)
	toast_panel.add_theme_stylebox_override("panel", style)

	var max_w: float = _get_toast_max_width()
	if is_hero and not _is_mobile:
		max_w = minf(max_w + 80.0, 600.0)
	toast_panel.custom_minimum_size = Vector2(minf(340.0 if is_hero else 280.0, max_w), 0.0)

	var row: HBoxContainer = HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 12 if is_hero else 10)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	toast_panel.add_child(row)

	var accent_bar: Panel = Panel.new()
	accent_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	accent_bar.custom_minimum_size = Vector2(7.0 if is_hero else 5.0, 32.0 if is_hero else 24.0)
	accent_bar.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var bar_sb: StyleBoxFlat = StyleBoxFlat.new()
	bar_sb.bg_color = Color(accent_hex)
	bar_sb.set_corner_radius_all(3)
	accent_bar.add_theme_stylebox_override("panel", bar_sb)
	row.add_child(accent_bar)

	var icon_lbl: Label = Label.new()
	icon_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon_lbl.text = glyph_txt
	icon_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if _bold_font != null:
		icon_lbl.add_theme_font_override("font", _bold_font)
	icon_lbl.add_theme_font_size_override("font_size", (24 if is_hero else 20) if not _is_mobile else (20 if is_hero else 17))
	icon_lbl.add_theme_color_override("font_color", Color(accent_hex))
	row.add_child(icon_lbl)

	var txt_col: VBoxContainer = VBoxContainer.new()
	txt_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	txt_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	txt_col.add_theme_constant_override("separation", 2)
	row.add_child(txt_col)

	var content_w: float = maxf(180.0, max_w - 76.0)
	var title_fs: int = (DESKTOP_TOAST_HERO_TITLE_SIZE if is_hero else DESKTOP_TOAST_TITLE_SIZE) if not _is_mobile else (ANDROID_TOAST_HERO_TITLE_SIZE if is_hero else ANDROID_TOAST_TITLE_SIZE)
	var detail_fs: int = ANDROID_TOAST_DETAIL_SIZE if _is_mobile else DESKTOP_TOAST_DETAIL_SIZE

	if clean_title != "":
		var t_lbl: Label = Label.new()
		t_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		t_lbl.text = clean_title
		t_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		t_lbl.max_lines_visible = 2
		t_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		t_lbl.custom_minimum_size = Vector2(content_w, 0.0)
		if _bold_font != null:
			t_lbl.add_theme_font_override("font", _bold_font)
		t_lbl.add_theme_font_size_override("font_size", title_fs)
		t_lbl.add_theme_color_override("font_color", title_col)
		t_lbl.add_theme_color_override("font_outline_color", OUTLINE_COLOR)
		t_lbl.add_theme_constant_override("outline_size", 2)
		txt_col.add_child(t_lbl)

	if clean_detail != "":
		var d_lbl: Label = Label.new()
		d_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		d_lbl.text = clean_detail
		d_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		d_lbl.max_lines_visible = 2
		d_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		d_lbl.custom_minimum_size = Vector2(content_w, 0.0)
		d_lbl.add_theme_font_size_override("font_size", detail_fs)
		d_lbl.add_theme_color_override("font_color", Color("#E8F2EC"))
		txt_col.add_child(d_lbl)

	toast_panel.modulate = Color(1.0, 1.0, 1.0, 0.0)
	toast_panel.scale = Vector2(0.88, 0.88)
	toast_panel.pivot_offset = Vector2(max_w * 0.5, 28.0)
	target_box.add_child(toast_panel)
	rich_toast_spawned.emit(clean_title, clean_detail, tone, is_hero)

	var total_chars: int = clean_title.length() + clean_detail.length()
	var hold_sec: float = clampf(2.3 + float(total_chars) * 0.032, 2.5, 5.4) + (0.9 if is_hero else 0.0)

	var tw: Tween = create_tween()
	tw.set_parallel(true)
	tw.tween_property(toast_panel, "modulate:a", 1.0, TOAST_FADE_IN).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(toast_panel, "scale", Vector2.ONE, TOAST_FADE_IN + 0.06).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.chain().tween_interval(hold_sec)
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
	if _toast_container == null or not is_instance_valid(_toast_container):
		_toast_container = VBoxContainer.new()
		_toast_container.name = "TopToastContainer"
		_toast_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_toast_container.add_theme_constant_override("separation", 6)
		_toast_container.alignment = BoxContainer.ALIGNMENT_BEGIN
		add_child(_toast_container)
	if _hero_toast_container == null or not is_instance_valid(_hero_toast_container):
		_hero_toast_container = VBoxContainer.new()
		_hero_toast_container.name = "HeroToastContainer"
		_hero_toast_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_hero_toast_container.add_theme_constant_override("separation", 6)
		_hero_toast_container.alignment = BoxContainer.ALIGNMENT_CENTER
		add_child(_hero_toast_container)

func _get_toast_max_width() -> float:
	var vp_w: float = get_viewport_rect().size.x if is_inside_tree() else 0.0
	if vp_w <= 0.0:
		vp_w = 540.0 if _is_mobile else 1920.0
	if _is_mobile:
		return clampf(vp_w * ANDROID_TOAST_WIDTH_RATIO, 240.0, 520.0)
	return minf(DESKTOP_TOAST_MAX_W, maxf(280.0, vp_w - 40.0))

func _layout_toast_container() -> void:
	var vp_rect: Rect2 = get_viewport_rect() if is_inside_tree() else Rect2()
	var vp_w: float = vp_rect.size.x
	var vp_h: float = vp_rect.size.y
	if vp_w <= 0.0:
		vp_w = 540.0 if _is_mobile else 1920.0
	if vp_h <= 0.0:
		vp_h = 960.0 if _is_mobile else 1080.0
	var toast_w: float = _get_toast_max_width()
	if _toast_container != null and is_instance_valid(_toast_container):
		var top_y: float = ANDROID_TOAST_TOP_Y if _is_mobile else DESKTOP_TOAST_TOP_Y
		_toast_container.position = Vector2((vp_w - toast_w) * 0.5, top_y)
		_toast_container.custom_minimum_size = Vector2(toast_w, 0.0)
		_toast_container.size = Vector2(toast_w, 0.0)
	if _hero_toast_container != null and is_instance_valid(_hero_toast_container):
		var hero_w: float = minf(toast_w + (80.0 if not _is_mobile else 0.0), vp_w - 24.0)
		var center_x: float = (_fallback_rect.position.x + _fallback_rect.size.x * 0.5) if _fallback_rect.size.x > 0.0 else (vp_w * 0.5)
		var hero_y: float = (_fallback_rect.position.y + _fallback_rect.size.y * 0.16) if _fallback_rect.size.y > 0.0 else (vp_h * 0.18)
		_hero_toast_container.position = Vector2(clampf(center_x - hero_w * 0.5, 12.0, maxf(12.0, vp_w - hero_w - 12.0)), hero_y)
		_hero_toast_container.custom_minimum_size = Vector2(hero_w, 0.0)
		_hero_toast_container.size = Vector2(hero_w, 0.0)
