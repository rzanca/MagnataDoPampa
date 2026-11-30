extends Control

const LauncherUpdaterScript = preload("res://core/LauncherUpdater.gd")

var _updater: Node = null
var _bold_font: SystemFont = null
var _last_snap: Dictionary = {}
var _emblem_tex: Texture2D = null
var _banner_tex: Texture2D = null

var _lbl_installed_ver: Label
var _lbl_remote_ver: Label
var _lbl_status: Label
var _lbl_state_badge: Label
var _badge_panel: PanelContainer
var _notes_text: RichTextLabel
var _prog_wrap: VBoxContainer
var _progress_bar: ProgressBar
var _progress_lbl: Label

var _btn_primary: Button
var _btn_secondary: Button
var _btn_apk: Button
var _btn_github: Button
var _btn_check: Button
var _btn_open_dir: Button

func _ready() -> void:
	_bold_font = SystemFont.new()
	_bold_font.font_names = PackedStringArray(["Segoe UI Semibold", "Segoe UI", "Arial", "sans-serif"])
	_emblem_tex = _load_tex_safe("res://assets/brand/magnata_emblem.png")
	_banner_tex = _load_tex_safe("res://assets/brand/magnata_banner.jpg")

	_updater = LauncherUpdaterScript.new()
	_updater.name = "LauncherUpdater"
	add_child(_updater)
	_updater.version_info_updated.connect(_on_version_info_updated)
	_updater.download_progress_changed.connect(_on_download_progress_changed)
	_updater.update_finished.connect(_on_update_finished)

	_build_ui()
	_updater.call("check_for_updates")

func _load_tex_safe(path: String) -> Texture2D:
	if ResourceLoader.exists(path):
		var res: Resource = ResourceLoader.load(path)
		if res is Texture2D:
			return res as Texture2D
	var abs_p: String = ProjectSettings.globalize_path(path)
	if FileAccess.file_exists(abs_p):
		var img: Image = Image.load_from_file(abs_p)
		if img != null and not img.is_empty():
			return ImageTexture.create_from_image(img)
	return null

func _make_panel_style(bg_hex: String, border_hex: String, radius: int = 12, border_w: int = 1) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = Color(bg_hex)
	sb.border_color = Color(border_hex)
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	return sb

func _style_btn(
	btn: Button,
	bg_hex: String,
	hover_hex: String,
	pressed_hex: String,
	border_hex: String,
	fg_col: Color,
	font_sz: int,
	min_sz: Vector2,
	radius: int = 10
) -> void:
	btn.custom_minimum_size = min_sz
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	if _bold_font != null:
		btn.add_theme_font_override("font", _bold_font)
	btn.add_theme_font_size_override("font_size", font_sz)
	btn.add_theme_color_override("font_color", fg_col)
	btn.add_theme_color_override("font_hover_color", fg_col)
	btn.add_theme_color_override("font_pressed_color", fg_col)
	btn.add_theme_stylebox_override("normal", _make_panel_style(bg_hex, border_hex, radius, 1))
	btn.add_theme_stylebox_override("hover", _make_panel_style(hover_hex, "#FFE9A8", radius, 1))
	btn.add_theme_stylebox_override("pressed", _make_panel_style(pressed_hex, "#FFF3C4", radius, 2))
	btn.add_theme_stylebox_override("disabled", _make_panel_style("#18211C", "#304037", radius, 1))

func _add_feature_chip(parent: HBoxContainer, label_text: String) -> void:
	var chip: PanelContainer = PanelContainer.new()
	var cs: StyleBoxFlat = _make_panel_style("#14261D", "#3B624D", 8, 1)
	cs.content_margin_left = 10.0
	cs.content_margin_right = 10.0
	cs.content_margin_top = 4.0
	cs.content_margin_bottom = 4.0
	chip.add_theme_stylebox_override("panel", cs)
	parent.add_child(chip)

	var lbl: Label = Label.new()
	lbl.text = label_text
	if _bold_font != null:
		lbl.add_theme_font_override("font", _bold_font)
	lbl.add_theme_font_size_override("font_size", 11)
	lbl.add_theme_color_override("font_color", Color("#CBE6D7"))
	chip.add_child(lbl)

