extends "res://ui/GameHUD.gd"

const AndroidProfileScript = preload("res://ui/shared/PlatformProfileAdapter.gd")

var _bound_core_signals: bool = false
var _last_core_state: int = 0
var _last_core_round: int = 1
var _mobile_qb_left_row: HBoxContainer = null
var _mobile_qb_right_row: HBoxContainer = null
var _mobile_top_panel: PanelContainer = null
var _mobile_tabs_bar: HBoxContainer = null
var _mobile_tab_frame: PanelContainer = null
var _mobile_strategic_scroll: ScrollContainer = null

func _resolve_platform_profile() -> RefCounted:
	return AndroidProfileScript.create_android_profile()

func get_ui_profile_id() -> String:
	return "android"

func bind_core_signals(core_manager: Node) -> void:
	super.bind_core_signals(core_manager)
	if _bound_core_signals or core_manager == null:
		return
	if core_manager.has_signal("turn_state_changed"):
		core_manager.connect("turn_state_changed", Callable(self, "_on_core_turn_state_changed"))
	if core_manager.has_signal("property_purchased"):
		core_manager.connect("property_purchased", Callable(self, "_on_core_property_purchased"))
	if core_manager.has_signal("match_finished"):
		core_manager.connect("match_finished", Callable(self, "_on_core_match_finished"))
	_bound_core_signals = true

func _on_core_turn_state_changed(state: int, _player_id: int, round_number: int) -> void:
	_last_core_state = state
	_last_core_round = round_number

func _on_core_property_purchased(_player_id: int, _tile_index: int, _price: int) -> void:
	if _btn_deeds_jump != null:
		_btn_deeds_jump.tooltip_text = "Gerenciar escrituras, obras e hipotecas"

func _on_core_match_finished(_victory_info: Dictionary) -> void:
	if _btn_roll != null:
		_btn_roll.disabled = true

