extends Control

const UIStyleTokens = preload("res://ui/shared/UIStyleTokens.gd")

const SERIES_PALETTE: PackedStringArray = [
	"#009E73",
	"#E69F00",
	"#56B4E9",
	"#CC79A7",
	"#F0E442",
	"#D55E00"
]

const LINE_STYLE_NAMES: PackedStringArray = [
	"solid",
	"dashed",
	"dotted",
	"dash_dot",
	"long_dash",
	"short_dash"
]

var _header_box: VBoxContainer = null
var _mode_toggle_panel: PanelContainer = null
var _btn_teams: Button = null
var _btn_individual: Button = null
var _readout_panel: PanelContainer = null
var _readout_label: Label = null

var _analytics: Dictionary = {}
var _is_mobile_mode: bool = false
var _is_team_mode: bool = false
var _view_mode: String = "individual"
var _team_series: Array[Dictionary] = []
var _individual_series: Array[Dictionary] = []
var _active_series: Array[Dictionary] = []
var _max_points: int = 0
var _scrub_index: int = 0
var _readout_text: String = "Sem dados patrimoniais"
var _mouse_dragging: bool = false
var _font: Font = null

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS
	clip_contents = true
	custom_minimum_size = Vector2(280.0, 260.0)
	_build_header_ui()

func _ready() -> void:
	_font = ThemeDB.fallback_font
	resized.connect(queue_redraw)
	_refresh_header_visibility()
	_refresh_toggle_styles()
	_update_readout()
	queue_redraw()

func _build_header_ui() -> void:
	_header_box = VBoxContainer.new()
	_header_box.anchor_left = 0.0
	_header_box.anchor_right = 1.0
	_header_box.anchor_top = 0.0
	_header_box.anchor_bottom = 0.0
	_header_box.offset_left = 0.0
	_header_box.offset_right = 0.0
	_header_box.offset_top = 0.0
	_header_box.offset_bottom = 0.0
	_header_box.mouse_filter = Control.MOUSE_FILTER_PASS
	_header_box.add_theme_constant_override("separation", 6)
	add_child(_header_box)

	_mode_toggle_panel = PanelContainer.new()
	_mode_toggle_panel.visible = false
	_mode_toggle_panel.mouse_filter = Control.MOUSE_FILTER_PASS
	var toggle_bg: StyleBoxFlat = UIStyleTokens.make_panel_style("#1A1412", "#3A4D3E", 8, 1)
	toggle_bg.content_margin_left = 4.0
	toggle_bg.content_margin_right = 4.0
	toggle_bg.content_margin_top = 4.0
	toggle_bg.content_margin_bottom = 4.0
	_mode_toggle_panel.add_theme_stylebox_override("panel", toggle_bg)
	_header_box.add_child(_mode_toggle_panel)

	var toggle_row: HBoxContainer = HBoxContainer.new()
	toggle_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	toggle_row.mouse_filter = Control.MOUSE_FILTER_PASS
	toggle_row.add_theme_constant_override("separation", 6)
	_mode_toggle_panel.add_child(toggle_row)

	_btn_teams = Button.new()
	_btn_teams.text = "Equipes"
	_btn_teams.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_teams.custom_minimum_size = Vector2(0.0, 44.0)
	_btn_teams.pressed.connect(func() -> void: set_view_mode("teams"))
	toggle_row.add_child(_btn_teams)

	_btn_individual = Button.new()
	_btn_individual.text = "Individual"
	_btn_individual.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_individual.custom_minimum_size = Vector2(0.0, 44.0)
	_btn_individual.pressed.connect(func() -> void: set_view_mode("individual"))
	toggle_row.add_child(_btn_individual)

	_readout_panel = PanelContainer.new()
	_readout_panel.custom_minimum_size = Vector2(0.0, 36.0)
	_readout_panel.mouse_filter = Control.MOUSE_FILTER_PASS
	var readout_style: StyleBoxFlat = UIStyleTokens.make_panel_style("#1A1412", "#3A4D3E", 7, 1)
	readout_style.content_margin_left = 10.0
	readout_style.content_margin_right = 10.0
	readout_style.content_margin_top = 6.0
	readout_style.content_margin_bottom = 6.0
	_readout_panel.add_theme_stylebox_override("panel", readout_style)
	_header_box.add_child(_readout_panel)

	_readout_label = Label.new()
	_readout_label.text = _readout_text
	_readout_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_readout_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_readout_label.clip_text = true
	_readout_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_readout_label.add_theme_font_size_override("font_size", 13)
	_readout_label.add_theme_color_override("font_color", Color("#D4A017"))
	_readout_panel.add_child(_readout_label)

