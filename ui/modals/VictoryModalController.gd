class_name VictoryModalController
extends RefCounted

const PlatformProfileAdapter = preload("res://ui/shared/PlatformProfileAdapter.gd")
const UIStyleTokens = preload("res://ui/shared/UIStyleTokens.gd")
const NetWorthGraphClass = preload("res://ui/shared/NetWorthGraph.gd")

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


func build_modal(ctx: Dictionary) -> Dictionary:
	var create_backdrop: Callable = ctx.get("create_backdrop", Callable()) as Callable
	var overlay: Control = create_backdrop.call(Callable()) as Control
	var on_resized: Callable = ctx.get("on_overlay_resized", Callable()) as Callable
	if on_resized.is_valid():
		overlay.resized.connect(on_resized)

	var shell: Control = Control.new()
	shell.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shell.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(shell)

	var rebuild_ctx: Dictionary = ctx.duplicate()
	rebuild_ctx["victory_overlay"] = overlay
	rebuild_ctx["victory_shell"] = shell
	var refs: Dictionary = rebuild_card_for_profile(rebuild_ctx)
	refs["victory_overlay"] = overlay
	refs["victory_shell"] = shell
	return refs


func rebuild_card_for_profile(ctx: Dictionary) -> Dictionary:
	var shell: Control = ctx.get("victory_shell", null) as Control
	if shell == null:
		return {}
	_clear_control_children(shell)
	var is_mobile: bool = bool(ctx.get("is_mobile", false))

	var card: PanelContainer = PanelContainer.new()
	var card_style: StyleBoxFlat = UIStyleTokens.make_panel_style(
		UIStyleTokens.DS_SURFACE if is_mobile else UIStyleTokens.DS_SURFACE_DIM,
		UIStyleTokens.DS_PRIMARY,
		0 if is_mobile else 10,
		0 if is_mobile else 2
	)
	if not is_mobile:
		card_style.shadow_size = 26
		card_style.shadow_color = Color(0.0, 0.0, 0.0, 0.65)
	card.add_theme_stylebox_override("panel", card_style)
	shell.add_child(card)

	var refs: Dictionary = {
		"victory_built_mobile": is_mobile,
		"victory_scroll": null,
		"victory_stats_box": null,
		"victory_table_rows_box": null,
		"victory_card": card,
		"victory_card_style": card_style,
	}
	if is_mobile:
		_build_mobile_contents(card, ctx, refs)
	else:
		_build_desktop_contents(card, ctx, refs)

	var replay_btn: Button = refs.get("victory_replay_btn", null) as Button
	if replay_btn != null:
		var net_is_online: bool = bool(ctx.get("net_is_online", false))
		var net_is_host: bool = bool(ctx.get("net_is_host", false))
		replay_btn.visible = (not net_is_online) or net_is_host
		replay_btn.disabled = net_is_online and not net_is_host

	var layout_ctx: Dictionary = {
		"victory_overlay": ctx.get("victory_overlay", null),
		"victory_shell": shell,
		"victory_card": card,
		"victory_graph": refs.get("victory_graph", null),
		"victory_built_mobile": is_mobile,
		"is_mobile": is_mobile,
		"vp_size": ctx.get("vp_size", Vector2.ZERO),
	}
	layout_modal(layout_ctx)
	return refs


func layout_modal(ctx: Dictionary) -> void:
	var overlay: Control = ctx.get("victory_overlay", null) as Control
	var shell: Control = ctx.get("victory_shell", null) as Control
	if overlay == null or shell == null:
		return
	var is_mobile: bool = bool(ctx.get("is_mobile", false))
	var built_mobile: bool = bool(ctx.get("victory_built_mobile", false))
	var card: PanelContainer = ctx.get("victory_card", null) as PanelContainer
	if is_mobile != built_mobile or card == null:
		var on_rebuild: Callable = ctx.get("on_rebuild_and_populate", Callable()) as Callable
		if on_rebuild.is_valid():
			on_rebuild.call(is_mobile)
		return

	var vp_size: Vector2 = ctx.get("vp_size", Vector2.ZERO) as Vector2
	if vp_size.x < 320.0 or vp_size.y < 240.0:
		vp_size = Vector2(540.0, 960.0) if is_mobile else Vector2(1920.0, 1080.0)

	var graph: Control = ctx.get("victory_graph", null) as Control
	if is_mobile:
		_apply_mobile_card_rect(card, graph, vp_size)
	else:
		_apply_desktop_card_rect(card, graph, vp_size)


