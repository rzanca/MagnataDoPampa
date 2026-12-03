extends "res://ui/SetupScreen.gd"

const AndroidProfileScript = preload("res://ui/shared/PlatformProfileAdapter.gd")
const MobileIconFactory = preload("res://ui/shared/MobileIconFactory.gd")

var _btn_web_adv_toggle: Button = null
var _web_adv_box: VBoxContainer = null

func _resolve_platform_profile() -> RefCounted:
	return AndroidProfileScript.create_android_profile()

func get_ui_profile_id() -> String:
	return "android"

func _build_ui() -> void:
	if _brand_banner_tex != null:
		var banner_bg: TextureRect = TextureRect.new()
		banner_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		banner_bg.texture = _brand_banner_tex
		banner_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		banner_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		banner_bg.modulate = Color(1.0, 1.0, 1.0, 0.22)
		banner_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(banner_bg)

	var backdrop: ColorRect = ColorRect.new()
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.04, 0.08, 0.055, 0.90)
	add_child(backdrop)

	# Contêiner Full-Screen Mobile (sem janela desktop flutuante)
	_main_card = PanelContainer.new()
	_main_card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var mobile_shell_sb: StyleBoxFlat = StyleBoxFlat.new()
	mobile_shell_sb.bg_color = Color(0.055, 0.095, 0.072, 0.96)
	mobile_shell_sb.border_color = Color("#2C4A39")
	mobile_shell_sb.set_border_width_all(0)
	_main_card.add_theme_stylebox_override("panel", mobile_shell_sb)
	add_child(_main_card)

	var outer_margin: MarginContainer = MarginContainer.new()
	outer_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	outer_margin.add_theme_constant_override("margin_left", 12)
	outer_margin.add_theme_constant_override("margin_right", 12)
	outer_margin.add_theme_constant_override("margin_top", 12)
	outer_margin.add_theme_constant_override("margin_bottom", 14)
	_main_card.add_child(outer_margin)

	var root_vbox: VBoxContainer = VBoxContainer.new()
	root_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vbox.add_theme_constant_override("separation", 12)
	outer_margin.add_child(root_vbox)

	# --- App Bar Mobile com Faixa Banner de Branding (maior e mais legível) ---
	var top_banner_card: PanelContainer = PanelContainer.new()
	top_banner_card.clip_contents = true
	var tb_style: StyleBoxFlat = _make_box("#132119", "#C9A227", 14, 1)
	top_banner_card.add_theme_stylebox_override("panel", tb_style)
	root_vbox.add_child(top_banner_card)

	if _brand_banner_tex != null:
		var top_bg_tex: TextureRect = TextureRect.new()
		top_bg_tex.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		top_bg_tex.texture = _brand_banner_tex
		top_bg_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		top_bg_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		top_bg_tex.modulate = Color(1.0, 1.0, 1.0, 0.50)
		top_bg_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
		top_banner_card.add_child(top_bg_tex)

	var top_veil: ColorRect = ColorRect.new()
	top_veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	top_veil.color = Color(0.04, 0.08, 0.055, 0.72)
	top_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_banner_card.add_child(top_veil)

	var top_margin: MarginContainer = MarginContainer.new()
	top_margin.add_theme_constant_override("margin_left", 10)
	top_margin.add_theme_constant_override("margin_right", 10)
	top_margin.add_theme_constant_override("margin_top", 10)
	top_margin.add_theme_constant_override("margin_bottom", 10)
	top_banner_card.add_child(top_margin)

	var app_bar: HBoxContainer = HBoxContainer.new()
	app_bar.add_theme_constant_override("separation", 8)
	app_bar.alignment = BoxContainer.ALIGNMENT_CENTER
	top_margin.add_child(app_bar)

	var hero_crest_tex: Texture2D = _brand_emblem_tex if _brand_emblem_tex != null else _pawn_textures.get("cuia", null)
	if hero_crest_tex != null:
		var brand_crest: TextureRect = TextureRect.new()
		brand_crest.texture = hero_crest_tex
		brand_crest.custom_minimum_size = Vector2(46.0, 46.0)
		brand_crest.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		brand_crest.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		app_bar.add_child(brand_crest)

	var title_vb: VBoxContainer = VBoxContainer.new()
	title_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_vb.add_theme_constant_override("separation", 2)
	app_bar.add_child(title_vb)

	var title_lbl: Label = Label.new()
	title_lbl.text = "MAGNATA DO PAMPA"
	title_lbl.clip_text = true
	if _bold_font != null:
		title_lbl.add_theme_font_override("font", _bold_font)
	title_lbl.add_theme_font_size_override("font_size", 20)
	title_lbl.add_theme_color_override("font_color", Color("#F5D06F"))
	title_vb.add_child(title_lbl)

	_version_info = BuildInfoClass.load_version_info()
	_version_badge_label = Label.new()
	_version_badge_label.text = "P$ 2.558 • %s" % BuildInfoClass.get_display_version(_version_info)
	_version_badge_label.clip_text = true
	_version_badge_label.add_theme_font_size_override("font_size", 12)
	_version_badge_label.add_theme_color_override("font_color", Color("#CFE4D8"))
	title_vb.add_child(_version_badge_label)

	var btn_settings: Button = Button.new()
	btn_settings.tooltip_text = "Ajustes"
	btn_settings.icon = MobileIconFactory.get_icon("settings", Color("#F8E5A8"))
	btn_settings.expand_icon = true
	btn_settings.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	btn_settings.add_theme_constant_override("icon_max_width", 24)
	_style_button(btn_settings, "#1A2D23", "#254032", "#132119", "#C9A227", Color("#F8E5A8"), 12, Vector2(46.0, 46.0), 11, 1)
	btn_settings.pressed.connect(func() -> void: settings_requested.emit())
	app_bar.add_child(btn_settings)

	var btn_help: Button = Button.new()
	btn_help.tooltip_text = "Regras"
	btn_help.icon = MobileIconFactory.get_icon("help", Color("#E9F5EE"))
	btn_help.expand_icon = true
	btn_help.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	btn_help.add_theme_constant_override("icon_max_width", 24)
	_style_button(btn_help, "#1A2D23", "#254032", "#132119", "#4E7863", Color("#E9F5EE"), 12, Vector2(46.0, 46.0), 11, 1)
	btn_help.pressed.connect(func() -> void: help_requested.emit())
	app_bar.add_child(btn_help)

	var btn_trophies: Button = Button.new()
	btn_trophies.tooltip_text = "Troféus"
	btn_trophies.icon = MobileIconFactory.get_icon("trophies", Color("#FFF2C6"))
	btn_trophies.expand_icon = true
	btn_trophies.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	btn_trophies.add_theme_constant_override("icon_max_width", 24)
	_style_button(btn_trophies, "#242214", "#38331B", "#19170D", "#D4AF37", Color("#FFF2C6"), 12, Vector2(46.0, 46.0), 11, 1)
	btn_trophies.pressed.connect(func() -> void: trophies_requested.emit())
	app_bar.add_child(btn_trophies)

	# Botão quit oculto para manter referência viva se consultada por utilitários
	_btn_quit = Button.new()
	_btn_quit.visible = false
	_btn_quit.pressed.connect(func() -> void: quit_game_requested.emit())
	app_bar.add_child(_btn_quit)

	_update_pill_btn = Button.new()
	_update_pill_btn.visible = false
	_update_pill_btn.text = "Atualização disponível"
	_style_button(_update_pill_btn, "#1F4731", "#2B6143", "#163323", "#52B788", Color("#E8FFF2"), 12, Vector2(0.0, 34.0), 8, 1)
	_update_pill_btn.pressed.connect(_on_update_pill_pressed)
	root_vbox.add_child(_update_pill_btn)

	# --- Stepper Horizontal Full-Width (3 etapas) ---
	var stepper_row: HBoxContainer = HBoxContainer.new()
	stepper_row.add_theme_constant_override("separation", 6)
	root_vbox.add_child(stepper_row)

	var step_titles: Array[String] = ["1. Modo", "2. Config", "3. Mesa"]
	_step_pill_btns.clear()
	for s_idx: int in range(step_titles.size()):
		var s_btn: Button = Button.new()
		s_btn.text = step_titles[s_idx]
		s_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var target_s: int = s_idx
		s_btn.pressed.connect(func() -> void: _on_step_pill_pressed(target_s))
		stepper_row.add_child(s_btn)
		_step_pill_btns.append(s_btn)

	# === ETAPA 1: MODO DE JOGO (3 CARDS GRANDES VERTICAIS) ===
	_step1_panel = VBoxContainer.new()
	_step1_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_step1_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_step1_panel.add_theme_constant_override("separation", 12)
	root_vbox.add_child(_step1_panel)

	var s1_title: Label = Label.new()
	s1_title.text = "Como deseja jogar?"
	if _bold_font != null:
		s1_title.add_theme_font_override("font", _bold_font)
	s1_title.add_theme_font_size_override("font_size", 18)
	s1_title.add_theme_color_override("font_color", Color("#F5D06F"))
	_step1_panel.add_child(s1_title)

	var s1_sub: Label = Label.new()
	s1_sub.text = "Escolha o modo para configurar sua partida no Pampa."
	s1_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	s1_sub.add_theme_font_size_override("font_size", 13)
	s1_sub.add_theme_color_override("font_color", Color("#A7C2B2"))
	_step1_panel.add_child(s1_sub)

	var modes_stack: VBoxContainer = VBoxContainer.new()
	modes_stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	modes_stack.add_theme_constant_override("separation", 10)
	_step1_panel.add_child(modes_stack)

	_btn_mode_local = Button.new()
	_btn_mode_local.text = "MODO LOCAL\nSolo contra [BOT]s ou Passa-e-Joga"
	_btn_mode_local.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_mode_local.pressed.connect(func() -> void: _set_mode_tab(MODE_TAB_LOCAL))
	modes_stack.add_child(_btn_mode_local)

	_btn_mode_web = Button.new()
	_btn_mode_web.text = "SERVIDOR WEB (ONLINE)\nSala por código • PC, Web e Celular"
	_btn_mode_web.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_mode_web.pressed.connect(func() -> void: _set_mode_tab(MODE_TAB_WEBRTC))
	modes_stack.add_child(_btn_mode_web)

	_btn_mode_p2p = Button.new()
	_btn_mode_p2p.text = "REDE LOCAL (P2P LAN)\nConexão direta por IP e Porta"
	_btn_mode_p2p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_mode_p2p.disabled = OS.has_feature("web")
	_btn_mode_p2p.pressed.connect(func() -> void: _set_mode_tab(MODE_TAB_ENET))
	modes_stack.add_child(_btn_mode_p2p)

	_btn_mode_puzzles = Button.new()
	_btn_mode_puzzles.text = "DESAFIOS DO TROPEIRO\nPuzzles Solo Determinísticos"
	_btn_mode_puzzles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_mode_puzzles.pressed.connect(_open_puzzle_hub)
	modes_stack.add_child(_btn_mode_puzzles)

	var s1_sp: Control = Control.new()
	s1_sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_step1_panel.add_child(s1_sp)

	_btn_resume_autosave = Button.new()
	_btn_resume_autosave.visible = false
	_btn_resume_autosave.text = "Retomar Partida Salva"
	_btn_resume_autosave.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_button(_btn_resume_autosave, "#1D4A38", "#27664C", "#133325", "#7BF1A8", Color("#E8FFF2"), 15, Vector2(0.0, 54.0), 12, 2)
	_btn_resume_autosave.pressed.connect(func() -> void: resume_autosave_requested.emit())
	_step1_panel.add_child(_btn_resume_autosave)

	_btn_step1_next = Button.new()
	_btn_step1_next.text = "AVANÇAR →"
	_btn_step1_next.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_button(_btn_step1_next, UIStyleTokens.DS_PRIMARY, UIStyleTokens.DS_PRIMARY_HOVER, "#B8870F", "#FFF2C6", Color(UIStyleTokens.DS_ON_PRIMARY), 18, Vector2(0.0, 62.0), 12, 2)
	_btn_step1_next.pressed.connect(func() -> void: _set_wizard_step(1))
	_step1_panel.add_child(_btn_step1_next)

	# === ETAPA 2: PAPEL + CONFIGURAÇÕES + SALA (SCROLL VERTICAL MOBILE) ===
	_step2_panel = VBoxContainer.new()
	_step2_panel.visible = false
	_step2_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_step2_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_step2_panel.add_theme_constant_override("separation", 10)
	root_vbox.add_child(_step2_panel)

	var s2_scroll: ScrollContainer = ScrollContainer.new()
	s2_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s2_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	s2_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_step2_panel.add_child(s2_scroll)

	var s2_vb: VBoxContainer = VBoxContainer.new()
	s2_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s2_vb.add_theme_constant_override("separation", 10)
	s2_scroll.add_child(s2_vb)

	_net_intent_panel = PanelContainer.new()
	_net_intent_panel.visible = false
	var ni_sb: StyleBoxFlat = _make_box("#101B16", "#2E4A3C", 12, 1)
	ni_sb.content_margin_left = 10.0
	ni_sb.content_margin_right = 10.0
	ni_sb.content_margin_top = 10.0
	ni_sb.content_margin_bottom = 10.0
	_net_intent_panel.add_theme_stylebox_override("panel", ni_sb)
	s2_vb.add_child(_net_intent_panel)

	var ni_vb: VBoxContainer = VBoxContainer.new()
	ni_vb.add_theme_constant_override("separation", 8)
	_net_intent_panel.add_child(ni_vb)

	var ni_lbl: Label = Label.new()
	ni_lbl.text = "Você quer criar ou entrar?"
	if _bold_font != null:
		ni_lbl.add_theme_font_override("font", _bold_font)
	ni_lbl.add_theme_font_size_override("font_size", 14)
	ni_lbl.add_theme_color_override("font_color", Color("#DCECE3"))
	ni_vb.add_child(ni_lbl)

	var ni_row: HBoxContainer = HBoxContainer.new()
	ni_row.add_theme_constant_override("separation", 8)
	ni_vb.add_child(ni_row)

	_btn_intent_host = Button.new()
	_btn_intent_host.text = "Criar Sala (Host)"
	_btn_intent_host.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_intent_host.pressed.connect(func() -> void: _set_net_intent("host"))
	ni_row.add_child(_btn_intent_host)

	_btn_intent_join = Button.new()
	_btn_intent_join.text = "Entrar com Código"
	_btn_intent_join.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_intent_join.pressed.connect(func() -> void: _set_net_intent("join"))
	ni_row.add_child(_btn_intent_join)

	# Configurações Exclusivas do HOST / Local (oculto para Convidado)
	_host_config_box = PanelContainer.new()
	var hc_sb: StyleBoxFlat = _make_box("#121F19", "#375645", 12, 1)
	hc_sb.content_margin_left = 12.0
	hc_sb.content_margin_right = 12.0
	hc_sb.content_margin_top = 12.0
	hc_sb.content_margin_bottom = 12.0
	_host_config_box.add_theme_stylebox_override("panel", hc_sb)
	s2_vb.add_child(_host_config_box)

	var hc_vb: VBoxContainer = VBoxContainer.new()
	hc_vb.add_theme_constant_override("separation", 10)
	_host_config_box.add_child(hc_vb)

	var rules_hdr: Label = Label.new()
	rules_hdr.text = "Regras da Partida"
	if _bold_font != null:
		rules_hdr.add_theme_font_override("font", _bold_font)
	rules_hdr.add_theme_font_size_override("font_size", 14)
	rules_hdr.add_theme_color_override("font_color", Color("#F5D06F"))
	hc_vb.add_child(rules_hdr)

	var rules_row: HBoxContainer = HBoxContainer.new()
	rules_row.add_theme_constant_override("separation", 6)
	hc_vb.add_child(rules_row)

	_btn_rules_dynamic = Button.new()
	_btn_rules_dynamic.text = "Dinâmica"
	_btn_rules_dynamic.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_rules_dynamic.pressed.connect(func() -> void: _set_rules_mode("dynamic"))
	rules_row.add_child(_btn_rules_dynamic)

	_btn_rules_express = Button.new()
	_btn_rules_express.text = "Express"
	_btn_rules_express.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_rules_express.pressed.connect(func() -> void: _set_rules_mode("express"))
	rules_row.add_child(_btn_rules_express)

	_btn_rules_classic = Button.new()
	_btn_rules_classic.text = "Clássico"
	_btn_rules_classic.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_rules_classic.pressed.connect(func() -> void: _set_rules_mode("classic"))
	rules_row.add_child(_btn_rules_classic)
	_build_rules_details_section(hc_vb, true)
	_refresh_rules_mode_buttons()

	var count_hdr: Label = Label.new()
	count_hdr.text = "Quantidade de Estanceiros"
	if _bold_font != null:
		count_hdr.add_theme_font_override("font", _bold_font)
	count_hdr.add_theme_font_size_override("font_size", 14)
	count_hdr.add_theme_color_override("font_color", Color("#DCECE3"))
	hc_vb.add_child(count_hdr)

	var count_row: HBoxContainer = HBoxContainer.new()
	count_row.add_theme_constant_override("separation", 6)
	hc_vb.add_child(count_row)

	_count_buttons.clear()
	for n: int in range(MIN_PLAYERS, MAX_PLAYERS + 1):
		var c_btn: Button = Button.new()
		c_btn.text = "%d" % n
		c_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var target_n: int = n
		c_btn.pressed.connect(func() -> void: _set_player_count(target_n))
		count_row.add_child(c_btn)
		_count_buttons.append(c_btn)

	var fmt_hdr: Label = Label.new()
	fmt_hdr.text = "Formato & Times"
	if _bold_font != null:
		fmt_hdr.add_theme_font_override("font", _bold_font)
	fmt_hdr.add_theme_font_size_override("font_size", 14)
	fmt_hdr.add_theme_color_override("font_color", Color("#DCECE3"))
	hc_vb.add_child(fmt_hdr)

	var team_row: GridContainer = GridContainer.new()
	team_row.columns = 2
	team_row.add_theme_constant_override("h_separation", 8)
	team_row.add_theme_constant_override("v_separation", 6)
	hc_vb.add_child(team_row)

	_btn_team_ffa = Button.new()
	_btn_team_ffa.text = "Livre"
	_btn_team_ffa.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_team_ffa.pressed.connect(func() -> void: set_team_mode("ffa"))
	team_row.add_child(_btn_team_ffa)

	_btn_team_2v2 = Button.new()
	_btn_team_2v2.text = "Times 2x2"
	_btn_team_2v2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_team_2v2.pressed.connect(func() -> void: set_team_mode("2v2"))
	team_row.add_child(_btn_team_2v2)

	_btn_team_3v3 = Button.new()
	_btn_team_3v3.text = "Times 3x3"
	_btn_team_3v3.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_team_3v3.pressed.connect(func() -> void: set_team_mode("3v3"))
	team_row.add_child(_btn_team_3v3)

	_btn_team_2v2v2 = Button.new()
	_btn_team_2v2v2.text = "Times 2x2x2"
	_btn_team_2v2v2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_team_2v2v2.pressed.connect(func() -> void: set_team_mode("2v2v2"))
	team_row.add_child(_btn_team_2v2v2)

	_btn_team_theme = Button.new()
	_btn_team_theme.text = "Maragatos vs Chimangos"
	_btn_team_theme.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_team_theme.pressed.connect(_cycle_team_preset)
	hc_vb.add_child(_btn_team_theme)

	var quick_row: HBoxContainer = HBoxContainer.new()
	quick_row.add_theme_constant_override("separation", 6)
	hc_vb.add_child(quick_row)
	_quick_buttons.clear()
	for qp: Array in [["1v1", 2], ["Mesa 4", 4], ["Mesa 6", 6]]:
		var q_btn: Button = Button.new()
		q_btn.text = str(qp[0])
		q_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var q_count: int = int(qp[1])
		_style_button(q_btn, "#1B3429", "#25493A", "#14261E", "#4A7D65", Color("#E4F5EC"), 13, Vector2(0.0, 44.0), 8, 1)
		q_btn.pressed.connect(func() -> void: _apply_quick_solo_preset(q_count))
		quick_row.add_child(q_btn)
		_quick_buttons.append(q_btn)

	# --- Painel P2P LAN Mobile (empilhado, inputs altos) ---
	_p2p_panel = PanelContainer.new()
	_p2p_panel.visible = false
	var p2p_sb: StyleBoxFlat = _make_box("#13241E", "#3B7A62", 12, 1)
	p2p_sb.content_margin_left = 12.0
	p2p_sb.content_margin_right = 12.0
	p2p_sb.content_margin_top = 12.0
	p2p_sb.content_margin_bottom = 12.0
	_p2p_panel.add_theme_stylebox_override("panel", p2p_sb)
	s2_vb.add_child(_p2p_panel)

	var p2p_vb: VBoxContainer = VBoxContainer.new()
	p2p_vb.add_theme_constant_override("separation", 8)
	_p2p_panel.add_child(p2p_vb)

	var p2p_n_lbl: Label = Label.new()
	p2p_n_lbl.text = "Seu nome:"
	p2p_n_lbl.add_theme_font_size_override("font_size", 13)
	p2p_n_lbl.add_theme_color_override("font_color", Color("#CFE0D6"))
	p2p_vb.add_child(p2p_n_lbl)

	_p2p_name_edit = LineEdit.new()
	_p2p_name_edit.text = _load_saved_player_name()
	_p2p_name_edit.max_length = 20
	_p2p_name_edit.custom_minimum_size = Vector2(0.0, 46.0)
	_p2p_name_edit.add_theme_font_size_override("font_size", 15)
	p2p_vb.add_child(_p2p_name_edit)

	var p2p_addr_row: HBoxContainer = HBoxContainer.new()
	p2p_addr_row.add_theme_constant_override("separation", 8)
	p2p_vb.add_child(p2p_addr_row)

	var p2p_ip_col: VBoxContainer = VBoxContainer.new()
	p2p_ip_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p2p_ip_col.size_flags_stretch_ratio = 2.0
	p2p_addr_row.add_child(p2p_ip_col)

	_p2p_ip_lbl = Label.new()
	_p2p_ip_lbl.text = "IP do Host:"
	_p2p_ip_lbl.add_theme_font_size_override("font_size", 13)
	_p2p_ip_lbl.add_theme_color_override("font_color", Color("#CFE0D6"))
	p2p_ip_col.add_child(_p2p_ip_lbl)

	_p2p_ip_edit = LineEdit.new()
	_p2p_ip_edit.text = "127.0.0.1"
	_p2p_ip_edit.custom_minimum_size = Vector2(0.0, 46.0)
	_p2p_ip_edit.add_theme_font_size_override("font_size", 15)
	p2p_ip_col.add_child(_p2p_ip_edit)

	var p2p_port_col: VBoxContainer = VBoxContainer.new()
	p2p_port_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p2p_addr_row.add_child(p2p_port_col)

	var port_lbl: Label = Label.new()
	port_lbl.text = "Porta:"
	port_lbl.add_theme_font_size_override("font_size", 13)
	port_lbl.add_theme_color_override("font_color", Color("#CFE0D6"))
	p2p_port_col.add_child(port_lbl)

	_p2p_port_edit = LineEdit.new()
	_p2p_port_edit.text = "7777"
	_p2p_port_edit.max_length = 5
	_p2p_port_edit.custom_minimum_size = Vector2(0.0, 46.0)
	_p2p_port_edit.add_theme_font_size_override("font_size", 15)
	p2p_port_col.add_child(_p2p_port_edit)

	_btn_host = Button.new()
	_btn_host.text = "Hospedar Sala"
	_btn_host.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_button(_btn_host, "#226B50", "#2C8765", "#184F3B", "#7BF1A8", Color.WHITE, 15, Vector2(0.0, 48.0), 10, 1)
	_btn_host.pressed.connect(_on_host_pressed)
	p2p_vb.add_child(_btn_host)

	_btn_join = Button.new()
	_btn_join.text = "Entrar na Sala"
	_btn_join.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_button(_btn_join, "#1B425C", "#24577A", "#143145", "#4EA8DE", Color("#E4F5FF"), 15, Vector2(0.0, 48.0), 10, 1)
	_btn_join.pressed.connect(_on_join_pressed)
	p2p_vb.add_child(_btn_join)

	_btn_disconnect = Button.new()
	_btn_disconnect.text = "Desconectar"
	_btn_disconnect.visible = false
	_btn_disconnect.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_button(_btn_disconnect, "#592528", "#753135", "#401A1C", "#FF758F", Color("#FFE8E8"), 15, Vector2(0.0, 46.0), 10, 1)
	_btn_disconnect.pressed.connect(_on_disconnect_pressed)
	p2p_vb.add_child(_btn_disconnect)

	_p2p_status_label = Label.new()
	_p2p_status_label.text = "Desconectado • Hospede ou informe IP do Host."
	_p2p_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_p2p_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_p2p_status_label.add_theme_font_size_override("font_size", 13)
	_p2p_status_label.add_theme_color_override("font_color", Color("#9FD9BE"))
	p2p_vb.add_child(_p2p_status_label)

	# --- Painel Servidor Web Mobile (limpo, campos altos, avançado recolhido) ---
	_web_panel = PanelContainer.new()
	_web_panel.visible = false
	var web_sb: StyleBoxFlat = _make_box("#13202A", "#4EA8DE", 12, 1)
	web_sb.content_margin_left = 12.0
	web_sb.content_margin_right = 12.0
	web_sb.content_margin_top = 12.0
	web_sb.content_margin_bottom = 12.0
	_web_panel.add_theme_stylebox_override("panel", web_sb)
	s2_vb.add_child(_web_panel)

	var web_vb: VBoxContainer = VBoxContainer.new()
	web_vb.add_theme_constant_override("separation", 8)
	_web_panel.add_child(web_vb)

	var wn_lbl: Label = Label.new()
	wn_lbl.text = "Seu nome na mesa:"
	wn_lbl.add_theme_font_size_override("font_size", 13)
	wn_lbl.add_theme_color_override("font_color", Color("#CFE4F2"))
	web_vb.add_child(wn_lbl)

	_web_name_edit = LineEdit.new()
	_web_name_edit.text = _load_saved_player_name()
	_web_name_edit.max_length = 20
	_web_name_edit.custom_minimum_size = Vector2(0.0, 46.0)
	_web_name_edit.add_theme_font_size_override("font_size", 15)
	web_vb.add_child(_web_name_edit)

	_web_code_lbl = Label.new()
	_web_code_lbl.text = "Código da Sala:"
	_web_code_lbl.add_theme_font_size_override("font_size", 13)
	_web_code_lbl.add_theme_color_override("font_color", Color("#CFE4F2"))
	web_vb.add_child(_web_code_lbl)

	_web_code_edit = LineEdit.new()
	_web_code_edit.placeholder_text = "Ex.: P7K4M2"
	_web_code_edit.max_length = 6
	_web_code_edit.custom_minimum_size = Vector2(0.0, 48.0)
	_web_code_edit.add_theme_font_size_override("font_size", 17)
	_web_code_edit.text_changed.connect(func(new_txt: String) -> void:
		var clean_c: String = _sanitize_room_code_input(new_txt)
		if clean_c != new_txt:
			_web_code_edit.text = clean_c
			_web_code_edit.caret_column = clean_c.length()
	)
	web_vb.add_child(_web_code_edit)

	_btn_web_host = Button.new()
	_btn_web_host.text = "Criar Sala Web"
	_btn_web_host.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_button(_btn_web_host, "#226B50", "#2C8765", "#184F3B", "#7BF1A8", Color.WHITE, 16, Vector2(0.0, 50.0), 10, 1)
	_btn_web_host.pressed.connect(_on_web_host_pressed)
	web_vb.add_child(_btn_web_host)

	_btn_web_join = Button.new()
	_btn_web_join.text = "Entrar com Código"
	_btn_web_join.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_button(_btn_web_join, "#1B425C", "#24577A", "#143145", "#4EA8DE", Color("#E4F5FF"), 16, Vector2(0.0, 50.0), 10, 1)
	_btn_web_join.pressed.connect(_on_web_join_pressed)
	web_vb.add_child(_btn_web_join)

	var web_online_row: HBoxContainer = HBoxContainer.new()
	web_online_row.add_theme_constant_override("separation", 8)
	web_vb.add_child(web_online_row)

	_btn_web_copy = Button.new()
	_btn_web_copy.text = "Copiar Código"
	_btn_web_copy.visible = false
	_btn_web_copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_button(_btn_web_copy, "#3E351A", "#574A24", "#2B2411", "#F5D06F", Color("#FFF3C4"), 14, Vector2(0.0, 44.0), 9, 1)
	_btn_web_copy.pressed.connect(_on_web_copy_code_pressed)
	web_online_row.add_child(_btn_web_copy)

	_btn_web_disconnect = Button.new()
	_btn_web_disconnect.text = "Desconectar"
	_btn_web_disconnect.visible = false
	_btn_web_disconnect.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_button(_btn_web_disconnect, "#592528", "#753135", "#401A1C", "#FF758F", Color("#FFE8E8"), 14, Vector2(0.0, 44.0), 9, 1)
	_btn_web_disconnect.pressed.connect(_on_disconnect_pressed)
	web_online_row.add_child(_btn_web_disconnect)

	_btn_web_adv_toggle = Button.new()
	_btn_web_adv_toggle.text = "⚙ Endereço do Servidor Relay ▾"
	_style_button(_btn_web_adv_toggle, "#15232E", "#1E3242", "#101B24", "#375B73", Color("#9EC2D6"), 12, Vector2(0.0, 44.0), 8, 1)
	_btn_web_adv_toggle.pressed.connect(func() -> void:
		if _web_adv_box != null:
			_web_adv_box.visible = not _web_adv_box.visible
	)
	web_vb.add_child(_btn_web_adv_toggle)

	_web_adv_box = VBoxContainer.new()
	_web_adv_box.visible = false
	_web_adv_box.add_theme_constant_override("separation", 6)
	web_vb.add_child(_web_adv_box)

	_web_sig_url_edit = LineEdit.new()
	_web_sig_url_edit.text = "wss://magnata-do-pampa-signaling.onrender.com"
	_web_sig_url_edit.custom_minimum_size = Vector2(0.0, 44.0)
	_web_sig_url_edit.add_theme_font_size_override("font_size", 12)
	_web_adv_box.add_child(_web_sig_url_edit)

	_btn_turn_toggle = Button.new()
	_btn_turn_toggle.text = "STUN / TURN ▾"
	_btn_turn_toggle.visible = false
	_style_button(_btn_turn_toggle, "#1A2C38", "#243E4F", "#121F28", "#4B7A96", Color("#D3ECF9"), 12, Vector2(0.0, 44.0), 8, 1)
	_btn_turn_toggle.pressed.connect(_on_turn_toggle_pressed)
	_web_adv_box.add_child(_btn_turn_toggle)

	_web_turn_row = HBoxContainer.new()
	_web_turn_row.visible = false
	_web_turn_row.add_theme_constant_override("separation", 6)
	_web_adv_box.add_child(_web_turn_row)

	_web_turn_url_edit = LineEdit.new()
	_web_turn_url_edit.placeholder_text = "turn:host:3478"
	_web_turn_url_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_web_turn_row.add_child(_web_turn_url_edit)

	_web_turn_user_edit = LineEdit.new()
	_web_turn_user_edit.placeholder_text = "User"
	_web_turn_row.add_child(_web_turn_user_edit)

	_web_turn_pass_edit = LineEdit.new()
	_web_turn_pass_edit.placeholder_text = "Pass"
	_web_turn_pass_edit.secret = true
	_web_turn_row.add_child(_web_turn_pass_edit)

	_web_status_label = Label.new()
	_web_status_label.text = "Crie uma sala ou digite o código do Host."
	_web_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_web_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_web_status_label.add_theme_font_size_override("font_size", 13)
	_web_status_label.add_theme_color_override("font_color", Color("#9ED8F5"))
	web_vb.add_child(_web_status_label)

	var s2_nav: HBoxContainer = HBoxContainer.new()
	s2_nav.add_theme_constant_override("separation", 8)
	_step2_panel.add_child(s2_nav)

	_btn_step2_back = Button.new()
	_btn_step2_back.text = "← Modo"
	_btn_step2_back.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_step2_back.size_flags_stretch_ratio = 0.7
	_style_button(_btn_step2_back, "#18261F", "#24382E", "#111C16", "#466354", Color("#CFE3D8"), 16, Vector2(0.0, 62.0), 11, 1)
	_btn_step2_back.pressed.connect(func() -> void: _set_wizard_step(0))
	s2_nav.add_child(_btn_step2_back)

	_btn_step2_next = Button.new()
	_btn_step2_next.text = "AVANÇAR: MESA →"
	_btn_step2_next.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_step2_next.size_flags_stretch_ratio = 1.3
	_style_button(_btn_step2_next, UIStyleTokens.DS_PRIMARY, UIStyleTokens.DS_PRIMARY_HOVER, "#B8870F", "#FFF2C6", Color(UIStyleTokens.DS_ON_PRIMARY), 18, Vector2(0.0, 62.0), 12, 2)
	_btn_step2_next.pressed.connect(func() -> void: _set_wizard_step(2))
	s2_nav.add_child(_btn_step2_next)

	# === ETAPA 3: ESTANCEIROS (1 COLUNA SCROLL + INICIAR NO POLEGAR) ===
	_step3_panel = VBoxContainer.new()
	_step3_panel.visible = false
	_step3_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_step3_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_step3_panel.add_theme_constant_override("separation", 8)
	root_vbox.add_child(_step3_panel)

	_step3_room_banner = PanelContainer.new()
	_step3_room_banner.visible = false
	var s3b_style: StyleBoxFlat = _make_box("#13202A", "#4EA8DE", 10, 1)
	s3b_style.content_margin_left = 10.0
	s3b_style.content_margin_right = 10.0
	s3b_style.content_margin_top = 8.0
	s3b_style.content_margin_bottom = 8.0
	_step3_room_banner.add_theme_stylebox_override("panel", s3b_style)
	_step3_panel.add_child(_step3_room_banner)

	var s3b_vb: VBoxContainer = VBoxContainer.new()
	s3b_vb.add_theme_constant_override("separation", 6)
	_step3_room_banner.add_child(s3b_vb)

	_step3_room_label = Label.new()
	_step3_room_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_step3_room_label.add_theme_font_size_override("font_size", 12)
	_step3_room_label.add_theme_color_override("font_color", Color("#D8ECFA"))
	s3b_vb.add_child(_step3_room_label)

	var s3b_btns: HBoxContainer = HBoxContainer.new()
	s3b_btns.add_theme_constant_override("separation", 8)
	s3b_vb.add_child(s3b_btns)

	_btn_step3_copy = Button.new()
	_btn_step3_copy.text = "Copiar Código"
	_btn_step3_copy.visible = false
	_btn_step3_copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_button(_btn_step3_copy, "#3E351A", "#574A24", "#2B2411", "#F5D06F", Color("#FFF3C4"), 13, Vector2(0.0, 44.0), 8, 1)
	_btn_step3_copy.pressed.connect(_on_web_copy_code_pressed)
	s3b_btns.add_child(_btn_step3_copy)

	_btn_step3_leave = Button.new()
	_btn_step3_leave.text = "Sair da Sala"
	_btn_step3_leave.visible = false
	_btn_step3_leave.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_button(_btn_step3_leave, "#592528", "#753135", "#401A1C", "#FF758F", Color("#FFE8E8"), 13, Vector2(0.0, 44.0), 8, 1)
	_btn_step3_leave.pressed.connect(_on_disconnect_pressed)
	s3b_btns.add_child(_btn_step3_leave)

	var slots_scroll: ScrollContainer = ScrollContainer.new()
	slots_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slots_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	slots_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_step3_panel.add_child(slots_scroll)

	_cards_grid = GridContainer.new()
	_cards_grid.columns = 1
	_cards_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_cards_grid.add_theme_constant_override("v_separation", 10)
	slots_scroll.add_child(_cards_grid)

	_slot_swatch_rows.clear()
	_slot_team_color_pills.clear()
	_slot_up_btns.clear()
	_slot_down_btns.clear()
	for i: int in range(MAX_PLAYERS):
		_slot_pawn_indices.append(i)
		_slot_color_indices.append(i)
		_slot_is_bot.append(i > 0)
		_slot_peer_ids.append(1 if i == 0 else 0)
		_slot_peer_statuses.append("connected")
		var card_panel: PanelContainer = _build_slot_card(i, 1.0, 42.0)
		_cards_grid.add_child(card_panel)
		_slot_rows.append(card_panel)

	_error_label = Label.new()
	_error_label.text = ""
	_error_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_error_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_error_label.add_theme_font_size_override("font_size", 13)
	_error_label.add_theme_color_override("font_color", Color("#FF758F"))
	root_vbox.add_child(_error_label)

	var footer_col: VBoxContainer = VBoxContainer.new()
	footer_col.add_theme_constant_override("separation", 6)
	_step3_panel.add_child(footer_col)

	_summary_pill_label = Label.new()
	_summary_pill_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_summary_pill_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_summary_pill_label.add_theme_font_size_override("font_size", 13)
	_summary_pill_label.add_theme_color_override("font_color", Color("#BFD8CA"))
	footer_col.add_child(_summary_pill_label)

	var footer_row: HBoxContainer = HBoxContainer.new()
	footer_row.add_theme_constant_override("separation", 8)
	footer_col.add_child(footer_row)

	_btn_step3_back = Button.new()
	_btn_step3_back.text = "← Config"
	_btn_step3_back.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_step3_back.size_flags_stretch_ratio = 0.55
	_style_button(_btn_step3_back, "#18261F", "#24382E", "#111C16", "#466354", Color("#CFE3D8"), 16, Vector2(0.0, 62.0), 11, 1)
	_btn_step3_back.pressed.connect(func() -> void: _set_wizard_step(1))
	footer_row.add_child(_btn_step3_back)

	_btn_start = Button.new()
	_btn_start.text = "INICIAR PARTIDA"
	_btn_start.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_start.size_flags_stretch_ratio = 1.45
	_style_button(_btn_start, UIStyleTokens.DS_PRIMARY, UIStyleTokens.DS_PRIMARY_HOVER, "#B8870F", "#FFF2C6", Color(UIStyleTokens.DS_ON_PRIMARY), 19, Vector2(0.0, 62.0), 12, 2)
	_btn_start.pressed.connect(_on_start_pressed)
	footer_row.add_child(_btn_start)

	_refresh_team_controls()
	_refresh_mode_tabs()
	_refresh_wizard_ui()
	_refresh_table_summary()