func set_analytics_data(analytics: Dictionary, is_mobile_mode: bool = false) -> void:
	_analytics = analytics.duplicate(true)
	_is_mobile_mode = is_mobile_mode
	_is_team_mode = bool(_analytics.get("is_team_mode", false))
	_build_series_from_analytics()
	if _is_team_mode and not _team_series.is_empty():
		_view_mode = "teams"
	else:
		_view_mode = "individual"
	_sync_active_series()
	_scrub_index = maxi(0, _max_points - 1)
	_refresh_header_visibility()
	_refresh_toggle_styles()
	_update_readout()
	queue_redraw()

func set_view_mode(mode_id: String) -> void:
	var norm: String = mode_id.strip_edges().to_lower()
	var wants_teams: bool = (norm == "teams" or norm == "equipes" or norm == "team")
	if wants_teams and _is_team_mode and not _team_series.is_empty():
		_view_mode = "teams"
	else:
		_view_mode = "individual"
	_sync_active_series()
	_scrub_index = clampi(_scrub_index, 0, maxi(0, _max_points - 1))
	_refresh_toggle_styles()
	_update_readout()
	queue_redraw()

func get_view_mode() -> String:
	return _view_mode

func set_scrub_index(idx: int) -> void:
	var max_idx: int = maxi(0, _max_points - 1)
	_scrub_index = clampi(idx, 0, max_idx)
	_update_readout()
	queue_redraw()

func get_scrub_index() -> int:
	return _scrub_index

func get_readout_text() -> String:
	return _readout_text

func _build_series_from_analytics() -> void:
	_team_series.clear()
	_individual_series.clear()

	var raw_players_meta: Variant = _analytics.get("players_meta", [])
	var meta_by_id: Dictionary[int, Dictionary] = {}
	var ordered_pids: Array[int] = []
	var team_color_by_name: Dictionary[String, String] = {}
	if raw_players_meta is Array:
		for pm_v: Variant in (raw_players_meta as Array):
			if not (pm_v is Dictionary):
				continue
			var pm: Dictionary = pm_v as Dictionary
			var pid: int = int(pm.get("id", -1))
			if pid >= 0:
				meta_by_id[pid] = pm
				if not ordered_pids.has(pid):
					ordered_pids.append(pid)
			var t_name: String = str(pm.get("team_name", "")).strip_edges()
			var t_col: String = str(pm.get("team_color_hex", "")).strip_edges()
			if t_name != "" and t_col != "" and not team_color_by_name.has(t_name):
				team_color_by_name[t_name] = t_col

	var raw_nw: Variant = _analytics.get("net_worth_history", {})
	var parsed_nw: Dictionary[int, Array] = {}
	if raw_nw is Dictionary:
		for raw_k: Variant in (raw_nw as Dictionary).keys():
			var key_str: String = str(raw_k).strip_edges()
			if not key_str.is_valid_int():
				continue
			var pid_k: int = int(key_str)
			var raw_arr: Variant = (raw_nw as Dictionary)[raw_k]
			if raw_arr is Array:
				var vals: Array[int] = []
				for val_v: Variant in (raw_arr as Array):
					vals.append(int(val_v))
				parsed_nw[pid_k] = vals
				if not ordered_pids.has(pid_k):
					ordered_pids.append(pid_k)

	var ind_idx: int = 0
	for pid: int in ordered_pids:
		if not parsed_nw.has(pid):
			continue
		var vals_i: Array[int] = parsed_nw[pid]
		var pm_entry: Dictionary = meta_by_id.get(pid, {})
		var p_name: String = str(pm_entry.get("name", "Estanceiro %d" % (pid + 1))).strip_edges()
		if p_name == "":
			p_name = "Estanceiro %d" % (pid + 1)
		var col_hex: String = SERIES_PALETTE[ind_idx % SERIES_PALETTE.size()]
		var style_id: String = LINE_STYLE_NAMES[ind_idx % LINE_STYLE_NAMES.size()]
		_individual_series.append({
			"id": str(pid),
			"label": p_name,
			"values": vals_i,
			"color": Color(col_hex),
			"style": style_id
		})
		ind_idx += 1

	var raw_team_nw: Variant = _analytics.get("team_net_worth_history", {})
	if raw_team_nw is Dictionary:
		var t_idx: int = 0
		for t_k_v: Variant in (raw_team_nw as Dictionary).keys():
			var t_name_k: String = str(t_k_v).strip_edges()
			if t_name_k == "":
				continue
			var raw_t_arr: Variant = (raw_team_nw as Dictionary)[t_k_v]
			if not (raw_t_arr is Array):
				continue
			var t_vals: Array[int] = []
			for val_v: Variant in (raw_t_arr as Array):
				t_vals.append(int(val_v))
			var t_col_hex: String = SERIES_PALETTE[t_idx % SERIES_PALETTE.size()]
			var t_style: String = LINE_STYLE_NAMES[t_idx % LINE_STYLE_NAMES.size()]
			_team_series.append({
				"id": t_name_k,
				"label": t_name_k,
				"values": t_vals,
				"color": Color(t_col_hex),
				"style": t_style
			})
			t_idx += 1