func add_stat_row(ctx: Dictionary) -> void:
	var stats_box: VBoxContainer = ctx.get("stats_box", null) as VBoxContainer
	if stats_box == null:
		return
	var big: bool = bool(ctx.get("big", false))
	var bold_font: Font = ctx.get("bold_font", null) as Font
	var row: HBoxContainer = HBoxContainer.new()

	var k_lbl: Label = Label.new()
	k_lbl.text = str(ctx.get("k_text", ""))
	k_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	k_lbl.add_theme_font_size_override("font_size", int(ctx.get("fs_small", 13)))
	k_lbl.add_theme_color_override("font_color", Color("#B7C9BE"))
	row.add_child(k_lbl)

	var v_lbl: Label = Label.new()
	v_lbl.text = str(ctx.get("v_text", ""))
	v_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	if bold_font != null and big:
		v_lbl.add_theme_font_override("font", bold_font)
	v_lbl.add_theme_font_size_override(
		"font_size", int(ctx.get("fs_big", 16)) if big else int(ctx.get("fs_small", 13))
	)
	v_lbl.add_theme_color_override("font_color", ctx.get("v_color", Color("#F2F7F4")) as Color)
	row.add_child(v_lbl)
	stats_box.add_child(row)


func build_rankings_list(info: Dictionary, analytics: Dictionary) -> Array[Dictionary]:
	var is_team: bool = (
		bool(analytics.get("is_team_mode", false)) or str(info.get("team_name", "")) != ""
	)
	var players_meta: Array[Dictionary] = _extract_players_meta(analytics)
	var rent_by_team: Dictionary[String, int] = _sum_rent_by_team(players_meta)

	var raw_tr: Variant = info.get("team_rankings", [])
	if is_team and raw_tr is Array and not (raw_tr as Array).is_empty():
		return _build_team_ranking_rows(raw_tr as Array, rent_by_team)

	if not players_meta.is_empty():
		return _build_player_ranking_rows(players_meta)

	var fallback_name: String = mask_bot_display_name(
		str(info.get("name", "Campeão")), bool(info.get("is_bot", false))
	)
	var team_name: String = str(info.get("team_name", ""))
	return [
		{
			"label": ("Equipe %s" % team_name) if team_name != "" else fallback_name,
			"net_worth": int(info.get("net_worth", info.get("money", 0))),
			"properties_count": int(info.get("properties_count", 0)),
			"rent_collected": 0,
			"alive": true,
			"color_hex": str(info.get("color_hex", "#D4A017")),
		}
	]


func _clear_control_children(ctrl: Control) -> void:
	if ctrl == null:
		return
	var children: Array[Node] = ctrl.get_children()
	for child: Node in children:
		ctrl.remove_child(child)
		child.queue_free()


func _apply_mobile_card_rect(card: PanelContainer, graph: Control, vp_size: Vector2) -> void:
	card.anchor_left = 0.0
	card.anchor_right = 1.0
	card.anchor_top = 0.0
	card.anchor_bottom = 1.0
	card.offset_left = 0.0
	card.offset_right = 0.0
	card.offset_top = 0.0
	card.offset_bottom = 0.0
	card.custom_minimum_size = vp_size
	if graph != null:
		graph.custom_minimum_size = Vector2(0.0, 320.0)


func _apply_desktop_card_rect(card: PanelContainer, graph: Control, vp_size: Vector2) -> void:
	var card_w: float = minf(DESKTOP_MODAL_SIZE.x, maxf(680.0, vp_size.x - 48.0))
	var card_h: float = minf(DESKTOP_MODAL_SIZE.y, maxf(500.0, vp_size.y - 48.0))
	card.anchor_left = 0.5
	card.anchor_right = 0.5
	card.anchor_top = 0.5
	card.anchor_bottom = 0.5
	card.offset_left = -card_w * 0.5
	card.offset_right = card_w * 0.5
	card.offset_top = -card_h * 0.5
	card.offset_bottom = card_h * 0.5
	card.custom_minimum_size = Vector2(card_w, card_h)
	if graph != null:
		graph.custom_minimum_size = Vector2(0.0, clampf(card_h * 0.45, 290.0, 390.0))


