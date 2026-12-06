class_name TradeModalController
extends RefCounted

const PlatformProfileAdapter = preload("res://ui/shared/PlatformProfileAdapter.gd")
const TradeAndAuctionHelper = preload("res://ui/shared/TradeAndAuctionHelper.gd")
const UIStyleTokens = preload("res://ui/shared/UIStyleTokens.gd")

const DESKTOP_MODAL_SIZE: Vector2 = Vector2(920.0, 620.0)
const MOBILE_ACTION_MIN_H: float = 72.0

var is_open: bool = false
var target_player_id: int = -1
var offer_tiles: Array[int] = []
var request_tiles: Array[int] = []
var cash_delta: int = 0
var offer_passes: int = 0
var request_passes: int = 0
var _refs: Dictionary = {}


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


func layout_modal(ctx: Dictionary) -> void:
	var card: PanelContainer = ctx.get("card", _refs.get("card", null)) as PanelContainer
	if card == null:
		return
	var is_mobile: bool = _resolve_is_mobile(ctx)
	var vp_size: Vector2 = ctx.get("vp_size", Vector2(1280.0, 720.0)) as Vector2
	var safe_vp_x: float = maxf(360.0, vp_size.x)
	var safe_vp_y: float = maxf(640.0, vp_size.y)

	var shell_margin: MarginContainer = (
		ctx.get("shell_margin", _refs.get("shell_margin", null)) as MarginContainer
	)
	if shell_margin != null:
		_apply_shell_margins(shell_margin, is_mobile, safe_vp_y)

	var card_style: StyleBoxFlat = (
		ctx.get("card_style", _refs.get("card_style", null)) as StyleBoxFlat
	)
	if card_style != null:
		_apply_card_style(card_style, is_mobile)

	_set_vis(ctx.get("drag_pill_row", _refs.get("drag_pill_row", null)) as Control, is_mobile)
	_set_vis(ctx.get("close_top_btn", _refs.get("close_top_btn", null)) as Control, not is_mobile)
	_set_vis(
		ctx.get("shortcut_hint_label", _refs.get("shortcut_hint_label", null)) as Control,
		not is_mobile
	)

	var offer_grid: GridContainer = (
		ctx.get("offer_step_grid", _refs.get("offer_step_grid", null)) as GridContainer
	)
	if offer_grid != null:
		offer_grid.columns = 3 if is_mobile else 5
	var req_grid: GridContainer = (
		ctx.get("request_step_grid", _refs.get("request_step_grid", null)) as GridContainer
	)
	if req_grid != null:
		req_grid.columns = 3 if is_mobile else 5

	if is_mobile:
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.size_flags_vertical = Control.SIZE_SHRINK_END
		var drawer_h: float = clampf(roundf(safe_vp_y * 0.82), 540.0, safe_vp_y - 48.0)
		card.custom_minimum_size = Vector2(safe_vp_x, drawer_h)
	else:
		card.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		card.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var desk_w: float = minf(DESKTOP_MODAL_SIZE.x, maxf(620.0, safe_vp_x - 48.0))
		var desk_h: float = minf(DESKTOP_MODAL_SIZE.y, maxf(520.0, safe_vp_y - 48.0))
		card.custom_minimum_size = Vector2(desk_w, desk_h)


func build_modal(ctx: Dictionary) -> Dictionary:
	_refs.clear()
	var is_mobile: bool = _resolve_is_mobile(ctx)
	var backdrop_fn: Callable = ctx.get("create_backdrop", Callable()) as Callable
	var overlay: Control = backdrop_fn.call(ctx.get("on_hide", Callable())) as Control
	var on_resized_fn: Callable = ctx.get("on_resized", Callable()) as Callable
	if on_resized_fn.is_valid():
		overlay.resized.connect(on_resized_fn)
	_refs["overlay"] = overlay

	var shell_margin: MarginContainer = MarginContainer.new()
	shell_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shell_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(shell_margin)
	_refs["shell_margin"] = shell_margin

	var h_center: HBoxContainer = HBoxContainer.new()
	h_center.alignment = BoxContainer.ALIGNMENT_CENTER
	h_center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h_center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	h_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shell_margin.add_child(h_center)

	var card: PanelContainer = PanelContainer.new()
	var card_style: StyleBoxFlat = _panel_sb(
		ctx, UIStyleTokens.DS_SURFACE_LOW, UIStyleTokens.DS_PRIMARY, 10, 2
	)
	card.add_theme_stylebox_override("panel", card_style)
	h_center.add_child(card)
	_refs["card"] = card
	_refs["card_style"] = card_style

	var root_vbox: VBoxContainer = VBoxContainer.new()
	root_vbox.add_theme_constant_override("separation", 0)
	root_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card.add_child(root_vbox)

	var header_panel: PanelContainer = _build_header_panel(ctx, is_mobile)
	root_vbox.add_child(header_panel)
	if not is_mobile:
		var drag_fn: Callable = ctx.get("enable_modal_drag", Callable()) as Callable
		if drag_fn.is_valid():
			drag_fn.call(card, header_panel, overlay)

	root_vbox.add_child(_build_body_margin(ctx, is_mobile))
	root_vbox.add_child(_build_footer_panel(ctx, is_mobile))
	layout_modal(ctx)
	return _refs.duplicate()