func _sync_active_series() -> void:
	if _view_mode == "teams" and _is_team_mode and not _team_series.is_empty():
		_active_series = _team_series
	else:
		_active_series = _individual_series
	_max_points = 0
	for s: Dictionary in _active_series:
		var vals: Array = s.get("values", []) as Array
		_max_points = maxi(_max_points, vals.size())

func _refresh_header_visibility() -> void:
	if _mode_toggle_panel != null:
		_mode_toggle_panel.visible = _is_team_mode and not _team_series.is_empty()

func _refresh_toggle_styles() -> void:
	if _btn_teams == null or _btn_individual == null:
		return
	var teams_active: bool = (_view_mode == "teams")
	_apply_toggle_btn_style(_btn_teams, teams_active)
	_apply_toggle_btn_style(_btn_individual, not teams_active)

func _apply_toggle_btn_style(btn: Button, active: bool) -> void:
	var bg_hex: String = UIStyleTokens.DS_PRIMARY if active else UIStyleTokens.DS_SURFACE_LOW
	var hover_hex: String = UIStyleTokens.DS_PRIMARY_HOVER if active else UIStyleTokens.DS_SURFACE_HIGH
	var border_hex: String = UIStyleTokens.DS_PRIMARY if active else UIStyleTokens.DS_OUTLINE
	var txt_col: Color = Color(UIStyleTokens.DS_ON_PRIMARY) if active else Color(UIStyleTokens.DS_ON_SURFACE_VARIANT)
	btn.add_theme_stylebox_override("normal", UIStyleTokens.make_button_style(bg_hex, border_hex, 1, 6, false, 12.0))
	btn.add_theme_stylebox_override("hover", UIStyleTokens.make_button_style(hover_hex, border_hex, 1, 6, false, 12.0))
	btn.add_theme_stylebox_override("pressed", UIStyleTokens.make_button_style(bg_hex, border_hex, 1, 6, true, 12.0))
	btn.add_theme_stylebox_override("focus", UIStyleTokens.make_button_style(bg_hex, border_hex, 1, 6, false, 12.0))
	btn.add_theme_color_override("font_color", txt_col)
	btn.add_theme_color_override("font_hover_color", txt_col)
	btn.add_theme_color_override("font_pressed_color", txt_col)
	btn.add_theme_font_size_override("font_size", 13)

func _update_readout() -> void:
	if _active_series.is_empty() or _max_points <= 0:
		_readout_text = "Sem dados patrimoniais"
	else:
		var parts: PackedStringArray = []
		for s: Dictionary in _active_series:
			var vals: Array = s.get("values", []) as Array
			if vals.is_empty():
				continue
			var safe_idx: int = clampi(_scrub_index, 0, vals.size() - 1)
			var val: int = int(vals[safe_idx])
			var lbl: String = _shorten_label(str(s.get("label", "Série")), 14 if not _is_mobile_mode else 10)
			parts.append("%s %s" % [lbl, UIStyleTokens.format_pila(val)])
		if parts.is_empty():
			_readout_text = "R%d: Sem dados" % _scrub_index
		else:
			_readout_text = "R%d: %s" % [_scrub_index, " | ".join(parts)]
	if _readout_label != null:
		_readout_label.text = _readout_text
		_readout_label.tooltip_text = _readout_text

