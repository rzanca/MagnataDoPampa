extends CanvasLayer

signal start_match_requested(player_configs: Array[Dictionary])
signal help_requested
signal settings_requested
signal trophies_requested
signal quit_game_requested
signal host_room_requested(port: int, player_name: String)
signal join_room_requested(address: String, port: int, player_name: String)
signal host_web_room_requested(signaling_url: String, player_name: String, turn_cfg: Dictionary)
signal join_web_room_requested(signaling_url: String, room_code: String, player_name: String, turn_cfg: Dictionary)
signal disconnect_network_requested
signal lobby_config_changed
signal lobby_slot_pref_requested(pawn_idx: int, color_idx: int, player_name: String)
signal rules_mode_changed(mode_id: String)
signal dynamic_options_changed(opts: Dictionary)
signal house_rules_changed(opts: Dictionary)
signal resume_autosave_requested
signal web_tab_opened(signaling_url: String)
signal puzzle_selected(scenario: Resource)

const UIStyleTokens = preload("res://ui/shared/UIStyleTokens.gd")
const PlatformProfileAdapter = preload("res://ui/shared/PlatformProfileAdapter.gd")
const BuildInfoClass = preload("res://core/BuildInfo.gd")
const PuzzleScenarioClass = preload("res://core/PuzzleScenarioResource.gd")
const RulesHelpData = preload("res://ui/shared/RulesHelpData.gd")

const MAX_PLAYERS: int = 6
const MIN_PLAYERS: int = 2
const MODE_TAB_LOCAL: int = 0
const MODE_TAB_ENET: int = 1
const MODE_TAB_WEBRTC: int = 2

const GENERIC_BOT_NAMES: Array[String] = [
	"Pedro",
	"Mariana",
	"Lucas",
	"Carla",
	"Rafael",
	"Fernanda"
]

const PAWN_OPTIONS: Array[Dictionary] = [
	{ "id": "cuia", "name": "Cuia de Chimarrão", "code": "CU" },
	{ "id": "quero_quero", "name": "Quero-Quero", "code": "QQ" },
	{ "id": "espeto", "name": "Espeto de Churrasco", "code": "ES" },
	{ "id": "cavalo", "name": "Cavalo Crioulo", "code": "CV" },
	{ "id": "chapeu", "name": "Chapéu Gaúcho", "code": "CH" },
	{ "id": "facao", "name": "Facão", "code": "FA" }
]

const COLOR_OPTIONS: Array[Dictionary] = [
	{ "name": "Carmim", "hex": "#E11D48" },
	{ "name": "Esmeralda", "hex": "#10B981" },
	{ "name": "Ouro Vivo", "hex": "#FACC15" },
	{ "name": "Azul Cobalto", "hex": "#2563EB" },
	{ "name": "Magenta", "hex": "#C026D3" },
	{ "name": "Pérola", "hex": "#F1F5F9" }
]
const TEAM_PRESETS: Array[Dictionary] = [
	{
		"label": "Tradições do Sul",
		"teams": [
			{ "id": 0, "name": "Maragatos", "hex": "#D62839", "code": "MAR" },
			{ "id": 1, "name": "Chimangos", "hex": "#2EA8E0", "code": "CHI" },
			{ "id": 2, "name": "Farrapos", "hex": "#22C55E", "code": "FAR" }
		]
	},
	{
		"label": "Regiões Gaúchas",
		"teams": [
			{ "id": 0, "name": "Fronteira", "hex": "#22C55E", "code": "FRN" },
			{ "id": 1, "name": "Serra", "hex": "#A855F7", "code": "SER" },
			{ "id": 2, "name": "Campanha", "hex": "#F97316", "code": "CAM" }
		]
	},
	{
		"label": "Cores do Pampa",
		"teams": [
			{ "id": 0, "name": "Pampa Verde", "hex": "#16A34A", "code": "VER" },
			{ "id": 1, "name": "Céu Azul", "hex": "#2563EB", "code": "AZU" },
			{ "id": 2, "name": "Terra Roxa", "hex": "#C026D3", "code": "ROX" }
		]
	}
]

var _profile_adapter: RefCounted = null
var _is_touch_mode: bool = false
var _bold_font: SystemFont = null
var _pawn_textures: Dictionary[String, Texture2D] = {}

var _player_count: int = 2
var _main_card: PanelContainer
var _cards_grid: GridContainer
var _count_buttons: Array[Button] = []
var _btn_count_minus: Button = null
var _btn_count_plus: Button = null
var _roster_hint_label: Label = null
var _error_label: Label

var _slot_rows: Array[PanelContainer] = []
var _slot_active: Array[bool] = []
var _slot_active_buttons: Array[Button] = []
var _slot_team_assignments: Array[int] = [0, 1, 0, 1, 0, 1]
var _slot_accent_styles: Array[StyleBoxFlat] = []
var _slot_medal_styles: Array[StyleBoxFlat] = []
var _slot_medal_textures: Array[TextureRect] = []
var _slot_is_bot: Array[bool] = []
var _slot_type_buttons: Array[Button] = []
var _slot_name_edits: Array[LineEdit] = []
var _slot_pawn_selects: Array[OptionButton] = []
var _slot_color_buttons: Array[Array] = []
var _slot_pawn_indices: Array[int] = []
var _slot_color_indices: Array[int] = []
var _slot_peer_ids: Array[int] = []
var _slot_peer_statuses: Array[String] = []
var _slot_team_badges: Array[Button] = []
var _slot_swatch_rows: Array[HBoxContainer] = []
var _slot_team_color_pills: Array[Label] = []
var _slot_up_btns: Array[Button] = []
var _slot_down_btns: Array[Button] = []
var _team_mode: String = "ffa" # "ffa" | "2v2" | "3v3" | "2v2v2"
var _team_preset_idx: int = 0
var _btn_team_ffa: Button
var _btn_team_2v2: Button
var _btn_team_3v3: Button
var _btn_team_2v2v2: Button
var _btn_team_theme: Button
var _updating_slots: bool = false

# Fluxo em 3 Etapas (1: Modo | 2: Configurações & Sala | 3: Estanceiros & Iniciar)
var _wizard_step: int = 0
var _net_intent: String = "host" # "host" | "join"
var _step_pill_btns: Array[Button] = []
var _step1_panel: VBoxContainer
var _step2_panel: VBoxContainer
var _step3_panel: VBoxContainer
var _host_config_box: PanelContainer
var _net_intent_panel: PanelContainer
var _btn_intent_host: Button
var _btn_intent_join: Button
var _btn_step1_next: Button
var _btn_step2_back: Button
var _btn_step2_next: Button
var _btn_step3_back: Button
var _step3_room_banner: PanelContainer
var _step3_room_label: Label
var _btn_step3_copy: Button
var _btn_step3_leave: Button
var _p2p_ip_lbl: Label
var _web_code_lbl: Label
var _p2p_mode_badge: Label

# Controles de Modo Local vs P2P LAN (ENet) vs Multiplayer Web
var _active_mode_tab: int = MODE_TAB_LOCAL
var _net_mode: int = 0 # 0=LOCAL, 1=HOST, 2=CLIENT
var _net_transport: int = 0 # 0=NONE, 1=ENET, 2=WEBRTC (WSS Relay)
var _net_session_ready: bool = true
var _lan_endpoint: String = ""
var _local_peer_id: int = 1
var _web_room_code: String = ""
var _connected_peers: Array[Dictionary] = []
var _btn_mode_local: Button
var _btn_mode_p2p: Button
var _btn_mode_web: Button
var _btn_mode_puzzles: Button
var _puzzle_hub_overlay: Control = null
var _puzzle_hub_card: PanelContainer = null
var _puzzle_hub_scroll: ScrollContainer = null
var _puzzle_hub_list: VBoxContainer = null
var _puzzle_hub_close_btn: Button = null

var _p2p_panel: PanelContainer
var _p2p_name_edit: LineEdit
var _p2p_ip_edit: LineEdit
var _p2p_port_edit: LineEdit
var _btn_host: Button
var _btn_join: Button
var _btn_disconnect: Button
var _p2p_status_label: Label

var _web_panel: PanelContainer
var _web_name_edit: LineEdit
var _web_code_edit: LineEdit
var _web_sig_url_edit: LineEdit
var _btn_web_host: Button
var _btn_web_join: Button
var _btn_web_copy: Button
var _btn_web_disconnect: Button
var _btn_turn_toggle: Button
var _web_turn_row: HBoxContainer
var _web_turn_url_edit: LineEdit
var _web_turn_user_edit: LineEdit
var _web_turn_pass_edit: LineEdit
var _web_status_label: Label

var _btn_start: Button
var _btn_quit: Button
var _btn_resume_autosave: Button = null
var _btn_rules_dynamic: Button
var _btn_rules_express: Button = null
var _btn_rules_classic: Button
var _rules_mode: String = "dynamic"
var _rules_desc_card: PanelContainer = null
var _rules_desc_label: Label = null
var _dynamic_opts_box: PanelContainer = null
var _dyn_btn_draft: Button = null
var _dyn_btn_seasons: Button = null
var _dyn_btn_missions: Button = null
var _dyn_btn_rounds: Button = null
var _dyn_btn_monopolies: Button = null
var _dyn_btn_worth: Button = null
var _dynamic_options: Dictionary = {
	"initial_draft": true,
	"seasons_enabled": true,
	"secret_missions": true,
	"round_limit": 30,
	"monopoly_goal": 3,
	"net_worth_goal": 12000
}
var _house_rules_box: PanelContainer = null
var _hr_btn_auction: Button = null
var _hr_btn_cash: Button = null
var _hr_btn_jail_rent: Button = null
var _hr_btn_fim_de_safra: Button = null
var _hr_btn_periodic_auction: Button = null
var _house_rules: Dictionary = {
	"auction_on_decline": false,
	"starting_cash": 2558,
	"rent_in_jail": true,
	"fim_de_safra": false,
	"auction_interval_rounds": 3
}
var _rule_help_overlay: Control = null
var _rule_help_card: PanelContainer = null
var _rule_help_title_lbl: Label = null
var _rule_help_what_lbl: Label = null
var _rule_help_how_lbl: Label = null
var _rule_help_numbers_lbl: Label = null
var _rule_help_tip_lbl: Label = null
var _rule_help_close_btn: Button = null
var _summary_pill_label: Label
var _quick_buttons: Array[Button] = []
var _brand_emblem_tex: Texture2D = null
var _brand_banner_tex: Texture2D = null
var _version_info: Dictionary = {}
var _version_badge_label: Label
var _update_pill_btn: Button
var _update_target_url: String = ""
var _update_http: HTTPRequest = null

func _resolve_platform_profile() -> RefCounted:
	return PlatformProfileAdapter.create_for_mobile_flag(PlatformProfileAdapter.resolve_is_mobile(get_tree()))

func get_ui_profile_id() -> String:
	if _profile_adapter != null:
		return str(_profile_adapter.get("profile_name"))
	return "android" if _is_touch_mode else "desktop"

func _ready() -> void:
	layer = 10
	_profile_adapter = _resolve_platform_profile()
	_is_touch_mode = bool(_profile_adapter.get("is_mobile")) if _profile_adapter != null else false
	_bold_font = UIStyleTokens.create_bold_font()
	_preload_pawn_textures()
	_build_ui()
	UIStyleTokens.configure_all_touch_scrolls(self)
	_refresh_count_buttons()
	_refresh_visible_slots()
	call_deferred("_check_for_updates_async")
	var vp: Viewport = get_viewport()
	if vp != null:
		vp.size_changed.connect(_on_viewport_size_changed)
	_on_viewport_size_changed()

func open_screen() -> void:
	visible = true
	hide_puzzle_hub()
	if _error_label != null:
		_error_label.text = ""
	_updating_slots = false
	if _net_mode == 0:
		_wizard_step = 0
	elif _net_mode == 2:
		_wizard_step = 2
	_refresh_wizard_ui()
	_refresh_visible_slots()
	_refresh_exclusive_choices()
	refresh_puzzle_hub()
	_on_viewport_size_changed()

func close_screen() -> void:
	visible = false

func _load_texture_safe(path: String) -> Texture2D:
	if ResourceLoader.exists(path):
		var loaded: Resource = ResourceLoader.load(path)
		if loaded is Texture2D:
			return loaded as Texture2D
	var abs_path: String = ProjectSettings.globalize_path(path)
	if FileAccess.file_exists(abs_path):
		var img: Image = Image.load_from_file(abs_path)
		if img != null and not img.is_empty():
			return ImageTexture.create_from_image(img)
	return null

func _preload_pawn_textures() -> void:
	_pawn_textures.clear()
	for opt: Dictionary in PAWN_OPTIONS:
		var pid: String = str(opt["id"])
		var tex: Texture2D = _load_texture_safe("res://assets/pawns/%s.png" % pid)
		if tex != null:
			_pawn_textures[pid] = tex
	_brand_emblem_tex = _load_texture_safe("res://assets/brand/magnata_emblem.png")
	_brand_banner_tex = _load_texture_safe("res://assets/brand/magnata_banner.jpg")

func _make_box(bg_hex: String, border_hex: String, radius: int = 12, border_w: int = 2, shadow: int = 0) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = Color(bg_hex)
	sb.border_color = Color(border_hex)
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(UIStyleTokens.ds_radius(radius))
	if shadow > 0:
		sb.shadow_size = mini(shadow, 8)
		sb.shadow_color = Color(0.0, 0.0, 0.0, 0.30)
	return sb

func _style_button(
	btn: Button,
	normal_hex: String,
	hover_hex: String,
	pressed_hex: String,
	border_hex: String,
	text_col: Color,
	font_sz: int,
	min_size: Vector2,
	radius: int = 10,
	border_w: int = 1
) -> void:
	btn.custom_minimum_size = UIStyleTokens.touch_min_size(min_size, _is_touch_mode)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	if _bold_font != null:
		btn.add_theme_font_override("font", _bold_font)
	btn.add_theme_font_size_override("font_size", font_sz)
	btn.add_theme_color_override("font_color", text_col)
	btn.add_theme_color_override("font_hover_color", text_col)
	btn.add_theme_color_override("font_pressed_color", text_col)
	btn.add_theme_stylebox_override("normal", _make_box(normal_hex, border_hex, radius, border_w))
	btn.add_theme_stylebox_override("hover", _make_box(hover_hex, UIStyleTokens.DS_PRIMARY_HOVER, radius, border_w))
	btn.add_theme_stylebox_override("pressed", _make_box(pressed_hex, "#FFF3C4", radius, border_w))
	btn.add_theme_stylebox_override("focus", _make_box(hover_hex, "#F3C969", radius, maxi(2, border_w)))