func _resolve_is_mobile(ctx: Dictionary) -> bool:
	if ctx.has("is_mobile"):
		return bool(ctx.get("is_mobile", false))
	return is_mobile_layout(ctx.get("tree", null) as SceneTree)


func _set_vis(ctrl: Control, vis: bool) -> void:
	if ctrl != null:
		ctrl.visible = vis


func _fs(ctx: Dictionary, base_size: float) -> int:
	var fs_fn: Callable = ctx.get("fs", Callable()) as Callable
	return int(fs_fn.call(base_size)) if fs_fn.is_valid() else roundi(base_size)


func _panel_sb(ctx: Dictionary, bg: String, brd: String, rad: int, bw: int) -> StyleBoxFlat:
	var fn: Callable = ctx.get("make_panel_style", Callable()) as Callable
	return fn.call(bg, brd, rad, bw) as StyleBoxFlat


func _btn(
	ctx: Dictionary, btn: Button, pal: Array, fc: Color, bold: bool, mh: float, fsz: int, rad: float
) -> void:
	var fn: Callable = ctx.get("apply_button_theme", Callable()) as Callable
	fn.call(btn, pal[0], pal[1], pal[2], pal[3], fc, bold, mh, fsz, rad, true)


func _style_lbl(ctx: Dictionary, lbl: Label, fsz: float, col: String, bold: bool = false) -> void:
	if bold:
		var bf: Font = ctx.get("bold_font", null) as Font
		if bf != null:
			lbl.add_theme_font_override("font", bf)
	lbl.add_theme_font_size_override("font_size", _fs(ctx, fsz))
	lbl.add_theme_color_override("font_color", Color(col))


func _set_margins(sb: StyleBoxFlat, lr: float, top: float, bot: float) -> void:
	sb.content_margin_left = lr
	sb.content_margin_right = lr
	sb.content_margin_top = top
	sb.content_margin_bottom = bot


func _apply_shell_margins(shell_margin: MarginContainer, is_mobile: bool, safe_vp_y: float) -> void:
	shell_margin.add_theme_constant_override("margin_left", 0 if is_mobile else 24)
	shell_margin.add_theme_constant_override("margin_right", 0 if is_mobile else 24)
	shell_margin.add_theme_constant_override(
		"margin_top", roundi(safe_vp_y * 0.16) if is_mobile else 20
	)
	shell_margin.add_theme_constant_override("margin_bottom", 0 if is_mobile else 20)


func _apply_card_style(card_style: StyleBoxFlat, is_mobile: bool) -> void:
	card_style.border_color = Color(UIStyleTokens.DS_PRIMARY)
	if is_mobile:
		card_style.bg_color = Color(UIStyleTokens.DS_SURFACE_DIM)
		card_style.border_width_top = 2
		card_style.border_width_left = 1
		card_style.border_width_right = 1
		card_style.border_width_bottom = 0
		card_style.corner_radius_top_left = 16
		card_style.corner_radius_top_right = 16
		card_style.corner_radius_bottom_left = 0
		card_style.corner_radius_bottom_right = 0
		card_style.shadow_size = 0
	else:
		card_style.bg_color = Color(UIStyleTokens.DS_SURFACE_LOW)
		card_style.set_border_width_all(2)
		card_style.set_corner_radius_all(10)
		card_style.shadow_size = 20
		card_style.shadow_color = Color(0.0, 0.0, 0.0, 0.55)


func _build_header_panel(ctx: Dictionary, is_mobile: bool) -> PanelContainer:
	var header_panel: PanelContainer = PanelContainer.new()
	var hdr_sb: StyleBoxFlat = StyleBoxFlat.new()
	hdr_sb.bg_color = Color(UIStyleTokens.DS_SURFACE_DIM)
	hdr_sb.border_color = Color(UIStyleTokens.DS_OUTLINE)
	hdr_sb.border_width_bottom = 1
	hdr_sb.corner_radius_top_left = 14 if is_mobile else 8
	hdr_sb.corner_radius_top_right = 14 if is_mobile else 8
	_set_margins(
		hdr_sb, 14.0 if is_mobile else 22.0, 8.0 if is_mobile else 12.0, 10.0 if is_mobile else 12.0
	)
	header_panel.add_theme_stylebox_override("panel", hdr_sb)

	var hdr_vbox: VBoxContainer = VBoxContainer.new()
	hdr_vbox.add_theme_constant_override("separation", 8)
	header_panel.add_child(hdr_vbox)

	var drag_pill_row: HBoxContainer = HBoxContainer.new()
	drag_pill_row.alignment = BoxContainer.ALIGNMENT_CENTER
	drag_pill_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	drag_pill_row.visible = is_mobile
	var drag_pill: Panel = Panel.new()
	drag_pill.custom_minimum_size = Vector2(48.0, 5.0)
	drag_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var dp_sb: StyleBoxFlat = StyleBoxFlat.new()
	dp_sb.bg_color = Color(UIStyleTokens.DS_OUTLINE_VARIANT)
	dp_sb.set_corner_radius_all(99)
	drag_pill.add_theme_stylebox_override("panel", dp_sb)
	drag_pill_row.add_child(drag_pill)
	hdr_vbox.add_child(drag_pill_row)
	_refs["drag_pill_row"] = drag_pill_row

	hdr_vbox.add_child(_build_header_title_row(ctx, is_mobile))
	hdr_vbox.add_child(_build_header_target_row(ctx, is_mobile))
	return header_panel