func _get_header_height() -> float:
	if _header_box == null:
		return 44.0
	return maxf(_header_box.size.y, _header_box.get_combined_minimum_size().y)

func _get_plot_rect() -> Rect2:
	var header_h: float = _get_header_height()
	var left_pad: float = 52.0 if _is_mobile_mode else 62.0
	var right_pad: float = 104.0 if _is_mobile_mode else 132.0
	var top_pad: float = header_h + 14.0
	var bottom_pad: float = 28.0
	var w: float = maxf(60.0, size.x - left_pad - right_pad)
	var h: float = maxf(60.0, size.y - top_pad - bottom_pad)
	return Rect2(Vector2(left_pad, top_pad), Vector2(w, h))

func _gui_input(event: InputEvent) -> void:
	var header_h: float = _get_header_height()
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				if mb.position.y >= header_h:
					_mouse_dragging = true
					_scrub_at_local_x(mb.position.x)
					accept_event()
			else:
				_mouse_dragging = false
		return
	if event is InputEventMouseMotion:
		var mm: InputEventMouseMotion = event as InputEventMouseMotion
		if mm.position.y >= header_h:
			var is_left_held: bool = (mm.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0
			if _mouse_dragging or is_left_held or not _is_mobile_mode:
				_scrub_at_local_x(mm.position.x)
				if _mouse_dragging or is_left_held:
					accept_event()
		return
	if event is InputEventScreenTouch:
		var st: InputEventScreenTouch = event as InputEventScreenTouch
		if st.pressed and st.position.y >= header_h:
			_scrub_at_local_x(st.position.x)
			accept_event()
		return
	if event is InputEventScreenDrag:
		var sd: InputEventScreenDrag = event as InputEventScreenDrag
		if sd.position.y >= header_h and absf(sd.relative.x) >= absf(sd.relative.y) * 0.65:
			_scrub_at_local_x(sd.position.x)
			accept_event()

func _scrub_at_local_x(local_x: float) -> void:
	if _max_points <= 1:
		set_scrub_index(0)
		return
	var plot_rect: Rect2 = _get_plot_rect()
	var ratio: float = clampf((local_x - plot_rect.position.x) / maxf(1.0, plot_rect.size.x), 0.0, 1.0)
	var idx: int = clampi(roundi(ratio * float(_max_points - 1)), 0, _max_points - 1)
	set_scrub_index(idx)

func _compute_y_bounds() -> Dictionary:
	var raw_min: int = 0
	var raw_max: int = 4000
	var found_any: bool = false
	for s: Dictionary in _active_series:
		var vals: Array = s.get("values", []) as Array
		for v_v: Variant in vals:
			var v: int = int(v_v)
			if not found_any:
				raw_min = mini(0, v)
				raw_max = maxi(1000, v)
				found_any = true
			else:
				raw_min = mini(raw_min, v)
				raw_max = maxi(raw_max, v)
	if raw_max <= raw_min:
		raw_max = raw_min + 2000
	var span: int = raw_max - raw_min
	var step: int = _choose_nice_step(span)
	var nice_min: int = floori(float(raw_min) / float(step)) * step
	var nice_max: int = ceili(float(raw_max) / float(step)) * step
	if nice_max <= nice_min:
		nice_max = nice_min + step * 4
	return {
		"min": nice_min,
		"max": nice_max,
		"step": step
	}

func _choose_nice_step(span: int) -> int:
	var target: float = maxf(250.0, float(span) / 4.0)
	var steps: Array[int] = [250, 500, 1000, 2000, 2500, 5000, 10000, 20000, 50000, 100000]
	for st: int in steps:
		if float(st) >= target:
			return st
	return 100000

func _format_axis_pila(val: int) -> String:
	if val == 0:
		return "P$ 0"
	var sign_prefix: String = "-" if val < 0 else ""
	var abs_v: int = absi(val)
	if abs_v >= 1000:
		if abs_v % 1000 == 0:
			return "%sP$ %dk" % [sign_prefix, floori(float(abs_v) / 1000.0)]
		var k_val: float = float(abs_v) / 1000.0
		return "%sP$ %.1fk" % [sign_prefix, k_val]
	return "%sP$ %d" % [sign_prefix, abs_v]

func _format_compact_pila(val: int) -> String:
	return UIStyleTokens.format_pila(val)

func _shorten_label(raw: String, max_chars: int) -> String:
	var cleaned: String = raw.strip_edges()
	if cleaned.length() <= max_chars:
		return cleaned
	return cleaned.substr(0, maxi(1, max_chars - 1)) + "…"

func _point_x_for_index(idx: int, total_pts: int, plot_rect: Rect2) -> float:
	if total_pts <= 1:
		return plot_rect.position.x + plot_rect.size.x * 0.5
	var ratio: float = float(idx) / float(total_pts - 1)
	return plot_rect.position.x + ratio * plot_rect.size.x

func _point_y_for_value(val: int, y_min: int, y_max: int, plot_rect: Rect2) -> float:
	var denom: float = maxf(1.0, float(y_max - y_min))
	var ratio: float = clampf(float(val - y_min) / denom, 0.0, 1.0)
	return plot_rect.end.y - ratio * plot_rect.size.y

func _pattern_for_style(style_id: String) -> PackedFloat32Array:
	match style_id:
		"dashed":
			return PackedFloat32Array([8.0, 4.0])
		"dotted":
			return PackedFloat32Array([3.0, 4.0])
		"dash_dot":
			return PackedFloat32Array([10.0, 3.0, 3.0, 3.0])
		"long_dash":
			return PackedFloat32Array([12.0, 5.0])
		"short_dash":
			return PackedFloat32Array([5.0, 3.0])
		_:
			return PackedFloat32Array()

func _draw_styled_polyline(points: PackedVector2Array, col: Color, width: float, style_id: String) -> void:
	if points.size() < 2:
		return
	var pattern: PackedFloat32Array = _pattern_for_style(style_id)
	if pattern.is_empty():
		for i: int in range(points.size() - 1):
			draw_line(points[i], points[i + 1], col, width, true)
		return
	var pat_idx: int = 0
	var pat_rem: float = pattern[0]
	for i: int in range(points.size() - 1):
		var p0: Vector2 = points[i]
		var p1: Vector2 = points[i + 1]
		var seg_len: float = p0.distance_to(p1)
		if seg_len <= 0.001:
			continue
		var dir: Vector2 = (p1 - p0) / seg_len
		var pos: float = 0.0
		while pos < seg_len - 0.001:
			var step: float = minf(pat_rem, seg_len - pos)
			if pat_idx % 2 == 0 and step > 0.1:
				var a: Vector2 = p0 + dir * pos
				var b: Vector2 = p0 + dir * (pos + step)
				draw_line(a, b, col, width, true)
			pos += step
			pat_rem -= step
			if pat_rem <= 0.001:
				pat_idx = (pat_idx + 1) % pattern.size()
				pat_rem = pattern[pat_idx]

func _draw_dashed_segment(p0: Vector2, p1: Vector2, col: Color, width: float, dash_len: float, gap_len: float) -> void:
	var seg_len: float = p0.distance_to(p1)
	if seg_len <= 0.001:
		return
	var dir: Vector2 = (p1 - p0) / seg_len
	var pos: float = 0.0
	var draw_phase: bool = true
	while pos < seg_len - 0.001:
		var step: float = minf(dash_len if draw_phase else gap_len, seg_len - pos)
		if draw_phase and step > 0.1:
			draw_line(p0 + dir * pos, p0 + dir * (pos + step), col, width, true)
		pos += step
		draw_phase = not draw_phase

func _detect_inflection_indices(vals: Array, y_span: int) -> Array[int]:
	var n: int = vals.size()
	var result: Array[int] = []
	if n == 1:
		result.append(0)
		return result
	if n < 3:
		return result
	var min_prominence: float = maxf(120.0, float(y_span) * 0.04)
	var candidates: Array[Dictionary] = []
	var peak_idx: int = 0
	var peak_val: int = int(vals[0])
	for i: int in range(1, n):
		var v: int = int(vals[i])
		if v > peak_val:
			peak_val = v
			peak_idx = i
	for i: int in range(1, n - 1):
		var prev_v: int = int(vals[i - 1])
		var cur_v: int = int(vals[i])
		var next_v: int = int(vals[i + 1])
		var d1: int = cur_v - prev_v
		var d2: int = next_v - cur_v
		var is_local_turn: bool = (d1 > 0 and d2 <= 0) or (d1 < 0 and d2 >= 0)
		var turn_mag: float = float(absi(d1 - d2))
		if is_local_turn and turn_mag >= min_prominence:
			candidates.append({ "idx": i, "score": turn_mag + (500.0 if i == peak_idx else 0.0) })
	candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return float(a["score"]) > float(b["score"])
	)
	for c: Dictionary in candidates:
		var c_idx: int = int(c["idx"])
		if result.size() < 3:
			result.append(c_idx)
	if peak_idx > 0 and peak_idx < n - 1 and not result.has(peak_idx):
		result.append(peak_idx)
	return result

