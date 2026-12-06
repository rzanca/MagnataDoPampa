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
var _nodes: Dictionary = {}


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


func make_kpi_card(title_text: String, ctx: Dictionary) -> Dictionary:
	var card: PanelContainer = PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var kpi_sb: StyleBoxFlat = _ctx_panel_style(
		ctx, UIStyleTokens.DS_SURFACE_CONTAINER, UIStyleTokens.DS_OUTLINE, 8, 1
	)
	kpi_sb.content_margin_left = 10.0
	kpi_sb.content_margin_right = 10.0
	kpi_sb.content_margin_top = 8.0
	kpi_sb.content_margin_bottom = 8.0
	card.add_theme_stylebox_override("panel", kpi_sb)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 2)
	card.add_child(vb)

	var t_lbl: Label = Label.new()
	t_lbl.text = title_text
	t_lbl.add_theme_font_size_override("font_size", _ctx_fs(ctx, 11.0))
	t_lbl.add_theme_color_override("font_color", Color(UIStyleTokens.DS_ON_SURFACE_VARIANT))
	vb.add_child(t_lbl)

	var v_lbl: Label = Label.new()
	v_lbl.text = "—"
	var bold_font: Font = ctx.get("bold_font", null) as Font
	if bold_font != null:
		v_lbl.add_theme_font_override("font", bold_font)
	v_lbl.add_theme_font_size_override("font_size", _ctx_fs(ctx, 15.0))
	v_lbl.add_theme_color_override("font_color", Color(UIStyleTokens.DS_PRIMARY))
	vb.add_child(v_lbl)

	return {"card": card, "title": t_lbl, "value": v_lbl}


func build_modal(ctx: Dictionary) -> Dictionary:
	var on_close: Callable = ctx["on_close"] as Callable
	var create_backdrop: Callable = ctx["create_backdrop"] as Callable
	var overlay: Control = create_backdrop.call(on_close) as Control
	if overlay.get_child_count() > 0 and overlay.get_child(0) is ColorRect:
		(overlay.get_child(0) as ColorRect).color = Color(0.02, 0.04, 0.03, 0.45)
	overlay.resized.connect(ctx["on_layout"] as Callable)
	var hatch_tex: ImageTexture = UIStyleTokens.create_mortgage_hatch_texture(8)

	var card: PanelContainer = PanelContainer.new()
	card.clip_contents = true
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	var card_style: StyleBoxFlat = _ctx_panel_style(
		ctx, UIStyleTokens.DS_SURFACE_DIM, UIStyleTokens.DS_PRIMARY, 0, 2
	)
	card_style.content_margin_left = 0.0
	card_style.content_margin_right = 0.0
	card_style.content_margin_top = 0.0
	card_style.content_margin_bottom = 0.0
	card.add_theme_stylebox_override("panel", card_style)
	overlay.add_child(card)

	var card_vbox: VBoxContainer = VBoxContainer.new()
	card_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card_vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card_vbox.add_theme_constant_override("separation", 0)
	card.add_child(card_vbox)

	var refs: Dictionary = {
		"overlay": overlay,
		"mortgage_hatch_tex": hatch_tex,
		"card": card,
		"card_style": card_style,
	}
	_build_drag_pill_and_banner(card_vbox, hatch_tex, ctx, refs)
	_build_mortgage_banner(card_vbox, hatch_tex, ctx, refs)
	_build_header_info(card_vbox, ctx, refs)
	_build_kpi_row(card_vbox, ctx, refs)
	_build_sim_tiers(card_vbox, ctx, refs)
	_build_scroll_body(card_vbox, ctx, refs)
	_build_actions_footer(card_vbox, ctx, refs)

	_nodes = refs
	if ctx.has("on_refresh_ping_ui"):
		(ctx["on_refresh_ping_ui"] as Callable).call()
	layout_modal(ctx)
	return refs


func layout_modal(ctx: Dictionary) -> void:
	var card: PanelContainer = _nodes.get("card", null) as PanelContainer
	if card == null:
		return
	var tree: SceneTree = ctx.get("tree", null) as SceneTree
	var is_mobile: bool = bool(ctx.get("is_mobile", is_mobile_layout(tree)))
	var vp_size: Vector2 = ctx.get("vp_size", Vector2.ZERO) as Vector2
	var safe_vp_x: float = vp_size.x if vp_size.x >= 320.0 else (540.0 if is_mobile else 1920.0)
	var safe_vp_y: float = vp_size.y if vp_size.y >= 240.0 else (960.0 if is_mobile else 1080.0)

	_layout_card_geometry(card, is_mobile, safe_vp_x, safe_vp_y)
	_layout_header_and_close_btn(is_mobile, ctx)
	_layout_footer_buttons(is_mobile, ctx)
	_layout_secondary_buttons(is_mobile, ctx)

	if bool(ctx.get("has_sim_levels", false)) and ctx.has("on_sim_selected"):
		(ctx["on_sim_selected"] as Callable).call(int(ctx.get("sim_selected_level", 0)))
	if ctx.has("on_refresh_ping_ui"):
		(ctx["on_refresh_ping_ui"] as Callable).call()