func _build_ui() -> void:
	var f_scale: float = 1.18 if _is_touch_mode else 1.0
	var ctrl_h: float = 46.0 if _is_touch_mode else 38.0

	if _brand_banner_tex != null:
		var banner_bg: TextureRect = TextureRect.new()
		banner_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		banner_bg.texture = _brand_banner_tex
		banner_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		banner_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		banner_bg.modulate = Color(1.0, 1.0, 1.0, 0.28)
		banner_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(banner_bg)

	var backdrop: ColorRect = ColorRect.new()
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.03, 0.06, 0.04, 0.84)
	add_child(backdrop)

	var outer_margin: MarginContainer = MarginContainer.new()
	outer_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var pad_outer: int = 20 if _is_touch_mode else 28
	outer_margin.add_theme_constant_override("margin_left", pad_outer)
	outer_margin.add_theme_constant_override("margin_right", pad_outer)
	outer_margin.add_theme_constant_override("margin_top", pad_outer)
	outer_margin.add_theme_constant_override("margin_bottom", pad_outer)
	add_child(outer_margin)

	var center: CenterContainer = CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outer_margin.add_child(center)

	_main_card = PanelContainer.new()
	_main_card.custom_minimum_size = Vector2(1320.0, 760.0)
	_main_card.add_theme_stylebox_override("panel", _make_box(UIStyleTokens.DS_SURFACE, UIStyleTokens.DS_PRIMARY, 10, 2, 8))
	center.add_child(_main_card)

	var card_margin: MarginContainer = MarginContainer.new()
	var card_pad_h: int = 26 if _is_touch_mode else 32
	var card_pad_v: int = 20 if _is_touch_mode else 24
	card_margin.add_theme_constant_override("margin_left", card_pad_h)
	card_margin.add_theme_constant_override("margin_right", card_pad_h)
	card_margin.add_theme_constant_override("margin_top", card_pad_v)
	card_margin.add_theme_constant_override("margin_bottom", card_pad_v)
	_main_card.add_child(card_margin)

	var root_vbox: VBoxContainer = VBoxContainer.new()
	root_vbox.add_theme_constant_override("separation", 14)
	card_margin.add_child(root_vbox)

	# --- Cabeçalho Hero com Faixa Banner ---
	var header_banner: PanelContainer = PanelContainer.new()
	header_banner.clip_contents = true
	var hb_style: StyleBoxFlat = _make_box("#132119", "#355443", 14, 1)
	header_banner.add_theme_stylebox_override("panel", hb_style)
	root_vbox.add_child(header_banner)

	if _brand_banner_tex != null:
		var hb_tex: TextureRect = TextureRect.new()
		hb_tex.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		hb_tex.texture = _brand_banner_tex
		hb_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		hb_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		hb_tex.modulate = Color(1.0, 1.0, 1.0, 0.42)
		hb_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
		header_banner.add_child(hb_tex)

	var hb_veil: ColorRect = ColorRect.new()
	hb_veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hb_veil.color = Color(0.04, 0.08, 0.055, 0.68)
	hb_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header_banner.add_child(hb_veil)

	var hb_margin: MarginContainer = MarginContainer.new()
	hb_margin.add_theme_constant_override("margin_left", 14)
	hb_margin.add_theme_constant_override("margin_right", 14)
	hb_margin.add_theme_constant_override("margin_top", 10)
	hb_margin.add_theme_constant_override("margin_bottom", 10)
	header_banner.add_child(hb_margin)

	var header_row: Container = HFlowContainer.new() if _is_touch_mode else HBoxContainer.new()
	if header_row is HBoxContainer:
		(header_row as HBoxContainer).alignment = BoxContainer.ALIGNMENT_CENTER
	header_row.add_theme_constant_override("separation" if not _is_touch_mode else "h_separation", 12)
	if _is_touch_mode:
		header_row.add_theme_constant_override("v_separation", 8)
		(header_row as HFlowContainer).alignment = FlowContainer.ALIGNMENT_CENTER
	hb_margin.add_child(header_row)

	var left_nav: HBoxContainer = HBoxContainer.new()
	left_nav.add_theme_constant_override("separation", 8)
	header_row.add_child(left_nav)

	var btn_settings: Button = Button.new()
	btn_settings.text = "Ajustes"
	_style_button(
		btn_settings,
		"#1A2D23",
		"#254032",
		"#132119",
		"#C9A227",
		Color("#F8E5A8"),
		roundi(13.5 * f_scale),
		Vector2(104.0, ctrl_h),
		10,
		1
	)
	btn_settings.pressed.connect(func() -> void: settings_requested.emit())
	left_nav.add_child(btn_settings)

	var btn_help: Button = Button.new()
	btn_help.text = "Regras"
	_style_button(
		btn_help,
		"#1A2D23",
		"#254032",
		"#132119",
		"#4E7863",
		Color("#E9F5EE"),
		roundi(13.5 * f_scale),
		Vector2(104.0, ctrl_h),
		10,
		1
	)
	btn_help.pressed.connect(func() -> void: help_requested.emit())
	left_nav.add_child(btn_help)

	var btn_trophies: Button = Button.new()
	btn_trophies.text = "Troféus"
	btn_trophies.tooltip_text = "Conquistas e Troféus de Carreira no Magnata do Pampa"
	_style_button(
		btn_trophies,
		"#242214",
		"#38331B",
		"#19170D",
		"#D4AF37",
		Color("#FFF2C6"),
		roundi(13.5 * f_scale),
		Vector2(104.0, ctrl_h),
		10,
		1
	)
	btn_trophies.pressed.connect(func() -> void: trophies_requested.emit())
	left_nav.add_child(btn_trophies)

	var title_vbox: VBoxContainer = VBoxContainer.new()
	title_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_vbox.add_theme_constant_override("separation", 4)
	header_row.add_child(title_vbox)

	var crest_row: HBoxContainer = HBoxContainer.new()
	crest_row.alignment = BoxContainer.ALIGNMENT_CENTER
	crest_row.add_theme_constant_override("separation", 14)
	title_vbox.add_child(crest_row)

	var crest_dim: float = 58.0 if _is_touch_mode else 52.0
	var hero_crest_tex: Texture2D = _brand_emblem_tex if _brand_emblem_tex != null else _pawn_textures.get("cuia", null)
	if hero_crest_tex != null:
		var brand_crest: TextureRect = TextureRect.new()
		brand_crest.texture = hero_crest_tex
		brand_crest.custom_minimum_size = Vector2(crest_dim, crest_dim)
		brand_crest.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		brand_crest.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		crest_row.add_child(brand_crest)

	var title_lbl: Label = Label.new()
	title_lbl.text = "MAGNATA DO PAMPA"
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if _bold_font != null:
		title_lbl.add_theme_font_override("font", _bold_font)
	title_lbl.add_theme_font_size_override("font_size", roundi(35.0 * f_scale))
	title_lbl.add_theme_color_override("font_color", Color("#F5D06F"))
	crest_row.add_child(title_lbl)

	var subtitle_lbl: Label = Label.new()
	subtitle_lbl.text = "Preparação da Peleia  •  Estância Central  •  P$ 2.558 iniciais (Pilas)"
	subtitle_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle_lbl.add_theme_font_size_override("font_size", roundi(12.5 * f_scale))
	subtitle_lbl.add_theme_color_override("font_color", Color("#A7C2B2"))
	title_vbox.add_child(subtitle_lbl)

	_version_info = BuildInfoClass.load_version_info()
	var version_row: HBoxContainer = HBoxContainer.new()
	version_row.alignment = BoxContainer.ALIGNMENT_CENTER
	version_row.add_theme_constant_override("separation", 10)
	title_vbox.add_child(version_row)

	_version_badge_label = Label.new()
	_version_badge_label.text = "Build %s" % BuildInfoClass.get_display_version(_version_info)
	_version_badge_label.add_theme_font_size_override("font_size", roundi(11.5 * f_scale))
	_version_badge_label.add_theme_color_override("font_color", Color("#8FA899"))
	version_row.add_child(_version_badge_label)

	_update_pill_btn = Button.new()
	_update_pill_btn.visible = false
	_update_pill_btn.text = "Atualização disponível"
	_style_button(_update_pill_btn, "#1F4731", "#2B6143", "#163323", "#52B788", Color("#E8FFF2"), roundi(11.5 * f_scale), Vector2(180.0, 26.0 if not _is_touch_mode else 32.0), 8, 1)
	_update_pill_btn.pressed.connect(_on_update_pill_pressed)
	version_row.add_child(_update_pill_btn)

	_btn_quit = Button.new()
	_btn_quit.text = "Fechar Jogo"
	_btn_quit.tooltip_text = "Encerrar Magnata do Pampa com segurança"
	_btn_quit.visible = not OS.has_feature("web")
	_style_button(
		_btn_quit,
		"#3E1D21",
		"#58292F",
		"#2B1316",
		"#C95D69",
		Color("#FFE6E9"),
		roundi(13.5 * f_scale),
		Vector2(138.0, ctrl_h),
		10,
		1
	)
	_btn_quit.pressed.connect(func() -> void: quit_game_requested.emit())
	header_row.add_child(_btn_quit)

	# --- Indicador de Etapas (1. Modo -> 2. Config & Sala -> 3. Jogadores & Iniciar) ---
	var stepper_row: HBoxContainer = HBoxContainer.new()
	stepper_row.alignment = BoxContainer.ALIGNMENT_CENTER
	stepper_row.add_theme_constant_override("separation", 10)
	root_vbox.add_child(stepper_row)

	var step_titles: Array[String] = [
		"1. Modo de Partida",
		"2. Regras & Conexão",
		"3. Mesa & Estanceiros"
	]
	_step_pill_btns.clear()
	for s_idx: int in range(step_titles.size()):
		var s_btn: Button = Button.new()
		s_btn.text = step_titles[s_idx]
		var target_s: int = s_idx
		s_btn.pressed.connect(func() -> void: _on_step_pill_pressed(target_s))
		stepper_row.add_child(s_btn)
		_step_pill_btns.append(s_btn)

	# === ETAPA 1: MODO DE JOGO (LOCAL | P2P LAN | SERVIDOR WEB) ===
	_step1_panel = VBoxContainer.new()
	_step1_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_step1_panel.add_theme_constant_override("separation", 18)
	root_vbox.add_child(_step1_panel)

	var s1_spacer_top: Control = Control.new()
	s1_spacer_top.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_step1_panel.add_child(s1_spacer_top)

	var s1_hdr_vb: VBoxContainer = VBoxContainer.new()
	s1_hdr_vb.add_theme_constant_override("separation", 6)
	_step1_panel.add_child(s1_hdr_vb)

	var s1_title: Label = Label.new()
	s1_title.text = "Escolha o Modo da Partida"
	s1_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if _bold_font != null:
		s1_title.add_theme_font_override("font", _bold_font)
	s1_title.add_theme_font_size_override("font_size", roundi(22.0 * f_scale))
	s1_title.add_theme_color_override("font_color", Color("#F5D06F"))
	s1_hdr_vb.add_child(s1_title)

	var s1_sub: Label = Label.new()
	s1_sub.text = "Jogue solo contra Bots no seu aparelho, em rede local P2P ou pelo Servidor Web com amigos."
	s1_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	s1_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	s1_sub.add_theme_font_size_override("font_size", roundi(13.5 * f_scale))
	s1_sub.add_theme_color_override("font_color", Color("#A7C2B2"))
	s1_hdr_vb.add_child(s1_sub)

	var mode_row: HFlowContainer = HFlowContainer.new()
	mode_row.alignment = FlowContainer.ALIGNMENT_CENTER
	mode_row.add_theme_constant_override("h_separation", 12 if _is_touch_mode else 14)
	mode_row.add_theme_constant_override("v_separation", 12)
	_step1_panel.add_child(mode_row)

	_btn_mode_local = Button.new()
	_btn_mode_local.text = "MODO LOCAL\nSolo vs Bots / Passa-e-Joga"
	_btn_mode_local.tooltip_text = "Partida offline imediata no mesmo dispositivo."
	_btn_mode_local.pressed.connect(func() -> void: _set_mode_tab(MODE_TAB_LOCAL))
	mode_row.add_child(_btn_mode_local)

	_btn_mode_p2p = Button.new()
	_btn_mode_p2p.text = "P2P LAN (ENet)\nRede Local / IP Direto"
	_btn_mode_p2p.disabled = OS.has_feature("web")
	if OS.has_feature("web"):
		_btn_mode_p2p.tooltip_text = "ENet (UDP) disponível apenas no executável Desktop; no navegador use Servidor Web (Online)."
	else:
		_btn_mode_p2p.tooltip_text = "Conexão direta em rede local ou VPN por IP e Porta."
	_btn_mode_p2p.pressed.connect(func() -> void: _set_mode_tab(MODE_TAB_ENET))
	mode_row.add_child(_btn_mode_p2p)

	_btn_mode_web = Button.new()
	_btn_mode_web.text = "SERVIDOR WEB (Online)\nSala por Código • Multiplataforma"
	_btn_mode_web.tooltip_text = "Crie uma sala com código curto ou entre na sala do Host (PC, Web e Android)."
	_btn_mode_web.pressed.connect(func() -> void: _set_mode_tab(MODE_TAB_WEBRTC))
	mode_row.add_child(_btn_mode_web)

	_btn_mode_puzzles = Button.new()
	_btn_mode_puzzles.text = "DESAFIOS DO TROPEIRO\nPuzzles Solo • Dados Fixos"
	_btn_mode_puzzles.tooltip_text = "Cenários solo com tabuleiro montado e dados determinísticos."
	_btn_mode_puzzles.pressed.connect(_open_puzzle_hub)
	mode_row.add_child(_btn_mode_puzzles)

	var s1_cta_row: HBoxContainer = HBoxContainer.new()
	s1_cta_row.alignment = BoxContainer.ALIGNMENT_CENTER
	s1_cta_row.add_theme_constant_override("separation", 12)
	_step1_panel.add_child(s1_cta_row)

	_btn_resume_autosave = Button.new()
	_btn_resume_autosave.visible = false
	_btn_resume_autosave.text = "Retomar Partida Salva"
	_style_button(_btn_resume_autosave, "#1D4A38", "#27664C", "#133325", "#7BF1A8", Color("#E8FFF2"), roundi(14.0 * f_scale), Vector2(300.0, 52.0 if not _is_touch_mode else 58.0), 12, 2)
	_btn_resume_autosave.pressed.connect(func() -> void: resume_autosave_requested.emit())
	s1_cta_row.add_child(_btn_resume_autosave)

	_btn_step1_next = Button.new()
	_btn_step1_next.text = "Avançar: Configurar Partida →"
	_style_button(_btn_step1_next, UIStyleTokens.DS_PRIMARY, UIStyleTokens.DS_PRIMARY_HOVER, "#B8870F", "#FFF2C6", Color(UIStyleTokens.DS_ON_PRIMARY), roundi(16.0 * f_scale), Vector2(310.0, 52.0 if not _is_touch_mode else 58.0), 12, 2)
	_btn_step1_next.pressed.connect(func() -> void: _set_wizard_step(1))
	s1_cta_row.add_child(_btn_step1_next)

	var s1_spacer_bot: Control = Control.new()
	s1_spacer_bot.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_step1_panel.add_child(s1_spacer_bot)

	# === ETAPA 2: PAPEL ONLINE + SALA + CONFIGURAÇÕES DO HOST ===
	_step2_panel = VBoxContainer.new()
	_step2_panel.visible = false
	_step2_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_step2_panel.add_theme_constant_override("separation", 12)
	root_vbox.add_child(_step2_panel)

	# Seletor Host vs Convidado (somente para P2P / Servidor Web)
	_net_intent_panel = PanelContainer.new()
	_net_intent_panel.visible = false
	var ni_style: StyleBoxFlat = _make_box("#101B16", "#2E4A3C", 12, 1)
	ni_style.content_margin_left = 14.0
	ni_style.content_margin_right = 14.0
	ni_style.content_margin_top = 10.0
	ni_style.content_margin_bottom = 10.0
	_net_intent_panel.add_theme_stylebox_override("panel", ni_style)
	_step2_panel.add_child(_net_intent_panel)

	var ni_row: HBoxContainer = HBoxContainer.new()
	ni_row.alignment = BoxContainer.ALIGNMENT_CENTER
	ni_row.add_theme_constant_override("separation", 12)
	_net_intent_panel.add_child(ni_row)

	var ni_lbl: Label = Label.new()
	ni_lbl.text = "Seu papel na sala:"
	if _bold_font != null:
		ni_lbl.add_theme_font_override("font", _bold_font)
	ni_lbl.add_theme_font_size_override("font_size", roundi(14.0 * f_scale))
	ni_lbl.add_theme_color_override("font_color", Color("#DCECE3"))
	ni_row.add_child(ni_lbl)

	_btn_intent_host = Button.new()
	_btn_intent_host.text = "Criar Sala (HOST)"
	_btn_intent_host.tooltip_text = "Configure regras, times e quantidade de jogadores antes de abrir a sala."
	_btn_intent_host.pressed.connect(func() -> void: _set_net_intent("host"))
	ni_row.add_child(_btn_intent_host)

	_btn_intent_join = Button.new()
	_btn_intent_join.text = "Entrar em Sala (Convidado)"
	_btn_intent_join.tooltip_text = "Entre em uma sala já configurada pelo Host."
	_btn_intent_join.pressed.connect(func() -> void: _set_net_intent("join"))
	ni_row.add_child(_btn_intent_join)

	# --- Configurações Exclusivas do HOST / Local ---
	_host_config_box = PanelContainer.new()
	var hc_style: StyleBoxFlat = _make_box("#121F19", "#375645", 12, 1)
	hc_style.content_margin_left = 14.0
	hc_style.content_margin_right = 14.0
	hc_style.content_margin_top = 10.0
	hc_style.content_margin_bottom = 10.0
	_host_config_box.add_theme_stylebox_override("panel", hc_style)
	_step2_panel.add_child(_host_config_box)

	var hc_vb: VBoxContainer = VBoxContainer.new()
	hc_vb.add_theme_constant_override("separation", 10)
	_host_config_box.add_child(hc_vb)

	var rules_hdr_row: HBoxContainer = HBoxContainer.new()
	rules_hdr_row.add_theme_constant_override("separation", 8)
	hc_vb.add_child(rules_hdr_row)

	var rules_lbl: Label = Label.new()
	rules_lbl.text = "Conjunto de Regras:"
	if _bold_font != null:
		rules_lbl.add_theme_font_override("font", _bold_font)
	rules_lbl.add_theme_font_size_override("font_size", roundi(14.0 * f_scale))
	rules_lbl.add_theme_color_override("font_color", Color("#EDF5F0"))
	rules_hdr_row.add_child(rules_lbl)

	var rules_row: GridContainer = GridContainer.new()
	rules_row.columns = 1 if _is_touch_mode else 3
	rules_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rules_row.add_theme_constant_override("h_separation", 8)
	rules_row.add_theme_constant_override("v_separation", 8)
	hc_vb.add_child(rules_row)

	_btn_rules_dynamic = Button.new()
	_btn_rules_dynamic.text = "Estância Dinâmica\n%s" % RulesHelpData.get_mode_two_line_summary("dynamic")
	_btn_rules_dynamic.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if not _is_touch_mode:
		_btn_rules_dynamic.tooltip_text = "Estações do Pampa, draft inicial de 2 escrituras e metas ágeis."
	_btn_rules_dynamic.pressed.connect(func() -> void: _set_rules_mode("dynamic"))
	rules_row.add_child(_wrap_mode_btn_with_info(_btn_rules_dynamic, "mode_dynamic", _is_touch_mode))

	_btn_rules_express = Button.new()
	_btn_rules_express.text = "Tropeiro Express\n%s" % RulesHelpData.get_mode_two_line_summary("express")
	_btn_rules_express.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if not _is_touch_mode:
		_btn_rules_express.tooltip_text = "Partida rápida (~15 min): draft de 3 lotes, leilão ao recusar e limite de 18 rodadas."
	_btn_rules_express.pressed.connect(func() -> void: _set_rules_mode("express"))
	rules_row.add_child(_wrap_mode_btn_with_info(_btn_rules_express, "mode_express", _is_touch_mode))

	_btn_rules_classic = Button.new()
	_btn_rules_classic.text = "Clássico Tradicional\n%s" % RulesHelpData.get_mode_two_line_summary("classic")
	_btn_rules_classic.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if not _is_touch_mode:
		_btn_rules_classic.tooltip_text = "Regras tradicionais completas sem draft inicial nem limite de rodadas."
	_btn_rules_classic.pressed.connect(func() -> void: _set_rules_mode("classic"))
	rules_row.add_child(_wrap_mode_btn_with_info(_btn_rules_classic, "mode_classic", _is_touch_mode))
	_build_rules_details_section(hc_vb, _is_touch_mode)
	_refresh_rules_mode_buttons()

	# --- Painel de Conexão P2P LAN (ENet: Hospedar / Entrar por IP e Porta) ---
	_p2p_panel = PanelContainer.new()
	_p2p_panel.visible = false
	var p2p_style: StyleBoxFlat = _make_box("#13241E", "#3B7A62", 12, 1)
	p2p_style.content_margin_left = 14.0
	p2p_style.content_margin_right = 14.0
	p2p_style.content_margin_top = 10.0
	p2p_style.content_margin_bottom = 10.0
	_p2p_panel.add_theme_stylebox_override("panel", p2p_style)
	_step2_panel.add_child(_p2p_panel)

	var p2p_vb: VBoxContainer = VBoxContainer.new()
	p2p_vb.add_theme_constant_override("separation", 8)
	_p2p_panel.add_child(p2p_vb)

	var p2p_row: HBoxContainer = HBoxContainer.new()
	p2p_row.add_theme_constant_override("separation", 8)
	p2p_row.alignment = BoxContainer.ALIGNMENT_CENTER
	p2p_vb.add_child(p2p_row)

	var p2p_h: float = 42.0 if _is_touch_mode else 36.0
	var p2p_fs: int = roundi(13.0 * f_scale)

	var n_lbl: Label = Label.new()
	n_lbl.text = "Seu nome:"
	n_lbl.add_theme_font_size_override("font_size", p2p_fs)
	n_lbl.add_theme_color_override("font_color", Color("#CFE0D6"))
	p2p_row.add_child(n_lbl)

	_p2p_name_edit = LineEdit.new()
	_p2p_name_edit.text = _load_saved_player_name()
	_p2p_name_edit.max_length = 20
	_p2p_name_edit.custom_minimum_size = Vector2(150.0, p2p_h)
	_p2p_name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_p2p_name_edit.add_theme_font_size_override("font_size", p2p_fs)
	p2p_row.add_child(_p2p_name_edit)

	_p2p_ip_lbl = Label.new()
	_p2p_ip_lbl.text = "IP:"
	_p2p_ip_lbl.add_theme_font_size_override("font_size", p2p_fs)
	_p2p_ip_lbl.add_theme_color_override("font_color", Color("#CFE0D6"))
	p2p_row.add_child(_p2p_ip_lbl)

	_p2p_ip_edit = LineEdit.new()
	_p2p_ip_edit.text = "127.0.0.1"
	_p2p_ip_edit.placeholder_text = "127.0.0.1 ou IP da LAN"
	_p2p_ip_edit.custom_minimum_size = Vector2(165.0, p2p_h)
	_p2p_ip_edit.add_theme_font_size_override("font_size", p2p_fs)
	p2p_row.add_child(_p2p_ip_edit)

	var port_lbl: Label = Label.new()
	port_lbl.text = "Porta:"
	port_lbl.add_theme_font_size_override("font_size", p2p_fs)
	port_lbl.add_theme_color_override("font_color", Color("#CFE0D6"))
	p2p_row.add_child(port_lbl)

	_p2p_port_edit = LineEdit.new()
	_p2p_port_edit.text = "7777"
	_p2p_port_edit.max_length = 5
	_p2p_port_edit.custom_minimum_size = Vector2(76.0, p2p_h)
	_p2p_port_edit.add_theme_font_size_override("font_size", p2p_fs)
	p2p_row.add_child(_p2p_port_edit)

	_btn_host = Button.new()
	_btn_host.text = "Hospedar Sala"
	_style_button(_btn_host, "#226B50", "#2C8765", "#184F3B", "#7BF1A8", Color.WHITE, p2p_fs, Vector2(148.0, p2p_h), 9, 1)
	_btn_host.pressed.connect(_on_host_pressed)
	p2p_row.add_child(_btn_host)

	_btn_join = Button.new()
	_btn_join.text = "Entrar na Sala"
	_style_button(_btn_join, "#1B425C", "#24577A", "#143145", "#4EA8DE", Color("#E4F5FF"), p2p_fs, Vector2(148.0, p2p_h), 9, 1)
	_btn_join.pressed.connect(_on_join_pressed)
	p2p_row.add_child(_btn_join)

	_btn_disconnect = Button.new()
	_btn_disconnect.text = "Desconectar"
	_btn_disconnect.visible = false
	_style_button(_btn_disconnect, "#592528", "#753135", "#401A1C", "#FF758F", Color("#FFE8E8"), p2p_fs, Vector2(124.0, p2p_h), 9, 1)
	_btn_disconnect.pressed.connect(_on_disconnect_pressed)
	p2p_row.add_child(_btn_disconnect)

	_p2p_status_label = Label.new()
	_p2p_status_label.text = "Desconectado • Hospede uma sala ou informe IP e porta do Host para entrar."
	_p2p_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_p2p_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_p2p_status_label.add_theme_font_size_override("font_size", roundi(12.5 * f_scale))
	_p2p_status_label.add_theme_color_override("font_color", Color("#9FD9BE"))
	p2p_vb.add_child(_p2p_status_label)

	# --- Painel de Conexão Multiplayer Web (WebRTC Estrela: Código da Sala + STUN/TURN) ---
	_web_panel = PanelContainer.new()
	_web_panel.visible = false
	var web_style: StyleBoxFlat = _make_box("#13202A", "#4EA8DE", 12, 1)
	web_style.content_margin_left = 14.0
	web_style.content_margin_right = 14.0
	web_style.content_margin_top = 10.0
	web_style.content_margin_bottom = 10.0
	_web_panel.add_theme_stylebox_override("panel", web_style)
	_step2_panel.add_child(_web_panel)

	var web_vb: VBoxContainer = VBoxContainer.new()
	web_vb.add_theme_constant_override("separation", 8)
	_web_panel.add_child(web_vb)

	var web_row_a: Container = HFlowContainer.new() if _is_touch_mode else HBoxContainer.new()
	if web_row_a is HBoxContainer:
		(web_row_a as HBoxContainer).alignment = BoxContainer.ALIGNMENT_CENTER
		web_row_a.add_theme_constant_override("separation", 8)
	else:
		(web_row_a as HFlowContainer).alignment = FlowContainer.ALIGNMENT_CENTER
		web_row_a.add_theme_constant_override("h_separation", 8)
		web_row_a.add_theme_constant_override("v_separation", 8)
	web_vb.add_child(web_row_a)

	var wn_lbl: Label = Label.new()
	wn_lbl.text = "Seu nome:"
	wn_lbl.add_theme_font_size_override("font_size", p2p_fs)
	wn_lbl.add_theme_color_override("font_color", Color("#CFE4F2"))
	web_row_a.add_child(wn_lbl)

	_web_name_edit = LineEdit.new()
	_web_name_edit.text = _load_saved_player_name()
	_web_name_edit.max_length = 20
	_web_name_edit.custom_minimum_size = Vector2(145.0, p2p_h)
	_web_name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_web_name_edit.add_theme_font_size_override("font_size", p2p_fs)
	web_row_a.add_child(_web_name_edit)

	_web_code_lbl = Label.new()
	_web_code_lbl.text = "Código:"
	_web_code_lbl.add_theme_font_size_override("font_size", p2p_fs)
	_web_code_lbl.add_theme_color_override("font_color", Color("#CFE4F2"))
	web_row_a.add_child(_web_code_lbl)

	_web_code_edit = LineEdit.new()
	_web_code_edit.placeholder_text = "Ex.: P7K4M2"
	_web_code_edit.max_length = 6
	_web_code_edit.custom_minimum_size = Vector2(126.0, p2p_h)
	_web_code_edit.add_theme_font_size_override("font_size", p2p_fs)
	_web_code_edit.text_changed.connect(func(new_txt: String) -> void:
		var clean_c: String = _sanitize_room_code_input(new_txt)
		if clean_c != new_txt:
			_web_code_edit.text = clean_c
			_web_code_edit.caret_column = clean_c.length()
	)
	web_row_a.add_child(_web_code_edit)

	_btn_web_host = Button.new()
	_btn_web_host.text = "Criar Sala Web"
	_style_button(_btn_web_host, "#226B50", "#2C8765", "#184F3B", "#7BF1A8", Color.WHITE, p2p_fs, Vector2(148.0, p2p_h), 9, 1)
	_btn_web_host.pressed.connect(_on_web_host_pressed)
	web_row_a.add_child(_btn_web_host)

	_btn_web_join = Button.new()
	_btn_web_join.text = "Entrar com Código"
	_style_button(_btn_web_join, "#1B425C", "#24577A", "#143145", "#4EA8DE", Color("#E4F5FF"), p2p_fs, Vector2(162.0, p2p_h), 9, 1)
	_btn_web_join.pressed.connect(_on_web_join_pressed)
	web_row_a.add_child(_btn_web_join)

	_btn_web_copy = Button.new()
	_btn_web_copy.text = "Copiar Código"
	_btn_web_copy.visible = false
	_style_button(_btn_web_copy, "#3E351A", "#574A24", "#2B2411", "#F5D06F", Color("#FFF3C4"), p2p_fs, Vector2(134.0, p2p_h), 9, 1)
	_btn_web_copy.pressed.connect(_on_web_copy_code_pressed)
	web_row_a.add_child(_btn_web_copy)

	_btn_web_disconnect = Button.new()
	_btn_web_disconnect.text = "Desconectar"
	_btn_web_disconnect.visible = false
	_style_button(_btn_web_disconnect, "#592528", "#753135", "#401A1C", "#FF758F", Color("#FFE8E8"), p2p_fs, Vector2(124.0, p2p_h), 9, 1)
	_btn_web_disconnect.pressed.connect(_on_disconnect_pressed)
	web_row_a.add_child(_btn_web_disconnect)

	var web_row_b: Container = HFlowContainer.new() if _is_touch_mode else HBoxContainer.new()
	if web_row_b is HBoxContainer:
		(web_row_b as HBoxContainer).alignment = BoxContainer.ALIGNMENT_CENTER
		web_row_b.add_theme_constant_override("separation", 8)
	else:
		(web_row_b as HFlowContainer).alignment = FlowContainer.ALIGNMENT_CENTER
		web_row_b.add_theme_constant_override("h_separation", 8)
		web_row_b.add_theme_constant_override("v_separation", 8)
	web_vb.add_child(web_row_b)

	var sig_lbl: Label = Label.new()
	sig_lbl.text = "Sinalização WS:"
	sig_lbl.add_theme_font_size_override("font_size", roundi(12.0 * f_scale))
	sig_lbl.add_theme_color_override("font_color", Color("#9EC2D6"))
	web_row_b.add_child(sig_lbl)

	_web_sig_url_edit = LineEdit.new()
	_web_sig_url_edit.text = "wss://magnata-do-pampa-signaling.onrender.com"
	_web_sig_url_edit.placeholder_text = "wss://magnata-do-pampa-signaling.onrender.com ou ws://127.0.0.1:9080"
	_web_sig_url_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_web_sig_url_edit.custom_minimum_size = Vector2(240.0, p2p_h - 4.0)
	_web_sig_url_edit.add_theme_font_size_override("font_size", roundi(12.0 * f_scale))
	web_row_b.add_child(_web_sig_url_edit)

	_btn_turn_toggle = Button.new()
	_btn_turn_toggle.text = "STUN / TURN ▾"
	_btn_turn_toggle.visible = false
	_style_button(_btn_turn_toggle, "#1A2C38", "#243E4F", "#121F28", "#4B7A96", Color("#D3ECF9"), roundi(12.0 * f_scale), Vector2(132.0, p2p_h - 4.0), 8, 1)
	_btn_turn_toggle.pressed.connect(_on_turn_toggle_pressed)
	web_row_b.add_child(_btn_turn_toggle)

	_web_turn_row = HBoxContainer.new()
	_web_turn_row.visible = false
	_web_turn_row.add_theme_constant_override("separation", 8)
	_web_turn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	web_vb.add_child(_web_turn_row)

	_web_turn_url_edit = LineEdit.new()
	_web_turn_url_edit.placeholder_text = "TURN opcional: turn:host:3478 ou turns:host:5349"
	_web_turn_url_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_web_turn_url_edit.custom_minimum_size = Vector2(210.0, p2p_h - 4.0)
	_web_turn_url_edit.add_theme_font_size_override("font_size", roundi(12.0 * f_scale))
	_web_turn_row.add_child(_web_turn_url_edit)

	_web_turn_user_edit = LineEdit.new()
	_web_turn_user_edit.placeholder_text = "Usuário TURN"
	_web_turn_user_edit.custom_minimum_size = Vector2(130.0, p2p_h - 4.0)
	_web_turn_user_edit.add_theme_font_size_override("font_size", roundi(12.0 * f_scale))
	_web_turn_row.add_child(_web_turn_user_edit)

	_web_turn_pass_edit = LineEdit.new()
	_web_turn_pass_edit.placeholder_text = "Credencial TURN"
	_web_turn_pass_edit.secret = true
	_web_turn_pass_edit.custom_minimum_size = Vector2(130.0, p2p_h - 4.0)
	_web_turn_pass_edit.add_theme_font_size_override("font_size", roundi(12.0 * f_scale))
	_web_turn_row.add_child(_web_turn_pass_edit)

	_web_status_label = Label.new()
	_web_status_label.text = "Servidor Web (Relay WSS) • Crie uma sala para gerar o código ou digite o código do Host."
	_web_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_web_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_web_status_label.add_theme_font_size_override("font_size", roundi(12.5 * f_scale))
	_web_status_label.add_theme_color_override("font_color", Color("#9ED8F5"))
	web_vb.add_child(_web_status_label)

	var s2_spacer: Control = Control.new()
	s2_spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_step2_panel.add_child(s2_spacer)

	var s2_nav: HBoxContainer = HBoxContainer.new()
	s2_nav.alignment = BoxContainer.ALIGNMENT_CENTER
	s2_nav.add_theme_constant_override("separation", 12)
	_step2_panel.add_child(s2_nav)

	_btn_step2_back = Button.new()
	_btn_step2_back.text = "← Voltar: Modo"
	_style_button(_btn_step2_back, "#18261F", "#24382E", "#111C16", "#466354", Color("#CFE3D8"), roundi(14.0 * f_scale), Vector2(180.0, 48.0 if not _is_touch_mode else 54.0), 10, 1)
	_btn_step2_back.pressed.connect(func() -> void: _set_wizard_step(0))
	s2_nav.add_child(_btn_step2_back)

	_btn_step2_next = Button.new()
	_btn_step2_next.text = "Avançar: Jogadores →"
	_style_button(_btn_step2_next, UIStyleTokens.DS_PRIMARY, UIStyleTokens.DS_PRIMARY_HOVER, "#B8870F", "#FFF2C6", Color(UIStyleTokens.DS_ON_PRIMARY), roundi(15.5 * f_scale), Vector2(280.0, 48.0 if not _is_touch_mode else 54.0), 12, 2)
	_btn_step2_next.pressed.connect(func() -> void: _set_wizard_step(2))
	s2_nav.add_child(_btn_step2_next)

	# === ETAPA 3: LISTA DE ESTANCEIROS (COM ORDENAÇÃO DE TIMES) & INICIAR ===
	_step3_panel = VBoxContainer.new()
	_step3_panel.visible = false
	_step3_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_step3_panel.add_theme_constant_override("separation", 10)
	root_vbox.add_child(_step3_panel)

	_step3_room_banner = PanelContainer.new()
	var s3b_style: StyleBoxFlat = _make_box("#13202A", "#4EA8DE", 10, 1)
	s3b_style.content_margin_left = 14.0
	s3b_style.content_margin_right = 14.0
	s3b_style.content_margin_top = 8.0
	s3b_style.content_margin_bottom = 8.0
	_step3_room_banner.add_theme_stylebox_override("panel", s3b_style)
	_step3_panel.add_child(_step3_room_banner)

	var s3b_row: HBoxContainer = HBoxContainer.new()
	s3b_row.add_theme_constant_override("separation", 10)
	s3b_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_step3_room_banner.add_child(s3b_row)

	_step3_room_label = Label.new()
	_step3_room_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_step3_room_label.add_theme_font_size_override("font_size", roundi(13.0 * f_scale))
	_step3_room_label.add_theme_color_override("font_color", Color("#D8ECFA"))
	s3b_row.add_child(_step3_room_label)

	_btn_step3_copy = Button.new()
	_btn_step3_copy.text = "Copiar Código"
	_btn_step3_copy.visible = false
	_style_button(_btn_step3_copy, "#3E351A", "#574A24", "#2B2411", "#F5D06F", Color("#FFF3C4"), roundi(12.5 * f_scale), Vector2(130.0, 34.0), 8, 1)
	_btn_step3_copy.pressed.connect(_on_web_copy_code_pressed)
	s3b_row.add_child(_btn_step3_copy)

	_btn_step3_leave = Button.new()
	_btn_step3_leave.text = "Sair da Sala"
	_btn_step3_leave.visible = false
	_style_button(_btn_step3_leave, "#592528", "#753135", "#401A1C", "#FF758F", Color("#FFE8E8"), roundi(12.5 * f_scale), Vector2(116.0, 34.0), 8, 1)
	_btn_step3_leave.pressed.connect(_on_disconnect_pressed)
	s3b_row.add_child(_btn_step3_leave)

	_build_step3_roster_toolbar(_step3_panel, _is_touch_mode)

	# --- Grade Visual de Cartões de Jogadores (2 colunas com rolagem de segurança) ---
	var slots_scroll: ScrollContainer = ScrollContainer.new()
	slots_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	slots_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slots_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_step3_panel.add_child(slots_scroll)

	_cards_grid = GridContainer.new()
	_cards_grid.columns = 2
	_cards_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_cards_grid.add_theme_constant_override("h_separation", 14)
	_cards_grid.add_theme_constant_override("v_separation", 12)
	slots_scroll.add_child(_cards_grid)

	_slot_swatch_rows.clear()
	_slot_team_color_pills.clear()
	_slot_up_btns.clear()
	_slot_down_btns.clear()
	_slot_active.clear()
	_slot_active_buttons.clear()
	for i: int in range(MAX_PLAYERS):
		_slot_active.append(i < _player_count)
		_slot_pawn_indices.append(i)
		_slot_color_indices.append(i)
		_slot_is_bot.append(i > 0)
		_slot_peer_ids.append(1 if i == 0 else 0)
		_slot_peer_statuses.append("connected")
		var card_panel: PanelContainer = _build_slot_card(i, f_scale, ctrl_h)
		_cards_grid.add_child(card_panel)
		_slot_rows.append(card_panel)

	_error_label = Label.new()
	_error_label.text = ""
	_error_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_error_label.add_theme_font_size_override("font_size", roundi(14.0 * f_scale))
	_error_label.add_theme_color_override("font_color", Color("#FF758F"))
	root_vbox.add_child(_error_label)

	# --- Rodapé CTA (Etapa 3) ---
	var footer_col: VBoxContainer = VBoxContainer.new()
	footer_col.alignment = BoxContainer.ALIGNMENT_CENTER
	footer_col.add_theme_constant_override("separation", 6)
	_step3_panel.add_child(footer_col)

	_summary_pill_label = Label.new()
	_summary_pill_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_summary_pill_label.add_theme_font_size_override("font_size", roundi(12.5 * f_scale))
	_summary_pill_label.add_theme_color_override("font_color", Color("#A8C4B4"))
	footer_col.add_child(_summary_pill_label)

	var footer_row: HBoxContainer = HBoxContainer.new()
	footer_row.alignment = BoxContainer.ALIGNMENT_CENTER
	footer_row.add_theme_constant_override("separation", 12)
	footer_col.add_child(footer_row)

	_btn_step3_back = Button.new()
	_btn_step3_back.text = "← Voltar: Config"
	_style_button(_btn_step3_back, "#18261F", "#24382E", "#111C16", "#466354", Color("#CFE3D8"), roundi(14.0 * f_scale), Vector2(180.0, 52.0 if not _is_touch_mode else 60.0), 10, 1)
	_btn_step3_back.pressed.connect(func() -> void: _set_wizard_step(1))
	footer_row.add_child(_btn_step3_back)

	_btn_start = Button.new()
	_btn_start.text = "Iniciar Partida"
	_style_button(
		_btn_start,
		UIStyleTokens.DS_PRIMARY,
		UIStyleTokens.DS_PRIMARY_HOVER,
		"#B8870F",
		"#FFF2C6",
		Color(UIStyleTokens.DS_ON_PRIMARY),
		roundi(19.0 * f_scale),
		Vector2(340.0 if _is_touch_mode else 340.0, 60.0 if _is_touch_mode else 52.0),
		12,
		2
	)
	_btn_start.pressed.connect(_on_start_pressed)
	footer_row.add_child(_btn_start)
	_refresh_mode_tabs()
	_refresh_wizard_ui()
	_refresh_table_summary()