func _build_ui() -> void:
	_hud_root = Control.new()
	_hud_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hud_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_hud_root)

	# 1. Faixa Superior Mobile: Barra Rápida de Ícones + Cartão de Informações do Turno
	_mobile_top_panel = PanelContainer.new()
	var top_style: StyleBoxFlat = _make_panel_style("#0E1813", "#D4AF37", 12, 2)
	top_style.content_margin_left = 7.0
	top_style.content_margin_right = 7.0
	top_style.content_margin_top = 6.0
	top_style.content_margin_bottom = 6.0
	top_style.shadow_size = 10
	top_style.shadow_color = Color(0.0, 0.0, 0.0, 0.42)
	_mobile_top_panel.add_theme_stylebox_override("panel", top_style)
	_hud_root.add_child(_mobile_top_panel)

	var top_vbox: VBoxContainer = VBoxContainer.new()
	top_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_vbox.add_theme_constant_override("separation", 5)
	_mobile_top_panel.add_child(top_vbox)

	_board_quick_bar = PanelContainer.new()
	var qb_style: StyleBoxFlat = _make_panel_style("#122119", "#355443", 9, 1)
	qb_style.content_margin_left = 4.0
	qb_style.content_margin_right = 4.0
	qb_style.content_margin_top = 4.0
	qb_style.content_margin_bottom = 4.0
	_board_quick_bar.add_theme_stylebox_override("panel", qb_style)
	top_vbox.add_child(_board_quick_bar)

	var qb_top: HBoxContainer = HBoxContainer.new()
	qb_top.add_theme_constant_override("separation", 3)
	_board_quick_bar.add_child(qb_top)

	_mobile_qb_left_row = HBoxContainer.new()
	_mobile_qb_left_row.add_theme_constant_override("separation", 3)
	qb_top.add_child(_mobile_qb_left_row)

	var qb_sp: Control = Control.new()
	qb_sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	qb_top.add_child(qb_sp)

	_mobile_qb_right_row = HBoxContainer.new()
	_mobile_qb_right_row.add_theme_constant_override("separation", 3)
	qb_top.add_child(_mobile_qb_right_row)

	var qb_sz: float = 36.0
	var qb_fs: int = 13

	_btn_camera = Button.new()
	_btn_camera.tooltip_text = "Alternar 3D / 2D"
	_apply_button_theme(_btn_camera, "#183329", "#224A3B", "#12261F", "#2FA378", Color("#ECFFF5"), false, qb_sz, qb_fs, 2.0, true)
	_btn_camera.custom_minimum_size = Vector2(qb_sz, qb_sz)
	_apply_mobile_icon_button(_btn_camera, "cam_3d", "", Color("#ECFFF5"), 20)
	_btn_camera.pressed.connect(func() -> void: camera_toggle_requested.emit())
	_mobile_qb_left_row.add_child(_btn_camera)

	_btn_cam_follow = Button.new()
	_btn_cam_follow.tooltip_text = "Foco Automático no Peão"
	_apply_button_theme(_btn_cam_follow, "#1B362E", "#264C40", "#132620", "#52B788", Color("#D8FFE8"), false, qb_sz, qb_fs, 2.0, true)
	_btn_cam_follow.custom_minimum_size = Vector2(qb_sz, qb_sz)
	_apply_mobile_icon_button(_btn_cam_follow, "cam_follow", "", Color("#D8FFE8"), 20)
	_btn_cam_follow.pressed.connect(func() -> void: camera_follow_toggle_requested.emit())
	_mobile_qb_left_row.add_child(_btn_cam_follow)

	_btn_cam_reset = Button.new()
	_btn_cam_reset.tooltip_text = "Centralizar Tabuleiro"
	_apply_button_theme(_btn_cam_reset, "#1A2721", "#253830", "#121C17", "#4D695B", Color("#E6F0EA"), false, qb_sz, qb_fs, 2.0, true)
	_btn_cam_reset.custom_minimum_size = Vector2(qb_sz, qb_sz)
	_apply_mobile_icon_button(_btn_cam_reset, "cam_center", "", Color("#E6F0EA"), 19)
	_btn_cam_reset.pressed.connect(func() -> void: camera_reset_requested.emit())
	_mobile_qb_left_row.add_child(_btn_cam_reset)

	_btn_cam_rot_left = Button.new()
	_btn_cam_rot_left.tooltip_text = "Girar Tabuleiro -45°"
	_apply_button_theme(_btn_cam_rot_left, "#18251F", "#24372E", "#121B17", "#4D695B", Color("#E6F0EA"), true, qb_sz, 16, 2.0, true)
	_btn_cam_rot_left.custom_minimum_size = Vector2(qb_sz, qb_sz)
	_btn_cam_rot_left.text = "⟲"
	_btn_cam_rot_left.pressed.connect(func() -> void: camera_rotate_left_requested.emit())
	_mobile_qb_left_row.add_child(_btn_cam_rot_left)

	_btn_cam_rot_right = Button.new()
	_btn_cam_rot_right.tooltip_text = "Girar Tabuleiro +45°"
	_apply_button_theme(_btn_cam_rot_right, "#18251F", "#24372E", "#121B17", "#4D695B", Color("#E6F0EA"), true, qb_sz, 16, 2.0, true)
	_btn_cam_rot_right.custom_minimum_size = Vector2(qb_sz, qb_sz)
	_btn_cam_rot_right.text = "⟳"
	_btn_cam_rot_right.pressed.connect(func() -> void: camera_rotate_right_requested.emit())
	_mobile_qb_left_row.add_child(_btn_cam_rot_right)

	_btn_zoom_out = Button.new()
	_btn_zoom_out.tooltip_text = "Afastar Câmera"
	_apply_button_theme(_btn_zoom_out, "#18251F", "#24372E", "#121B17", "#4D695B", Color("#E6F0EA"), true, qb_sz, qb_fs, 2.0, true)
	_btn_zoom_out.custom_minimum_size = Vector2(qb_sz, qb_sz)
	_apply_mobile_icon_button(_btn_zoom_out, "zoom_out", "", Color("#E6F0EA"), 19)
	_btn_zoom_out.pressed.connect(func() -> void: camera_zoom_out_requested.emit())
	_mobile_qb_left_row.add_child(_btn_zoom_out)

	_btn_zoom_in = Button.new()
	_btn_zoom_in.tooltip_text = "Aproximar Câmera"
	_apply_button_theme(_btn_zoom_in, "#18251F", "#24372E", "#121B17", "#4D695B", Color("#E6F0EA"), true, qb_sz, qb_fs, 2.0, true)
	_btn_zoom_in.custom_minimum_size = Vector2(qb_sz, qb_sz)
	_apply_mobile_icon_button(_btn_zoom_in, "zoom_in", "", Color("#E6F0EA"), 19)
	_btn_zoom_in.pressed.connect(func() -> void: camera_zoom_in_requested.emit())
	_mobile_qb_left_row.add_child(_btn_zoom_in)

	_btn_help = Button.new()
	_btn_help.tooltip_text = "Guia Rápido"
	_apply_button_theme(_btn_help, "#1A2721", "#253830", "#121C17", "#4D695B", Color("#E6F0EA"), false, qb_sz, qb_fs, 2.0, true)
	_btn_help.custom_minimum_size = Vector2(qb_sz, qb_sz)
	_apply_mobile_icon_button(_btn_help, "help", "", Color("#E6F0EA"), 19)
	_btn_help.pressed.connect(show_help_modal)
	_mobile_qb_right_row.add_child(_btn_help)

	_btn_settings = Button.new()
	_btn_settings.tooltip_text = "Ajustes"
	_apply_button_theme(_btn_settings, "#1A2923", "#253B32", "#121E19", "#C9A227", Color("#F8E5A8"), false, qb_sz, qb_fs, 2.0, true)
	_btn_settings.custom_minimum_size = Vector2(qb_sz, qb_sz)
	_apply_mobile_icon_button(_btn_settings, "settings", "", Color("#F8E5A8"), 19)
	_btn_settings.pressed.connect(show_settings_modal)
	_mobile_qb_right_row.add_child(_btn_settings)

	_btn_sound = Button.new()
	_btn_sound.tooltip_text = "Som"
	_btn_sound.pressed.connect(func() -> void: _set_global_pref("audio_enabled", not bool(_prefs_cache.get("audio_enabled", true))))
	_mobile_qb_right_row.add_child(_btn_sound)
	_refresh_sound_button()

	_btn_pause = Button.new()
	_btn_pause.tooltip_text = "Menu da Partida"
	_apply_button_theme(_btn_pause, "#1E2A24", "#2C3E35", "#151F1A", "#8B7432", Color("#F8E5A8"), false, qb_sz, qb_fs, 2.0, true)
	_btn_pause.custom_minimum_size = Vector2(qb_sz, qb_sz)
	_apply_mobile_icon_button(_btn_pause, "menu", "", Color("#F8E5A8"), 19)
	_btn_pause.pressed.connect(show_pause_modal)
	_mobile_qb_right_row.add_child(_btn_pause)

	# Faixa de Status da Mesa (T7) + Cartão de Informações do Turno integrado ao Topo!
	_build_table_status_strip(top_vbox)
	if _status_round_label != null:
		_status_round_label.add_theme_font_size_override("font_size", 15)
	if _status_season_label != null:
		_status_season_label.add_theme_font_size_override("font_size", 14)
	if _status_houses_label != null:
		_status_houses_label.add_theme_font_size_override("font_size", 14)
	if _status_hotels_label != null:
		_status_hotels_label.add_theme_font_size_override("font_size", 14)
	if _status_next_event_label != null:
		_status_next_event_label.add_theme_font_size_override("font_size", 14)
	_build_hero_zone(top_vbox)

	# 1B. Toast Mobile Compacto sobre a borda superior do Tabuleiro Central
	_toast_panel = PanelContainer.new()
	_toast_panel.visible = false
	_toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_style = _make_panel_style("#12231B", "#E9C46A", 11, 1)
	_toast_style.bg_color = Color(0.06, 0.12, 0.09, 0.94)
	_toast_style.content_margin_left = 12.0
	_toast_style.content_margin_right = 12.0
	_toast_style.content_margin_top = 6.0
	_toast_style.content_margin_bottom = 6.0
	_toast_style.shadow_size = 10
	_toast_style.shadow_color = Color(0.0, 0.0, 0.0, 0.45)
	_toast_panel.add_theme_stylebox_override("panel", _toast_style)
	_hud_root.add_child(_toast_panel)

	var toast_vb: VBoxContainer = VBoxContainer.new()
	toast_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast_vb.add_theme_constant_override("separation", 2)
	_toast_panel.add_child(toast_vb)

	_toast_title_label = Label.new()
	_toast_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_title_label.clip_text = true
	_toast_title_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _bold_font != null:
		_toast_title_label.add_theme_font_override("font", _bold_font)
	_toast_title_label.add_theme_font_size_override("font_size", 14)
	_toast_title_label.add_theme_color_override("font_color", Color("#F8D568"))
	toast_vb.add_child(_toast_title_label)

	_toast_detail_label = Label.new()
	_toast_detail_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_detail_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_toast_detail_label.max_lines_visible = 2
	_toast_detail_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_toast_detail_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_detail_label.add_theme_font_size_override("font_size", 12)
	_toast_detail_label.add_theme_color_override("font_color", Color("#E8F2EC"))
	toast_vb.add_child(_toast_detail_label)

	# 2. Painel Inferior Mobile (Comandos em Baixo: Abas Compactas + Dock do Polegar)
	_side_panel = PanelContainer.new()
	var side_style: StyleBoxFlat = _make_panel_style("#0F1813", "#D4AF37", 14, 2)
	side_style.shadow_size = 12
	side_style.shadow_color = Color(0.0, 0.0, 0.0, 0.45)
	_side_panel.add_theme_stylebox_override("panel", side_style)
	_hud_root.add_child(_side_panel)

	var margin: MarginContainer = MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	margin.add_theme_constant_override("margin_left", 8)
	margin.add_theme_constant_override("margin_right", 8)
	margin.add_theme_constant_override("margin_top", 7)
	margin.add_theme_constant_override("margin_bottom", 7)
	_side_panel.add_child(margin)

	var root_vbox: VBoxContainer = VBoxContainer.new()
	root_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vbox.add_theme_constant_override("separation", 6)
	margin.add_child(root_vbox)

	_build_strategic_info_panel(root_vbox)
	if _strategic_toggle_btn != null:
		_strategic_toggle_btn.custom_minimum_size = Vector2(0.0, UIStyleTokens.TOUCH_MIN_HEIGHT)
		_strategic_toggle_btn.add_theme_font_size_override("font_size", 14)
	if _strategic_panel != null and _strategic_body != null and _strategic_body.get_parent() != null:
		var st_parent: Node = _strategic_body.get_parent()
		_mobile_strategic_scroll = ScrollContainer.new()
		_mobile_strategic_scroll.visible = _strategic_expanded
		_mobile_strategic_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_mobile_strategic_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
		_mobile_strategic_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		_mobile_strategic_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
		UIStyleTokens.configure_touch_scroll(_mobile_strategic_scroll)
		st_parent.remove_child(_strategic_body)
		st_parent.add_child(_mobile_strategic_scroll)
		_mobile_strategic_scroll.add_child(_strategic_body)
		_strategic_body.visible = true
	_build_tabs_zone(root_vbox)
	_build_action_dock_zone(root_vbox)