func _build_ui() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	if _banner_tex != null:
		var banner_bg: TextureRect = TextureRect.new()
		banner_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		banner_bg.texture = _banner_tex
		banner_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		banner_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		banner_bg.modulate = Color(1.0, 1.0, 1.0, 0.30)
		banner_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(banner_bg)

	var bg: ColorRect = ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.032, 0.062, 0.046, 0.84)
	add_child(bg)

	var outer: MarginContainer = MarginContainer.new()
	outer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	outer.add_theme_constant_override("margin_left", 18)
	outer.add_theme_constant_override("margin_right", 18)
	outer.add_theme_constant_override("margin_top", 16)
	outer.add_theme_constant_override("margin_bottom", 16)
	add_child(outer)

	var root_card: PanelContainer = PanelContainer.new()
	root_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var root_style: StyleBoxFlat = _make_panel_style("#0D1712", "#D4AF37", 16, 2)
	root_style.bg_color = Color(0.055, 0.095, 0.075, 0.96)
	root_style.shadow_size = 24
	root_style.shadow_color = Color(0.0, 0.0, 0.0, 0.65)
	root_card.add_theme_stylebox_override("panel", root_style)
	outer.add_child(root_card)

	var card_margin: MarginContainer = MarginContainer.new()
	card_margin.add_theme_constant_override("margin_left", 22)
	card_margin.add_theme_constant_override("margin_right", 22)
	card_margin.add_theme_constant_override("margin_top", 18)
	card_margin.add_theme_constant_override("margin_bottom", 18)
	root_card.add_child(card_margin)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	card_margin.add_child(vb)

	# --- 1. Hero Header Banner ---
	var hdr_banner_card: PanelContainer = PanelContainer.new()
	hdr_banner_card.clip_contents = true
	hdr_banner_card.custom_minimum_size = Vector2(0.0, 102.0)
	hdr_banner_card.add_theme_stylebox_override("panel", _make_panel_style("#112119", "#C9A227", 14, 1))
	vb.add_child(hdr_banner_card)

	if _banner_tex != null:
		var hdr_bg_tex: TextureRect = TextureRect.new()
		hdr_bg_tex.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		hdr_bg_tex.texture = _banner_tex
		hdr_bg_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		hdr_bg_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		hdr_bg_tex.modulate = Color(1.0, 1.0, 1.0, 0.54)
		hdr_bg_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hdr_banner_card.add_child(hdr_bg_tex)

	var hdr_tint: ColorRect = ColorRect.new()
	hdr_tint.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hdr_tint.color = Color(0.032, 0.072, 0.048, 0.72)
	hdr_tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hdr_banner_card.add_child(hdr_tint)

	var hdr_margin: MarginContainer = MarginContainer.new()
	hdr_margin.add_theme_constant_override("margin_left", 18)
	hdr_margin.add_theme_constant_override("margin_right", 18)
	hdr_margin.add_theme_constant_override("margin_top", 12)
	hdr_margin.add_theme_constant_override("margin_bottom", 12)
	hdr_banner_card.add_child(hdr_margin)

	var hdr: HBoxContainer = HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 14)
	hdr.alignment = BoxContainer.ALIGNMENT_CENTER
	hdr_margin.add_child(hdr)

	if _emblem_tex != null:
		var emb_rect: TextureRect = TextureRect.new()
		emb_rect.texture = _emblem_tex
		emb_rect.custom_minimum_size = Vector2(64.0, 64.0)
		emb_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		emb_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		hdr.add_child(emb_rect)

	var title_box: VBoxContainer = VBoxContainer.new()
	title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_box.add_theme_constant_override("separation", 3)
	hdr.add_child(title_box)

	var title_row: HBoxContainer = HBoxContainer.new()
	title_row.add_theme_constant_override("separation", 10)
	title_box.add_child(title_row)

	var title_lbl: Label = Label.new()
	title_lbl.text = "MAGNATA DO PAMPA"
	if _bold_font != null:
		title_lbl.add_theme_font_override("font", _bold_font)
	title_lbl.add_theme_font_size_override("font_size", 27)
	title_lbl.add_theme_color_override("font_color", Color("#F6D46E"))
	title_row.add_child(title_lbl)

	_badge_panel = PanelContainer.new()
	var bp_style: StyleBoxFlat = _make_panel_style("#183628", "#52B788", 9, 1)
	bp_style.content_margin_left = 10.0
	bp_style.content_margin_right = 10.0
	bp_style.content_margin_top = 3.0
	bp_style.content_margin_bottom = 3.0
	_badge_panel.add_theme_stylebox_override("panel", bp_style)
	_badge_panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	title_row.add_child(_badge_panel)

	_lbl_state_badge = Label.new()
	_lbl_state_badge.text = "PRONTO"
	if _bold_font != null:
		_lbl_state_badge.add_theme_font_override("font", _bold_font)
	_lbl_state_badge.add_theme_font_size_override("font_size", 11)
	_lbl_state_badge.add_theme_color_override("font_color", Color("#D8FFE8"))
	_badge_panel.add_child(_lbl_state_badge)

	var sub_lbl: Label = Label.new()
	sub_lbl.text = "ESTÂNCIA DINÂMICA  •  TROPEIRO EXPRESS  •  CLÁSSICO  •  ONLINE"
	sub_lbl.add_theme_font_size_override("font_size", 12)
	sub_lbl.add_theme_color_override("font_color", Color("#A4C3B2"))
	title_box.add_child(sub_lbl)

	_btn_check = Button.new()
	_btn_check.text = "Verificar"
	_btn_check.tooltip_text = "Verificar novamente no GitHub Releases"
	_style_btn(_btn_check, "#172A20", "#233F30", "#101E17", "#52B788", Color("#E6FFF1"), 13, Vector2(118.0, 40.0), 10)
	_btn_check.pressed.connect(func() -> void: _updater.call("check_for_updates"))
	hdr.add_child(_btn_check)

	# --- 2. Corpo Principal em 2 Colunas ---
	var body_row: HBoxContainer = HBoxContainer.new()
	body_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_row.add_theme_constant_override("separation", 14)
	vb.add_child(body_row)

	# Coluna Esquerda (Chips + Notas da Release)
	var left_col: VBoxContainer = VBoxContainer.new()
	left_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_col.size_flags_stretch_ratio = 1.55
	left_col.add_theme_constant_override("separation", 10)
	body_row.add_child(left_col)

	var chips_row: HBoxContainer = HBoxContainer.new()
	chips_row.add_theme_constant_override("separation", 8)
	left_col.add_child(chips_row)
	_add_feature_chip(chips_row, "Times 2x2 / 3x3 / 2x2x2")
	_add_feature_chip(chips_row, "Tabuleiro 3D & 2D")
	_add_feature_chip(chips_row, "Online Web & LAN")

	var notes_panel: PanelContainer = PanelContainer.new()
	notes_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	notes_panel.add_theme_stylebox_override("panel", _make_panel_style("#0A130E", "#284033", 12, 1))
	left_col.add_child(notes_panel)

	var nm: MarginContainer = MarginContainer.new()
	nm.add_theme_constant_override("margin_left", 14)
	nm.add_theme_constant_override("margin_right", 14)
	nm.add_theme_constant_override("margin_top", 12)
	nm.add_theme_constant_override("margin_bottom", 12)
	notes_panel.add_child(nm)

	var notes_vb: VBoxContainer = VBoxContainer.new()
	notes_vb.add_theme_constant_override("separation", 7)
	nm.add_child(notes_vb)

	var notes_hdr: Label = Label.new()
	notes_hdr.text = "NOVIDADES DESTA VERSÃO"
	if _bold_font != null:
		notes_hdr.add_theme_font_override("font", _bold_font)
	notes_hdr.add_theme_font_size_override("font_size", 11)
	notes_hdr.add_theme_color_override("font_color", Color("#D4AF37"))
	notes_vb.add_child(notes_hdr)

	_notes_text = RichTextLabel.new()
	_notes_text.bbcode_enabled = true
	_notes_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_notes_text.fit_content = false
	_notes_text.scroll_active = true
	_notes_text.add_theme_font_size_override("normal_font_size", 13)
	_notes_text.add_theme_color_override("default_color", Color("#D9EAE0"))
	notes_vb.add_child(_notes_text)

	# Coluna Direita (Versões + Atalhos + Status)
	var right_col: VBoxContainer = VBoxContainer.new()
	right_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_col.size_flags_stretch_ratio = 1.0
	right_col.add_theme_constant_override("separation", 10)
	body_row.add_child(right_col)

	var local_card: PanelContainer = PanelContainer.new()
	local_card.add_theme_stylebox_override("panel", _make_panel_style("#122019", "#325242", 11, 1))
	right_col.add_child(local_card)
	var lm: MarginContainer = MarginContainer.new()
	lm.add_theme_constant_override("margin_left", 14)
	lm.add_theme_constant_override("margin_right", 14)
	lm.add_theme_constant_override("margin_top", 10)
	lm.add_theme_constant_override("margin_bottom", 10)
	local_card.add_child(lm)
	var lvb: VBoxContainer = VBoxContainer.new()
	lvb.add_theme_constant_override("separation", 2)
	lm.add_child(lvb)
	var l_hdr: Label = Label.new()
	l_hdr.text = "VERSÃO INSTALADA"
	l_hdr.add_theme_font_size_override("font_size", 10)
	l_hdr.add_theme_color_override("font_color", Color("#8EAD9C"))
	lvb.add_child(l_hdr)
	_lbl_installed_ver = Label.new()
	_lbl_installed_ver.text = "-"
	if _bold_font != null:
		_lbl_installed_ver.add_theme_font_override("font", _bold_font)
	_lbl_installed_ver.add_theme_font_size_override("font_size", 18)
	_lbl_installed_ver.add_theme_color_override("font_color", Color("#F2F7F4"))
	lvb.add_child(_lbl_installed_ver)

	var remote_card: PanelContainer = PanelContainer.new()
	remote_card.add_theme_stylebox_override("panel", _make_panel_style("#122019", "#325242", 11, 1))
	right_col.add_child(remote_card)
	var rm: MarginContainer = MarginContainer.new()
	rm.add_theme_constant_override("margin_left", 14)
	rm.add_theme_constant_override("margin_right", 14)
	rm.add_theme_constant_override("margin_top", 10)
	rm.add_theme_constant_override("margin_bottom", 10)
	remote_card.add_child(rm)
	var rvb: VBoxContainer = VBoxContainer.new()
	rvb.add_theme_constant_override("separation", 2)
	rm.add_child(rvb)
	var r_hdr: Label = Label.new()
	r_hdr.text = "ÚLTIMA RELEASE"
	r_hdr.add_theme_font_size_override("font_size", 10)
	r_hdr.add_theme_color_override("font_color", Color("#8EAD9C"))
	rvb.add_child(r_hdr)
	_lbl_remote_ver = Label.new()
	_lbl_remote_ver.text = "-"
	if _bold_font != null:
		_lbl_remote_ver.add_theme_font_override("font", _bold_font)
	_lbl_remote_ver.add_theme_font_size_override("font_size", 18)
	_lbl_remote_ver.add_theme_color_override("font_color", Color("#F5D06F"))
	rvb.add_child(_lbl_remote_ver)

	var links_card: PanelContainer = PanelContainer.new()
	links_card.add_theme_stylebox_override("panel", _make_panel_style("#101D16", "#294436", 11, 1))
	right_col.add_child(links_card)
	var lkm: MarginContainer = MarginContainer.new()
	lkm.add_theme_constant_override("margin_left", 12)
	lkm.add_theme_constant_override("margin_right", 12)
	lkm.add_theme_constant_override("margin_top", 10)
	lkm.add_theme_constant_override("margin_bottom", 10)
	links_card.add_child(lkm)
	var lkvb: VBoxContainer = VBoxContainer.new()
	lkvb.add_theme_constant_override("separation", 7)
	lkm.add_child(lkvb)
	var lk_hdr: Label = Label.new()
	lk_hdr.text = "ATALHOS RÁPIDOS"
	lk_hdr.add_theme_font_size_override("font_size", 10)
	lk_hdr.add_theme_color_override("font_color", Color("#8EAD9C"))
	lkvb.add_child(lk_hdr)

	var util_grid: HBoxContainer = HBoxContainer.new()
	util_grid.add_theme_constant_override("separation", 8)
	lkvb.add_child(util_grid)

	_btn_open_dir = Button.new()
	_btn_open_dir.text = "Pasta do Jogo"
	_btn_open_dir.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_btn(_btn_open_dir, "#16261E", "#21382C", "#0F1A14", "#456856", Color("#D2E8DC"), 12, Vector2(0.0, 34.0), 8)
	_btn_open_dir.pressed.connect(_on_open_dir_pressed)
	util_grid.add_child(_btn_open_dir)

	_btn_github = Button.new()
	_btn_github.text = "GitHub Releases"
	_btn_github.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_github.visible = false
	_style_btn(_btn_github, "#16261E", "#21382C", "#0F1A14", "#5A806C", Color("#E6F4EC"), 12, Vector2(0.0, 34.0), 8)
	_btn_github.pressed.connect(_on_github_pressed)
	util_grid.add_child(_btn_github)

	_btn_apk = Button.new()
	_btn_apk.text = "Baixar APK Android"
	_btn_apk.visible = false
	_style_btn(_btn_apk, "#172B3B", "#213E54", "#101E29", "#4DA6D6", Color("#DDF2FF"), 12, Vector2(0.0, 34.0), 8)
	_btn_apk.pressed.connect(_on_apk_pressed)
	lkvb.add_child(_btn_apk)

	var status_card: PanelContainer = PanelContainer.new()
	status_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	status_card.add_theme_stylebox_override("panel", _make_panel_style("#0B140F", "#243A2E", 11, 1))
	right_col.add_child(status_card)
	var stm: MarginContainer = MarginContainer.new()
	stm.add_theme_constant_override("margin_left", 12)
	stm.add_theme_constant_override("margin_right", 12)
	stm.add_theme_constant_override("margin_top", 10)
	stm.add_theme_constant_override("margin_bottom", 10)
	status_card.add_child(stm)

	_lbl_status = Label.new()
	_lbl_status.text = "Pronto."
	_lbl_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_status.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_lbl_status.add_theme_font_size_override("font_size", 12)
	_lbl_status.add_theme_color_override("font_color", Color("#CFE6D8"))
	stm.add_child(_lbl_status)

	# --- 3. Barra de Progresso ---
	_prog_wrap = VBoxContainer.new()
	_prog_wrap.visible = false
	_prog_wrap.add_theme_constant_override("separation", 5)
	vb.add_child(_prog_wrap)

	var prog_top: HBoxContainer = HBoxContainer.new()
	_prog_wrap.add_child(prog_top)

	var prog_title: Label = Label.new()
	prog_title.text = "Transferindo atualização..."
	prog_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	prog_title.add_theme_font_size_override("font_size", 12)
	prog_title.add_theme_color_override("font_color", Color("#CFE5D8"))
	prog_top.add_child(prog_title)

	_progress_lbl = Label.new()
	_progress_lbl.text = ""
	_progress_lbl.add_theme_font_size_override("font_size", 12)
	_progress_lbl.add_theme_color_override("font_color", Color("#F5D06F"))
	prog_top.add_child(_progress_lbl)

	_progress_bar = ProgressBar.new()
	_progress_bar.min_value = 0.0
	_progress_bar.max_value = 100.0
	_progress_bar.value = 0.0
	_progress_bar.show_percentage = false
	_progress_bar.custom_minimum_size = Vector2(0.0, 10.0)
	_progress_bar.add_theme_stylebox_override("background", _make_panel_style("#0A120E", "#284033", 5, 1))
	_progress_bar.add_theme_stylebox_override("fill", _make_panel_style("#E5BE52", "#FFF2C6", 5, 0))
	_prog_wrap.add_child(_progress_bar)

	# --- 4. Dock de Ações CTA ---
	var footer: HBoxContainer = HBoxContainer.new()
	footer.alignment = BoxContainer.ALIGNMENT_END
	footer.add_theme_constant_override("separation", 12)
	vb.add_child(footer)

	var foot_hint: Label = Label.new()
	foot_hint.text = "Launcher fecha automaticamente ao iniciar o jogo."
	foot_hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot_hint.add_theme_font_size_override("font_size", 12)
	foot_hint.add_theme_color_override("font_color", Color("#7FA390"))
	footer.add_child(foot_hint)

	_btn_secondary = Button.new()
	_btn_secondary.text = "Só Atualizar"
	_btn_secondary.visible = false
	_style_btn(_btn_secondary, "#1B3328", "#264738", "#12241C", "#52B788", Color("#E4FFF0"), 14, Vector2(150.0, 48.0), 11)
	_btn_secondary.pressed.connect(func() -> void: _updater.call("start_one_click_update", false))
	footer.add_child(_btn_secondary)

	_btn_primary = Button.new()
	_btn_primary.text = "JOGAR"
	_style_btn(_btn_primary, "#E5BE52", "#F6D472", "#CCA53A", "#FFF2C6", Color("#101713"), 17, Vector2(268.0, 48.0), 11)
	_btn_primary.pressed.connect(_on_primary_pressed)
	footer.add_child(_btn_primary)