func _ctx_panel_style(
	ctx: Dictionary, bg: String, border: String, radius: int, border_w: int
) -> StyleBoxFlat:
	var fn: Callable = ctx["make_panel_style"] as Callable
	return fn.call(bg, border, radius, border_w) as StyleBoxFlat


func _ctx_fs(ctx: Dictionary, base_size: float) -> int:
	var fn: Callable = ctx["fs"] as Callable
	return int(fn.call(base_size))


func _ctx_bh(ctx: Dictionary, base_h: float) -> float:
	var fn: Callable = ctx["bh"] as Callable
	return float(fn.call(base_h))


func _ctx_apply_btn(
	ctx: Dictionary, btn: Button, pal: Array, min_h: float, fs_val: int, rad: float = 8.0
) -> void:
	var fn: Callable = ctx["apply_button_theme"] as Callable
	fn.call(btn, pal[0], pal[1], pal[2], pal[3], pal[4], pal[5], min_h, fs_val, rad, true)


func _make_margin(l: int, r: int, t: int, b: int) -> MarginContainer:
	var m: MarginContainer = MarginContainer.new()
	m.add_theme_constant_override("margin_left", l)
	m.add_theme_constant_override("margin_right", r)
	m.add_theme_constant_override("margin_top", t)
	m.add_theme_constant_override("margin_bottom", b)
	return m


func _make_label(
	txt: String, fs_val: int, col: Color, bold_font: Font = null, wrap: bool = false
) -> Label:
	var lbl: Label = Label.new()
	lbl.text = txt
	if wrap:
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if bold_font != null:
		lbl.add_theme_font_override("font", bold_font)
	lbl.add_theme_font_size_override("font_size", fs_val)
	lbl.add_theme_color_override("font_color", col)
	return lbl


func _build_drag_pill_and_banner(
	card_vbox: VBoxContainer, hatch_tex: ImageTexture, ctx: Dictionary, refs: Dictionary
) -> void:
	var drag_pill_row: HBoxContainer = HBoxContainer.new()
	drag_pill_row.alignment = BoxContainer.ALIGNMENT_CENTER
	drag_pill_row.custom_minimum_size = Vector2(0.0, 22.0)
	drag_pill_row.visible = false
	card_vbox.add_child(drag_pill_row)

	var drag_pill: PanelContainer = PanelContainer.new()
	drag_pill.custom_minimum_size = Vector2(56.0, 6.0)
	drag_pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	(
		drag_pill
		. add_theme_stylebox_override(
			"panel",
			_ctx_panel_style(
				ctx, UIStyleTokens.DS_OUTLINE_VARIANT, UIStyleTokens.DS_OUTLINE_VARIANT, 3, 0
			),
		)
	)
	drag_pill_row.add_child(drag_pill)

	var banner: PanelContainer = PanelContainer.new()
	banner.clip_contents = true
	banner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var banner_style: StyleBoxFlat = StyleBoxFlat.new()
	banner_style.bg_color = Color("#2D6A4F")
	banner_style.set_content_margin_all(0.0)
	banner.add_theme_stylebox_override("panel", banner_style)
	card_vbox.add_child(banner)

	var banner_hatch: TextureRect = TextureRect.new()
	banner_hatch.texture = hatch_tex
	banner_hatch.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	banner_hatch.stretch_mode = TextureRect.STRETCH_TILE
	banner_hatch.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	banner_hatch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	banner_hatch.visible = false
	banner.add_child(banner_hatch)

	var b_margin: MarginContainer = _make_margin(16, 16, 6, 6)
	banner.add_child(b_margin)

	var b_hbox: HBoxContainer = HBoxContainer.new()
	b_hbox.add_theme_constant_override("separation", 10)
	b_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	b_margin.add_child(b_hbox)

	var b_left_vbox: VBoxContainer = VBoxContainer.new()
	b_left_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_left_vbox.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b_left_vbox.add_theme_constant_override("separation", 2)
	b_hbox.add_child(b_left_vbox)

	var bold_font: Font = ctx.get("bold_font", null) as Font
	var group_lbl: Label = _make_label(
		"ESCRITURA", _ctx_fs(ctx, 11.5), Color.WHITE, bold_font, true
	)
	b_left_vbox.add_child(group_lbl)

	var banner_title: Label = _make_label(
		"Propriedade", _ctx_fs(ctx, 18.0), Color.WHITE, bold_font, true
	)
	b_left_vbox.add_child(banner_title)

	var close_btn: Button = Button.new()
	var is_touch: bool = bool(ctx.get("is_touch_mode", false))
	close_btn.text = "Voltar" if is_touch else "[ESC]"
	close_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	close_btn.pressed.connect(ctx["on_close"] as Callable)
	b_hbox.add_child(close_btn)

	refs["drag_pill_row"] = drag_pill_row
	refs["banner"] = banner
	refs["banner_hatch_rect"] = banner_hatch
	refs["group_label"] = group_lbl
	refs["banner_title_label"] = banner_title
	refs["close_top_btn"] = close_btn