func _toggle_strategic_panel() -> void:
	super._toggle_strategic_panel()
	if _mobile_strategic_scroll != null:
		_mobile_strategic_scroll.visible = _strategic_expanded
	if _strategic_body != null:
		_strategic_body.visible = true
	if _mobile_tabs_bar != null:
		_mobile_tabs_bar.visible = not _strategic_expanded
	if _mobile_tab_frame != null:
		_mobile_tab_frame.visible = not _strategic_expanded
	if _strategic_panel != null:
		_strategic_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL if _strategic_expanded else Control.SIZE_SHRINK_BEGIN

func _build_hero_zone(parent: VBoxContainer) -> void:
	_status_card = PanelContainer.new()
	_status_card_style = _make_panel_style("#15251D", "#D4AF37", 11, 2)
	_status_card.add_theme_stylebox_override("panel", _status_card_style)
	parent.add_child(_status_card)

	var st_margin: MarginContainer = MarginContainer.new()
	st_margin.add_theme_constant_override("margin_left", 9)
	st_margin.add_theme_constant_override("margin_right", 9)
	st_margin.add_theme_constant_override("margin_top", 7)
	st_margin.add_theme_constant_override("margin_bottom", 7)
	_status_card.add_child(st_margin)

	var hero_shell: HBoxContainer = HBoxContainer.new()
	hero_shell.add_theme_constant_override("separation", 8)
	st_margin.add_child(hero_shell)

	var accent: Panel = Panel.new()
	accent.custom_minimum_size = Vector2(5.0, 0.0)
	accent.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_hero_accent_style = StyleBoxFlat.new()
	_hero_accent_style.bg_color = Color("#FFCA3A")
	_hero_accent_style.set_corner_radius_all(3)
	accent.add_theme_stylebox_override("panel", _hero_accent_style)
	hero_shell.add_child(accent)

	var hero_vbox: VBoxContainer = VBoxContainer.new()
	hero_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hero_vbox.add_theme_constant_override("separation", 4)
	hero_shell.add_child(hero_vbox)

	_build_net_identity_bar_contents(hero_vbox)

	var top_row: HBoxContainer = HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 8)
	top_row.alignment = BoxContainer.ALIGNMENT_CENTER
	hero_vbox.add_child(top_row)

	var avatar_frame: PanelContainer = PanelContainer.new()
	avatar_frame.custom_minimum_size = Vector2(42.0, 42.0)
	_hero_avatar_frame_style = _make_panel_style("#0D1611", "#FFCA3A", 10, 2)
	_hero_avatar_frame_style.content_margin_left = 3.0
	_hero_avatar_frame_style.content_margin_right = 3.0
	_hero_avatar_frame_style.content_margin_top = 3.0
	_hero_avatar_frame_style.content_margin_bottom = 3.0
	avatar_frame.add_theme_stylebox_override("panel", _hero_avatar_frame_style)
	top_row.add_child(avatar_frame)

	_hero_avatar_tex = TextureRect.new()
	_hero_avatar_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_hero_avatar_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	avatar_frame.add_child(_hero_avatar_tex)

	var id_vbox: VBoxContainer = VBoxContainer.new()
	id_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	id_vbox.add_theme_constant_override("separation", 2)
	top_row.add_child(id_vbox)

	var name_cash_row: HBoxContainer = HBoxContainer.new()
	name_cash_row.add_theme_constant_override("separation", 6)
	id_vbox.add_child(name_cash_row)

	_hero_name_label = Label.new()
	_hero_name_label.text = "Aguardando..."
	_hero_name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hero_name_label.clip_text = true
	if _bold_font != null:
		_hero_name_label.add_theme_font_override("font", _bold_font)
	_hero_name_label.add_theme_font_size_override("font_size", 16)
	_hero_name_label.add_theme_color_override("font_color", Color("#FFFDF5"))
	name_cash_row.add_child(_hero_name_label)

	_hero_money_label = Label.new()
	_hero_money_label.text = "P$ 2.558"
	_hero_money_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	if _bold_font != null:
		_hero_money_label.add_theme_font_override("font", _bold_font)
	_hero_money_label.add_theme_font_size_override("font_size", 17)
	_hero_money_label.add_theme_color_override("font_color", Color("#7BF1A8"))
	name_cash_row.add_child(_hero_money_label)

	var meta_row: HBoxContainer = HBoxContainer.new()
	meta_row.add_theme_constant_override("separation", 5)
	id_vbox.add_child(meta_row)

	var phase_badge: PanelContainer = PanelContainer.new()
	_hero_phase_badge_style = _make_panel_style("#1E4736", "#52B788", 5, 1)
	_hero_phase_badge_style.content_margin_left = 6.0
	_hero_phase_badge_style.content_margin_right = 6.0
	_hero_phase_badge_style.content_margin_top = 1.0
	_hero_phase_badge_style.content_margin_bottom = 1.0
	phase_badge.add_theme_stylebox_override("panel", _hero_phase_badge_style)
	meta_row.add_child(phase_badge)

	_hero_phase_label = Label.new()
	_hero_phase_label.text = "ROLAR"
	if _bold_font != null:
		_hero_phase_label.add_theme_font_override("font", _bold_font)
	_hero_phase_label.add_theme_font_size_override("font_size", 10)
	_hero_phase_label.add_theme_color_override("font_color", Color("#E8FFF2"))
	phase_badge.add_child(_hero_phase_label)

	_hero_pawn_name_label = Label.new()
	_hero_pawn_name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hero_pawn_name_label.clip_text = true
	_hero_pawn_name_label.add_theme_font_size_override("font_size", 11)
	_hero_pawn_name_label.add_theme_color_override("font_color", Color("#BDD3C6"))
	meta_row.add_child(_hero_pawn_name_label)
	_round_badge = null
	_round_label = null
	_bank_label = null

	var tile_box: PanelContainer = PanelContainer.new()
	var tile_style: StyleBoxFlat = _make_panel_style("#0B1410", "#263B30", 8, 1)
	tile_style.content_margin_left = 8.0
	tile_style.content_margin_right = 8.0
	tile_style.content_margin_top = 4.0
	tile_style.content_margin_bottom = 4.0
	tile_box.add_theme_stylebox_override("panel", tile_style)
	hero_vbox.add_child(tile_box)

	_tile_info_label = Label.new()
	_tile_info_label.text = "Casa atual: -"
	_tile_info_label.add_theme_font_size_override("font_size", 12)
	_tile_info_label.add_theme_color_override("font_color", Color("#EFF6F2"))
	_tile_info_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tile_box.add_child(_tile_info_label)

	_ticker_panel = null
	_ticker_hdr_label = null
	_ticker_label = null

	_mission_bar = PanelContainer.new()
	_mission_bar.visible = false
	_mission_bar_style = _make_panel_style("#182112", "#D4AF37", 7, 1)
	_mission_bar_style.content_margin_left = 8.0
	_mission_bar_style.content_margin_right = 8.0
	_mission_bar_style.content_margin_top = 3.0
	_mission_bar_style.content_margin_bottom = 3.0
	_mission_bar.add_theme_stylebox_override("panel", _mission_bar_style)
	hero_vbox.add_child(_mission_bar)

	_mission_label = Label.new()
	_mission_label.text = ""
	_mission_label.add_theme_font_size_override("font_size", 11)
	_mission_label.add_theme_color_override("font_color", Color("#F6DF8F"))
	_mission_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_mission_bar.add_child(_mission_label)