func _build_slot_card(slot_idx: int, f_scale: float, ctrl_h: float) -> PanelContainer:
	var card: PanelContainer = PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var card_style: StyleBoxFlat = _make_box("#16231C", "#2B4034", 12, 1)
	card_style.content_margin_left = 10.0
	card_style.content_margin_right = 12.0
	card_style.content_margin_top = 10.0
	card_style.content_margin_bottom = 10.0
	card.add_theme_stylebox_override("panel", card_style)

	var shell: HBoxContainer = HBoxContainer.new()
	shell.add_theme_constant_override("separation", 12)
	card.add_child(shell)

	var init_color: Color = Color(str(COLOR_OPTIONS[slot_idx]["hex"]))

	# Barra de cor vertical
	var accent: Panel = Panel.new()
	accent.custom_minimum_size = Vector2(6.0, 0.0)
	accent.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var accent_style: StyleBoxFlat = StyleBoxFlat.new()
	accent_style.bg_color = init_color
	accent_style.set_corner_radius_all(3)
	accent.add_theme_stylebox_override("panel", accent_style)
	shell.add_child(accent)
	_slot_accent_styles.append(accent_style)

	# Medalhão clicável do peão gaúcho (mostra arte 256x256 real)
	var medal_size: float = 78.0 if _is_touch_mode else 68.0
	var medal_btn: Button = Button.new()
	medal_btn.custom_minimum_size = Vector2(medal_size, medal_size)
	medal_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	medal_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	medal_btn.tooltip_text = "Toque ou clique para alternar o peão gaúcho"
	var medal_style: StyleBoxFlat = _make_box("#0E1712", str(COLOR_OPTIONS[slot_idx]["hex"]), 14, 3)
	medal_btn.add_theme_stylebox_override("normal", medal_style)
	medal_btn.add_theme_stylebox_override("hover", medal_style)
	medal_btn.add_theme_stylebox_override("pressed", medal_style)
	medal_btn.add_theme_stylebox_override("focus", medal_style)
	medal_btn.pressed.connect(func() -> void: _cycle_slot_pawn(slot_idx))
	shell.add_child(medal_btn)
	_slot_medal_styles.append(medal_style)

	var medal_margin: MarginContainer = MarginContainer.new()
	medal_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	medal_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	medal_margin.add_theme_constant_override("margin_left", 5)
	medal_margin.add_theme_constant_override("margin_right", 5)
	medal_margin.add_theme_constant_override("margin_top", 5)
	medal_margin.add_theme_constant_override("margin_bottom", 5)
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

	# Conteúdo à direita do medalhão
	var content_vbox: VBoxContainer = VBoxContainer.new()
	content_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content_vbox.add_theme_constant_override("separation", 8)
	shell.add_child(content_vbox)

	# Linha A: Vaga + Nome + Botão Humano/Bot
	var row_a: HBoxContainer = HBoxContainer.new()
	row_a.add_theme_constant_override("separation", 8)
	row_a.alignment = BoxContainer.ALIGNMENT_CENTER
	content_vbox.add_child(row_a)

	var idx_lbl: Label = Label.new()
	idx_lbl.text = "#%d" % (slot_idx + 1)
	if _bold_font != null:
		idx_lbl.add_theme_font_override("font", _bold_font)
	idx_lbl.add_theme_font_size_override("font_size", roundi(15.0 * f_scale))
	idx_lbl.add_theme_color_override("font_color", Color("#F3C969"))
	row_a.add_child(idx_lbl)

	var active_btn: Button = Button.new()
	active_btn.pressed.connect(func() -> void: _toggle_slot_active(slot_idx))
	row_a.add_child(active_btn)
	_slot_active_buttons.append(active_btn)
	_refresh_slot_active_button(slot_idx)

	var team_badge: Button = Button.new()
	team_badge.visible = false
	if not _is_touch_mode:
		team_badge.tooltip_text = "Clique para trocar este estanceiro de equipe"
	team_badge.pressed.connect(func() -> void: _cycle_slot_team(slot_idx))
	row_a.add_child(team_badge)
	_slot_team_badges.append(team_badge)

	var name_edit: LineEdit = LineEdit.new()
	name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_edit.custom_minimum_size = Vector2(140.0, ctrl_h)
	name_edit.add_theme_font_size_override("font_size", roundi(14.0 * f_scale))
	name_edit.placeholder_text = "Nome do estanceiro..."
	var name_style: StyleBoxFlat = _make_box("#0D1611", "#2E4639", 8, 1)
	name_style.content_margin_left = 10.0
	name_style.content_margin_right = 10.0
	name_edit.add_theme_stylebox_override("normal", name_style)
	name_edit.add_theme_stylebox_override("focus", _make_box("#101D16", "#D4AF37", 8, 2))
	if slot_idx > 0:
		name_edit.text = GENERIC_BOT_NAMES[slot_idx % GENERIC_BOT_NAMES.size()]
	else:
		name_edit.text = _load_saved_player_name()
	name_edit.max_length = 20
	name_edit.text_submitted.connect(func(_new_txt: String) -> void:
		_on_slot_name_committed(slot_idx)
		name_edit.release_focus()
	)
	name_edit.focus_exited.connect(func() -> void: _on_slot_name_committed(slot_idx))
	row_a.add_child(name_edit)
	_slot_name_edits.append(name_edit)

	var type_btn: Button = Button.new()
	type_btn.pressed.connect(func() -> void: _toggle_slot_type(slot_idx))
	row_a.add_child(type_btn)
	_slot_type_buttons.append(type_btn)
	_refresh_slot_type_button(slot_idx)

	var btn_up: Button = Button.new()
	btn_up.text = "↑"
	btn_up.tooltip_text = "Mover estanceiro para cima na ordem (troca equipe no modo Times)"
	_style_button(btn_up, "#1A2B22", "#263E31", "#111D17", "#486858", Color("#E4F5EC"), roundi(13.0 * f_scale), Vector2(34.0, ctrl_h), 8, 1)
	btn_up.pressed.connect(func() -> void: _move_slot(slot_idx, -1))
	row_a.add_child(btn_up)
	_slot_up_btns.append(btn_up)

	var btn_down: Button = Button.new()
	btn_down.text = "↓"
	btn_down.tooltip_text = "Mover estanceiro para baixo na ordem (troca equipe no modo Times)"
	_style_button(btn_down, "#1A2B22", "#263E31", "#111D17", "#486858", Color("#E4F5EC"), roundi(13.0 * f_scale), Vector2(34.0, ctrl_h), 8, 1)
	btn_down.pressed.connect(func() -> void: _move_slot(slot_idx, 1))
	row_a.add_child(btn_down)
	_slot_down_btns.append(btn_down)

	# Linha B: Seletor de Peão + Paleta Tátil de Cores (ou Cor da Equipe)
	var row_b: HBoxContainer = HBoxContainer.new()
	row_b.add_theme_constant_override("separation", 8)
	row_b.alignment = BoxContainer.ALIGNMENT_CENTER
	content_vbox.add_child(row_b)

	var pawn_sel: OptionButton = OptionButton.new()
	pawn_sel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pawn_sel.custom_minimum_size = Vector2(150.0, ctrl_h - 4.0)
	pawn_sel.clip_text = true
	pawn_sel.add_theme_font_size_override("font_size", roundi(13.0 * f_scale))
	for p_i: int in range(PAWN_OPTIONS.size()):
		var p_data: Dictionary = PAWN_OPTIONS[p_i]
		pawn_sel.add_item(str(p_data["name"]), p_i)
	pawn_sel.select(slot_idx)
	pawn_sel.item_selected.connect(func(item_idx: int) -> void: _on_slot_pawn_changed(slot_idx, item_idx))
	row_b.add_child(pawn_sel)
	_slot_pawn_selects.append(pawn_sel)

	var swatches_row: HBoxContainer = HBoxContainer.new()
	swatches_row.add_theme_constant_override("separation", 5)
	row_b.add_child(swatches_row)
	_slot_swatch_rows.append(swatches_row)

	var team_col_pill: Label = Label.new()
	team_col_pill.visible = false
	if _bold_font != null:
		team_col_pill.add_theme_font_override("font", _bold_font)
	team_col_pill.add_theme_font_size_override("font_size", roundi(11.5 * f_scale))
	row_b.add_child(team_col_pill)
	_slot_team_color_pills.append(team_col_pill)

	var slot_swatches: Array = []
	var sw_dim: float = 34.0 if _is_touch_mode else 28.0
	for c_i: int in range(COLOR_OPTIONS.size()):
		var sw_btn: Button = Button.new()
		sw_btn.custom_minimum_size = Vector2(sw_dim, sw_dim)
		sw_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		sw_btn.tooltip_text = str(COLOR_OPTIONS[c_i]["name"])
		var color_idx_ref: int = c_i
		sw_btn.pressed.connect(func() -> void: _on_slot_color_changed(slot_idx, color_idx_ref))
		swatches_row.add_child(sw_btn)
		slot_swatches.append(sw_btn)
	_slot_color_buttons.append(slot_swatches)
	_refresh_slot_color_visuals(slot_idx)

	return card

func _on_viewport_size_changed() -> void:
	if _main_card == null:
		return
	var vp: Viewport = get_viewport()
	if vp == null:
		return
	var vp_size: Vector2 = vp.get_visible_rect().size
	var is_portrait_mobile: bool = _is_touch_mode and vp_size.y > vp_size.x
	var min_w: float = minf(340.0, vp_size.x - 16.0) if (_is_touch_mode or is_portrait_mobile) else 960.0
	var pad_x: float = 20.0 if _is_touch_mode else 56.0
	var pad_y: float = 20.0 if _is_touch_mode else 56.0
	var target_w: float = clampf(vp_size.x - pad_x, min_w, 1540.0)
	var max_h: float = 2200.0 if is_portrait_mobile else 940.0
	var target_h: float = clampf(vp_size.y - pad_y, 540.0, max_h)
	_main_card.custom_minimum_size = Vector2(target_w, target_h)
	if _cards_grid != null:
		if is_portrait_mobile:
			_cards_grid.columns = 1
		elif _team_mode == "2v2v2" and vp_size.x >= 1200.0:
			_cards_grid.columns = 3
		elif _profile_adapter != null:
			_cards_grid.columns = int(_profile_adapter.call("compute_setup_columns", vp_size.x))
		else:
			_cards_grid.columns = 1 if vp_size.x < 1080.0 else 2
	_layout_puzzle_hub()

func _get_active_slot_indices() -> Array[int]:
	var out: Array[int] = []
	for i: int in range(mini(MAX_PLAYERS, _slot_active.size())):
		if _slot_active[i]:
			out.append(i)
	return out

func _get_active_slot_count() -> int:
	var cnt: int = 0
	for i: int in range(mini(MAX_PLAYERS, _slot_active.size())):
		if _slot_active[i]:
			cnt += 1
	return cnt

func _set_roster_hint(msg: String, is_warn: bool = false) -> void:
	if _roster_hint_label == null:
		return
	_roster_hint_label.text = msg
	_roster_hint_label.visible = (msg != "")
	_roster_hint_label.add_theme_color_override("font_color", Color("#F5D06F") if is_warn else Color("#9EB7A8"))

func _build_step3_roster_toolbar(parent_vb: VBoxContainer, is_mobile_ui: bool) -> void:
	var f_scale: float = 1.18 if is_mobile_ui else 1.0
	var b_h: float = 44.0 if is_mobile_ui else 34.0
	var toolbar_panel: PanelContainer = PanelContainer.new()
	var tb_style: StyleBoxFlat = _make_box("#101B15", "#283D32", 10, 1)
	tb_style.content_margin_left = 12.0
	tb_style.content_margin_right = 12.0
	tb_style.content_margin_top = 8.0
	tb_style.content_margin_bottom = 8.0
	toolbar_panel.add_theme_stylebox_override("panel", tb_style)
	parent_vb.add_child(toolbar_panel)

	var tb_vb: VBoxContainer = VBoxContainer.new()
	tb_vb.add_theme_constant_override("separation", 8)
	toolbar_panel.add_child(tb_vb)

	var toolbar: Container = HFlowContainer.new() if is_mobile_ui else HBoxContainer.new()
	if toolbar is HBoxContainer:
		(toolbar as HBoxContainer).alignment = BoxContainer.ALIGNMENT_CENTER
		toolbar.add_theme_constant_override("separation", 8)
	else:
		(toolbar as HFlowContainer).alignment = FlowContainer.ALIGNMENT_CENTER
		toolbar.add_theme_constant_override("h_separation", 6)
		toolbar.add_theme_constant_override("v_separation", 6)
	tb_vb.add_child(toolbar)

	var count_lbl: Label = Label.new()
	count_lbl.text = "Ativos:"
	if _bold_font != null:
		count_lbl.add_theme_font_override("font", _bold_font)
	count_lbl.add_theme_font_size_override("font_size", roundi(14.0 * f_scale))
	count_lbl.add_theme_color_override("font_color", Color("#EDF5F0"))
	toolbar.add_child(count_lbl)

	_btn_count_minus = Button.new()
	_btn_count_minus.text = "−"
	_style_button(_btn_count_minus, "#1A2B22", "#263E31", "#111D17", "#486858", Color("#E4F5EC"), roundi(15.0 * f_scale), Vector2(44.0 if is_mobile_ui else 36.0, b_h), 8, 1)
	_btn_count_minus.pressed.connect(func() -> void: _set_player_count(_get_active_slot_count() - 1))
	toolbar.add_child(_btn_count_minus)

	_count_buttons.clear()
	for n: int in range(MIN_PLAYERS, MAX_PLAYERS + 1):
		var c_btn: Button = Button.new()
		c_btn.text = "%d" % n
		var target_n: int = n
		c_btn.pressed.connect(func() -> void: _set_player_count(target_n))
		toolbar.add_child(c_btn)
		_count_buttons.append(c_btn)

	_btn_count_plus = Button.new()
	_btn_count_plus.text = "+"
	_style_button(_btn_count_plus, "#1A2B22", "#263E31", "#111D17", "#486858", Color("#E4F5EC"), roundi(15.0 * f_scale), Vector2(44.0 if is_mobile_ui else 36.0, b_h), 8, 1)
	_btn_count_plus.pressed.connect(func() -> void: _set_player_count(_get_active_slot_count() + 1))
	toolbar.add_child(_btn_count_plus)

	if not is_mobile_ui:
		var spacer_tb: Control = Control.new()
		spacer_tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		toolbar.add_child(spacer_tb)

	var team_lbl: Label = Label.new()
	team_lbl.text = "Formato:"
	team_lbl.add_theme_font_size_override("font_size", roundi(12.5 * f_scale))
	team_lbl.add_theme_color_override("font_color", Color("#9EB7A8"))
	toolbar.add_child(team_lbl)

	_btn_team_ffa = Button.new()
	_btn_team_ffa.text = "Livre"
	if not is_mobile_ui:
		_btn_team_ffa.tooltip_text = "Todos contra Todos (individual)"
	_btn_team_ffa.pressed.connect(func() -> void: set_team_mode("ffa"))
	toolbar.add_child(_btn_team_ffa)

	_btn_team_2v2 = Button.new()
	_btn_team_2v2.text = "2x2"
	if not is_mobile_ui:
		_btn_team_2v2.tooltip_text = "Equipes 2 contra 2 (exige 4 estanceiros ativos)"
	_btn_team_2v2.pressed.connect(func() -> void: set_team_mode("2v2"))
	toolbar.add_child(_btn_team_2v2)

	_btn_team_3v3 = Button.new()
	_btn_team_3v3.text = "3x3"
	if not is_mobile_ui:
		_btn_team_3v3.tooltip_text = "Equipes 3 contra 3 (exige 6 estanceiros ativos)"
	_btn_team_3v3.pressed.connect(func() -> void: set_team_mode("3v3"))
	toolbar.add_child(_btn_team_3v3)

	_btn_team_2v2v2 = Button.new()
	_btn_team_2v2v2.text = "2x2x2"
	if not is_mobile_ui:
		_btn_team_2v2v2.tooltip_text = "3 duplas frente a frente (exige 6 estanceiros ativos)"
	_btn_team_2v2v2.pressed.connect(func() -> void: set_team_mode("2v2v2"))
	toolbar.add_child(_btn_team_2v2v2)

	_btn_team_theme = Button.new()
	_btn_team_theme.text = "Maragatos x Chimangos"
	if not is_mobile_ui:
		_btn_team_theme.tooltip_text = "Clique para alternar os nomes e cores das equipes"
	_btn_team_theme.pressed.connect(_cycle_team_preset)
	toolbar.add_child(_btn_team_theme)

	var quick_presets: Array[Array] = [
		["1v1", 2],
		["Mesa 4", 4],
		["Mesa 6", 6]
	]
	_quick_buttons.clear()
	for qp: Array in quick_presets:
		var q_btn: Button = Button.new()
		q_btn.text = str(qp[0])
		var q_count: int = int(qp[1])
		_style_button(q_btn, "#1B3429", "#25493A", "#14261E", "#4A7D65", Color("#E4F5EC"), roundi(12.0 * f_scale), Vector2(74.0 if not is_mobile_ui else 80.0, b_h), 8, 1)
		q_btn.pressed.connect(func() -> void: _apply_quick_solo_preset(q_count))
		toolbar.add_child(q_btn)
		_quick_buttons.append(q_btn)

	_roster_hint_label = Label.new()
	_roster_hint_label.visible = false
	_roster_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_roster_hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_roster_hint_label.add_theme_font_size_override("font_size", roundi(12.0 * f_scale))
	_roster_hint_label.add_theme_color_override("font_color", Color("#9EB7A8"))
	tb_vb.add_child(_roster_hint_label)
	_refresh_team_controls()
	_refresh_count_buttons()

func _refresh_slot_active_button(slot_idx: int) -> void:
	if slot_idx < 0 or slot_idx >= _slot_active_buttons.size():
		return
	var btn: Button = _slot_active_buttons[slot_idx]
	if btn == null:
		return
	var is_on: bool = slot_idx < _slot_active.size() and _slot_active[slot_idx]
	var f_scale: float = 1.18 if _is_touch_mode else 1.0
	var b_h: float = 44.0 if _is_touch_mode else 34.0
	var b_w: float = 78.0 if _is_touch_mode else 72.0
	btn.text = "Ativo" if is_on else "Inativo"
	if is_on:
		_style_button(btn, "#1E4B37", "#2A684C", "#153628", "#52B788", Color("#E9FFF3"), roundi(12.0 * f_scale), Vector2(b_w, b_h), 8, 1)
	else:
		_style_button(btn, "#141D18", "#1E2B24", "#101713", "#364A3E", Color("#8EA396"), roundi(12.0 * f_scale), Vector2(b_w, b_h), 8, 1)
	var is_peer_locked: bool = (_net_mode == 1) and (not _slot_is_bot[slot_idx]) and (_slot_peer_ids[slot_idx] > 0)
	btn.disabled = (_net_mode == 2) or is_peer_locked