func _draw_inflection_marker(pt: Vector2, col: Color) -> void:
	var r: float = 4.5
	for k: int in range(3):
		var ang: float = float(k) * PI / 3.0
		var offset: Vector2 = Vector2(cos(ang), sin(ang)) * r
		draw_line(pt - offset, pt + offset, col, 1.8, true)
	draw_circle(pt, 2.5, Color("#1A1412"))
	draw_circle(pt, 1.5, col)

func _draw() -> void:
	var use_font: Font = _font if _font != null else ThemeDB.fallback_font
	var plot_rect: Rect2 = _get_plot_rect()
	var chart_bg_rect: Rect2 = Rect2(
		Vector2(0.0, maxf(0.0, plot_rect.position.y - 10.0)),
		Vector2(size.x, maxf(20.0, size.y - maxf(0.0, plot_rect.position.y - 10.0)))
	)
	draw_rect(chart_bg_rect, Color("#1A1412"), true)
	draw_rect(chart_bg_rect, Color("#3A4D3E"), false, 1.0)

	var bounds: Dictionary = _compute_y_bounds()
	var y_min: int = int(bounds["min"])
	var y_max: int = int(bounds["max"])
	var y_step: int = int(bounds["step"])
	var grid_col: Color = Color("#2A3A2F")
	var axis_txt_col: Color = Color("#B6CCBA")
	var axis_fs: int = 10 if _is_mobile_mode else 11

	# Grid horizontal + Eixo Y
	var y_val: int = y_min
	while y_val <= y_max:
		var gy: float = _point_y_for_value(y_val, y_min, y_max, plot_rect)
		draw_line(Vector2(plot_rect.position.x, gy), Vector2(plot_rect.end.x, gy), grid_col, 1.0, false)
		if use_font != null:
			var y_lbl: String = _format_axis_pila(y_val)
			draw_string(use_font, Vector2(4.0, gy + 4.0), y_lbl, HORIZONTAL_ALIGNMENT_RIGHT, plot_rect.position.x - 10.0, axis_fs, axis_txt_col)
		y_val += y_step

	if _active_series.is_empty() or _max_points <= 0:
		if use_font != null:
			draw_string(use_font, Vector2(plot_rect.position.x, plot_rect.position.y + plot_rect.size.y * 0.5), "Sem histórico patrimonial registrado", HORIZONTAL_ALIGNMENT_CENTER, plot_rect.size.x, 13, axis_txt_col)
		return

	# Grid vertical + Eixo X (R0..Rn)
	var x_ticks: Array[int] = []
	if _max_points == 1:
		x_ticks.append(0)
	else:
		var tick_count: int = mini(_max_points, 5)
		for ti: int in range(tick_count):
			var r_idx: int = roundi(float(ti) / float(maxi(1, tick_count - 1)) * float(_max_points - 1))
			if not x_ticks.has(r_idx):
				x_ticks.append(r_idx)
		if not x_ticks.has(_max_points - 1):
			x_ticks.append(_max_points - 1)

	for r_idx: int in x_ticks:
		var gx: float = _point_x_for_index(r_idx, _max_points, plot_rect)
		draw_line(Vector2(gx, plot_rect.position.y), Vector2(gx, plot_rect.end.y), grid_col, 1.0, false)
		if use_font != null:
			var x_lbl: String = "R%d" % r_idx
			draw_string(use_font, Vector2(gx - 24.0, plot_rect.end.y + 18.0), x_lbl, HORIZONTAL_ALIGNMENT_CENTER, 48.0, axis_fs, axis_txt_col)

	# Linha guia vertical de scrubbing (via draw_line)
	var safe_scrub: int = clampi(_scrub_index, 0, maxi(0, _max_points - 1))
	var guide_x: float = _point_x_for_index(safe_scrub, _max_points, plot_rect)
	_draw_dashed_segment(Vector2(guide_x, plot_rect.position.y), Vector2(guide_x, plot_rect.end.y), Color("#EAEAEA", 0.65), 1.5, 4.0, 4.0)

	# Séries lineares + marcadores de inflexão + pontos de scrub
	var right_labels: Array[Dictionary] = []
	var y_span: int = maxi(1, y_max - y_min)
	for s: Dictionary in _active_series:
		var vals: Array = s.get("values", []) as Array
		if vals.is_empty():
			continue
		var col: Color = s.get("color", Color("#009E73")) as Color
		var style_id: String = str(s.get("style", "solid"))
		var pts: PackedVector2Array = PackedVector2Array()
		for i: int in range(vals.size()):
			var px: float = _point_x_for_index(i, _max_points, plot_rect)
			var py: float = _point_y_for_value(int(vals[i]), y_min, y_max, plot_rect)
			pts.append(Vector2(px, py))

		if pts.size() >= 2:
			_draw_styled_polyline(pts, col, 2.8, style_id)
		elif pts.size() == 1:
			draw_circle(pts[0], 5.0, col)

		var inflections: Array[int] = _detect_inflection_indices(vals, y_span)
		for inf_idx: int in inflections:
			if inf_idx >= 0 and inf_idx < pts.size():
				_draw_inflection_marker(pts[inf_idx], col)

		var s_scrub: int = clampi(safe_scrub, 0, pts.size() - 1)
		draw_circle(pts[s_scrub], 4.5, col)
		draw_circle(pts[s_scrub], 2.0, Color("#EAEAEA"))

		var last_pt: Vector2 = pts[pts.size() - 1]
		var last_val: int = int(vals[vals.size() - 1])
		var short_name: String = _shorten_label(str(s.get("label", "")), 7 if _is_mobile_mode else 10)
		var end_lbl: String = "%s %s" % [short_name, _format_compact_pila(last_val)]
		right_labels.append({
			"target_y": last_pt.y,
			"y": last_pt.y,
			"end_x": last_pt.x,
			"text": end_lbl,
			"color": col
		})

	# Ajuste vertical anti-sobreposição dos rótulos à direita
	if not right_labels.is_empty() and use_font != null:
		right_labels.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			return float(a["target_y"]) < float(b["target_y"])
		)
		var min_gap: float = 14.0
		for i: int in range(1, right_labels.size()):
			var prev_y: float = float(right_labels[i - 1]["y"])
			if float(right_labels[i]["y"]) < prev_y + min_gap:
				right_labels[i]["y"] = prev_y + min_gap
		var max_y: float = plot_rect.end.y - 3.0
		var last_i: int = right_labels.size() - 1
		if float(right_labels[last_i]["y"]) > max_y:
			right_labels[last_i]["y"] = max_y
			for i: int in range(last_i - 1, -1, -1):
				var next_y: float = float(right_labels[i + 1]["y"])
				if float(right_labels[i]["y"]) > next_y - min_gap:
					right_labels[i]["y"] = next_y - min_gap
		var min_y: float = plot_rect.position.y + 10.0
		if float(right_labels[0]["y"]) < min_y:
			right_labels[0]["y"] = min_y
			for i: int in range(1, right_labels.size()):
				var prev_y2: float = float(right_labels[i - 1]["y"])
				if float(right_labels[i]["y"]) < prev_y2 + min_gap:
					right_labels[i]["y"] = prev_y2 + min_gap

		var lbl_fs: int = 10 if _is_mobile_mode else 11
		var lbl_x: float = plot_rect.end.x + 8.0
		var max_lbl_w: float = maxf(48.0, size.x - lbl_x - 4.0)
		for rl: Dictionary in right_labels:
			var ty: float = float(rl["target_y"])
			var ly: float = float(rl["y"])
			var r_col: Color = rl["color"] as Color
			if absf(ly - ty) > 2.5:
				draw_line(Vector2(float(rl["end_x"]) + 2.0, ty), Vector2(lbl_x - 2.0, ly), Color(r_col.r, r_col.g, r_col.b, 0.55), 1.0, true)
			draw_string(use_font, Vector2(lbl_x, ly + 4.0), str(rl["text"]), HORIZONTAL_ALIGNMENT_LEFT, max_lbl_w, lbl_fs, r_col.lightened(0.25))