func _build_tabs_zone(parent: VBoxContainer) -> void:
	_mobile_tabs_bar = HBoxContainer.new()
	_mobile_tabs_bar.add_theme_constant_override("separation", 6)
	parent.add_child(_mobile_tabs_bar)

	_tab_buttons.clear()
	for i: int in range(2):
		var t_btn: Button = Button.new()
		t_btn.text = "Estanceiros" if i == 0 else "Diário"
		t_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var tab_idx: int = i
		t_btn.pressed.connect(func() -> void: _switch_tab(tab_idx))
		_mobile_tabs_bar.add_child(t_btn)
		_tab_buttons.append(t_btn)

	_mobile_tab_frame = PanelContainer.new()
	_mobile_tab_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_mobile_tab_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_mobile_tab_frame.clip_contents = true
	var tf_style: StyleBoxFlat = _make_panel_style("#131D18", "#273B30", 11, 1)
	tf_style.content_margin_left = 8.0
	tf_style.content_margin_right = 8.0
	tf_style.content_margin_top = 8.0
	tf_style.content_margin_bottom = 8.0
	_mobile_tab_frame.add_theme_stylebox_override("panel", tf_style)
	parent.add_child(_mobile_tab_frame)

	_tab_panels.clear()

	# Aba 0 Mobile: 100% dedicada à lista de Estanceiros (sem caixa vazia embaixo!)
	var players_tab: VBoxContainer = VBoxContainer.new()
	players_tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	players_tab.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_mobile_tab_frame.add_child(players_tab)
	_tab_panels.append(players_tab)

	var players_scroll: ScrollContainer = ScrollContainer.new()
	players_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	players_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	players_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	players_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	players_tab.add_child(players_scroll)

	_players_box = VBoxContainer.new()
	_players_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_players_box.add_theme_constant_override("separation", 6)
	players_scroll.add_child(_players_box)

	# Aba 1 Mobile: Diário com Filtros Rápidos
	var log_tab: VBoxContainer = VBoxContainer.new()
	log_tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	log_tab.size_flags_vertical = Control.SIZE_EXPAND_FILL
	log_tab.add_theme_constant_override("separation", 6)
	log_tab.visible = false
	_mobile_tab_frame.add_child(log_tab)
	_tab_panels.append(log_tab)

	var log_filter_row: HBoxContainer = HBoxContainer.new()
	log_filter_row.add_theme_constant_override("separation", 4)
	log_tab.add_child(log_filter_row)

	_log_filter_btns.clear()
	for spec: Array in [["all", "Tudo"], ["trades", "Negócios"], ["auctions", "Leilões"], ["cards", "Cartas"]]:
		var lf_key: String = str(spec[0])
		var lf_btn: Button = Button.new()
		lf_btn.text = str(spec[1])
		lf_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lf_btn.pressed.connect(func() -> void: _set_log_filter(lf_key))
		log_filter_row.add_child(lf_btn)
		_log_filter_btns[lf_key] = lf_btn
	_refresh_log_filter_buttons()

	_log_scroll = ScrollContainer.new()
	_log_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_log_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_log_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_log_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	log_tab.add_child(_log_scroll)

	_log_label = Label.new()
	_log_label.text = ""
	_log_label.add_theme_font_size_override("font_size", 13)
	_log_label.add_theme_color_override("font_color", Color("#DDE8E1"))
	_log_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_log_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_log_scroll.add_child(_log_label)