func _build_mortgage_banner(
	card_vbox: VBoxContainer, hatch_tex: ImageTexture, ctx: Dictionary, refs: Dictionary
) -> void:
	var mort_banner: PanelContainer = PanelContainer.new()
	mort_banner.visible = false
	mort_banner.clip_contents = true
	mort_banner.custom_minimum_size = Vector2(0.0, 30.0)
	var mb_style: StyleBoxFlat = StyleBoxFlat.new()
	mb_style.bg_color = Color(UIStyleTokens.DS_SURFACE_DIM)
	mb_style.set_content_margin_all(0.0)
	mort_banner.add_theme_stylebox_override("panel", mb_style)
	card_vbox.add_child(mort_banner)

	var mort_hatch: TextureRect = TextureRect.new()
	mort_hatch.texture = hatch_tex
	mort_hatch.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	mort_hatch.stretch_mode = TextureRect.STRETCH_TILE
	mort_hatch.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mort_hatch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mort_banner.add_child(mort_hatch)

	var mb_center: CenterContainer = CenterContainer.new()
	mb_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mort_banner.add_child(mb_center)

	var mort_lbl: Label = Label.new()
	mort_lbl.text = "HIPOTECADA • SEM ALUGUEL"
	mort_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var bold_font: Font = ctx.get("bold_font", null) as Font
	if bold_font != null:
		mort_lbl.add_theme_font_override("font", bold_font)
	mort_lbl.add_theme_font_size_override("font_size", _ctx_fs(ctx, 12.0))
	mort_lbl.add_theme_color_override("font_color", Color(UIStyleTokens.DS_ON_SURFACE))
	mort_lbl.add_theme_color_override("font_outline_color", Color(UIStyleTokens.DS_SURFACE_DIM))
	mort_lbl.add_theme_constant_override("outline_size", 4)
	mb_center.add_child(mort_lbl)

	refs["mortgage_banner"] = mort_banner
	refs["mortgage_hatch_rect"] = mort_hatch
	refs["mortgage_banner_label"] = mort_lbl


func _build_header_info(card_vbox: VBoxContainer, ctx: Dictionary, refs: Dictionary) -> void:
	var hdr_info_margin: MarginContainer = _make_margin(20, 20, 12, 10)
	hdr_info_margin.set_meta("is_deed_header_info_wrap", true)
	card_vbox.add_child(hdr_info_margin)

	var hdr_row: HBoxContainer = HBoxContainer.new()
	hdr_row.add_theme_constant_override("separation", 12)
	hdr_info_margin.add_child(hdr_row)

	var hdr_left: VBoxContainer = VBoxContainer.new()
	hdr_left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr_left.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hdr_left.add_theme_constant_override("separation", 3)
	hdr_row.add_child(hdr_left)

	var bold_font: Font = ctx.get("bold_font", null) as Font
	var title_lbl: Label = _make_label(
		"Propriedade", _ctx_fs(ctx, 22.0), Color(UIStyleTokens.DS_ON_SURFACE), bold_font, true
	)
	hdr_left.add_child(title_lbl)

	var owner_lbl: Label = _make_label(
		"Disponível (Banco)",
		_ctx_fs(ctx, 12.5),
		Color(UIStyleTokens.DS_ON_SURFACE_VARIANT),
		null,
		true
	)
	hdr_left.add_child(owner_lbl)

	var ro_badge: PanelContainer = PanelContainer.new()
	ro_badge.visible = false
	ro_badge.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var ro_style: StyleBoxFlat = _ctx_panel_style(ctx, "#162A42", "#D4A017", 6, 1)
	ro_style.content_margin_left = 8.0
	ro_style.content_margin_right = 8.0
	ro_style.content_margin_top = 2.0
	ro_style.content_margin_bottom = 2.0
	ro_badge.add_theme_stylebox_override("panel", ro_style)
	hdr_left.add_child(ro_badge)

	var ro_lbl: Label = _make_label(
		"Somente Leitura • Consulta", _ctx_fs(ctx, 11.0), Color("#F5D06F"), bold_font
	)
	ro_badge.add_child(ro_lbl)

	var art_frame: PanelContainer = PanelContainer.new()
	art_frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	art_frame.add_theme_stylebox_override(
		"panel", _ctx_panel_style(ctx, "#101814", UIStyleTokens.DS_PRIMARY, 8, 1)
	)
	hdr_row.add_child(art_frame)

	var header_art: TextureRect = TextureRect.new()
	header_art.custom_minimum_size = Vector2(54.0, 54.0)
	header_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	header_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art_frame.add_child(header_art)

	refs["header_info_row"] = hdr_row
	refs["title_label"] = title_lbl
	refs["owner_header_label"] = owner_lbl
	refs["readonly_badge"] = ro_badge
	refs["header_art_frame"] = art_frame
	refs["header_art"] = header_art