func _build_mobile_contents(card: PanelContainer, ctx: Dictionary, refs: Dictionary) -> void:
	var bold_font: Font = ctx.get("bold_font", null) as Font
	var root_vbox: VBoxContainer = VBoxContainer.new()
	root_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vbox.add_theme_constant_override("separation", 0)
	card.add_child(root_vbox)

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	root_vbox.add_child(scroll)
	refs["victory_scroll"] = scroll

	var scroll_margin: MarginContainer = _make_margin_box(16, 16)
	scroll.add_child(scroll_margin)

	var flow_vbox: VBoxContainer = VBoxContainer.new()
	flow_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	flow_vbox.add_theme_constant_override("separation", 16)
	scroll_margin.add_child(flow_vbox)

	_build_podium_section(flow_vbox, true, bold_font, refs)
	_build_mobile_graph_section(flow_vbox, bold_font, refs)
	_build_mobile_causos_section(flow_vbox, bold_font, refs)
	UIStyleTokens.configure_touch_scroll(scroll)
	_build_mobile_footer_actions(root_vbox, ctx, refs)


func _build_mobile_graph_section(
	flow_vbox: VBoxContainer, bold_font: Font, refs: Dictionary
) -> void:
	var graph_panel: PanelContainer = PanelContainer.new()
	var graph_style: StyleBoxFlat = UIStyleTokens.make_panel_style(
		UIStyleTokens.DS_SURFACE_LOW, UIStyleTokens.DS_OUTLINE, 10, 1
	)
	_set_style_margins(graph_style, 12.0, 12.0, 12.0, 12.0)
	graph_panel.add_theme_stylebox_override("panel", graph_style)
	flow_vbox.add_child(graph_panel)

	var graph_vbox: VBoxContainer = VBoxContainer.new()
	graph_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	graph_vbox.add_theme_constant_override("separation", 8)
	graph_panel.add_child(graph_vbox)

	var graph_hdr: Label = _make_section_label("Evolução Patrimonial", bold_font, 17)
	graph_vbox.add_child(graph_hdr)

	var graph: Control = NetWorthGraphClass.new()
	graph.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	graph.custom_minimum_size = Vector2(0.0, 320.0)
	graph_vbox.add_child(graph)
	refs["victory_graph"] = graph


func _build_mobile_causos_section(
	flow_vbox: VBoxContainer, bold_font: Font, refs: Dictionary
) -> void:
	var causos_wrap: VBoxContainer = VBoxContainer.new()
	causos_wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	causos_wrap.add_theme_constant_override("separation", 8)
	flow_vbox.add_child(causos_wrap)

	causos_wrap.add_child(_make_section_label("Causos da Partida", bold_font, 18))

	var causos_grid: GridContainer = GridContainer.new()
	causos_grid.columns = 2
	causos_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	causos_grid.add_theme_constant_override("h_separation", 10)
	causos_grid.add_theme_constant_override("v_separation", 10)
	causos_wrap.add_child(causos_grid)
	refs["victory_causos_grid"] = causos_grid

	var awards_box: VBoxContainer = VBoxContainer.new()
	awards_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	awards_box.add_theme_constant_override("separation", 6)
	causos_wrap.add_child(awards_box)
	refs["victory_awards_box"] = awards_box

	var stats_box: VBoxContainer = VBoxContainer.new()
	stats_box.visible = false
	causos_wrap.add_child(stats_box)
	refs["victory_stats_box"] = stats_box