func _build_header_title_row(ctx: Dictionary, is_mobile: bool) -> HBoxContainer:
	var title_row: HBoxContainer = HBoxContainer.new()
	title_row.add_theme_constant_override("separation", 10)
	title_row.alignment = BoxContainer.ALIGNMENT_CENTER

	var title_col: VBoxContainer = VBoxContainer.new()
	title_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_col.add_theme_constant_override("separation", 1)
	title_row.add_child(title_col)

	var title_lbl: Label = Label.new()
	title_lbl.text = "Feira de Negócios"
	_style_lbl(ctx, title_lbl, 19.0 if is_mobile else 21.0, UIStyleTokens.DS_ON_SURFACE, true)
	title_col.add_child(title_lbl)

	if not is_mobile:
		var sub_lbl: Label = Label.new()
		sub_lbl.text = "Troca direta de escrituras e Pilas entre estanceiros"
		_style_lbl(ctx, sub_lbl, 12.0, UIStyleTokens.DS_ON_SURFACE_VARIANT)
		title_col.add_child(sub_lbl)

	var ally_pill: PanelContainer = PanelContainer.new()
	ally_pill.visible = false
	ally_pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var ally_sb: StyleBoxFlat = _panel_sb(
		ctx, UIStyleTokens.DS_PRIMARY, UIStyleTokens.DS_PRIMARY, 6, 1
	)
	_set_margins(ally_sb, 8.0, 3.0, 3.0)
	ally_pill.add_theme_stylebox_override("panel", ally_sb)
	var ally_lbl: Label = Label.new()
	ally_lbl.text = "Parceria de Galpão"
	_style_lbl(ctx, ally_lbl, 11.0, UIStyleTokens.DS_ON_PRIMARY, true)
	ally_pill.add_child(ally_lbl)
	title_row.add_child(ally_pill)
	_refs["ally_header_pill"] = ally_pill

	var close_btn: Button = Button.new()
	close_btn.text = "Fechar [ESC]"
	close_btn.visible = not is_mobile
	close_btn.custom_minimum_size = Vector2(0.0, 44.0)
	var pal: Array = [
		UIStyleTokens.DS_SURFACE_LOW,
		UIStyleTokens.DS_SURFACE_HIGH,
		UIStyleTokens.DS_SURFACE_DIM,
		UIStyleTokens.DS_OUTLINE,
	]
	_btn(
		ctx,
		close_btn,
		pal,
		Color(UIStyleTokens.DS_ON_SURFACE_VARIANT),
		false,
		44.0,
		_fs(ctx, 12.0),
		12.0
	)
	var on_hide_fn: Callable = ctx.get("on_hide", Callable()) as Callable
	if on_hide_fn.is_valid():
		close_btn.pressed.connect(on_hide_fn)
	title_row.add_child(close_btn)
	_refs["close_top_btn"] = close_btn
	return title_row


func _build_header_target_row(ctx: Dictionary, is_mobile: bool) -> HBoxContainer:
	var target_row: HBoxContainer = HBoxContainer.new()
	target_row.add_theme_constant_override("separation", 10)
	target_row.alignment = BoxContainer.ALIGNMENT_CENTER

	var p_lbl: Label = Label.new()
	p_lbl.text = "Participante:" if is_mobile else "Negociar com estanceiro:"
	_style_lbl(ctx, p_lbl, 12.5 if is_mobile else 13.0, UIStyleTokens.DS_ON_SURFACE_VARIANT, true)
	target_row.add_child(p_lbl)

	var opt_h: float = 48.0 if is_mobile else 44.0
	var target_select: OptionButton = OptionButton.new()
	target_select.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	target_select.clip_text = true
	target_select.custom_minimum_size = Vector2(0.0, opt_h)
	var pal: Array = [
		UIStyleTokens.DS_SURFACE_HIGH,
		"#293F31",
		UIStyleTokens.DS_SURFACE_LOW,
		UIStyleTokens.DS_PRIMARY
	]
	_btn(
		ctx,
		target_select,
		pal,
		Color(UIStyleTokens.DS_ON_SURFACE),
		true,
		opt_h,
		_fs(ctx, 13.0 if is_mobile else 13.5),
		12.0
	)
	var on_target_fn: Callable = ctx.get("on_target_selected", Callable()) as Callable
	if on_target_fn.is_valid():
		target_select.item_selected.connect(on_target_fn)
	target_row.add_child(target_select)
	_refs["target_select"] = target_select
	return target_row


func _build_body_margin(ctx: Dictionary, is_mobile: bool) -> MarginContainer:
	var body_margin: MarginContainer = MarginContainer.new()
	body_margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body_margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_margin.add_theme_constant_override("margin_left", 12 if is_mobile else 22)
	body_margin.add_theme_constant_override("margin_right", 12 if is_mobile else 22)
	body_margin.add_theme_constant_override("margin_top", 10 if is_mobile else 14)
	body_margin.add_theme_constant_override("margin_bottom", 10 if is_mobile else 12)

	var body_vbox: VBoxContainer = VBoxContainer.new()
	body_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body_vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_vbox.add_theme_constant_override("separation", 8 if is_mobile else 10)
	body_margin.add_child(body_vbox)

	var cols: HBoxContainer = HBoxContainer.new()
	cols.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 8 if is_mobile else 16)
	body_vbox.add_child(cols)
	cols.add_child(_build_side_column(ctx, true, is_mobile))
	cols.add_child(_build_side_column(ctx, false, is_mobile))

	body_vbox.add_child(_build_ally_wallet_panel(ctx, is_mobile))
	body_vbox.add_child(_build_waiver_button(ctx, is_mobile))
	body_vbox.add_child(_build_balance_panel(ctx, is_mobile))
	return body_margin