func _build_kpi_row(card_vbox: VBoxContainer, ctx: Dictionary, refs: Dictionary) -> void:
	var kpi_margin: MarginContainer = _make_margin(16, 16, 8, 8)
	card_vbox.add_child(kpi_margin)

	var kpi_row: HBoxContainer = HBoxContainer.new()
	kpi_row.add_theme_constant_override("separation", 8)
	kpi_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	kpi_margin.add_child(kpi_row)

	var kpi_price: Dictionary = make_kpi_card("Preço Base", ctx)
	kpi_row.add_child(kpi_price["card"] as PanelContainer)

	var kpi_rent: Dictionary = make_kpi_card("Aluguel", ctx)
	var rent_val: Label = kpi_rent["value"] as Label
	rent_val.add_theme_color_override("font_color", Color(UIStyleTokens.DS_ON_SURFACE))
	kpi_row.add_child(kpi_rent["card"] as PanelContainer)

	var kpi_group: Dictionary = make_kpi_card("Grupo", ctx)
	kpi_row.add_child(kpi_group["card"] as PanelContainer)

	refs["kpi_row"] = kpi_row
	refs["kpi_price_val"] = kpi_price["value"] as Label
	refs["kpi_rent_title"] = kpi_rent["title"] as Label
	refs["kpi_rent_val"] = rent_val
	refs["kpi_group_val"] = kpi_group["value"] as Label


func _build_sim_tiers(card_vbox: VBoxContainer, ctx: Dictionary, refs: Dictionary) -> void:
	var sim_margin: MarginContainer = _make_margin(16, 16, 2, 8)
	card_vbox.add_child(sim_margin)

	var sim_container: VBoxContainer = VBoxContainer.new()
	sim_container.add_theme_constant_override("separation", 8)
	sim_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sim_margin.add_child(sim_container)

	var sim_header_row: HBoxContainer = HBoxContainer.new()
	sim_header_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sim_container.add_child(sim_header_row)

	var bold_font: Font = ctx.get("bold_font", null) as Font
	var sim_title: Label = _make_label(
		"Simulador de Rentabilidade",
		_ctx_fs(ctx, 16.0),
		Color(UIStyleTokens.DS_ON_SURFACE),
		bold_font
	)
	sim_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sim_header_row.add_child(sim_title)

	var sim_badge: Label = _make_label(
		"6 Níveis", _ctx_fs(ctx, 12.0), Color(UIStyleTokens.DS_PRIMARY), bold_font
	)
	sim_header_row.add_child(sim_badge)

	var sim_grid: GridContainer = GridContainer.new()
	sim_grid.columns = 6
	sim_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sim_grid.add_theme_constant_override("h_separation", 8)
	sim_grid.add_theme_constant_override("v_separation", 6)
	sim_container.add_child(sim_grid)

	var sim_buttons: Array[Button] = []
	var tier_labels: Array[String] = ["Base", "1", "2", "3", "4", "Estância"]
	var on_sim: Callable = ctx["on_sim_selected"] as Callable
	for tier_idx: int in range(tier_labels.size()):
		var tier_btn: Button = Button.new()
		tier_btn.text = tier_labels[tier_idx]
		tier_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tier_btn.clip_text = false
		var captured_lvl: int = tier_idx
		tier_btn.pressed.connect(func() -> void: on_sim.call(captured_lvl))
		sim_grid.add_child(tier_btn)
		sim_buttons.append(tier_btn)

	var sim_info_box: PanelContainer = PanelContainer.new()
	sim_info_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var sim_box_sb: StyleBoxFlat = _ctx_panel_style(
		ctx, UIStyleTokens.DS_SURFACE_LOW, UIStyleTokens.DS_OUTLINE, 8, 1
	)
	sim_box_sb.content_margin_left = 12.0
	sim_box_sb.content_margin_right = 12.0
	sim_box_sb.content_margin_top = 8.0
	sim_box_sb.content_margin_bottom = 8.0
	sim_info_box.add_theme_stylebox_override("panel", sim_box_sb)
	sim_container.add_child(sim_info_box)

	var sim_info_vb: VBoxContainer = VBoxContainer.new()
	sim_info_vb.add_theme_constant_override("separation", 4)
	sim_info_box.add_child(sim_info_vb)

	var sim_rent_lbl: Label = _make_label(
		"Aluguel Simulado: P$ 0 (+P$ 0)",
		_ctx_fs(ctx, 14.5),
		Color(UIStyleTokens.DS_PRIMARY),
		bold_font,
		true
	)
	sim_info_vb.add_child(sim_rent_lbl)

	var sim_sub_row: HBoxContainer = HBoxContainer.new()
	sim_sub_row.add_theme_constant_override("separation", 8)
	sim_sub_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sim_info_vb.add_child(sim_sub_row)

	var sim_cost_lbl: Label = _make_label(
		"Custo Estimado: P$ 0*",
		_ctx_fs(ctx, 12.0),
		Color(UIStyleTokens.DS_ON_SURFACE_VARIANT),
		null,
		true
	)
	sim_cost_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sim_sub_row.add_child(sim_cost_lbl)

	var sim_roi_lbl: Label = _make_label(
		"Retorno: —", _ctx_fs(ctx, 12.0), Color(UIStyleTokens.DS_ON_SURFACE), bold_font
	)
	sim_roi_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	sim_sub_row.add_child(sim_roi_lbl)

	var sim_note_lbl: Label = _make_label(
		"*Indica regra de construção uniforme no grupo.",
		_ctx_fs(ctx, 11.0),
		Color(UIStyleTokens.DS_ON_SURFACE_VARIANT),
		null,
		true
	)
	sim_info_vb.add_child(sim_note_lbl)

	refs["sim_container"] = sim_container
	refs["sim_header_row"] = sim_header_row
	refs["sim_grid"] = sim_grid
	refs["sim_buttons"] = sim_buttons
	refs["sim_info_box"] = sim_info_box
	refs["sim_rent_label"] = sim_rent_lbl
	refs["sim_cost_label"] = sim_cost_lbl
	refs["sim_roi_label"] = sim_roi_lbl
	refs["sim_note_label"] = sim_note_lbl