func _toggle_slot_active(slot_idx: int) -> void:
	if _net_mode == 2 or slot_idx < 0 or slot_idx >= _slot_active.size():
		return
	if _net_mode == 1 and not _slot_is_bot[slot_idx] and _slot_peer_ids[slot_idx] > 0:
		_set_roster_hint("Não é possível desativar um estanceiro online conectado.", true)
		return
	var cur_on: bool = _slot_active[slot_idx]
	var cur_count: int = _get_active_slot_count()
	if cur_on and cur_count <= MIN_PLAYERS:
		_set_roster_hint("A mesa exige pelo menos %d estanceiros ativos." % MIN_PLAYERS, true)
		return
	_slot_active[slot_idx] = not cur_on
	_player_count = _get_active_slot_count()
	if _team_mode == "2v2" and _player_count != 4:
		_team_mode = "ffa"
		_set_roster_hint("Formato ajustado para Livre (2x2 exige 4 estanceiros ativos).", true)
	elif (_team_mode == "3v3" or _team_mode == "2v2v2") and _player_count != 6:
		_team_mode = "ffa"
		_set_roster_hint("Formato ajustado para Livre (%s exige 6 estanceiros ativos)." % _team_mode.replace("v", "x"), true)
	else:
		_set_roster_hint("")
	_refresh_team_controls()
	_refresh_count_buttons()
	_refresh_visible_slots()
	_deduplicate_active_slot_choices()
	_refresh_exclusive_choices()
	_on_viewport_size_changed()
	if _net_mode == 1:
		lobby_config_changed.emit()

func _cycle_slot_team(slot_idx: int) -> void:
	if _net_mode == 2 or _team_mode == "ffa" or slot_idx < 0 or slot_idx >= MAX_PLAYERS:
		return
	var team_count: int = 3 if _team_mode == "2v2v2" else 2
	_slot_team_assignments[slot_idx] = (_slot_team_assignments[slot_idx] + 1) % team_count
	_refresh_team_controls()
	_refresh_table_summary()
	if _net_mode == 1:
		lobby_config_changed.emit()

func _set_player_count(new_count: int) -> void:
	if _net_mode == 2:
		return
	var min_allowed: int = maxi(MIN_PLAYERS, _connected_peers.size() if _net_mode == 1 else MIN_PLAYERS)
	var target_count: int = clampi(new_count, min_allowed, MAX_PLAYERS)
	while _slot_active.size() < MAX_PLAYERS:
		_slot_active.append(_slot_active.size() < target_count)
	var cur_count: int = _get_active_slot_count()
	if cur_count < target_count:
		for i: int in range(MAX_PLAYERS):
			if cur_count >= target_count:
				break
			if not _slot_active[i]:
				_slot_active[i] = true
				cur_count += 1
	elif cur_count > target_count:
		for i: int in range(MAX_PLAYERS - 1, -1, -1):
			if cur_count <= target_count:
				break
			if not _slot_active[i]:
				continue
			if _net_mode == 1 and not _slot_is_bot[i] and _slot_peer_ids[i] > 0:
				continue
			_slot_active[i] = false
			cur_count -= 1
	_player_count = _get_active_slot_count()
	if _team_mode == "2v2" and _player_count != 4:
		_team_mode = "ffa"
		_set_roster_hint("Formato ajustado para Livre (2x2 exige 4 estanceiros ativos).", true)
	elif (_team_mode == "3v3" or _team_mode == "2v2v2") and _player_count != 6:
		_team_mode = "ffa"
		_set_roster_hint("Formato ajustado para Livre (%s exige 6 estanceiros ativos)." % _team_mode.replace("v", "x"), true)
	else:
		_set_roster_hint("")
	_refresh_team_controls()
	_refresh_count_buttons()
	_refresh_visible_slots()
	_deduplicate_active_slot_choices()
	_refresh_exclusive_choices()
	_on_viewport_size_changed()
	if _net_mode == 1:
		lobby_config_changed.emit()

func get_team_mode() -> String:
	return _team_mode

func get_team_preset_index() -> int:
	return _team_preset_idx

func set_team_mode(mode_id: String, preset_idx: int = -1) -> void:
	if _net_mode == 2:
		return
	if mode_id == "2v2" or mode_id == "3v3" or mode_id == "2v2v2":
		_team_mode = mode_id
	else:
		_team_mode = "ffa"
	if preset_idx >= 0:
		_team_preset_idx = posmod(preset_idx, TEAM_PRESETS.size())
	if _team_mode == "2v2":
		var need_4: int = 4
		if _get_active_slot_count() != need_4:
			_set_roster_hint("2x2 ativado: ajustado automaticamente para 4 estanceiros ativos (2 por equipe).", false)
		else:
			_set_roster_hint("Equipes 2x2: toque na tag da equipe em cada cartão para trocar de lado.", false)
		_team_mode = "2v2"
		_force_active_count_for_team(need_4)
		var team_i: int = 0
		for i: int in range(MAX_PLAYERS):
			if _slot_active[i]:
				_slot_team_assignments[i] = team_i % 2
				team_i += 1
	elif _team_mode == "3v3" or _team_mode == "2v2v2":
		var mod_t: int = 3 if _team_mode == "2v2v2" else 2
		if _get_active_slot_count() != 6:
			_set_roster_hint("%s ativado: ajustado automaticamente para 6 estanceiros ativos." % _team_mode.replace("v", "x"), false)
		else:
			_set_roster_hint("Equipes %s: toque na tag da equipe em cada cartão para trocar de lado." % _team_mode.replace("v", "x"), false)
		_force_active_count_for_team(6)
		for i: int in range(MAX_PLAYERS):
			_slot_team_assignments[i] = i % mod_t
	else:
		_set_roster_hint("")
	_refresh_team_controls()
	_refresh_count_buttons()
	_refresh_visible_slots()
	_deduplicate_active_slot_choices()
	_refresh_exclusive_choices()
	_on_viewport_size_changed()
	if _net_mode == 1:
		lobby_config_changed.emit()

func _force_active_count_for_team(target_count: int) -> void:
	var cur_count: int = _get_active_slot_count()
	if cur_count < target_count:
		for i: int in range(MAX_PLAYERS):
			if cur_count >= target_count:
				break
			if not _slot_active[i]:
				_slot_active[i] = true
				cur_count += 1
	elif cur_count > target_count:
		for i: int in range(MAX_PLAYERS - 1, -1, -1):
			if cur_count <= target_count:
				break
			if not _slot_active[i]:
				continue
			if _net_mode == 1 and not _slot_is_bot[i] and _slot_peer_ids[i] > 0:
				continue
			_slot_active[i] = false
			cur_count -= 1
	_player_count = _get_active_slot_count()

func _cycle_team_preset() -> void:
	if _net_mode == 2:
		return
	_team_preset_idx = (_team_preset_idx + 1) % TEAM_PRESETS.size()
	_refresh_team_controls()
	_refresh_table_summary()
	if _net_mode == 1:
		lobby_config_changed.emit()

func _get_slot_team_info(slot_idx: int) -> Dictionary:
	if _team_mode == "ffa":
		return {}
	var preset: Dictionary = TEAM_PRESETS[clampi(_team_preset_idx, 0, TEAM_PRESETS.size() - 1)]
	var teams: Array = preset.get("teams", [])
	var assign: int = _slot_team_assignments[slot_idx] if (slot_idx >= 0 and slot_idx < _slot_team_assignments.size()) else slot_idx
	if _team_mode == "2v2v2":
		if teams.size() < 3:
			return {}
		return (teams[posmod(assign, 3)] as Dictionary).duplicate()
	if teams.size() < 2:
		return {}
	return (teams[posmod(assign, 2)] as Dictionary).duplicate()

func _refresh_team_controls() -> void:
	var f_scale: float = 1.18 if _is_touch_mode else 1.0
	var b_h: float = 40.0 if _is_touch_mode else 34.0
	var b_fs: int = roundi(12.0 * f_scale)
	if _btn_team_ffa != null:
		if _team_mode == "ffa":
			_style_button(_btn_team_ffa, "#24543B", "#2F6E4D", "#1A3D2B", "#F5D06F", Color("#FFF8D6"), b_fs, Vector2(62.0, b_h), 8, 2)
		else:
			_style_button(_btn_team_ffa, "#15211B", "#1E2E26", "#101914", "#2B4035", Color("#9FB8AA"), b_fs, Vector2(62.0, b_h), 8, 1)
	if _btn_team_2v2 != null:
		if _team_mode == "2v2":
			_style_button(_btn_team_2v2, "#24543B", "#2F6E4D", "#1A3D2B", "#F5D06F", Color("#FFF8D6"), b_fs, Vector2(54.0, b_h), 8, 2)
		else:
			_style_button(_btn_team_2v2, "#15211B", "#1E2E26", "#101914", "#2B4035", Color("#9FB8AA"), b_fs, Vector2(54.0, b_h), 8, 1)
	if _btn_team_3v3 != null:
		if _team_mode == "3v3":
			_style_button(_btn_team_3v3, "#24543B", "#2F6E4D", "#1A3D2B", "#F5D06F", Color("#FFF8D6"), b_fs, Vector2(54.0, b_h), 8, 2)
		else:
			_style_button(_btn_team_3v3, "#15211B", "#1E2E26", "#101914", "#2B4035", Color("#9FB8AA"), b_fs, Vector2(54.0, b_h), 8, 1)
	if _btn_team_2v2v2 != null:
		if _team_mode == "2v2v2":
			_style_button(_btn_team_2v2v2, "#24543B", "#2F6E4D", "#1A3D2B", "#F5D06F", Color("#FFF8D6"), b_fs, Vector2(66.0, b_h), 8, 2)
		else:
			_style_button(_btn_team_2v2v2, "#15211B", "#1E2E26", "#101914", "#2B4035", Color("#9FB8AA"), b_fs, Vector2(66.0, b_h), 8, 1)
	if _btn_team_theme != null:
		_btn_team_theme.visible = (_team_mode != "ffa")
		var preset_lbl: String = str(TEAM_PRESETS[clampi(_team_preset_idx, 0, TEAM_PRESETS.size() - 1)].get("label", "Equipes"))
		_btn_team_theme.text = preset_lbl
		_style_button(_btn_team_theme, "#1B2E3B", "#254052", "#13212B", "#4EA8DE", Color("#DDF4FF"), roundi(11.5 * f_scale), Vector2(168.0, b_h), 8, 1)
	for i: int in range(_slot_team_badges.size()):
		var t_btn: Button = _slot_team_badges[i]
		if t_btn == null:
			continue
		var t_info: Dictionary = _get_slot_team_info(i)
		var is_on: bool = i < _slot_active.size() and _slot_active[i]
		if t_info.is_empty():
			t_btn.visible = false
		else:
			t_btn.visible = true
			var t_hex: String = str(t_info.get("hex", "#F5D06F"))
			t_btn.text = "[%s]" % str(t_info.get("name", "Equipe")).to_upper()
			_style_button(t_btn, "#0F1B15", "#1A2E24", "#0C1510", t_hex, Color(t_hex), roundi(10.5 * f_scale), Vector2(0.0, 32.0 if not _is_touch_mode else 40.0), 6, 1)
			t_btn.disabled = (_net_mode == 2) or (not is_on)
	for i: int in range(_slot_accent_styles.size()):
		_refresh_slot_color_visuals(i)
	_refresh_reorder_buttons()

func _apply_quick_solo_preset(target_count: int) -> void:
	if _net_mode != 0:
		return
	for i: int in range(MAX_PLAYERS):
		if i < _slot_active.size():
			_slot_active[i] = (i < target_count)
	_set_player_count(target_count)
	for i: int in range(MAX_PLAYERS):
		var want_bot: bool = (i > 0)
		if _slot_is_bot[i] != want_bot:
			_slot_is_bot[i] = want_bot
			_slot_peer_ids[i] = 0 if want_bot else 1
			_refresh_slot_type_button(i)
			var cur_name: String = _slot_name_edits[i].text.strip_edges()
			if want_bot and _is_default_human_name(cur_name):
				_slot_name_edits[i].text = _pick_unused_generic_bot_name(i)
			elif not want_bot and (cur_name == "" or _is_generic_bot_name(cur_name)):
				_slot_name_edits[i].text = "Jogador 1"

func _refresh_count_buttons() -> void:
	var f_scale: float = 1.18 if _is_touch_mode else 1.0
	var btn_sz: Vector2 = Vector2(46.0, 44.0) if _is_touch_mode else Vector2(40.0, 34.0)
	var active_cnt: int = _get_active_slot_count()
	_player_count = active_cnt
	for i: int in range(_count_buttons.size()):
		var n: int = MIN_PLAYERS + i
		var active: bool = (n == active_cnt)
		if active:
			_style_button(_count_buttons[i], UIStyleTokens.DS_PRIMARY, UIStyleTokens.DS_PRIMARY_HOVER, "#B8870F", "#FFF2C6", Color(UIStyleTokens.DS_ON_PRIMARY), roundi(14.0 * f_scale), btn_sz, 9, 2)
		else:
			_style_button(_count_buttons[i], "#1D2E25", "#294034", "#15221B", "#375244", Color("#DCE8E0"), roundi(14.0 * f_scale), btn_sz, 9, 1)
	if _btn_count_minus != null:
		_btn_count_minus.disabled = (_net_mode == 2) or (active_cnt <= MIN_PLAYERS)
	if _btn_count_plus != null:
		_btn_count_plus.disabled = (_net_mode == 2) or (active_cnt >= MAX_PLAYERS)

func _refresh_visible_slots() -> void:
	for i: int in range(_slot_rows.size()):
		var is_on: bool = i < _slot_active.size() and _slot_active[i]
		_slot_rows[i].visible = true
		_slot_rows[i].modulate = Color.WHITE if is_on else Color(0.75, 0.80, 0.77, 0.48)
		_refresh_slot_active_button(i)
		if i < _slot_name_edits.size() and _slot_name_edits[i] != null:
			if not is_on:
				_slot_name_edits[i].editable = false
			elif _net_mode == 0:
				_slot_name_edits[i].editable = true
			elif _net_mode == 1:
				_slot_name_edits[i].editable = _slot_is_bot[i] or (_slot_peer_ids[i] == _local_peer_id)
		if i < _slot_type_buttons.size() and _slot_type_buttons[i] != null and not is_on:
			_slot_type_buttons[i].disabled = true
		elif is_on:
			_refresh_slot_type_button(i)
		if i < _slot_team_badges.size() and _slot_team_badges[i] != null and not is_on:
			_slot_team_badges[i].disabled = true
	_refresh_reorder_buttons()
	_refresh_table_summary()

func _refresh_table_summary() -> void:
	if _summary_pill_label == null:
		return
	var humans: int = 0
	var bots: int = 0
	var active_cnt: int = 0
	for i: int in range(mini(MAX_PLAYERS, _slot_is_bot.size())):
		if i < _slot_active.size() and not _slot_active[i]:
			continue
		active_cnt += 1
		if _slot_is_bot[i]:
			bots += 1
		else:
			humans += 1
	_player_count = active_cnt
	var mode_txt: String = "Local"
	if _net_mode != 0:
		mode_txt = "Online (Relay WSS)" if _net_transport == 2 else "P2P LAN (ENet)"
	var rules_txt: String = "Tropeiro Express (Rápido)" if _rules_mode == "express" else ("Estância Dinâmica (Estações)" if _rules_mode == "dynamic" else "Clássico Tradicional")
	var team_txt: String = ""
	if _team_mode != "ffa":
		var preset_lbl: String = str(TEAM_PRESETS[clampi(_team_preset_idx, 0, TEAM_PRESETS.size() - 1)].get("label", "Equipes"))
		team_txt = "  •  Times %s (%s)" % [_team_mode.replace("v", "x"), preset_lbl]
	_summary_pill_label.text = "%s%s  •  Mesa %s  •  %d Estanceiros (%d Humano%s, %d [BOT]%s)" % [
		rules_txt,
		team_txt,
		mode_txt,
		active_cnt,
		humans,
		"s" if humans != 1 else "",
		bots,
		"s" if bots != 1 else ""
	]

func _build_rules_details_section(parent_vb: VBoxContainer, is_mobile_ui: bool) -> void:
	_rules_desc_card = PanelContainer.new()
	var desc_sb: StyleBoxFlat = _make_box("#0D1712", "#284034", 10, 1)
	desc_sb.content_margin_left = 10.0
	desc_sb.content_margin_right = 10.0
	desc_sb.content_margin_top = 8.0
	desc_sb.content_margin_bottom = 8.0
	_rules_desc_card.add_theme_stylebox_override("panel", desc_sb)
	parent_vb.add_child(_rules_desc_card)

	_rules_desc_label = Label.new()
	_rules_desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_rules_desc_label.add_theme_font_size_override("font_size", 13 if is_mobile_ui else 12)
	_rules_desc_label.add_theme_color_override("font_color", Color("#CFE4D8"))
	_rules_desc_card.add_child(_rules_desc_label)

	_dynamic_opts_box = PanelContainer.new()
	var dyn_sb: StyleBoxFlat = _make_box("#101D16", "#375A47", 10, 1)
	dyn_sb.content_margin_left = 10.0
	dyn_sb.content_margin_right = 10.0
	dyn_sb.content_margin_top = 8.0
	dyn_sb.content_margin_bottom = 8.0
	_dynamic_opts_box.add_theme_stylebox_override("panel", dyn_sb)
	parent_vb.add_child(_dynamic_opts_box)

	var dyn_vb: VBoxContainer = VBoxContainer.new()
	dyn_vb.add_theme_constant_override("separation", 6)
	_dynamic_opts_box.add_child(dyn_vb)

	var dyn_hdr: Label = Label.new()
	dyn_hdr.text = "Personalizar Estância Dinâmica (Opcional)"
	if _bold_font != null:
		dyn_hdr.add_theme_font_override("font", _bold_font)
	dyn_hdr.add_theme_font_size_override("font_size", 13 if is_mobile_ui else 12)
	dyn_hdr.add_theme_color_override("font_color", Color("#F5D06F"))
	dyn_vb.add_child(dyn_hdr)

	var mod_grid: GridContainer = GridContainer.new()
	mod_grid.columns = 1 if is_mobile_ui else 3
	mod_grid.add_theme_constant_override("h_separation", 6)
	mod_grid.add_theme_constant_override("v_separation", 6)
	dyn_vb.add_child(mod_grid)

	_dyn_btn_draft = Button.new()
	_dyn_btn_draft.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if not is_mobile_ui:
		_dyn_btn_draft.tooltip_text = str(RulesHelpData.get_rule_help("initial_draft").get("what_is", ""))
	_dyn_btn_draft.pressed.connect(func() -> void:
		_dynamic_options["initial_draft"] = not bool(_dynamic_options.get("initial_draft", true))
		_notify_dynamic_options_changed()
	)
	mod_grid.add_child(_wrap_opt_btn_with_info(_dyn_btn_draft, "initial_draft", is_mobile_ui))

	_dyn_btn_seasons = Button.new()
	_dyn_btn_seasons.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if not is_mobile_ui:
		_dyn_btn_seasons.tooltip_text = str(RulesHelpData.get_rule_help("seasons_enabled").get("what_is", ""))
	_dyn_btn_seasons.pressed.connect(func() -> void:
		_dynamic_options["seasons_enabled"] = not bool(_dynamic_options.get("seasons_enabled", true))
		_notify_dynamic_options_changed()
	)
	mod_grid.add_child(_wrap_opt_btn_with_info(_dyn_btn_seasons, "seasons_enabled", is_mobile_ui))

	_dyn_btn_missions = Button.new()
	_dyn_btn_missions.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if not is_mobile_ui:
		_dyn_btn_missions.tooltip_text = str(RulesHelpData.get_rule_help("secret_missions").get("what_is", ""))
	_dyn_btn_missions.pressed.connect(func() -> void:
		_dynamic_options["secret_missions"] = not bool(_dynamic_options.get("secret_missions", true))
		_notify_dynamic_options_changed()
	)
	mod_grid.add_child(_wrap_opt_btn_with_info(_dyn_btn_missions, "secret_missions", is_mobile_ui))

	var win_hdr: Label = Label.new()
	win_hdr.text = "Condições de Vitória Extras (toque para alterar ou desligar):"
	win_hdr.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	win_hdr.add_theme_font_size_override("font_size", 12 if is_mobile_ui else 11)
	win_hdr.add_theme_color_override("font_color", Color("#A7C2B2"))
	dyn_vb.add_child(win_hdr)

	var win_grid: GridContainer = GridContainer.new()
	win_grid.columns = 1 if is_mobile_ui else 3
	win_grid.add_theme_constant_override("h_separation", 6)
	win_grid.add_theme_constant_override("v_separation", 6)
	dyn_vb.add_child(win_grid)

	_dyn_btn_rounds = Button.new()
	_dyn_btn_rounds.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if not is_mobile_ui:
		_dyn_btn_rounds.tooltip_text = str(RulesHelpData.get_rule_help("round_limit").get("what_is", ""))
	_dyn_btn_rounds.pressed.connect(func() -> void:
		_dynamic_options["round_limit"] = _cycle_int_option(int(_dynamic_options.get("round_limit", 30)), [30, 40, 0, 20])
		_notify_dynamic_options_changed()
	)
	win_grid.add_child(_wrap_opt_btn_with_info(_dyn_btn_rounds, "round_limit", is_mobile_ui))

	_dyn_btn_monopolies = Button.new()
	_dyn_btn_monopolies.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if not is_mobile_ui:
		_dyn_btn_monopolies.tooltip_text = str(RulesHelpData.get_rule_help("monopoly_goal").get("what_is", ""))
	_dyn_btn_monopolies.pressed.connect(func() -> void:
		_dynamic_options["monopoly_goal"] = _cycle_int_option(int(_dynamic_options.get("monopoly_goal", 3)), [3, 4, 0, 2])
		_notify_dynamic_options_changed()
	)
	win_grid.add_child(_wrap_opt_btn_with_info(_dyn_btn_monopolies, "monopoly_goal", is_mobile_ui))

	_dyn_btn_worth = Button.new()
	_dyn_btn_worth.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if not is_mobile_ui:
		_dyn_btn_worth.tooltip_text = str(RulesHelpData.get_rule_help("net_worth_goal").get("what_is", ""))
	_dyn_btn_worth.pressed.connect(func() -> void:
		_dynamic_options["net_worth_goal"] = _cycle_int_option(int(_dynamic_options.get("net_worth_goal", 12000)), [12000, 15000, 0, 8000])
		_notify_dynamic_options_changed()
	)
	win_grid.add_child(_wrap_opt_btn_with_info(_dyn_btn_worth, "net_worth_goal", is_mobile_ui))

	_refresh_dynamic_options_ui()

	_house_rules_box = PanelContainer.new()
	var hr_sb: StyleBoxFlat = _make_box("#0E1914", "#2F4E3E", 10, 1)
	hr_sb.content_margin_left = 10.0
	hr_sb.content_margin_right = 10.0
	hr_sb.content_margin_top = 8.0
	hr_sb.content_margin_bottom = 8.0
	_house_rules_box.add_theme_stylebox_override("panel", hr_sb)
	parent_vb.add_child(_house_rules_box)

	var hr_vb: VBoxContainer = VBoxContainer.new()
	hr_vb.add_theme_constant_override("separation", 6)
	_house_rules_box.add_child(hr_vb)

	var hr_hdr_row: HBoxContainer = HBoxContainer.new()
	hr_hdr_row.add_theme_constant_override("separation", 8)
	hr_vb.add_child(hr_hdr_row)

	var hr_hdr: Label = Label.new()
	hr_hdr.text = "Regras da Casa (Modificadores Rápidos)"
	hr_hdr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if _bold_font != null:
		hr_hdr.add_theme_font_override("font", _bold_font)
	hr_hdr.add_theme_font_size_override("font_size", 13 if is_mobile_ui else 12)
	hr_hdr.add_theme_color_override("font_color", Color("#9ED9BA"))
	hr_hdr_row.add_child(hr_hdr)

	var btn_info_20set: Button = Button.new()
	btn_info_20set.text = "ⓘ Evento 20 de Setembro"
	_style_button(btn_info_20set, "#162A21", "#203D30", "#101E17", "#3E6B55", Color("#CBE8D8"), 11 if not is_mobile_ui else 12, Vector2(154.0, 30.0 if not is_mobile_ui else 40.0), 8, 1)
	btn_info_20set.pressed.connect(func() -> void: show_rule_help_modal("feriadao_20_setembro"))
	hr_hdr_row.add_child(btn_info_20set)

	var hr_grid: GridContainer = GridContainer.new()
	hr_grid.columns = 1 if is_mobile_ui else 2
	hr_grid.add_theme_constant_override("h_separation", 6)
	hr_grid.add_theme_constant_override("v_separation", 6)
	hr_vb.add_child(hr_grid)

	_hr_btn_auction = Button.new()
	_hr_btn_auction.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if not is_mobile_ui:
		_hr_btn_auction.tooltip_text = str(RulesHelpData.get_rule_help("auction_on_decline").get("what_is", ""))
	_hr_btn_auction.pressed.connect(func() -> void:
		if _rules_mode == "express":
			return
		_house_rules["auction_on_decline"] = not bool(_house_rules.get("auction_on_decline", false))
		_notify_house_rules_changed()
	)
	hr_grid.add_child(_wrap_opt_btn_with_info(_hr_btn_auction, "auction_on_decline", is_mobile_ui))

	_hr_btn_cash = Button.new()
	_hr_btn_cash.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if not is_mobile_ui:
		_hr_btn_cash.tooltip_text = str(RulesHelpData.get_rule_help("starting_cash").get("what_is", ""))
	_hr_btn_cash.pressed.connect(func() -> void:
		_house_rules["starting_cash"] = _cycle_int_option(int(_house_rules.get("starting_cash", 2558)), [2558, 3500, 1800, 5000])
		_notify_house_rules_changed()
	)
	hr_grid.add_child(_wrap_opt_btn_with_info(_hr_btn_cash, "starting_cash", is_mobile_ui))

	_hr_btn_jail_rent = Button.new()
	_hr_btn_jail_rent.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if not is_mobile_ui:
		_hr_btn_jail_rent.tooltip_text = str(RulesHelpData.get_rule_help("rent_in_jail").get("what_is", ""))
	_hr_btn_jail_rent.pressed.connect(func() -> void:
		_house_rules["rent_in_jail"] = not bool(_house_rules.get("rent_in_jail", true))
		_notify_house_rules_changed()
	)
	hr_grid.add_child(_wrap_opt_btn_with_info(_hr_btn_jail_rent, "rent_in_jail", is_mobile_ui))

	_hr_btn_fim_de_safra = Button.new()
	_hr_btn_fim_de_safra.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if not is_mobile_ui:
		_hr_btn_fim_de_safra.tooltip_text = str(RulesHelpData.get_rule_help("fim_de_safra").get("what_is", ""))
	_hr_btn_fim_de_safra.pressed.connect(func() -> void:
		if _rules_mode == "classic":
			return
		_house_rules["fim_de_safra"] = not bool(_house_rules.get("fim_de_safra", false))
		_notify_house_rules_changed()
	)
	hr_grid.add_child(_wrap_opt_btn_with_info(_hr_btn_fim_de_safra, "fim_de_safra", is_mobile_ui))

	_hr_btn_periodic_auction = Button.new()
	_hr_btn_periodic_auction.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if not is_mobile_ui:
		_hr_btn_periodic_auction.tooltip_text = str(RulesHelpData.get_rule_help("periodic_auction").get("what_is", ""))
	_hr_btn_periodic_auction.pressed.connect(func() -> void:
		_house_rules["auction_interval_rounds"] = _cycle_int_option(int(_house_rules.get("auction_interval_rounds", 3)), [0, 3, 4, 5])
		_notify_house_rules_changed()
	)
	hr_grid.add_child(_wrap_opt_btn_with_info(_hr_btn_periodic_auction, "periodic_auction", is_mobile_ui))
	_refresh_house_rules_ui()