func _build_action_dock_zone(parent: VBoxContainer) -> void:
	_dock_card = PanelContainer.new()
	_dock_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_dock_card.size_flags_vertical = Control.SIZE_SHRINK_END
	var dk_style: StyleBoxFlat = _make_panel_style("#14211A", "#324A3D", 12, 1)
	dk_style.content_margin_left = 8.0
	dk_style.content_margin_right = 8.0
	dk_style.content_margin_top = 8.0
	dk_style.content_margin_bottom = 8.0
	_dock_card.add_theme_stylebox_override("panel", dk_style)
	parent.add_child(_dock_card)

	var dock_vbox: VBoxContainer = VBoxContainer.new()
	dock_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dock_vbox.add_theme_constant_override("separation", 6)
	_dock_card.add_child(dock_vbox)

	_bot_banner = PanelContainer.new()
	_bot_banner.visible = false
	var bb_style: StyleBoxFlat = _make_panel_style("#132833", "#4EA8DE", 10, 1)
	bb_style.content_margin_left = 10.0
	bb_style.content_margin_right = 10.0
	bb_style.content_margin_top = 12.0
	bb_style.content_margin_bottom = 12.0
	_bot_banner.add_theme_stylebox_override("panel", bb_style)
	dock_vbox.add_child(_bot_banner)

	_bot_banner_label = Label.new()
	_bot_banner_label.text = "Turno do Bot..."
	_bot_banner_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if _bold_font != null:
		_bot_banner_label.add_theme_font_override("font", _bold_font)
	_bot_banner_label.add_theme_font_size_override("font_size", 15)
	_bot_banner_label.add_theme_color_override("font_color", Color("#9BE0FF"))
	_bot_banner.add_child(_bot_banner_label)

	_human_dock_vbox = VBoxContainer.new()
	_human_dock_vbox.add_theme_constant_override("separation", 6)
	dock_vbox.add_child(_human_dock_vbox)

	_jail_row = HBoxContainer.new()
	_jail_row.add_theme_constant_override("separation", 6)
	_jail_row.visible = false
	_human_dock_vbox.add_child(_jail_row)

	_btn_bail = Button.new()
	_btn_bail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_apply_button_theme(_btn_bail, "#4D371F", "#6B4D2B", "#382716", "#E9C46A", Color("#FFF3D1"), false, 40.0, 13, 8.0, true)
	_btn_bail.pressed.connect(func() -> void: bail_pressed.emit())
	_jail_row.add_child(_btn_bail)

	_btn_jail_card = Button.new()
	_btn_jail_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_apply_button_theme(_btn_jail_card, "#1D4540", "#275E57", "#14312D", "#4EA8DE", Color.WHITE, false, 40.0, 13, 8.0, true)
	_btn_jail_card.pressed.connect(func() -> void: use_jail_card_pressed.emit())
	_jail_row.add_child(_btn_jail_card)

	_primary_action_row = HBoxContainer.new()
	_primary_action_row.add_theme_constant_override("separation", 8)
	_human_dock_vbox.add_child(_primary_action_row)

	var prim_h: float = 50.0
	var prim_fs: int = 16

	_btn_roll = Button.new()
	_btn_roll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_apply_button_theme(_btn_roll, "#E5BE52", "#F6D472", "#CCA53A", "#FFF2C6", Color("#101713"), true, prim_h, prim_fs, 10.0, true)
	_apply_mobile_icon_button(_btn_roll, "dice", "Rolar", Color("#101713"), 26)
	_btn_roll.pressed.connect(func() -> void: roll_pressed.emit())
	_primary_action_row.add_child(_btn_roll)

	_btn_buy = Button.new()
	_btn_buy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_buy.size_flags_stretch_ratio = 1.4
	_apply_button_theme(_btn_buy, "#248762", "#2FA87B", "#1A6649", "#A8FF78", Color.WHITE, true, prim_h, prim_fs, 8.0, true)
	_apply_mobile_icon_button(_btn_buy, "buy", "Comprar", Color.WHITE, 24)
	_btn_buy.pressed.connect(func() -> void: buy_pressed.emit())
	_primary_action_row.add_child(_btn_buy)

	_btn_decline = Button.new()
	_btn_decline.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_decline.size_flags_stretch_ratio = 0.7
	_apply_button_theme(_btn_decline, "#3A4840", "#4C5E54", "#2B3630", "#E9C46A", Color("#F5F9F6"), false, prim_h, 14, 8.0, true)
	_apply_mobile_icon_button(_btn_decline, "decline", "", Color("#F5F9F6"), 24)
	_btn_decline.pressed.connect(func() -> void: decline_buy_pressed.emit())
	_primary_action_row.add_child(_btn_decline)

	_btn_end_turn = Button.new()
	_btn_end_turn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_apply_button_theme(_btn_end_turn, "#227557", "#2C946E", "#185740", "#A8FF78", Color.WHITE, true, prim_h, prim_fs, 10.0, true)
	_apply_mobile_icon_button(_btn_end_turn, "end_turn", "Passar", Color.WHITE, 24)
	_btn_end_turn.pressed.connect(func() -> void: end_turn_pressed.emit())
	_primary_action_row.add_child(_btn_end_turn)

	_secondary_action_row = HBoxContainer.new()
	_secondary_action_row.add_theme_constant_override("separation", 6)
	_human_dock_vbox.add_child(_secondary_action_row)

	var sec_h: float = UIStyleTokens.TOUCH_MIN_HEIGHT

	_btn_trade_open = Button.new()
	_btn_trade_open.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_apply_button_theme(_btn_trade_open, "#1B3345", "#264861", "#142633", "#4EA8DE", Color("#E4F5FF"), false, sec_h, 13, 8.0, true)
	_apply_mobile_icon_button(_btn_trade_open, "trade", "", Color("#E4F5FF"), 24)
	_btn_trade_open.pressed.connect(show_trade_modal)
	_secondary_action_row.add_child(_btn_trade_open)

	_btn_cart_open = Button.new()
	_btn_cart_open.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_apply_button_theme(_btn_cart_open, "#1D3B2F", "#285241", "#132920", "#52B788", Color("#E8FFF2"), false, sec_h, 13, 8.0, true)
	_apply_mobile_icon_button(_btn_cart_open, "build", "Obras", Color("#E8FFF2"), 22)
	_btn_cart_open.pressed.connect(func() -> void: show_construction_cart_modal(""))
	_secondary_action_row.add_child(_btn_cart_open)

	_btn_deeds_jump = Button.new()
	_btn_deeds_jump.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_apply_button_theme(_btn_deeds_jump, "#1B2E25", "#254033", "#13211A", "#52B788", Color("#E9F5EE"), false, sec_h, 13, 8.0, true)
	_apply_mobile_icon_button(_btn_deeds_jump, "deeds", "(0)", Color("#E9F5EE"), 22)
	_btn_deeds_jump.pressed.connect(func() -> void:
		if _cached_active_pid >= 0:
			player_inspected.emit(_cached_active_pid)
	)
	_secondary_action_row.add_child(_btn_deeds_jump)
	UIStyleTokens.configure_all_touch_scrolls(self)