func _build_slot_card(slot_idx: int, _f_scale: float, _ctrl_h: float) -> PanelContainer:
	var card: PanelContainer = PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var card_style: StyleBoxFlat = _make_box("#14211A", "#2B4034", 12, 1)
	card_style.content_margin_left = 10.0
	card_style.content_margin_right = 10.0
	card_style.content_margin_top = 10.0
	card_style.content_margin_bottom = 10.0
	card.add_theme_stylebox_override("panel", card_style)

	var outer_vb: VBoxContainer = VBoxContainer.new()
	outer_vb.add_theme_constant_override("separation", 8)
	card.add_child(outer_vb)

	var init_color: Color = Color(str(COLOR_OPTIONS[slot_idx]["hex"]))

	# Linha 1 Mobile: Avatar grande + Nome + Humano/Bot + Setas ↑/↓
	var top_hb: HBoxContainer = HBoxContainer.new()
	top_hb.add_theme_constant_override("separation", 8)
	top_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	outer_vb.add_child(top_hb)

	var accent: Panel = Panel.new()
	accent.custom_minimum_size = Vector2(5.0, 52.0)
	var accent_style: StyleBoxFlat = StyleBoxFlat.new()
	accent_style.bg_color = init_color
	accent_style.set_corner_radius_all(3)
	accent.add_theme_stylebox_override("panel", accent_style)
	top_hb.add_child(accent)
	_slot_accent_styles.append(accent_style)

	var medal_btn: Button = Button.new()
	medal_btn.custom_minimum_size = Vector2(54.0, 54.0)
	var medal_style: StyleBoxFlat = _make_box("#0E1712", str(COLOR_OPTIONS[slot_idx]["hex"]), 12, 3)
	medal_btn.add_theme_stylebox_override("normal", medal_style)
	medal_btn.add_theme_stylebox_override("hover", medal_style)
	medal_btn.add_theme_stylebox_override("pressed", medal_style)
	medal_btn.add_theme_stylebox_override("focus", medal_style)
	medal_btn.pressed.connect(func() -> void: _cycle_slot_pawn(slot_idx))
	top_hb.add_child(medal_btn)
	_slot_medal_styles.append(medal_style)

	var medal_margin: MarginContainer = MarginContainer.new()
	medal_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	medal_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	medal_margin.add_theme_constant_override("margin_left", 4)
	medal_margin.add_theme_constant_override("margin_right", 4)
	medal_margin.add_theme_constant_override("margin_top", 4)
	medal_margin.add_theme_constant_override("margin_bottom", 4)
	medal_btn.add_child(medal_margin)

	var medal_tex: TextureRect = TextureRect.new()
	medal_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	medal_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	medal_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var init_pawn_id: String = str(PAWN_OPTIONS[slot_idx]["id"])
	if _pawn_textures.has(init_pawn_id):
		medal_tex.texture = _pawn_textures[init_pawn_id]
	medal_margin.add_child(medal_tex)
	_slot_medal_textures.append(medal_tex)

	var name_col: VBoxContainer = VBoxContainer.new()
	name_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_col.add_theme_constant_override("separation", 3)
	top_hb.add_child(name_col)

	var meta_hb: HBoxContainer = HBoxContainer.new()
	meta_hb.add_theme_constant_override("separation", 6)
	name_col.add_child(meta_hb)

	var idx_lbl: Label = Label.new()
	idx_lbl.text = "#%d" % (slot_idx + 1)
	if _bold_font != null:
		idx_lbl.add_theme_font_override("font", _bold_font)
	idx_lbl.add_theme_font_size_override("font_size", 13)
	idx_lbl.add_theme_color_override("font_color", Color("#F3C969"))
	meta_hb.add_child(idx_lbl)

	var team_badge: Label = Label.new()
	team_badge.visible = false
	if _bold_font != null:
		team_badge.add_theme_font_override("font", _bold_font)
	team_badge.add_theme_font_size_override("font_size", 11)
	meta_hb.add_child(team_badge)
	_slot_team_badges.append(team_badge)

	var name_edit: LineEdit = LineEdit.new()
	name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_edit.custom_minimum_size = Vector2(0.0, 44.0)
	name_edit.add_theme_font_size_override("font_size", 15)
	name_edit.placeholder_text = "Nome..."
	var name_style: StyleBoxFlat = _make_box("#0D1611", "#2E4639", 8, 1)
	name_style.content_margin_left = 10.0
	name_style.content_margin_right = 10.0
	name_edit.add_theme_stylebox_override("normal", name_style)
	name_edit.add_theme_stylebox_override("focus", _make_box("#101D16", "#D4AF37", 8, 2))
	name_edit.text = GENERIC_BOT_NAMES[slot_idx % GENERIC_BOT_NAMES.size()] if slot_idx > 0 else _load_saved_player_name()
	name_edit.max_length = 20
	name_edit.text_submitted.connect(func(_new_txt: String) -> void:
		_on_slot_name_committed(slot_idx)
		name_edit.release_focus()
	)
	name_edit.focus_exited.connect(func() -> void: _on_slot_name_committed(slot_idx))
	name_col.add_child(name_edit)
	_slot_name_edits.append(name_edit)

	var type_btn: Button = Button.new()
	type_btn.pressed.connect(func() -> void: _toggle_slot_type(slot_idx))
	top_hb.add_child(type_btn)
	_slot_type_buttons.append(type_btn)
	_refresh_slot_type_button(slot_idx)

	var btn_up: Button = Button.new()
	btn_up.text = "↑"
	_style_button(btn_up, "#1A2B22", "#263E31", "#111D17", "#486858", Color("#E4F5EC"), 15, Vector2(44.0, 44.0), 8, 1)
	btn_up.pressed.connect(func() -> void: _move_slot(slot_idx, -1))
	top_hb.add_child(btn_up)
	_slot_up_btns.append(btn_up)

	var btn_down: Button = Button.new()
	btn_down.text = "↓"
	_style_button(btn_down, "#1A2B22", "#263E31", "#111D17", "#486858", Color("#E4F5EC"), 15, Vector2(44.0, 44.0), 8, 1)
	btn_down.pressed.connect(func() -> void: _move_slot(slot_idx, 1))
	top_hb.add_child(btn_down)
	_slot_down_btns.append(btn_down)

	# Linha 2 Mobile: Seletor de Peão largo + Linha Tátil de Cores embaixo
	var pawn_sel: OptionButton = OptionButton.new()
	pawn_sel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pawn_sel.custom_minimum_size = Vector2(0.0, 44.0)
	pawn_sel.clip_text = true
	pawn_sel.add_theme_font_size_override("font_size", 14)
	for p_i: int in range(PAWN_OPTIONS.size()):
		pawn_sel.add_item(str(PAWN_OPTIONS[p_i]["name"]), p_i)
	pawn_sel.select(slot_idx)
	pawn_sel.item_selected.connect(func(item_idx: int) -> void: _on_slot_pawn_changed(slot_idx, item_idx))
	outer_vb.add_child(pawn_sel)
	_slot_pawn_selects.append(pawn_sel)

	var swatches_row: HBoxContainer = HBoxContainer.new()
	swatches_row.add_theme_constant_override("separation", 8)
	outer_vb.add_child(swatches_row)
	_slot_swatch_rows.append(swatches_row)

	var slot_swatches: Array = []
	for c_i: int in range(COLOR_OPTIONS.size()):
		var sw_btn: Button = Button.new()
		sw_btn.custom_minimum_size = Vector2(0.0, 36.0)
		sw_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var color_idx_ref: int = c_i
		sw_btn.pressed.connect(func() -> void: _on_slot_color_changed(slot_idx, color_idx_ref))
		swatches_row.add_child(sw_btn)
		slot_swatches.append(sw_btn)
	_slot_color_buttons.append(slot_swatches)

	var team_col_pill: Label = Label.new()
	team_col_pill.visible = false
	if _bold_font != null:
		team_col_pill.add_theme_font_override("font", _bold_font)
	team_col_pill.add_theme_font_size_override("font_size", 13)
	outer_vb.add_child(team_col_pill)
	_slot_team_color_pills.append(team_col_pill)

	_refresh_slot_color_visuals(slot_idx)
	return card