func _make_info_icon_button(help_key: String, is_mobile_ui: bool, min_h: float = 0.0) -> Button:
	var info_btn: Button = Button.new()
	info_btn.text = "ⓘ"
	var dim_w: float = 48.0 if is_mobile_ui else 40.0
	var dim_h: float = maxf(min_h, 48.0 if is_mobile_ui else 40.0)
	if not is_mobile_ui:
		info_btn.tooltip_text = "Ver detalhes, números e dica estratégica"
	_style_button(info_btn, "#182C22", "#244435", "#112018", "#52B788", Color("#DDF7E8"), 16 if is_mobile_ui else 14, Vector2(dim_w, dim_h), 8, 1)
	info_btn.pressed.connect(func() -> void: show_rule_help_modal(help_key))
	return info_btn

func _wrap_mode_btn_with_info(mode_btn: Button, help_key: String, is_mobile_ui: bool) -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 4)
	row.add_child(mode_btn)
	row.add_child(_make_info_icon_button(help_key, is_mobile_ui, 68.0 if is_mobile_ui else 62.0))
	return row

func _wrap_opt_btn_with_info(opt_btn: Button, help_key: String, is_mobile_ui: bool) -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 4)
	row.add_child(opt_btn)
	row.add_child(_make_info_icon_button(help_key, is_mobile_ui, 48.0 if is_mobile_ui else 40.0))
	return row

func _ensure_rule_help_modal() -> void:
	if _rule_help_overlay != null and is_instance_valid(_rule_help_overlay):
		return
	var is_mobile_ui: bool = _is_touch_mode
	_rule_help_overlay = Control.new()
	_rule_help_overlay.name = "RuleHelpOverlay"
	_rule_help_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_rule_help_overlay.visible = false
	_rule_help_overlay.z_index = 60
	add_child(_rule_help_overlay)

	var backdrop: ColorRect = ColorRect.new()
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.02, 0.04, 0.03, 0.80)
	backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	backdrop.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton:
			var mb: InputEventMouseButton = ev as InputEventMouseButton
			if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
				hide_rule_help_modal()
	)
	_rule_help_overlay.add_child(backdrop)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rule_help_overlay.add_child(center)

	_rule_help_card = PanelContainer.new()
	var card_w: float = 490.0 if is_mobile_ui else 620.0
	_rule_help_card.custom_minimum_size = Vector2(card_w, 0.0)
	_rule_help_card.add_theme_stylebox_override("panel", _make_box("#132519", "#D4A017", 12, 2, 8))
	center.add_child(_rule_help_card)

	var margin: MarginContainer = MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 18)
	margin.add_theme_constant_override("margin_right", 18)
	margin.add_theme_constant_override("margin_top", 16)
	margin.add_theme_constant_override("margin_bottom", 16)
	_rule_help_card.add_child(margin)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	margin.add_child(vb)

	_rule_help_title_lbl = Label.new()
	_rule_help_title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if _bold_font != null:
		_rule_help_title_lbl.add_theme_font_override("font", _bold_font)
	_rule_help_title_lbl.add_theme_font_size_override("font_size", 20 if is_mobile_ui else 21)
	_rule_help_title_lbl.add_theme_color_override("font_color", Color("#F5D06F"))
	vb.add_child(_rule_help_title_lbl)

	_rule_help_what_lbl = Label.new()
	_rule_help_what_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_rule_help_what_lbl.add_theme_font_size_override("font_size", 14 if is_mobile_ui else 14)
	_rule_help_what_lbl.add_theme_color_override("font_color", Color("#EDF5F0"))
	vb.add_child(_rule_help_what_lbl)

	var how_hdr: Label = Label.new()
	how_hdr.text = "Como funciona"
	if _bold_font != null:
		how_hdr.add_theme_font_override("font", _bold_font)
	how_hdr.add_theme_font_size_override("font_size", 13)
	how_hdr.add_theme_color_override("font_color", Color("#7BF1A8"))
	vb.add_child(how_hdr)

	_rule_help_how_lbl = Label.new()
	_rule_help_how_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_rule_help_how_lbl.add_theme_font_size_override("font_size", 13)
	_rule_help_how_lbl.add_theme_color_override("font_color", Color("#CFE4D8"))
	vb.add_child(_rule_help_how_lbl)

	var num_box: PanelContainer = PanelContainer.new()
	var n_sb: StyleBoxFlat = _make_box("#0D1712", "#355443", 8, 1)
	n_sb.content_margin_left = 10.0
	n_sb.content_margin_right = 10.0
	n_sb.content_margin_top = 8.0
	n_sb.content_margin_bottom = 8.0
	num_box.add_theme_stylebox_override("panel", n_sb)
	vb.add_child(num_box)

	_rule_help_numbers_lbl = Label.new()
	_rule_help_numbers_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_rule_help_numbers_lbl.add_theme_font_size_override("font_size", 13)
	_rule_help_numbers_lbl.add_theme_color_override("font_color", Color("#F8D568"))
	num_box.add_child(_rule_help_numbers_lbl)

	_rule_help_tip_lbl = Label.new()
	_rule_help_tip_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_rule_help_tip_lbl.add_theme_font_size_override("font_size", 13)
	_rule_help_tip_lbl.add_theme_color_override("font_color", Color("#9ED8F5"))
	vb.add_child(_rule_help_tip_lbl)

	_rule_help_close_btn = Button.new()
	_rule_help_close_btn.text = "Voltar" if is_mobile_ui else "Fechar [ESC]"
	_style_button(_rule_help_close_btn, "#24543B", "#2F6E4D", "#1A3D2B", "#F5D06F", Color("#FFF8D6"), 15 if is_mobile_ui else 14, Vector2(0.0, 50.0 if is_mobile_ui else 42.0), 10, 1)
	_rule_help_close_btn.pressed.connect(hide_rule_help_modal)
	vb.add_child(_rule_help_close_btn)

func show_rule_help_modal(help_key: String) -> void:
	_ensure_rule_help_modal()
	var ctx: Dictionary = {
		"starting_cash": int(_house_rules.get("starting_cash", 2558)),
		"auction_interval_rounds": int(_house_rules.get("auction_interval_rounds", 3)),
		"round_limit": int(_dynamic_options.get("round_limit", 30)),
		"monopoly_goal": int(_dynamic_options.get("monopoly_goal", 3)),
		"net_worth_goal": int(_dynamic_options.get("net_worth_goal", 12000))
	}
	var info: Dictionary = RulesHelpData.get_rule_help(help_key, ctx)
	_rule_help_title_lbl.text = str(info.get("title", "Regra"))
	_rule_help_what_lbl.text = str(info.get("what_is", ""))
	_rule_help_how_lbl.text = str(info.get("how_it_works", ""))
	_rule_help_numbers_lbl.text = "Efeito nos números: %s" % str(info.get("numbers", ""))
	_rule_help_tip_lbl.text = "Dica estratégica: %s" % str(info.get("tip", ""))
	if _rule_help_close_btn != null:
		_rule_help_close_btn.text = "Voltar" if _is_touch_mode else "Fechar [ESC]"
	_rule_help_overlay.visible = true

func hide_rule_help_modal() -> void:
	if _rule_help_overlay != null and is_instance_valid(_rule_help_overlay):
		_rule_help_overlay.visible = false

func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey:
		var kev: InputEventKey = event as InputEventKey
		if kev.pressed and not kev.echo and kev.keycode == KEY_ESCAPE:
			if _rule_help_overlay != null and _rule_help_overlay.visible:
				hide_rule_help_modal()
				get_viewport().set_input_as_handled()
			elif _puzzle_hub_overlay != null and _puzzle_hub_overlay.visible:
				hide_puzzle_hub()
				get_viewport().set_input_as_handled()

func _cycle_int_option(current_val: int, choices: Array[int]) -> int:
	var idx: int = choices.find(current_val)
	if idx < 0:
		return choices[0]
	return choices[(idx + 1) % choices.size()]

func _notify_dynamic_options_changed() -> void:
	_refresh_dynamic_options_ui()
	_refresh_table_summary()
	dynamic_options_changed.emit(get_dynamic_options())
	if _net_mode == 1 and not _updating_slots:
		lobby_config_changed.emit()

func get_dynamic_options() -> Dictionary:
	return _dynamic_options.duplicate(true)

func set_dynamic_options(opts: Dictionary, should_emit: bool = false) -> void:
	_dynamic_options = {
		"initial_draft": bool(opts.get("initial_draft", _dynamic_options.get("initial_draft", true))),
		"seasons_enabled": bool(opts.get("seasons_enabled", _dynamic_options.get("seasons_enabled", true))),
		"secret_missions": bool(opts.get("secret_missions", _dynamic_options.get("secret_missions", true))),
		"round_limit": maxi(0, int(opts.get("round_limit", _dynamic_options.get("round_limit", 30)))),
		"monopoly_goal": maxi(0, int(opts.get("monopoly_goal", _dynamic_options.get("monopoly_goal", 3)))),
		"net_worth_goal": maxi(0, int(opts.get("net_worth_goal", _dynamic_options.get("net_worth_goal", 12000))))
	}
	_refresh_dynamic_options_ui()
	_refresh_table_summary()
	if should_emit:
		dynamic_options_changed.emit(get_dynamic_options())

func _refresh_dynamic_options_ui() -> void:
	if _rules_desc_label != null:
		if _rules_mode == "express":
			_rules_desc_label.text = "Tropeiro Express (~15 min): todos já largam com 3 lotes (até P$ 220), leilão automático ao recusar compra, Estações ativas, Missões Secretas e metas ágeis (18 rodadas / 2 monopólios / P$ 9.000)."
		elif _rules_mode == "dynamic":
			_rules_desc_label.text = "Estância Dinâmica: partidas mais rápidas e variadas. Escolha abaixo se quer Draft inicial de 2 escrituras, Estações do Pampa, Missões Secretas (+P$ 600) e metas opcionais de vitória (falência sempre ativa)."
		else:
			_rules_desc_label.text = "Clássico Tradicional: todos começam sem escrituras, sem estações sazonais, sem missões e sem limite de rodadas — vence quem quebrar todos os adversários."
	if _dynamic_opts_box != null:
		_dynamic_opts_box.visible = (_rules_mode == "dynamic")
	_refresh_house_rules_ui()
	var btn_h: float = 40.0 if _is_touch_mode else 32.0
	var btn_fs: int = 13 if _is_touch_mode else 12
	var draft_on: bool = bool(_dynamic_options.get("initial_draft", true))
	var seas_on: bool = bool(_dynamic_options.get("seasons_enabled", true))
	var miss_on: bool = bool(_dynamic_options.get("secret_missions", true))
	if _dyn_btn_draft != null:
		_dyn_btn_draft.text = ("✓ Draft Inicial (2 lotes)" if draft_on else "✗ Sem Draft Inicial")
		_style_button(_dyn_btn_draft, "#1E4635" if draft_on else "#15211B", "#295C46" if draft_on else "#1E2E26", "#132E22", "#52B788" if draft_on else "#33473C", Color("#E9FFF3") if draft_on else Color("#8EA698"), btn_fs, Vector2(0.0, btn_h), 8, 1)
	if _dyn_btn_seasons != null:
		_dyn_btn_seasons.text = ("✓ Estações do Pampa" if seas_on else "✗ Sem Estações")
		_style_button(_dyn_btn_seasons, "#1E4635" if seas_on else "#15211B", "#295C46" if seas_on else "#1E2E26", "#132E22", "#52B788" if seas_on else "#33473C", Color("#E9FFF3") if seas_on else Color("#8EA698"), btn_fs, Vector2(0.0, btn_h), 8, 1)
	if _dyn_btn_missions != null:
		_dyn_btn_missions.text = ("✓ Missões (+P$ 600)" if miss_on else "✗ Sem Missões")
		_style_button(_dyn_btn_missions, "#1E4635" if miss_on else "#15211B", "#295C46" if miss_on else "#1E2E26", "#132E22", "#52B788" if miss_on else "#33473C", Color("#E9FFF3") if miss_on else Color("#8EA698"), btn_fs, Vector2(0.0, btn_h), 8, 1)
	var r_lim: int = int(_dynamic_options.get("round_limit", 30))
	var m_goal: int = int(_dynamic_options.get("monopoly_goal", 3))
	var w_goal: int = int(_dynamic_options.get("net_worth_goal", 12000))
	if _dyn_btn_rounds != null:
		_dyn_btn_rounds.text = ("Limite: %d rodadas" % r_lim) if r_lim > 0 else "Limite Rodadas: Desligado"
		_style_button(_dyn_btn_rounds, "#263D31" if r_lim > 0 else "#15211B", "#314F3F", "#1B2C23", "#E9C46A" if r_lim > 0 else "#33473C", Color("#FFF3D1") if r_lim > 0 else Color("#8EA698"), btn_fs, Vector2(0.0, btn_h), 8, 1)
	if _dyn_btn_monopolies != null:
		_dyn_btn_monopolies.text = ("Meta: %d monopólios" % m_goal) if m_goal > 0 else "Meta Monopólios: Desligada"
		_style_button(_dyn_btn_monopolies, "#263D31" if m_goal > 0 else "#15211B", "#314F3F", "#1B2C23", "#E9C46A" if m_goal > 0 else "#33473C", Color("#FFF3D1") if m_goal > 0 else Color("#8EA698"), btn_fs, Vector2(0.0, btn_h), 8, 1)
	if _dyn_btn_worth != null:
		_dyn_btn_worth.text = ("Meta: %s" % UIStyleTokens.format_pila(w_goal)) if w_goal > 0 else "Meta Patrimônio: Desligada"
		_style_button(_dyn_btn_worth, "#263D31" if w_goal > 0 else "#15211B", "#314F3F", "#1B2C23", "#E9C46A" if w_goal > 0 else "#33473C", Color("#FFF3D1") if w_goal > 0 else Color("#8EA698"), btn_fs, Vector2(0.0, btn_h), 8, 1)

func _notify_house_rules_changed() -> void:
	_refresh_house_rules_ui()
	_refresh_table_summary()
	house_rules_changed.emit(get_house_rules())
	if _net_mode == 1 and not _updating_slots:
		lobby_config_changed.emit()

func get_house_rules() -> Dictionary:
	return _house_rules.duplicate(true)

func set_house_rules(opts: Dictionary, should_emit: bool = false) -> void:
	var cur_auc: int = int(_house_rules.get("auction_interval_rounds", 0 if _rules_mode == "classic" else 3))
	var next_auc: int = int(opts.get("auction_interval_rounds", cur_auc))
	if not (next_auc in [0, 3, 4, 5]):
		next_auc = cur_auc
	_house_rules = {
		"auction_on_decline": bool(opts.get("auction_on_decline", _house_rules.get("auction_on_decline", false))),
		"starting_cash": clampi(int(opts.get("starting_cash", _house_rules.get("starting_cash", 2558))), 1000, 10000),
		"rent_in_jail": bool(opts.get("rent_in_jail", _house_rules.get("rent_in_jail", true))),
		"fim_de_safra": bool(opts.get("fim_de_safra", _house_rules.get("fim_de_safra", false))),
		"auction_interval_rounds": next_auc
	}
	_refresh_house_rules_ui()
	_refresh_table_summary()
	if should_emit:
		house_rules_changed.emit(get_house_rules())

func _refresh_house_rules_ui() -> void:
	var btn_h: float = 48.0 if _is_touch_mode else 40.0
	var btn_fs: int = 13 if _is_touch_mode else 12
	var auc_on: bool = (_rules_mode == "express") or bool(_house_rules.get("auction_on_decline", false))
	var start_cash: int = int(_house_rules.get("starting_cash", 2558))
	var jail_rent: bool = bool(_house_rules.get("rent_in_jail", true))
	var fds_classic: bool = (_rules_mode == "classic")
	var fds_on: bool = bool(_house_rules.get("fim_de_safra", false)) and not fds_classic
	var auc_iv: int = int(_house_rules.get("auction_interval_rounds", 0 if _rules_mode == "classic" else 3))
	if _hr_btn_fim_de_safra != null:
		_hr_btn_fim_de_safra.disabled = fds_classic
		if fds_classic:
			_hr_btn_fim_de_safra.text = "✗ Fim de Safra (Indisponível no Clássico)"
		else:
			_hr_btn_fim_de_safra.text = "✓ Fim de Safra (Rodada 25+)" if fds_on else "✗ Fim de Safra (Rodada 25+)"
		_style_button(_hr_btn_fim_de_safra, "#1E4635" if fds_on else "#15211B", "#295C46" if fds_on else "#1E2E26", "#132E22", "#E9C46A" if fds_on else "#33473C", Color("#FFF3D1") if fds_on else Color("#8EA698"), btn_fs, Vector2(0.0, btn_h), 8, 1)
	if _hr_btn_auction != null:
		_hr_btn_auction.disabled = (_rules_mode == "express")
		_hr_btn_auction.text = "Leilão ao Recusar: Sempre" if _rules_mode == "express" else ("✓ Leilão ao Recusar" if auc_on else "✗ Leilão ao Recusar")
		_style_button(_hr_btn_auction, "#1E4635" if auc_on else "#15211B", "#295C46" if auc_on else "#1E2E26", "#132E22", "#52B788" if auc_on else "#33473C", Color("#E9FFF3") if auc_on else Color("#8EA698"), btn_fs, Vector2(0.0, btn_h), 8, 1)
	if _hr_btn_cash != null:
		_hr_btn_cash.text = "Caixa Inicial: %s" % UIStyleTokens.format_pila(start_cash)
		_style_button(_hr_btn_cash, "#263D31", "#314F3F", "#1B2C23", "#E9C46A", Color("#FFF3D1"), btn_fs, Vector2(0.0, btn_h), 8, 1)
	if _hr_btn_jail_rent != null:
		_hr_btn_jail_rent.text = "✓ Aluguel no Xadrez" if jail_rent else "✗ Sem Aluguel Preso"
		_style_button(_hr_btn_jail_rent, "#1E4635" if jail_rent else "#332218", "#295C46" if jail_rent else "#473022", "#132E22", "#52B788" if jail_rent else "#F59E0B", Color("#E9FFF3") if jail_rent else Color("#FDE68A"), btn_fs, Vector2(0.0, btn_h), 8, 1)
	if _hr_btn_periodic_auction != null:
		_hr_btn_periodic_auction.text = ("Leilão Periódico: %d rod." % auc_iv) if auc_iv > 0 else "Leilão Periódico: Desligado"
		_style_button(_hr_btn_periodic_auction, "#1E4635" if auc_iv > 0 else "#15211B", "#295C46" if auc_iv > 0 else "#1E2E26", "#132E22", "#E9C46A" if auc_iv > 0 else "#33473C", Color("#FFF3D1") if auc_iv > 0 else Color("#8EA698"), btn_fs, Vector2(0.0, btn_h), 8, 1)

func refresh_autosave_banner(summary: Dictionary) -> void:
	if _btn_resume_autosave == null:
		return
	var exists: bool = bool(summary.get("exists", false)) and (_net_mode == 0)
	_btn_resume_autosave.visible = exists
	if exists:
		var r_num: int = int(summary.get("round", 1))
		var p_cnt: int = int(summary.get("players_count", 2))
		_btn_resume_autosave.text = "Retomar Partida Salva (Rod. %d • %d estanceiros)" % [r_num, p_cnt]

func get_rules_mode() -> String:
	return _rules_mode

func set_rules_mode(mode_id: String, should_emit: bool = false) -> void:
	var prev_mode: String = _rules_mode
	if mode_id == "express":
		_rules_mode = "express"
	elif mode_id == "classic":
		_rules_mode = "classic"
	else:
		_rules_mode = "dynamic"
	if should_emit and _rules_mode != prev_mode:
		_house_rules["auction_interval_rounds"] = 0 if _rules_mode == "classic" else 3
	_refresh_rules_mode_buttons()
	_refresh_dynamic_options_ui()
	_refresh_table_summary()
	if should_emit:
		rules_mode_changed.emit(_rules_mode)
		house_rules_changed.emit(get_house_rules())
		if _net_mode == 1 and not _updating_slots:
			lobby_config_changed.emit()

func _set_rules_mode(mode_id: String) -> void:
	set_rules_mode(mode_id, true)

func _refresh_rules_mode_buttons() -> void:
	if _btn_rules_dynamic == null or _btn_rules_classic == null:
		return
	var f_scale: float = 1.18 if _is_touch_mode else 1.0
	var b_h: float = 76.0 if _is_touch_mode else 62.0
	var b_fs: int = roundi(11.5 * f_scale)
	if _rules_mode == "dynamic":
		_style_button(_btn_rules_dynamic, "#24543B", "#2F6E4D", "#1A3D2B", "#F5D06F", Color("#FFF8D6"), b_fs, Vector2(180.0, b_h), 9, 2)
	else:
		_style_button(_btn_rules_dynamic, "#14211A", "#1E3228", "#0F1813", "#364F41", Color("#9FB8AA"), b_fs, Vector2(180.0, b_h), 9, 1)
	if _btn_rules_express != null:
		if _rules_mode == "express":
			_style_button(_btn_rules_express, "#24543B", "#2F6E4D", "#1A3D2B", "#F5D06F", Color("#FFF8D6"), b_fs, Vector2(180.0, b_h), 9, 2)
		else:
			_style_button(_btn_rules_express, "#14211A", "#1E3228", "#0F1813", "#364F41", Color("#9FB8AA"), b_fs, Vector2(180.0, b_h), 9, 1)
	if _rules_mode == "classic":
		_style_button(_btn_rules_classic, "#24543B", "#2F6E4D", "#1A3D2B", "#F5D06F", Color("#FFF8D6"), b_fs, Vector2(180.0, b_h), 9, 2)
	else:
		_style_button(_btn_rules_classic, "#14211A", "#1E3228", "#0F1813", "#364F41", Color("#9FB8AA"), b_fs, Vector2(180.0, b_h), 9, 1)