func _build_mobile_footer_actions(
	root_vbox: VBoxContainer, ctx: Dictionary, refs: Dictionary
) -> void:
	var apply_theme: Callable = ctx.get("apply_button_theme", Callable()) as Callable
	var on_export: Callable = ctx.get("on_export_pressed", Callable()) as Callable
	var on_replay: Callable = ctx.get("on_replay_pressed", Callable()) as Callable
	var on_menu: Callable = ctx.get("on_menu_pressed", Callable()) as Callable

	var footer_panel: PanelContainer = PanelContainer.new()
	var footer_style: StyleBoxFlat = UIStyleTokens.make_panel_style(
		UIStyleTokens.DS_SURFACE_DIM, UIStyleTokens.DS_OUTLINE, 0, 0
	)
	footer_style.border_width_top = 1
	_set_style_margins(footer_style, 14.0, 14.0, 12.0, 14.0)
	footer_panel.add_theme_stylebox_override("panel", footer_style)
	root_vbox.add_child(footer_panel)

	var footer_vbox: VBoxContainer = VBoxContainer.new()
	footer_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer_vbox.add_theme_constant_override("separation", 12)
	footer_panel.add_child(footer_vbox)

	var export_btn: Button = Button.new()
	export_btn.text = "Compartilhar Resumo (PNG)"
	export_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	apply_theme.call(
		export_btn,
		"#D4A017",
		"#E5B32B",
		"#B38610",
		"#FFF2C6",
		Color("#1A1412"),
		true,
		MOBILE_ACTION_MIN_H,
		15,
		12.0,
		true
	)
	export_btn.custom_minimum_size = Vector2(0.0, MOBILE_ACTION_MIN_H)
	export_btn.pressed.connect(on_export)
	footer_vbox.add_child(export_btn)
	refs["victory_export_btn"] = export_btn

	var bottom_row: HBoxContainer = HBoxContainer.new()
	bottom_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bottom_row.add_theme_constant_override("separation", 12)
	footer_vbox.add_child(bottom_row)

	var replay_btn: Button = Button.new()
	replay_btn.text = "Jogar de Novo"
	replay_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	apply_theme.call(
		replay_btn,
		"#2D6A4F",
		"#398261",
		"#1F4B37",
		"#D4A017",
		Color("#EAEAEA"),
		true,
		MOBILE_ACTION_MIN_H,
		15,
		10.0,
		true
	)
	replay_btn.custom_minimum_size = Vector2(0.0, MOBILE_ACTION_MIN_H)
	replay_btn.pressed.connect(on_replay)
	bottom_row.add_child(replay_btn)
	refs["victory_replay_btn"] = replay_btn

	var menu_btn: Button = Button.new()
	menu_btn.text = "Menu / Lobby"
	menu_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	apply_theme.call(
		menu_btn,
		"#8A1C14",
		"#A4241B",
		"#6B140E",
		"#D4A017",
		Color("#EAEAEA"),
		true,
		MOBILE_ACTION_MIN_H,
		15,
		10.0,
		true
	)
	menu_btn.custom_minimum_size = Vector2(0.0, MOBILE_ACTION_MIN_H)
	menu_btn.pressed.connect(on_menu)
	bottom_row.add_child(menu_btn)
	refs["victory_menu_btn"] = menu_btn


func _build_desktop_contents(card: PanelContainer, ctx: Dictionary, refs: Dictionary) -> void:
	var outer_margin: MarginContainer = _make_margin_box(20, 20)
	outer_margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card.add_child(outer_margin)

	var cols_hbox: HBoxContainer = HBoxContainer.new()
	cols_hbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cols_hbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols_hbox.add_theme_constant_override("separation", 20)
	outer_margin.add_child(cols_hbox)

	_build_desktop_left_col(cols_hbox, ctx, refs)
	_build_desktop_right_col(cols_hbox, ctx, refs)


func _build_desktop_left_col(cols_hbox: HBoxContainer, ctx: Dictionary, refs: Dictionary) -> void:
	var bold_font: Font = ctx.get("bold_font", null) as Font
	var left_col: VBoxContainer = VBoxContainer.new()
	left_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_col.size_flags_stretch_ratio = 0.42
	left_col.add_theme_constant_override("separation", 12)
	cols_hbox.add_child(left_col)

	_build_podium_section(left_col, false, bold_font, refs)
	_build_desktop_causos_panel(left_col, bold_font, refs)
	_build_desktop_actions(left_col, ctx, refs)