func _on_viewport_size_changed() -> void:
	if _cards_grid != null:
		_cards_grid.columns = 1
	_layout_puzzle_hub()

func _refresh_mode_tabs() -> void:
	if _btn_mode_local != null:
		if _active_mode_tab == MODE_TAB_LOCAL:
			_style_button(_btn_mode_local, "#234938", "#2C5C47", "#1A372A", "#E9C46A", Color("#FFF6D6"), 15, Vector2(0.0, 82.0), 12, 2)
		else:
			_style_button(_btn_mode_local, "#15211B", "#1E2E26", "#101914", "#2B4035", Color("#A7BDB0"), 15, Vector2(0.0, 82.0), 12, 1)
	if _btn_mode_p2p != null:
		if _active_mode_tab == MODE_TAB_ENET:
			_style_button(_btn_mode_p2p, "#1B4236", "#255949", "#132E26", "#52B788", Color("#E8FFF2"), 15, Vector2(0.0, 82.0), 12, 2)
		else:
			_style_button(_btn_mode_p2p, "#15211B", "#1E2E26", "#101914", "#2B4035", Color("#A7BDB0"), 15, Vector2(0.0, 82.0), 12, 1)
	if _btn_mode_web != null:
		if _active_mode_tab == MODE_TAB_WEBRTC:
			_style_button(_btn_mode_web, "#1A3E4C", "#235366", "#132D38", "#4EA8DE", Color("#E4F6FF"), 15, Vector2(0.0, 82.0), 12, 2)
		else:
			_style_button(_btn_mode_web, "#15211B", "#1E2E26", "#101914", "#2B4035", Color("#A7BDB0"), 15, Vector2(0.0, 82.0), 12, 1)
	if _btn_mode_puzzles != null:
		_style_button(_btn_mode_puzzles, "#231B16", "#33251D", "#1A1412", "#B86B35", Color("#F5D06F"), 15, Vector2(0.0, 82.0), 12, 2)
	if _p2p_panel != null:
		_p2p_panel.visible = (_active_mode_tab == MODE_TAB_ENET)
	if _web_panel != null:
		_web_panel.visible = (_active_mode_tab == MODE_TAB_WEBRTC)