func _update_responsive_layout() -> void:
	if _side_panel == null:
		return
	var vp_size: Vector2 = _get_effective_viewport_size()
	if vp_size.x < 320.0 or vp_size.y < 240.0:
		return
	_last_layout_vp_size = vp_size

	var pad: float = 8.0
	var gap: float = 8.0
	var is_portrait: bool = _is_portrait_mobile()
	var usable_h: float = maxf(300.0, vp_size.y - pad * 2.0)

	if is_portrait:
		var board_w: float = maxf(300.0, vp_size.x - pad * 2.0)
		var top_h: float = 166.0
		if _mobile_top_panel != null:
			_mobile_top_panel.anchor_left = 0.0
			_mobile_top_panel.anchor_right = 1.0
			_mobile_top_panel.anchor_top = 0.0
			_mobile_top_panel.anchor_bottom = 0.0
			_mobile_top_panel.offset_left = pad
			_mobile_top_panel.offset_right = -pad
			_mobile_top_panel.offset_top = pad
			top_h = clampf(_mobile_top_panel.get_combined_minimum_size().y, 138.0, vp_size.y * 0.29)
			_mobile_top_panel.offset_bottom = pad + top_h
			_mobile_top_panel.custom_minimum_size = Vector2(board_w, 0.0)
		var board_top: float = pad + top_h + gap
		var is_puzzle_active: bool = bool(_cached_puzzle.get("is_puzzle_mode", false))
		var bottom_h: float = clampf(vp_size.y * 0.34, 290.0, 380.0) if is_puzzle_active else clampf(vp_size.y * 0.285, 248.0, 340.0)
		var board_h: float = maxf(260.0 if is_puzzle_active else 280.0, vp_size.y - board_top - bottom_h - gap - pad)
		var panel_top: float = board_top + board_h + gap

		_last_board_rect = Rect2(Vector2(pad, board_top), Vector2(board_w, board_h))
		_side_panel.anchor_left = 0.0
		_side_panel.anchor_right = 1.0
		_side_panel.anchor_top = 0.0
		_side_panel.anchor_bottom = 1.0
		_side_panel.offset_left = pad
		_side_panel.offset_right = -pad
		_side_panel.offset_top = panel_top
		_side_panel.offset_bottom = -pad
		_side_panel.custom_minimum_size = Vector2(board_w, bottom_h)
	else:
		var panel_w: float = clampf(vp_size.x * 0.34, 300.0, 480.0)
		var board_w: float = maxf(320.0, vp_size.x - pad * 2.0 - gap - panel_w)
		_last_board_rect = Rect2(Vector2(pad, pad), Vector2(board_w, usable_h))
		if _mobile_top_panel != null:
			_mobile_top_panel.offset_left = pad
			_mobile_top_panel.offset_right = pad + board_w
			_mobile_top_panel.offset_top = pad
			_mobile_top_panel.offset_bottom = pad + 148.0
		_side_panel.anchor_left = 1.0
		_side_panel.anchor_right = 1.0
		_side_panel.anchor_top = 0.0
		_side_panel.anchor_bottom = 1.0
		_side_panel.offset_left = -(pad + panel_w)
		_side_panel.offset_right = -pad
		_side_panel.offset_top = pad
		_side_panel.offset_bottom = -pad
		_side_panel.custom_minimum_size = Vector2(panel_w, 0.0)

	# Dimensionamento proporcional para todos os modais mobile (sem corte nem vazamento lateral)
	var modal_w: float = clampf(vp_size.x * 0.93, 300.0, 514.0 if is_portrait else 560.0)
	var max_scr_h: float = clampf(vp_size.y * 0.54, 220.0, 600.0)
	if _settings_card != null:
		_settings_card.custom_minimum_size = Vector2(modal_w, 0.0)
	if _settings_scroll != null:
		_settings_scroll.custom_minimum_size = Vector2(0.0, max_scr_h)
	if _portfolio_card != null:
		_portfolio_card.custom_minimum_size = Vector2(modal_w, 0.0)
	if _portfolio_scroll != null:
		_portfolio_scroll.custom_minimum_size = Vector2(0.0, clampf(vp_size.y * 0.46, 200.0, 500.0))
	if _cart_card != null:
		_cart_card.custom_minimum_size = Vector2(modal_w, 0.0)
	if _cart_scroll != null:
		_cart_scroll.custom_minimum_size = Vector2(0.0, clampf(vp_size.y * 0.46, 200.0, 500.0))
	_layout_deed_modal()
	_layout_victory_modal()
	if _trade_card != null:
		_trade_card.custom_minimum_size = Vector2(modal_w, 0.0)
	if _help_card != null:
		_help_card.custom_minimum_size = Vector2(modal_w, 0.0)
	if _help_scroll != null:
		_help_scroll.custom_minimum_size = Vector2(0.0, clampf(vp_size.y * 0.52, 220.0, 540.0))
	if _trophies_card != null:
		_trophies_card.custom_minimum_size = Vector2(modal_w, 0.0)
	if _trophies_scroll != null:
		_trophies_scroll.custom_minimum_size = Vector2(0.0, clampf(vp_size.y * 0.48, 210.0, 500.0))
	if _chance_card != null:
		_chance_card.custom_minimum_size = Vector2(modal_w, 0.0)
	if _tutorial_card != null:
		_tutorial_card.custom_minimum_size = Vector2(clampf(vp_size.x * 0.91, 300.0, 508.0), 0.0)

	_layout_event_toast()
	_layout_spectator_hud()
	_layout_puzzle_hud()
	if _floating_spawner != null and is_instance_valid(_floating_spawner):
		_floating_spawner.call("set_fallback_rect", _last_board_rect)
	board_layout_updated.emit(_last_board_rect)