func _build_desktop_causos_panel(
	left_col: VBoxContainer, bold_font: Font, refs: Dictionary
) -> void:
	var causos_panel: PanelContainer = PanelContainer.new()
	causos_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var causos_style: StyleBoxFlat = UIStyleTokens.make_panel_style(
		UIStyleTokens.DS_SURFACE_LOW, UIStyleTokens.DS_OUTLINE, 10, 1
	)
	_set_style_margins(causos_style, 14.0, 14.0, 12.0, 12.0)
	causos_panel.add_theme_stylebox_override("panel", causos_style)
	left_col.add_child(causos_panel)

	var causos_inner_vb: VBoxContainer = VBoxContainer.new()
	causos_inner_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	causos_inner_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	causos_inner_vb.add_theme_constant_override("separation", 8)
	causos_panel.add_child(causos_inner_vb)
	causos_inner_vb.add_child(_make_section_label("Causos da Partida", bold_font, 18))

	var causos_scroll: ScrollContainer = ScrollContainer.new()
	causos_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	causos_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	causos_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	causos_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	causos_inner_vb.add_child(causos_scroll)

	var causos_scroll_vb: VBoxContainer = VBoxContainer.new()
	causos_scroll_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	causos_scroll_vb.add_theme_constant_override("separation", 8)
	causos_scroll.add_child(causos_scroll_vb)

	var causos_grid: GridContainer = GridContainer.new()
	causos_grid.columns = 2
	causos_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	causos_grid.add_theme_constant_override("h_separation", 8)
	causos_grid.add_theme_constant_override("v_separation", 8)
	causos_scroll_vb.add_child(causos_grid)
	refs["victory_causos_grid"] = causos_grid

	var awards_box: VBoxContainer = VBoxContainer.new()
	awards_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	awards_box.add_theme_constant_override("separation", 4)
	causos_scroll_vb.add_child(awards_box)
	refs["victory_awards_box"] = awards_box

	var stats_box: VBoxContainer = VBoxContainer.new()
	stats_box.visible = false
	causos_scroll_vb.add_child(stats_box)
	refs["victory_stats_box"] = stats_box


func _build_desktop_actions(left_col: VBoxContainer, ctx: Dictionary, refs: Dictionary) -> void:
	var apply_theme: Callable = ctx.get("apply_button_theme", Callable()) as Callable
	var on_export: Callable = ctx.get("on_export_pressed", Callable()) as Callable
	var on_replay: Callable = ctx.get("on_replay_pressed", Callable()) as Callable
	var on_menu: Callable = ctx.get("on_menu_pressed", Callable()) as Callable
	var tree: SceneTree = ctx.get("tree", null) as SceneTree

	var actions_vb: VBoxContainer = VBoxContainer.new()
	actions_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	actions_vb.add_theme_constant_override("separation", 8)
	left_col.add_child(actions_vb)

	var replay_btn: Button = Button.new()
	replay_btn.text = format_action_label("Jogar de Novo", "Espaço", tree)
	replay_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	apply_theme.call(
		replay_btn,
		"#D4A017",
		"#E5B32B",
		"#B38610",
		"#FFF2C6",
		Color("#1A1412"),
		true,
		48.0,
		15,
		14.0,
		true
	)
	replay_btn.pressed.connect(on_replay)
	actions_vb.add_child(replay_btn)
	refs["victory_replay_btn"] = replay_btn

	var actions_row: HBoxContainer = HBoxContainer.new()
	actions_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	actions_row.add_theme_constant_override("separation", 10)
	actions_vb.add_child(actions_row)

	var export_btn: Button = Button.new()
	export_btn.text = format_action_label("Exportar PNG", "P", tree)
	export_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	apply_theme.call(
		export_btn,
		"#1E2D22",
		"#293E2F",
		"#152018",
		"#D4A017",
		Color("#EAEAEA"),
		false,
		46.0,
		13.5,
		12.0,
		true
	)
	export_btn.pressed.connect(on_export)
	actions_row.add_child(export_btn)
	refs["victory_export_btn"] = export_btn

	var menu_btn: Button = Button.new()
	menu_btn.text = format_action_label("Sair", "ESC", tree)
	menu_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	apply_theme.call(
		menu_btn,
		"#8A1C14",
		"#A4241B",
		"#6B140E",
		"#D4A017",
		Color("#EAEAEA"),
		true,
		46.0,
		13.5,
		12.0,
		true
	)
	menu_btn.pressed.connect(on_menu)
	actions_row.add_child(menu_btn)
	refs["victory_menu_btn"] = menu_btn