func _build_side_column(ctx: Dictionary, is_offer_side: bool, is_mobile: bool) -> PanelContainer:
	var prefix: String = "offer" if is_offer_side else "request"
	var panel: PanelContainer = PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var sb: StyleBoxFlat = _panel_sb(
		ctx, UIStyleTokens.DS_SURFACE_CONTAINER, UIStyleTokens.DS_OUTLINE, 8, 1
	)
	_set_margins(
		sb, 10.0 if is_mobile else 14.0, 10.0 if is_mobile else 12.0, 10.0 if is_mobile else 12.0
	)
	panel.add_theme_stylebox_override("panel", sb)

	var col: VBoxContainer = VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 8)
	panel.add_child(col)

	var hdr: HBoxContainer = HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 6)
	col.add_child(hdr)

	var title_lbl: Label = Label.new()
	title_lbl.text = "Seu Oferecimento" if is_offer_side else "Sua Solicitação"
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_lbl.clip_text = true
	_style_lbl(ctx, title_lbl, 13.5 if is_mobile else 16.0, UIStyleTokens.DS_ON_SURFACE, true)
	hdr.add_child(title_lbl)
	_refs["%s_title_label" % prefix] = title_lbl

	var total_lbl: Label = Label.new()
	total_lbl.text = "P$ 0" if is_mobile else "Total: P$ 0"
	_style_lbl(ctx, total_lbl, 12.0 if is_mobile else 13.5, UIStyleTokens.DS_PRIMARY, true)
	hdr.add_child(total_lbl)
	_refs["%s_total_label" % prefix] = total_lbl

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.custom_minimum_size = Vector2(0.0, 96.0 if is_mobile else 132.0)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	UIStyleTokens.configure_touch_scroll(scroll)
	col.add_child(scroll)

	var lots_box: VBoxContainer = VBoxContainer.new()
	lots_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lots_box.add_theme_constant_override("separation", 6)
	scroll.add_child(lots_box)
	_refs["%s_lots_box" % prefix] = lots_box

	var passes_box: VBoxContainer = _build_passes_selector_box(ctx, is_offer_side, is_mobile)
	col.add_child(passes_box)
	_refs["%s_passes_box" % prefix] = passes_box

	var cash_box: VBoxContainer = _build_cash_ladder_box(ctx, is_offer_side, is_mobile)
	col.add_child(cash_box)
	_refs["%s_cash_box" % prefix] = cash_box
	return panel


func _build_cash_ladder_box(ctx: Dictionary, is_offer_side: bool, is_mobile: bool) -> VBoxContainer:
	var prefix: String = "offer" if is_offer_side else "request"
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)

	var sep: ColorRect = ColorRect.new()
	sep.custom_minimum_size = Vector2(0.0, 1.0)
	sep.color = Color(UIStyleTokens.DS_OUTLINE)
	sep.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(sep)

	var top_row: HBoxContainer = HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 6)
	top_row.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(top_row)

	var lbl_title: Label = Label.new()
	lbl_title.text = "Pilas:" if is_mobile else "Ajuste em Pilas:"
	_style_lbl(ctx, lbl_title, 11.5 if is_mobile else 12.5, UIStyleTokens.DS_ON_SURFACE_VARIANT)
	top_row.add_child(lbl_title)

	var prefix_lbl: Label = Label.new()
	prefix_lbl.text = "P$"
	_style_lbl(ctx, prefix_lbl, 13.0 if is_mobile else 14.0, UIStyleTokens.DS_PRIMARY, true)
	top_row.add_child(prefix_lbl)

	var cash_edit: LineEdit = _build_cash_line_edit(ctx, is_offer_side, is_mobile)
	top_row.add_child(cash_edit)

	var val_lbl: Label = Label.new()
	val_lbl.text = "Máx P$ 0"
	val_lbl.visible = not is_mobile
	_style_lbl(ctx, val_lbl, 11.0, UIStyleTokens.DS_ON_SURFACE_VARIANT)
	top_row.add_child(val_lbl)

	var grid: GridContainer = GridContainer.new()
	grid.columns = 3 if is_mobile else 5
	grid.add_theme_constant_override("h_separation", 5)
	grid.add_theme_constant_override("v_separation", 5)
	box.add_child(grid)

	_refs["%s_cash_label" % prefix] = val_lbl
	_refs["%s_cash_input" % prefix] = cash_edit
	_refs["%s_step_grid" % prefix] = grid
	_refs["%s_step_btns" % prefix] = _populate_cash_step_grid(ctx, grid, is_offer_side, is_mobile)
	return box