func refresh_hud(
	players: Array[Dictionary],
	current_idx: int,
	tiles: Array[Dictionary],
	player_colors: Dictionary[int, Color],
	state_name: String,
	tile_info: String,
	houses_left: int,
	hotels_left: int,
	is_bot_turn: bool,
	primary_action: String,
	can_roll: bool,
	can_buy: bool,
	buy_label: String,
	can_decline: bool,
	can_bail: bool,
	bail_label: String,
	can_use_jail_card: bool,
	jail_card_label: String,
	owned_options: Array[Dictionary],
	selected_tile_idx: int,
	can_build: bool,
	build_label: String,
	can_sell_building: bool,
	sell_building_label: String,
	can_mortgage: bool,
	mortgage_label: String,
	can_trade: bool,
	can_end: bool
) -> void:
	super.refresh_hud(
		players, current_idx, tiles, player_colors, state_name, tile_info,
		houses_left, hotels_left, is_bot_turn, primary_action,
		can_roll, can_buy, buy_label, can_decline, can_bail, bail_label,
		can_use_jail_card, jail_card_label, owned_options, selected_tile_idx,
		can_build, build_label, can_sell_building, sell_building_label,
		can_mortgage, mortgage_label, can_trade, can_end
	)
	if _cached_is_local_spectator:
		if _human_dock_vbox != null:
			_human_dock_vbox.visible = false
		if _bot_banner != null:
			_bot_banner.visible = false
		if _dock_card != null:
			_dock_card.visible = false
	if _btn_cart_open != null and not _cached_is_local_spectator:
		_apply_mobile_icon_button(_btn_cart_open, "build", "Obras", Color("#E8FFF2"), 22)
	_apply_puzzle_mobile_dock_ergonomics(bool(_cached_puzzle.get("is_puzzle_mode", false)))