func _build_desktop_right_col(cols_hbox: HBoxContainer, ctx: Dictionary, refs: Dictionary) -> void:
	var bold_font: Font = ctx.get("bold_font", null) as Font
	var right_col: PanelContainer = PanelContainer.new()
	right_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_col.size_flags_stretch_ratio = 0.58
	var right_style: StyleBoxFlat = UIStyleTokens.make_panel_style(
		UIStyleTokens.DS_SURFACE_LOW, UIStyleTokens.DS_OUTLINE, 10, 1
	)
	_set_style_margins(right_style, 18.0, 18.0, 16.0, 16.0)
	right_col.add_theme_stylebox_override("panel", right_style)
	cols_hbox.add_child(right_col)

	var right_vb: VBoxContainer = VBoxContainer.new()
	right_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_vb.add_theme_constant_override("separation", 12)
	right_col.add_child(right_vb)

	right_vb.add_child(_make_section_label("Evolução Patrimonial", bold_font, 20))

	var graph: Control = NetWorthGraphClass.new()
	graph.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	graph.size_flags_vertical = Control.SIZE_EXPAND_FILL
	graph.custom_minimum_size = Vector2(0.0, 380.0)
	right_vb.add_child(graph)
	refs["victory_graph"] = graph

	_build_desktop_rankings_table(right_vb, bold_font, refs)


func _build_desktop_rankings_table(
	right_vb: VBoxContainer, bold_font: Font, refs: Dictionary
) -> void:
	var table_panel: PanelContainer = PanelContainer.new()
	table_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var table_style: StyleBoxFlat = UIStyleTokens.make_panel_style(
		UIStyleTokens.DS_SURFACE_CONTAINER, UIStyleTokens.DS_OUTLINE, 8, 1
	)
	table_panel.add_theme_stylebox_override("panel", table_style)
	right_vb.add_child(table_panel)

	var table_vb: VBoxContainer = VBoxContainer.new()
	table_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	table_vb.add_theme_constant_override("separation", 0)
	table_panel.add_child(table_vb)

	var tbl_hdr_panel: PanelContainer = PanelContainer.new()
	var hdr_style: StyleBoxFlat = UIStyleTokens.make_panel_style(
		UIStyleTokens.DS_SURFACE_DIM, UIStyleTokens.DS_OUTLINE, 6, 0
	)
	hdr_style.border_width_bottom = 1
	_set_style_margins(hdr_style, 12.0, 12.0, 8.0, 8.0)
	tbl_hdr_panel.add_theme_stylebox_override("panel", hdr_style)
	table_vb.add_child(tbl_hdr_panel)

	var tbl_hdr_row: HBoxContainer = HBoxContainer.new()
	tbl_hdr_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tbl_hdr_row.add_theme_constant_override("separation", 8)
	tbl_hdr_panel.add_child(tbl_hdr_row)

	var cols: Array[Array] = [
		["Equipe / Estanceiro", 1.5, HORIZONTAL_ALIGNMENT_LEFT],
		["Patrimônio Final", 1.1, HORIZONTAL_ALIGNMENT_RIGHT],
		["Escrituras", 0.7, HORIZONTAL_ALIGNMENT_RIGHT],
		["Aluguéis Recebidos", 1.1, HORIZONTAL_ALIGNMENT_RIGHT],
	]
	for col_spec: Array in cols:
		var h_lbl: Label = Label.new()
		h_lbl.text = str(col_spec[0])
		h_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h_lbl.size_flags_stretch_ratio = float(col_spec[1])
		h_lbl.horizontal_alignment = int(col_spec[2]) as HorizontalAlignment
		if bold_font != null:
			h_lbl.add_theme_font_override("font", bold_font)
		h_lbl.add_theme_font_size_override("font_size", 11)
		h_lbl.add_theme_color_override("font_color", Color(UIStyleTokens.DS_ON_SURFACE_VARIANT))
		tbl_hdr_row.add_child(h_lbl)

	var tbl_scroll: ScrollContainer = ScrollContainer.new()
	tbl_scroll.custom_minimum_size = Vector2(0.0, 160.0)
	tbl_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tbl_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	tbl_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	table_vb.add_child(tbl_scroll)

	var table_rows_box: VBoxContainer = VBoxContainer.new()
	table_rows_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	table_rows_box.add_theme_constant_override("separation", 0)
	tbl_scroll.add_child(table_rows_box)
	refs["victory_table_rows_box"] = table_rows_box