func _refresh_wizard_ui() -> void:
	super._refresh_wizard_ui()
	for i: int in range(_step_pill_btns.size()):
		var sb: Button = _step_pill_btns[i]
		if sb != null:
			sb.custom_minimum_size = Vector2(0.0, 48.0)
			sb.add_theme_font_size_override("font_size", 14)
	if _btn_intent_host != null:
		_btn_intent_host.custom_minimum_size = Vector2(0.0, 48.0)
		_btn_intent_host.add_theme_font_size_override("font_size", 14)
	if _btn_intent_join != null:
		_btn_intent_join.custom_minimum_size = Vector2(0.0, 48.0)
		_btn_intent_join.add_theme_font_size_override("font_size", 14)

func _refresh_rules_mode_buttons() -> void:
	if _btn_rules_dynamic == null or _btn_rules_classic == null:
		return
	if _rules_mode == "dynamic":
		_style_button(_btn_rules_dynamic, "#24543B", "#2F6E4D", "#1A3D2B", "#F5D06F", Color("#FFF8D6"), 14, Vector2(0.0, 46.0), 9, 2)
	else:
		_style_button(_btn_rules_dynamic, "#14211A", "#1E3228", "#0F1813", "#364F41", Color("#9FB8AA"), 14, Vector2(0.0, 46.0), 9, 1)
	if _btn_rules_express != null:
		if _rules_mode == "express":
			_style_button(_btn_rules_express, "#24543B", "#2F6E4D", "#1A3D2B", "#F5D06F", Color("#FFF8D6"), 14, Vector2(0.0, 46.0), 9, 2)
		else:
			_style_button(_btn_rules_express, "#14211A", "#1E3228", "#0F1813", "#364F41", Color("#9FB8AA"), 14, Vector2(0.0, 46.0), 9, 1)
	if _rules_mode == "classic":
		_style_button(_btn_rules_classic, "#24543B", "#2F6E4D", "#1A3D2B", "#F5D06F", Color("#FFF8D6"), 14, Vector2(0.0, 46.0), 9, 2)
	else:
		_style_button(_btn_rules_classic, "#14211A", "#1E3228", "#0F1813", "#364F41", Color("#9FB8AA"), 14, Vector2(0.0, 46.0), 9, 1)