func _layout_event_toast() -> void:
	if _toast_panel == null:
		return
	var board_w: float = maxf(280.0, _last_board_rect.size.x)
	var toast_w: float = clampf(board_w * 0.90, 260.0, 500.0)
	var inner_w: float = maxf(220.0, toast_w - 24.0)
	if _toast_title_label != null:
		_toast_title_label.custom_minimum_size = Vector2(inner_w, 0.0)
	if _toast_detail_label != null:
		_toast_detail_label.custom_minimum_size = Vector2(inner_w, 0.0)
	_toast_panel.custom_minimum_size = Vector2(toast_w, 0.0)
	_toast_panel.size = Vector2(toast_w, 0.0)
	_toast_panel.reset_size()
	var final_w: float = maxf(toast_w, _toast_panel.size.x)
	_toast_panel.position = Vector2(
		_last_board_rect.position.x + (board_w - final_w) * 0.5,
		_last_board_rect.position.y + 8.0
	)

func push_log(msg: String) -> void:
	if _log_label == null:
		return
	_log_entries.append({"text": msg, "cat": _classify_log_msg(msg)})
	if _log_entries.size() > 64:
		_log_entries = _log_entries.slice(_log_entries.size() - 64, _log_entries.size())
	_render_filtered_log()
	if _ticker_label != null:
		_ticker_label.text = msg
	call_deferred("_scroll_log_to_bottom")

func _refresh_cam_follow_button() -> void:
	if _btn_cam_follow == null:
		return
	var qb_sz: float = 36.0
	if _cached_is_2d_cam:
		_btn_cam_follow.disabled = true
		_btn_cam_follow.custom_minimum_size = Vector2(qb_sz, qb_sz)
		_apply_mobile_icon_button(_btn_cam_follow, "cam_follow", "", Color("#869E90"), 19)
	else:
		_btn_cam_follow.disabled = false
		if _cached_cam_follow:
			_apply_button_theme(_btn_cam_follow, "#1B362E", "#264C40", "#132620", "#52B788", Color("#D8FFE8"), false, qb_sz, 13, 2.0, true)
			_btn_cam_follow.custom_minimum_size = Vector2(qb_sz, qb_sz)
			_apply_mobile_icon_button(_btn_cam_follow, "cam_follow", "", Color("#D8FFE8"), 20)
		else:
			_apply_button_theme(_btn_cam_follow, "#202A25", "#2B3A33", "#161E1A", "#5A6F64", Color("#BFD1C7"), false, qb_sz, 13, 2.0, true)
			_btn_cam_follow.custom_minimum_size = Vector2(qb_sz, qb_sz)
			_apply_mobile_icon_button(_btn_cam_follow, "cam_follow", "", Color("#94A99D"), 19)

func _refresh_sound_button() -> void:
	if _btn_sound == null:
		return
	var qb_sz: float = 36.0
	var audio_on: bool = bool(_prefs_cache.get("audio_enabled", true))
	if audio_on:
		_apply_button_theme(_btn_sound, "#1B362E", "#264C40", "#132620", "#52B788", Color("#D8FFE8"), false, qb_sz, 13, 2.0, true)
		_btn_sound.custom_minimum_size = Vector2(qb_sz, qb_sz)
		_apply_mobile_icon_button(_btn_sound, "sound_on", "", Color("#D8FFE8"), 19)
	else:
		_apply_button_theme(_btn_sound, "#2B1E1E", "#3B2828", "#1E1414", "#A44A4A", Color("#F5C2C2"), false, qb_sz, 13, 2.0, true)
		_btn_sound.custom_minimum_size = Vector2(qb_sz, qb_sz)
		_apply_mobile_icon_button(_btn_sound, "sound_off", "", Color("#F5C2C2"), 19)

func _switch_tab(tab_idx: int) -> void:
	_active_tab = clampi(tab_idx, 0, _tab_panels.size() - 1)
	for i: int in range(_tab_panels.size()):
		_tab_panels[i].visible = (i == _active_tab)
	for i: int in range(_tab_buttons.size()):
		if i == _active_tab:
			_apply_button_theme(_tab_buttons[i], "#234938", "#2C5C47", "#1A372A", "#E9C46A", Color("#FFF6D6"), true, 36.0, 13, 8.0, true)
		else:
			_apply_button_theme(_tab_buttons[i], "#15211B", "#1E2E26", "#101914", "#2B4035", Color("#A7BDB0"), false, 36.0, 13, 8.0, false)