func _refresh_slot_type_button(slot_idx: int) -> void:
	var f_scale: float = 1.18 if _is_touch_mode else 1.0
	var ctrl_h: float = 46.0 if _is_touch_mode else 38.0
	var btn: Button = _slot_type_buttons[slot_idx]
	var is_bot: bool = _slot_is_bot[slot_idx]
	var peer_id: int = _slot_peer_ids[slot_idx] if slot_idx < _slot_peer_ids.size() else 0
	var peer_status: String = _slot_peer_statuses[slot_idx] if slot_idx < _slot_peer_statuses.size() else "connected"
	if _net_mode != 0:
		if is_bot:
			btn.text = "[BOT]"
			_style_button(btn, "#1B3647", "#244960", "#132733", "#4EA8DE", Color("#D8F3FF"), roundi(12.5 * f_scale), Vector2(114.0, ctrl_h), 8, 1)
		elif peer_status == "connecting":
			btn.text = "Conectando..."
			_style_button(btn, "#423318", "#594520", "#2E2311", "#F3C969", Color("#FFF0B8"), roundi(11.5 * f_scale), Vector2(114.0, ctrl_h), 8, 1)
		elif peer_id == _local_peer_id:
			btn.text = "[VOCÊ • HOST]" if peer_id == 1 else "[VOCÊ]"
			_style_button(btn, "#205941", "#2B7556", "#163F2E", "#FFD166", Color("#FFF8D6"), roundi(11.5 * f_scale), Vector2(114.0, ctrl_h), 8, 2)
		elif peer_id == 1:
			btn.text = "[HOST]"
			_style_button(btn, "#1D4A38", "#27634B", "#143528", "#E9C46A", Color("#FFF3C4"), roundi(12.0 * f_scale), Vector2(114.0, ctrl_h), 8, 1)
		else:
			btn.text = "[ONLINE]"
			_style_button(btn, "#1D4A38", "#27634B", "#143528", "#52B788", Color("#E8FFF2"), roundi(12.0 * f_scale), Vector2(114.0, ctrl_h), 8, 1)
		btn.disabled = true
	else:
		btn.disabled = false
		if is_bot:
			btn.text = "[BOT]"
			_style_button(btn, "#1B3647", "#244960", "#132733", "#4EA8DE", Color("#D8F3FF"), roundi(13.0 * f_scale), Vector2(96.0, ctrl_h), 8, 1)
		else:
			btn.text = "Humano"
			_style_button(btn, "#1D4A38", "#27634B", "#143528", "#52B788", Color("#E8FFF2"), roundi(13.0 * f_scale), Vector2(96.0, ctrl_h), 8, 1)

func _refresh_slot_color_visuals(slot_idx: int) -> void:
	var sel_c: int = _slot_color_indices[slot_idx]
	var hex_str: String = str(COLOR_OPTIONS[sel_c]["hex"])
	var t_info: Dictionary = _get_slot_team_info(slot_idx)
	var is_team: bool = not t_info.is_empty()
	if is_team:
		hex_str = str(t_info.get("hex", hex_str))
	var col: Color = Color(hex_str)
	_slot_accent_styles[slot_idx].bg_color = col
	_slot_medal_styles[slot_idx].border_color = col

	if slot_idx < _slot_swatch_rows.size() and _slot_swatch_rows[slot_idx] != null:
		_slot_swatch_rows[slot_idx].visible = not is_team
	if slot_idx < _slot_team_color_pills.size() and _slot_team_color_pills[slot_idx] != null:
		var tc_pill: Label = _slot_team_color_pills[slot_idx]
		tc_pill.visible = is_team
		if is_team:
			tc_pill.text = "Cor da Equipe: %s" % str(t_info.get("name", "Equipe"))
			tc_pill.add_theme_color_override("font_color", col.lightened(0.28))

	var swatches: Array = _slot_color_buttons[slot_idx]
	for c_i: int in range(swatches.size()):
		var sw_btn: Button = swatches[c_i] as Button
		var c_hex: String = str(COLOR_OPTIONS[c_i]["hex"])
		var is_selected: bool = (c_i == sel_c)
		var border_hex: String = "#FFFFFF" if is_selected else "#101914"
		var bw: int = 3 if is_selected else 1
		var sb: StyleBoxFlat = _make_box(c_hex, border_hex, 8, bw)
		sw_btn.add_theme_stylebox_override("normal", sb)
		sw_btn.add_theme_stylebox_override("hover", _make_box(c_hex, "#FFF2C6", 8, 2))
		sw_btn.add_theme_stylebox_override("pressed", sb)
		sw_btn.add_theme_stylebox_override("focus", sb)

func _refresh_reorder_buttons() -> void:
	var can_reorder: bool = (_net_mode != 2)
	for i: int in range(MAX_PLAYERS):
		var is_on: bool = i < _slot_active.size() and _slot_active[i]
		if i < _slot_up_btns.size() and _slot_up_btns[i] != null:
			_slot_up_btns[i].visible = can_reorder and is_on
			_slot_up_btns[i].disabled = (i <= 0)
		if i < _slot_down_btns.size() and _slot_down_btns[i] != null:
			_slot_down_btns[i].visible = can_reorder and is_on
			_slot_down_btns[i].disabled = (i >= MAX_PLAYERS - 1)

func _move_slot(slot_idx: int, delta: int) -> void:
	if _net_mode == 2 or _updating_slots:
		return
	var target_idx: int = slot_idx + delta
	if slot_idx < 0 or slot_idx >= MAX_PLAYERS or target_idx < 0 or target_idx >= MAX_PLAYERS:
		return
	_updating_slots = true
	if slot_idx < _slot_active.size() and target_idx < _slot_active.size():
		var tmp_act: bool = _slot_active[slot_idx]
		_slot_active[slot_idx] = _slot_active[target_idx]
		_slot_active[target_idx] = tmp_act
	if slot_idx < _slot_team_assignments.size() and target_idx < _slot_team_assignments.size():
		var tmp_team: int = _slot_team_assignments[slot_idx]
		_slot_team_assignments[slot_idx] = _slot_team_assignments[target_idx]
		_slot_team_assignments[target_idx] = tmp_team

	var tmp_bot: bool = _slot_is_bot[slot_idx]
	_slot_is_bot[slot_idx] = _slot_is_bot[target_idx]
	_slot_is_bot[target_idx] = tmp_bot

	var tmp_peer: int = _slot_peer_ids[slot_idx]
	_slot_peer_ids[slot_idx] = _slot_peer_ids[target_idx]
	_slot_peer_ids[target_idx] = tmp_peer

	if slot_idx < _slot_peer_statuses.size() and target_idx < _slot_peer_statuses.size():
		var tmp_st: String = _slot_peer_statuses[slot_idx]
		_slot_peer_statuses[slot_idx] = _slot_peer_statuses[target_idx]
		_slot_peer_statuses[target_idx] = tmp_st

	var tmp_pawn: int = _slot_pawn_indices[slot_idx]
	_slot_pawn_indices[slot_idx] = _slot_pawn_indices[target_idx]
	_slot_pawn_indices[target_idx] = tmp_pawn

	var tmp_col: int = _slot_color_indices[slot_idx]
	_slot_color_indices[slot_idx] = _slot_color_indices[target_idx]
	_slot_color_indices[target_idx] = tmp_col

	var tmp_name: String = _slot_name_edits[slot_idx].text
	_slot_name_edits[slot_idx].text = _slot_name_edits[target_idx].text
	_slot_name_edits[target_idx].text = tmp_name

	for idx_u: int in [slot_idx, target_idx]:
		_slot_pawn_selects[idx_u].select(_slot_pawn_indices[idx_u])
		_refresh_slot_pawn_visual(idx_u)
		_refresh_slot_type_button(idx_u)
		_refresh_slot_color_visuals(idx_u)
		if _net_mode == 1:
			_slot_name_edits[idx_u].editable = _slot_is_bot[idx_u] or (_slot_peer_ids[idx_u] == _local_peer_id)

	_refresh_team_controls()
	_refresh_visible_slots()
	_refresh_exclusive_choices()
	_updating_slots = false
	if _net_mode == 1:
		lobby_config_changed.emit()

func _refresh_slot_pawn_visual(slot_idx: int) -> void:
	var p_idx: int = clampi(_slot_pawn_indices[slot_idx], 0, PAWN_OPTIONS.size() - 1)
	var pid: String = str(PAWN_OPTIONS[p_idx]["id"])
	if _pawn_textures.has(pid):
		_slot_medal_textures[slot_idx].texture = _pawn_textures[pid]

func _is_default_human_name(name_text: String) -> bool:
	var trimmed: String = name_text.strip_edges()
	if trimmed == "":
		return true
	for i: int in range(1, MAX_PLAYERS + 1):
		if trimmed == "Jogador %d" % i or trimmed == "Gaudério %d" % i:
			return true
	return false

func _is_generic_bot_name(name_text: String) -> bool:
	var trimmed: String = name_text.strip_edges()
	return trimmed in GENERIC_BOT_NAMES

func _pick_unused_generic_bot_name(exclude_slot: int) -> String:
	var used_names: Array[String] = []
	for i: int in range(MAX_PLAYERS):
		if i == exclude_slot:
			continue
		used_names.append(_slot_name_edits[i].text.strip_edges())
	for candidate: String in GENERIC_BOT_NAMES:
		if not (candidate in used_names):
			return candidate
	return GENERIC_BOT_NAMES[exclude_slot % GENERIC_BOT_NAMES.size()]

func _toggle_slot_type(slot_idx: int) -> void:
	if _net_mode != 0:
		return
	var new_is_bot: bool = not _slot_is_bot[slot_idx]
	_slot_is_bot[slot_idx] = new_is_bot
	_slot_peer_ids[slot_idx] = 0 if new_is_bot else 1
	_refresh_slot_type_button(slot_idx)
	var current_name: String = _slot_name_edits[slot_idx].text.strip_edges()
	if new_is_bot:
		if _is_default_human_name(current_name):
			_slot_name_edits[slot_idx].text = _pick_unused_generic_bot_name(slot_idx)
	else:
		if current_name == "" or _is_generic_bot_name(current_name):
			_slot_name_edits[slot_idx].text = "Jogador %d" % (slot_idx + 1)
	_refresh_table_summary()

func _is_pawn_taken_by_other_active(slot_idx: int, pawn_idx: int) -> bool:
	for j: int in range(MAX_PLAYERS):
		if j != slot_idx and j < _slot_active.size() and _slot_active[j] and j < _slot_pawn_indices.size() and _slot_pawn_indices[j] == pawn_idx:
			return true
	return false

func _is_pawn_taken_by_other_human(slot_idx: int, pawn_idx: int) -> bool:
	for j: int in range(MAX_PLAYERS):
		if j != slot_idx and j < _slot_active.size() and _slot_active[j] and not _slot_is_bot[j] and j < _slot_pawn_indices.size() and _slot_pawn_indices[j] == pawn_idx:
			return true
	return false

func _is_color_taken_by_other_active(slot_idx: int, color_idx: int) -> bool:
	for j: int in range(MAX_PLAYERS):
		if j != slot_idx and j < _slot_active.size() and _slot_active[j] and j < _slot_color_indices.size() and _slot_color_indices[j] == color_idx:
			return true
	return false

func _is_color_taken_by_other_human(slot_idx: int, color_idx: int) -> bool:
	for j: int in range(MAX_PLAYERS):
		if j != slot_idx and j < _slot_active.size() and _slot_active[j] and not _slot_is_bot[j] and j < _slot_color_indices.size() and _slot_color_indices[j] == color_idx:
			return true
	return false

func _can_edit_slot_choices(slot_idx: int) -> bool:
	if slot_idx < 0 or slot_idx >= MAX_PLAYERS:
		return false
	var is_on: bool = slot_idx < _slot_active.size() and _slot_active[slot_idx]
	if not is_on:
		return false
	if _net_mode != 2:
		return true
	return (not _slot_is_bot[slot_idx]) and (_slot_peer_ids[slot_idx] == _local_peer_id)

func _deduplicate_active_slot_choices() -> void:
	var used_pawns: Array[int] = []
	var used_colors: Array[int] = []
	for i: int in range(MAX_PLAYERS):
		if i < _slot_active.size() and not _slot_active[i]:
			continue
		if i < _slot_pawn_indices.size():
			var p_idx: int = _slot_pawn_indices[i]
			if p_idx in used_pawns:
				for alt_p: int in range(PAWN_OPTIONS.size()):
					if not (alt_p in used_pawns):
						_assign_unique_slot_value(_slot_pawn_indices, i, alt_p)
						p_idx = alt_p
						break
			used_pawns.append(p_idx)
		if i < _slot_color_indices.size():
			var c_idx: int = _slot_color_indices[i]
			if c_idx in used_colors:
				for alt_c: int in range(COLOR_OPTIONS.size()):
					if not (alt_c in used_colors):
						_assign_unique_slot_value(_slot_color_indices, i, alt_c)
						c_idx = alt_c
						break
			used_colors.append(c_idx)
	for i: int in range(MAX_PLAYERS):
		if i < _slot_pawn_selects.size():
			_slot_pawn_selects[i].select(_slot_pawn_indices[i])
		_refresh_slot_pawn_visual(i)
		_refresh_slot_color_visuals(i)

func _assign_unique_slot_value(arr: Array[int], slot_idx: int, new_val: int) -> void:
	var old_val: int = arr[slot_idx]
	if old_val == new_val:
		return
	for other_idx: int in range(arr.size()):
		if other_idx != slot_idx and arr[other_idx] == new_val:
			arr[other_idx] = old_val
			break
	arr[slot_idx] = new_val

func _refresh_exclusive_choices() -> void:
	var online: bool = (_net_mode != 0)
	for i: int in range(MAX_PLAYERS):
		var can_edit: bool = _can_edit_slot_choices(i)
		var pawn_sel: OptionButton = _slot_pawn_selects[i]
		pawn_sel.disabled = not can_edit
		for p_i: int in range(PAWN_OPTIONS.size()):
			var base_name: String = str(PAWN_OPTIONS[p_i]["name"])
			var taken: bool = online and _is_pawn_taken_by_other_human(i, p_i)
			pawn_sel.set_item_disabled(p_i, taken)
			pawn_sel.set_item_text(p_i, ("%s (em uso)" % base_name) if taken else base_name)

		var swatches: Array = _slot_color_buttons[i]
		for c_i: int in range(swatches.size()):
			var sw_btn: Button = swatches[c_i] as Button
			var c_name: String = str(COLOR_OPTIONS[c_i]["name"])
			var taken_c: bool = online and _is_color_taken_by_other_human(i, c_i)
			sw_btn.disabled = (not can_edit) or taken_c
			sw_btn.modulate = Color(0.45, 0.45, 0.45, 0.48) if taken_c else Color.WHITE
			sw_btn.tooltip_text = ("%s (em uso)" % c_name) if taken_c else c_name

func _cycle_slot_pawn(slot_idx: int) -> void:
	if _net_mode == 2 and not _can_edit_slot_choices(slot_idx):
		return
	for step: int in range(1, PAWN_OPTIONS.size() + 1):
		var candidate: int = (_slot_pawn_indices[slot_idx] + step) % PAWN_OPTIONS.size()
		if _net_mode != 0 and _is_pawn_taken_by_other_human(slot_idx, candidate):
			continue
		_slot_pawn_selects[slot_idx].select(candidate)
		_on_slot_pawn_changed(slot_idx, candidate)
		return

func _load_saved_player_name() -> String:
	var cfg: ConfigFile = ConfigFile.new()
	if cfg.load("user://preferences.cfg") == OK:
		var saved: String = str(cfg.get_value("lobby", "player_name", "")).strip_edges()
		if saved != "":
			if saved.length() > 20:
				saved = saved.substr(0, 20)
			return saved
	return "Jogador 1"

func _save_player_name(raw_name: String) -> void:
	var clean: String = raw_name.strip_edges()
	if clean == "":
		return
	if clean.length() > 20:
		clean = clean.substr(0, 20)
	var cfg: ConfigFile = ConfigFile.new()
	var _err: Error = cfg.load("user://preferences.cfg")
	cfg.set_value("lobby", "player_name", clean)
	cfg.save("user://preferences.cfg")

func _sanitize_room_code_input(raw: String) -> String:
	var up: String = raw.strip_edges().to_upper()
	var out: String = ""
	for i: int in range(up.length()):
		var ch: String = up.substr(i, 1)
		var code_pt: int = ch.unicode_at(0)
		var is_alpha: bool = (code_pt >= 65 and code_pt <= 90)
		var is_num: bool = (code_pt >= 48 and code_pt <= 57)
		if is_alpha or is_num:
			out += ch
			if out.length() >= 6:
				break
	return out

func _sanitize_lobby_name(raw_name: String, fallback: String) -> String:
	var clean: String = raw_name.strip_edges()
	if clean == "":
		return fallback
	if clean.length() > 20:
		clean = clean.substr(0, 20)
	return clean

func _on_slot_name_committed(slot_idx: int) -> void:
	if _updating_slots or slot_idx < 0 or slot_idx >= _slot_name_edits.size():
		return
	var fallback: String = _pick_unused_generic_bot_name(slot_idx) if _slot_is_bot[slot_idx] else ("Jogador %d" % (slot_idx + 1))
	var clean: String = _sanitize_lobby_name(_slot_name_edits[slot_idx].text, fallback)
	_slot_name_edits[slot_idx].text = clean
	if not _slot_is_bot[slot_idx] and (slot_idx == 0 or _slot_peer_ids[slot_idx] == _local_peer_id):
		_save_player_name(clean)
	if _net_mode == 2:
		if not _can_edit_slot_choices(slot_idx):
			return
		lobby_slot_pref_requested.emit(_slot_pawn_indices[slot_idx], _slot_color_indices[slot_idx], clean)
	elif _net_mode == 1:
		if slot_idx == 0 and _p2p_name_edit != null:
			_p2p_name_edit.text = clean
		if slot_idx == 0 and _web_name_edit != null:
			_web_name_edit.text = clean
		lobby_config_changed.emit()

func _on_slot_pawn_changed(slot_idx: int, new_pawn_idx: int) -> void:
	if _updating_slots:
		return
	var clamped_p: int = clampi(new_pawn_idx, 0, PAWN_OPTIONS.size() - 1)
	if _net_mode == 2:
		if not _can_edit_slot_choices(slot_idx) or _is_pawn_taken_by_other_human(slot_idx, clamped_p):
			_updating_slots = true
			_slot_pawn_selects[slot_idx].select(_slot_pawn_indices[slot_idx])
			_updating_slots = false
			return
		_updating_slots = true
		_slot_pawn_indices[slot_idx] = clamped_p
		_refresh_slot_pawn_visual(slot_idx)
		_refresh_exclusive_choices()
		_updating_slots = false
		var cur_n: String = _slot_name_edits[slot_idx].text.strip_edges() if slot_idx < _slot_name_edits.size() else ""
		lobby_slot_pref_requested.emit(clamped_p, _slot_color_indices[slot_idx], cur_n)
		return

	if _net_mode == 1 and _is_pawn_taken_by_other_human(slot_idx, clamped_p):
		_updating_slots = true
		_slot_pawn_selects[slot_idx].select(_slot_pawn_indices[slot_idx])
		_updating_slots = false
		return

	var old_pawn_idx: int = _slot_pawn_indices[slot_idx]
	if old_pawn_idx == clamped_p:
		return

	_updating_slots = true
	for other_idx: int in range(MAX_PLAYERS):
		if other_idx != slot_idx and _slot_pawn_indices[other_idx] == clamped_p:
			_slot_pawn_indices[other_idx] = old_pawn_idx
			_slot_pawn_selects[other_idx].select(old_pawn_idx)
			_refresh_slot_pawn_visual(other_idx)
			break
	_slot_pawn_indices[slot_idx] = clamped_p
	_refresh_slot_pawn_visual(slot_idx)
	_refresh_exclusive_choices()
	_updating_slots = false
	if _net_mode == 1:
		lobby_config_changed.emit()

func _on_slot_color_changed(slot_idx: int, new_color_idx: int) -> void:
	if _updating_slots:
		return
	var clamped_c: int = clampi(new_color_idx, 0, COLOR_OPTIONS.size() - 1)
	if _net_mode == 2:
		if not _can_edit_slot_choices(slot_idx) or _is_color_taken_by_other_human(slot_idx, clamped_c):
			return
		_updating_slots = true
		_slot_color_indices[slot_idx] = clamped_c
		_refresh_slot_color_visuals(slot_idx)
		_refresh_exclusive_choices()
		_updating_slots = false
		var cur_nc: String = _slot_name_edits[slot_idx].text.strip_edges() if slot_idx < _slot_name_edits.size() else ""
		lobby_slot_pref_requested.emit(_slot_pawn_indices[slot_idx], clamped_c, cur_nc)
		return

	if _net_mode == 1 and _is_color_taken_by_other_human(slot_idx, clamped_c):
		return

	var old_color_idx: int = _slot_color_indices[slot_idx]
	if old_color_idx == clamped_c:
		return

	_updating_slots = true
	for other_idx: int in range(MAX_PLAYERS):
		if other_idx != slot_idx and _slot_color_indices[other_idx] == clamped_c:
			_slot_color_indices[other_idx] = old_color_idx
			_refresh_slot_color_visuals(other_idx)
			break
	_slot_color_indices[slot_idx] = clamped_c
	_refresh_slot_color_visuals(slot_idx)
	_refresh_exclusive_choices()
	_updating_slots = false
	if _net_mode == 1:
		lobby_config_changed.emit()

func apply_remote_peer_selection(sender_peer_id: int, pawn_idx: int, color_idx: int, player_name: String = "") -> bool:
	if _net_mode != 1:
		return false
	var target_slot: int = -1
	for i: int in range(MAX_PLAYERS):
		if i < _slot_active.size() and not _slot_active[i]:
			continue
		if not _slot_is_bot[i] and _slot_peer_ids[i] == sender_peer_id:
			target_slot = i
			break
	if target_slot < 0:
		return false

	var changed: bool = false
	var safe_p: int = clampi(pawn_idx, 0, PAWN_OPTIONS.size() - 1)
	var safe_c: int = clampi(color_idx, 0, COLOR_OPTIONS.size() - 1)
	_updating_slots = true
	if safe_p != _slot_pawn_indices[target_slot] and not _is_pawn_taken_by_other_human(target_slot, safe_p):
		_assign_unique_slot_value(_slot_pawn_indices, target_slot, safe_p)
		_slot_pawn_selects[target_slot].select(_slot_pawn_indices[target_slot])
		_refresh_slot_pawn_visual(target_slot)
		changed = true
	if safe_c != _slot_color_indices[target_slot] and not _is_color_taken_by_other_human(target_slot, safe_c):
		_assign_unique_slot_value(_slot_color_indices, target_slot, safe_c)
		_refresh_slot_color_visuals(target_slot)
		changed = true
	_deduplicate_active_slot_choices()
	var clean_name: String = player_name.strip_edges()
	if clean_name != "":
		if clean_name.length() > 20:
			clean_name = clean_name.substr(0, 20)
		if target_slot < _slot_name_edits.size() and _slot_name_edits[target_slot].text != clean_name:
			_slot_name_edits[target_slot].text = clean_name
			changed = true
	_refresh_exclusive_choices()
	_updating_slots = false
	return changed