func _refresh_count_buttons() -> void:
	for i: int in range(_count_buttons.size()):
		var n: int = MIN_PLAYERS + i
		var active: bool = (n == _player_count)
		if active:
			_style_button(_count_buttons[i], UIStyleTokens.DS_PRIMARY, UIStyleTokens.DS_PRIMARY_HOVER, "#B8870F", "#FFF2C6", Color(UIStyleTokens.DS_ON_PRIMARY), 16, Vector2(0.0, 46.0), 9, 2)
		else:
			_style_button(_count_buttons[i], "#1D2E25", "#294034", "#15221B", "#375244", Color("#DCE8E0"), 16, Vector2(0.0, 46.0), 9, 1)

func _refresh_team_controls() -> void:
	if _btn_team_ffa != null:
		if _team_mode == "ffa":
			_style_button(_btn_team_ffa, "#24543B", "#2F6E4D", "#1A3D2B", "#F5D06F", Color("#FFF8D6"), 14, Vector2(0.0, 44.0), 8, 2)
		else:
			_style_button(_btn_team_ffa, "#15211B", "#1E2E26", "#101914", "#2B4035", Color("#9FB8AA"), 14, Vector2(0.0, 44.0), 8, 1)
	if _btn_team_2v2 != null:
		if _team_mode == "2v2":
			_style_button(_btn_team_2v2, "#24543B", "#2F6E4D", "#1A3D2B", "#F5D06F", Color("#FFF8D6"), 14, Vector2(0.0, 44.0), 8, 2)
		else:
			_style_button(_btn_team_2v2, "#15211B", "#1E2E26", "#101914", "#2B4035", Color("#9FB8AA"), 14, Vector2(0.0, 44.0), 8, 1)
	if _btn_team_3v3 != null:
		if _team_mode == "3v3":
			_style_button(_btn_team_3v3, "#24543B", "#2F6E4D", "#1A3D2B", "#F5D06F", Color("#FFF8D6"), 14, Vector2(0.0, 44.0), 8, 2)
		else:
			_style_button(_btn_team_3v3, "#15211B", "#1E2E26", "#101914", "#2B4035", Color("#9FB8AA"), 14, Vector2(0.0, 44.0), 8, 1)
	if _btn_team_2v2v2 != null:
		if _team_mode == "2v2v2":
			_style_button(_btn_team_2v2v2, "#24543B", "#2F6E4D", "#1A3D2B", "#F5D06F", Color("#FFF8D6"), 14, Vector2(0.0, 44.0), 8, 2)
		else:
			_style_button(_btn_team_2v2v2, "#15211B", "#1E2E26", "#101914", "#2B4035", Color("#9FB8AA"), 14, Vector2(0.0, 44.0), 8, 1)
	if _btn_team_theme != null:
		_btn_team_theme.visible = (_team_mode != "ffa")
		var preset_lbl: String = str(TEAM_PRESETS[clampi(_team_preset_idx, 0, TEAM_PRESETS.size() - 1)].get("label", "Equipes"))
		_btn_team_theme.text = "Tema: %s" % preset_lbl
		_style_button(_btn_team_theme, "#1B2E3B", "#254052", "#13212B", "#4EA8DE", Color("#DDF4FF"), 13, Vector2(0.0, 44.0), 8, 1)
	for i: int in range(_slot_team_badges.size()):
		var lbl: Label = _slot_team_badges[i]
		if lbl == null:
			continue
		var t_info: Dictionary = _get_slot_team_info(i)
		if t_info.is_empty():
			lbl.visible = false
		else:
			lbl.visible = true
			lbl.text = "[%s]" % str(t_info.get("name", "Equipe")).to_upper()
			lbl.add_theme_color_override("font_color", Color(str(t_info.get("hex", "#F5D06F"))))
	for i: int in range(_slot_accent_styles.size()):
		_refresh_slot_color_visuals(i)
	_refresh_reorder_buttons()