func _update_state_badge(st_key: String) -> void:
	var txt: String = "PRONTO"
	var bg_hex: String = "#183628"
	var border_hex: String = "#52B788"
	var fg_col: Color = Color("#D8FFE8")
	match st_key:
		"CHECKING":
			txt = "VERIFICANDO..."
			bg_hex = "#172E44"
			border_hex = "#4EA8DE"
			fg_col = Color("#DDF2FF")
		"UPDATE_AVAILABLE":
			txt = "ATUALIZAÇÃO"
			bg_hex = "#3E2F12"
			border_hex = "#F5CA5C"
			fg_col = Color("#FFF2C2")
		"NOT_INSTALLED":
			txt = "NÃO INSTALADO"
			bg_hex = "#3B2814"
			border_hex = "#F4A261"
			fg_col = Color("#FFEAD4")
		"DOWNLOADING", "INSTALLING":
			txt = "ATUALIZANDO"
			bg_hex = "#17332C"
			border_hex = "#52B788"
			fg_col = Color("#DEFFF0")
		"ERROR":
			txt = "ATENÇÃO"
			bg_hex = "#3E171D"
			border_hex = "#E63946"
			fg_col = Color("#FFDCE0")
		"UP_TO_DATE":
			txt = "ATUALIZADO"
	_lbl_state_badge.text = txt
	_lbl_state_badge.add_theme_color_override("font_color", fg_col)
	var st: StyleBoxFlat = _make_panel_style(bg_hex, border_hex, 9, 1)
	st.content_margin_left = 10.0
	st.content_margin_right = 10.0
	st.content_margin_top = 3.0
	st.content_margin_bottom = 3.0
	_badge_panel.add_theme_stylebox_override("panel", st)