func _build_cash_line_edit(ctx: Dictionary, is_offer_side: bool, is_mobile: bool) -> LineEdit:
	var cash_edit: LineEdit = LineEdit.new()
	cash_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cash_edit.custom_minimum_size = Vector2(72.0, 48.0 if is_mobile else 38.0)
	cash_edit.placeholder_text = "0"
	cash_edit.alignment = HORIZONTAL_ALIGNMENT_RIGHT
	cash_edit.max_length = 6
	cash_edit.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
	var bf: Font = ctx.get("bold_font", null) as Font
	if bf != null:
		cash_edit.add_theme_font_override("font", bf)
	cash_edit.add_theme_font_size_override("font_size", _fs(ctx, 14.0 if is_mobile else 15.0))
	cash_edit.add_theme_color_override("font_color", Color(UIStyleTokens.DS_PRIMARY))
	cash_edit.add_theme_color_override(
		"font_placeholder_color", Color(UIStyleTokens.DS_OUTLINE_VARIANT)
	)
	var edit_norm: StyleBoxFlat = _panel_sb(ctx, "#0D1611", UIStyleTokens.DS_OUTLINE, 6, 1)
	edit_norm.content_margin_left = 8.0
	edit_norm.content_margin_right = 8.0
	var edit_focus: StyleBoxFlat = _panel_sb(ctx, "#101D16", UIStyleTokens.DS_PRIMARY, 6, 2)
	edit_focus.content_margin_left = 8.0
	edit_focus.content_margin_right = 8.0
	cash_edit.add_theme_stylebox_override("normal", edit_norm)
	cash_edit.add_theme_stylebox_override("focus", edit_focus)
	var on_text_fn: Callable = ctx.get("on_cash_text_changed", Callable()) as Callable
	if on_text_fn.is_valid():
		cash_edit.text_changed.connect(
			func(new_txt: String) -> void: on_text_fn.call(is_offer_side, new_txt)
		)
	cash_edit.text_submitted.connect(func(_new_txt: String) -> void: cash_edit.release_focus())
	return cash_edit


func _populate_cash_step_grid(
	ctx: Dictionary, grid: GridContainer, is_offer_side: bool, is_mobile: bool
) -> Array[Button]:
	var step_h: float = 44.0
	var step_fs: int = _fs(ctx, 11.5 if is_mobile else 12.0)
	var step_btns: Array[Button] = []
	var on_step_fn: Callable = ctx.get("on_cash_step_pressed", Callable()) as Callable

	var sub_pal: Array = [
		UIStyleTokens.DS_SURFACE_DIM, "#382422", "#1A1110", UIStyleTokens.DS_OUTLINE
	]
	var sub_btn: Button = _make_grid_btn(ctx, "-50", sub_pal, step_h, step_fs)
	if on_step_fn.is_valid():
		sub_btn.pressed.connect(func() -> void: on_step_fn.call(is_offer_side, -50))
	grid.add_child(sub_btn)
	step_btns.append(sub_btn)

	var step_pal: Array = [
		UIStyleTokens.DS_SURFACE_DIM,
		UIStyleTokens.DS_SURFACE_HIGH,
		"#120E0D",
		UIStyleTokens.DS_OUTLINE
	]
	for step_val: int in TradeAndAuctionHelper.TRADE_CASH_STEPS:
		var s_btn: Button = _make_grid_btn(ctx, "+%d" % step_val, step_pal, step_h, step_fs)
		var captured_step: int = step_val
		if on_step_fn.is_valid():
			s_btn.pressed.connect(func() -> void: on_step_fn.call(is_offer_side, captured_step))
		grid.add_child(s_btn)
		step_btns.append(s_btn)

	var clr_pal: Array = [
		UIStyleTokens.DS_SURFACE_DIM,
		UIStyleTokens.DS_SECONDARY,
		"#5C120D",
		UIStyleTokens.DS_SECONDARY
	]
	var clear_btn: Button = _make_grid_btn(ctx, "×", clr_pal, step_h, _fs(ctx, 14.0))
	clear_btn.tooltip_text = "Zerar Pilas deste lado"
	if on_step_fn.is_valid():
		clear_btn.pressed.connect(func() -> void: on_step_fn.call(is_offer_side, 0))
	grid.add_child(clear_btn)
	step_btns.append(clear_btn)
	return step_btns


func _make_grid_btn(ctx: Dictionary, txt: String, pal: Array, mh: float, fsz: int) -> Button:
	var btn: Button = Button.new()
	btn.text = txt
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.custom_minimum_size = Vector2(0.0, mh)
	_btn(ctx, btn, pal, Color(UIStyleTokens.DS_ON_SURFACE), true, mh, fsz, 6.0)
	return btn