func _build_scroll_body(card_vbox: VBoxContainer, ctx: Dictionary, refs: Dictionary) -> void:
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.custom_minimum_size = Vector2(0.0, 72.0)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	UIStyleTokens.configure_touch_scroll(scroll)
	card_vbox.add_child(scroll)

	var scroll_margin: MarginContainer = _make_margin(16, 16, 6, 10)
	scroll_margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(scroll_margin)

	var body_box: VBoxContainer = VBoxContainer.new()
	body_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body_box.add_theme_constant_override("separation", 8)
	scroll_margin.add_child(body_box)

	var details_box: VBoxContainer = VBoxContainer.new()
	details_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	details_box.add_theme_constant_override("separation", 6)
	body_box.add_child(details_box)

	var is_mobile: bool = bool(ctx.get("is_mobile", false))
	var sec_act_h: float = maxf(_ctx_bh(ctx, 40.0), 48.0) if is_mobile else _ctx_bh(ctx, 38.0)
	var sec_act_fs: int = _ctx_fs(ctx, 12.5)

	var sec_grid: GridContainer = GridContainer.new()
	sec_grid.columns = 2
	sec_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sec_grid.add_theme_constant_override("h_separation", 8)
	sec_grid.add_theme_constant_override("v_separation", 8)
	sec_grid.visible = false
	body_box.add_child(sec_grid)

	var sell_btn: Button = Button.new()
	sell_btn.text = "-Casa"
	sell_btn.visible = false
	sell_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ctx_apply_btn(
		ctx,
		sell_btn,
		["#3D2724", "#553631", "#2B1B19", "#C46E5F", Color.WHITE, false],
		sec_act_h,
		sec_act_fs
	)
	sell_btn.pressed.connect(ctx["on_sell"] as Callable)
	sec_grid.add_child(sell_btn)

	var cart_btn: Button = Button.new()
	cart_btn.text = "Carrinho de Obras"
	cart_btn.visible = false
	cart_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ctx_apply_btn(
		ctx,
		cart_btn,
		["#1B3F31", "#265945", "#132E24", "#7BF1A8", Color("#E4FFF2"), true],
		sec_act_h,
		sec_act_fs
	)
	cart_btn.pressed.connect(ctx["on_cart"] as Callable)
	sec_grid.add_child(cart_btn)

	var auction_btn: Button = Button.new()
	auction_btn.text = "Leiloar Lote"
	auction_btn.visible = false
	auction_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ctx_apply_btn(
		ctx,
		auction_btn,
		["#3C2D16", "#543F1F", "#2B2010", "#F5CA5C", Color("#FFF3C4"), false],
		sec_act_h,
		sec_act_fs
	)
	auction_btn.pressed.connect(ctx["on_auction"] as Callable)
	sec_grid.add_child(auction_btn)

	refs["scroll"] = scroll
	refs["body_box"] = body_box
	refs["details_box"] = details_box
	refs["secondary_actions_grid"] = sec_grid
	refs["sell_btn"] = sell_btn
	refs["cart_btn"] = cart_btn
	refs["auction_btn"] = auction_btn

	_build_ping_bar(body_box, ctx, refs)