func _refresh_slot_type_button(slot_idx: int) -> void:
	var btn: Button = _slot_type_buttons[slot_idx]
	var is_bot: bool = _slot_is_bot[slot_idx]
	var peer_id: int = _slot_peer_ids[slot_idx] if slot_idx < _slot_peer_ids.size() else 0
	var peer_status: String = _slot_peer_statuses[slot_idx] if slot_idx < _slot_peer_statuses.size() else "connected"
	if _net_mode != 0:
		if is_bot:
			btn.text = "[BOT]"
			_style_button(btn, "#1B3647", "#244960", "#132733", "#4EA8DE", Color("#D8F3FF"), 12, Vector2(78.0, 44.0), 8, 1)
		elif peer_status == "connecting":
			btn.text = "..."
			_style_button(btn, "#423318", "#594520", "#2E2311", "#F3C969", Color("#FFF0B8"), 12, Vector2(78.0, 44.0), 8, 1)
		elif peer_id == _local_peer_id:
			btn.text = "VOCÊ"
			_style_button(btn, "#205941", "#2B7556", "#163F2E", "#FFD166", Color("#FFF8D6"), 12, Vector2(78.0, 44.0), 8, 2)
		elif peer_id == 1:
			btn.text = "HOST"
			_style_button(btn, "#1D4A38", "#27634B", "#143528", "#E9C46A", Color("#FFF3C4"), 12, Vector2(78.0, 44.0), 8, 1)
		else:
			btn.text = "ONLINE"
			_style_button(btn, "#1D4A38", "#27634B", "#143528", "#52B788", Color("#E8FFF2"), 12, Vector2(78.0, 44.0), 8, 1)
		btn.disabled = true
	else:
		btn.disabled = false
		if is_bot:
			btn.text = "[BOT]"
			_style_button(btn, "#1B3647", "#244960", "#132733", "#4EA8DE", Color("#D8F3FF"), 13, Vector2(76.0, 44.0), 8, 1)
		else:
			btn.text = "Humano"
			_style_button(btn, "#1D4A38", "#27634B", "#143528", "#52B788", Color("#E8FFF2"), 13, Vector2(76.0, 44.0), 8, 1)