func _on_start_pressed() -> void:
	if _net_mode == 2:
		return
	var active_indices: Array[int] = _get_active_slot_indices()
	if active_indices.size() < MIN_PLAYERS:
		_error_label.text = "Ative pelo menos %d estanceiros para iniciar a partida." % MIN_PLAYERS
		return

	if _team_mode == "2v2":
		if active_indices.size() != 4:
			_error_label.text = "O formato 2x2 exige exatamente 4 estanceiros ativos."
			return
	elif _team_mode == "3v3" or _team_mode == "2v2v2":
		if active_indices.size() != 6:
			_error_label.text = "O formato %s exige exatamente 6 estanceiros ativos." % _team_mode.replace("v", "x")
			return

	var configs: Array[Dictionary] = []
	var used_pawns: Array[String] = []
	var team_counts: Dictionary[int, int] = {}

	for i: int in active_indices:
		var is_bot: bool = _slot_is_bot[i]
		var peer_id: int = 0 if is_bot else (_slot_peer_ids[i] if i < _slot_peer_ids.size() else 1)
		var player_name: String = _slot_name_edits[i].text.strip_edges()
		if player_name == "":
			player_name = _pick_unused_generic_bot_name(i) if is_bot else ("Jogador %d" % (i + 1))
			_slot_name_edits[i].text = player_name

		var pawn_idx: int = clampi(_slot_pawn_indices[i], 0, PAWN_OPTIONS.size() - 1)
		var pawn_data: Dictionary = PAWN_OPTIONS[pawn_idx]
		var pawn_id: String = str(pawn_data["id"])
		if pawn_id in used_pawns:
			_error_label.text = "Cada jogador ativo deve escolher um peão gaúcho exclusivo."
			return
		used_pawns.append(pawn_id)

		var color_idx: int = clampi(_slot_color_indices[i], 0, COLOR_OPTIONS.size() - 1)
		var color_hex: String = str(COLOR_OPTIONS[color_idx]["hex"])
		var t_info: Dictionary = _get_slot_team_info(i)
		var team_id_val: int = int(t_info.get("id", -1))
		var team_name_val: String = str(t_info.get("name", ""))
		var team_hex_val: String = str(t_info.get("hex", ""))
		if team_hex_val != "":
			color_hex = team_hex_val
		if _team_mode != "ffa" and team_id_val >= 0:
			team_counts[team_id_val] = int(team_counts.get(team_id_val, 0)) + 1

		configs.append({
			"name": player_name,
			"is_bot": is_bot,
			"peer_id": peer_id,
			"pawn_id": pawn_id,
			"pawn_name": str(pawn_data["name"]),
			"pawn_code": str(pawn_data["code"]),
			"color_hex": color_hex,
			"team_id": team_id_val,
			"team_name": team_name_val,
			"team_color_hex": team_hex_val
		})

	if _team_mode == "2v2":
		if int(team_counts.get(0, 0)) != 2 or int(team_counts.get(1, 0)) != 2:
			_error_label.text = "Em 2x2 cada equipe deve ter exatamente 2 estanceiros (toque nas tags de equipe)."
			return
	elif _team_mode == "3v3":
		if int(team_counts.get(0, 0)) != 3 or int(team_counts.get(1, 0)) != 3:
			_error_label.text = "Em 3x3 cada equipe deve ter exatamente 3 estanceiros (toque nas tags de equipe)."
			return
	elif _team_mode == "2v2v2":
		if int(team_counts.get(0, 0)) != 2 or int(team_counts.get(1, 0)) != 2 or int(team_counts.get(2, 0)) != 2:
			_error_label.text = "Em 2x2x2 cada uma das 3 equipes deve ter 2 estanceiros."
			return

	if _net_mode == 1:
		for i: int in active_indices:
			if not _slot_is_bot[i] and i < _slot_peer_statuses.size() and _slot_peer_statuses[i] == "connecting":
				_error_label.text = "Aguarde os convidados concluírem a conexão online antes de iniciar."
				return

	_error_label.text = ""
	close_screen()
	start_match_requested.emit(configs)

# --- Controle do Fluxo em 3 Etapas & UI P2P (Local | P2P LAN ENet | Servidor Web WebRTC) ---

func _on_step_pill_pressed(step_idx: int) -> void:
	if _net_mode == 2 and step_idx < 2:
		return
	_set_wizard_step(step_idx)

func _set_wizard_step(step_idx: int) -> void:
	if _net_mode == 2:
		_wizard_step = 2
	else:
		_wizard_step = clampi(step_idx, 0, 2)
	_refresh_wizard_ui()

func try_navigate_back() -> bool:
	if not visible:
		return false
	if _rule_help_overlay != null and _rule_help_overlay.visible:
		hide_rule_help_modal()
		return true
	if _puzzle_hub_overlay != null and _puzzle_hub_overlay.visible:
		hide_puzzle_hub()
		return true
	if _net_mode == 2 or _wizard_step <= 0:
		return false
	_set_wizard_step(_wizard_step - 1)
	return true

func _set_net_intent(intent_id: String) -> void:
	if _net_mode != 0:
		return
	_net_intent = "join" if intent_id == "join" else "host"
	_refresh_wizard_ui()

func _refresh_wizard_ui() -> void:
	var f_scale: float = 1.18 if _is_touch_mode else 1.0
	var pill_h: float = 38.0 if _is_touch_mode else 34.0
	var pill_fs: int = roundi(12.5 * f_scale)
	var pill_w: float = 0.0 if _is_touch_mode else 230.0
	var is_guest: bool = (_net_mode == 2)
	var is_online: bool = (_net_mode != 0)
	if is_guest:
		_wizard_step = 2

	if _step1_panel != null:
		_step1_panel.visible = (_wizard_step == 0)
	if _step2_panel != null:
		_step2_panel.visible = (_wizard_step == 1)
	if _step3_panel != null:
		_step3_panel.visible = (_wizard_step == 2)

	for i: int in range(_step_pill_btns.size()):
		var sb: Button = _step_pill_btns[i]
		if sb == null:
			continue
		var active_s: bool = (i == _wizard_step)
		var locked_guest: bool = is_guest and (i < 2)
		sb.disabled = locked_guest
		if active_s:
			_style_button(sb, UIStyleTokens.DS_SURFACE_HIGH, "#2C4434", "#1A2D22", UIStyleTokens.DS_PRIMARY, Color(UIStyleTokens.DS_ON_SURFACE), pill_fs, Vector2(pill_w, pill_h), 6, 2)
		elif locked_guest:
			_style_button(sb, "#101814", "#101814", "#101814", "#223029", Color("#5B7065"), pill_fs, Vector2(pill_w, pill_h), 6, 1)
		else:
			_style_button(sb, UIStyleTokens.DS_SURFACE_LOW, UIStyleTokens.DS_SURFACE_HIGH, "#17261C", UIStyleTokens.DS_OUTLINE, Color(UIStyleTokens.DS_ON_SURFACE_VARIANT), pill_fs, Vector2(pill_w, pill_h), 6, 1)

	var is_local_tab: bool = (_active_mode_tab == MODE_TAB_LOCAL)
	if _net_intent_panel != null:
		_net_intent_panel.visible = (not is_local_tab) and (not is_online)
	var intent_h: float = 40.0 if _is_touch_mode else 34.0
	var intent_fs: int = roundi(13.0 * f_scale)
	if _btn_intent_host != null:
		if _net_intent == "host":
			_style_button(_btn_intent_host, "#225742", "#2B7055", "#194030", "#7BF1A8", Color("#E9FFF2"), intent_fs, Vector2(190.0, intent_h), 9, 2)
		else:
			_style_button(_btn_intent_host, "#15211B", "#1E2E26", "#101914", "#2B4035", Color("#9FB8AA"), intent_fs, Vector2(190.0, intent_h), 9, 1)
		_btn_intent_host.disabled = is_online
	if _btn_intent_join != null:
		if _net_intent == "join":
			_style_button(_btn_intent_join, "#1A3E54", "#235370", "#132D3D", "#4EA8DE", Color("#E4F6FF"), intent_fs, Vector2(215.0, intent_h), 9, 2)
		else:
			_style_button(_btn_intent_join, "#15211B", "#1E2E26", "#101914", "#2B4035", Color("#9FB8AA"), intent_fs, Vector2(215.0, intent_h), 9, 1)
		_btn_intent_join.disabled = is_online

	# Somente Local ou HOST veem configurações da partida; convidado nunca vê ajustes do HOST
	var show_host_cfg: bool = is_local_tab or (_net_mode == 1) or ((not is_online) and (_net_intent == "host"))
	if _host_config_box != null:
		_host_config_box.visible = show_host_cfg and (not is_guest)

	if _p2p_ip_lbl != null:
		_p2p_ip_lbl.visible = (_net_intent == "join") and (not is_online)
	if _p2p_ip_edit != null:
		_p2p_ip_edit.visible = (_net_intent == "join") and (not is_online)
	if _btn_host != null:
		_btn_host.visible = (not is_online) and (_net_intent == "host")
	if _btn_join != null:
		_btn_join.visible = (not is_online) and (_net_intent == "join")

	if _web_code_lbl != null:
		_web_code_lbl.visible = (_net_intent == "join") or is_online
	if _web_code_edit != null:
		_web_code_edit.visible = (_net_intent == "join") or is_online
	if _btn_web_host != null:
		_btn_web_host.visible = (not is_online) and (_net_intent == "host")
	if _btn_web_join != null:
		_btn_web_join.visible = (not is_online) and (_net_intent == "join")

	if _btn_step2_next != null:
		var can_step3: bool = is_local_tab or (is_online and _net_session_ready)
		_btn_step2_next.visible = can_step3

	if _btn_step3_back != null:
		_btn_step3_back.visible = not is_guest
	if _step3_room_banner != null:
		_step3_room_banner.visible = is_online
		if is_online and _step3_room_label != null:
			var t_lbl: String = "Servidor Web (Relay WSS)" if _net_transport == 2 else "P2P LAN (ENet)"
			var r_lbl: String = "HOST • Configure a ordem dos estanceiros e inicie!" if _net_mode == 1 else "CONVIDADO • Escolha seu peão e aguarde o Host iniciar..."
			var code_seg: String = ""
			if _web_room_code != "":
				code_seg = "  •  Sala: %s" % _web_room_code
			elif _net_transport == 1 and _lan_endpoint != "":
				code_seg = "  •  LAN: %s" % _lan_endpoint
			_step3_room_label.text = "%s%s  •  %s" % [t_lbl, code_seg, r_lbl]
	if _btn_step3_copy != null:
		var can_copy: bool = is_online and (_web_room_code != "" or (_net_transport == 1 and _net_mode == 1 and _lan_endpoint != ""))
		_btn_step3_copy.visible = can_copy
		if _web_room_code == "" and _net_transport == 1 and _btn_step3_copy.text != "Copiado!":
			_btn_step3_copy.text = "Copiar IP"
	if _btn_step3_leave != null:
		_btn_step3_leave.visible = is_online

	_refresh_reorder_buttons()

func _set_mode_tab(target_tab: int) -> void:
	if target_tab == MODE_TAB_ENET and OS.has_feature("web"):
		return
	if target_tab != _active_mode_tab and _net_mode != 0:
		disconnect_network_requested.emit()
	_active_mode_tab = target_tab
	_refresh_mode_tabs()
	_refresh_wizard_ui()
	if _active_mode_tab == MODE_TAB_WEBRTC:
		var sig_url: String = _web_sig_url_edit.text.strip_edges() if _web_sig_url_edit != null else "wss://magnata-do-pampa-signaling.onrender.com"
		web_tab_opened.emit(sig_url)

func _refresh_mode_tabs() -> void:
	var f_scale: float = 1.18 if _is_touch_mode else 1.0
	var card_sz: Vector2 = Vector2(280.0, 92.0) if _is_touch_mode else Vector2(268.0, 96.0)
	var tab_fs: int = roundi(14.0 * f_scale)
	if _btn_mode_local != null:
		if _active_mode_tab == MODE_TAB_LOCAL:
			_style_button(_btn_mode_local, "#234938", "#2C5C47", "#1A372A", "#E9C46A", Color("#FFF6D6"), tab_fs, card_sz, 12, 2)
		else:
			_style_button(_btn_mode_local, "#15211B", "#1E2E26", "#101914", "#2B4035", Color("#A7BDB0"), tab_fs, card_sz, 12, 1)
	if _btn_mode_p2p != null:
		if _active_mode_tab == MODE_TAB_ENET:
			_style_button(_btn_mode_p2p, "#1B4236", "#255949", "#132E26", "#52B788", Color("#E8FFF2"), tab_fs, card_sz, 12, 2)
		else:
			_style_button(_btn_mode_p2p, "#15211B", "#1E2E26", "#101914", "#2B4035", Color("#A7BDB0"), tab_fs, card_sz, 12, 1)
	if _btn_mode_web != null:
		if _active_mode_tab == MODE_TAB_WEBRTC:
			_style_button(_btn_mode_web, "#1A3E4C", "#235366", "#132D38", "#4EA8DE", Color("#E4F6FF"), tab_fs, card_sz, 12, 2)
		else:
			_style_button(_btn_mode_web, "#15211B", "#1E2E26", "#101914", "#2B4035", Color("#A7BDB0"), tab_fs, card_sz, 12, 1)
	if _btn_mode_puzzles != null:
		_style_button(_btn_mode_puzzles, "#231B16", "#33251D", "#1A1412", "#B86B35", Color("#F5D06F"), tab_fs, card_sz, 12, 2)
	if _p2p_panel != null:
		_p2p_panel.visible = (_active_mode_tab == MODE_TAB_ENET)
	if _web_panel != null:
		_web_panel.visible = (_active_mode_tab == MODE_TAB_WEBRTC)

func _parse_p2p_port() -> int:
	var raw: String = _p2p_port_edit.text.strip_edges() if _p2p_port_edit != null else "7777"
	if not raw.is_valid_int():
		return 7777
	return clampi(int(raw), 1024, 65535)

func _collect_turn_config() -> Dictionary:
	return {}

func _on_host_pressed() -> void:
	_error_label.text = ""
	var pname: String = _p2p_name_edit.text.strip_edges() if _p2p_name_edit != null else "Anfitrião"
	if pname == "":
		pname = "Anfitrião"
		if _p2p_name_edit != null:
			_p2p_name_edit.text = pname
	_save_player_name(pname)
	var port: int = _parse_p2p_port()
	if _p2p_port_edit != null:
		_p2p_port_edit.text = str(port)
	host_room_requested.emit(port, pname)

func _on_join_pressed() -> void:
	_error_label.text = ""
	var pname: String = _p2p_name_edit.text.strip_edges() if _p2p_name_edit != null else "Estanceiro"
	if pname == "":
		pname = "Estanceiro"
		if _p2p_name_edit != null:
			_p2p_name_edit.text = pname
	_save_player_name(pname)
	var ip_str: String = _p2p_ip_edit.text.strip_edges() if _p2p_ip_edit != null else "127.0.0.1"
	if ip_str == "":
		ip_str = "127.0.0.1"
		if _p2p_ip_edit != null:
			_p2p_ip_edit.text = ip_str
	var port: int = _parse_p2p_port()
	if _p2p_port_edit != null:
		_p2p_port_edit.text = str(port)
	join_room_requested.emit(ip_str, port, pname)

func _on_web_host_pressed() -> void:
	_error_label.text = ""
	var pname: String = _web_name_edit.text.strip_edges() if _web_name_edit != null else "Anfitrião"
	if pname == "":
		pname = "Anfitrião"
		if _web_name_edit != null:
			_web_name_edit.text = pname
	_save_player_name(pname)
	var sig_url: String = _web_sig_url_edit.text.strip_edges() if _web_sig_url_edit != null else "wss://magnata-do-pampa-signaling.onrender.com"
	if sig_url == "":
		sig_url = "wss://magnata-do-pampa-signaling.onrender.com"
		if _web_sig_url_edit != null:
			_web_sig_url_edit.text = sig_url
	host_web_room_requested.emit(sig_url, pname, _collect_turn_config())

func _on_web_join_pressed() -> void:
	_error_label.text = ""
	var pname: String = _web_name_edit.text.strip_edges() if _web_name_edit != null else "Estanceiro"
	if pname == "":
		pname = "Estanceiro"
		if _web_name_edit != null:
			_web_name_edit.text = pname
	_save_player_name(pname)
	var code: String = _sanitize_room_code_input(_web_code_edit.text if _web_code_edit != null else "")
	if _web_code_edit != null:
		_web_code_edit.text = code
	if code.length() < 4:
		show_network_error("Digite o Código da Sala compartilhado pelo Host (ex.: P7K4M2).")
		return
	var sig_url: String = _web_sig_url_edit.text.strip_edges() if _web_sig_url_edit != null else "wss://magnata-do-pampa-signaling.onrender.com"
	if sig_url == "":
		sig_url = "wss://magnata-do-pampa-signaling.onrender.com"
		if _web_sig_url_edit != null:
			_web_sig_url_edit.text = sig_url
	join_web_room_requested.emit(sig_url, code, pname, _collect_turn_config())

func _on_web_copy_code_pressed() -> void:
	var copy_payload: String = _web_room_code if _web_room_code != "" else (_lan_endpoint if _net_transport == 1 else "")
	if copy_payload == "":
		return
	DisplayServer.clipboard_set(copy_payload)
	if _btn_web_copy != null:
		_btn_web_copy.text = "Copiado!"
	if _btn_step3_copy != null:
		_btn_step3_copy.text = "Copiado!"
	if _web_room_code != "" and _web_status_label != null:
		_web_status_label.text = "Código %s copiado! Envie para até 5 convidados entrarem na mesa." % _web_room_code
		_web_status_label.add_theme_color_override("font_color", Color("#F5D06F"))
	elif _lan_endpoint != "" and _p2p_status_label != null:
		_p2p_status_label.text = "Endereço LAN %s copiado para a área de transferência!" % _lan_endpoint
		_p2p_status_label.add_theme_color_override("font_color", Color("#F5D06F"))

func _on_turn_toggle_pressed() -> void:
	if _web_turn_row == null:
		return
	_web_turn_row.visible = false

func _on_disconnect_pressed() -> void:
	_error_label.text = ""
	disconnect_network_requested.emit()

func set_web_room_code(room_code: String) -> void:
	_web_room_code = _sanitize_room_code_input(room_code)
	if _web_code_edit != null and _web_room_code != "":
		_web_code_edit.text = _web_room_code
	if _btn_web_copy != null:
		_btn_web_copy.visible = (_web_room_code != "")
		_btn_web_copy.text = "Copiar Código"
	if _btn_step3_copy != null:
		_btn_step3_copy.text = "Copiar Código" if _web_room_code != "" else "Copiar IP"

func set_prewarm_status(state: String, detail: String) -> void:
	if _net_mode != 0 or _web_status_label == null:
		return
	_web_status_label.text = detail
	if state == "ready":
		_web_status_label.add_theme_color_override("font_color", Color("#7BF1A8"))
	elif state == "warming":
		_web_status_label.add_theme_color_override("font_color", Color("#F5D06F"))
	elif state == "error":
		_web_status_label.add_theme_color_override("font_color", Color("#FF9999"))
	else:
		_web_status_label.add_theme_color_override("font_color", Color("#9ED8F5"))

func show_network_error(message: String) -> void:
	if _error_label != null:
		_error_label.text = message
	if _p2p_status_label != null and message != "" and _active_mode_tab == MODE_TAB_ENET:
		_p2p_status_label.text = message
		_p2p_status_label.add_theme_color_override("font_color", Color("#FF9999"))
	if _web_status_label != null and message != "" and _active_mode_tab == MODE_TAB_WEBRTC:
		_web_status_label.text = message
		_web_status_label.add_theme_color_override("font_color", Color("#FF9999"))

func set_network_status(mode: int, status_text: String, connected_peers: Array[Dictionary], local_peer_id: int, transport_mode: int = 0, session_ready: bool = true, lan_endpoint: String = "") -> void:
	var prev_mode: int = _net_mode
	var prev_ready: bool = _net_session_ready
	_net_mode = mode
	_net_transport = transport_mode
	_net_session_ready = true if mode == 0 else session_ready
	_lan_endpoint = lan_endpoint if mode != 0 else ""
	_local_peer_id = local_peer_id
	_connected_peers = connected_peers.duplicate(true)
	if mode != 0:
		if transport_mode == 2:
			_active_mode_tab = MODE_TAB_WEBRTC
		elif transport_mode == 1:
			_active_mode_tab = MODE_TAB_ENET
		if mode == 2:
			_net_intent = "join"
			if _net_session_ready:
				_wizard_step = 2
		elif mode == 1:
			_net_intent = "host"
			if _net_session_ready and (prev_mode == 0 or not prev_ready):
				_wizard_step = 2
	_refresh_mode_tabs()
	_refresh_wizard_ui()

	var st_col: Color = Color("#9FD9BE")
	if mode == 1:
		st_col = Color("#7BF1A8") if _net_session_ready else Color("#F5D06F")
	elif mode == 2:
		st_col = Color("#8CE0FF") if _net_session_ready else Color("#F5D06F")

	if _p2p_status_label != null and (_active_mode_tab == MODE_TAB_ENET or mode == 0):
		_p2p_status_label.text = status_text
		_p2p_status_label.add_theme_color_override("font_color", st_col)
	if _web_status_label != null and (_active_mode_tab == MODE_TAB_WEBRTC or mode == 0):
		_web_status_label.text = status_text
		_web_status_label.add_theme_color_override("font_color", st_col)

	var is_online: bool = (mode != 0)
	if _btn_host != null:
		_btn_host.disabled = is_online
	if _btn_join != null:
		_btn_join.disabled = is_online
	if _btn_disconnect != null:
		_btn_disconnect.visible = is_online
		_btn_disconnect.text = "Desconectar" if _net_session_ready else "Cancelar"
	if _p2p_name_edit != null:
		_p2p_name_edit.editable = not is_online
	if _p2p_ip_edit != null:
		_p2p_ip_edit.editable = not is_online
	if _p2p_port_edit != null:
		_p2p_port_edit.editable = not is_online

	if _btn_web_host != null:
		_btn_web_host.disabled = is_online
	if _btn_web_join != null:
		_btn_web_join.disabled = is_online
	if _btn_web_disconnect != null:
		_btn_web_disconnect.visible = is_online
		_btn_web_disconnect.text = "Desconectar" if _net_session_ready else "Cancelar"
	if _btn_web_copy != null:
		_btn_web_copy.visible = is_online and _web_room_code != ""
	if _btn_step3_copy != null:
		_btn_step3_copy.text = "Copiar Código" if _web_room_code != "" else "Copiar IP"
	if _web_name_edit != null:
		_web_name_edit.editable = not is_online
	if _web_code_edit != null:
		_web_code_edit.editable = not is_online
	if _web_sig_url_edit != null:
		_web_sig_url_edit.editable = not is_online
	if _web_turn_url_edit != null:
		_web_turn_url_edit.editable = not is_online
	if _web_turn_user_edit != null:
		_web_turn_user_edit.editable = not is_online
	if _web_turn_pass_edit != null:
		_web_turn_pass_edit.editable = not is_online

	for qb: Button in _quick_buttons:
		qb.disabled = is_online

	if mode == 1:
		_sync_host_slots_with_peers()
	elif mode == 0:
		_web_room_code = ""
		_lan_endpoint = ""
		if _btn_web_copy != null:
			_btn_web_copy.visible = false
		if _btn_step3_copy != null:
			_btn_step3_copy.visible = false
		for i: int in range(MAX_PLAYERS):
			_slot_peer_ids[i] = 0 if _slot_is_bot[i] else 1
			if i < _slot_peer_statuses.size():
				_slot_peer_statuses[i] = "connected"
			_slot_name_edits[i].editable = (i < _slot_active.size() and _slot_active[i])
			_slot_pawn_selects[i].disabled = false
			for sw_var: Variant in _slot_color_buttons[i]:
				(sw_var as Button).disabled = false
			_refresh_slot_type_button(i)
		for cb: Button in _count_buttons:
			cb.disabled = false
		for tb: Button in [_btn_team_ffa, _btn_team_2v2, _btn_team_3v3, _btn_team_2v2v2, _btn_team_theme]:
			if tb != null:
				tb.disabled = false
		_refresh_count_buttons()
		_refresh_visible_slots()
		_refresh_team_controls()
		_refresh_exclusive_choices()

	_refresh_wizard_ui()
	_refresh_start_cta_for_network()