func _build_ping_bar(body_box: VBoxContainer, ctx: Dictionary, refs: Dictionary) -> void:
	var ping_panel: PanelContainer = PanelContainer.new()
	ping_panel.visible = false
	ping_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var ping_sb: StyleBoxFlat = _ctx_panel_style(
		ctx, UIStyleTokens.DS_SURFACE, UIStyleTokens.DS_PRIMARY, 10, 2
	)
	ping_sb.content_margin_left = 10.0
	ping_sb.content_margin_right = 10.0
	ping_sb.content_margin_top = 8.0
	ping_sb.content_margin_bottom = 8.0
	ping_panel.add_theme_stylebox_override("panel", ping_sb)
	body_box.add_child(ping_panel)

	var ping_vbox: VBoxContainer = VBoxContainer.new()
	ping_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ping_vbox.add_theme_constant_override("separation", 6)
	ping_panel.add_child(ping_vbox)

	var ping_title: Label = Label.new()
	ping_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ping_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var bold_font: Font = ctx.get("bold_font", null) as Font
	if bold_font != null:
		ping_title.add_theme_font_override("font", bold_font)
	ping_title.add_theme_font_size_override("font_size", _ctx_fs(ctx, 11.5))
	ping_title.add_theme_color_override("font_color", Color("#F3C969"))
	ping_vbox.add_child(ping_title)

	var ping_grid: GridContainer = GridContainer.new()
	ping_grid.columns = 2
	ping_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ping_grid.add_theme_constant_override("h_separation", 8)
	ping_grid.add_theme_constant_override("v_separation", 8)
	ping_vbox.add_child(ping_grid)

	var ping_buttons: Dictionary[String, Button] = {}
	var ping_rows: Array[Array] = [
		["block", "#8A1C14", "#A6261C", "#6E150F", "#D4A017", Color("#FFF5F2"), true],
		["buy", "#1B3B2A", "#255039", "#142B1F", "#D4A017", Color("#FFEAA3"), false],
		["save", "#1A1412", "#2B211E", "#120E0D", "#52B788", Color("#D8FFE8"), false],
		["focus", "#241E14", "#362D1E", "#1A160F", "#D4A017", Color("#FFF3C4"), false],
	]
	var on_ping: Callable = ctx["on_ping"] as Callable
	for row: Array in ping_rows:
		var spec: Dictionary = {
			"id": row[0],
			"bg": row[1],
			"hover": row[2],
			"pressed": row[3],
			"border": row[4],
			"fg": row[5],
			"primary": row[6],
		}
		var p_id: String = str(row[0])
		var p_btn: Button = Button.new()
		p_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		p_btn.set_meta("ping_spec", spec)
		p_btn.pressed.connect(func() -> void: on_ping.call(p_id))
		ping_grid.add_child(p_btn)
		ping_buttons[p_id] = p_btn

	refs["tactical_ping_panel"] = ping_panel
	refs["tactical_ping_title_label"] = ping_title
	refs["tactical_ping_buttons"] = ping_buttons


func _build_actions_footer(card_vbox: VBoxContainer, ctx: Dictionary, refs: Dictionary) -> void:
	var footer_panel: PanelContainer = PanelContainer.new()
	footer_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var footer_sb: StyleBoxFlat = StyleBoxFlat.new()
	footer_sb.bg_color = Color(UIStyleTokens.DS_SURFACE_CONTAINER)
	footer_sb.border_color = Color(UIStyleTokens.DS_OUTLINE)
	footer_sb.border_width_top = 1
	footer_sb.content_margin_left = 16.0
	footer_sb.content_margin_right = 16.0
	footer_sb.content_margin_top = 12.0
	footer_sb.content_margin_bottom = 12.0
	footer_panel.add_theme_stylebox_override("panel", footer_sb)
	card_vbox.add_child(footer_panel)

	var footer_vbox: VBoxContainer = VBoxContainer.new()
	footer_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer_vbox.add_theme_constant_override("separation", 12)
	footer_panel.add_child(footer_vbox)

	var top_row: HBoxContainer = HBoxContainer.new()
	top_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_row.add_theme_constant_override("separation", 12)
	footer_vbox.add_child(top_row)

	var sub_row: HBoxContainer = HBoxContainer.new()
	sub_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sub_row.add_theme_constant_override("separation", 12)
	footer_vbox.add_child(sub_row)

	var primary_btn: Button = Button.new()
	primary_btn.text = "Construir"
	primary_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	primary_btn.pressed.connect(ctx["on_primary"] as Callable)
	top_row.add_child(primary_btn)

	var mortgage_btn: Button = Button.new()
	mortgage_btn.text = "Hipotecar"
	mortgage_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mortgage_btn.pressed.connect(ctx["on_mortgage"] as Callable)
	sub_row.add_child(mortgage_btn)

	var trade_btn: Button = Button.new()
	trade_btn.text = "Trocar"
	trade_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	trade_btn.pressed.connect(ctx["on_trade"] as Callable)
	sub_row.add_child(trade_btn)

	refs["footer_panel"] = footer_panel
	refs["footer_vbox"] = footer_vbox
	refs["footer_top_row"] = top_row
	refs["footer_sub_row"] = sub_row
	refs["primary_btn"] = primary_btn
	refs["mortgage_btn"] = mortgage_btn
	refs["trade_action_btn"] = trade_btn