func _on_version_info_updated(snap: Dictionary) -> void:
	_last_snap = snap
	var st_key: String = str(snap.get("state_key", "IDLE"))
	var exe_exists: bool = bool(snap.get("exe_exists", false))
	var inst_ver: String = str(snap.get("installed_version", ""))
	var inst_build: int = int(snap.get("installed_build", 0))
	var rem_ver: String = str(snap.get("remote_version", ""))
	var rem_build: int = int(snap.get("remote_build", 0))

	_update_state_badge(st_key)

	if not exe_exists:
		_lbl_installed_ver.text = "Não instalado"
	elif inst_build > 0:
		_lbl_installed_ver.text = "v%s (build %d)" % [inst_ver, inst_build]
	else:
		_lbl_installed_ver.text = "v%s" % inst_ver

	if rem_ver == "":
		_lbl_remote_ver.text = "Verificando..." if st_key == "CHECKING" else "Indisponível"
	elif rem_build > 0:
		_lbl_remote_ver.text = "v%s (build %d)" % [rem_ver, rem_build]
	else:
		_lbl_remote_ver.text = "v%s" % rem_ver

	_lbl_status.text = str(snap.get("status_text", ""))

	var notes: String = str(snap.get("release_notes", "")).strip_edges()
	_notes_text.text = notes if notes != "" else "Modo Clássico, Estância Dinâmica, Tropeiro Express e Times 2x2 / 3x3 / 2x2x2 prontos para jogar."

	var apk_url: String = str(snap.get("apk_url", ""))
	_btn_apk.visible = apk_url != ""

	var html_url: String = str(snap.get("html_url", ""))
	_btn_github.visible = html_url != ""

	var is_busy: bool = (st_key == "CHECKING" or st_key == "DOWNLOADING" or st_key == "INSTALLING")
	_btn_check.disabled = is_busy
	_prog_wrap.visible = (st_key == "DOWNLOADING" or st_key == "INSTALLING")

	if st_key == "DOWNLOADING":
		_btn_primary.text = "BAIXANDO..."
		_btn_primary.disabled = true
		_btn_secondary.visible = false
	elif st_key == "INSTALLING":
		_btn_primary.text = "INSTALANDO..."
		_btn_primary.disabled = true
		_btn_secondary.visible = false
		_progress_bar.value = 100.0
		_progress_lbl.text = "Finalizando..."
	elif st_key == "UPDATE_AVAILABLE":
		_btn_primary.text = "ATUALIZAR E JOGAR"
		_btn_primary.disabled = false
		_btn_secondary.visible = true
		_btn_secondary.disabled = false
	elif st_key == "NOT_INSTALLED":
		_btn_primary.text = "BAIXAR E INSTALAR"
		_btn_primary.disabled = (rem_ver == "")
		_btn_secondary.visible = false
	else:
		_btn_primary.text = "JOGAR"
		_btn_primary.disabled = is_busy or (not exe_exists)
		_btn_secondary.visible = false