func _build_passes_selector_box(
	ctx: Dictionary, is_offer_side: bool, is_mobile: bool
) -> VBoxContainer:
	var prefix: String = "offer" if is_offer_side else "request"
	var box: VBoxContainer = VBoxContainer.new()
	box.visible = false
	box.add_theme_constant_override("separation", 4)

	var hdr_lbl: Label = Label.new()
	hdr_lbl.text = "Passes de Porteira (P$ %d/un)" % TradeAndAuctionHelper.PASSE_PORTEIRA_VALUATION
	_style_lbl(ctx, hdr_lbl, 11.0 if is_mobile else 11.5, "#F8D568", true)
	box.add_child(hdr_lbl)

	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(row)

	var btn_sz: Vector2 = Vector2(48.0, 48.0) if is_mobile else Vector2(38.0, 34.0)
	var btn_fs: int = _fs(ctx, 14.0 if is_mobile else 13.0)
	var on_pass_fn: Callable = ctx.get("on_passes_step_pressed", Callable()) as Callable

	var minus_btn: Button = Button.new()
	minus_btn.text = "-"
	var m_pal: Array = [
		UIStyleTokens.DS_SURFACE_DIM, "#382422", "#1A1110", UIStyleTokens.DS_OUTLINE
	]
	_btn(ctx, minus_btn, m_pal, Color(UIStyleTokens.DS_ON_SURFACE), true, btn_sz.y, btn_fs, 8.0)
	minus_btn.custom_minimum_size = btn_sz
	if on_pass_fn.is_valid():
		minus_btn.pressed.connect(func() -> void: on_pass_fn.call(is_offer_side, -1))
	row.add_child(minus_btn)

	var count_lbl: Label = Label.new()
	count_lbl.text = "🎫 0 / máx 0"
	count_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	count_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_lbl(ctx, count_lbl, 12.0 if is_mobile else 12.5, "#FFF3C4", true)
	row.add_child(count_lbl)

	var plus_btn: Button = Button.new()
	plus_btn.text = "+"
	var p_pal: Array = [
		UIStyleTokens.DS_SURFACE_DIM,
		UIStyleTokens.DS_SURFACE_HIGH,
		"#120E0D",
		UIStyleTokens.DS_PRIMARY
	]
	_btn(ctx, plus_btn, p_pal, Color(UIStyleTokens.DS_PRIMARY), true, btn_sz.y, btn_fs, 8.0)
	plus_btn.custom_minimum_size = btn_sz
	if on_pass_fn.is_valid():
		plus_btn.pressed.connect(func() -> void: on_pass_fn.call(is_offer_side, 1))
	row.add_child(plus_btn)

	_refs["%s_passes_label" % prefix] = count_lbl
	_refs["%s_passes_minus_btn" % prefix] = minus_btn
	_refs["%s_passes_plus_btn" % prefix] = plus_btn
	return box


func _build_ally_wallet_panel(ctx: Dictionary, is_mobile: bool) -> PanelContainer:
	var panel: PanelContainer = PanelContainer.new()
	panel.visible = false
	var sb: StyleBoxFlat = _panel_sb(
		ctx, UIStyleTokens.DS_SURFACE_HIGH, UIStyleTokens.DS_PRIMARY, 8, 1
	)
	_set_margins(sb, 12.0, 8.0, 8.0)
	panel.add_theme_stylebox_override("panel", sb)

	var lbl: Label = Label.new()
	lbl.text = (
		"Parceria de Galpão: o caixa em Pilas e a isenção de aluguel já são "
		+ "compartilhados pela equipe. Repasse ou troque escrituras livremente!"
	)
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_lbl(ctx, lbl, 11.5 if is_mobile else 12.5, UIStyleTokens.DS_ON_SURFACE)
	panel.add_child(lbl)
	_refs["ally_wallet_panel"] = panel
	return panel


func _build_waiver_button(ctx: Dictionary, is_mobile: bool) -> Button:
	var waiver_h: float = 44.0
	var btn: Button = Button.new()
	btn.toggle_mode = true
	btn.button_pressed = false
	btn.custom_minimum_size = Vector2(0.0, waiver_h)
	btn.text = "Parceria Campeira (3 rodadas sem aluguel): Desligada"
	var pal: Array = [
		UIStyleTokens.DS_SURFACE_DIM,
		UIStyleTokens.DS_SURFACE_HIGH,
		"#120E0D",
		UIStyleTokens.DS_OUTLINE
	]
	_btn(
		ctx,
		btn,
		pal,
		Color(UIStyleTokens.DS_ON_SURFACE_VARIANT),
		false,
		waiver_h,
		_fs(ctx, 12.0 if is_mobile else 12.5),
		10.0
	)
	var on_waiver_fn: Callable = ctx.get("on_waiver_toggled", Callable()) as Callable
	if on_waiver_fn.is_valid():
		btn.toggled.connect(on_waiver_fn)
	_refs["waiver_btn"] = btn
	return btn


func _build_balance_panel(ctx: Dictionary, is_mobile: bool) -> PanelContainer:
	var bal_panel: PanelContainer = PanelContainer.new()
	var bal_sb: StyleBoxFlat = _panel_sb(
		ctx, UIStyleTokens.DS_SURFACE_DIM, UIStyleTokens.DS_OUTLINE, 8, 1
	)
	_set_margins(
		bal_sb, 12.0 if is_mobile else 16.0, 8.0 if is_mobile else 10.0, 8.0 if is_mobile else 10.0
	)
	bal_panel.add_theme_stylebox_override("panel", bal_sb)

	var bal_vbox: VBoxContainer = VBoxContainer.new()
	bal_vbox.add_theme_constant_override("separation", 6)
	bal_panel.add_child(bal_vbox)

	bal_vbox.add_child(_build_balance_top_row(ctx, is_mobile))
	bal_vbox.add_child(_build_balance_gauge(ctx))
	bal_vbox.add_child(_build_balance_meta_row(ctx, is_mobile))
	return bal_panel