func _build_podium_section(
	parent: VBoxContainer, is_mobile: bool, bold_font: Font, refs: Dictionary
) -> void:
	var banner: PanelContainer = PanelContainer.new()
	banner.clip_contents = true
	var banner_style: StyleBoxFlat = UIStyleTokens.make_panel_style(
		UIStyleTokens.DS_SURFACE_DIM if is_mobile else UIStyleTokens.DS_SURFACE_LOW,
		UIStyleTokens.DS_PRIMARY,
		10,
		1 if is_mobile else 2
	)
	var pad: float = 14.0 if is_mobile else 16.0
	_set_style_margins(banner_style, pad, pad, pad, pad)
	banner.add_theme_stylebox_override("panel", banner_style)
	parent.add_child(banner)
	refs["victory_banner"] = banner

	var podium_vb: VBoxContainer = VBoxContainer.new()
	podium_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	podium_vb.add_theme_constant_override("separation", 10)
	banner.add_child(podium_vb)

	var top_row: HBoxContainer = HBoxContainer.new()
	top_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_row.add_theme_constant_override("separation", 12)
	podium_vb.add_child(top_row)

	var frame_dim: float = 58.0 if is_mobile else 66.0
	var pawn_frame: PanelContainer = PanelContainer.new()
	pawn_frame.custom_minimum_size = Vector2(frame_dim, frame_dim)
	var frame_style: StyleBoxFlat = UIStyleTokens.make_panel_style(
		UIStyleTokens.DS_SURFACE, UIStyleTokens.DS_PRIMARY, 32, 2
	)
	_set_style_margins(frame_style, 6.0, 6.0, 6.0, 6.0)
	pawn_frame.add_theme_stylebox_override("panel", frame_style)
	top_row.add_child(pawn_frame)
	refs["victory_pawn_frame"] = pawn_frame

	var pawn_tex: TextureRect = TextureRect.new()
	pawn_tex.custom_minimum_size = Vector2(frame_dim - 14.0, frame_dim - 14.0)
	pawn_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pawn_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pawn_frame.add_child(pawn_tex)
	refs["victory_pawn_tex"] = pawn_tex

	_build_podium_header_labels(top_row, is_mobile, bold_font, refs)

	var podium_grid: GridContainer = GridContainer.new()
	podium_grid.columns = 3
	podium_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	podium_grid.add_theme_constant_override("h_separation", 8)
	podium_grid.add_theme_constant_override("v_separation", 8)
	podium_vb.add_child(podium_grid)
	refs["victory_podium_grid"] = podium_grid

	var roles_box: VBoxContainer = VBoxContainer.new()
	roles_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	roles_box.add_theme_constant_override("separation", 5)
	podium_vb.add_child(roles_box)
	refs["victory_roles_box"] = roles_box


func _build_podium_header_labels(
	top_row: HBoxContainer, is_mobile: bool, bold_font: Font, refs: Dictionary
) -> void:
	var hdr_vb: VBoxContainer = VBoxContainer.new()
	hdr_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr_vb.add_theme_constant_override("separation", 2)
	top_row.add_child(hdr_vb)

	var subtitle_label: Label = Label.new()
	subtitle_label.text = "FIM DE PELEIA • 1 RODADA"
	subtitle_label.clip_text = true
	if bold_font != null:
		subtitle_label.add_theme_font_override("font", bold_font)
	subtitle_label.add_theme_font_size_override("font_size", 11)
	subtitle_label.add_theme_color_override("font_color", Color(UIStyleTokens.DS_PRIMARY))
	hdr_vb.add_child(subtitle_label)
	refs["victory_subtitle_label"] = subtitle_label

	var title_label: Label = Label.new()
	title_label.text = "Campeão"
	title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if bold_font != null:
		title_label.add_theme_font_override("font", bold_font)
	title_label.add_theme_font_size_override("font_size", 24 if is_mobile else 26)
	title_label.add_theme_color_override("font_color", Color(UIStyleTokens.DS_ON_SURFACE))
	hdr_vb.add_child(title_label)
	refs["victory_title_label"] = title_label

	var net_worth_label: Label = Label.new()
	net_worth_label.text = "P$ 0"
	if bold_font != null:
		net_worth_label.add_theme_font_override("font", bold_font)
	net_worth_label.add_theme_font_size_override("font_size", 18 if is_mobile else 19)
	net_worth_label.add_theme_color_override("font_color", Color(UIStyleTokens.DS_PRIMARY))
	hdr_vb.add_child(net_worth_label)
	refs["victory_net_worth_label"] = net_worth_label

	var pawn_name_label: Label = Label.new()
	pawn_name_label.text = "Cuia de Chimarrão"
	pawn_name_label.clip_text = true
	pawn_name_label.add_theme_font_size_override("font_size", 11)
	pawn_name_label.add_theme_color_override(
		"font_color", Color(UIStyleTokens.DS_ON_SURFACE_VARIANT)
	)
	hdr_vb.add_child(pawn_name_label)
	refs["victory_pawn_name_label"] = pawn_name_label