func _on_download_progress_changed(downloaded_bytes: int, total_bytes: int, ratio: float) -> void:
	_prog_wrap.visible = true
	_progress_bar.value = ratio * 100.0
	var dl_mb: float = float(downloaded_bytes) / 1048576.0
	if total_bytes > 0:
		var tot_mb: float = float(total_bytes) / 1048576.0
		_progress_lbl.text = "%.1f / %.1f MB (%d%%)" % [dl_mb, tot_mb, roundi(ratio * 100.0)]
	else:
		_progress_lbl.text = "%.1f MB" % dl_mb

func _on_update_finished(success: bool, _message: String) -> void:
	if success:
		_prog_wrap.visible = false

func _on_primary_pressed() -> void:
	var st_key: String = str(_last_snap.get("state_key", "IDLE"))
	if st_key == "UPDATE_AVAILABLE":
		_updater.call("start_one_click_update", true)
	elif st_key == "NOT_INSTALLED":
		_updater.call("start_one_click_update", false)
	elif bool(_last_snap.get("exe_exists", false)):
		var launched: bool = bool(_updater.call("launch_game"))
		if launched and DisplayServer.get_name() != "headless":
			get_tree().quit()

func _on_open_dir_pressed() -> void:
	var dir_path: String = str(_last_snap.get("install_dir", ""))
	if dir_path != "":
		OS.shell_open(dir_path)

func _on_apk_pressed() -> void:
	var apk_url: String = str(_last_snap.get("apk_url", ""))
	if apk_url != "":
		OS.shell_open(apk_url)

func _on_github_pressed() -> void:
	var html_url: String = str(_last_snap.get("html_url", ""))
	if html_url != "":
		OS.shell_open(html_url)