func _build_balance_top_row(ctx: Dictionary, is_mobile: bool) -> HBoxContainer:
	var bal_top: HBoxContainer = HBoxContainer.new()
	bal_top.add_theme_constant_override("separation", 8)
	bal_top.alignment = BoxContainer.ALIGNMENT_CENTER

	var bal_title_lbl: Label = Label.new()
	bal_title_lbl.text = "⚖ Balança Campeira"
	_style_lbl(ctx, bal_title_lbl, 13.0 if is_mobile else 14.5, UIStyleTokens.DS_ON_SURFACE, true)
	bal_top.add_child(bal_title_lbl)

	var bal_sum_lbl: Label = Label.new()
	bal_sum_lbl.text = "P$ 0 vs P$ 0"
	bal_sum_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bal_sum_lbl.clip_text = true
	_style_lbl(
		ctx, bal_sum_lbl, 12.0 if is_mobile else 13.5, UIStyleTokens.DS_ON_SURFACE_VARIANT, true
	)
	bal_top.add_child(bal_sum_lbl)
	_refs["balance_summary_label"] = bal_sum_lbl

	var eq_btn: Button = Button.new()
	eq_btn.text = "Equilibrar" if is_mobile else "⚖ Equilibrar"
	var eq_h: float = 44.0 if is_mobile else 34.0
	eq_btn.custom_minimum_size = Vector2(0.0, eq_h)
	var eq_pal: Array = [
		UIStyleTokens.DS_SURFACE_LOW,
		UIStyleTokens.DS_SURFACE_HIGH,
		"#101A14",
		UIStyleTokens.DS_PRIMARY
	]
	_btn(
		ctx,
		eq_btn,
		eq_pal,
		Color(UIStyleTokens.DS_PRIMARY),
		true,
		eq_h,
		_fs(ctx, 11.0 if is_mobile else 12.0),
		8.0
	)
	var on_eq_fn: Callable = ctx.get("on_equalize_pressed", Callable()) as Callable
	if on_eq_fn.is_valid():
		eq_btn.pressed.connect(on_eq_fn)
	bal_top.add_child(eq_btn)
	_refs["balance_equalize_btn"] = eq_btn

	var pill: PanelContainer = PanelContainer.new()
	var pill_sb: StyleBoxFlat = _panel_sb(
		ctx, UIStyleTokens.BALANCE_FAIR, UIStyleTokens.BALANCE_FAIR, 6, 1
	)
	_set_margins(pill_sb, 10.0, 3.0, 3.0)
	pill.add_theme_stylebox_override("panel", pill_sb)
	var pill_lbl: Label = Label.new()
	pill_lbl.text = "Acordo Justo"
	_style_lbl(ctx, pill_lbl, 11.5 if is_mobile else 12.5, "#FFFFFF", true)
	pill.add_child(pill_lbl)
	bal_top.add_child(pill)
	_refs["balance_pill"] = pill
	_refs["balance_pill_style"] = pill_sb
	_refs["balance_pill_label"] = pill_lbl
	return bal_top


func _build_balance_gauge(ctx: Dictionary) -> Control:
	var gauge_wrap: Control = Control.new()
	gauge_wrap.custom_minimum_size = Vector2(0.0, 18.0)
	gauge_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var track_frame: PanelContainer = PanelContainer.new()
	track_frame.clip_contents = true
	track_frame.anchor_left = 0.0
	track_frame.anchor_right = 1.0
	track_frame.anchor_top = 0.0
	track_frame.anchor_bottom = 0.0
	track_frame.offset_top = 3.0
	track_frame.offset_bottom = 15.0
	track_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tf_sb: StyleBoxFlat = _panel_sb(
		ctx, UIStyleTokens.DS_SURFACE_CONTAINER, UIStyleTokens.DS_OUTLINE, 6, 1
	)
	_set_margins(tf_sb, 0.0, 0.0, 0.0)
	track_frame.add_theme_stylebox_override("panel", tf_sb)
	gauge_wrap.add_child(track_frame)

	var zones_hb: HBoxContainer = HBoxContainer.new()
	zones_hb.add_theme_constant_override("separation", 0)
	zones_hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	zones_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	zones_hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	track_frame.add_child(zones_hb)

	var zone_specs: Array[Array] = [
		[UIStyleTokens.BALANCE_BLOCKED, 0.22, false],
		[UIStyleTokens.BALANCE_WARN, 0.16, false],
		[UIStyleTokens.BALANCE_FAIR, 0.24, true],
		[UIStyleTokens.BALANCE_WARN, 0.16, false],
		[UIStyleTokens.BALANCE_BLOCKED, 0.22, false],
	]
	for z_spec: Array in zone_specs:
		var z_panel: Panel = Panel.new()
		z_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		z_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
		z_panel.size_flags_stretch_ratio = float(z_spec[1])
		z_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var z_sb: StyleBoxFlat = StyleBoxFlat.new()
		var base_c: Color = Color(str(z_spec[0]))
		z_sb.bg_color = Color(base_c.r, base_c.g, base_c.b, 0.90 if bool(z_spec[2]) else 0.72)
		z_panel.add_theme_stylebox_override("panel", z_sb)
		if bool(z_spec[2]):
			_refs["balance_center_zone_style"] = z_sb
		zones_hb.add_child(z_panel)

	var needle: Panel = Panel.new()
	needle.anchor_left = 0.5
	needle.anchor_right = 0.5
	needle.anchor_top = 0.0
	needle.anchor_bottom = 0.0
	needle.offset_left = -5.0
	needle.offset_right = 5.0
	needle.offset_top = 0.0
	needle.offset_bottom = 18.0
	needle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var nd_sb: StyleBoxFlat = StyleBoxFlat.new()
	nd_sb.bg_color = Color(UIStyleTokens.DS_ON_SURFACE)
	nd_sb.border_color = Color(UIStyleTokens.DS_SURFACE_DIM)
	nd_sb.set_border_width_all(2)
	nd_sb.set_corner_radius_all(3)
	needle.add_theme_stylebox_override("panel", nd_sb)
	gauge_wrap.add_child(needle)
	_refs["balance_needle"] = needle
	return gauge_wrap