func _extract_players_meta(analytics: Dictionary) -> Array[Dictionary]:
	var raw_players_meta: Variant = analytics.get("players_meta", [])
	var players_meta: Array[Dictionary] = []
	if raw_players_meta is Array:
		for pm_v: Variant in raw_players_meta as Array:
			if pm_v is Dictionary:
				players_meta.append(pm_v as Dictionary)
	return players_meta


func _sum_rent_by_team(players_meta: Array[Dictionary]) -> Dictionary[String, int]:
	var rent_by_team: Dictionary[String, int] = {}
	for pm: Dictionary in players_meta:
		var t_name: String = str(pm.get("team_name", "")).strip_edges()
		if t_name != "":
			rent_by_team[t_name] = (
				int(rent_by_team.get(t_name, 0)) + int(pm.get("rent_collected", 0))
			)
	return rent_by_team


func _build_team_ranking_rows(
	raw_tr: Array, rent_by_team: Dictionary[String, int]
) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	for tr_v: Variant in raw_tr:
		if not (tr_v is Dictionary):
			continue
		var tr: Dictionary = tr_v as Dictionary
		var tr_name: String = str(tr.get("team_name", "Equipe"))
		(
			rows
			. append(
				{
					"label": tr_name,
					"net_worth": int(tr.get("net_worth", 0)),
					"properties_count": int(tr.get("properties_count", 0)),
					"rent_collected": int(rent_by_team.get(tr_name, 0)),
					"alive": bool(tr.get("alive", true)),
					"color_hex": str(tr.get("team_color_hex", "#D4A017")),
				}
			)
		)
	return rows


func _build_player_ranking_rows(players_meta: Array[Dictionary]) -> Array[Dictionary]:
	var sorted_pm: Array[Dictionary] = players_meta.duplicate()
	sorted_pm.sort_custom(
		func(a: Dictionary, b: Dictionary) -> bool:
			var a_b: bool = bool(a.get("bankrupt", false))
			var b_b: bool = bool(b.get("bankrupt", false))
			if a_b != b_b:
				return not a_b
			var a_nw: int = int(a.get("net_worth", 0))
			var b_nw: int = int(b.get("net_worth", 0))
			if a_nw != b_nw:
				return a_nw > b_nw
			return int(a.get("properties_count", 0)) > int(b.get("properties_count", 0))
	)
	var rows: Array[Dictionary] = []
	for pm: Dictionary in sorted_pm:
		var masked_name: String = mask_bot_display_name(
			str(pm.get("name", "Estanceiro")), bool(pm.get("is_bot", false))
		)
		(
			rows
			. append(
				{
					"label": masked_name,
					"net_worth": int(pm.get("net_worth", 0)),
					"properties_count": int(pm.get("properties_count", 0)),
					"rent_collected": int(pm.get("rent_collected", 0)),
					"alive": not bool(pm.get("bankrupt", false)),
					"color_hex": str(pm.get("color_hex", "#D4A017")),
				}
			)
		)
	return rows


func _make_margin_box(h_pad: int, v_pad: int) -> MarginContainer:
	var margin: MarginContainer = MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.add_theme_constant_override("margin_left", h_pad)
	margin.add_theme_constant_override("margin_right", h_pad)
	margin.add_theme_constant_override("margin_top", v_pad)
	margin.add_theme_constant_override("margin_bottom", v_pad)
	return margin


func _make_section_label(text_val: String, bold_font: Font, font_size: int) -> Label:
	var lbl: Label = Label.new()
	lbl.text = text_val
	if bold_font != null:
		lbl.add_theme_font_override("font", bold_font)
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", Color(UIStyleTokens.DS_ON_SURFACE))
	return lbl


func _set_style_margins(
	style: StyleBoxFlat, left: float, right: float, top: float, bottom: float
) -> void:
	style.content_margin_left = left
	style.content_margin_right = right
	style.content_margin_top = top
	style.content_margin_bottom = bottom