func _layout_card_geometry(
	card: PanelContainer, is_mobile: bool, safe_vp_x: float, safe_vp_y: float
) -> void:
	var card_style: StyleBoxFlat = _nodes.get("card_style", null) as StyleBoxFlat
	if card_style != null:
		card_style.bg_color = Color(UIStyleTokens.DS_SURFACE_DIM)
		card_style.border_color = Color(UIStyleTokens.DS_PRIMARY)
		card_style.set_corner_radius_all(0)
		card_style.border_width_top = 0
		card_style.border_width_left = 0
		card_style.border_width_right = 0
		card_style.border_width_bottom = 0
	if is_mobile:
		var sheet_h: float = clampf(
			UIStyleTokens.DEED_SHEET_HEIGHT_MOBILE, 420.0, maxf(420.0, safe_vp_y - 120.0)
		)
		card.anchor_left = 0.0
		card.anchor_right = 1.0
		card.anchor_top = 1.0
		card.anchor_bottom = 1.0
		card.offset_left = 0.0
		card.offset_right = 0.0
		card.offset_top = -sheet_h
		card.offset_bottom = 0.0
		card.custom_minimum_size = Vector2(safe_vp_x, sheet_h)
		if card_style != null:
			card_style.corner_radius_top_left = 28
			card_style.corner_radius_top_right = 28
			card_style.border_width_top = 2
			card_style.border_width_left = 1
			card_style.border_width_right = 1
			card_style.shadow_size = 18
			card_style.shadow_color = Color(0.0, 0.0, 0.0, 0.50)
	else:
		var panel_w: float = minf(
			UIStyleTokens.DEED_PANEL_WIDTH_DESKTOP, maxf(360.0, safe_vp_x * 0.42)
		)
		card.anchor_left = 1.0
		card.anchor_right = 1.0
		card.anchor_top = 0.0
		card.anchor_bottom = 1.0
		card.offset_left = -panel_w
		card.offset_right = 0.0
		card.offset_top = 0.0
		card.offset_bottom = 0.0
		card.custom_minimum_size = Vector2(panel_w, safe_vp_y)
		if card_style != null:
			card_style.border_width_left = 2
			card_style.shadow_size = 24
			card_style.shadow_color = Color(0.0, 0.0, 0.0, 0.55)


func _layout_header_and_close_btn(is_mobile: bool, ctx: Dictionary) -> void:
	var drag_pill_row: HBoxContainer = _nodes.get("drag_pill_row", null) as HBoxContainer
	var banner_title: Label = _nodes.get("banner_title_label", null) as Label
	var hdr_row: HBoxContainer = _nodes.get("header_info_row", null) as HBoxContainer
	var sim_hdr_row: HBoxContainer = _nodes.get("sim_header_row", null) as HBoxContainer
	var kpi_rent_title: Label = _nodes.get("kpi_rent_title", null) as Label
	var close_btn: Button = _nodes.get("close_top_btn", null) as Button
	var scroll: ScrollContainer = _nodes.get("scroll", null) as ScrollContainer

	if drag_pill_row != null:
		drag_pill_row.visible = is_mobile
	if banner_title != null:
		banner_title.visible = is_mobile
	if hdr_row != null:
		hdr_row.visible = not is_mobile
		if hdr_row.get_parent() is Control:
			(hdr_row.get_parent() as Control).visible = not is_mobile
	if sim_hdr_row != null:
		sim_hdr_row.visible = not is_mobile
	if kpi_rent_title != null:
		kpi_rent_title.text = "Aluguel" if is_mobile else "Aluguel Vigente"

	if close_btn != null:
		var close_pal: Array = [
			"#1A1412",
			"#2C221E",
			"#120E0D",
			UIStyleTokens.DS_OUTLINE,
			Color(UIStyleTokens.DS_ON_SURFACE),
			false,
		]
		if is_mobile:
			close_btn.text = "✕"
			_ctx_apply_btn(ctx, close_btn, close_pal, 64.0, _ctx_fs(ctx, 20.0), 0.0)
			close_btn.custom_minimum_size = Vector2(64.0, 64.0)
		else:
			close_btn.text = "[ESC]"
			_ctx_apply_btn(ctx, close_btn, close_pal, 36.0, _ctx_fs(ctx, 11.5), 10.0)
			close_btn.custom_minimum_size = Vector2(68.0, 36.0)

	if scroll != null:
		scroll.custom_minimum_size = Vector2(0.0, 64.0 if is_mobile else 120.0)
		scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL


func _layout_footer_buttons(is_mobile: bool, ctx: Dictionary) -> void:
	var top_row: HBoxContainer = _nodes.get("footer_top_row", null) as HBoxContainer
	var sub_row: HBoxContainer = _nodes.get("footer_sub_row", null) as HBoxContainer
	var primary_btn: Button = _nodes.get("primary_btn", null) as Button
	var mortgage_btn: Button = _nodes.get("mortgage_btn", null) as Button
	var trade_btn: Button = _nodes.get("trade_action_btn", null) as Button

	if top_row != null and sub_row != null:
		if is_mobile:
			sub_row.visible = false
			if primary_btn != null and primary_btn.get_parent() != top_row:
				primary_btn.reparent(top_row)
			if mortgage_btn != null and mortgage_btn.get_parent() != top_row:
				mortgage_btn.reparent(top_row)
			if trade_btn != null and trade_btn.get_parent() != top_row:
				trade_btn.reparent(top_row)
			if primary_btn != null:
				top_row.move_child(primary_btn, 0)
			if mortgage_btn != null:
				top_row.move_child(mortgage_btn, mini(1, top_row.get_child_count() - 1))
			if trade_btn != null:
				top_row.move_child(trade_btn, mini(2, top_row.get_child_count() - 1))
		else:
			sub_row.visible = true
			if primary_btn != null and primary_btn.get_parent() != top_row:
				primary_btn.reparent(top_row)
			if mortgage_btn != null and mortgage_btn.get_parent() != sub_row:
				mortgage_btn.reparent(sub_row)
			if trade_btn != null and trade_btn.get_parent() != sub_row:
				trade_btn.reparent(sub_row)

	var act_h_primary: float = UIStyleTokens.DEED_MOBILE_ACTION_MIN_H if is_mobile else 52.0
	var act_h_sec: float = UIStyleTokens.DEED_MOBILE_ACTION_MIN_H if is_mobile else 46.0
	var act_fs_primary: int = _ctx_fs(ctx, 15.0 if is_mobile else 14.5)
	var act_fs_sec: int = _ctx_fs(ctx, 13.5 if is_mobile else 13.0)

	if primary_btn != null:
		primary_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var p_pal: Array = [
			UIStyleTokens.DS_PRIMARY,
			UIStyleTokens.DS_PRIMARY_HOVER,
			"#B88912",
			"#FFF2C6",
			Color(UIStyleTokens.DS_ON_PRIMARY),
			true,
		]
		_ctx_apply_btn(ctx, primary_btn, p_pal, act_h_primary, act_fs_primary, 12.0)
		primary_btn.custom_minimum_size = (
			Vector2(72.0, act_h_primary) if is_mobile else Vector2(0.0, act_h_primary)
		)

	var sec_pal: Array = [
		UIStyleTokens.DS_SURFACE_DIM,
		"#2A221F",
		"#120E0D",
		UIStyleTokens.DS_OUTLINE,
		Color(UIStyleTokens.DS_ON_SURFACE),
		false,
	]
	for sec_btn: Button in [mortgage_btn, trade_btn]:
		if sec_btn == null:
			continue
		sec_btn.size_flags_horizontal = (
			Control.SIZE_SHRINK_CENTER if is_mobile else Control.SIZE_EXPAND_FILL
		)
		_ctx_apply_btn(ctx, sec_btn, sec_pal, act_h_sec, act_fs_sec, 10.0)
		sec_btn.custom_minimum_size = (
			Vector2(102.0, act_h_sec) if is_mobile else Vector2(0.0, act_h_sec)
		)


func _layout_secondary_buttons(is_mobile: bool, ctx: Dictionary) -> void:
	var sec_h: float = maxf(_ctx_bh(ctx, 40.0), 48.0) if is_mobile else _ctx_bh(ctx, 38.0)
	for key: String in ["sell_btn", "cart_btn", "auction_btn"]:
		var btn: Button = _nodes.get(key, null) as Button
		if btn != null:
			btn.custom_minimum_size = Vector2(0.0, sec_h)