func _build_balance_meta_row(ctx: Dictionary, is_mobile: bool) -> HBoxContainer:
	var meta_row: HBoxContainer = HBoxContainer.new()
	meta_row.add_theme_constant_override("separation", 8)

	var summary_lbl: Label = Label.new()
	summary_lbl.text = ""
	summary_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	summary_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_style_lbl(ctx, summary_lbl, 11.2 if is_mobile else 12.0, UIStyleTokens.DS_ON_SURFACE_VARIANT)
	meta_row.add_child(summary_lbl)
	_refs["summary_label"] = summary_lbl

	var diff_lbl: Label = Label.new()
	diff_lbl.text = "Diferença: 0%"
	_style_lbl(ctx, diff_lbl, 11.2 if is_mobile else 12.0, UIStyleTokens.DS_ON_SURFACE, true)
	meta_row.add_child(diff_lbl)
	_refs["balance_diff_label"] = diff_lbl
	return meta_row


func _build_footer_panel(ctx: Dictionary, is_mobile: bool) -> PanelContainer:
	var footer_panel: PanelContainer = PanelContainer.new()
	var ftr_sb: StyleBoxFlat = StyleBoxFlat.new()
	ftr_sb.bg_color = Color(UIStyleTokens.DS_SURFACE_DIM)
	ftr_sb.border_color = Color(UIStyleTokens.DS_OUTLINE)
	ftr_sb.border_width_top = 1
	ftr_sb.corner_radius_bottom_left = 0 if is_mobile else 8
	ftr_sb.corner_radius_bottom_right = 0 if is_mobile else 8
	_set_margins(ftr_sb, 14.0 if is_mobile else 22.0, 8.0 if is_mobile else 10.0, 10.0)
	footer_panel.add_theme_stylebox_override("panel", ftr_sb)

	var footer_vbox: VBoxContainer = VBoxContainer.new()
	footer_vbox.add_theme_constant_override("separation", 4)
	footer_panel.add_child(footer_vbox)

	var btn_row: HBoxContainer = HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 10 if is_mobile else 14)
	footer_vbox.add_child(btn_row)

	var cta_h: float = 48.0
	var cancel_btn: Button = Button.new()
	cancel_btn.text = "Cancelar Troca"
	cancel_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cancel_btn.size_flags_stretch_ratio = 0.30
	cancel_btn.custom_minimum_size = Vector2(0.0, cta_h)
	var c_pal: Array = [
		UIStyleTokens.DS_SECONDARY, "#A3241B", "#69140E", UIStyleTokens.DS_SECONDARY
	]
	_btn(
		ctx,
		cancel_btn,
		c_pal,
		Color(UIStyleTokens.DS_ON_SURFACE),
		true,
		cta_h,
		_fs(ctx, 12.5 if is_mobile else 13.5),
		8.0
	)
	var on_hide_fn: Callable = ctx.get("on_hide", Callable()) as Callable
	if on_hide_fn.is_valid():
		cancel_btn.pressed.connect(on_hide_fn)
	btn_row.add_child(cancel_btn)
	_refs["cancel_btn"] = cancel_btn

	var confirm_btn: Button = Button.new()
	confirm_btn.text = "Enviar Oferta de Negócio"
	confirm_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	confirm_btn.size_flags_stretch_ratio = 0.70
	confirm_btn.custom_minimum_size = Vector2(0.0, cta_h)
	var ok_pal: Array = [
		UIStyleTokens.DS_PRIMARY,
		UIStyleTokens.DS_PRIMARY_HOVER,
		"#B38610",
		UIStyleTokens.DS_PRIMARY
	]
	_btn(
		ctx,
		confirm_btn,
		ok_pal,
		Color(UIStyleTokens.DS_ON_PRIMARY),
		true,
		cta_h,
		_fs(ctx, 13.5 if is_mobile else 14.5),
		12.0
	)
	var on_confirm_fn: Callable = ctx.get("on_confirm_pressed", Callable()) as Callable
	if on_confirm_fn.is_valid():
		confirm_btn.pressed.connect(on_confirm_fn)
	btn_row.add_child(confirm_btn)
	_refs["confirm_btn"] = confirm_btn

	var hint_lbl: Label = Label.new()
	hint_lbl.text = "[ESC: Cancelar | Espaço: Confirmar]"
	hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hint_lbl.visible = not is_mobile
	_style_lbl(ctx, hint_lbl, 11.0, UIStyleTokens.DS_ON_SURFACE_VARIANT)
	footer_vbox.add_child(hint_lbl)
	_refs["shortcut_hint_label"] = hint_lbl
	return footer_panel