func _sync_host_slots_with_peers() -> void:
	var peer_count: int = mini(MAX_PLAYERS, _connected_peers.size())
	if peer_count > _get_active_slot_count():
		_force_active_count_for_team(clampi(peer_count, MIN_PLAYERS, MAX_PLAYERS))
	_refresh_count_buttons()
	_refresh_visible_slots()

	var peer_map: Dictionary[int, Dictionary] = {}
	var peer_order_ids: Array[int] = []
	for pd: Dictionary in _connected_peers:
		var pid: int = int(pd.get("peer_id", 0))
		if pid <= 0 or peer_map.has(pid):
			continue
		peer_map[pid] = pd
		peer_order_ids.append(pid)

	var assigned_peers: Dictionary[int, bool] = {}
	for i: int in range(MAX_PLAYERS):
		var is_on: bool = i < _slot_active.size() and _slot_active[i]
		var cur_pid: int = _slot_peer_ids[i]
		if is_on and not _slot_is_bot[i] and cur_pid > 0 and peer_map.has(cur_pid) and not assigned_peers.has(cur_pid):
			assigned_peers[cur_pid] = true
			var pd_keep: Dictionary = peer_map[cur_pid]
			if i < _slot_peer_statuses.size():
				_slot_peer_statuses[i] = str(pd_keep.get("status", "connected"))
			if not _slot_name_edits[i].has_focus():
				_slot_name_edits[i].text = str(pd_keep.get("name", "Jogador %d" % (i + 1)))
			_slot_name_edits[i].editable = (cur_pid == 1)
		else:
			_slot_is_bot[i] = true
			_slot_peer_ids[i] = 0
			if i < _slot_peer_statuses.size():
				_slot_peer_statuses[i] = "connected"
			var cur_n: String = _slot_name_edits[i].text.strip_edges()
			if cur_n == "" or _is_default_human_name(cur_n):
				_slot_name_edits[i].text = _pick_unused_generic_bot_name(i)
			_slot_name_edits[i].editable = is_on

	for pid_new: int in peer_order_ids:
		if assigned_peers.has(pid_new):
			continue
		for slot_i: int in range(MAX_PLAYERS):
			if slot_i < _slot_active.size() and _slot_active[slot_i] and _slot_is_bot[slot_i]:
				var pd_new: Dictionary = peer_map[pid_new]
				_slot_is_bot[slot_i] = false
				_slot_peer_ids[slot_i] = pid_new
				if slot_i < _slot_peer_statuses.size():
					_slot_peer_statuses[slot_i] = str(pd_new.get("status", "connected"))
				_slot_name_edits[slot_i].text = str(pd_new.get("name", "Jogador %d" % (slot_i + 1)))
				_slot_name_edits[slot_i].editable = (pid_new == 1)
				assigned_peers[pid_new] = true
				break

	_refresh_visible_slots()
	_deduplicate_active_slot_choices()
	_refresh_exclusive_choices()

	for idx: int in range(_count_buttons.size()):
		var n: int = MIN_PLAYERS + idx
		_count_buttons[idx].disabled = (n < peer_count)
	if _btn_count_minus != null:
		_btn_count_minus.disabled = (_get_active_slot_count() <= maxi(MIN_PLAYERS, peer_count))

func _refresh_start_cta_for_network() -> void:
	if _btn_start == null:
		return
	if _net_mode == 2:
		_btn_start.text = "Aguardando Host iniciar..."
		_btn_start.disabled = true
	elif _net_mode == 1:
		_btn_start.text = "Iniciar Partida Web" if _net_transport == 2 else "Iniciar Partida Online"
		_btn_start.disabled = false
	else:
		_btn_start.text = "Iniciar Partida"
		_btn_start.disabled = false

func get_lobby_snapshot_for_network() -> Dictionary:
	var slots: Array[Dictionary] = []
	for i: int in range(MAX_PLAYERS):
		var is_on: bool = i < _slot_active.size() and _slot_active[i]
		var t_info: Dictionary = _get_slot_team_info(i)
		slots.append({
			"slot_index": i,
			"active": is_on,
			"name": _slot_name_edits[i].text.strip_edges(),
			"is_bot": _slot_is_bot[i],
			"peer_id": _slot_peer_ids[i],
			"status": _slot_peer_statuses[i] if i < _slot_peer_statuses.size() else "connected",
			"pawn_idx": _slot_pawn_indices[i],
			"color_idx": _slot_color_indices[i],
			"team_slot_idx": _slot_team_assignments[i] if i < _slot_team_assignments.size() else (i % 2),
			"team_id": int(t_info.get("id", -1)),
			"team_name": str(t_info.get("name", "")),
			"team_color_hex": str(t_info.get("hex", ""))
		})
	return {
		"player_count": _get_active_slot_count(),
		"active_slots": _slot_active.duplicate(),
		"slot_teams": _slot_team_assignments.duplicate(),
		"team_mode": _team_mode,
		"team_preset_idx": _team_preset_idx,
		"rules_mode": _rules_mode,
		"dynamic_options": get_dynamic_options(),
		"house_rules": get_house_rules(),
		"room_code": _web_room_code,
		"slots": slots
	}

func apply_remote_lobby_snapshot(lobby_data: Dictionary, local_peer_id: int) -> void:
	_local_peer_id = local_peer_id
	_updating_slots = true
	var synced_code: String = str(lobby_data.get("room_code", "")).strip_edges().to_upper()
	if synced_code != "":
		set_web_room_code(synced_code)
	if lobby_data.has("rules_mode"):
		var rm: String = str(lobby_data.get("rules_mode", "dynamic"))
		_rules_mode = rm if (rm == "classic" or rm == "express" or rm == "dynamic") else "dynamic"
	if lobby_data.has("dynamic_options") and lobby_data["dynamic_options"] is Dictionary:
		set_dynamic_options(lobby_data["dynamic_options"] as Dictionary, false)
	if lobby_data.has("house_rules") and lobby_data["house_rules"] is Dictionary:
		set_house_rules(lobby_data["house_rules"] as Dictionary, false)
	_refresh_rules_mode_buttons()
	_refresh_dynamic_options_ui()
	var tm: String = str(lobby_data.get("team_mode", "ffa"))
	_team_mode = tm if (tm == "2v2" or tm == "3v3" or tm == "2v2v2") else "ffa"
	_team_preset_idx = posmod(int(lobby_data.get("team_preset_idx", 0)), TEAM_PRESETS.size())
	_player_count = clampi(int(lobby_data.get("player_count", 2)), MIN_PLAYERS, MAX_PLAYERS)

	var raw_active: Variant = lobby_data.get("active_slots", [])
	if raw_active is Array and (raw_active as Array).size() >= MAX_PLAYERS:
		for i: int in range(MAX_PLAYERS):
			if i < _slot_active.size():
				_slot_active[i] = bool((raw_active as Array)[i])
	else:
		for i: int in range(MAX_PLAYERS):
			if i < _slot_active.size():
				_slot_active[i] = (i < _player_count)

	var raw_teams: Variant = lobby_data.get("slot_teams", [])
	if raw_teams is Array:
		for i: int in range(mini(MAX_PLAYERS, (raw_teams as Array).size())):
			_slot_team_assignments[i] = int((raw_teams as Array)[i])

	var raw_slots: Variant = lobby_data.get("slots", [])
	if raw_slots is Array:
		var s_arr: Array = raw_slots
		for i: int in range(mini(MAX_PLAYERS, s_arr.size())):
			if not (s_arr[i] is Dictionary):
				continue
			var sd: Dictionary = s_arr[i]
			if sd.has("active") and i < _slot_active.size():
				_slot_active[i] = bool(sd.get("active", _slot_active[i]))
			if sd.has("team_slot_idx") and i < _slot_team_assignments.size():
				_slot_team_assignments[i] = int(sd.get("team_slot_idx", _slot_team_assignments[i]))
			_slot_is_bot[i] = bool(sd.get("is_bot", true))
			_slot_peer_ids[i] = int(sd.get("peer_id", 0))
			if i < _slot_peer_statuses.size():
				_slot_peer_statuses[i] = str(sd.get("status", "connected"))
			var is_my_client_slot: bool = (i < _slot_active.size() and _slot_active[i]) and (not _slot_is_bot[i]) and (_slot_peer_ids[i] == _local_peer_id)
			if not _slot_name_edits[i].has_focus():
				_slot_name_edits[i].text = str(sd.get("name", "Estanceiro"))
			_slot_name_edits[i].editable = is_my_client_slot
			var p_idx: int = clampi(int(sd.get("pawn_idx", i)), 0, PAWN_OPTIONS.size() - 1)
			var c_idx: int = clampi(int(sd.get("color_idx", i)), 0, COLOR_OPTIONS.size() - 1)
			_slot_pawn_indices[i] = p_idx
			_slot_color_indices[i] = c_idx
			_slot_pawn_selects[i].select(p_idx)
			_refresh_slot_pawn_visual(i)
			_refresh_slot_color_visuals(i)
			_refresh_slot_type_button(i)

	_refresh_team_controls()
	_refresh_count_buttons()
	_refresh_visible_slots()
	for cb: Button in _count_buttons:
		cb.disabled = true
	for tb: Button in [_btn_team_ffa, _btn_team_2v2, _btn_team_3v3, _btn_team_2v2v2, _btn_team_theme]:
		if tb != null:
			tb.disabled = true
	_refresh_exclusive_choices()
	_updating_slots = false
	_refresh_wizard_ui()
	_refresh_start_cta_for_network()

func get_version_badge_text() -> String:
	if _version_badge_label != null:
		return _version_badge_label.text
	return "Build %s" % BuildInfoClass.get_display_version(_version_info)

func _check_for_updates_async() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var repo: String = str(_version_info.get("github_repo", "")).strip_edges()
	if repo == "" or not repo.contains("/"):
		return
	if _update_http == null:
		_update_http = HTTPRequest.new()
		_update_http.timeout = 6.0
		_update_http.request_completed.connect(_on_update_http_completed)
		add_child(_update_http)
	var api_url: String = "https://api.github.com/repos/%s/releases/latest" % repo
	var headers: PackedStringArray = PackedStringArray([
		"Accept: application/vnd.github+json",
		"User-Agent: MagnataDoPampaGame"
	])
	_update_http.request(api_url, headers)

func _on_update_http_completed(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if result != HTTPRequest.RESULT_SUCCESS or response_code != 200:
		return
	var parsed: Variant = JSON.parse_string(body.get_string_from_utf8())
	if not (parsed is Dictionary):
		return
	var cur_ver: String = str(_version_info.get("version", "0.8.0"))
	var cur_build: int = int(_version_info.get("build_number", 0))
	var rel: Dictionary = BuildInfoClass.parse_github_release_payload(parsed as Dictionary, cur_ver, cur_build)
	if not bool(rel.get("has_update", false)):
		return
	var rem_ver: String = str(rel.get("version", ""))
	var target_url: String = str(rel.get("html_url", ""))
	if OS.get_name() == "Android":
		var apk_d: Variant = rel.get("android_apk_asset", {})
		if apk_d is Dictionary and str((apk_d as Dictionary).get("download_url", "")) != "":
			target_url = str((apk_d as Dictionary).get("download_url", ""))
	if target_url == "":
		return
	_update_target_url = target_url
	if _update_pill_btn != null:
		_update_pill_btn.text = "Nova v%s disponível ↗" % rem_ver
		_update_pill_btn.visible = true

func _on_update_pill_pressed() -> void:
	if _update_target_url != "":
		OS.shell_open(_update_target_url)

func _is_mobile_puzzle_hub_ui() -> bool:
	return PlatformProfileAdapter.resolve_is_mobile(get_tree()) or _is_touch_mode

func _input(event: InputEvent) -> void:
	if not visible or _puzzle_hub_overlay == null or not _puzzle_hub_overlay.visible:
		return
	if _is_mobile_puzzle_hub_ui():
		return
	if event is InputEventKey:
		var key_event: InputEventKey = event as InputEventKey
		if key_event.pressed and not key_event.echo and key_event.keycode == KEY_ESCAPE:
			hide_puzzle_hub()
			var vp: Viewport = get_viewport()
			if vp != null:
				vp.set_input_as_handled()

func _ensure_puzzle_hub_modal() -> void:
	if _puzzle_hub_overlay != null:
		return
	var is_mobile_ui: bool = _is_mobile_puzzle_hub_ui()
	_puzzle_hub_overlay = Control.new()
	_puzzle_hub_overlay.name = "PuzzleHubOverlay"
	_puzzle_hub_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_puzzle_hub_overlay.visible = false
	_puzzle_hub_overlay.z_index = 40
	add_child(_puzzle_hub_overlay)

	var backdrop: ColorRect = ColorRect.new()
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.02, 0.04, 0.03, 0.84)
	backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	backdrop.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton:
			var mb: InputEventMouseButton = ev as InputEventMouseButton
			if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
				hide_puzzle_hub()
	)
	_puzzle_hub_overlay.add_child(backdrop)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_puzzle_hub_overlay.add_child(center)

	_puzzle_hub_card = PanelContainer.new()
	var hub_style: StyleBoxFlat = _make_box("#1A1412", "#B86B35", 12, 2, 8)
	_puzzle_hub_card.add_theme_stylebox_override("panel", hub_style)
	center.add_child(_puzzle_hub_card)

	var margin: MarginContainer = MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 16 if is_mobile_ui else 22)
	margin.add_theme_constant_override("margin_right", 16 if is_mobile_ui else 22)
	margin.add_theme_constant_override("margin_top", 16)
	margin.add_theme_constant_override("margin_bottom", 16)
	_puzzle_hub_card.add_child(margin)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.add_theme_constant_override("separation", 12)
	margin.add_child(vbox)

	var hdr_row: HBoxContainer = HBoxContainer.new()
	hdr_row.add_theme_constant_override("separation", 10)
	vbox.add_child(hdr_row)

	var title_vb: VBoxContainer = VBoxContainer.new()
	title_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_vb.add_theme_constant_override("separation", 3)
	hdr_row.add_child(title_vb)

	var title_lbl: Label = Label.new()
	title_lbl.text = "DESAFIOS DO TROPEIRO"
	if _bold_font != null:
		title_lbl.add_theme_font_override("font", _bold_font)
	title_lbl.add_theme_font_size_override("font_size", 20 if is_mobile_ui else 22)
	title_lbl.add_theme_color_override("font_color", Color("#D4A017"))
	title_vb.add_child(title_lbl)

	var sub_lbl: Label = Label.new()
	sub_lbl.text = "Puzzles econômicos solo com dados determinísticos e limite de turnos."
	sub_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub_lbl.add_theme_font_size_override("font_size", 13 if is_mobile_ui else 13)
	sub_lbl.add_theme_color_override("font_color", Color("#B6CCBA"))
	title_vb.add_child(sub_lbl)

	var mode_pill: PanelContainer = PanelContainer.new()
	var pill_sb: StyleBoxFlat = _make_box("#24201E", "#B86B35", 8, 1)
	pill_sb.content_margin_left = 10.0
	pill_sb.content_margin_right = 10.0
	pill_sb.content_margin_top = 4.0
	pill_sb.content_margin_bottom = 4.0
	mode_pill.add_theme_stylebox_override("panel", pill_sb)
	mode_pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hdr_row.add_child(mode_pill)

	var pill_lbl: Label = Label.new()
	pill_lbl.text = "MODO SOLO"
	if _bold_font != null:
		pill_lbl.add_theme_font_override("font", _bold_font)
	pill_lbl.add_theme_font_size_override("font_size", 11)
	pill_lbl.add_theme_color_override("font_color", Color("#F5D06F"))
	mode_pill.add_child(pill_lbl)

	_puzzle_hub_scroll = ScrollContainer.new()
	_puzzle_hub_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_puzzle_hub_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_puzzle_hub_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_puzzle_hub_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	vbox.add_child(_puzzle_hub_scroll)

	_puzzle_hub_list = VBoxContainer.new()
	_puzzle_hub_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_puzzle_hub_list.add_theme_constant_override("separation", 12)
	_puzzle_hub_scroll.add_child(_puzzle_hub_list)

	_puzzle_hub_close_btn = Button.new()
	_puzzle_hub_close_btn.text = "Voltar" if is_mobile_ui else "Fechar [ESC]"
	_puzzle_hub_close_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var close_h: float = 54.0 if is_mobile_ui else 44.0
	_style_button(_puzzle_hub_close_btn, "#24201E", "#332B26", "#1A1412", "#B86B35", Color("#EAEAEA"), 15 if is_mobile_ui else 14, Vector2(0.0, close_h), 10, 1)
	_puzzle_hub_close_btn.pressed.connect(hide_puzzle_hub)
	vbox.add_child(_puzzle_hub_close_btn)

	UIStyleTokens.configure_touch_scroll(_puzzle_hub_scroll)
	_layout_puzzle_hub()

func _open_puzzle_hub() -> void:
	_ensure_puzzle_hub_modal()
	refresh_puzzle_hub()
	_layout_puzzle_hub()
	if _puzzle_hub_overlay != null:
		_puzzle_hub_overlay.visible = true
		_puzzle_hub_overlay.move_to_front()

func hide_puzzle_hub() -> void:
	if _puzzle_hub_overlay != null:
		_puzzle_hub_overlay.visible = false

func _layout_puzzle_hub() -> void:
	if _puzzle_hub_card == null or _puzzle_hub_scroll == null:
		return
	var vp: Viewport = get_viewport()
	if vp == null:
		return
	var vp_size: Vector2 = vp.get_visible_rect().size
	if vp_size.x < 240.0 or vp_size.y < 240.0:
		return
	var is_mobile_ui: bool = _is_mobile_puzzle_hub_ui()
	var card_w: float = clampf(vp_size.x * 0.94, 320.0, 520.0) if is_mobile_ui else clampf(vp_size.x * 0.58, 620.0, 860.0)
	var scroll_h: float = clampf(vp_size.y * 0.58, 260.0, 560.0) if is_mobile_ui else clampf(vp_size.y * 0.58, 320.0, 580.0)
	_puzzle_hub_card.custom_minimum_size = Vector2(minf(card_w, vp_size.x - 16.0), 0.0)
	_puzzle_hub_scroll.custom_minimum_size = Vector2(0.0, scroll_h)

func refresh_puzzle_hub() -> void:
	if _puzzle_hub_list == null:
		return
	for child: Node in _puzzle_hub_list.get_children():
		_puzzle_hub_list.remove_child(child)
		child.queue_free()

	var is_mobile_ui: bool = _is_mobile_puzzle_hub_ui()
	if _puzzle_hub_close_btn != null:
		_puzzle_hub_close_btn.text = "Voltar" if is_mobile_ui else "Fechar [ESC]"

	var progress: Dictionary = PuzzleScenarioClass.load_progress()
	var scenarios: Array[PuzzleScenarioResource] = PuzzleScenarioClass.build_builtin_scenarios()

	for scenario: PuzzleScenarioResource in scenarios:
		if scenario == null:
			continue
		var p_raw: Variant = progress.get(scenario.scenario_id, {})
		var p_info: Dictionary = (p_raw as Dictionary) if p_raw is Dictionary else {}
		var completed: bool = bool(p_info.get("completed", false))
		var stars: int = clampi(int(p_info.get("stars", 0)), 0, 3)

		var star_chars: Array[String] = []
		for s_i: int in range(3):
			star_chars.append("★" if s_i < stars else "☆")
		var stars_text: String = " ".join(PackedStringArray(star_chars))
		var status_text: String = ("Concluído (%d/3 ★)" % stars) if completed else "Pendente"

		var dice_parts: Array[String] = []
		for d_vec: Vector2i in scenario.deterministic_dice_queue:
			dice_parts.append("🎲 %d+%d" % [d_vec.x, d_vec.y])
		var dice_preview: String = "Dados: %s" % (" → ".join(PackedStringArray(dice_parts)) if not dice_parts.is_empty() else "Nenhum")
		var turns_text: String = "Limite: %d turno(s)" % scenario.max_turns

		var card: PanelContainer = PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var card_bg: String = "#1E2D22" if completed else "#24201E"
		var card_border: String = "#D4A017" if completed else "#B86B35"
		var card_sb: StyleBoxFlat = _make_box(card_bg, card_border, 10, 2 if completed else 1)
		card_sb.content_margin_left = 14.0
		card_sb.content_margin_right = 14.0
		card_sb.content_margin_top = 12.0
		card_sb.content_margin_bottom = 12.0
		card.add_theme_stylebox_override("panel", card_sb)
		_puzzle_hub_list.add_child(card)

		var card_vb: VBoxContainer = VBoxContainer.new()
		card_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card_vb.add_theme_constant_override("separation", 8)
		card.add_child(card_vb)

		var top_row: HFlowContainer = HFlowContainer.new()
		top_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top_row.add_theme_constant_override("h_separation", 8)
		top_row.add_theme_constant_override("v_separation", 4)
		card_vb.add_child(top_row)

		var sc_title: Label = Label.new()
		sc_title.text = scenario.title
		sc_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sc_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		if _bold_font != null:
			sc_title.add_theme_font_override("font", _bold_font)
		sc_title.add_theme_font_size_override("font_size", 16 if is_mobile_ui else 16)
		sc_title.add_theme_color_override("font_color", Color("#F5D06F"))
		top_row.add_child(sc_title)

		var badge_row: HBoxContainer = HBoxContainer.new()
		badge_row.add_theme_constant_override("separation", 6)
		top_row.add_child(badge_row)

		var stars_pill: PanelContainer = PanelContainer.new()
		var stars_sb: StyleBoxFlat = _make_box("#1A1412", "#D4A017" if stars > 0 else "#4F6354", 6, 1)
		stars_sb.content_margin_left = 8.0
		stars_sb.content_margin_right = 8.0
		stars_sb.content_margin_top = 3.0
		stars_sb.content_margin_bottom = 3.0
		stars_pill.add_theme_stylebox_override("panel", stars_sb)
		badge_row.add_child(stars_pill)

		var stars_lbl: Label = Label.new()
		stars_lbl.text = stars_text
		if _bold_font != null:
			stars_lbl.add_theme_font_override("font", _bold_font)
		stars_lbl.add_theme_font_size_override("font_size", 13)
		stars_lbl.add_theme_color_override("font_color", Color("#D4A017") if stars > 0 else Color("#8CA396"))
		stars_pill.add_child(stars_lbl)

		var status_pill: PanelContainer = PanelContainer.new()
		var status_sb: StyleBoxFlat = _make_box("#1A3524" if completed else "#2D1E16", "#2E7D32" if completed else "#B86B35", 6, 1)
		status_sb.content_margin_left = 8.0
		status_sb.content_margin_right = 8.0
		status_sb.content_margin_top = 3.0
		status_sb.content_margin_bottom = 3.0
		status_pill.add_theme_stylebox_override("panel", status_sb)
		badge_row.add_child(status_pill)

		var status_lbl: Label = Label.new()
		status_lbl.text = status_text
		if _bold_font != null:
			status_lbl.add_theme_font_override("font", _bold_font)
		status_lbl.add_theme_font_size_override("font_size", 12)
		status_lbl.add_theme_color_override("font_color", Color("#7BF1A8") if completed else Color("#F3C969"))
		status_pill.add_child(status_lbl)

		var sc_desc: Label = Label.new()
		sc_desc.text = scenario.description
		sc_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		sc_desc.add_theme_font_size_override("font_size", 13)
		sc_desc.add_theme_color_override("font_color", Color("#EAEAEA"))
		card_vb.add_child(sc_desc)

		var meta_row: HFlowContainer = HFlowContainer.new()
		meta_row.add_theme_constant_override("h_separation", 8)
		meta_row.add_theme_constant_override("v_separation", 6)
		card_vb.add_child(meta_row)

		var turns_pill: PanelContainer = PanelContainer.new()
		var turns_sb: StyleBoxFlat = _make_box("#1A1412", "#B86B35", 6, 1)
		turns_sb.content_margin_left = 8.0
		turns_sb.content_margin_right = 8.0
		turns_sb.content_margin_top = 3.0
		turns_sb.content_margin_bottom = 3.0
		turns_pill.add_theme_stylebox_override("panel", turns_sb)
		meta_row.add_child(turns_pill)

		var turns_lbl: Label = Label.new()
		turns_lbl.text = turns_text
		turns_lbl.add_theme_font_size_override("font_size", 12)
		turns_lbl.add_theme_color_override("font_color", Color("#F3C969"))
		turns_pill.add_child(turns_lbl)

		var dice_pill: PanelContainer = PanelContainer.new()
		var dice_sb: StyleBoxFlat = _make_box("#132519", "#3A4D3E", 6, 1)
		dice_sb.content_margin_left = 8.0
		dice_sb.content_margin_right = 8.0
		dice_sb.content_margin_top = 3.0
		dice_sb.content_margin_bottom = 3.0
		dice_pill.add_theme_stylebox_override("panel", dice_sb)
		meta_row.add_child(dice_pill)

		var dice_lbl: Label = Label.new()
		dice_lbl.text = dice_preview
		dice_lbl.add_theme_font_size_override("font_size", 12)
		dice_lbl.add_theme_color_override("font_color", Color("#B6CCBA"))
		dice_pill.add_child(dice_lbl)

		var start_btn: Button = Button.new()
		start_btn.text = "Iniciar Desafio"
		start_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var start_h: float = 54.0 if is_mobile_ui else 44.0
		_style_button(start_btn, "#D4A017", "#E5B32B", "#B8870F", "#FFF2C6", Color("#1A1412"), 15 if is_mobile_ui else 14, Vector2(0.0, start_h), 10, 2)
		var captured_scenario: PuzzleScenarioResource = scenario
		start_btn.pressed.connect(func() -> void:
			hide_puzzle_hub()
			puzzle_selected.emit(captured_scenario)
		)
		card_vb.add_child(start_btn)

	if _puzzle_hub_scroll != null:
		UIStyleTokens.configure_touch_scroll(_puzzle_hub_scroll)
