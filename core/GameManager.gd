extends Node

enum TurnState { WAITING_ROLL, MOVING, EVALUATING, MANAGEMENT, GAME_OVER }

signal turn_state_changed(state: int, player_id: int, round_number: int)
signal hud_state_synced(snapshot: Dictionary)
signal property_purchased(player_id: int, tile_index: int, price: int)
signal match_event_logged(message: String)
signal match_finished(victory_info: Dictionary)
signal auction_state_synced(auction_data: Dictionary)
signal trade_multi_executed(sender_id: int, target_id: int, offer_tiles: Array[int], request_tiles: Array[int], cash_delta: int, partnership: bool, offer_passes: int, request_passes: int)
signal puzzle_completed(scenario_id: String, success: bool, stars: int)

const AUCTION_CLOCK_SECONDS: float = 5.0

const Board3DClass = preload("res://entities/Board3D.gd")
const GameHUDClass = preload("res://ui/GameHUD.gd")
const SetupScreenClass = preload("res://ui/SetupScreen.gd")
const DesktopGameHUDClass = preload("res://ui/desktop/DesktopGameHUD.gd")
const AndroidGameHUDClass = preload("res://ui/android/AndroidGameHUD.gd")
const DesktopSetupScreenClass = preload("res://ui/desktop/DesktopSetupScreen.gd")
const AndroidSetupScreenClass = preload("res://ui/android/AndroidSetupScreen.gd")
const BotAIClass = preload("res://core/BotAI.gd")
const NetworkManagerClass = preload("res://core/NetworkManager.gd")
const SoundManagerClass = preload("res://core/SoundManager.gd")
const IntroScreenClass = preload("res://ui/shared/IntroScreen.gd")
const MatchLoadingOverlayClass = preload("res://ui/shared/MatchLoadingOverlay.gd")
const TradeAndAuctionHelper = preload("res://ui/shared/TradeAndAuctionHelper.gd")
const PuzzleScenarioScript = preload("res://core/PuzzleScenarioResource.gd")
const EconomyServiceClass = preload("res://core/services/EconomyService.gd")
const PropertyServiceClass = preload("res://core/services/PropertyService.gd")
const AuctionServiceClass = preload("res://core/services/AuctionService.gd")
const TradeServiceClass = preload("res://core/services/TradeService.gd")
const CardServiceClass = preload("res://core/services/CardService.gd")
const MissionServiceClass = preload("res://core/services/MissionService.gd")
const PuzzleServiceClass = preload("res://core/services/PuzzleService.gd")
const TurnFlowServiceClass = preload("res://core/services/TurnFlowService.gd")
const AutosaveServiceClass = preload("res://core/services/AutosaveService.gd")
const HudSnapshotBuilderClass = preload("res://core/services/HudSnapshotBuilder.gd")

const BOT_ACTION_DELAY: float = 0.45
const BOT_MAX_ACTIONS_PER_TURN: int = 32
const TRADE_CYCLE_INTERVAL: int = 3
const SEASON_CYCLE_ROUNDS: int = 3
const DYNAMIC_ROUND_LIMIT: int = 30
const DYNAMIC_NET_WORTH_GOAL: int = 12000
const DYNAMIC_MONOPOLY_GOAL: int = 3
const EXPRESS_ROUND_LIMIT: int = 18
const EXPRESS_NET_WORTH_GOAL: int = 9000
const EXPRESS_MONOPOLY_GOAL: int = 2
const ALLOWED_PERIODIC_AUCTION_INTERVALS: Array[int] = [0, 3, 4, 5]
const FERIADAO_RATEIO_PER_RIVAL: int = 20
const FERIADAO_FALLBACK_GIFT: int = 25
const SEASON_ORDER: Array[String] = ["PRIMAVERA", "VERAO", "OUTONO", "INVERNO"]
const PREFS_FILE_PATH: String = "user://preferences.cfg"
const ACHIEVEMENTS_FILE_PATH: String = "user://achievements.cfg"
const AUTOSAVE_FILE_PATH: String = "user://autosave_match.json"
const GAUDERIO_REACTIONS: Dictionary[String, String] = {
	"bah": "Bah, tchê!",
	"capaz": "Capaz!",
	"barbaridade": "Barbaridade!",
	"boa": "Boa jogada!",
	"tri": "Tri legal!",
	"socorro": "Que apuro!"
}
const VALID_TACTICAL_PINGS: Array[String] = ["block", "buy", "save", "focus"]
const TACTICAL_PING_BOT_TTL_ROUNDS: int = 2
const SECRET_MISSION_REWARD: int = 600
const SECRET_MISSIONS: Array[Dictionary] = [
	{"id": "CONSTRUCTOR", "title": "Mestre de Obras", "desc": "Ergue 4 construções (casas/estâncias).", "reward": 600},
	{"id": "MAGNATE", "title": "Cofre Cheio", "desc": "Acumule P$ 4.000 ou mais em caixa vivo.", "reward": 600},
	{"id": "BARON", "title": "Barão do Pampa", "desc": "Domine 6 ou mais escrituras simultâneas.", "reward": 600},
	{"id": "UTILITY_KING", "title": "Senhor das Rotas", "desc": "Controle 2 ou mais Companhias/Estações.", "reward": 600},
	{"id": "LANDLORD", "title": "Monopolista Nativo", "desc": "Complete 1 monopólio inteiro de cor.", "reward": 600},
	{"id": "ESTANCIA_REAL", "title": "Estância Real", "desc": "Erga pelo menos 1 Estância (Hotel).", "reward": 600},
	{"id": "TERRAS_DIVERSAS", "title": "Desbravador", "desc": "Possua escrituras em 4 grupos de cor distintos.", "reward": 600},
	{"id": "SETE_ESCRITURAS", "title": "Fazenda Quitada", "desc": "Possua 5 escrituras sem nenhuma hipoteca ativa.", "reward": 600}
]
const CAREER_TROPHIES: Array[Dictionary] = [
	{"id": "primeiro_galpao", "title": "Primeiro Galpão", "desc": "Vença uma partida completa no Magnata do Pampa."},
	{"id": "arrematador", "title": "Martelo de Ouro", "desc": "Arremate um lote em leilão competitivo."},
	{"id": "pacto_honra", "title": "Pacto de Galpão", "desc": "Feche uma negociação com Parceria Campeira."},
	{"id": "rei_da_soja", "title": "Rei da Safra", "desc": "Vença com patrimônio igual ou superior a P$ 10.000."},
	{"id": "esquadrao_pampa", "title": "Esquadrão Campeiro", "desc": "Conquiste vitória jogando em Modo de Times."},
	{"id": "campeao_inverno", "title": "Soberano das Estações", "desc": "Vença uma partida no modo Estância Dinâmica."}
]
const CHANCE_AUTO_DURATIONS: Dictionary[String, float] = {
	"short": 2.5,
	"default": 4.5,
	"long": 7.0
}
const CHANCE_BOT_DURATIONS: Dictionary[String, float] = {
	"short": 1.6,
	"default": 2.6,
	"long": 3.8
}
const BOT_SPEED_DELAYS: Dictionary[String, float] = {
	"calm": 0.80,
	"normal": 0.45,
	"fast": 0.22
}
const FIM_DE_SAFRA_START_ROUND: int = 25
const FIM_DE_SAFRA_MORTGAGE_LIMIT_ROUNDS: int = 5

var board_config: Dictionary = {}
var tiles: Array[Dictionary] = []
var _group_tile_cache: Dictionary[String, Array] = {}
var _all_chance_cards: Array[Dictionary] = []
var chance_cards: Array[Dictionary] = []
var _held_jail_cards: Array[Dictionary] = []
var players: Array[Dictionary] = []

var property_owners: Dictionary[int, int] = {}    # tile_index -> player_id
var property_buildings: Dictionary[int, int] = {} # tile_index -> level (0..4 casas, 5 hotel)
var mortgaged_tiles: Dictionary[int, bool] = {}   # tile_index -> is_mortgaged
var mortgaged_properties_rounds: Dictionary[int, int] = {} # tile_index -> round_mortgaged
var _pending_foreclosure_tiles: Array[int] = []

var bank_houses_left: int = 32
var bank_hotels_left: int = 12

var current_player_index: int = 0
var current_state: TurnState = TurnState.WAITING_ROLL
var doubles_count: int = 0
var current_round: int = 1
var _acted_in_current_round: Dictionary[int, bool] = {}
var _bot_traded_this_turn: bool = false
var _game_rules_mode: String = "classic"
var _seasons_enabled: bool = false
var _current_season_index: int = 0
var _round_limit: int = 0
var _net_worth_goal: int = 0
var _monopoly_goal: int = 0
var _dynamic_initial_draft: bool = true
var _dynamic_secret_missions: bool = true
var _dynamic_options: Dictionary = {
	"initial_draft": true,
	"seasons_enabled": true,
	"secret_missions": true,
	"round_limit": DYNAMIC_ROUND_LIMIT,
	"monopoly_goal": DYNAMIC_MONOPOLY_GOAL,
	"net_worth_goal": DYNAMIC_NET_WORTH_GOAL
}
var _team_mode: String = "ffa" # "ffa" | "2v2" | "3v3" | "2v2v2"
var _team_wallets: Dictionary[int, int] = {}
var _active_team_pings: Dictionary[int, Array] = {}
var _spectator_players: Array[int] = []
var _house_rules: Dictionary = {
	"auction_on_decline": false,
	"starting_cash": 2558,
	"rent_in_jail": true,
	"fim_de_safra": false,
	"auction_interval_rounds": 3
}
var autosave_file_path: String = AUTOSAVE_FILE_PATH
var _match_stats: Dictionary[int, Dictionary] = {}
var _net_worth_history: Dictionary[int, Array] = {}
var _team_net_worth_history: Dictionary[String, Array] = {}
var _highest_rent_paid: Dictionary = {"amount": 0, "payer_id": -1, "receiver_id": -1, "tile_idx": -1}
var _dice_roll_frequencies: Dictionary[int, int] = {}
var _lowest_cash_recovered: Dictionary[int, int] = {}
var _lowest_cash_round: Dictionary[int, int] = {}
var _total_mortgage_interest_paid: Dictionary[int, int] = {}
var _last_snapshot_round: int = -1
var _last_reaction_sent_msec: int = 0

var board_view: Board3DClass = null
var hud: GameHUDClass = null
var setup_screen: SetupScreenClass = null
var bot_ai: BotAIClass = BotAIClass.new()
var network: NetworkManagerClass = null
var sound_manager: SoundManagerClass = null
var intro_screen: IntroScreenClass = null
var match_loading_overlay: MatchLoadingOverlayClass = null

var _active_net_session_id: int = 0
var _applying_remote_state: bool = false
var _pending_initial_logs: Array[String] = []
var _collecting_initial_logs: bool = false
var _pending_bot_after_move: bool = false
var _client_move_anim_until_msec: int = 0
var _client_action_lock_until_msec: int = 0
var _victory_modal_shown: bool = false
var _last_victory_info: Dictionary = {}
const DEFAULT_RENT_WAIVER_ROUNDS: int = 3

var _is_puzzle_mode: bool = false
var _current_puzzle_scenario: Resource = null
var _puzzle_dice_queue: Array[Vector2i] = []
var _puzzle_turns_used: int = 0
var _puzzle_completed_emitted: bool = false
var _puzzle_human_player_id: int = 0
var puzzle_progress_file_path: String = "user://puzzle_progress.cfg"

var _pending_trade_offer: Dictionary = {}
var _pending_rent_charge: Dictionary = {}
var _next_trade_offer_id: int = 1
var _rent_waiver_pacts: Array[Dictionary] = []
var _secret_missions: Dictionary[int, Dictionary] = {}
var _local_secret_mission: Dictionary = {}
var _unlocked_trophies: Dictionary[String, String] = {}
var achievements_file_path: String = ACHIEVEMENTS_FILE_PATH
var _auction_state: Dictionary = {}
var _pending_periodic_auction: bool = false
var _auction_round_flag: int = -1
var _last_periodic_auction_tile: int = -1
var _last_20_setembro_turn_key: int = -1
var _toast_event_seq: int = 0
var _auction_bot_token: int = 0
var _auction_clock_emit_accum: float = 0.0
var _player_auctioned_this_turn: bool = false

var _last_tile_summary: String = "Configure a partida para começar"
var _selected_property_tile: int = -1
var _has_extra_roll: bool = false
var _last_dice_sum: int = 0
var _last_creditor_id: int = -1 # player_id do último credor de aluguel, ou -1 para banco/imposto/carta
var _bot_turn_token: int = 0
var _match_session_token: int = 0
var _is_bot_thinking: bool = false
var _is_animating: bool = false
var _match_active: bool = false
var _last_player_configs: Array[Dictionary] = []
var _preferences: Dictionary = {
	"chance_close_mode": "auto",
	"chance_auto_duration": "default",
	"bot_speed": "normal",
	"camera_follow": true,
	"ui_comfort_scale": "normal",
	"show_event_toasts": true,
	"audio_enabled": true,
	"audio_volume": 0.75,
	"audio_step_sfx": true,
	"ambient_enabled": true,
	"ambient_volume": 0.35,
	"skip_intro": false,
	"android_tutorial_seen": false,
	"android_tutorial_disabled": false,
	"display_mode": "windowed",
	"window_resolution": "1600x900",
	"graphics_quality": "high",
	"player_chance_overrides": {}
}

var _economy_service: EconomyServiceClass = EconomyServiceClass.new()
var _property_service: PropertyServiceClass = PropertyServiceClass.new()
var _auction_service: AuctionServiceClass = AuctionServiceClass.new()
var _trade_service: TradeServiceClass = TradeServiceClass.new()
var _card_service: CardServiceClass = CardServiceClass.new()
var _mission_service: MissionServiceClass = MissionServiceClass.new()
var _puzzle_service: PuzzleServiceClass = PuzzleServiceClass.new()
var _turn_flow_service: TurnFlowServiceClass = TurnFlowServiceClass.new()
var _autosave_service: AutosaveServiceClass = AutosaveServiceClass.new()
var _hud_snapshot_builder: HudSnapshotBuilderClass = HudSnapshotBuilderClass.new()

func _apply_mobile_viewport_scale() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var tree: SceneTree = get_tree()
	if tree == null or tree.root == null:
		return
	var win: Window = tree.root
	if _is_mobile_platform_active():
		win.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
		win.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
		win.content_scale_size = Vector2i(540, 960)
	else:
		win.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
		win.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
		win.content_scale_size = Vector2i(1920, 1080)

func _ready() -> void:
	if OS.get_name() == "Android":
		DisplayServer.screen_set_orientation(DisplayServer.SCREEN_PORTRAIT)
	_apply_mobile_viewport_scale()
	_load_preferences()
	_load_achievements()
	load_board_data()
	load_chance_cards()
	_setup_visuals()
	_apply_graphics_preferences()
	open_setup_screen()
	var tree_ref: SceneTree = get_tree()
	if tree_ref != null and DisplayServer.get_name() != "headless":
		tree_ref.quit_on_go_back = false
	var cli_skip_intro: bool = "--skip-intro" in OS.get_cmdline_args()
	if intro_screen != null and DisplayServer.get_name() != "headless" and not cli_skip_intro and not bool(_preferences.get("skip_intro", false)):
		intro_screen.play_intro()

func _notification(what: int) -> void:
	if what != NOTIFICATION_WM_GO_BACK_REQUEST:
		return
	if intro_screen != null and intro_screen.visible and intro_screen.has_method("skip_intro"):
		intro_screen.call("skip_intro")
		return
	if hud != null and hud.try_close_top_modal():
		return
	if setup_screen != null and setup_screen.visible and setup_screen.try_navigate_back():
		return
	if _match_active and hud != null:
		if not hud.has_blocking_modal_open():
			hud.show_pause_modal()
		return
	if DisplayServer.get_name() != "headless" and not OS.has_feature("web"):
		var tree_ref: SceneTree = get_tree()
		if tree_ref != null:
			tree_ref.quit()

func _unhandled_input(event: InputEvent) -> void:
	if not _match_active:
		return
	if not (event is InputEventKey):
		return
	var key_event: InputEventKey = event
	if not key_event.pressed or key_event.echo:
		return
	if key_event.ctrl_pressed or key_event.alt_pressed or key_event.meta_pressed:
		return

	var vp: Viewport = get_viewport()
	if vp == null:
		return
	var focus_owner: Control = vp.gui_get_focus_owner()
	if focus_owner != null and focus_owner.is_visible_in_tree() and (focus_owner is LineEdit or focus_owner is TextEdit):
		return
	if hud != null and hud.has_blocking_modal_open():
		return

	if key_event.keycode == KEY_ESCAPE:
		if hud != null:
			hud.show_pause_modal()
		vp.set_input_as_handled()
		return

	if key_event.keycode == KEY_TAB:
		toggle_camera_view()
		vp.set_input_as_handled()
		return
	if key_event.keycode == KEY_Q or key_event.keycode == KEY_LEFT:
		_on_camera_rotate_left_requested()
		vp.set_input_as_handled()
		return
	if key_event.keycode == KEY_W or key_event.keycode == KEY_RIGHT:
		_on_camera_rotate_right_requested()
		vp.set_input_as_handled()
		return
	if key_event.keycode == KEY_X or key_event.keycode == KEY_HOME:
		_on_camera_reset_requested()
		vp.set_input_as_handled()
		return

	if _is_human_input_blocked() or current_state == TurnState.GAME_OVER:
		return

	match key_event.keycode:
		KEY_SPACE, KEY_ENTER, KEY_KP_ENTER:
			if _can_roll_dice():
				_on_human_roll_pressed()
				vp.set_input_as_handled()
			elif current_state == TurnState.MANAGEMENT and _can_end_turn() and _get_current_player_money() >= 0:
				_on_human_end_turn_pressed()
				vp.set_input_as_handled()
		KEY_C:
			if _can_buy_current_tile():
				_on_human_buy_pressed()
				vp.set_input_as_handled()
		KEY_R:
			if current_state == TurnState.EVALUATING:
				_on_human_decline_pressed()
				vp.set_input_as_handled()
		KEY_E:
			if _can_end_turn():
				_on_human_end_turn_pressed()
				vp.set_input_as_handled()
		KEY_F:
			if _can_pay_bail():
				_on_human_bail_pressed()
				vp.set_input_as_handled()
		KEY_L:
			if _can_use_jail_free_card():
				_on_human_use_jail_card_pressed()
				vp.set_input_as_handled()
		KEY_N:
			if _can_open_trade() and hud != null:
				hud.show_trade_modal()
				vp.set_input_as_handled()

func load_board_data() -> void:
	var file: FileAccess = FileAccess.open("res://data/board_data.json", FileAccess.READ)
	if file == null:
		push_error("Erro ao abrir res://data/board_data.json")
		return

	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if not (parsed is Dictionary):
		push_error("JSON inválido em res://data/board_data.json")
		return

	var parsed_dict: Dictionary = parsed
	if not parsed_dict.has("config") or not parsed_dict.has("tiles"):
		push_error("JSON incompleto em res://data/board_data.json")
		return

	var raw_config: Variant = parsed_dict["config"]
	var raw_tiles: Variant = parsed_dict["tiles"]
	if not (raw_config is Dictionary) or not (raw_tiles is Array):
		push_error("Estrutura de config/tiles inválida em res://data/board_data.json")
		return

	board_config = raw_config
	tiles.clear()
	_group_tile_cache.clear()
	for entry: Variant in raw_tiles:
		if entry is Dictionary:
			var tile_dict: Dictionary = entry
			var t_idx: int = tiles.size()
			tiles.append(tile_dict)
			if str(tile_dict.get("type", "")) == "PROPERTY":
				var g_name: String = str(tile_dict.get("group", ""))
				if g_name != "":
					if not _group_tile_cache.has(g_name):
						_group_tile_cache[g_name] = []
					(_group_tile_cache[g_name] as Array).append(t_idx)

	bank_houses_left = int(board_config.get("max_houses_bank", 32))
	bank_hotels_left = int(board_config.get("max_hotels_bank", 12))
	print("Tabuleiro carregado com %d casas." % tiles.size())

func load_chance_cards() -> void:
	var file: FileAccess = FileAccess.open("res://data/chance_cards.json", FileAccess.READ)
	if file == null:
		push_error("Erro ao abrir res://data/chance_cards.json")
		return

	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if not (parsed is Dictionary):
		push_error("JSON inválido em res://data/chance_cards.json")
		return

	var parsed_dict: Dictionary = parsed
	if not parsed_dict.has("cards") or not (parsed_dict["cards"] is Array):
		push_error("Lista de cartas ausente em res://data/chance_cards.json")
		return

	var raw_cards: Array = parsed_dict["cards"]
	_all_chance_cards.clear()
	for entry: Variant in raw_cards:
		if entry is Dictionary:
			_all_chance_cards.append(entry)

	_reset_chance_deck()
	print("Baralho 'Sorte ou Azar, Tchê!' carregado (%d cartas)." % chance_cards.size())

func _reset_chance_deck() -> void:
	chance_cards.clear()
	_held_jail_cards.clear()
	for card: Dictionary in _all_chance_cards:
		var ctype: String = str(card.get("type", ""))
		if not _seasons_enabled and (ctype == "SEASONAL_PAY" or ctype == "SEASONAL_GAIN"):
			continue
		chance_cards.append(card.duplicate(true))
	chance_cards.shuffle()

func _is_mobile_platform_active() -> bool:
	var tree: SceneTree = get_tree()
	if tree != null and tree.root != null:
		var platform_cfg: Node = tree.root.get_node_or_null("PlatformConfig")
		if platform_cfg != null and platform_cfg.has_method("is_mobile_ui_active"):
			return bool(platform_cfg.call("is_mobile_ui_active"))
	return OS.get_name() == "Android"

func _setup_visuals() -> void:
	board_view = Board3DClass.new()
	board_view.name = "Board3D"
	add_child(board_view)
	if DisplayServer.get_name() == "headless":
		board_view.build_board(tiles)
	else:
		board_view.set_rendering_active(false)
	board_view.tile_clicked.connect(_on_tile_inspected)
	board_view.dice_clicked.connect(_on_human_roll_pressed)
	board_view.hop_step_played.connect(_on_board_hop_step_played)

	sound_manager = SoundManagerClass.new()
	sound_manager.name = "SoundManager"
	add_child(sound_manager)
	sound_manager.apply_preferences(_preferences)

	var use_mobile_ui: bool = _is_mobile_platform_active()
	if use_mobile_ui:
		hud = AndroidGameHUDClass.new()
		hud.name = "AndroidGameHUD"
	else:
		hud = DesktopGameHUDClass.new()
		hud.name = "DesktopGameHUD"
	add_child(hud)
	hud.bind_core_signals(self)
	hud.set_camera_mode_label(board_view.is_2d_camera_active())
	hud.roll_pressed.connect(_on_human_roll_pressed)
	hud.buy_pressed.connect(_on_human_buy_pressed)
	hud.decline_buy_pressed.connect(_on_human_decline_pressed)
	hud.bail_pressed.connect(_on_human_bail_pressed)
	hud.use_jail_card_pressed.connect(_on_human_use_jail_card_pressed)
	if hud.has_signal("use_passe_porteira_pressed"):
		hud.connect("use_passe_porteira_pressed", Callable(self, "_on_human_use_passe_porteira"))
	if hud.has_signal("pay_pending_rent_pressed"):
		hud.connect("pay_pending_rent_pressed", Callable(self, "_on_human_pay_pending_rent"))
	hud.property_selected.connect(_on_human_property_selected)
	hud.build_pressed.connect(_on_human_build_pressed)
	hud.sell_building_pressed.connect(_on_human_sell_building_pressed)
	hud.build_cart_applied.connect(_on_human_build_cart_applied)
	hud.mortgage_pressed.connect(_on_human_mortgage_pressed)
	hud.end_turn_pressed.connect(_on_human_end_turn_pressed)
	hud.trade_executed.connect(_on_human_trade_executed)
	if hud.has_signal("trade_multi_executed"):
		hud.connect("trade_multi_executed", Callable(self, "_on_human_trade_multi_executed"))
	hud.trade_offer_responded.connect(_on_human_trade_offer_responded)
	hud.auction_bid_submitted.connect(_on_human_auction_bid_submitted)
	hud.auction_pass_submitted.connect(_on_human_auction_pass_submitted)
	hud.auction_owned_requested.connect(_on_human_auction_owned_requested)
	hud.leave_to_bot_requested.connect(_on_human_leave_to_bot_requested)
	hud.forfeit_match_requested.connect(_on_human_forfeit_requested)
	hud.menu_requested.connect(open_setup_screen)
	hud.restart_match_requested.connect(_on_restart_match_requested)
	hud.trophies_requested.connect(_on_trophies_requested)
	hud.quit_game_requested.connect(_on_quit_game_requested)
	hud.camera_toggle_requested.connect(toggle_camera_view)
	hud.camera_follow_toggle_requested.connect(_on_camera_follow_toggled)
	hud.camera_reset_requested.connect(_on_camera_reset_requested)
	hud.camera_zoom_in_requested.connect(_on_camera_zoom_in_requested)
	hud.camera_zoom_out_requested.connect(_on_camera_zoom_out_requested)
	hud.camera_rotate_left_requested.connect(_on_camera_rotate_left_requested)
	hud.camera_rotate_right_requested.connect(_on_camera_rotate_right_requested)
	hud.inspect_tile_requested.connect(_on_tile_inspected)
	hud.player_inspected.connect(_on_player_inspected)
	hud.board_layout_updated.connect(_on_board_layout_updated)
	hud.settings_updated.connect(_on_settings_updated)
	if hud.has_signal("reaction_selected"):
		hud.connect("reaction_selected", Callable(self, "send_local_reaction"))
	if hud.has_signal("tactical_ping_requested"):
		hud.connect("tactical_ping_requested", func(t_idx: int, p_type: String) -> void: send_tactical_ping(t_idx, p_type))
	if hud.has_signal("spectator_camera_focus_requested"):
		hud.connect("spectator_camera_focus_requested", Callable(self, "_on_spectator_camera_focus_requested"))
	if hud.has_signal("spectator_leave_requested"):
		hud.connect("spectator_leave_requested", Callable(self, "_on_spectator_leave_requested"))
	if hud.has_signal("puzzle_restart_requested"):
		hud.connect("puzzle_restart_requested", Callable(self, "restart_current_puzzle"))

	var cam_follow_pref: bool = bool(_preferences.get("camera_follow", true))
	board_view.set_camera_follow_enabled(cam_follow_pref)
	hud.set_camera_follow_label(board_view.is_camera_follow_enabled())
	hud.apply_preferences(_preferences)

	network = NetworkManagerClass.new()
	network.name = "NetworkManager"
	add_child(network)
	network.network_status_changed.connect(_on_network_status_changed)
	network.web_room_code_changed.connect(_on_network_web_room_code_changed)
	network.lobby_synced.connect(_on_network_lobby_synced)
	network.peer_joined_room.connect(_on_network_peer_joined)
	network.peer_left_room.connect(_on_network_peer_left)
	network.peer_rejoined.connect(_on_network_peer_rejoined)
	network.ping_updated.connect(_on_network_ping_updated)
	network.prewarm_status_changed.connect(_on_network_prewarm_status_changed)
	network.reaction_received.connect(_on_network_reaction_received)
	network.tactical_ping_received.connect(_on_network_tactical_ping_received)
	network.connection_failed_error.connect(_on_network_error)
	network.host_disconnected.connect(_on_network_host_disconnected)
	network.client_action_received.connect(_on_network_client_action)
	network.client_lobby_pref_received.connect(_on_network_client_lobby_pref)
	network.remote_match_started.connect(_on_network_remote_match_started)
	network.remote_state_received.connect(_on_network_remote_state_received)
	network.remote_event_received.connect(_on_network_remote_event_received)
	if hud.has_method("bind_network_signals"):
		hud.call("bind_network_signals", network)

	if use_mobile_ui:
		setup_screen = AndroidSetupScreenClass.new()
		setup_screen.name = "AndroidSetupScreen"
	else:
		setup_screen = DesktopSetupScreenClass.new()
		setup_screen.name = "DesktopSetupScreen"
	add_child(setup_screen)
	setup_screen.start_match_requested.connect(start_match_from_setup)
	setup_screen.help_requested.connect(_on_help_requested)
	setup_screen.settings_requested.connect(_on_settings_requested)
	setup_screen.trophies_requested.connect(_on_trophies_requested)
	setup_screen.quit_game_requested.connect(_on_quit_game_requested)
	setup_screen.host_room_requested.connect(_on_host_room_requested)
	setup_screen.join_room_requested.connect(_on_join_room_requested)
	setup_screen.host_web_room_requested.connect(_on_host_web_room_requested)
	setup_screen.join_web_room_requested.connect(_on_join_web_room_requested)
	setup_screen.disconnect_network_requested.connect(_on_disconnect_network_requested)
	setup_screen.lobby_config_changed.connect(_on_lobby_config_changed)
	setup_screen.lobby_slot_pref_requested.connect(_on_setup_lobby_pref_requested)
	setup_screen.rules_mode_changed.connect(set_rules_mode)
	if setup_screen.has_signal("dynamic_options_changed"):
		setup_screen.connect("dynamic_options_changed", Callable(self, "set_dynamic_options"))
	if setup_screen.has_signal("house_rules_changed"):
		setup_screen.connect("house_rules_changed", Callable(self, "set_house_rules"))
	if setup_screen.has_signal("resume_autosave_requested"):
		setup_screen.connect("resume_autosave_requested", Callable(self, "resume_local_autosave"))
	if setup_screen.has_signal("puzzle_selected"):
		setup_screen.connect("puzzle_selected", Callable(self, "load_puzzle_scenario"))
	setup_screen.web_tab_opened.connect(_on_setup_web_tab_opened)
	set_rules_mode(setup_screen.get_rules_mode())
	if setup_screen.has_method("get_dynamic_options"):
		set_dynamic_options(setup_screen.get_dynamic_options())
	if setup_screen.has_method("get_house_rules"):
		set_house_rules(setup_screen.get_house_rules())

	match_loading_overlay = MatchLoadingOverlayClass.new()
	match_loading_overlay.name = "MatchLoadingOverlay"
	add_child(match_loading_overlay)

	intro_screen = IntroScreenClass.new()
	intro_screen.name = "IntroScreen"
	add_child(intro_screen)

func _on_board_layout_updated(board_rect: Rect2) -> void:
	if board_view != null:
		board_view.set_viewport_rect(board_rect)

func _on_help_requested() -> void:
	if hud != null:
		hud.show_help_modal()

func _on_settings_requested() -> void:
	if hud != null:
		hud.apply_preferences(_preferences)
		hud.show_settings_modal()

func _on_trophies_requested() -> void:
	if hud != null:
		hud.show_trophies_modal(get_trophies_status())

func _on_setup_web_tab_opened(signaling_url: String) -> void:
	if network != null:
		network.prewarm_signaling_server(signaling_url)

func _load_achievements() -> void:
	_unlocked_trophies.clear()
	var cfg: ConfigFile = ConfigFile.new()
	if cfg.load(achievements_file_path) != OK:
		return
	for t_def: Dictionary in CAREER_TROPHIES:
		var tid: String = str(t_def.get("id", ""))
		if tid != "" and cfg.has_section_key("trophies", tid):
			var stamp: String = str(cfg.get_value("trophies", tid, ""))
			if stamp != "":
				_unlocked_trophies[tid] = stamp

func _save_achievements() -> void:
	var cfg: ConfigFile = ConfigFile.new()
	for tid: String in _unlocked_trophies.keys():
		cfg.set_value("trophies", tid, _unlocked_trophies[tid])
	var _err: Error = cfg.save(achievements_file_path)

func unlock_trophy(trophy_id: String, show_toast: bool = true) -> bool:
	if trophy_id == "" or _unlocked_trophies.has(trophy_id):
		return false
	var trophy_title: String = trophy_id
	var found: bool = false
	for t_def: Dictionary in CAREER_TROPHIES:
		if str(t_def.get("id", "")) == trophy_id:
			found = true
			trophy_title = str(t_def.get("title", trophy_id))
			break
	if not found:
		return false
	_unlocked_trophies[trophy_id] = Time.get_datetime_string_from_system()
	_save_achievements()
	_log_both("🏆 Troféu de Carreira desbloqueado: %s!" % trophy_title)
	if show_toast and hud != null:
		hud.show_event_toast("Troféu Desbloqueado!", trophy_title, "positive")
	return true

func get_trophies_status() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for t_def: Dictionary in CAREER_TROPHIES:
		var tid: String = str(t_def.get("id", ""))
		var unlocked: bool = _unlocked_trophies.has(tid)
		out.append({
			"id": tid,
			"title": str(t_def.get("title", "")),
			"desc": str(t_def.get("desc", "")),
			"unlocked": unlocked,
			"unlocked_at": str(_unlocked_trophies.get(tid, ""))
		})
	return out

func _on_quit_game_requested() -> void:
	_match_active = false
	_match_session_token += 1
	_bot_turn_token += 1
	_save_preferences()
	if network != null:
		network.disconnect_network("Jogo encerrado.")
	var tree: SceneTree = get_tree()
	if tree != null and not OS.has_feature("web"):
		tree.quit()

func _load_preferences() -> void:
	var cfg: ConfigFile = ConfigFile.new()
	var err: Error = cfg.load(PREFS_FILE_PATH)
	if err != OK:
		return
	_preferences["chance_close_mode"] = str(cfg.get_value("gameplay", "chance_close_mode", "auto"))
	_preferences["chance_auto_duration"] = str(cfg.get_value("gameplay", "chance_auto_duration", "default"))
	_preferences["bot_speed"] = str(cfg.get_value("gameplay", "bot_speed", "normal"))
	_preferences["camera_follow"] = bool(cfg.get_value("visual", "camera_follow", true))
	_preferences["ui_comfort_scale"] = str(cfg.get_value("visual", "ui_comfort_scale", "normal"))
	_preferences["show_event_toasts"] = bool(cfg.get_value("visual", "show_event_toasts", true))
	var legacy_auction_interval: int = int(cfg.get_value("gameplay", "auction_interval_rounds", 3))
	if legacy_auction_interval in ALLOWED_PERIODIC_AUCTION_INTERVALS:
		_house_rules["auction_interval_rounds"] = legacy_auction_interval
	_preferences["audio_enabled"] = bool(cfg.get_value("audio", "audio_enabled", true))
	_preferences["audio_volume"] = clampf(float(cfg.get_value("audio", "audio_volume", 0.75)), 0.0, 1.0)
	_preferences["audio_step_sfx"] = bool(cfg.get_value("audio", "audio_step_sfx", true))
	_preferences["ambient_enabled"] = bool(cfg.get_value("audio", "ambient_enabled", true))
	_preferences["ambient_volume"] = clampf(float(cfg.get_value("audio", "ambient_volume", 0.35)), 0.0, 1.0)
	_preferences["skip_intro"] = bool(cfg.get_value("general", "skip_intro", false))
	_preferences["android_tutorial_seen"] = bool(cfg.get_value("mobile", "android_tutorial_seen", false))
	_preferences["android_tutorial_disabled"] = bool(cfg.get_value("mobile", "android_tutorial_disabled", false))
	_preferences["display_mode"] = str(cfg.get_value("graphics", "display_mode", "windowed"))
	_preferences["window_resolution"] = str(cfg.get_value("graphics", "window_resolution", "1600x900"))
	_preferences["graphics_quality"] = str(cfg.get_value("graphics", "graphics_quality", "high"))

func _save_preferences() -> void:
	var cfg: ConfigFile = ConfigFile.new()
	cfg.set_value("gameplay", "chance_close_mode", str(_preferences.get("chance_close_mode", "auto")))
	cfg.set_value("gameplay", "chance_auto_duration", str(_preferences.get("chance_auto_duration", "default")))
	cfg.set_value("gameplay", "bot_speed", str(_preferences.get("bot_speed", "normal")))
	cfg.set_value("visual", "camera_follow", bool(_preferences.get("camera_follow", true)))
	cfg.set_value("visual", "ui_comfort_scale", str(_preferences.get("ui_comfort_scale", "normal")))
	cfg.set_value("visual", "show_event_toasts", bool(_preferences.get("show_event_toasts", true)))
	cfg.set_value("audio", "audio_enabled", bool(_preferences.get("audio_enabled", true)))
	cfg.set_value("audio", "audio_volume", clampf(float(_preferences.get("audio_volume", 0.75)), 0.0, 1.0))
	cfg.set_value("audio", "audio_step_sfx", bool(_preferences.get("audio_step_sfx", true)))
	cfg.set_value("audio", "ambient_enabled", bool(_preferences.get("ambient_enabled", true)))
	cfg.set_value("audio", "ambient_volume", clampf(float(_preferences.get("ambient_volume", 0.35)), 0.0, 1.0))
	cfg.set_value("general", "skip_intro", bool(_preferences.get("skip_intro", false)))
	cfg.set_value("mobile", "android_tutorial_seen", bool(_preferences.get("android_tutorial_seen", false)))
	cfg.set_value("mobile", "android_tutorial_disabled", bool(_preferences.get("android_tutorial_disabled", false)))
	cfg.set_value("graphics", "display_mode", str(_preferences.get("display_mode", "windowed")))
	cfg.set_value("graphics", "window_resolution", str(_preferences.get("window_resolution", "1600x900")))
	cfg.set_value("graphics", "graphics_quality", str(_preferences.get("graphics_quality", "high")))
	var _save_err: Error = cfg.save(PREFS_FILE_PATH)

func _apply_graphics_preferences() -> void:
	var quality_str: String = str(_preferences.get("graphics_quality", "high"))
	if board_view != null and board_view.has_method("set_graphics_quality"):
		board_view.set_graphics_quality(quality_str)
	if DisplayServer.get_name() == "headless" or OS.get_name() == "Android" or OS.has_feature("web"):
		return
	var disp_mode: String = str(_preferences.get("display_mode", "windowed"))
	if disp_mode == "fullscreen":
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN)
	elif disp_mode == "borderless":
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	else:
		if DisplayServer.window_get_mode() != DisplayServer.WINDOW_MODE_WINDOWED:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		var res_str: String = str(_preferences.get("window_resolution", "1600x900"))
		var parts: PackedStringArray = res_str.split("x", false)
		if parts.size() == 2 and parts[0].is_valid_int() and parts[1].is_valid_int():
			var target_w: int = clampi(int(parts[0]), 960, 3840)
			var target_h: int = clampi(int(parts[1]), 540, 2160)
			var screen_idx: int = DisplayServer.window_get_current_screen()
			var usable: Rect2i = DisplayServer.screen_get_usable_rect(screen_idx)
			var fit_w: int = mini(target_w, usable.size.x)
			var fit_h: int = mini(target_h, usable.size.y)
			var cur_sz: Vector2i = DisplayServer.window_get_size()
			if cur_sz.x != fit_w or cur_sz.y != fit_h:
				DisplayServer.window_set_size(Vector2i(fit_w, fit_h))
				var pos: Vector2i = usable.position + Vector2i(floori(float(usable.size.x - fit_w) * 0.5), floori(float(usable.size.y - fit_h) * 0.5))
				DisplayServer.window_set_position(pos)

func _on_settings_updated(new_prefs: Dictionary) -> void:
	_preferences = new_prefs.duplicate(true)
	if not _preferences.has("player_chance_overrides") or not (_preferences["player_chance_overrides"] is Dictionary):
		_preferences["player_chance_overrides"] = {}
	var cam_follow: bool = bool(_preferences.get("camera_follow", true))
	if board_view != null:
		board_view.set_camera_follow_enabled(cam_follow)
	if sound_manager != null:
		sound_manager.apply_preferences(_preferences)
	if hud != null:
		hud.set_camera_follow_label(cam_follow)
		hud.apply_preferences(_preferences)
	_apply_graphics_preferences()
	_save_preferences()

func _play_sfx(event_name: String) -> void:
	if sound_manager != null:
		sound_manager.play_sfx(event_name)
	if event_name != "hop" and _is_network_host() and _match_active and not _applying_remote_state and _active_net_session_id > 0:
		network.broadcast_match_event(_active_net_session_id, "SFX", { "event": event_name })

func _on_board_hop_step_played() -> void:
	_play_sfx("hop")

func _get_bot_action_delay() -> float:
	var speed_key: String = str(_preferences.get("bot_speed", "normal"))
	return float(BOT_SPEED_DELAYS.get(speed_key, BOT_ACTION_DELAY))

func _resolve_chance_card_prefs(player: Dictionary) -> Dictionary:
	var global_mode: String = str(_preferences.get("chance_close_mode", "auto"))
	var global_dur_key: String = str(_preferences.get("chance_auto_duration", "default"))
	var is_bot: bool = bool(player.get("is_bot", false))

	# Bots nunca aguardam ação manual para não travar a partida
	if is_bot:
		var bot_sec: float = float(CHANCE_BOT_DURATIONS.get(global_dur_key, 2.6))
		return {
			"manual_close": false,
			"duration_sec": bot_sec
		}

	var eff_mode: String = global_mode
	var eff_dur_key: String = global_dur_key
	var overrides_var: Variant = _preferences.get("player_chance_overrides", {})
	if overrides_var is Dictionary:
		var overrides: Dictionary = overrides_var
		var pid_key: String = str(int(player.get("id", 0)))
		if overrides.has(pid_key) and overrides[pid_key] is Dictionary:
			var ov: Dictionary = overrides[pid_key]
			var ov_mode: String = str(ov.get("mode", "inherit"))
			if ov_mode == "auto" or ov_mode == "manual":
				eff_mode = ov_mode
			var ov_dur: String = str(ov.get("duration", ""))
			if CHANCE_AUTO_DURATIONS.has(ov_dur):
				eff_dur_key = ov_dur

	var human_sec: float = float(CHANCE_AUTO_DURATIONS.get(eff_dur_key, 4.5))
	return {
		"manual_close": (eff_mode == "manual"),
		"duration_sec": human_sec
	}

func _on_camera_follow_toggled() -> void:
	if board_view == null:
		return
	var enabled: bool = board_view.toggle_camera_follow()
	_preferences["camera_follow"] = enabled
	_save_preferences()
	if hud != null:
		hud.set_camera_follow_label(enabled)
		hud.apply_preferences(_preferences)

func _on_camera_reset_requested() -> void:
	if board_view != null:
		board_view.reset_camera_framing(true)

func _on_camera_zoom_in_requested() -> void:
	if board_view != null:
		board_view.zoom_in()

func _on_camera_zoom_out_requested() -> void:
	if board_view != null:
		board_view.zoom_out()

func _on_camera_rotate_left_requested() -> void:
	if board_view != null:
		board_view.rotate_camera_step(-45.0)

func _on_camera_rotate_right_requested() -> void:
	if board_view != null:
		board_view.rotate_camera_step(45.0)

func toggle_camera_view() -> void:
	if board_view == null:
		return
	var is_2d: bool = board_view.toggle_camera_view()
	if hud != null:
		hud.set_camera_mode_label(is_2d)

func _on_spectator_camera_focus_requested(pid: int) -> void:
	if board_view == null:
		return
	if pid >= 0 and board_view.has_method("focus_on_player"):
		board_view.call("focus_on_player", pid, true)
	elif board_view.has_method("set_spectator_free_camera"):
		board_view.call("set_spectator_free_camera")

func _on_spectator_leave_requested() -> void:
	leave_spectator_match()
	open_setup_screen()

func _reset_match_state() -> void:
	_match_session_token += 1
	_bot_turn_token += 1
	_auction_bot_token += 1
	_is_bot_thinking = false
	_is_animating = false
	_match_active = false
	players.clear()
	property_owners.clear()
	property_buildings.clear()
	mortgaged_tiles.clear()
	mortgaged_properties_rounds.clear()
	_pending_foreclosure_tiles.clear()
	bank_houses_left = int(board_config.get("max_houses_bank", 32))
	bank_hotels_left = int(board_config.get("max_hotels_bank", 12))
	current_player_index = 0
	current_state = TurnState.WAITING_ROLL
	doubles_count = 0
	current_round = 1
	_current_season_index = 0
	_acted_in_current_round.clear()
	_team_mode = "ffa"
	_team_wallets.clear()
	_active_team_pings.clear()
	_spectator_players.clear()
	if network != null:
		for spec_peer_id: int in network.get_spectator_peer_ids():
			network.set_peer_spectator(spec_peer_id, false)
	_bot_traded_this_turn = false
	_selected_property_tile = -1
	_has_extra_roll = false
	_last_dice_sum = 0
	_last_creditor_id = -1
	_pending_trade_offer.clear()
	_pending_rent_charge.clear()
	_rent_waiver_pacts.clear()
	_secret_missions.clear()
	_local_secret_mission.clear()
	_auction_state.clear()
	_pending_periodic_auction = false
	_auction_round_flag = -1
	_last_periodic_auction_tile = -1
	_last_20_setembro_turn_key = -1
	_toast_event_seq = 0
	_player_auctioned_this_turn = false
	_auction_clock_emit_accum = 0.0
	_last_victory_info.clear()
	_match_stats.clear()
	_net_worth_history.clear()
	_team_net_worth_history.clear()
	_highest_rent_paid = {"amount": 0, "payer_id": -1, "receiver_id": -1, "tile_idx": -1}
	_dice_roll_frequencies.clear()
	_lowest_cash_recovered.clear()
	_lowest_cash_round.clear()
	_total_mortgage_interest_paid.clear()
	_last_snapshot_round = -1
	_victory_modal_shown = false
	_pending_initial_logs.clear()
	_collecting_initial_logs = false
	_pending_bot_after_move = false
	_client_move_anim_until_msec = 0
	_client_action_lock_until_msec = 0
	_is_puzzle_mode = false
	_current_puzzle_scenario = null
	_puzzle_dice_queue.clear()
	_puzzle_turns_used = 0
	_puzzle_completed_emitted = false
	_puzzle_human_player_id = 0
	_last_tile_summary = "Configure a partida para começar"
	_reset_chance_deck()
	if DisplayServer.get_name() != "headless":
		DisplayServer.screen_set_keep_on(false)
	if board_view != null:
		board_view.reset_board_state()
	if sound_manager != null:
		sound_manager.stop_ambient()
	if hud != null:
		hud.reset_hud_state()
		hud.set_match_ui_visible(false)

func open_setup_screen() -> void:
	var was_match_active: bool = _match_active
	if network != null:
		if network.is_host() and was_match_active:
			network.lock_room(false)
			network.broadcast_match_event(_active_net_session_id, "RETURN_TO_LOBBY", {
				"reason": "O Host encerrou a partida e voltou à sala."
			})
		elif network.is_client() and was_match_active:
			network.disconnect_network("Você saiu da sala online.")

	_reset_match_state()
	_is_puzzle_mode = false
	_current_puzzle_scenario = null
	if board_view != null:
		board_view.set_rendering_active(false)
	if sound_manager != null and DisplayServer.get_name() != "headless":
		sound_manager.set_ambient_season("MENU")
	if setup_screen != null:
		setup_screen.open_screen()
		if setup_screen.has_method("refresh_autosave_banner"):
			setup_screen.call("refresh_autosave_banner", get_autosave_summary())
		if setup_screen.has_method("refresh_puzzle_hub"):
			setup_screen.call("refresh_puzzle_hub")
		if network != null and network.is_host():
			_broadcast_current_lobby()
	_sync_hud()

func _on_restart_match_requested() -> void:
	if network != null and network.is_client():
		return
	if _is_puzzle_mode and _current_puzzle_scenario != null:
		restart_current_puzzle()
		return
	if _last_player_configs.is_empty():
		open_setup_screen()
		return
	start_match_from_setup(_last_player_configs)

func _is_accelerated_rules_mode() -> bool:
	return _game_rules_mode == "dynamic" or _game_rules_mode == "express"

func _is_auction_on_decline_active() -> bool:
	return _game_rules_mode == "express" or bool(_house_rules.get("auction_on_decline", false))

func get_default_auction_interval_for_mode(mode_id: String) -> int:
	return 0 if mode_id == "classic" else 3

func _normalize_auction_interval(raw_val: Variant, fallback: int) -> int:
	var iv: int = int(raw_val)
	if iv in ALLOWED_PERIODIC_AUCTION_INTERVALS:
		return iv
	return fallback if (fallback in ALLOWED_PERIODIC_AUCTION_INTERVALS) else 3

func set_house_rules(opts: Dictionary) -> void:
	var cur_auc: int = int(_house_rules.get("auction_interval_rounds", get_default_auction_interval_for_mode(_game_rules_mode)))
	var next_auc: int = _normalize_auction_interval(opts.get("auction_interval_rounds", cur_auc), cur_auc) if opts.has("auction_interval_rounds") else cur_auc
	_house_rules = {
		"auction_on_decline": bool(opts.get("auction_on_decline", _house_rules.get("auction_on_decline", false))),
		"starting_cash": clampi(int(opts.get("starting_cash", _house_rules.get("starting_cash", 2558))), 1000, 10000),
		"rent_in_jail": bool(opts.get("rent_in_jail", _house_rules.get("rent_in_jail", true))),
		"fim_de_safra": bool(opts.get("fim_de_safra", _house_rules.get("fim_de_safra", false))),
		"auction_interval_rounds": next_auc
	}
	if setup_screen != null and setup_screen.has_method("set_house_rules"):
		setup_screen.call("set_house_rules", _house_rules, false)

func get_house_rules() -> Dictionary:
	return _house_rules.duplicate(true)

func get_next_periodic_auction_round() -> int:
	if _is_puzzle_mode:
		return 0
	var interval: int = int(_house_rules.get("auction_interval_rounds", get_default_auction_interval_for_mode(_game_rules_mode)))
	if interval <= 0 or _count_unowned_buyables() <= 0 or _count_active_players() < 2:
		return 0
	if _pending_periodic_auction:
		return current_round
	var rem: int = current_round % interval
	if rem == 0 and _auction_round_flag != current_round and current_round >= interval:
		return current_round
	return current_round + (interval - rem)

func _serialize_mortgage_rounds() -> Dictionary:
	var out: Dictionary = {}
	for k: int in mortgaged_properties_rounds.keys():
		out[str(k)] = mortgaged_properties_rounds[k]
	return out

func _load_mortgage_rounds(source: Dictionary) -> void:
	mortgaged_properties_rounds.clear()
	var raw_rounds: Variant = source.get("mortgaged_properties_rounds", {})
	if raw_rounds is Dictionary:
		for k: Variant in (raw_rounds as Dictionary).keys():
			mortgaged_properties_rounds[int(k)] = int((raw_rounds as Dictionary)[k])
	_pending_foreclosure_tiles.clear()
	var raw_pending: Variant = source.get("pending_foreclosure_tiles", [])
	if raw_pending is Array:
		for v: Variant in (raw_pending as Array):
			_pending_foreclosure_tiles.append(int(v))

func is_fim_de_safra_active() -> bool:
	return _economy_service.is_fim_de_safra_active(
		_game_rules_mode, bool(_house_rules.get("fim_de_safra", false)), current_round
	)

func get_fim_de_safra_tax_percent() -> int:
	return _economy_service.get_fim_de_safra_tax_percent(
		_game_rules_mode, bool(_house_rules.get("fim_de_safra", false)), current_round
	)

func get_fim_de_safra_snapshot() -> Dictionary:
	var enabled: bool = bool(_house_rules.get("fim_de_safra", false)) and _game_rules_mode != "classic"
	var active: bool = is_fim_de_safra_active()
	var countdowns: Dictionary = {}
	if active:
		for tid: int in mortgaged_tiles.keys():
			if not bool(mortgaged_tiles.get(tid, false)) or not property_owners.has(tid):
				continue
			var start_r: int = maxi(int(mortgaged_properties_rounds.get(tid, current_round)), FIM_DE_SAFRA_START_ROUND)
			var elapsed: int = maxi(0, current_round - start_r)
			countdowns[tid] = clampi(FIM_DE_SAFRA_MORTGAGE_LIMIT_ROUNDS - elapsed, 0, FIM_DE_SAFRA_MORTGAGE_LIMIT_ROUNDS)
	return {
		"enabled": enabled,
		"is_active": active,
		"tax_percent": get_fim_de_safra_tax_percent(),
		"rounds_active": maxi(0, current_round - FIM_DE_SAFRA_START_ROUND + 1) if active else 0,
		"mortgage_countdowns": countdowns
	}

func set_rules_mode(mode_id: String) -> void:
	var prev_mode: String = _game_rules_mode
	if mode_id == "express":
		_game_rules_mode = "express"
	elif mode_id == "dynamic":
		_game_rules_mode = "dynamic"
	else:
		_game_rules_mode = "classic"
	if _game_rules_mode != prev_mode and not _applying_remote_state:
		_house_rules["auction_interval_rounds"] = get_default_auction_interval_for_mode(_game_rules_mode)
	if _game_rules_mode == "express":
		_seasons_enabled = true
		_round_limit = EXPRESS_ROUND_LIMIT
		_net_worth_goal = EXPRESS_NET_WORTH_GOAL
		_monopoly_goal = EXPRESS_MONOPOLY_GOAL
		_dynamic_initial_draft = true
		_dynamic_secret_missions = true
	elif _game_rules_mode == "dynamic":
		_seasons_enabled = bool(_dynamic_options.get("seasons_enabled", true))
		_round_limit = maxi(0, int(_dynamic_options.get("round_limit", DYNAMIC_ROUND_LIMIT)))
		_net_worth_goal = maxi(0, int(_dynamic_options.get("net_worth_goal", DYNAMIC_NET_WORTH_GOAL)))
		_monopoly_goal = maxi(0, int(_dynamic_options.get("monopoly_goal", DYNAMIC_MONOPOLY_GOAL)))
		_dynamic_initial_draft = bool(_dynamic_options.get("initial_draft", true))
		_dynamic_secret_missions = bool(_dynamic_options.get("secret_missions", true))
	else:
		_seasons_enabled = false
		_round_limit = 0
		_net_worth_goal = 0
		_monopoly_goal = 0
		_dynamic_initial_draft = false
		_dynamic_secret_missions = false
	if setup_screen != null and setup_screen.get_rules_mode() != _game_rules_mode:
		setup_screen.set_rules_mode(_game_rules_mode, false)

func set_dynamic_options(opts: Dictionary) -> void:
	_dynamic_options = {
		"initial_draft": bool(opts.get("initial_draft", _dynamic_options.get("initial_draft", true))),
		"seasons_enabled": bool(opts.get("seasons_enabled", _dynamic_options.get("seasons_enabled", true))),
		"secret_missions": bool(opts.get("secret_missions", _dynamic_options.get("secret_missions", true))),
		"round_limit": maxi(0, int(opts.get("round_limit", _dynamic_options.get("round_limit", DYNAMIC_ROUND_LIMIT)))),
		"monopoly_goal": maxi(0, int(opts.get("monopoly_goal", _dynamic_options.get("monopoly_goal", DYNAMIC_MONOPOLY_GOAL)))),
		"net_worth_goal": maxi(0, int(opts.get("net_worth_goal", _dynamic_options.get("net_worth_goal", DYNAMIC_NET_WORTH_GOAL))))
	}
	if setup_screen != null and setup_screen.has_method("set_dynamic_options"):
		setup_screen.call("set_dynamic_options", _dynamic_options, false)
	if _game_rules_mode == "dynamic":
		set_rules_mode("dynamic")

func get_dynamic_options() -> Dictionary:
	return _dynamic_options.duplicate(true)

func get_current_season_id() -> String:
	if not _seasons_enabled:
		return ""
	return SEASON_ORDER[clampi(_current_season_index, 0, SEASON_ORDER.size() - 1)]

func is_team_mode() -> bool:
	return _team_mode == "2v2" or _team_mode == "3v3" or _team_mode == "2v2v2"

func get_team_mode() -> String:
	return _team_mode

func get_player_team_id(player_id: int) -> int:
	if not is_team_mode() or player_id < 0:
		return -1
	var p: Dictionary = _get_player_by_id(player_id)
	if p.is_empty():
		return -1
	return int(p.get("team_id", -1))

func are_allied_players(pid_a: int, pid_b: int) -> bool:
	if pid_a < 0 or pid_b < 0:
		return false
	if pid_a == pid_b:
		return true
	if not is_team_mode():
		return false
	var ta: int = get_player_team_id(pid_a)
	var tb: int = get_player_team_id(pid_b)
	return ta >= 0 and ta == tb

func is_player_spectator(player_id: int) -> bool:
	return player_id in _spectator_players

func get_spectator_players() -> Array[int]:
	return _spectator_players.duplicate()

func _has_alive_ally(player_id: int) -> bool:
	if not is_team_mode() or player_id < 0:
		return false
	var my_tid: int = get_player_team_id(player_id)
	if my_tid < 0:
		return false
	for p: Dictionary in players:
		var pid: int = int(p.get("id", -1))
		if pid != player_id and int(p.get("team_id", -1)) == my_tid and not bool(p.get("bankrupt", false)):
			return true
	return false

func _can_player_send_tactical_ping(player_id: int) -> bool:
	if not is_team_mode() or player_id < 0:
		return false
	if get_player_team_id(player_id) < 0:
		return false
	var p: Dictionary = _get_player_by_id(player_id)
	if p.is_empty():
		return false
	if not bool(p.get("bankrupt", false)):
		return true
	return is_player_spectator(player_id) and _has_alive_ally(player_id)

func _enter_spectator_mode(player_id: int) -> void:
	if player_id < 0:
		return
	var p: Dictionary = _get_player_by_id(player_id)
	if p.is_empty():
		return
	if not (player_id in _spectator_players):
		_spectator_players.append(player_id)
	if not bool(p.get("is_bot", false)):
		var peer_id: int = int(p.get("peer_id", 0))
		if peer_id >= 1 and network != null:
			network.set_peer_spectator(peer_id, true)

func is_local_player_spectator() -> bool:
	if not _match_active or current_state == TurnState.GAME_OVER or players.is_empty():
		return false
	if _is_online_match():
		var local_pid: int = _get_local_player_id()
		return local_pid >= 0 and is_player_spectator(local_pid)
	var has_spectator_human: bool = false
	var has_alive_human: bool = false
	for p: Dictionary in players:
		if bool(p.get("is_bot", false)):
			continue
		var pid: int = int(p.get("id", -1))
		if not bool(p.get("bankrupt", false)):
			has_alive_human = true
		elif is_player_spectator(pid):
			has_spectator_human = true
	return has_spectator_human and not has_alive_human

func _get_local_spectator_player_id() -> int:
	if _is_online_match():
		var local_pid: int = _get_local_player_id()
		if local_pid >= 0 and is_player_spectator(local_pid):
			return local_pid
		return -1
	for pid: int in _spectator_players:
		var p: Dictionary = _get_player_by_id(pid)
		if not p.is_empty() and not bool(p.get("is_bot", false)):
			return pid
	return -1

func _build_spectator_allies_snapshot() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not is_local_player_spectator():
		return out
	var spec_pid: int = _get_local_spectator_player_id()
	var spec_tid: int = get_player_team_id(spec_pid)
	var filter_by_team: bool = is_team_mode() and spec_tid >= 0
	for p: Dictionary in players:
		if bool(p.get("bankrupt", false)):
			continue
		var pid: int = int(p.get("id", -1))
		if pid < 0:
			continue
		if filter_by_team and int(p.get("team_id", -1)) != spec_tid:
			continue
		var col_hex: String = str(p.get("color_hex", "")).strip_edges()
		if col_hex == "" and board_view != null:
			col_hex = "#" + board_view.get_player_color(pid).to_html(false)
		var t_id: int = int(p.get("team_id", -1))
		var t_name: String = _get_player_team_label(p, t_id) if (is_team_mode() and t_id >= 0) else ""
		out.append({
			"id": pid,
			"name": _format_public_player_name(p),
			"color_hex": col_hex,
			"money": int(p.get("money", 0)),
			"position": int(p.get("position", 0)),
			"is_bot": bool(p.get("is_bot", false)),
			"team_name": t_name
		})
	return out

func leave_spectator_match(player_id: int = -1) -> bool:
	var target_pid: int = player_id
	if target_pid < 0:
		target_pid = _get_local_spectator_player_id()
		if target_pid < 0:
			target_pid = _get_local_player_id()
	if target_pid < 0 or not is_player_spectator(target_pid):
		return false
	_spectator_players.erase(target_pid)
	var p: Dictionary = _get_player_by_id(target_pid)
	var peer_id: int = int(p.get("peer_id", 0)) if not p.is_empty() else 0
	if peer_id >= 1 and network != null:
		network.set_peer_spectator(peer_id, false)
	if _is_network_client():
		if network != null:
			network.send_spectator_leave_action()
	else:
		if not p.is_empty():
			_log_both("%s saiu do modo espectador." % str(p.get("name", "Estanceiro")))
		if _match_active:
			_sync_hud()
	return true

func has_rent_waiver_pact(pid_a: int, pid_b: int) -> Dictionary:
	if pid_a < 0 or pid_b < 0 or pid_a == pid_b or _rent_waiver_pacts.is_empty():
		return {}
	for pact: Dictionary in _rent_waiver_pacts:
		var rounds_left: int = int(pact.get("rounds_left", 0))
		if rounds_left <= 0:
			continue
		var pa: int = int(pact.get("a", -1))
		var pb: int = int(pact.get("b", -1))
		var direct_match: bool = (pa == pid_a and pb == pid_b) or (pa == pid_b and pb == pid_a)
		var team_match: bool = is_team_mode() and ((are_allied_players(pa, pid_a) and are_allied_players(pb, pid_b)) or (are_allied_players(pa, pid_b) and are_allied_players(pb, pid_a)))
		if direct_match or team_match:
			return pact
	return {}

func _register_rent_waiver_pact(pid_a: int, pid_b: int, duration_rounds: int) -> void:
	var safe_rounds: int = clampi(duration_rounds, 0, 5)
	if safe_rounds <= 0 or pid_a < 0 or pid_b < 0 or pid_a == pid_b:
		return
	var lo: int = mini(pid_a, pid_b)
	var hi: int = maxi(pid_a, pid_b)
	for pact: Dictionary in _rent_waiver_pacts:
		var pa: int = int(pact.get("a", -1))
		var pb: int = int(pact.get("b", -1))
		var same_pair: bool = (pa == lo and pb == hi)
		var same_team_pair: bool = is_team_mode() and ((are_allied_players(pa, pid_a) and are_allied_players(pb, pid_b)) or (are_allied_players(pa, pid_b) and are_allied_players(pb, pid_a)))
		if same_pair or same_team_pair:
			pact["rounds_left"] = maxi(int(pact.get("rounds_left", 0)), safe_rounds)
			return
	_rent_waiver_pacts.append({
		"a": lo,
		"b": hi,
		"rounds_left": safe_rounds
	})

func _is_owned_by_player_or_team(tile_idx: int, player_id: int) -> bool:
	var owner_id: int = property_owners.get(tile_idx, -1)
	if owner_id < 0 or player_id < 0:
		return false
	return are_allied_players(owner_id, player_id)

func _get_actor_or_team_properties(player_id: int) -> Array[int]:
	var result: Array[int] = []
	if not is_team_mode():
		var p: Dictionary = _get_player_by_id(player_id)
		for tid_var: Variant in p.get("properties", []):
			result.append(int(tid_var))
		result.sort()
		return result
	for p: Dictionary in players:
		if are_allied_players(int(p.get("id", -1)), player_id):
			for tid_var: Variant in p.get("properties", []):
				var tid: int = int(tid_var)
				if not (tid in result):
					result.append(tid)
	result.sort()
	return result

func _track_lowest_cash(member: Dictionary, new_cash: int) -> void:
	if bool(member.get("bankrupt", false)) or new_cash <= 0:
		return
	var member_pid: int = int(member.get("id", -1))
	if member_pid < 0:
		return
	if not _lowest_cash_recovered.has(member_pid) or new_cash < int(_lowest_cash_recovered[member_pid]):
		_lowest_cash_recovered[member_pid] = new_cash
		_lowest_cash_round[member_pid] = current_round

func _adjust_player_money(player: Dictionary, delta: int) -> void:
	if player.is_empty():
		return
	var pid: int = int(player.get("id", -1))
	var tid: int = get_player_team_id(pid)
	if is_team_mode() and tid >= 0:
		var updated: int = int(_team_wallets.get(tid, int(player.get("money", 0)))) + delta
		_team_wallets[tid] = updated
		for member: Dictionary in players:
			if int(member.get("team_id", -1)) == tid:
				member["money"] = updated
				_track_lowest_cash(member, updated)
	else:
		var updated: int = int(player.get("money", 0)) + delta
		player["money"] = updated
		_track_lowest_cash(player, updated)

func _build_player_teams_map() -> Dictionary[int, int]:
	var out: Dictionary[int, int] = {}
	if not is_team_mode():
		return out
	for p: Dictionary in players:
		out[int(p.get("id", -1))] = int(p.get("team_id", -1))
	return out

func _count_active_teams() -> int:
	if not is_team_mode():
		return _count_active_players()
	var seen: Dictionary[int, bool] = {}
	for p: Dictionary in players:
		if not bool(p.get("bankrupt", false)):
			seen[int(p.get("team_id", -1))] = true
	return seen.size()

func get_current_season_info() -> Dictionary:
	if not _seasons_enabled:
		return {}
	match get_current_season_id():
		"PRIMAVERA":
			return {
				"id": "PRIMAVERA",
				"label": "Primavera",
				"short_label": "PRIM.",
				"effect_desc": "Brote no Pampa: +25% no Galpão Central e +20% em Companhias/lotes iniciais.",
				"color_hex": "#52B788"
			}
		"VERAO":
			return {
				"id": "VERAO",
				"label": "Verão",
				"short_label": "VERÃO",
				"effect_desc": "Safra & Fandango: +25% em aluguéis dos grupos Laranja, Vermelho e Amarelo.",
				"color_hex": "#F5CA5C"
			}
		"OUTONO":
			return {
				"id": "OUTONO",
				"label": "Outono",
				"short_label": "OUTON.",
				"effect_desc": "Vindima & Obras: -20% no custo para construir casas e estâncias.",
				"color_hex": "#F3722C"
			}
		_:
			return {
				"id": "INVERNO",
				"label": "Inverno",
				"short_label": "INVER.",
				"effect_desc": "Geada & Minuano: Impostos +25%; lotes sem obra rendem -10%.",
				"color_hex": "#4EA8DE"
			}

func start_match_from_setup(player_configs: Array[Dictionary]) -> void:
	if network != null and network.is_client():
		return
	if setup_screen != null and setup_screen.visible:
		set_rules_mode(setup_screen.get_rules_mode())
		if setup_screen.has_method("get_dynamic_options"):
			set_dynamic_options(setup_screen.get_dynamic_options())
		if setup_screen.has_method("get_house_rules"):
			set_house_rules(setup_screen.get_house_rules())
	var saved_configs: Array[Dictionary] = []
	for cfg: Dictionary in player_configs:
		saved_configs.append(cfg.duplicate(true))
	_last_player_configs = saved_configs
	if not _is_online_match():
		clear_local_autosave()

	var is_headless_run: bool = DisplayServer.get_name() == "headless"
	var mode_title: String = "TROPEIRO EXPRESS" if _game_rules_mode == "express" else ("ESTÂNCIA DINÂMICA" if _game_rules_mode == "dynamic" else "CLÁSSICO TRADICIONAL")
	if not is_headless_run and match_loading_overlay != null:
		match_loading_overlay.show_loading(mode_title, "Preparando tabuleiro 3D e escrituras da estância...")

	if board_view != null:
		board_view.cancel_animations()
		if is_headless_run:
			if not board_view.is_board_built():
				board_view.build_board(tiles)
			board_view.set_rendering_active(true)
		else:
			if not board_view.is_board_built():
				var progress_cb: Callable = Callable(match_loading_overlay, "set_progress") if match_loading_overlay != null else Callable()
				await board_view.build_board_async(tiles, progress_cb)
			elif match_loading_overlay != null:
				match_loading_overlay.set_progress(0.65, "Organizando propriedades e bancas do Galpão...")
				var tree_ref: SceneTree = get_tree()
				if tree_ref != null and is_inside_tree():
					await tree_ref.process_frame
			board_view.set_rendering_active(true)

	var vp: Viewport = get_viewport()
	if vp != null:
		var stale_focus: Control = vp.gui_get_focus_owner()
		if stale_focus != null:
			stale_focus.release_focus()
	if hud != null:
		hud.clear_log()
		hud.hide_all_modals()
		hud.set_match_ui_visible(true)
	if network != null and network.is_host():
		_active_net_session_id = network.begin_new_match_session()
		network.lock_room(true)
	else:
		_active_net_session_id = 0
	if not is_headless_run and _is_online_match():
		DisplayServer.screen_set_keep_on(true)
	_victory_modal_shown = false
	_pending_initial_logs.clear()
	_collecting_initial_logs = true
	setup_match(player_configs)
	_collecting_initial_logs = false
	if board_view != null:
		if hud != null:
			board_view.set_viewport_rect(hud.get_board_viewport_rect())
		board_view.setup_tokens(players)
		_sync_board_visuals()
	if network != null and network.is_host():
		var start_snapshot: Dictionary = _build_network_snapshot()
		start_snapshot["initial_logs"] = _pending_initial_logs.duplicate()
		network.broadcast_match_started(_active_net_session_id, start_snapshot)
		if _is_accelerated_rules_mode() and _dynamic_secret_missions:
			for pm: Dictionary in players:
				var p_peer_id: int = int(pm.get("peer_id", 1))
				var pm_id: int = int(pm.get("id", -1))
				if not bool(pm.get("is_bot", false)) and p_peer_id > 1 and _secret_missions.has(pm_id):
					network.send_match_event_to_peer(p_peer_id, _active_net_session_id, "SECRET_MISSION", (_secret_missions[pm_id] as Dictionary).duplicate(true))
	_pending_initial_logs.clear()
	_sync_hud()
	if not is_headless_run and match_loading_overlay != null:
		match_loading_overlay.set_progress(1.0, "Estância pronta! Bom jogo, patrão!")
		match_loading_overlay.hide_loading()
	if _is_mobile_platform_active() and hud != null and DisplayServer.get_name() != "headless":
		var tut_seen: bool = bool(_preferences.get("android_tutorial_seen", false))
		var tut_disabled: bool = bool(_preferences.get("android_tutorial_disabled", false))
		if not tut_seen and not tut_disabled:
			hud.show_tutorial_modal(0)
	call_deferred("_maybe_start_bot_turn")

func _fade_out_transition_banner() -> void:
	if not is_inside_tree() or hud == null:
		return
	await get_tree().create_timer(0.38).timeout
	if is_inside_tree() and hud != null and hud.has_method("hide_transition_banner"):
		hud.call("hide_transition_banner")

func setup_match(player_configs: Array[Dictionary]) -> void:
	var default_start: int = int(board_config.get("starting_money", 2558))
	var start_money: int = clampi(int(_house_rules.get("starting_cash", default_start)), 1000, 10000)
	bank_houses_left = int(board_config.get("max_houses_bank", 32))
	bank_hotels_left = int(board_config.get("max_hotels_bank", 12))

	var bot_count: int = 0
	for cfg: Dictionary in player_configs:
		if bool(cfg.get("is_bot", false)):
			bot_count += 1
	var hidden_profiles: Array[String] = bot_ai.assign_hidden_profiles(bot_count)
	var bot_profile_cursor: int = 0

	players.clear()
	for i: int in range(player_configs.size()):
		var cfg: Dictionary = player_configs[i]
		var is_bot: bool = bool(cfg.get("is_bot", false))
		var assigned_profile: String = ""
		if is_bot:
			var forced_profile: String = str(cfg.get("bot_profile", ""))
			if forced_profile != "":
				assigned_profile = forced_profile
			elif bot_profile_cursor < hidden_profiles.size():
				assigned_profile = hidden_profiles[bot_profile_cursor]
				bot_profile_cursor += 1
			else:
				assigned_profile = BotAIClass.PROFILE_CONSERVADOR

		var peer_owner_id: int = 0 if is_bot else int(cfg.get("peer_id", 1))
		players.append({
			"id": i,
			"peer_id": peer_owner_id,
			"name": str(cfg.get("name", "Jogador %d" % (i + 1))),
			"money": start_money,
			"position": 0,
			"in_jail": false,
			"jail_turns": 0,
			"jail_free_cards": 0,
			"passes_porteira": 0,
			"properties": [],
			"bankrupt": false,
			"is_bot": is_bot,
			"bot_profile": assigned_profile,
			"pawn_id": str(cfg.get("pawn_id", "cuia")),
			"pawn_name": str(cfg.get("pawn_name", "Cuia de Chimarrão")),
			"pawn_code": str(cfg.get("pawn_code", "CU")),
			"color_hex": str(cfg.get("color_hex", "")),
			"team_id": int(cfg.get("team_id", -1)),
			"team_name": str(cfg.get("team_name", "")),
			"team_color_hex": str(cfg.get("team_color_hex", ""))
		})

	_team_wallets.clear()
	_active_team_pings.clear()
	var team_counts: Dictionary[int, int] = {}
	for pl: Dictionary in players:
		var t_id: int = int(pl.get("team_id", -1))
		if t_id >= 0:
			team_counts[t_id] = team_counts.get(t_id, 0) + 1
	if team_counts.size() >= 2:
		var max_per_team: int = 0
		for tc: int in team_counts.values():
			max_per_team = maxi(max_per_team, tc)
		if max_per_team >= 3:
			_team_mode = "3v3"
		elif team_counts.size() >= 3 and max_per_team >= 2:
			_team_mode = "2v2v2"
		elif max_per_team >= 2:
			_team_mode = "2v2"
		else:
			_team_mode = "ffa"
	else:
		_team_mode = "ffa"
	if is_team_mode():
		for t_k: int in team_counts.keys():
			_team_wallets[t_k] = start_money
		for pl: Dictionary in players:
			var t_hex: String = str(pl.get("team_color_hex", "")).strip_edges()
			if t_hex != "":
				pl["color_hex"] = t_hex
	else:
		for pl: Dictionary in players:
			pl["team_id"] = -1
			pl["team_name"] = ""
			pl["team_color_hex"] = ""

	property_owners.clear()
	property_buildings.clear()
	mortgaged_tiles.clear()
	mortgaged_properties_rounds.clear()
	_pending_foreclosure_tiles.clear()
	_pending_trade_offer.clear()
	_pending_rent_charge.clear()
	_rent_waiver_pacts.clear()
	_secret_missions.clear()
	_local_secret_mission.clear()
	_auction_state.clear()
	_pending_periodic_auction = false
	_auction_round_flag = -1
	_last_periodic_auction_tile = -1
	_last_20_setembro_turn_key = -1
	_toast_event_seq = 0
	_player_auctioned_this_turn = false
	_auction_clock_emit_accum = 0.0
	_auction_bot_token += 1
	_last_victory_info.clear()
	current_player_index = 0
	current_state = TurnState.WAITING_ROLL
	doubles_count = 0
	current_round = 1
	_current_season_index = 0
	_acted_in_current_round.clear()
	_bot_traded_this_turn = false
	_selected_property_tile = -1
	_has_extra_roll = false
	_last_dice_sum = 0
	_last_creditor_id = -1
	_match_session_token += 1
	_bot_turn_token += 1
	_is_bot_thinking = false
	_is_animating = false
	_match_active = true
	_last_tile_summary = "Ponto de Partida — Galpão Central"

	_init_match_stats()
	_reset_chance_deck()
	if _is_accelerated_rules_mode():
		if _dynamic_initial_draft:
			_apply_dynamic_initial_draft()
		if _dynamic_secret_missions:
			_assign_secret_missions()
	var mode_badge_txt: String = "Tropeiro Express" if _game_rules_mode == "express" else ("Estância Dinâmica" if _game_rules_mode == "dynamic" else "Clássico")
	var team_badge_txt: String = " • Times %s" % _team_mode.replace("v", "x") if is_team_mode() else ""
	_log_both("Partida (%s%s) iniciada com %d estanceiros! Saldo inicial: %d Pilas." % [mode_badge_txt, team_badge_txt, players.size(), start_money])
	if _is_auction_on_decline_active():
		_log_both("Regra ativa: Leilão ao Recusar — lotes recusados entram imediatamente em disputa!")
	if not bool(_house_rules.get("rent_in_jail", true)):
		_log_both("Regra da Casa: Dono no Xadrez não cobra aluguel.")
	if _seasons_enabled:
		var s_info: Dictionary = get_current_season_info()
		_log_both("Estação inicial: %s — %s" % [str(s_info.get("label", "")), str(s_info.get("effect_desc", ""))])
	if sound_manager != null:
		sound_manager.set_ambient_season(get_current_season_id())
	_log_both("=== Rodada 1 iniciada ===")
	if not players.is_empty():
		_log_both("Vez de %s, tchê!" % str(players[0]["name"]))

func is_puzzle_mode() -> bool:
	return _is_puzzle_mode

func get_puzzle_snapshot() -> Dictionary:
	if not _is_puzzle_mode or _current_puzzle_scenario == null or not (_current_puzzle_scenario is PuzzleScenarioScript):
		return {"is_puzzle_mode": false}
	var puz: PuzzleScenarioScript = _current_puzzle_scenario as PuzzleScenarioScript
	var eval_res: Dictionary = _evaluate_puzzle_objectives()
	var dice_copy: Array[Vector2i] = _puzzle_dice_queue.duplicate()
	return {
		"is_puzzle_mode": true,
		"scenario_id": puz.scenario_id,
		"title": puz.title,
		"description": puz.description,
		"max_turns": puz.max_turns,
		"turns_used": _puzzle_turns_used,
		"turns_remaining": maxi(0, puz.max_turns - _puzzle_turns_used),
		"dice_queue": dice_copy,
		"objectives_status": eval_res.get("objectives_status", []),
		"all_objectives_met": bool(eval_res.get("all_met", false)),
		"completed": _puzzle_completed_emitted
	}

func _normalize_puzzle_group_id(raw_group: String) -> String:
	var upper: String = raw_group.strip_edges().to_upper()
	match upper:
		"GOLD", "OURO", "YELLOW":
			return "AMARELO"
		"BROWN":
			return "MARROM"
		"LIGHT_BLUE", "SKY", "LIGHTBLUE":
			return "AZUL_CLARO"
		"PINK":
			return "ROSA"
		"ORANGE":
			return "LARANJA"
		"RED":
			return "VERMELHO"
		"GREEN":
			return "VERDE"
		"DARK_BLUE", "BLUE", "DARKBLUE":
			return "AZUL_ESCURO"
		_:
			return upper

func _evaluate_puzzle_objectives() -> Dictionary:
	var objectives_status: Array[Dictionary] = []
	if not _is_puzzle_mode or _current_puzzle_scenario == null or not (_current_puzzle_scenario is PuzzleScenarioScript):
		return {"all_met": false, "human_bankrupt": false, "objectives_status": objectives_status}
	var puz: PuzzleScenarioScript = _current_puzzle_scenario as PuzzleScenarioScript
	var human_p: Dictionary = _get_player_by_id(_puzzle_human_player_id)
	var human_bankrupt: bool = human_p.is_empty() or bool(human_p.get("bankrupt", false))
	var human_cash: int = int(human_p.get("money", 0)) if not human_p.is_empty() else 0
	var human_nw: int = _compute_player_net_worth(human_p) if not human_bankrupt else 0
	var human_props: Array[int] = _get_actor_or_team_properties(_puzzle_human_player_id) if not human_p.is_empty() else ([] as Array[int])
	var total_buildings: int = 0
	for tid: int in human_props:
		total_buildings += clampi(int(property_buildings.get(tid, 0)), 0, 5)

	var all_met: bool = not puz.target_objectives.is_empty()
	for obj: Dictionary in puz.target_objectives:
		var obj_type: String = str(obj.get("type", "")).strip_edges()
		var label: String = str(obj.get("label", ""))
		var met: bool = false
		match obj_type:
			"net_worth_above":
				var target_nw: int = int(obj.get("amount", obj.get("target", obj.get("value", 0))))
				met = (not human_bankrupt) and (human_nw >= target_nw)
				if label == "":
					label = "Patrimônio líquido >= P$ %d" % target_nw
			"cash_above":
				var target_cash: int = int(obj.get("amount", obj.get("target", obj.get("value", 0))))
				met = (not human_bankrupt) and (human_cash >= target_cash)
				if label == "":
					label = "Caixa vivo >= P$ %d" % target_cash
			"own_color_group":
				var raw_grp: String = str(obj.get("group", obj.get("target", obj.get("value", ""))))
				var norm_grp: String = _normalize_puzzle_group_id(raw_grp)
				met = (not human_bankrupt) and _has_monopoly(_puzzle_human_player_id, norm_grp)
				if label == "":
					label = "Dominar grupo %s" % norm_grp
			"own_any_in_group":
				var raw_any_grp: String = str(obj.get("group", obj.get("target", obj.get("value", ""))))
				var norm_any_grp: String = _normalize_puzzle_group_id(raw_any_grp)
				if not human_bankrupt:
					for g_tid: int in _get_group_tile_indices(norm_any_grp):
						if _is_owned_by_player_or_team(g_tid, _puzzle_human_player_id):
							met = true
							break
				if label == "":
					label = "Possuir lote do grupo %s" % norm_any_grp
			"min_buildings":
				var target_b: int = int(obj.get("count", obj.get("amount", obj.get("target", obj.get("value", 0)))))
				met = (not human_bankrupt) and (total_buildings >= target_b)
				if label == "":
					label = "Construções >= %d" % target_b
			"survive_without_bankruptcy":
				met = not human_bankrupt
				if label == "":
					label = "Sobreviver sem falência"
			_:
				met = false
		objectives_status.append({
			"type": obj_type,
			"label": label,
			"met": met
		})
		all_met = all_met and met

	return {
		"all_met": all_met,
		"human_bankrupt": human_bankrupt,
		"objectives_status": objectives_status
	}

func check_puzzle_conditions() -> Dictionary:
	if not _is_puzzle_mode or _current_puzzle_scenario == null or not (_current_puzzle_scenario is PuzzleScenarioScript):
		return {}
	var puz: PuzzleScenarioScript = _current_puzzle_scenario as PuzzleScenarioScript
	var eval_res: Dictionary = _evaluate_puzzle_objectives()
	if _puzzle_completed_emitted:
		return eval_res
	var sc_id: String = puz.scenario_id
	var all_met: bool = bool(eval_res.get("all_met", false))
	var human_bankrupt: bool = bool(eval_res.get("human_bankrupt", false))
	var max_t: int = maxi(1, puz.max_turns)
	if all_met and not human_bankrupt:
		_puzzle_completed_emitted = true
		current_state = TurnState.GAME_OVER
		_bot_turn_token += 1
		_is_bot_thinking = false
		_is_animating = false
		var stars: int = 3 if (_puzzle_turns_used == 0 or _puzzle_turns_used < maxi(1, max_t - 1)) else 2
		stars = clampi(stars, 1, 3)
		PuzzleScenarioScript.save_scenario_progress(sc_id, stars, puzzle_progress_file_path)
		_last_tile_summary = "Desafio concluído! %s (%d estrela(s))." % [puz.title, stars]
		_log_both(_last_tile_summary)
		_play_sfx("victory")
		puzzle_completed.emit(sc_id, true, stars)
		_sync_hud()
	elif human_bankrupt or _puzzle_turns_used >= max_t:
		_puzzle_completed_emitted = true
		current_state = TurnState.GAME_OVER
		_bot_turn_token += 1
		_is_bot_thinking = false
		_is_animating = false
		_last_tile_summary = "Desafio falhou: %s." % puz.title
		_log_both(_last_tile_summary)
		_play_sfx("bankrupt")
		puzzle_completed.emit(sc_id, false, 0)
		_sync_hud()
	return eval_res

func _build_puzzle_player_dict(pid: int, cfg: Dictionary, is_bot: bool, assigned_profile: String, default_color: String) -> Dictionary:
	return {
		"id": pid,
		"peer_id": 0 if is_bot else int(cfg.get("peer_id", 1)),
		"name": str(cfg.get("name", ("Rival %d" % pid) if is_bot else "Estanceiro")),
		"money": int(board_config.get("starting_money", 2558)),
		"position": 0,
		"in_jail": false,
		"jail_turns": 0,
		"jail_free_cards": 0,
		"passes_porteira": 0,
		"properties": [],
		"bankrupt": false,
		"is_bot": is_bot,
		"bot_profile": assigned_profile,
		"pawn_id": str(cfg.get("pawn_id", "cuia")),
		"pawn_name": str(cfg.get("pawn_name", "Cuia de Chimarrão")),
		"pawn_code": str(cfg.get("pawn_code", "CU")),
		"color_hex": str(cfg.get("color_hex", default_color)),
		"team_id": -1,
		"team_name": "",
		"team_color_hex": ""
	}

func load_puzzle_scenario(scenario: Resource) -> void:
	if scenario == null or not (scenario is PuzzleScenarioScript):
		return
	var puz: PuzzleScenarioScript = scenario as PuzzleScenarioScript
	_reset_match_state()
	if board_view != null:
		board_view.cancel_animations()

	_game_rules_mode = "classic"
	_seasons_enabled = false
	_dynamic_initial_draft = false
	_dynamic_secret_missions = false
	_round_limit = 0
	_net_worth_goal = 0
	_monopoly_goal = 0
	_house_rules["auction_on_decline"] = false
	_house_rules["fim_de_safra"] = false
	_house_rules["auction_interval_rounds"] = 0
	_team_mode = "ffa"
	_active_net_session_id = 0

	var default_colors: Array[String] = ["#E11D48", "#10B981", "#FACC15", "#2563EB", "#8B5CF6", "#F97316"]
	players.clear()

	if not puz.player_configs.is_empty():
		var bot_count: int = 0
		for cfg: Dictionary in puz.player_configs:
			if bool(cfg.get("is_bot", false)):
				bot_count += 1
		var hidden_profiles: Array[String] = bot_ai.assign_hidden_profiles(bot_count)
		var bot_cursor: int = 0
		for i: int in range(puz.player_configs.size()):
			var cfg: Dictionary = puz.player_configs[i]
			var pid: int = int(cfg.get("id", i))
			var is_bot: bool = bool(cfg.get("is_bot", false))
			var assigned_profile: String = ""
			if is_bot:
				var forced_p: String = str(cfg.get("bot_profile", ""))
				if forced_p != "":
					assigned_profile = forced_p
				elif bot_cursor < hidden_profiles.size():
					assigned_profile = hidden_profiles[bot_cursor]
					bot_cursor += 1
				else:
					assigned_profile = BotAIClass.PROFILE_CONSERVADOR
			players.append(_build_puzzle_player_dict(pid, cfg, is_bot, assigned_profile, default_colors[i % default_colors.size()]))
	else:
		var pid_set: Dictionary[int, bool] = {0: true}
		for k_cash: int in puz.initial_cash.keys():
			if k_cash >= 0:
				pid_set[k_cash] = true
		for k_pos: int in puz.initial_positions.keys():
			if k_pos >= 0:
				pid_set[k_pos] = true
		for v_owner: int in puz.initial_ownership.values():
			if v_owner >= 0:
				pid_set[v_owner] = true
		var sorted_pids: Array[int] = []
		for pid_key: int in pid_set.keys():
			sorted_pids.append(pid_key)
		sorted_pids.sort()
		if sorted_pids.size() < 2:
			var fallback_rival: int = 1
			while pid_set.has(fallback_rival):
				fallback_rival += 1
			sorted_pids.append(fallback_rival)
		var bot_count_auto: int = 0
		for pid_val: int in sorted_pids:
			if pid_val > 0:
				bot_count_auto += 1
		var hidden_auto: Array[String] = bot_ai.assign_hidden_profiles(bot_count_auto)
		var auto_cursor: int = 0
		for idx_s: int in range(sorted_pids.size()):
			var pid_val: int = sorted_pids[idx_s]
			var is_b: bool = (pid_val > 0)
			var prof: String = ""
			if is_b:
				if auto_cursor < hidden_auto.size():
					prof = hidden_auto[auto_cursor]
					auto_cursor += 1
				else:
					prof = BotAIClass.PROFILE_CONSERVADOR
			players.append(_build_puzzle_player_dict(pid_val, {}, is_b, prof, default_colors[idx_s % default_colors.size()]))

	if players.size() < 2:
		var extra_pid: int = 1
		while not _get_player_by_id(extra_pid).is_empty():
			extra_pid += 1
		var extra_prof: String = BotAIClass.PROFILE_CONSERVADOR
		players.append(_build_puzzle_player_dict(extra_pid, {}, true, extra_prof, default_colors[players.size() % default_colors.size()]))

	var default_start_cash: int = int(board_config.get("starting_money", 2558))
	var tile_count: int = maxi(1, tiles.size())
	for p: Dictionary in players:
		var pid: int = int(p["id"])
		p["money"] = int(puz.initial_cash.get(pid, default_start_cash))
		p["position"] = posmod(int(puz.initial_positions.get(pid, 0)), tile_count)

	for t_idx: int in puz.initial_ownership.keys():
		if t_idx < 0 or t_idx >= tiles.size():
			continue
		var owner_pid: int = int(puz.initial_ownership[t_idx])
		var owner_p: Dictionary = _get_player_by_id(owner_pid)
		if owner_p.is_empty():
			continue
		property_owners[t_idx] = owner_pid
		var owner_props: Array = owner_p["properties"]
		if not (t_idx in owner_props):
			owner_props.append(t_idx)

	bank_houses_left = int(board_config.get("max_houses_bank", 32))
	bank_hotels_left = int(board_config.get("max_hotels_bank", 12))
	for t_idx: int in puz.initial_buildings.keys():
		if t_idx < 0 or t_idx >= tiles.size():
			continue
		if str(tiles[t_idx].get("type", "")) != "PROPERTY":
			continue
		var req_lvl: int = clampi(int(puz.initial_buildings[t_idx]), 0, 5)
		if req_lvl == 0:
			continue
		if req_lvl >= 5:
			if bank_hotels_left > 0:
				property_buildings[t_idx] = 5
				bank_hotels_left -= 1
		else:
			var houses_to_place: int = mini(req_lvl, bank_houses_left)
			if houses_to_place > 0:
				property_buildings[t_idx] = houses_to_place
				bank_houses_left -= houses_to_place

	for t_idx: int in puz.initial_mortgages.keys():
		if t_idx < 0 or t_idx >= tiles.size():
			continue
		if bool(puz.initial_mortgages[t_idx]) and property_owners.has(t_idx):
			mortgaged_tiles[t_idx] = true

	_is_puzzle_mode = true
	_current_puzzle_scenario = puz
	_puzzle_dice_queue = puz.deterministic_dice_queue.duplicate()
	_puzzle_turns_used = 0
	_puzzle_completed_emitted = false
	_puzzle_human_player_id = int(players[0].get("id", 0))
	for p: Dictionary in players:
		if not bool(p.get("is_bot", false)):
			_puzzle_human_player_id = int(p.get("id", 0))
			break

	current_player_index = 0
	for p_idx: int in range(players.size()):
		if int(players[p_idx].get("id", -1)) == _puzzle_human_player_id:
			current_player_index = p_idx
			break

	_match_active = true
	current_state = TurnState.WAITING_ROLL
	doubles_count = 0
	current_round = 1
	_selected_property_tile = -1
	_last_tile_summary = "%s — %s" % [puz.title, puz.description]

	_init_match_stats()
	var vp: Viewport = get_viewport()
	if vp != null:
		var stale_focus: Control = vp.gui_get_focus_owner()
		if stale_focus != null:
			stale_focus.release_focus()
	if setup_screen != null:
		setup_screen.close_screen()
	if hud != null:
		hud.clear_log()
		hud.hide_all_modals()
		hud.set_match_ui_visible(true)
	if board_view != null:
		if not board_view.is_board_built():
			board_view.build_board(tiles)
		board_view.set_rendering_active(true)
		if hud != null:
			board_view.set_viewport_rect(hud.get_board_viewport_rect())
		board_view.setup_tokens(players)
		_sync_board_visuals()
	if sound_manager != null and DisplayServer.get_name() != "headless":
		sound_manager.set_ambient_season(get_current_season_id())

	_log_both("Modo Puzzle iniciado: %s (Limite: %d turno(s))." % [puz.title, puz.max_turns])
	_sync_hud()
	check_puzzle_conditions()

func restart_current_puzzle() -> void:
	if _current_puzzle_scenario != null:
		load_puzzle_scenario(_current_puzzle_scenario)

func _would_complete_monopoly(player_id: int, tile_idx: int) -> bool:
	if tile_idx < 0 or tile_idx >= tiles.size():
		return false
	var t: Dictionary = tiles[tile_idx]
	if str(t.get("type", "")) != "PROPERTY":
		return false
	var g_name: String = str(t.get("group", ""))
	if g_name == "":
		return false
	for g_tid: int in _get_group_tile_indices(g_name):
		if g_tid != tile_idx and not _is_owned_by_player_or_team(g_tid, player_id):
			return false
	return true

func _apply_dynamic_initial_draft() -> void:
	var max_price: int = 220 if _game_rules_mode == "express" else 200
	var draft_target: int = 3 if _game_rules_mode == "express" else 2
	var candidates: Array[int] = []
	for i: int in range(tiles.size()):
		var t: Dictionary = tiles[i]
		var tt: String = str(t.get("type", ""))
		if (tt == "PROPERTY" or tt == "COMPANY") and int(t.get("price", 999)) <= max_price and not property_owners.has(i):
			candidates.append(i)
	candidates.shuffle()
	for p: Dictionary in players:
		var pid: int = int(p.get("id", -1))
		var p_props: Array = p.get("properties", [])
		var picked_names: Array[String] = []
		var picked_count: int = 0
		for c_idx: int in range(candidates.size()):
			var tid: int = candidates[c_idx]
			if property_owners.has(tid):
				continue
			if _would_complete_monopoly(pid, tid):
				continue
			property_owners[tid] = pid
			p_props.append(tid)
			picked_names.append(str(tiles[tid].get("name", "Lote")))
			picked_count += 1
			if picked_count >= draft_target:
				break
		if not picked_names.is_empty():
			_log_both("Draft Inicial: %s recebeu %s." % [str(p.get("name", "Estanceiro")), " e ".join(picked_names)])

func _assign_secret_missions() -> void:
	_secret_missions.clear()
	_local_secret_mission.clear()
	if _game_rules_mode == "classic" or not _dynamic_secret_missions or players.is_empty():
		return
	var pool: Array[Dictionary] = []
	for m_def: Dictionary in SECRET_MISSIONS:
		pool.append(m_def.duplicate(true))
	pool.shuffle()

	if is_team_mode():
		var team_missions: Dictionary[int, Dictionary] = {}
		var team_idx_cursor: int = 0
		for p: Dictionary in players:
			var pid: int = int(p.get("id", -1))
			var tid: int = get_player_team_id(pid)
			if pid < 0 or tid < 0:
				continue
			if not team_missions.has(tid):
				var chosen_t: Dictionary = {}
				for offset: int in range(pool.size()):
					var cand: Dictionary = pool[(team_idx_cursor + offset) % pool.size()]
					if not _check_secret_mission_condition(p, str(cand.get("id", ""))):
						chosen_t = cand.duplicate(true)
						break
				if chosen_t.is_empty():
					chosen_t = pool[team_idx_cursor % pool.size()].duplicate(true)
				chosen_t["completed"] = false
				chosen_t["team_id"] = tid
				team_missions[tid] = chosen_t
				team_idx_cursor += 1
			_secret_missions[pid] = (team_missions[tid] as Dictionary).duplicate(true)
		return

	var cursor: int = 0
	for p: Dictionary in players:
		var pid: int = int(p.get("id", -1))
		if pid < 0:
			continue
		var chosen: Dictionary = {}
		for offset: int in range(pool.size()):
			var cand: Dictionary = pool[(cursor + offset) % pool.size()]
			if not _check_secret_mission_condition(p, str(cand.get("id", ""))):
				chosen = cand.duplicate(true)
				break
		if chosen.is_empty():
			chosen = pool[cursor % pool.size()].duplicate(true)
		chosen["completed"] = false
		_secret_missions[pid] = chosen
		cursor += 1

func get_secret_mission_for_player(player_id: int) -> Dictionary:
	if _secret_missions.has(player_id):
		return (_secret_missions[player_id] as Dictionary).duplicate(true)
	return {}

func get_local_secret_mission() -> Dictionary:
	if _game_rules_mode == "classic" or not _dynamic_secret_missions or not _match_active:
		return {}
	if _is_network_client():
		return _local_secret_mission.duplicate(true)
	var local_pid: int = _get_local_player_id() if _is_online_match() else -1
	if local_pid < 0 and not players.is_empty():
		var active_p: Dictionary = players[current_player_index] if (current_player_index >= 0 and current_player_index < players.size()) else players[0]
		if not bool(active_p.get("is_bot", false)):
			local_pid = int(active_p.get("id", -1))
		else:
			var human_count: int = 0
			var sole_human_pid: int = -1
			for p: Dictionary in players:
				if not bool(p.get("is_bot", false)) and not bool(p.get("bankrupt", false)):
					human_count += 1
					sole_human_pid = int(p.get("id", -1))
			if human_count == 1:
				local_pid = sole_human_pid
	if local_pid >= 0:
		return get_secret_mission_for_player(local_pid)
	return {}

func _check_secret_mission_condition(player: Dictionary, mission_id: String) -> bool:
	var pid: int = int(player.get("id", -1))
	if pid < 0 or bool(player.get("bankrupt", false)):
		return false
	var owned_props: Array[int] = _get_actor_or_team_properties(pid)
	match mission_id:
		"CONSTRUCTOR":
			var b_sum: int = 0
			for tid: int in owned_props:
				b_sum += property_buildings.get(tid, 0)
			return b_sum >= 4
		"MAGNATE":
			return int(player.get("money", 0)) >= 4000
		"BARON":
			return owned_props.size() >= 6
		"UTILITY_KING":
			var comp_cnt: int = 0
			for tid: int in owned_props:
				if tid >= 0 and tid < tiles.size() and str(tiles[tid].get("type", "")) == "COMPANY":
					comp_cnt += 1
			return comp_cnt >= 2
		"LANDLORD":
			return _count_player_monopolies(pid) >= 1
		"ESTANCIA_REAL":
			for tid: int in owned_props:
				if property_buildings.get(tid, 0) >= 5:
					return true
			return false
		"TERRAS_DIVERSAS":
			var groups_owned: Dictionary[String, bool] = {}
			for tid: int in owned_props:
				if tid >= 0 and tid < tiles.size():
					var t_d: Dictionary = tiles[tid]
					if str(t_d.get("type", "")) == "PROPERTY":
						var g_n: String = str(t_d.get("group", ""))
						if g_n != "":
							groups_owned[g_n] = true
			return groups_owned.size() >= 4
		"SETE_ESCRITURAS":
			if owned_props.size() < 5:
				return false
			for tid: int in owned_props:
				if mortgaged_tiles.get(tid, false):
					return false
			return true
	return false

func _evaluate_secret_missions() -> void:
	if _game_rules_mode == "classic" or not _dynamic_secret_missions or not _match_active or _is_network_client():
		return
	var completed_teams: Dictionary[int, bool] = {}
	for p: Dictionary in players:
		var pid: int = int(p.get("id", -1))
		if pid < 0 or bool(p.get("bankrupt", false)) or not _secret_missions.has(pid):
			continue
		var p_tid: int = get_player_team_id(pid)
		if is_team_mode() and p_tid >= 0 and completed_teams.has(p_tid):
			continue
		var m: Dictionary = _secret_missions[pid]
		if bool(m.get("completed", false)):
			continue
		var mid: String = str(m.get("id", ""))
		if _check_secret_mission_condition(p, mid):
			m["completed"] = true
			if is_team_mode() and p_tid >= 0:
				completed_teams[p_tid] = true
				for ally: Dictionary in players:
					var ally_id: int = int(ally.get("id", -1))
					if get_player_team_id(ally_id) == p_tid and _secret_missions.has(ally_id):
						(_secret_missions[ally_id] as Dictionary)["completed"] = true
			var reward: int = int(m.get("reward", SECRET_MISSION_REWARD))
			_adjust_player_money(p, reward)
			var m_title: String = str(m.get("title", "Missão Secreta"))
			var actor_lbl: String = ("Equipe %s" % str(p.get("team_name", ""))) if is_team_mode() else str(p.get("name", "Estanceiro"))
			_log_both("Missão Secreta cumprida! %s concluiu '%s' e recebeu +%d Pilas!" % [actor_lbl, m_title, reward])
			_play_sfx("mission_done")
			_toast_event_seq += 1
			var mission_toast_id: int = _toast_event_seq
			var local_mission_toast_sent: bool = false
			for target_p: Dictionary in players:
				var tp_id: int = int(target_p.get("id", -1))
				if tp_id != pid and not (is_team_mode() and are_allied_players(tp_id, pid)):
					continue
				if bool(target_p.get("is_bot", false)):
					continue
				var p_peer: int = int(target_p.get("peer_id", 1))
				if _is_network_host() and p_peer > 1:
					network.send_match_event_to_peer(p_peer, _active_net_session_id, "SECRET_MISSION", m.duplicate(true))
					network.send_match_event_to_peer(p_peer, _active_net_session_id, "TOAST", {
						"title": "Missão Cumprida!",
						"detail": "%s: +%d Pilas creditados." % [m_title, reward],
						"tone": "positive",
						"event_id": mission_toast_id,
						"is_hero": true
					})
				elif hud != null and not local_mission_toast_sent:
					local_mission_toast_sent = true
					hud.show_event_toast("Missão Cumprida!", "%s: +%d Pilas creditados." % [m_title, reward], "positive", mission_toast_id, true)

func _build_deed_inspection_info(tile_idx: int) -> Dictionary:
	var tile: Dictionary = tiles[tile_idx]
	var tile_type: String = str(tile.get("type", ""))
	var is_owned: bool = property_owners.has(tile_idx)
	var owner_id: int = property_owners.get(tile_idx, -1)
	var owner: Dictionary = _get_player_by_id(owner_id) if is_owned else {}
	var owner_name: String = str(owner.get("name", "")) if not owner.is_empty() else ""
	var owner_pawn: String = str(owner.get("pawn_name", "")) if not owner.is_empty() else ""
	var owner_color: Color = board_view.get_player_color(owner_id) if (is_owned and board_view != null) else Color.WHITE
	var group_name: String = str(tile.get("group", ""))
	var has_monopoly: bool = is_owned and _has_monopoly(owner_id, group_name)

	var active_pid: int = int(players[current_player_index].get("id", -1)) if (not players.is_empty() and current_player_index >= 0 and current_player_index < players.size()) else -1
	var is_local_spec: bool = is_local_player_spectator()
	var human_can_act: bool = (not is_local_spec) and (active_pid >= 0) and (not _is_human_input_blocked()) and (not _is_auction_active())
	var is_owner_active: bool = is_owned and are_allied_players(owner_id, active_pid) and human_can_act
	var can_trade_this_tile: bool = (
		is_owned
		and not are_allied_players(owner_id, active_pid)
		and human_can_act
		and _can_open_trade()
		and not _group_has_buildings(tile_idx)
	)
	var can_offer_in_trade: bool = (
		is_owner_active
		and _can_open_trade()
		and not _group_has_buildings(tile_idx)
	)
	var can_cart_this_tile: bool = (
		is_owner_active
		and tile_type == "PROPERTY"
		and has_monopoly
	)
	var can_auction_owned: bool = (
		is_owner_active
		and _can_auction_owned_tile(active_pid, tile_idx)
	)
	var group_peers: Array[Dictionary] = []
	if tile_type == "PROPERTY" and group_name != "":
		for g_tid: int in _get_group_tile_indices(group_name):
			var g_tile: Dictionary = tiles[g_tid]
			var g_owned: bool = property_owners.has(g_tid)
			var g_owner_id: int = property_owners.get(g_tid, -1)
			var g_owner_col: Color = board_view.get_player_color(g_owner_id) if (g_owned and board_view != null) else Color("#3A4D43")
			group_peers.append({
				"tile_index": g_tid,
				"name": str(g_tile.get("name", "Lote %d" % g_tid)),
				"is_current": (g_tid == tile_idx),
				"is_owned": g_owned,
				"owner_id": g_owner_id,
				"owner_color_hex": "#" + g_owner_col.to_html(false)
			})

	var can_build: bool = is_owner_active and _can_build_on(active_pid, tile_idx)
	var build_label: String = "+Casa"
	if tile_type == "PROPERTY":
		var h_cost: int = _get_effective_house_cost(tile)
		var cur_lvl: int = property_buildings.get(tile_idx, 0)
		build_label = "+Hotel (P$ %d)" % h_cost if cur_lvl == 4 else "+Casa (P$ %d)" % h_cost

	var can_sell: bool = is_owner_active and _can_sell_building_on(active_pid, tile_idx)
	var sell_label: String = "-Casa"
	var cur_lvl_s: int = property_buildings.get(tile_idx, 0)
	var refund_unit: int = _get_building_sell_value(tile)
	if cur_lvl_s >= 5:
		sell_label = "Vender Hotel (+P$ %d)" % refund_unit
	elif cur_lvl_s > 0:
		sell_label = "Vender Casa (+P$ %d)" % refund_unit

	var can_mortgage: bool = is_owner_active and _can_toggle_mortgage(active_pid, tile_idx)
	var mortgage_label: String = "Hipotecar"
	if mortgaged_tiles.get(tile_idx, false):
		mortgage_label = "Desipotecar (-P$ %d)" % _get_redeem_cost(tile)
	elif tile_type == "PROPERTY" or tile_type == "COMPANY":
		mortgage_label = "Hipotecar (+P$ %d)" % _get_mortgage_value(tile)

	var simulation_levels: Array[Dictionary] = []
	if tile_type == "PROPERTY":
		simulation_levels = TradeAndAuctionHelper.calculate_all_deed_simulations(
			tile_idx,
			tiles,
			property_buildings,
			property_owners,
			mortgaged_tiles,
			bank_houses_left,
			bank_hotels_left,
			_build_player_teams_map(),
			_get_effective_house_cost_multiplier()
		)

	var current_rent: int = 0
	if is_owned and not bool(mortgaged_tiles.get(tile_idx, false)) and tile_type == "PROPERTY":
		current_rent = _calculate_rent(tile, tile_idx, owner_id, 7)

	var group_total_count: int = group_peers.size()
	var group_owned_count: int = 0
	var ref_group_pid: int = owner_id if is_owned else active_pid
	if ref_group_pid >= 0:
		for peer: Dictionary in group_peers:
			var peer_owner_id: int = int(peer.get("owner_id", -1))
			if peer_owner_id >= 0 and (peer_owner_id == ref_group_pid or are_allied_players(peer_owner_id, ref_group_pid)):
				group_owned_count += 1

	var can_buy_tile: bool = (
		not is_local_spec
		and not is_owned
		and human_can_act
		and active_pid >= 0
		and int(players[current_player_index].get("position", -1)) == tile_idx
		and _can_buy_current_tile()
	)
	var buy_tile_label: String = ("Comprar (P$ %d)" % int(tile.get("price", 0))) if can_buy_tile else ""
	var can_spectator_ping: bool = is_local_spec and is_team_mode() and _can_player_send_tactical_ping(_get_local_spectator_player_id())

	return {
		"tile_index": tile_idx,
		"tile": tile,
		"effective_house_cost": _get_effective_house_cost(tile),
		"mortgage_value": _get_mortgage_value(tile),
		"redeem_cost": _get_redeem_cost(tile),
		"unmortgage_interest_rate": float(board_config.get("unmortgage_interest_rate", 0.1)),
		"is_owned": is_owned,
		"owner_id": owner_id,
		"owner_name": owner_name,
		"owner_team_name": str(owner.get("team_name", "")) if (is_owned and is_team_mode() and not owner.is_empty()) else "",
		"owner_pawn": owner_pawn,
		"owner_color": owner_color,
		"is_mortgaged": mortgaged_tiles.get(tile_idx, false),
		"building_level": property_buildings.get(tile_idx, 0),
		"has_monopoly": has_monopoly,
		"is_owner_active": false if is_local_spec else is_owner_active,
		"can_build": false if is_local_spec else can_build,
		"build_label": build_label,
		"can_sell_building": false if is_local_spec else can_sell,
		"sell_building_label": sell_label,
		"can_mortgage": false if is_local_spec else can_mortgage,
		"mortgage_label": mortgage_label,
		"can_offer_in_trade": false if is_local_spec else can_offer_in_trade,
		"can_propose_trade": false if is_local_spec else can_trade_this_tile,
		"can_open_build_cart": false if is_local_spec else can_cart_this_tile,
		"can_auction_owned": false if is_local_spec else can_auction_owned,
		"group_peers": group_peers,
		"simulation_levels": simulation_levels,
		"current_rent": current_rent,
		"group_owned_count": group_owned_count,
		"group_total_count": group_total_count,
		"can_buy_tile": false if is_local_spec else can_buy_tile,
		"buy_tile_label": buy_tile_label,
		"is_read_only_spectator": is_local_spec,
		"can_spectator_ping": can_spectator_ping
	}

func _on_tile_inspected(tile_idx: int) -> void:
	if not _match_active or hud == null:
		return
	if tile_idx < 0 or tile_idx >= tiles.size():
		return
	hud.show_deed_modal(_build_deed_inspection_info(tile_idx))

func _build_portfolio_inspection_info(player_id: int) -> Dictionary:
	var target: Dictionary = _get_player_by_id(player_id)
	if target.is_empty():
		return {}

	var active_pid: int = int(players[current_player_index].get("id", -1)) if (not players.is_empty() and current_player_index >= 0 and current_player_index < players.size()) else -1
	var can_manage_owner: bool = (
		active_pid >= 0
		and are_allied_players(active_pid, player_id)
		and (not is_local_player_spectator())
		and (not _is_human_input_blocked())
		and (not _is_auction_active())
	)

	var deeds_list: Array[Dictionary] = []
	var mono_seen: Dictionary[String, bool] = {}
	var monopolies: Array[Dictionary] = []
	var houses_total: int = 0
	var hotels_total: int = 0
	var mortgaged_count: int = 0

	var sorted_ids: Array[int] = _get_actor_or_team_properties(player_id)

	for tid: int in sorted_ids:
		if tid < 0 or tid >= tiles.size():
			continue
		var tile: Dictionary = tiles[tid]
		var tile_type: String = str(tile.get("type", ""))
		var group_name: String = str(tile.get("group", ""))
		var color_hex: String = str(tile.get("color", ""))
		if color_hex == "":
			color_hex = "#4EA8DE" if tile_type == "COMPANY" else "#365C4E"
		var b_lvl: int = property_buildings.get(tid, 0)
		var is_mort: bool = mortgaged_tiles.get(tid, false)
		var has_mono: bool = (tile_type == "PROPERTY") and _has_monopoly(player_id, group_name)

		if is_mort:
			mortgaged_count += 1
		if b_lvl >= 5:
			hotels_total += 1
		elif b_lvl > 0:
			houses_total += b_lvl

		if has_mono and group_name != "" and not mono_seen.has(group_name):
			mono_seen[group_name] = true
			monopolies.append({
				"group": group_name,
				"color_hex": color_hex
			})

		var rent_text: String = ""
		if is_mort:
			rent_text = "Sem aluguel (hipotecada)"
		elif tile_type == "COMPANY":
			var mult: int = int(tile.get("multiplier", 50))
			var spring_tag: String = " (+20% Primavera)" if (_seasons_enabled and get_current_season_id() == "PRIMAVERA") else ""
			rent_text = "Aluguel: dados × P$ %d%s" % [mult, spring_tag]
		elif tile_type == "PROPERTY":
			var rent_val: int = _calculate_rent(tile, tid, player_id, 7)
			rent_text = "Aluguel atual: P$ %d" % rent_val

		var m_val: int = _get_mortgage_value(tile)
		var r_cost: int = _get_redeem_cost(tile)
		var sell_val: int = _get_building_sell_value(tile)
		var can_mort: bool = can_manage_owner and _can_toggle_mortgage(player_id, tid)
		var can_sell: bool = can_manage_owner and _can_sell_building_on(player_id, tid)
		var mort_lbl: String = ("Desipotecar (-P$ %d)" % r_cost) if is_mort else ("Hipotecar (+P$ %d)" % m_val)
		var sell_lbl: String = ("-Hotel (+P$ %d)" % sell_val) if b_lvl >= 5 else ("-Casa (+P$ %d)" % sell_val)

		deeds_list.append({
			"tile_index": tid,
			"owner_id": int(property_owners.get(tid, -1)),
			"name": str(tile.get("name", "Casa %d" % tid)),
			"group": group_name if group_name != "" else ("Companhia" if tile_type == "COMPANY" else ""),
			"color_hex": color_hex,
			"tile_type": tile_type,
			"building_level": b_lvl,
			"is_mortgaged": is_mort,
			"has_monopoly": has_mono,
			"rent_text": rent_text,
			"mortgage_value": m_val,
			"redeem_cost": r_cost,
			"can_mortgage": can_mort,
			"mortgage_label": mort_lbl,
			"can_sell_building": can_sell,
			"sell_building_label": sell_lbl
		})

	var p_color: Color = board_view.get_player_color(player_id) if board_view != null else Color("#2A9D8F")
	return {
		"id": player_id,
		"name": str(target.get("name", "Estanceiro")),
		"is_bot": bool(target.get("is_bot", false)),
		"is_bankrupt": bool(target.get("bankrupt", false)),
		"in_jail": bool(target.get("in_jail", false)),
		"jail_free_cards": int(target.get("jail_free_cards", 0)),
		"passes_porteira": int(target.get("passes_porteira", 0)),
		"is_dynamic_mode": is_passe_porteira_enabled(),
		"money": int(target.get("money", 0)),
		"max_liquidatable": _get_max_liquidatable_cash(player_id),
		"can_manage_owner": can_manage_owner,
		"pawn_id": str(target.get("pawn_id", "cuia")),
		"pawn_name": str(target.get("pawn_name", "")),
		"team_name": str(target.get("team_name", "")) if is_team_mode() else "",
		"color": p_color,
		"houses_total": houses_total,
		"hotels_total": hotels_total,
		"mortgaged_count": mortgaged_count,
		"monopolies": monopolies,
		"deeds": deeds_list
	}

func _on_player_inspected(player_id: int) -> void:
	if not _match_active or hud == null:
		return
	var info: Dictionary = _build_portfolio_inspection_info(player_id)
	if not info.is_empty():
		hud.show_player_portfolio_modal(info)

func _is_current_player_bot() -> bool:
	if not _match_active or players.is_empty() or current_player_index < 0 or current_player_index >= players.size():
		return false
	var current_player: Dictionary = players[current_player_index]
	return bool(current_player.get("is_bot", false)) and not bool(current_player.get("bankrupt", false))

func _is_current_player_bot_owner() -> bool:
	if not _match_active or players.is_empty() or current_player_index < 0 or current_player_index >= players.size():
		return false
	return bool(players[current_player_index].get("is_bot", false))

func _is_current_player_bankrupt() -> bool:
	if not _match_active or players.is_empty() or current_player_index < 0 or current_player_index >= players.size():
		return false
	return bool(players[current_player_index].get("bankrupt", false))

func _is_online_match() -> bool:
	return network != null and network.is_online()

func _is_network_client() -> bool:
	return network != null and network.is_client()

func _is_network_host() -> bool:
	return network != null and network.is_host()

func _get_local_player_id() -> int:
	if not _is_online_match() or players.is_empty():
		return -1
	var my_peer: int = network.get_local_peer_id()
	for p: Dictionary in players:
		if not bool(p.get("is_bot", false)) and int(p.get("peer_id", 0)) == my_peer:
			return int(p.get("id", -1))
	return -1

func _is_local_players_turn() -> bool:
	if not _match_active or players.is_empty() or current_player_index < 0 or current_player_index >= players.size():
		return false
	var cur: Dictionary = players[current_player_index]
	if bool(cur.get("is_bot", false)) or bool(cur.get("bankrupt", false)):
		return false
	if not _is_online_match():
		return true
	return int(cur.get("peer_id", 1)) == network.get_local_peer_id()

func _is_human_input_blocked() -> bool:
	if not _match_active or _is_animating or _is_bot_thinking or _is_current_player_bot_owner() or current_state == TurnState.MOVING:
		return true
	if _is_auction_active():
		return true
	if _is_online_match():
		if not _is_local_players_turn():
			return true
		if _is_network_client() and Time.get_ticks_msec() < _client_action_lock_until_msec:
			return true
	return false

func _lock_client_action(duration_ms: int = 650) -> void:
	_client_action_lock_until_msec = Time.get_ticks_msec() + maxi(150, duration_ms)

func _is_auction_active() -> bool:
	return bool(_auction_state.get("active", false))

func _on_human_trade_offer_responded(offer_id: int, accepted: bool) -> void:
	if not _match_active:
		return
	if _is_network_client():
		_lock_client_action()
		network.send_action_to_host("TRADE_RESPOND", {
			"offer_id": offer_id,
			"accept": accepted
		})
		return
	respond_to_trade_offer(offer_id, accepted)

func _get_human_auction_actor_id() -> int:
	if _is_online_match():
		var local_pid: int = _get_local_player_id()
		return local_pid if _is_auction_bidder_eligible(local_pid) else -1
	var eligible_humans: Array[int] = []
	for pid_var: Variant in (_auction_state.get("eligible_ids", []) as Array):
		var pid: int = int(pid_var)
		var p: Dictionary = _get_player_by_id(pid)
		if not p.is_empty() and not bool(p.get("is_bot", false)) and not bool(p.get("bankrupt", false)):
			eligible_humans.append(pid)
	if eligible_humans.is_empty():
		return -1
	if eligible_humans.size() == 1:
		return eligible_humans[0]
	var cur_id: int = _get_auction_current_bidder_id()
	if cur_id in eligible_humans:
		return cur_id
	for h_id: int in eligible_humans:
		if not _auction_side_is_winning(h_id):
			return h_id
	return eligible_humans[0]

func _get_auction_viewer_player_id() -> int:
	if _is_online_match():
		return _get_local_player_id()
	return _get_human_auction_actor_id()

func _on_human_auction_bid_submitted(bid_amount: int) -> void:
	if not _match_active or not _is_auction_active():
		return
	if _is_network_client():
		if Time.get_ticks_msec() < _client_action_lock_until_msec:
			return
		_lock_client_action()
		network.send_action_to_host("AUCTION_BID", { "amount": bid_amount })
		return
	submit_auction_bid(_get_human_auction_actor_id(), bid_amount)

func _on_human_auction_pass_submitted() -> void:
	if not _match_active or not _is_auction_active():
		return
	if _is_network_client():
		if Time.get_ticks_msec() < _client_action_lock_until_msec:
			return
		_lock_client_action()
		network.send_action_to_host("AUCTION_PASS", {})
		return
	pass_auction_turn(_get_human_auction_actor_id())

func _on_human_roll_pressed() -> void:
	if _is_human_input_blocked():
		return
	if _is_network_client():
		_lock_client_action()
		network.send_action_to_host("ROLL", {})
		return
	roll_dice()

func _on_human_buy_pressed() -> void:
	if _is_human_input_blocked():
		return
	if _is_network_client():
		_lock_client_action()
		network.send_action_to_host("BUY", {})
		return
	buy_current_property()

func _on_human_decline_pressed() -> void:
	if _is_human_input_blocked():
		return
	if _is_network_client():
		_lock_client_action()
		network.send_action_to_host("DECLINE", {})
		return
	decline_buy_property()

func _on_human_bail_pressed() -> void:
	if _is_human_input_blocked():
		return
	if _is_network_client():
		_lock_client_action()
		network.send_action_to_host("BAIL", {})
		return
	pay_bail()

func _on_human_use_jail_card_pressed() -> void:
	if _is_human_input_blocked():
		return
	if _is_network_client():
		_lock_client_action()
		network.send_action_to_host("JAIL_CARD", {})
		return
	use_jail_free_card()

func _on_human_use_passe_porteira() -> void:
	if _is_human_input_blocked():
		return
	use_passe_porteira()

func _on_human_pay_pending_rent() -> void:
	if _is_human_input_blocked():
		return
	pay_pending_rent()

func _on_human_property_selected(tile_idx: int) -> void:
	if _is_human_input_blocked():
		return
	_selected_property_tile = tile_idx
	_sync_hud(false)

func _on_human_build_pressed(tile_idx: int) -> void:
	if _is_human_input_blocked():
		return
	if _is_network_client():
		_lock_client_action()
		network.send_action_to_host("BUILD", { "tile_index": tile_idx })
		return
	build_on_property(tile_idx)

func _on_human_sell_building_pressed(tile_idx: int) -> void:
	if _is_human_input_blocked():
		return
	if _is_network_client():
		_lock_client_action()
		network.send_action_to_host("SELL_BUILDING", { "tile_index": tile_idx })
		return
	sell_building_on_property(tile_idx)

func _on_human_build_cart_applied(target_levels: Dictionary) -> void:
	if _is_human_input_blocked():
		return
	if _is_network_client():
		_lock_client_action()
		network.send_action_to_host("BUILD_CART", { "levels": target_levels.duplicate(true) })
		return
	apply_construction_cart(target_levels)

func _on_human_mortgage_pressed(tile_idx: int) -> void:
	if _is_human_input_blocked():
		return
	if _is_network_client():
		_lock_client_action()
		network.send_action_to_host("MORTGAGE", { "tile_index": tile_idx })
		return
	toggle_mortgage(tile_idx)

func _on_human_auction_owned_requested(tile_idx: int) -> void:
	if _is_human_input_blocked():
		return
	if _is_network_client():
		_lock_client_action()
		network.send_action_to_host("AUCTION_OWNED", { "tile_index": tile_idx })
		return
	start_owned_property_auction(tile_idx)

func _on_human_leave_to_bot_requested() -> void:
	if not _match_active or current_state == TurnState.GAME_OVER:
		return
	if _is_network_client():
		network.send_action_to_host("RESIGN_TO_BOT", {})
		if network.has_method("flush_and_disconnect"):
			await network.flush_and_disconnect("Você passou sua vaga para um [BOT] e saiu da sala.")
		else:
			network.disconnect_network("Você passou sua vaga para um [BOT] e saiu da sala.")
		_reset_match_state()
		if setup_screen != null:
			setup_screen.open_screen()
		return
	var target_pid: int = _get_local_leave_candidate_id()
	if target_pid >= 0:
		resign_to_bot(target_pid)

func _on_human_forfeit_requested() -> void:
	if not _match_active or current_state == TurnState.GAME_OVER or _is_animating:
		return
	var target_pid: int = _get_local_leave_candidate_id()
	if is_team_mode() and target_pid >= 0 and _has_active_human_ally(target_pid):
		_on_human_leave_to_bot_requested()
		return
	if _is_network_client():
		network.send_action_to_host("FORFEIT", {})
		if network.has_method("flush_and_disconnect"):
			await network.flush_and_disconnect("Você declarou desistência e saiu da sala.")
		else:
			network.disconnect_network("Você declarou desistência e saiu da sala.")
		_reset_match_state()
		if setup_screen != null:
			setup_screen.open_screen()
		return
	if target_pid >= 0:
		forfeit_player(target_pid)

func _has_active_human_ally(player_id: int) -> bool:
	if not is_team_mode() or player_id < 0:
		return false
	for p: Dictionary in players:
		var pid: int = int(p.get("id", -1))
		if pid != player_id and are_allied_players(pid, player_id) and not bool(p.get("bankrupt", false)) and not bool(p.get("is_bot", false)):
			return true
	return false

func _get_local_leave_candidate_id() -> int:
	if players.is_empty():
		return -1
	if _is_online_match():
		return _get_local_player_id()
	if current_player_index >= 0 and current_player_index < players.size():
		var cp: Dictionary = players[current_player_index]
		if not bool(cp.get("is_bot", false)) and not bool(cp.get("bankrupt", false)):
			return int(cp.get("id", -1))
	for p: Dictionary in players:
		if not bool(p.get("is_bot", false)) and not bool(p.get("bankrupt", false)):
			return int(p.get("id", -1))
	return -1

func resign_to_bot(player_id: int) -> bool:
	if not _match_active or current_state == TurnState.GAME_OVER or _is_network_client():
		return false
	var target: Dictionary = _get_player_by_id(player_id)
	if target.is_empty() or bool(target.get("bankrupt", false)) or bool(target.get("is_bot", false)):
		return false
	if _count_active_players() < 2:
		return false

	var hidden_arr: Array[String] = bot_ai.assign_hidden_profiles(1)
	var assigned_prof: String = hidden_arr[0] if not hidden_arr.is_empty() else BotAIClass.PROFILE_CONSERVADOR
	var p_name: String = str(target.get("name", "Estanceiro"))
	target["is_bot"] = true
	target["peer_id"] = 0
	target["bot_profile"] = assigned_prof

	_log_both("%s saiu e passou a vaga para [BOT]." % p_name)
	_last_tile_summary = "%s passou a vaga para [BOT]." % p_name
	_broadcast_toast_event("Assumido por [BOT]", "%s deixou a mesa e agora joga como [BOT]." % p_name, "turn")
	_resolve_pending_trade_for_new_bot(player_id)
	_sync_hud()

	var cur_pid: int = int(players[current_player_index].get("id", -1)) if (current_player_index >= 0 and current_player_index < players.size()) else -1
	if _is_auction_active():
		_maybe_step_auction_bot()
	elif cur_pid == player_id and current_state != TurnState.MOVING:
		call_deferred("_maybe_start_bot_turn")
	return true

func forfeit_player(player_id: int) -> bool:
	if not _match_active or current_state == TurnState.GAME_OVER or _is_network_client() or _is_animating:
		return false
	var target: Dictionary = _get_player_by_id(player_id)
	if target.is_empty() or bool(target.get("bankrupt", false)):
		return false

	if is_team_mode() and _has_active_human_ally(player_id):
		return resign_to_bot(player_id)

	var p_name: String = str(target.get("name", "Estanceiro"))
	var active_pid: int = int(players[current_player_index].get("id", -1)) if (current_player_index >= 0 and current_player_index < players.size()) else -1
	var was_active: bool = (active_pid == player_id) or (is_team_mode() and are_allied_players(active_pid, player_id))
	_log_both("%s declarou desistência da partida!" % p_name)
	_last_creditor_id = -1
	_check_bankruptcy(target, true, -1)
	if _is_auction_active() and current_state != TurnState.GAME_OVER:
		_remove_from_active_auction(player_id)
	if current_state != TurnState.GAME_OVER and was_active:
		_advance_turn_after_bankruptcy(active_pid)
	else:
		_sync_hud()
	return true

func _on_human_end_turn_pressed() -> void:
	if _is_human_input_blocked():
		return
	if _is_network_client():
		_lock_client_action()
		network.send_action_to_host("END_TURN", {})
		return
	end_turn()

func _on_human_trade_executed(target_id: int, offer_tile: int, request_tile: int, cash_delta: int, rent_waiver_rounds: int = 0) -> void:
	_on_human_trade_multi_executed(
		target_id,
		TradeAndAuctionHelper.normalize_tile_list(null, offer_tile),
		TradeAndAuctionHelper.normalize_tile_list(null, request_tile),
		cash_delta,
		rent_waiver_rounds
	)

func _on_human_trade_multi_executed(target_id: int, offer_tiles: Array[int], request_tiles: Array[int], cash_delta: int, rent_waiver_rounds: Variant = 0, offer_passes: int = 0, request_passes: int = 0) -> void:
	if _is_human_input_blocked():
		return
	var norm_offer: Array[int] = TradeAndAuctionHelper.normalize_tile_list(offer_tiles)
	var norm_request: Array[int] = TradeAndAuctionHelper.normalize_tile_list(request_tiles)
	var safe_waiver: int = _normalize_waiver_rounds(rent_waiver_rounds)
	var safe_off_p: int = maxi(0, offer_passes)
	var safe_req_p: int = maxi(0, request_passes)
	if _is_network_client():
		_lock_client_action()
		network.send_action_to_host("TRADE", {
			"target_id": target_id,
			"offer_tile": norm_offer[0] if not norm_offer.is_empty() else -1,
			"request_tile": norm_request[0] if not norm_request.is_empty() else -1,
			"offer_tiles": norm_offer,
			"request_tiles": norm_request,
			"cash_delta": cash_delta,
			"rent_waiver_rounds": safe_waiver,
			"offer_passes": safe_off_p,
			"request_passes": safe_req_p
		})
		return
	execute_trade_multi(target_id, norm_offer, norm_request, cash_delta, safe_waiver, safe_off_p, safe_req_p)

func _log_both(msg: String) -> void:
	print(msg)
	if _collecting_initial_logs:
		_pending_initial_logs.append(msg)
	if hud != null:
		hud.push_log(msg)
	match_event_logged.emit(msg)
	if _is_network_host() and _match_active and not _applying_remote_state and not _collecting_initial_logs:
		network.broadcast_match_event(_active_net_session_id, "LOG", { "msg": msg })

func _is_hero_toast_title(title: String) -> bool:
	var low: String = title.strip_edges().to_lower()
	return (
		low.contains("leilão")
		or low.contains("20 de setembro")
		or low.contains("falência")
		or low.contains("estação:")
		or low.contains("missão")
		or low.contains("fim de safra")
		or low.contains("feira de negócios")
	)

func _broadcast_toast_event(title: String, detail: String, tone: String, is_hero: bool = false) -> void:
	_toast_event_seq += 1
	var evt_id: int = _toast_event_seq
	var hero_flag: bool = is_hero or _is_hero_toast_title(title)
	if hud != null:
		hud.show_event_toast(title, detail, tone, evt_id, hero_flag)
	if _is_network_host() and _match_active and not _applying_remote_state:
		network.broadcast_match_event(_active_net_session_id, "TOAST", {
			"title": title,
			"detail": detail,
			"tone": tone,
			"event_id": evt_id,
			"is_hero": hero_flag
		})

func _broadcast_tile_pulse(tile_idx: int, col: Color, text: String) -> void:
	if board_view != null:
		board_view.play_tile_pulse(tile_idx, col, text)
	if _is_network_host() and _match_active and not _applying_remote_state:
		network.broadcast_match_event(_active_net_session_id, "TILE_PULSE", {
			"tile": tile_idx,
			"color_hex": "#" + col.to_html(false),
			"text": text
		})

func _state_label() -> String:
	if not _match_active:
		return "Configurando"
	match current_state:
		TurnState.WAITING_ROLL:
			return "Rolar Dados"
		TurnState.EVALUATING:
			return "Avaliando Casa"
		TurnState.MANAGEMENT:
			return "Gerenciar / Encerrar"
		TurnState.GAME_OVER:
			return "Fim de Jogo"
		_:
			return "Movendo"

func _get_player_by_id(player_id: int) -> Dictionary:
	for p: Dictionary in players:
		if int(p["id"]) == player_id:
			return p
	return {}

func _get_player_colors_map() -> Dictionary[int, Color]:
	var colors_map: Dictionary[int, Color] = {}
	for p: Dictionary in players:
		var pid: int = int(p["id"])
		if board_view != null:
			colors_map[pid] = board_view.get_player_color(pid)
		else:
			colors_map[pid] = Color.WHITE
	return colors_map

func _sync_active_player_highlight() -> void:
	if board_view == null:
		return
	if not _match_active or players.is_empty():
		board_view.set_active_player(-1)
		return
	if current_state == TurnState.GAME_OVER:
		for p: Dictionary in players:
			if not bool(p.get("bankrupt", false)):
				board_view.set_active_player(int(p["id"]))
				return
		board_view.set_active_player(-1)
		return
	if current_player_index >= 0 and current_player_index < players.size():
		board_view.set_active_player(int(players[current_player_index]["id"]))

func _sync_board_visuals(skip_tokens: bool = false) -> void:
	if board_view == null:
		return
	board_view.update_ownership(property_owners, mortgaged_tiles)
	board_view.update_buildings(property_buildings)
	if not skip_tokens:
		board_view.update_token_positions(players)
	_sync_active_player_highlight()

func _count_active_players() -> int:
	var active: int = 0
	for p: Dictionary in players:
		if not bool(p.get("bankrupt", false)):
			active += 1
	return active

func _count_unowned_buyables() -> int:
	var count: int = 0
	for i: int in range(tiles.size()):
		var tile_type: String = str(tiles[i].get("type", ""))
		if (tile_type == "PROPERTY" or tile_type == "COMPANY") and not property_owners.has(i):
			count += 1
	return count

func _build_bot_board_state() -> Dictionary:
	return {
		"tiles": tiles,
		"property_owners": property_owners,
		"property_buildings": property_buildings,
		"mortgaged_tiles": mortgaged_tiles,
		"player_teams": _build_player_teams_map(),
		"team_tactical_pings": _get_active_team_pings_snapshot(),
		"bank_houses_left": bank_houses_left,
		"bank_hotels_left": bank_hotels_left,
		"unowned_buyables": _count_unowned_buyables()
	}

func _get_mortgage_value(tile: Dictionary) -> int:
	if tile.has("mortgage"):
		return int(tile["mortgage"])
	return floori(float(tile.get("price", 0)) * 0.5)

func _get_redeem_cost(tile: Dictionary) -> int:
	var mortgage_val: int = _get_mortgage_value(tile)
	var interest_rate: float = float(board_config.get("unmortgage_interest_rate", 0.1))
	return roundi(float(mortgage_val) * (1.0 + interest_rate))

func _get_building_sell_value(tile: Dictionary) -> int:
	var house_cost: int = int(tile.get("house_cost", 50))
	return floori(float(house_cost) * 0.5)

func _get_effective_house_cost_multiplier() -> float:
	if _seasons_enabled and get_current_season_id() == "OUTONO":
		return 0.8
	return 1.0

func _get_effective_house_cost(tile: Dictionary) -> int:
	var base_cost: int = int(tile.get("house_cost", 50))
	var mult: float = _get_effective_house_cost_multiplier()
	if mult < 1.0:
		return maxi(20, roundi(float(base_cost) * mult))
	return base_cost

func _get_effective_pass_go_bonus() -> int:
	if is_fim_de_safra_active():
		return 0
	var base_bonus: int = int(board_config.get("pass_go_bonus", 200))
	if _seasons_enabled and get_current_season_id() == "PRIMAVERA":
		return roundi(float(base_bonus) * 1.25)
	return base_bonus

func _get_effective_tax_amount(tile: Dictionary) -> int:
	var base_tax: int = int(tile.get("amount", 0))
	if _seasons_enabled and get_current_season_id() == "INVERNO":
		return roundi(float(base_tax) * 1.25)
	return base_tax

func _get_current_player_money() -> int:
	if players.is_empty() or current_player_index < 0 or current_player_index >= players.size():
		return 0
	return int(players[current_player_index].get("money", 0))

func is_passe_porteira_enabled() -> bool:
	return _game_rules_mode == "dynamic"

func can_use_passe_porteira() -> bool:
	if not _match_active or not is_passe_porteira_enabled():
		return false
	if current_player_index < 0 or current_player_index >= players.size():
		return false
	var cur_p: Dictionary = players[current_player_index]
	if int(_pending_rent_charge.get("player_id", -1)) != int(cur_p.get("id", -1)):
		return false
	return _economy_service.check_passe_porteira_usable(
		_game_rules_mode, _pending_rent_charge, int(cur_p.get("passes_porteira", 0))
	)

func _normalize_waiver_rounds(raw_partnership: Variant) -> int:
	if raw_partnership is bool:
		return DEFAULT_RENT_WAIVER_ROUNDS if bool(raw_partnership) else 0
	return clampi(int(raw_partnership), 0, DEFAULT_RENT_WAIVER_ROUNDS)

func use_passe_porteira() -> bool:
	if not can_use_passe_porteira():
		return false
	if _is_network_client():
		_lock_client_action()
		network.send_action_to_host("USE_PASSE_PORTEIRA", {})
		return true
	var player: Dictionary = players[current_player_index]
	var tile_name: String = str(_pending_rent_charge.get("tile_name", "Propriedade"))
	var tile_idx: int = int(_pending_rent_charge.get("tile_index", -1))
	player["passes_porteira"] = maxi(0, int(player.get("passes_porteira", 0)) - 1)
	_pending_rent_charge.clear()
	var p_disp: String = "%s [BOT]" % str(player.get("name", "Estanceiro")) if bool(player.get("is_bot", false)) else str(player.get("name", "Estanceiro"))
	var msg: String = "🎫 %s utilizou 1 Passe de Porteira e passou sem pagar aluguel em %s!" % [p_disp, tile_name]
	_last_tile_summary = msg
	_log_both(msg)
	_play_sfx("gate_open")
	if board_view != null and tile_idx >= 0:
		_broadcast_tile_pulse(tile_idx, Color("#D4A017"), "PASSE!")
	_broadcast_toast_event("Passe de Porteira!", "%s passou livre em %s." % [p_disp, tile_name], "positive")
	current_state = TurnState.MANAGEMENT
	_sync_hud()
	return true

func pay_pending_rent() -> bool:
	if not _match_active or _pending_rent_charge.is_empty():
		return false
	if _is_network_client():
		_lock_client_action()
		network.send_action_to_host("PAY_PENDING_RENT", {})
		return true
	var charge: Dictionary = _pending_rent_charge.duplicate(true)
	_pending_rent_charge.clear()
	var player: Dictionary = _get_player_by_id(int(charge.get("player_id", -1)))
	var owner: Dictionary = _get_player_by_id(int(charge.get("owner_id", -1)))
	var t_idx: int = int(charge.get("tile_index", -1))
	var r_amt: int = int(charge.get("rent_amount", 0))
	if player.is_empty() or t_idx < 0 or t_idx >= tiles.size():
		return false
	_settle_rival_rent(player, owner, tiles[t_idx], t_idx, r_amt)
	_sync_hud()
	return true

func _can_open_trade() -> bool:
	if not _match_active or _is_animating or _is_auction_active() or not _pending_trade_offer.is_empty() or not _pending_rent_charge.is_empty() or players.is_empty():
		return false
	if current_player_index < 0 or current_player_index >= players.size():
		return false
	var player: Dictionary = players[current_player_index]
	if bool(player.get("bankrupt", false)):
		return false
	var valid_phase: bool = (
		current_state == TurnState.WAITING_ROLL
		or current_state == TurnState.EVALUATING
		or current_state == TurnState.MANAGEMENT
	)
	return valid_phase and _count_active_players() > 1

func _can_roll_dice() -> bool:
	if not _match_active or _is_animating or _is_auction_active() or not _pending_trade_offer.is_empty() or not _pending_rent_charge.is_empty() or players.is_empty() or tiles.is_empty():
		return false
	var player: Dictionary = players[current_player_index]
	if bool(player.get("bankrupt", false)) or int(player.get("money", 0)) < 0:
		return false
	if current_state == TurnState.WAITING_ROLL:
		return true
	if current_state == TurnState.MANAGEMENT and _has_extra_roll:
		return not bool(player.get("in_jail", false))
	return false

func _has_liquidatable_assets(player_id: int) -> bool:
	var player: Dictionary = _get_player_by_id(player_id)
	if player.is_empty() or bool(player.get("bankrupt", false)):
		return false
	for tid: int in _get_actor_or_team_properties(player_id):
		if property_buildings.get(tid, 0) > 0:
			return true
		if not mortgaged_tiles.get(tid, false):
			return true
	return false

func _get_max_liquidatable_cash(player_id: int) -> int:
	var player: Dictionary = _get_player_by_id(player_id)
	if player.is_empty() or bool(player.get("bankrupt", false)):
		return 0
	var total: int = 0
	for tid: int in _get_actor_or_team_properties(player_id):
		if tid < 0 or tid >= tiles.size():
			continue
		var tile: Dictionary = tiles[tid]
		var lvl: int = property_buildings.get(tid, 0)
		if lvl > 0:
			total += _get_building_sell_value(tile) * lvl
		if not mortgaged_tiles.get(tid, false):
			total += _get_mortgage_value(tile)
	return total

func _can_end_turn() -> bool:
	if not _match_active or _is_animating or _is_auction_active() or not _pending_trade_offer.is_empty() or not _pending_rent_charge.is_empty() or players.is_empty():
		return false
	if current_state == TurnState.GAME_OVER:
		return false
	if _is_current_player_bankrupt():
		return true
	var player: Dictionary = players[current_player_index]
	if int(player.get("money", 0)) < 0:
		# Não permite encerrar/declarar falência enquanto houver construções ou escrituras desipotecadas para liquidar
		return not _has_liquidatable_assets(int(player.get("id", -1)))
	if current_state == TurnState.MANAGEMENT:
		return true
	if current_state == TurnState.EVALUATING and not _has_extra_roll:
		return true
	return false

func _can_buy_current_tile() -> bool:
	if not _match_active or _is_animating or not _pending_rent_charge.is_empty() or current_state != TurnState.EVALUATING or players.is_empty() or tiles.is_empty():
		return false
	var player: Dictionary = players[current_player_index]
	if bool(player.get("bankrupt", false)):
		return false
	var pos: int = int(player["position"])
	if pos < 0 or pos >= tiles.size():
		return false
	var tile: Dictionary = tiles[pos]
	var tile_type: String = str(tile.get("type", ""))
	if tile_type != "PROPERTY" and tile_type != "COMPANY":
		return false
	if property_owners.has(pos):
		return false
	return int(player["money"]) >= int(tile.get("price", 0))

func _can_pay_bail() -> bool:
	if not _match_active or _is_animating or players.is_empty():
		return false
	if current_state != TurnState.WAITING_ROLL and current_state != TurnState.MANAGEMENT:
		return false
	var player: Dictionary = players[current_player_index]
	if bool(player.get("bankrupt", false)) or not bool(player.get("in_jail", false)):
		return false
	# Regra clássica do Xadrez: bloqueia fiança antes da 1ª tentativa nos dados (jail_turns == 0);
	# libera pagamento opcional após tentativa (jail_turns >= 1) e torna obrigatório após 3ª falha.
	if int(player.get("jail_turns", 0)) < 1:
		return false
	var bail: int = int(board_config.get("bail_cost", 50))
	return int(player["money"]) >= bail

func _can_use_jail_free_card() -> bool:
	if not _match_active or _is_animating or players.is_empty() or current_state != TurnState.WAITING_ROLL:
		return false
	var player: Dictionary = players[current_player_index]
	if bool(player.get("bankrupt", false)):
		return false
	return bool(player.get("in_jail", false)) and int(player.get("jail_free_cards", 0)) > 0

func _get_group_tile_indices(group_name: String) -> Array[int]:
	var list: Array[int] = []
	if group_name == "":
		return list
	if _group_tile_cache.has(group_name):
		for idx_var: Variant in (_group_tile_cache[group_name] as Array):
			list.append(int(idx_var))
		return list
	for i: int in range(tiles.size()):
		var t: Dictionary = tiles[i]
		if str(t.get("type", "")) == "PROPERTY" and str(t.get("group", "")) == group_name:
			list.append(i)
	return list

func _has_monopoly(owner_id: int, group_name: String) -> bool:
	var group_indices: Array[int] = _get_group_tile_indices(group_name)
	if group_indices.is_empty():
		return false
	for idx: int in group_indices:
		if not are_allied_players(property_owners.get(idx, -1), owner_id):
			return false
	return true

func _group_has_buildings(tile_idx: int) -> bool:
	if tile_idx < 0 or tile_idx >= tiles.size():
		return false
	if property_buildings.get(tile_idx, 0) > 0:
		return true
	var group_name: String = str(tiles[tile_idx].get("group", ""))
	for g_idx: int in _get_group_tile_indices(group_name):
		if property_buildings.get(g_idx, 0) > 0:
			return true
	return false

func _can_build_on(player_id: int, tile_idx: int) -> bool:
	if not _match_active or _is_animating or _is_auction_active() or not _pending_trade_offer.is_empty() or current_state == TurnState.GAME_OVER or current_state == TurnState.MOVING:
		return false
	if tile_idx < 0 or tile_idx >= tiles.size():
		return false
	var player: Dictionary = _get_player_by_id(player_id)
	if player.is_empty() or bool(player.get("bankrupt", false)):
		return false
	var tile: Dictionary = tiles[tile_idx]
	if str(tile.get("type", "")) != "PROPERTY":
		return false
	if not _is_owned_by_player_or_team(tile_idx, player_id):
		return false
	if mortgaged_tiles.get(tile_idx, false):
		return false
	var group_name: String = str(tile.get("group", ""))
	if not _has_monopoly(player_id, group_name):
		return false

	var group_indices: Array[int] = _get_group_tile_indices(group_name)
	for g_idx: int in group_indices:
		if mortgaged_tiles.get(g_idx, false):
			return false

	var current_level: int = property_buildings.get(tile_idx, 0)
	if current_level >= 5:
		return false

	if current_level == 4:
		if bank_hotels_left <= 0:
			return false
	else:
		if bank_houses_left <= 0:
			return false

	for g_idx: int in group_indices:
		var g_level: int = property_buildings.get(g_idx, 0)
		if current_level > g_level:
			return false

	var house_cost: int = _get_effective_house_cost(tile)
	return int(player["money"]) >= house_cost

func _can_sell_building_on(player_id: int, tile_idx: int) -> bool:
	if not _match_active or _is_animating or _is_auction_active() or current_state == TurnState.GAME_OVER or current_state == TurnState.MOVING:
		return false
	if tile_idx < 0 or tile_idx >= tiles.size():
		return false
	var player: Dictionary = _get_player_by_id(player_id)
	if player.is_empty() or bool(player.get("bankrupt", false)):
		return false
	var tile: Dictionary = tiles[tile_idx]
	if str(tile.get("type", "")) != "PROPERTY":
		return false
	if not _is_owned_by_player_or_team(tile_idx, player_id):
		return false

	var current_level: int = property_buildings.get(tile_idx, 0)
	if current_level <= 0:
		return false

	var group_name: String = str(tile.get("group", ""))
	var group_indices: Array[int] = _get_group_tile_indices(group_name)
	for g_idx: int in group_indices:
		var g_level: int = property_buildings.get(g_idx, 0)
		if current_level < g_level:
			return false

	return true

func _can_toggle_mortgage(player_id: int, tile_idx: int) -> bool:
	if not _match_active or _is_animating or _is_auction_active() or not _pending_trade_offer.is_empty() or current_state == TurnState.GAME_OVER or current_state == TurnState.MOVING:
		return false
	if tile_idx < 0 or tile_idx >= tiles.size():
		return false
	var player: Dictionary = _get_player_by_id(player_id)
	if player.is_empty() or bool(player.get("bankrupt", false)):
		return false
	if property_owners.get(tile_idx, -1) < 0 or not _is_owned_by_player_or_team(tile_idx, player_id):
		return false

	var tile: Dictionary = tiles[tile_idx]
	if mortgaged_tiles.get(tile_idx, false):
		var redeem_cost: int = _get_redeem_cost(tile)
		return int(player["money"]) >= redeem_cost

	if _group_has_buildings(tile_idx):
		return false
	return true

func _get_buildable_tiles_for(player_id: int) -> Array[int]:
	var result: Array[int] = []
	for tid: int in _get_actor_or_team_properties(player_id):
		if _can_build_on(player_id, tid):
			result.append(tid)
	return result

func _get_sellable_tiles_for(player_id: int) -> Array[int]:
	var result: Array[int] = []
	for tid: int in _get_actor_or_team_properties(player_id):
		if _can_sell_building_on(player_id, tid):
			result.append(tid)
	return result

func _get_mortgageable_tiles_for(player_id: int) -> Array[int]:
	var result: Array[int] = []
	for tid: int in _get_actor_or_team_properties(player_id):
		if not mortgaged_tiles.get(tid, false) and _can_toggle_mortgage(player_id, tid):
			result.append(tid)
	return result

func _get_unmortgageable_tiles_for(player_id: int) -> Array[int]:
	var result: Array[int] = []
	for tid: int in _get_actor_or_team_properties(player_id):
		if mortgaged_tiles.get(tid, false) and _can_toggle_mortgage(player_id, tid):
			result.append(tid)
	return result

func _build_owned_options(player: Dictionary) -> Array[Dictionary]:
	var options: Array[Dictionary] = []
	var pid: int = int(player.get("id", -1))
	for tile_idx: int in _get_actor_or_team_properties(pid):
		if tile_idx < 0 or tile_idx >= tiles.size():
			continue
		var t: Dictionary = tiles[tile_idx]
		var lvl: int = property_buildings.get(tile_idx, 0)
		var b_tag: String = " [HOTEL]" if lvl >= 5 else (" [%d casa(s)]" % lvl if lvl > 0 else "")
		var m_tag: String = " [HIPOTECADA]" if mortgaged_tiles.get(tile_idx, false) else ""
		options.append({
			"tile_index": tile_idx,
			"label": "%s%s%s" % [str(t["name"]), b_tag, m_tag]
		})
	return options

func is_market_push_round() -> bool:
	if current_round >= TRADE_CYCLE_INTERVAL and current_round % TRADE_CYCLE_INTERVAL == 0:
		return true
	return _count_unowned_buyables() <= 10

func _advance_round_if_complete(finished_player_id: int) -> void:
	_acted_in_current_round[finished_player_id] = true
	var active_count: int = 0
	for p: Dictionary in players:
		if bool(p.get("bankrupt", false)):
			continue
		active_count += 1
		var pid: int = int(p.get("id", -1))
		if not _acted_in_current_round.has(pid):
			return
	if active_count <= 1:
		return
	current_round += 1
	_acted_in_current_round.clear()
	_record_net_worth_snapshot(current_round)
	if not _rent_waiver_pacts.is_empty():
		var surviving_pacts: Array[Dictionary] = []
		for pact: Dictionary in _rent_waiver_pacts:
			var left: int = int(pact.get("rounds_left", 0)) - 1
			if left > 0:
				pact["rounds_left"] = left
				surviving_pacts.append(pact)
			else:
				var p_a: Dictionary = _get_player_by_id(int(pact.get("a", -1)))
				var p_b: Dictionary = _get_player_by_id(int(pact.get("b", -1)))
				_log_both("Contrato de Parceria entre %s e %s encerrou (aluguel volta ao normal)." % [str(p_a.get("name", "Estanceiro")), str(p_b.get("name", "Estanceiro"))])
		_rent_waiver_pacts = surviving_pacts
	if _seasons_enabled:
		var next_s: int = floori(float(current_round - 1) / float(SEASON_CYCLE_ROUNDS)) % SEASON_ORDER.size()
		if next_s != _current_season_index:
			_current_season_index = next_s
			var s_info: Dictionary = get_current_season_info()
			_play_sfx("season_change")
			if sound_manager != null:
				sound_manager.set_ambient_season(get_current_season_id())
			_log_both("Mudança de Estação! Chegou %s: %s" % [str(s_info.get("label", "")), str(s_info.get("effect_desc", ""))])
			_broadcast_toast_event("Estação: %s!" % str(s_info.get("label", "")), str(s_info.get("effect_desc", "")), "chance")
	_pending_periodic_auction = false
	var auction_interval: int = int(_house_rules.get("auction_interval_rounds", get_default_auction_interval_for_mode(_game_rules_mode)))
	if not _applying_remote_state and not _is_network_client() and not _is_puzzle_mode and auction_interval > 0 and current_round >= auction_interval and current_round % auction_interval == 0:
		if _auction_round_flag != current_round and _count_unowned_buyables() > 0 and _count_active_players() >= 2:
			_pending_periodic_auction = true
	if current_round % TRADE_CYCLE_INTERVAL == 0:
		_log_both("=== Rodada %d • Feira de Negócios: estanceiros mais abertos a trocas e obras! ===" % current_round)
		_broadcast_toast_event("Rodada %d • Feira de Negócios!" % current_round, "Ciclo ativo: trocas estratégicas e obras aquecidas na mesa.", "turn")
	else:
		_log_both("=== Rodada %d iniciada ===" % current_round)
	if is_fim_de_safra_active() and current_round == FIM_DE_SAFRA_START_ROUND:
		_log_both("=== Fim de Safra! Bônus do Galpão suspenso e aluguéis passam a render imposto progressivo ao Banco. ===")
		_broadcast_toast_event("Fim de Safra!", "Imposto sobre aluguéis ativo e hipotecas com prazo de %d rodadas." % FIM_DE_SAFRA_MORTGAGE_LIMIT_ROUNDS, "chance")
	_process_fim_de_safra_foreclosures()

func _process_fim_de_safra_foreclosures() -> void:
	if not is_fim_de_safra_active() or _applying_remote_state or _is_network_client():
		return
	var expired: Array[int] = []
	for tid: int in mortgaged_tiles.keys():
		if not bool(mortgaged_tiles.get(tid, false)) or not property_owners.has(tid):
			continue
		var start_r: int = maxi(int(mortgaged_properties_rounds.get(tid, current_round)), FIM_DE_SAFRA_START_ROUND)
		var elapsed: int = current_round - start_r
		if elapsed >= FIM_DE_SAFRA_MORTGAGE_LIMIT_ROUNDS:
			expired.append(tid)
	expired.sort()
	for tid: int in expired:
		var owner_id: int = int(property_owners.get(tid, -1))
		var owner_p: Dictionary = _get_player_by_id(owner_id)
		if not owner_p.is_empty():
			(owner_p["properties"] as Array).erase(tid)
		if is_team_mode():
			for member: Dictionary in players:
				(member["properties"] as Array).erase(tid)
		property_owners.erase(tid)
		property_buildings.erase(tid)
		mortgaged_tiles.erase(tid)
		mortgaged_properties_rounds.erase(tid)
		if not (tid in _pending_foreclosure_tiles):
			_pending_foreclosure_tiles.append(tid)
		_log_both("Fim de Safra: %s foi desapropriado por hipoteca vencida e vai a leilão bancário!" % str(tiles[tid].get("name", "Terreno")))
	if not expired.is_empty():
		if board_view != null:
			board_view.update_ownership(property_owners, mortgaged_tiles)
		_evaluate_secret_missions()
	_drain_foreclosure_queue()

func _drain_foreclosure_queue() -> void:
	while not _pending_foreclosure_tiles.is_empty() and not _is_auction_active():
		var next_tid: int = _pending_foreclosure_tiles.pop_front()
		if property_owners.has(next_tid):
			continue
		if start_periodic_land_auction(next_tid, "Leilão Bancário — Fim de Safra!", "%s foi desapropriado e vai a leilão!" % str(tiles[next_tid].get("name", "Terreno"))):
			return

func _build_hud_players_snapshot() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for p: Dictionary in players:
		out.append({
			"id": int(p.get("id", -1)),
			"name": str(p.get("name", "Estanceiro")),
			"money": int(p.get("money", 0)),
			"is_bot": bool(p.get("is_bot", false)),
			"passes_porteira": int(p.get("passes_porteira", 0)),
			"team_id": int(p.get("team_id", -1)),
			"bankrupt": bool(p.get("bankrupt", false))
		})
	return out

func _build_spectator_hud_extras() -> Dictionary:
	var is_spec: bool = is_local_player_spectator()
	var local_pid: int = _get_local_spectator_player_id() if is_spec else _get_local_player_id()
	var spec_team_name: String = ""
	if is_spec and is_team_mode() and local_pid >= 0:
		var spec_p: Dictionary = _get_player_by_id(local_pid)
		var spec_tid: int = get_player_team_id(local_pid)
		if not spec_p.is_empty() and spec_tid >= 0:
			spec_team_name = _get_player_team_label(spec_p, spec_tid)

	var cur_tile_idx: int = 0
	var cur_tile_type: String = ""
	var cur_tile_owner_id: int = -1
	var cur_tile_name: String = ""
	if not players.is_empty() and current_player_index >= 0 and current_player_index < players.size():
		cur_tile_idx = int(players[current_player_index].get("position", 0))
		if cur_tile_idx >= 0 and cur_tile_idx < tiles.size():
			var cur_tile: Dictionary = tiles[cur_tile_idx]
			cur_tile_type = str(cur_tile.get("type", ""))
			cur_tile_name = str(cur_tile.get("name", ""))
			cur_tile_owner_id = int(property_owners.get(cur_tile_idx, -1))

	return {
		"spectators": _spectator_players.duplicate(),
		"is_local_spectator": is_spec,
		"local_player_id": local_pid,
		"spectator_team_name": spec_team_name,
		"spectator_allies": _build_spectator_allies_snapshot(),
		"current_tile_index": cur_tile_idx,
		"current_tile_type": cur_tile_type,
		"current_tile_owner_id": cur_tile_owner_id,
		"current_tile_name": cur_tile_name
	}

func get_hud_strategic_extras() -> Dictionary:
	return _build_hud_strategic_extras()

func _build_hud_strategic_extras() -> Dictionary:
	var free_lots: int = _count_unowned_buyables()
	var max_houses: int = int(board_config.get("max_houses_bank", 32))
	var max_hotels: int = int(board_config.get("max_hotels_bank", 12))
	var redeem_rate: float = float(board_config.get("unmortgage_interest_rate", 0.1))
	var auc_interval: int = int(_house_rules.get("auction_interval_rounds", get_default_auction_interval_for_mode(_game_rules_mode)))
	var next_auc_round: int = get_next_periodic_auction_round()

	var player_nw: Dictionary = {}
	var team_nw: Dictionary = {}
	var team_seen: Dictionary[int, bool] = {}
	var mort_by_pid: Dictionary = {}
	for p: Dictionary in players:
		var p_id: int = int(p.get("id", -1))
		if p_id < 0:
			continue
		player_nw[p_id] = _compute_individual_net_worth(p)
		var m_cnt: int = 0
		var raw_props: Variant = p.get("properties", [])
		if raw_props is Array:
			for tid_v: Variant in (raw_props as Array):
				if mortgaged_tiles.get(int(tid_v), false):
					m_cnt += 1
		mort_by_pid[p_id] = m_cnt
		if is_team_mode():
			var tid: int = int(p.get("team_id", -1))
			if tid >= 0 and not team_seen.has(tid):
				team_seen[tid] = true
				team_nw[tid] = _compute_team_net_worth(tid)

	var objectives: Array[Dictionary] = []
	objectives.append({
		"id": "bankruptcy",
		"label": "Falência dos rivais",
		"detail": "Vence a última equipe solvente." if is_team_mode() else "Vence o último estanceiro solvente.",
		"completed": false
	})
	if _round_limit > 0:
		objectives.append({
			"id": "round_limit",
			"label": "Limite de Rodadas",
			"detail": "Rodada %d de %d (maior patrimônio vence)." % [maxi(1, current_round), _round_limit],
			"completed": false
		})
	if _net_worth_goal > 0:
		objectives.append({
			"id": "net_worth_goal",
			"label": "Meta de Patrimônio",
			"detail": "Atingir P$ %d." % _net_worth_goal,
			"completed": false
		})
	if _monopoly_goal > 0:
		objectives.append({
			"id": "monopoly_goal",
			"label": "Meta de Monopólios",
			"detail": "Completar %d monopólio(s)." % _monopoly_goal,
			"completed": false
		})
	if _is_puzzle_mode:
		var puz_snap: Dictionary = get_puzzle_snapshot()
		var puz_title: String = str(puz_snap.get("title", "Desafio do Tropeiro"))
		var puz_turns: int = int(puz_snap.get("turns_remaining", 0))
		objectives.append({
			"id": "puzzle",
			"label": puz_title,
			"detail": "%d turno(s) restante(s) para cumprir as metas." % puz_turns,
			"completed": bool(puz_snap.get("all_objectives_met", false))
		})
	var local_mission: Dictionary = get_local_secret_mission()
	if not local_mission.is_empty():
		var m_reward: int = int(local_mission.get("reward", SECRET_MISSION_REWARD))
		var m_title: String = str(local_mission.get("title", "Missão"))
		var m_desc: String = str(local_mission.get("desc", ""))
		objectives.append({
			"id": "secret_mission",
			"label": "Missão Secreta (+P$ %d)" % m_reward,
			"detail": "%s — %s" % [m_title, m_desc],
			"completed": bool(local_mission.get("completed", false))
		})

	return {
		"free_lots": free_lots,
		"max_houses_bank": max_houses,
		"max_hotels_bank": max_hotels,
		"unmortgage_interest_rate": redeem_rate,
		"auction_interval_rounds": auc_interval,
		"next_auction_round": next_auc_round,
		"round_limit": _round_limit,
		"net_worth_goal": _net_worth_goal,
		"monopoly_goal": _monopoly_goal,
		"is_market_push": is_market_push_round(),
		"season_info": get_current_season_info(),
		"team_net_worth": team_nw,
		"player_net_worths": player_nw,
		"mortgaged_count_by_player": mort_by_pid,
		"total_mortgaged_lots": mortgaged_tiles.size(),
		"active_objectives": objectives
	}

func _sync_hud(broadcast_net: bool = true) -> void:
	if hud == null:
		var headless_pid: int = -1
		if current_player_index >= 0 and current_player_index < players.size():
			headless_pid = int(players[current_player_index].get("id", -1))
		var headless_payload: Dictionary = {
			"state": int(current_state),
			"state_label": _state_label(),
			"current_player_index": current_player_index,
			"current_player_id": headless_pid,
			"current_round": current_round,
			"bank_houses_left": bank_houses_left,
			"bank_hotels_left": bank_hotels_left,
			"match_active": _match_active,
			"is_team_mode": is_team_mode(),
			"team_mode": _team_mode,
			"fim_de_safra": get_fim_de_safra_snapshot(),
			"players": _build_hud_players_snapshot(),
			"can_use_passe_porteira": can_use_passe_porteira(),
			"pending_rent": _pending_rent_charge.duplicate(true),
			"game_rules_mode": _game_rules_mode,
			"is_dynamic_mode": is_passe_porteira_enabled(),
			"puzzle": get_puzzle_snapshot()
		}
		headless_payload.merge(_build_spectator_hud_extras(), true)
		headless_payload.merge(_build_hud_strategic_extras(), true)
		hud_state_synced.emit(headless_payload)
		return
	hud.set_round_info(current_round, is_market_push_round(), get_current_season_info())
	hud.set_secret_mission(get_local_secret_mission())
	if board_view != null:
		board_view.apply_season_visuals(get_current_season_id(), true)
	var online_now: bool = _is_online_match()
	var local_pid: int = _get_local_player_id()
	var local_peer: int = network.get_local_peer_id() if online_now else 1
	var wait_text: String = ""
	if online_now and _match_active and not players.is_empty() and current_player_index >= 0 and current_player_index < players.size():
		var cp: Dictionary = players[current_player_index]
		if not bool(cp.get("is_bot", false)) and int(cp.get("peer_id", 1)) != local_peer:
			var role_tag: String = "[HOST]" if int(cp.get("peer_id", 1)) == 1 else "[ONLINE]"
			wait_text = "Aguardando %s %s jogar..." % [str(cp.get("name", "Estanceiro")), role_tag]
	var transport_lbl: String = network.get_transport_label() if (online_now and network != null) else "LOCAL"
	var room_code_str: String = network.get_room_code() if (online_now and network != null) else ""
	hud.set_network_identity(online_now, _is_network_host(), local_peer, local_pid, wait_text, transport_lbl, room_code_str)
	var tradable_map: Dictionary[int, bool] = {}
	for owner_tid: int in property_owners.keys():
		tradable_map[owner_tid] = not _group_has_buildings(owner_tid)
	hud.set_board_snapshot_meta(property_owners, property_buildings, mortgaged_tiles, tradable_map)

	var default_bail_label: String = "Fiança P$%d" % int(board_config.get("bail_cost", 50))
	if players.is_empty() or not _match_active:
		hud.refresh_hud(
			players,
			0,
			tiles,
			_get_player_colors_map(),
			_state_label(),
			_last_tile_summary,
			bank_houses_left,
			bank_hotels_left,
			true,
			"NONE",
			false,
			false,
			"Comprar",
			false,
			false,
			default_bail_label,
			false,
			"Carta Livre",
			[],
			-1,
			false,
			"+Casa",
			false,
			"-Casa",
			false,
			"Hipotec.",
			false,
			false
		)
		return

	var player: Dictionary = players[current_player_index]
	var pid: int = int(player["id"])
	var is_bankrupt: bool = bool(player.get("bankrupt", false))
	var is_remote_human_turn: bool = _is_online_match() and not bool(player.get("is_bot", false)) and not _is_local_players_turn()
	var is_bot_turn: bool = _is_current_player_bot_owner() or _is_bot_thinking or is_remote_human_turn

	var can_roll: bool = _can_roll_dice()
	var can_buy: bool = _can_buy_current_tile()
	var buy_label: String = "Comprar"
	var pos: int = int(player["position"])
	if current_state == TurnState.EVALUATING and pos >= 0 and pos < tiles.size():
		var cur_tile: Dictionary = tiles[pos]
		var cur_type: String = str(cur_tile.get("type", ""))
		if (cur_type == "PROPERTY" or cur_type == "COMPANY") and not property_owners.has(pos):
			buy_label = "Comprar P$%d" % int(cur_tile.get("price", 0))

	var can_decline: bool = (not _is_animating and current_state == TurnState.EVALUATING and not is_bankrupt and _pending_rent_charge.is_empty())
	var can_bail: bool = _can_pay_bail()
	var can_use_jail_card: bool = _can_use_jail_free_card()
	var jail_cards_count: int = int(player.get("jail_free_cards", 0))
	var jail_card_label: String = "Carta Livre (%d)" % jail_cards_count if jail_cards_count > 0 else "Carta Livre"

	var owned_opts: Array[Dictionary] = _build_owned_options(player)
	var actor_props: Array[int] = _get_actor_or_team_properties(pid)
	if not (_selected_property_tile in actor_props):
		_selected_property_tile = int(owned_opts[0]["tile_index"]) if owned_opts.size() > 0 else -1

	var can_build: bool = (_selected_property_tile >= 0) and _can_build_on(pid, _selected_property_tile)
	var build_label: String = "+Casa"
	if _selected_property_tile >= 0 and _selected_property_tile < tiles.size():
		var sel_tile: Dictionary = tiles[_selected_property_tile]
		if str(sel_tile.get("type", "")) == "PROPERTY":
			var sel_build_cost: int = _get_effective_house_cost(sel_tile)
			var sel_cur_lvl: int = property_buildings.get(_selected_property_tile, 0)
			build_label = "+Hotel P$%d" % sel_build_cost if sel_cur_lvl == 4 else "+Casa P$%d" % sel_build_cost

	var can_sell_building: bool = (_selected_property_tile >= 0) and _can_sell_building_on(pid, _selected_property_tile)
	var sell_building_label: String = "-Casa"
	if _selected_property_tile >= 0:
		var sel_lvl: int = property_buildings.get(_selected_property_tile, 0)
		var refund_unit: int = _get_building_sell_value(tiles[_selected_property_tile])
		if sel_lvl >= 5:
			sell_building_label = "-Hotel +P$%d" % refund_unit
		elif sel_lvl > 0:
			sell_building_label = "-Casa +P$%d" % refund_unit

	var can_mortgage: bool = (_selected_property_tile >= 0) and _can_toggle_mortgage(pid, _selected_property_tile)
	var mortgage_label: String = "Hipotec."
	if _selected_property_tile >= 0 and _selected_property_tile < tiles.size():
		var sel_m_tile: Dictionary = tiles[_selected_property_tile]
		if mortgaged_tiles.get(_selected_property_tile, false):
			var redeem_cost: int = _get_redeem_cost(sel_m_tile)
			mortgage_label = "Desip. -P$%d" % redeem_cost
		else:
			var m_val: int = _get_mortgage_value(sel_m_tile)
			mortgage_label = "Hip. +P$%d" % m_val

	var can_end: bool = _can_end_turn()
	var can_trade: bool = _can_open_trade()

	var primary_action: String = "NONE"
	if not is_bot_turn and not _is_animating and current_state != TurnState.GAME_OVER:
		if can_roll:
			primary_action = "ROLL"
		elif can_buy:
			primary_action = "BUY"
		elif current_state == TurnState.EVALUATING and can_decline:
			primary_action = "DECLINE"
		elif current_state == TurnState.MANAGEMENT and can_end:
			primary_action = "END_TURN"

	hud.refresh_hud(
		players,
		current_player_index,
		tiles,
		_get_player_colors_map(),
		_state_label(),
		_last_tile_summary,
		bank_houses_left,
		bank_hotels_left,
		is_bot_turn,
		primary_action,
		can_roll,
		can_buy,
		buy_label,
		can_decline,
		can_bail,
		default_bail_label,
		can_use_jail_card,
		jail_card_label,
		owned_opts,
		_selected_property_tile,
		can_build,
		build_label,
		can_sell_building,
		sell_building_label,
		can_mortgage,
		mortgage_label,
		can_trade,
		can_end
	)
	var active_player_id: int = int(player.get("id", -1))
	turn_state_changed.emit(int(current_state), active_player_id, current_round)
	var hud_payload: Dictionary = {
		"state": int(current_state),
		"state_label": _state_label(),
		"current_player_index": current_player_index,
		"current_player_id": active_player_id,
		"current_round": current_round,
		"bank_houses_left": bank_houses_left,
		"bank_hotels_left": bank_hotels_left,
		"match_active": _match_active,
		"is_team_mode": is_team_mode(),
		"team_mode": _team_mode,
		"fim_de_safra": get_fim_de_safra_snapshot(),
		"players": _build_hud_players_snapshot(),
		"can_use_passe_porteira": can_use_passe_porteira(),
		"pending_rent": _pending_rent_charge.duplicate(true),
		"game_rules_mode": _game_rules_mode,
		"is_dynamic_mode": is_passe_porteira_enabled(),
		"puzzle": get_puzzle_snapshot()
	}
	hud_payload.merge(_build_spectator_hud_extras(), true)
	hud_payload.merge(_build_hud_strategic_extras(), true)
	hud_state_synced.emit(hud_payload)
	if _match_active and not players.is_empty():
		if hud.has_method("get_open_deed_tile_index"):
			var open_deed_idx: int = int(hud.call("get_open_deed_tile_index"))
			if open_deed_idx >= 0 and open_deed_idx < tiles.size():
				hud.show_deed_modal(_build_deed_inspection_info(open_deed_idx))
		if hud.has_method("get_open_portfolio_player_id"):
			var open_port_pid: int = int(hud.call("get_open_portfolio_player_id"))
			if open_port_pid >= 0:
				var p_info: Dictionary = _build_portfolio_inspection_info(open_port_pid)
				if not p_info.is_empty():
					hud.show_player_portfolio_modal(p_info)
	if broadcast_net:
		_broadcast_state_if_host()

func _maybe_start_bot_turn() -> void:
	if _is_network_client():
		return
	if not _match_active or _is_bot_thinking or current_state == TurnState.GAME_OVER:
		return
	if _is_current_player_bot_owner() and _is_current_player_bankrupt():
		current_state = TurnState.MANAGEMENT
		end_turn()
		return
	if not _is_current_player_bot():
		return
	_run_bot_turn(_bot_turn_token)

func _wait_bot_delay(expected_token: int) -> bool:
	if not is_inside_tree():
		return false
	await get_tree().create_timer(_get_bot_action_delay()).timeout
	return (
		is_inside_tree()
		and _match_active
		and expected_token == _bot_turn_token
		and current_state != TurnState.GAME_OVER
		and _is_current_player_bot()
	)

func _run_bot_turn(expected_token: int) -> void:
	if _is_bot_thinking:
		return
	_is_bot_thinking = true
	_bot_traded_this_turn = false
	_sync_hud()

	var actions_taken: int = 0
	while (
		_match_active
		and expected_token == _bot_turn_token
		and not _is_auction_active()
		and current_state != TurnState.GAME_OVER
		and _is_current_player_bot()
		and actions_taken < BOT_MAX_ACTIONS_PER_TURN
	):
		if not await _wait_bot_delay(expected_token):
			break

		var bot: Dictionary = players[current_player_index]
		var bot_id: int = int(bot["id"])
		var bot_name: String = str(bot["name"])
		actions_taken += 1

		if current_state == TurnState.WAITING_ROLL:
			if _can_use_jail_free_card() and bot_ai.should_use_jail_free_card(bot, _build_bot_board_state()):
				_log_both(bot_ai.get_flavor_message("JAIL_CARD", bot_name))
				use_jail_free_card()
				continue
			if _can_pay_bail():
				var bail_cost: int = int(board_config.get("bail_cost", 50))
				if bot_ai.should_pay_bail(bot, bail_cost, _build_bot_board_state()):
					_log_both(bot_ai.get_flavor_message("BAIL", bot_name))
					pay_bail()
					continue
			await roll_dice()
			if _is_current_player_bankrupt():
				break
			continue

		if current_state == TurnState.EVALUATING:
			if not _pending_rent_charge.is_empty():
				if can_use_passe_porteira() and bot_ai.should_use_passe_porteira(bot, int(_pending_rent_charge.get("rent_amount", 0))):
					use_passe_porteira()
				else:
					pay_pending_rent()
				continue
			var pos: int = int(bot["position"])
			var tile: Dictionary = tiles[pos] if pos >= 0 and pos < tiles.size() else {}
			if _can_buy_current_tile() and bot_ai.should_buy_property(bot, tile, pos, _build_bot_board_state()):
				_log_both(bot_ai.get_flavor_message("BUY", bot_name))
				buy_current_property()
			else:
				_log_both(bot_ai.get_flavor_message("DECLINE", bot_name))
				decline_buy_property()
			continue

		if current_state == TurnState.MANAGEMENT:
			if int(bot["money"]) < 0:
				var liq: Dictionary = bot_ai.choose_liquidation_action(
					bot,
					_get_sellable_tiles_for(bot_id),
					_get_mortgageable_tiles_for(bot_id),
					tiles,
					property_buildings,
					property_owners,
					_build_player_teams_map()
				)
				var liq_action: String = str(liq.get("action", "NONE"))
				var liq_tile: int = int(liq.get("tile_index", -1))
				if liq_action == "MORTGAGE" and liq_tile >= 0:
					_log_both(bot_ai.get_flavor_message("LIQUIDATE", bot_name))
					toggle_mortgage(liq_tile)
					continue
				if liq_action == "SELL_BUILDING" and liq_tile >= 0:
					_log_both(bot_ai.get_flavor_message("LIQUIDATE", bot_name))
					sell_building_on_property(liq_tile)
					continue

			if _can_roll_dice():
				await roll_dice()
				if expected_token != _bot_turn_token or _is_current_player_bankrupt():
					break
				continue

			if int(bot["money"]) >= 0:
				var interest_rate: float = float(board_config.get("unmortgage_interest_rate", 0.1))
				var unmortgage_tile: int = bot_ai.choose_tile_to_unmortgage(
					bot,
					_get_unmortgageable_tiles_for(bot_id),
					tiles,
					interest_rate,
					property_owners,
					_build_player_teams_map(),
					get_fim_de_safra_snapshot().get("mortgage_countdowns", {}) as Dictionary,
					is_fim_de_safra_active()
				)
				if unmortgage_tile >= 0:
					_log_both(bot_ai.get_flavor_message("UNMORTGAGE", bot_name))
					toggle_mortgage(unmortgage_tile)
					continue

				# Negociação estratégica dinâmica entre bots (máximo 1 negócio por turno)
				if not _is_puzzle_mode and not _bot_traded_this_turn and _can_open_trade():
					var proposal: Dictionary = bot_ai.choose_bot_trade_proposal(
						bot,
						players,
						_build_bot_board_state(),
						current_round,
						is_market_push_round()
					)
					if not proposal.is_empty():
						_bot_traded_this_turn = true
						var t_id: int = int(proposal.get("target_id", -1))
						var off_t: int = int(proposal.get("offer_tile", -1))
						var req_t: int = int(proposal.get("request_tile", -1))
						var c_delta: int = int(proposal.get("cash_delta", 0))
						execute_trade(t_id, off_t, req_t, c_delta)
						continue

				var build_tile: int = bot_ai.choose_building_to_buy(
					bot,
					_get_buildable_tiles_for(bot_id),
					tiles,
					property_buildings,
					current_round,
					is_market_push_round(),
					_get_effective_house_cost_multiplier()
				)
				if build_tile >= 0:
					_log_both(bot_ai.get_flavor_message("BUILD", bot_name))
					build_on_property(build_tile)
					continue

			if _can_end_turn():
				_log_both(bot_ai.get_flavor_message("END_TURN", bot_name))
				end_turn()
			break

		break

	if _match_active and expected_token == _bot_turn_token and current_state != TurnState.GAME_OVER and _is_current_player_bot_owner():
		if _is_auction_active():
			_is_bot_thinking = false
			_sync_hud()
		elif _is_current_player_bankrupt():
			_is_animating = false
			current_state = TurnState.MANAGEMENT
			end_turn()
		elif _can_end_turn():
			end_turn()
		else:
			var cur_bot: Dictionary = players[current_player_index]
			var cur_bot_id: int = int(cur_bot.get("id", -1))
			_is_bot_thinking = false
			if int(cur_bot.get("money", 0)) < 0 and _has_liquidatable_assets(cur_bot_id) and actions_taken >= BOT_MAX_ACTIONS_PER_TURN:
				call_deferred("_maybe_start_bot_turn")
			elif int(cur_bot.get("money", 0)) < 0:
				_check_bankruptcy(cur_bot, true)
				if current_state != TurnState.GAME_OVER:
					_advance_turn_after_bankruptcy(cur_bot_id)
			else:
				_sync_hud()
	elif expected_token == _bot_turn_token:
		_is_bot_thinking = false
		_sync_hud()

func _finish_post_move_step(player: Dictionary) -> void:
	if current_state == TurnState.GAME_OVER:
		return
	if bool(player.get("bankrupt", false)) or int(player.get("money", 0)) < 0:
		_has_extra_roll = false
		doubles_count = 0
		current_state = TurnState.MANAGEMENT
		if _is_puzzle_mode:
			check_puzzle_conditions()
		return
	if _has_extra_roll and not bool(player.get("in_jail", false)):
		_log_both("Tirou dupla! Pode rolar os dados de novo.")
		current_state = TurnState.WAITING_ROLL
	else:
		current_state = TurnState.MANAGEMENT
	if _is_puzzle_mode:
		check_puzzle_conditions()

func decline_buy_property() -> void:
	if not _match_active or _is_animating or current_state != TurnState.EVALUATING or not _pending_rent_charge.is_empty():
		return
	var player: Dictionary = players[current_player_index]
	var pos: int = int(player["position"])
	var tile_name: String = str(tiles[pos]["name"]) if (pos >= 0 and pos < tiles.size()) else "Lote"
	if pos >= 0 and pos < tiles.size():
		_last_tile_summary = "%s recusou a compra de %s." % [str(player["name"]), tile_name]
	else:
		_last_tile_summary = "%s recusou a compra." % str(player["name"])
	_log_both(_last_tile_summary)
	_finish_post_move_step(player)
	_evaluate_secret_missions()
	if _is_auction_on_decline_active() and pos >= 0 and pos < tiles.size() and not property_owners.has(pos):
		var t_type: String = str(tiles[pos].get("type", ""))
		if t_type == "PROPERTY" or t_type == "COMPANY":
			if start_periodic_land_auction(pos, "Leilão Imediato!", "%s recusou %s — lote aberto em leilão!" % [str(player["name"]), tile_name]):
				return
	_sync_hud()
	if hud != null:
		hud.flash_action_feedback("warning")

func build_on_property(tile_idx: int) -> void:
	var player: Dictionary = players[current_player_index]
	var pid: int = int(player["id"])
	if not _can_build_on(pid, tile_idx):
		return

	var tile: Dictionary = tiles[tile_idx]
	var cost: int = _get_effective_house_cost(tile)
	var current_lvl: int = property_buildings.get(tile_idx, 0)

	_adjust_player_money(player, -cost)
	if current_lvl == 4:
		bank_houses_left += 4
		bank_hotels_left -= 1
		property_buildings[tile_idx] = 5
		_log_both("Bah, estância de luxo! %s construiu um HOTEL em %s (%d Pilas)." % [str(player["name"]), str(tile["name"]), cost])
	else:
		bank_houses_left -= 1
		property_buildings[tile_idx] = current_lvl + 1
		_log_both("%s construiu casa (%d/4) em %s por %d Pilas." % [str(player["name"]), current_lvl + 1, str(tile["name"]), cost])

	if board_view != null:
		board_view.update_buildings(property_buildings)
		_broadcast_tile_pulse(tile_idx, Color("#FFD166"), "HOTEL!" if current_lvl == 4 else "+1 CASA")
	_inc_match_stat(pid, "builds_made", 1)
	_play_sfx("build")
	_evaluate_secret_missions()
	if _is_puzzle_mode:
		check_puzzle_conditions()
	if current_state != TurnState.GAME_OVER:
		_sync_hud()
	if hud != null:
		hud.flash_action_feedback("positive")
	var b_title: String = "Hotel Construído!" if current_lvl == 4 else "Casa Construída!"
	_broadcast_toast_event(b_title, "%s ampliou %s (P$ %d)." % [str(player["name"]), str(tile["name"]), cost], "build")

func sell_building_on_property(tile_idx: int) -> void:
	var player: Dictionary = players[current_player_index]
	var pid: int = int(player["id"])
	if not _can_sell_building_on(pid, tile_idx):
		return

	var tile: Dictionary = tiles[tile_idx]
	var half_cost: int = _get_building_sell_value(tile)
	var current_lvl: int = property_buildings.get(tile_idx, 0)

	if current_lvl >= 5:
		if bank_houses_left >= 4:
			bank_hotels_left += 1
			bank_houses_left -= 4
			property_buildings[tile_idx] = 4
			_adjust_player_money(player, half_cost)
			_log_both("%s vendeu o HOTEL de %s por %d Pilas (voltou para 4 casas)." % [str(player["name"]), str(tile["name"]), half_cost])
		else:
			# Sem 4 casas no Banco: reequilibra o grupo inteiro preservando diferenca <= 1 nivel
			var group_name: String = str(tile.get("group", ""))
			var g_indices: Array[int] = _get_group_tile_indices(group_name)
			var existing_houses: int = 0
			var hotels_in_group: int = 0
			var cur_sum_levels: int = 0
			for g_idx: int in g_indices:
				var gl: int = clampi(property_buildings.get(g_idx, 0), 0, 5)
				cur_sum_levels += gl
				if gl >= 5:
					hotels_in_group += 1
				else:
					existing_houses += gl
			var total_houses_pool: int = mini(existing_houses + bank_houses_left, 4 * g_indices.size())
			var n_lots: int = maxi(1, g_indices.size())
			var base_lvl: int = floori(float(total_houses_pool) / float(n_lots))
			var rem_houses: int = total_houses_pool - (base_lvl * n_lots)
			var new_sum_levels: int = 0
			for i_g: int in range(g_indices.size()):
				var g_idx: int = g_indices[i_g]
				var target_l: int = base_lvl + (1 if i_g < rem_houses else 0)
				target_l = mini(target_l, clampi(property_buildings.get(g_idx, 0), 0, 4))
				if target_l <= 0:
					property_buildings.erase(g_idx)
				else:
					property_buildings[g_idx] = target_l
				new_sum_levels += target_l
			bank_hotels_left += hotels_in_group
			bank_houses_left = existing_houses + bank_houses_left - new_sum_levels
			var total_sold_levels: int = maxi(1, cur_sum_levels - new_sum_levels)
			var total_refund: int = half_cost * total_sold_levels
			_adjust_player_money(player, total_refund)
			_log_both("Banco sem 4 casas: %s liquidou equilibradamente o grupo %s (+%d Pilas)." % [str(player["name"]), group_name, total_refund])
	else:
		var next_lvl: int = current_lvl - 1
		bank_houses_left += 1
		property_buildings[tile_idx] = next_lvl
		_adjust_player_money(player, half_cost)
		_log_both("%s vendeu 1 casa em %s por %d Pilas (%d/4 restante)." % [str(player["name"]), str(tile["name"]), half_cost, next_lvl])

	if int(player["money"]) >= 0:
		_last_creditor_id = -1
		player["debt_creditor_id"] = -1

	if board_view != null:
		board_view.update_buildings(property_buildings)
	_play_sfx("mortgage")
	_check_post_liquidation_bankruptcy(player)
	_evaluate_secret_missions()
	if _is_puzzle_mode:
		check_puzzle_conditions()
	if current_state != TurnState.GAME_OVER:
		_sync_hud()
	if hud != null:
		hud.flash_action_feedback("warning")

func apply_construction_cart(raw_target_levels: Dictionary) -> bool:
	if not _match_active or _is_animating or _is_auction_active() or current_state == TurnState.GAME_OVER or current_state == TurnState.MOVING:
		return false
	if players.is_empty() or current_player_index < 0 or current_player_index >= players.size():
		return false
	var player: Dictionary = players[current_player_index]
	var pid: int = int(player["id"])
	if bool(player.get("bankrupt", false)):
		return false

	var target_levels: Dictionary[int, int] = {}
	for k: Variant in raw_target_levels.keys():
		var tid: int = int(k)
		if tid < 0 or tid >= tiles.size():
			return false
		target_levels[tid] = clampi(int(raw_target_levels[k]), 0, 5)

	if target_levels.is_empty():
		return false

	# Agrupar por grupo de cor e validar monopólio, hipotecas, equilíbrio e estoque do Banco
	var touched_groups: Dictionary[String, bool] = {}
	for tid: int in target_levels.keys():
		var tile: Dictionary = tiles[tid]
		if str(tile.get("type", "")) != "PROPERTY":
			return false
		if not _is_owned_by_player_or_team(tid, pid):
			return false
		var g_name: String = str(tile.get("group", ""))
		if not _has_monopoly(pid, g_name):
			return false
		touched_groups[g_name] = true

	var net_cost: int = 0
	var houses_delta: int = 0
	var hotels_delta: int = 0
	var changes_count: int = 0

	for g_name: String in touched_groups.keys():
		var g_indices: Array[int] = _get_group_tile_indices(g_name)
		var any_mort: bool = false
		for g_idx: int in g_indices:
			if mortgaged_tiles.get(g_idx, false):
				any_mort = true
				break

		var min_lvl: int = 99
		var max_lvl: int = -1
		for g_idx: int in g_indices:
			var old_lvl: int = clampi(property_buildings.get(g_idx, 0), 0, 5)
			var new_lvl: int = target_levels.get(g_idx, old_lvl)
			if any_mort and new_lvl > old_lvl:
				_log_both("Carrinho recusado: desipoteque todo o grupo %s antes de construir." % g_name)
				return false
			min_lvl = mini(min_lvl, new_lvl)
			max_lvl = maxi(max_lvl, new_lvl)
			if new_lvl != old_lvl:
				changes_count += 1
				var tile: Dictionary = tiles[g_idx]
				var h_cost: int = _get_effective_house_cost(tile)
				var sell_unit: int = _get_building_sell_value(tile)
				if new_lvl > old_lvl:
					net_cost += (new_lvl - old_lvl) * h_cost
				else:
					net_cost -= (old_lvl - new_lvl) * sell_unit

				var old_h: int = old_lvl if old_lvl <= 4 else 0
				var old_ht: int = 1 if old_lvl >= 5 else 0
				var new_h: int = new_lvl if new_lvl <= 4 else 0
				var new_ht: int = 1 if new_lvl >= 5 else 0
				houses_delta += (new_h - old_h)
				hotels_delta += (new_ht - old_ht)

		if max_lvl - min_lvl > 1:
			_log_both("Carrinho recusado: mantenha o equilíbrio entre os terrenos do grupo %s." % g_name)
			return false

	if changes_count == 0:
		return false
	if bank_houses_left - houses_delta < 0 or bank_hotels_left - hotels_delta < 0:
		_log_both("Carrinho recusado: estoque insuficiente de casas/hotéis no Banco (32C / 12H).")
		return false
	if net_cost > 0 and int(player["money"]) - net_cost < 0:
		_log_both("Carrinho recusado: saldo insuficiente para confirmar as obras.")
		return false

	# Aplicar todas as alterações em lote de forma atômica
	bank_houses_left -= houses_delta
	bank_hotels_left -= hotels_delta
	_adjust_player_money(player, -net_cost)
	if int(player["money"]) >= 0:
		_last_creditor_id = -1
		player["debt_creditor_id"] = -1

	for tid: int in target_levels.keys():
		var old_lvl_t: int = property_buildings.get(tid, 0)
		var new_lvl: int = target_levels[tid]
		if new_lvl <= 0:
			property_buildings.erase(tid)
		else:
			property_buildings[tid] = new_lvl
		if board_view != null and new_lvl != old_lvl_t:
			_broadcast_tile_pulse(tid, Color("#FFD166") if new_lvl >= 5 else Color("#52B788"), "HOTEL!" if new_lvl >= 5 else "OBRAS!")

	if board_view != null:
		board_view.update_buildings(property_buildings)
	_play_sfx("build" if net_cost >= 0 else "mortgage")
	var verb_txt: String = "investiu %d Pilas" % net_cost if net_cost >= 0 else "recebeu %d Pilas em demolições" % absi(net_cost)
	_log_both("%s confirmou carrinho de obras (%d lotes atualizados, %s)." % [str(player["name"]), changes_count, verb_txt])
	_check_post_liquidation_bankruptcy(player)
	_evaluate_secret_missions()
	if _is_puzzle_mode:
		check_puzzle_conditions()
	if current_state != TurnState.GAME_OVER:
		_sync_hud()
	if hud != null:
		hud.flash_action_feedback("positive" if net_cost >= 0 else "warning")
	_broadcast_toast_event("Obras Confirmadas!", "%s atualizou %d lote(s) (%s)." % [str(player["name"]), changes_count, verb_txt], "build")
	return true

func toggle_mortgage(tile_idx: int) -> void:
	var player: Dictionary = players[current_player_index]
	var pid: int = int(player["id"])
	if not _can_toggle_mortgage(pid, tile_idx):
		return

	var tile: Dictionary = tiles[tile_idx]
	var m_val: int = _get_mortgage_value(tile)

	var was_mortgaged: bool = mortgaged_tiles.get(tile_idx, false)
	if was_mortgaged:
		var redeem_cost: int = _get_redeem_cost(tile)
		var interest_paid: int = maxi(0, redeem_cost - m_val)
		_total_mortgage_interest_paid[pid] = int(_total_mortgage_interest_paid.get(pid, 0)) + interest_paid
		_adjust_player_money(player, -redeem_cost)
		mortgaged_tiles[tile_idx] = false
		mortgaged_properties_rounds.erase(tile_idx)
		_last_tile_summary = "%s desipotecou %s por %d Pilas." % [str(player["name"]), str(tile["name"]), redeem_cost]
		_log_both(_last_tile_summary)
	else:
		_adjust_player_money(player, m_val)
		mortgaged_tiles[tile_idx] = true
		mortgaged_properties_rounds[tile_idx] = current_round
		_last_tile_summary = "%s hipotecou %s e levantou %d Pilas." % [str(player["name"]), str(tile["name"]), m_val]
		_log_both(_last_tile_summary)

	if int(player["money"]) >= 0:
		_last_creditor_id = -1
		player["debt_creditor_id"] = -1

	if board_view != null:
		board_view.update_ownership(property_owners, mortgaged_tiles)
	_play_sfx("build" if was_mortgaged else "mortgage")
	_check_post_liquidation_bankruptcy(player)
	_evaluate_secret_missions()
	if _is_puzzle_mode:
		check_puzzle_conditions()
	if current_state != TurnState.GAME_OVER:
		_sync_hud()
	if hud != null:
		hud.flash_action_feedback("positive" if was_mortgaged else "warning")

func _check_post_liquidation_bankruptcy(player: Dictionary) -> void:
	if int(player.get("money", 0)) >= 0 or bool(player.get("bankrupt", false)):
		return
	var pid: int = int(player.get("id", -1))
	if _has_liquidatable_assets(pid):
		return
	_check_bankruptcy(player, false)
	if bool(player.get("bankrupt", false)) and current_state != TurnState.GAME_OVER:
		if not players.is_empty() and current_player_index >= 0 and current_player_index < players.size():
			if int(players[current_player_index].get("id", -1)) == pid:
				_advance_turn_after_bankruptcy(pid)

func pay_bail() -> void:
	if not _can_pay_bail():
		return
	var player: Dictionary = players[current_player_index]
	var bail: int = int(board_config.get("bail_cost", 50))
	_adjust_player_money(player, -bail)
	player["in_jail"] = false
	player["jail_turns"] = 0
	var rolled_this_turn: bool = (current_state == TurnState.MANAGEMENT)
	_last_tile_summary = "%s pagou %d Pilas de fiança e saiu do Xadrez!" % [str(player["name"]), bail]
	if rolled_this_turn:
		_last_tile_summary = "%s pagou %d Pilas de fiança e estará livre na próxima rodada." % [str(player["name"]), bail]
	_log_both(_last_tile_summary)
	_sync_hud()
	if hud != null:
		hud.flash_action_feedback("positive")

func use_jail_free_card() -> void:
	if not _can_use_jail_free_card():
		return
	var player: Dictionary = players[current_player_index]
	player["jail_free_cards"] = maxi(0, int(player.get("jail_free_cards", 0)) - 1)
	player["in_jail"] = false
	player["jail_turns"] = 0
	if not _held_jail_cards.is_empty():
		var returned_card: Dictionary = _held_jail_cards.pop_front()
		chance_cards.append(returned_card)
	_last_tile_summary = "%s usou a carta 'Sair Livre do Xadrez' e está solto para rolar!" % str(player["name"])
	_log_both(_last_tile_summary)
	_sync_hud()
	if hud != null:
		hud.flash_action_feedback("positive")

func _record_dice_roll(total: int) -> void:
	if total < 2 or total > 12:
		return
	_dice_roll_frequencies[total] = int(_dice_roll_frequencies.get(total, 0)) + 1

func roll_dice() -> void:
	if not _can_roll_dice() or _is_animating:
		return

	var session_token: int = _match_session_token
	var d1: int = randi_range(1, 6)
	var d2: int = randi_range(1, 6)
	if _is_puzzle_mode and not _puzzle_dice_queue.is_empty():
		var forced_pair: Vector2i = _puzzle_dice_queue.pop_front()
		d1 = clampi(forced_pair.x, 1, 6)
		d2 = clampi(forced_pair.y, 1, 6)
	var total: int = d1 + d2
	var is_double: bool = (d1 == d2)
	var player: Dictionary = players[current_player_index]

	_is_animating = true
	current_state = TurnState.MOVING
	_last_20_setembro_turn_key = -1
	_last_dice_sum = total
	_record_dice_roll(total)
	_has_extra_roll = false
	_last_tile_summary = "%s arremessou os dados..." % str(player["name"])
	_play_sfx("roll")
	_sync_hud()

	if _is_network_host():
		network.broadcast_match_event(_active_net_session_id, "DICE_ANIM", { "d1": d1, "d2": d2 })

	if board_view != null:
		var dice_ok: bool = await board_view.play_dice_roll(d1, d2)
		if not dice_ok or session_token != _match_session_token or not _match_active:
			if session_token == _match_session_token:
				_is_animating = false
			return

	_log_both("%s rolou [%d] e [%d] (Soma: %d)." % [str(player["name"]), d1, d2, total])

	if bool(player.get("in_jail", false)):
		if is_double:
			player["in_jail"] = false
			player["jail_turns"] = 0
			doubles_count = 0
			_log_both("Mandou bem, tchê! Tirou dupla e escapou do Xadrez!")
			await move_player(player, total, true, total)
			if session_token != _match_session_token or not _match_active:
				return
			if current_state == TurnState.GAME_OVER:
				_is_animating = false
				return
			if bool(player.get("bankrupt", false)):
				_is_animating = false
				_advance_turn_after_bankruptcy(int(player["id"]))
				return
			if current_state != TurnState.EVALUATING:
				_finish_post_move_step(player)
		else:
			player["jail_turns"] = int(player.get("jail_turns", 0)) + 1
			if int(player["jail_turns"]) >= 3:
				var bail: int = int(board_config.get("bail_cost", 50))
				_adjust_player_money(player, -bail)
				player["in_jail"] = false
				player["jail_turns"] = 0
				_last_creditor_id = -1
				_log_both("3ª tentativa sem dupla! %s pagou %d Pilas de fiança e andou %d casas." % [str(player["name"]), bail, total])
				_check_bankruptcy(player, false)
				if current_state == TurnState.GAME_OVER:
					_is_animating = false
					return
				if bool(player.get("bankrupt", false)):
					_advance_turn_after_bankruptcy(int(player["id"]))
					return
				if not bool(player.get("bankrupt", false)):
					await move_player(player, total, true, total)
					if session_token != _match_session_token or not _match_active:
						return
					if bool(player.get("bankrupt", false)):
						if current_state != TurnState.GAME_OVER:
							_advance_turn_after_bankruptcy(int(player["id"]))
						return
					if current_state != TurnState.EVALUATING and current_state != TurnState.GAME_OVER:
						current_state = TurnState.MANAGEMENT
			else:
				_log_both("Nada de dupla (%d/3 no Xadrez). Continua preso." % int(player["jail_turns"]))
				_last_tile_summary = "%s continua no Xadrez (%d/3 tentativas)." % [str(player["name"]), int(player["jail_turns"])]
				current_state = TurnState.MANAGEMENT
		_is_animating = false
		_sync_hud()
		if _pending_bot_after_move or (_is_current_player_bot() and not _is_bot_thinking):
			_pending_bot_after_move = false
			call_deferred("_maybe_start_bot_turn")
		return

	if is_double:
		doubles_count += 1
		if doubles_count == 3:
			_log_both("Capaz! Três duplas seguidas! %s foi pro Xadrez!" % str(player["name"]))
			send_to_jail(player)
			_is_animating = false
			_sync_hud()
			return
		_has_extra_roll = true
	else:
		doubles_count = 0

	await move_player(player, total, true, total)
	if session_token != _match_session_token or not _match_active:
		return

	_is_animating = false
	if current_state == TurnState.GAME_OVER:
		return
	if bool(player.get("bankrupt", false)):
		_advance_turn_after_bankruptcy(int(player["id"]))
		return
	if current_state != TurnState.EVALUATING:
		_finish_post_move_step(player)
	elif _is_puzzle_mode and current_state != TurnState.GAME_OVER:
		check_puzzle_conditions()

	if current_state == TurnState.GAME_OVER:
		return
	_sync_hud()
	if _pending_bot_after_move or (_is_current_player_bot() and not _is_bot_thinking):
		_pending_bot_after_move = false
		call_deferred("_maybe_start_bot_turn")

func move_player(player: Dictionary, steps: int, allow_pass_go: bool = true, dice_sum: int = 0) -> void:
	if tiles.is_empty():
		return
	var session_token: int = _match_session_token
	current_state = TurnState.MOVING
	var old_pos: int = int(player["position"])
	var size: int = tiles.size()
	var new_pos: int = posmod(old_pos + steps, size)

	player["position"] = new_pos
	if _is_network_host():
		network.broadcast_match_event(_active_net_session_id, "PAWN_MOVE", {
			"player_id": int(player["id"]),
			"from_pos": old_pos,
			"steps": steps,
			"to_pos": new_pos
		})
	if board_view != null:
		var move_ok: bool = await board_view.animate_token_move(int(player["id"]), old_pos, steps, players)
		if not move_ok or session_token != _match_session_token or not _match_active:
			return

	if allow_pass_go and steps > 0 and (old_pos + steps) >= size:
		var bonus: int = _get_effective_pass_go_bonus()
		if bonus == 0 and is_fim_de_safra_active():
			_log_both("Fim de Safra ativo: bônus do Galpão Central suspenso.")
		else:
			_adjust_player_money(player, bonus)
			if int(player["money"]) >= 0:
				_last_creditor_id = -1
				player["debt_creditor_id"] = -1
			_log_both("Cruzou o Galpão Central! Ganhou %d Pilas." % bonus)
			if board_view != null:
				_broadcast_tile_pulse(0, Color("#52B788"), "")
			_broadcast_toast_event("Galpão Central!", "%s recebeu +%d Pilas pela volta." % [str(player["name"]), bonus], "positive")
			_evaluate_secret_missions()

	var landed_tile: Dictionary = tiles[new_pos]
	_log_both("%s parou em [%d] %s." % [str(player["name"]), new_pos, str(landed_tile["name"])])
	await evaluate_tile(player, landed_tile, new_pos, dice_sum)

func _get_rival_representatives(actor_id: int) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var seen_teams: Dictionary[int, bool] = {}
	for other: Dictionary in players:
		var other_id: int = int(other.get("id", -1))
		if other_id < 0 or are_allied_players(other_id, actor_id) or bool(other.get("bankrupt", false)):
			continue
		if is_team_mode():
			var tid: int = get_player_team_id(other_id)
			if tid >= 0:
				if seen_teams.has(tid):
					continue
				seen_teams[tid] = true
		result.append(other)
	return result

func _pay_player_or_bankrupt(payer: Dictionary, creditor: Dictionary, amount: int) -> int:
	if amount <= 0 or payer.is_empty():
		return 0
	var payer_id: int = int(payer.get("id", -1))
	var creditor_id: int = int(creditor.get("id", -1)) if not creditor.is_empty() else -1
	var cash_before: int = int(payer.get("money", 0))
	var max_liq: int = _get_max_liquidatable_cash(payer_id)
	var will_bankrupt_immediately: bool = (cash_before - amount + max_liq) < 0

	if will_bankrupt_immediately:
		# Nunca cria dinheiro do nada: credor recebe apenas o caixa real disponível do devedor
		var real_paid: int = maxi(0, cash_before)
		_adjust_player_money(payer, -amount)
		if real_paid > 0 and not creditor.is_empty():
			_adjust_player_money(creditor, real_paid)
		if creditor_id >= 0:
			_last_creditor_id = creditor_id
			payer["debt_creditor_id"] = creditor_id
		_check_bankruptcy(payer, true, creditor_id)
		return real_paid

	_adjust_player_money(payer, -amount)
	if not creditor.is_empty():
		_adjust_player_money(creditor, amount)
	if int(payer.get("money", 0)) < 0 and creditor_id >= 0:
		_last_creditor_id = creditor_id
		payer["debt_creditor_id"] = creditor_id
	_check_bankruptcy(payer, false, creditor_id)
	return amount

func _calculate_rent(tile: Dictionary, pos: int, owner_id: int, dice_sum: int) -> int:
	if mortgaged_tiles.get(pos, false):
		return 0

	var season_id: String = get_current_season_id() if _seasons_enabled else ""
	if str(tile.get("type", "")) == "COMPANY":
		var mult: int = int(tile.get("multiplier", 40))
		var roll_ref: int = dice_sum if dice_sum > 0 else (_last_dice_sum if _last_dice_sum > 0 else randi_range(2, 12))
		var comp_rent: int = roll_ref * mult
		if season_id == "PRIMAVERA":
			comp_rent = roundi(float(comp_rent) * 1.20)
		return comp_rent

	var rent_list: Array = tile.get("rent", [])
	var max_rent_idx: int = maxi(0, rent_list.size() - 1)
	var b_lvl: int = clampi(property_buildings.get(pos, 0), 0, max_rent_idx)
	var rent_val: int = int(rent_list[b_lvl]) if rent_list.size() > 0 else 0

	var group_name: String = str(tile.get("group", ""))
	if b_lvl == 0:
		if _has_monopoly(owner_id, group_name):
			rent_val *= 2

	if season_id == "PRIMAVERA" and (group_name == "MARROM" or group_name == "AZUL_CLARO" or group_name == "ROSA"):
		rent_val = roundi(float(rent_val) * 1.20)
	elif season_id == "VERAO" and (group_name == "LARANJA" or group_name == "VERMELHO" or group_name == "AMARELO"):
		rent_val = roundi(float(rent_val) * 1.25)
	elif season_id == "INVERNO" and b_lvl == 0:
		rent_val = maxi(1, roundi(float(rent_val) * 0.90))

	return rent_val

func _settle_rival_rent(player: Dictionary, owner: Dictionary, tile: Dictionary, pos: int, rent_amount: int) -> void:
	var landing_pid: int = int(player.get("id", -1))
	var owner_id: int = int(owner.get("id", property_owners.get(pos, -1)))
	var actual_paid: int = _pay_player_or_bankrupt(player, owner, rent_amount)
	var tax_amount: int = 0
	var net_rent: int = actual_paid
	if is_fim_de_safra_active() and actual_paid > 0 and not owner.is_empty():
		var tax_pct: int = get_fim_de_safra_tax_percent()
		tax_amount = floori(float(actual_paid) * (float(tax_pct) / 100.0))
		net_rent = maxi(0, actual_paid - tax_amount)
		if tax_amount > 0:
			_adjust_player_money(owner, -tax_amount)
			_log_both("Fim de Safra: retido %d Pilas (%d%% Fim de Safra) do aluguel de %s." % [tax_amount, tax_pct, str(tile["name"])])
	_inc_match_stat(landing_pid, "rent_paid", actual_paid)
	_inc_match_stat(owner_id, "rent_collected", net_rent)
	if actual_paid > int(_highest_rent_paid.get("amount", 0)):
		_highest_rent_paid = {
			"amount": actual_paid,
			"payer_id": landing_pid,
			"receiver_id": owner_id,
			"tile_idx": pos
		}
	var owner_name: String = str(owner.get("name", "Banco"))
	_last_tile_summary = "Pagou %d Pilas de aluguel em %s para %s!" % [actual_paid, str(tile["name"]), owner_name]
	_log_both(_last_tile_summary)
	_play_sfx("pay")
	if board_view != null:
		_broadcast_tile_pulse(pos, Color("#FF6B6B"), "")
	_broadcast_toast_event("Aluguel Pago!", "%s pagou %d Pilas para %s." % [str(player["name"]), actual_paid, owner_name], "negative")
	_evaluate_secret_missions()
	if current_state != TurnState.GAME_OVER:
		current_state = TurnState.MANAGEMENT

func evaluate_tile(player: Dictionary, tile: Dictionary, pos: int, dice_sum: int = 0) -> void:
	var tile_type: String = str(tile.get("type", ""))
	match tile_type:
		"PROPERTY", "COMPANY":
			var price: int = int(tile.get("price", 0))
			if not property_owners.has(pos):
				if tile_type == "COMPANY":
					var mult: int = int(tile.get("multiplier", 40))
					_last_tile_summary = "Livre: %s | Preço: P$ %d | Aluguel: %dx soma dos dados" % [str(tile["name"]), price, mult]
				else:
					var rent_preview: int = _calculate_rent(tile, pos, -1, 7)
					_last_tile_summary = "Livre: %s | Preço: P$ %d | Aluguel base: P$ %d" % [str(tile["name"]), price, rent_preview]
				current_state = TurnState.EVALUATING
			else:
				var owner_id: int = property_owners[pos]
				var landing_pid: int = int(player["id"])
				if owner_id == landing_pid:
					_last_tile_summary = "Sua propriedade: %s" % str(tile["name"])
					current_state = TurnState.MANAGEMENT
				elif are_allied_players(owner_id, landing_pid):
					var ally_name: String = str(_get_player_by_id(owner_id).get("name", "Aliado"))
					var ally_team: String = str(player.get("team_name", "Equipe"))
					_last_tile_summary = "Estadia aliada (%s • %s): %s sem aluguel!" % [ally_team, ally_name, str(tile["name"])]
					_log_both(_last_tile_summary)
					current_state = TurnState.MANAGEMENT
				elif not has_rent_waiver_pact(owner_id, landing_pid).is_empty():
					var partner_pact: Dictionary = has_rent_waiver_pact(owner_id, landing_pid)
					var rounds_rem: int = int(partner_pact.get("rounds_left", 1))
					var partner_name: String = str(_get_player_by_id(owner_id).get("name", "Parceiro"))
					_last_tile_summary = "Parceria Campeira (%s • %d rod.): %s sem aluguel!" % [partner_name, rounds_rem, str(tile["name"])]
					_log_both("Contrato de Parceria ativo (%s x %s, %d rod. restante(s)): isenção de aluguel em %s!" % [str(player["name"]), partner_name, rounds_rem, str(tile["name"])])
					_broadcast_toast_event("Parceria Campeira!", "Isenção temporária de aluguel em %s (%d rod.)." % [str(tile["name"]), rounds_rem], "turn")
					current_state = TurnState.MANAGEMENT
				else:
					var owner: Dictionary = _get_player_by_id(owner_id)
					var rent_suspended_in_jail: bool = false
					if not bool(_house_rules.get("rent_in_jail", true)):
						rent_suspended_in_jail = _is_owner_side_in_jail(owner_id)
					if rent_suspended_in_jail:
						_last_tile_summary = "Dono no Xadrez — %s sem aluguel pela Regra da Casa!" % str(tile["name"])
						_log_both(_last_tile_summary)
					else:
						var rent_amount: int = _calculate_rent(tile, pos, owner_id, dice_sum)
						if rent_amount <= 0:
							_last_tile_summary = "%s está hipotecada! Nenhum aluguel cobrado." % str(tile["name"])
							_log_both(_last_tile_summary)
						else:
							if is_passe_porteira_enabled() and int(player.get("passes_porteira", 0)) > 0:
								_pending_rent_charge = {
									"player_id": landing_pid,
									"owner_id": owner_id,
									"tile_index": pos,
									"tile_name": str(tile.get("name", "Propriedade")),
									"owner_name": str(owner.get("name", "Rival")),
									"rent_amount": rent_amount,
									"dice_sum": dice_sum
								}
								if bool(player.get("is_bot", false)):
									if bot_ai.should_use_passe_porteira(player, rent_amount):
										use_passe_porteira()
										return
									_pending_rent_charge.clear()
									_settle_rival_rent(player, owner, tile, pos, rent_amount)
								else:
									_last_tile_summary = "Aluguel pendente: P$ %d em %s para %s — pague ou use 1 Passe de Porteira!" % [rent_amount, str(tile["name"]), str(owner.get("name", "Rival"))]
									current_state = TurnState.EVALUATING
									_sync_hud()
									return
							else:
								_settle_rival_rent(player, owner, tile, pos, rent_amount)
					if current_state != TurnState.GAME_OVER:
						current_state = TurnState.MANAGEMENT
		"TAX":
			var tax: int = _get_effective_tax_amount(tile)
			_adjust_player_money(player, -tax)
			if int(player["money"]) < 0:
				_last_creditor_id = -1
				player["debt_creditor_id"] = -1
			_last_tile_summary = "%s: pagou %d Pilas." % [str(tile["name"]), tax]
			_log_both(_last_tile_summary)
			_play_sfx("pay")
			if board_view != null:
				_broadcast_tile_pulse(pos, Color("#FF6B6B"), "")
			_broadcast_toast_event(str(tile["name"]), "%s pagou %d Pilas ao Banco." % [str(player["name"]), tax], "negative")
			_check_bankruptcy(player, false)
			if current_state != TurnState.GAME_OVER:
				current_state = TurnState.MANAGEMENT
		"GO_TO_JAIL":
			_last_tile_summary = "Deu ruim! Mandaram pro Xadrez!"
			send_to_jail(player)
		"FREE_PARKING":
			_trigger_20_setembro_event(player, pos)
		"CHANCE":
			await _draw_chance_card(player)
		_:
			_last_tile_summary = "Casa: %s" % str(tile["name"])
			current_state = TurnState.MANAGEMENT

func _trigger_20_setembro_event(player: Dictionary, pos: int) -> void:
	# Evento temático Feriadão de 20 de Setembro (ativo em todos os modos na casa FREE_PARKING):
	# 1. Se não houver leilão periódico pendente/executado nesta rodada (e fora de puzzle), convoca Leilão Farroupilha (1x por rodada).
	# 2. Caso contrário, promove o Rateio de Chimarrão no Galpão (+20 Pilas por lado adversário solvente, soma zero).
	# 3. Sem lote nem adversário solvente, concede bônus simbólico da Semana Farroupilha (+25 Pilas).
	var active_pid: int = int(player.get("id", -1))
	var turn_key: int = current_round * 100 + maxi(0, active_pid)
	if _last_20_setembro_turn_key == turn_key:
		current_state = TurnState.MANAGEMENT
		return
	_last_20_setembro_turn_key = turn_key

	var p_name: String = str(player.get("name", "Estanceiro"))
	_play_sfx("festival")
	if board_view != null:
		_broadcast_tile_pulse(pos, Color("#22C55E"), "20 DE SETEMBRO!")
	current_state = TurnState.MANAGEMENT

	var can_try_auction: bool = (
		not _is_puzzle_mode
		and not _pending_periodic_auction
		and _auction_round_flag != current_round
		and not _is_auction_active()
	)
	if can_try_auction:
		var auc_tile: int = _pick_periodic_auction_tile()
		if auc_tile >= 0:
			var auc_name: String = str(tiles[auc_tile].get("name", "Terreno"))
			if start_periodic_land_auction(auc_tile, "Feriadão de 20 de Setembro!", "%s abriu Leilão Farroupilha por %s!" % [p_name, auc_name]):
				_auction_round_flag = current_round
				_last_tile_summary = "20 de Setembro! %s convocou Leilão Farroupilha por %s!" % [p_name, auc_name]
				return

	var payer_contrib: int = FERIADAO_RATEIO_PER_RIVAL
	var collected_total: int = 0
	var contributors_count: int = 0
	for other: Dictionary in _get_rival_representatives(active_pid):
		if int(other.get("money", 0)) >= payer_contrib:
			_adjust_player_money(other, -payer_contrib)
			collected_total += payer_contrib
			contributors_count += 1

	if collected_total > 0:
		_adjust_player_money(player, collected_total)
		if int(player.get("money", 0)) >= 0:
			_last_creditor_id = -1
			player["debt_creditor_id"] = -1
		_last_tile_summary = "20 de Setembro! Rateio de Chimarrão rendeu +%d Pilas para %s!" % [collected_total, p_name]
		_log_both("Festa de 20 de Setembro! Rateio de Chimarrão no Galpão: %d lado(s) contribuíram com %d Pilas cada (+%d Pilas para %s)." % [contributors_count, payer_contrib, collected_total, p_name])
		_broadcast_toast_event("Feriadão de 20 de Setembro!", "Rateio de Chimarrão no Galpão: %s recebeu +%d Pilas!" % [p_name, collected_total], "chance")
		_evaluate_secret_missions()
	else:
		var bank_gift: int = FERIADAO_FALLBACK_GIFT
		_adjust_player_money(player, bank_gift)
		if int(player.get("money", 0)) >= 0:
			_last_creditor_id = -1
			player["debt_creditor_id"] = -1
		_last_tile_summary = "20 de Setembro! %s recebeu bônus simbólico de +%d Pilas!" % [p_name, bank_gift]
		_log_both("Festa de 20 de Setembro! Sem lotes para leilão nem rateio — %s recebeu bônus simbólico da Semana Farroupilha (+%d Pilas)." % [p_name, bank_gift])
		_broadcast_toast_event("Feriadão de 20 de Setembro!", "Semana Farroupilha: %s ganhou +%d Pilas." % [p_name, bank_gift], "chance")
		_evaluate_secret_missions()

func _resolve_seasonal_card_amount(card: Dictionary) -> Dictionary:
	var match_s: String = str(card.get("season_match", ""))
	var is_match: bool = _seasons_enabled and match_s != "" and get_current_season_id() == match_s
	var base_amt: int = int(card.get("amount", 0))
	var eff_amt: int = int(card.get("season_amount", base_amt)) if is_match else base_amt
	return { "amount": eff_amt, "matched": is_match, "season": match_s }

func _describe_chance_card_effect(card: Dictionary) -> Dictionary:
	var ctype: String = str(card.get("type", ""))
	match ctype:
		"GAIN_MONEY":
			return { "badge": "+ RECEITA • +P$ %d" % int(card.get("amount", 0)), "tone": "positive" }
		"SEASONAL_GAIN":
			var s_info: Dictionary = _resolve_seasonal_card_amount(card)
			var s_amt: int = int(s_info.get("amount", 0))
			if bool(s_info.get("matched", false)):
				return { "badge": "+ SAFRA SAZONAL ATIVA • +P$ %d" % s_amt, "tone": "positive" }
			return { "badge": "+ SAZONAL • +P$ %d" % s_amt, "tone": "positive" }
		"COLLECT_FROM_ALL":
			return { "badge": "+ RECEITA • +P$ %d DE CADA JOGADOR" % int(card.get("amount", 0)), "tone": "positive" }
		"PAY_MONEY":
			return { "badge": "- DESPESA • -P$ %d" % int(card.get("amount", 0)), "tone": "negative" }
		"SEASONAL_PAY":
			var p_info: Dictionary = _resolve_seasonal_card_amount(card)
			var p_amt: int = int(p_info.get("amount", 0))
			if bool(p_info.get("matched", false)):
				return { "badge": "- CLIMA SAZONAL ATIVO • -P$ %d" % p_amt, "tone": "negative" }
			return { "badge": "- SAZONAL • -P$ %d" % p_amt, "tone": "negative" }
		"REPAIR_BUILDINGS":
			return { "badge": "- MANUTENÇÃO • P$ %d/CASA • P$ %d/HOTEL" % [int(card.get("house_cost", 25)), int(card.get("hotel_cost", 100))], "tone": "negative" }
		"MOVE_TO_START":
			return { "badge": "➜ MOVIMENTO • GALPÃO CENTRAL (+P$ %d)" % _get_effective_pass_go_bonus(), "tone": "move" }
		"MOVE_STEPS":
			var st: int = int(card.get("steps", 1))
			var dir_txt: String = "AVANCE %d CASA(S)" % st if st > 0 else "RECUE %d CASA(S)" % absi(st)
			return { "badge": "➜ MOVIMENTO • %s" % dir_txt, "tone": "move" }
		"GO_TO_JAIL":
			return { "badge": "⚖ XADREZ • VÁ DIRETO PARA A CELA", "tone": "jail" }
		"GET_OUT_OF_JAIL_FREE":
			return { "badge": "★ CARTA ESPECIAL • SAIR LIVRE DO XADREZ", "tone": "special" }
		_:
			return { "badge": "SORTE OU AZAR", "tone": "chance" }

func _draw_chance_card(player: Dictionary) -> void:
	if chance_cards.is_empty():
		_last_tile_summary = "Sorte ou Azar, Tchê! (Sem cartas no monte)"
		current_state = TurnState.MANAGEMENT
		return

	var session_token: int = _match_session_token
	_inc_match_stat(int(player.get("id", -1)), "chance_cards_drawn", 1)
	var card: Dictionary = chance_cards.pop_front()
	var card_type: String = str(card.get("type", ""))
	if card_type != "GET_OUT_OF_JAIL_FREE":
		chance_cards.append(card)

	var card_text: String = str(card.get("text", "Carta misteriosa"))
	_last_tile_summary = card_text
	_sync_hud()
	if board_view != null:
		_broadcast_tile_pulse(int(player["position"]), Color("#F5CA5C"), "")
		var card_ok: bool = await board_view.play_chance_card_animation(card_text, 0.18)
		if not card_ok or session_token != _match_session_token or not _match_active:
			return

	var effect_info: Dictionary = _describe_chance_card_effect(card)
	var eff_tone: String = str(effect_info.get("tone", "chance"))
	_play_sfx("chance_bad" if (eff_tone == "negative" or eff_tone == "jail") else "chance_good")
	if _is_network_host():
		network.broadcast_match_event(_active_net_session_id, "CHANCE_CARD", {
			"player_name": str(player.get("name", "Estanceiro")),
			"is_bot": bool(player.get("is_bot", false)),
			"owner_peer_id": int(player.get("peer_id", 1)),
			"card_text": card_text,
			"effect_badge": str(effect_info.get("badge", "")),
			"effect_tone": str(effect_info.get("tone", "chance"))
		})

	if hud != null:
		var chance_prefs: Dictionary = _resolve_chance_card_prefs(player)
		var is_remote_owner: bool = _is_online_match() and not bool(player.get("is_bot", false)) and int(player.get("peer_id", 1)) != network.get_local_peer_id()
		var manual_for_host: bool = bool(chance_prefs.get("manual_close", false)) and not is_remote_owner
		var dur_for_host: float = float(chance_prefs.get("duration_sec", 4.5))
		if is_remote_owner:
			dur_for_host = minf(dur_for_host, 3.2)
		hud.show_chance_card_modal({
			"player_name": str(player.get("name", "Estanceiro")),
			"is_bot": bool(player.get("is_bot", false)),
			"card_text": card_text,
			"effect_badge": str(effect_info.get("badge", "")),
			"effect_tone": str(effect_info.get("tone", "chance")),
			"manual_close": manual_for_host,
			"duration_sec": dur_for_host
		})
		await hud.chance_card_dismissed
		if session_token != _match_session_token or not _match_active:
			return

	_log_both("CARTA: %s" % card_text)

	match card_type:
		"GAIN_MONEY":
			var amt: int = int(card.get("amount", 0))
			_adjust_player_money(player, amt)
			if int(player["money"]) >= 0:
				_last_creditor_id = -1
				player["debt_creditor_id"] = -1
			_evaluate_secret_missions()
			current_state = TurnState.MANAGEMENT
		"SEASONAL_GAIN":
			var sg_info: Dictionary = _resolve_seasonal_card_amount(card)
			var sg_amt: int = int(sg_info.get("amount", 0))
			_adjust_player_money(player, sg_amt)
			if int(player["money"]) >= 0:
				_last_creditor_id = -1
				player["debt_creditor_id"] = -1
			if bool(sg_info.get("matched", false)):
				_log_both("Bônus de Estação (%s)! %s recebeu %d Pilas." % [str(get_current_season_info().get("label", "")), str(player["name"]), sg_amt])
			_evaluate_secret_missions()
			current_state = TurnState.MANAGEMENT
		"PAY_MONEY":
			var amt: int = int(card.get("amount", 0))
			_adjust_player_money(player, -amt)
			if int(player["money"]) < 0:
				_last_creditor_id = -1
			_check_bankruptcy(player, false)
			if current_state != TurnState.GAME_OVER and not bool(player.get("bankrupt", false)):
				current_state = TurnState.MANAGEMENT
		"SEASONAL_PAY":
			var sp_info: Dictionary = _resolve_seasonal_card_amount(card)
			var sp_amt: int = int(sp_info.get("amount", 0))
			_adjust_player_money(player, -sp_amt)
			if int(player["money"]) < 0:
				_last_creditor_id = -1
			if bool(sp_info.get("matched", false)):
				_log_both("Agravante de Estação (%s)! %s arcou com %d Pilas." % [str(get_current_season_info().get("label", "")), str(player["name"]), sp_amt])
			_check_bankruptcy(player, false)
			if current_state != TurnState.GAME_OVER and not bool(player.get("bankrupt", false)):
				current_state = TurnState.MANAGEMENT
		"MOVE_TO_START":
			var bonus: int = _get_effective_pass_go_bonus()
			player["position"] = 0
			if bonus > 0:
				_adjust_player_money(player, bonus)
				if int(player["money"]) >= 0:
					_last_creditor_id = -1
					player["debt_creditor_id"] = -1
			if board_view != null:
				board_view.update_token_positions(players)
				_broadcast_tile_pulse(0, Color("#52B788"), "")
			if bonus == 0 and is_fim_de_safra_active():
				_log_both("Fim de Safra ativo: bônus do Galpão Central suspenso.")
			else:
				_log_both("%s recebeu %d Pilas no Galpão Central!" % [str(player["name"]), bonus])
			_evaluate_secret_missions()
			current_state = TurnState.MANAGEMENT
		"GO_TO_JAIL":
			send_to_jail(player)
		"MOVE_STEPS":
			var steps: int = int(card.get("steps", 1))
			await move_player(player, steps, steps > 0, _last_dice_sum)
			if session_token != _match_session_token or not _match_active:
				return
			if current_state != TurnState.EVALUATING and current_state != TurnState.GAME_OVER:
				current_state = TurnState.MANAGEMENT
		"GET_OUT_OF_JAIL_FREE":
			_held_jail_cards.append(card)
			player["jail_free_cards"] = int(player.get("jail_free_cards", 0)) + 1
			_log_both("%s guardou a carta 'Sair Livre do Xadrez' (total: %d)." % [str(player["name"]), int(player["jail_free_cards"])])
			current_state = TurnState.MANAGEMENT
		"REPAIR_BUILDINGS":
			var per_house: int = int(card.get("house_cost", 25))
			var per_hotel: int = int(card.get("hotel_cost", 100))
			var houses_count: int = 0
			var hotels_count: int = 0
			var repair_props: Array[int] = _get_actor_or_team_properties(int(player["id"]))
			for p_idx: int in repair_props:
				var lvl: int = property_buildings.get(p_idx, 0)
				if lvl >= 5:
					hotels_count += 1
				elif lvl > 0:
					houses_count += lvl
			var repair_total: int = houses_count * per_house + hotels_count * per_hotel
			if repair_total > 0:
				_adjust_player_money(player, -repair_total)
				if int(player["money"]) < 0:
					_last_creditor_id = -1
				var team_lbl: String = str(player.get("team_name", ""))
				if is_team_mode() and team_lbl != "":
					_log_both("Manutenção da equipe %s (%s): pagou %d Pilas (%d casa(s), %d hotel(is))." % [team_lbl, str(player["name"]), repair_total, houses_count, hotels_count])
				else:
					_log_both("Manutenção: %s pagou %d Pilas (%d casa(s), %d hotel(is))." % [str(player["name"]), repair_total, houses_count, hotels_count])
				_check_bankruptcy(player, false)
			else:
				_log_both("%s não possui construções e escapou do custo de manutenção!" % str(player["name"]))
			if current_state != TurnState.GAME_OVER and not bool(player.get("bankrupt", false)):
				current_state = TurnState.MANAGEMENT
		"COLLECT_FROM_ALL":
			var per_player: int = int(card.get("amount", 50))
			var collector_id: int = int(player["id"])
			var collected_total: int = 0
			for other: Dictionary in _get_rival_representatives(collector_id):
				if bool(other.get("bankrupt", false)):
					continue
				collected_total += _pay_player_or_bankrupt(other, player, per_player)
				if current_state == TurnState.GAME_OVER:
					break
			if int(player["money"]) >= 0:
				_last_creditor_id = -1
				player["debt_creditor_id"] = -1
			var side_lbl_c: String = "equipe adversária" if is_team_mode() else "estanceiro"
			_log_both("%s arrecadou %d Pilas no total (até P$ %d por %s)!" % [str(player["name"]), collected_total, per_player, side_lbl_c])
			_evaluate_secret_missions()
			if current_state != TurnState.GAME_OVER and not bool(player.get("bankrupt", false)):
				current_state = TurnState.MANAGEMENT
		"PAY_ALL":
			var per_player: int = int(card.get("amount", 50))
			var payer_id: int = int(player["id"])
			var paid_total: int = 0
			for other: Dictionary in _get_rival_representatives(payer_id):
				_adjust_player_money(other, per_player)
				paid_total += per_player
			_adjust_player_money(player, -paid_total)
			if int(player["money"]) < 0:
				_last_creditor_id = -1
				player["debt_creditor_id"] = -1
			var side_lbl_p: String = "equipe adversária" if is_team_mode() else "estanceiro ativo"
			_log_both("%s pagou %d Pilas no total (%d Pilas para cada %s)." % [str(player["name"]), paid_total, per_player, side_lbl_p])
			_check_bankruptcy(player, false)
			_evaluate_secret_missions()
			if current_state != TurnState.GAME_OVER and not bool(player.get("bankrupt", false)):
				current_state = TurnState.MANAGEMENT
		_:
			current_state = TurnState.MANAGEMENT

func handle_player_bankruptcy(player_id: int, creditor_override: int = -2, individual_only: bool = false) -> bool:
	if players.is_empty() or player_id < 0:
		return false
	var target: Dictionary = _get_player_by_id(player_id)
	if target.is_empty() or bool(target.get("bankrupt", false)):
		return false
	_check_bankruptcy(target, true, creditor_override, individual_only)
	if _match_active:
		_sync_hud()
	return true

func _check_bankruptcy(player: Dictionary, force_bankrupt: bool = false, creditor_override: int = -2, individual_only: bool = false) -> void:
	if player.is_empty() or bool(player.get("bankrupt", false)):
		return
	var target_pid: int = int(player["id"])
	var is_active_turn_player: bool = (not players.is_empty() and int(players[current_player_index]["id"]) == target_pid)

	if not force_bankrupt and int(player["money"]) >= 0:
		if is_active_turn_player:
			_last_creditor_id = -1
		return

	# Regra Clássica + Liquidação Inteligente:
	# Se houver patrimônio liquidável que cubra a dívida, exige liquidação antes de falir.
	# Se o máximo liquidável não compensar a dívida (saldo + máximo < 0), decreta falência automática imediata!
	if not force_bankrupt and _has_liquidatable_assets(target_pid):
		var max_liq: int = _get_max_liquidatable_cash(target_pid)
		if (int(player["money"]) + max_liq) >= 0:
			if is_active_turn_player:
				_has_extra_roll = false
				doubles_count = 0
			_log_both("Atenção! %s está no vermelho (%d Pilas): liquide até %d Pilas em obras/hipotecas antes de falir." % [str(player["name"]), int(player["money"]), max_liq])
			return
		_log_both("Dívida de %s (%d Pilas) supera o patrimônio liquidável máximo (%d Pilas): falência automática decretada!" % [str(player["name"]), int(player["money"]), max_liq])

	var is_individual_team_bankruptcy: bool = is_team_mode() and individual_only and _has_alive_ally(target_pid)
	player["bankrupt"] = true
	if is_active_turn_player:
		_has_extra_roll = false
		doubles_count = 0
		if current_state != TurnState.GAME_OVER:
			current_state = TurnState.MANAGEMENT
	_log_both("Quebrou a banca! %s faliu e saiu da rodada." % str(player["name"]))
	_broadcast_toast_event("Falência!", "%s quebrou a banca e saiu da rodada." % str(player["name"]), "negative", true)

	var effective_creditor_id: int = creditor_override
	if effective_creditor_id == -2:
		var saved_debt_cid: int = int(player.get("debt_creditor_id", -1))
		effective_creditor_id = saved_debt_cid if saved_debt_cid >= 0 else _last_creditor_id
	var creditor: Dictionary = {}
	if effective_creditor_id >= 0 and effective_creditor_id != target_pid:
		var candidate: Dictionary = _get_player_by_id(effective_creditor_id)
		if not candidate.is_empty() and not bool(candidate.get("bankrupt", false)):
			creditor = candidate

	var props_to_process: Array[int] = []
	if is_team_mode() and not is_individual_team_bankruptcy:
		props_to_process = _get_actor_or_team_properties(target_pid)
	else:
		for p_v: Variant in player.get("properties", []):
			props_to_process.append(int(p_v))
	var held_cards: int = 0
	var loser_tid: int = get_player_team_id(target_pid)
	if is_team_mode() and not is_individual_team_bankruptcy:
		for member: Dictionary in players:
			if int(member.get("team_id", -1)) == loser_tid:
				member["bankrupt"] = true
				member["debt_creditor_id"] = -1
				(member["properties"] as Array).clear()
				held_cards += int(member.get("jail_free_cards", 0))
				member["jail_free_cards"] = 0
	else:
		player["debt_creditor_id"] = -1
		held_cards = int(player.get("jail_free_cards", 0))
		player["jail_free_cards"] = 0
	var transferred_count: int = 0
	for tid: int in props_to_process:
		var lvl: int = property_buildings.get(tid, 0)
		if lvl >= 5:
			bank_hotels_left += 1
		elif lvl > 0:
			bank_houses_left += lvl
		property_buildings.erase(tid)

		if not creditor.is_empty():
			property_owners[tid] = int(creditor["id"])
			var creditor_props: Array = creditor["properties"]
			if not (tid in creditor_props):
				creditor_props.append(tid)
			transferred_count += 1
		else:
			property_owners.erase(tid)
			mortgaged_tiles.erase(tid)
			mortgaged_properties_rounds.erase(tid)

	if not is_team_mode() or is_individual_team_bankruptcy:
		(player["properties"] as Array).clear()

	if held_cards > 0:
		if not creditor.is_empty():
			creditor["jail_free_cards"] = int(creditor.get("jail_free_cards", 0)) + held_cards
		else:
			for _c: int in range(held_cards):
				if not _held_jail_cards.is_empty():
					var ret_card: Dictionary = _held_jail_cards.pop_front()
					chance_cards.append(ret_card)

	# Remove parcerias envolvendo o falido ou sua equipe
	if not _rent_waiver_pacts.is_empty():
		var cleaned_pacts: Array[Dictionary] = []
		for pact: Dictionary in _rent_waiver_pacts:
			var pa: int = int(pact.get("a", -1))
			var pb: int = int(pact.get("b", -1))
			if is_individual_team_bankruptcy:
				if pa == target_pid or pb == target_pid:
					continue
			elif are_allied_players(pa, target_pid) or are_allied_players(pb, target_pid):
				continue
			cleaned_pacts.append(pact)
		_rent_waiver_pacts = cleaned_pacts

	if is_active_turn_player:
		_last_creditor_id = -1

	if not creditor.is_empty():
		if transferred_count > 0:
			_log_both("Credor %s recebeu %d escritura(s) de %s (hipotecas preservadas, construções devolvidas ao banco)." % [str(creditor["name"]), transferred_count, str(player["name"])])
			_evaluate_secret_missions()
	else:
		_log_both("As propriedades de %s foram devolvidas livres ao Banco." % str(player["name"]))

	_sync_board_visuals()

	var active_count: int = 0
	var winner_player: Dictionary = {}
	for p: Dictionary in players:
		if not bool(p.get("bankrupt", false)):
			active_count += 1
			winner_player = p

	var sides_left: int = _count_active_teams() if is_team_mode() else active_count
	if _is_puzzle_mode:
		_play_sfx("bankrupt")
		check_puzzle_conditions()
		return
	if sides_left > 1:
		_play_sfx("bankrupt")
		if is_team_mode():
			if is_individual_team_bankruptcy:
				_enter_spectator_mode(target_pid)
			else:
				for member: Dictionary in players:
					if int(member.get("team_id", -1)) == loser_tid:
						_enter_spectator_mode(int(member.get("id", -1)))
		else:
			_enter_spectator_mode(target_pid)
	if sides_left <= 1:
		_trigger_victory(winner_player)

func _trigger_victory(winner_player: Dictionary, custom_summary: String = "", victory_reason: String = "") -> void:
	current_state = TurnState.GAME_OVER
	if sound_manager != null:
		sound_manager.stop_ambient()
	_play_sfx("victory")
	_match_session_token += 1
	_bot_turn_token += 1
	_is_bot_thinking = false
	_is_animating = false
	if board_view != null:
		board_view.cancel_animations()
	var w_id: int = int(winner_player.get("id", 0)) if not winner_player.is_empty() else 0
	var w_team_name: String = str(winner_player.get("team_name", "")) if (not winner_player.is_empty() and is_team_mode()) else ""
	var w_team_hex: String = str(winner_player.get("team_color_hex", "")) if (not winner_player.is_empty() and is_team_mode()) else ""
	var last_winner: String = ("Equipe %s" % w_team_name) if w_team_name != "" else (str(winner_player.get("name", "Campeão")) if not winner_player.is_empty() else "-")
	if custom_summary != "":
		_last_tile_summary = custom_summary
	else:
		_last_tile_summary = "Vitória de %s! Dominou os pampas!" % last_winner
	_log_both(_last_tile_summary)
	_sync_active_player_highlight()
	if not winner_player.is_empty():
		var w_prop_ids: Array[int] = _get_actor_or_team_properties(w_id)
		var w_houses: int = 0
		var w_hotels: int = 0
		for tid_int: int in w_prop_ids:
			var b_lvl: int = property_buildings.get(tid_int, 0)
			if b_lvl >= 5:
				w_hotels += 1
			elif b_lvl > 0:
				w_houses += b_lvl
		var team_member_names: Array[String] = []
		if w_team_name != "":
			for tm: Dictionary in players:
				if are_allied_players(int(tm.get("id", -1)), w_id):
					var m_lbl: String = "%s [BOT]" % str(tm.get("name", "")) if bool(tm.get("is_bot", false)) else str(tm.get("name", ""))
					team_member_names.append(m_lbl)
		var w_color: Color = Color(w_team_hex) if w_team_hex != "" else (board_view.get_player_color(w_id) if board_view != null else Color("#E9C46A"))
		var shown_rounds: int = _round_limit if (_round_limit > 0 and current_round > _round_limit) else current_round
		if shown_rounds > _last_snapshot_round:
			_record_net_worth_snapshot(shown_rounds)
		var victory_info: Dictionary = {
			"name": str(winner_player.get("name", "Campeão")),
			"is_bot": bool(winner_player.get("is_bot", false)),
			"pawn_id": str(winner_player.get("pawn_id", "cuia")),
			"pawn_name": str(winner_player.get("pawn_name", "Cuia de Chimarrão")),
			"pawn_code": str(winner_player.get("pawn_code", "")),
			"team_id": get_player_team_id(w_id),
			"team_name": w_team_name,
			"team_color_hex": w_team_hex,
			"team_members": ", ".join(team_member_names),
			"color": w_color,
			"color_hex": "#" + w_color.to_html(false),
			"money": int(winner_player.get("money", 0)),
			"net_worth": _compute_player_net_worth(winner_player),
			"monopolies_count": _count_player_monopolies(w_id),
			"victory_reason": victory_reason,
			"properties_count": w_prop_ids.size(),
			"houses_count": w_houses,
			"hotels_count": w_hotels,
			"rounds_played": shown_rounds,
			"total_players": players.size(),
			"team_rankings": _build_team_rankings(),
			"match_awards": _build_match_awards(),
			"analytics": _build_match_analytics(shown_rounds)
		}
		_last_victory_info = victory_info.duplicate(true)
		if not _is_online_match():
			clear_local_autosave()
		_sync_hud()
		if hud != null:
			hud.show_victory_modal(victory_info)
		match_finished.emit(victory_info.duplicate(true))
		_award_victory_trophies_for_local(victory_info, w_id)
	else:
		if not _is_online_match():
			clear_local_autosave()
		_sync_hud()

func _is_local_human_player(player_id: int) -> bool:
	var p: Dictionary = _get_player_by_id(player_id)
	if p.is_empty() or bool(p.get("is_bot", false)):
		return false
	if _is_online_match():
		var local_peer: int = network.get_local_peer_id() if network != null else 1
		return int(p.get("peer_id", 1)) == local_peer
	return true

func _award_trophy_to_player(player_id: int, trophy_id: String) -> void:
	if player_id < 0 or trophy_id == "":
		return
	var p: Dictionary = _get_player_by_id(player_id)
	if p.is_empty() or bool(p.get("is_bot", false)):
		return
	if _is_local_human_player(player_id):
		unlock_trophy(trophy_id)
	elif _is_network_host():
		var peer_id: int = int(p.get("peer_id", 1))
		if peer_id > 1 and network != null:
			network.send_match_event_to_peer(peer_id, _active_net_session_id, "TROPHY_UNLOCK", { "trophy_id": trophy_id })

func _award_victory_trophies_for_local(victory_info: Dictionary, winner_id: int) -> void:
	var local_won: bool = false
	for pl_w: Dictionary in players:
		var pl_wid: int = int(pl_w.get("id", -1))
		if not _is_local_human_player(pl_wid):
			continue
		if are_allied_players(pl_wid, winner_id):
			local_won = true
			break
	if local_won:
		unlock_trophy("primeiro_galpao")
		if int(victory_info.get("net_worth", 0)) >= 10000:
			unlock_trophy("rei_da_soja")
		if is_team_mode():
			unlock_trophy("esquadrao_pampa")
		if _is_accelerated_rules_mode():
			unlock_trophy("campeao_inverno")
	elif _is_network_host():
		for pl_w: Dictionary in players:
			var pl_wid: int = int(pl_w.get("id", -1))
			if bool(pl_w.get("is_bot", false)) or not are_allied_players(pl_wid, winner_id):
				continue
			var peer_id: int = int(pl_w.get("peer_id", 1))
			if peer_id > 1 and network != null:
				network.send_match_event_to_peer(peer_id, _active_net_session_id, "TROPHY_UNLOCK", { "trophy_id": "primeiro_galpao" })
				if int(victory_info.get("net_worth", 0)) >= 10000:
					network.send_match_event_to_peer(peer_id, _active_net_session_id, "TROPHY_UNLOCK", { "trophy_id": "rei_da_soja" })
				if is_team_mode():
					network.send_match_event_to_peer(peer_id, _active_net_session_id, "TROPHY_UNLOCK", { "trophy_id": "esquadrao_pampa" })
				if _is_accelerated_rules_mode():
					network.send_match_event_to_peer(peer_id, _active_net_session_id, "TROPHY_UNLOCK", { "trophy_id": "campeao_inverno" })

func _count_player_monopolies(player_id: int) -> int:
	var groups_seen: Dictionary[String, bool] = {}
	for tile: Dictionary in tiles:
		var g_name: String = str(tile.get("group", ""))
		if g_name == "" or str(tile.get("type", "")) != "PROPERTY":
			continue
		if not groups_seen.has(g_name):
			groups_seen[g_name] = _has_monopoly(player_id, g_name)
	var count: int = 0
	for ok: bool in groups_seen.values():
		if ok:
			count += 1
	return count

func _compute_properties_liquidation_value(prop_ids: Array[int]) -> int:
	var total: int = 0
	for tid: int in prop_ids:
		if tid < 0 or tid >= tiles.size():
			continue
		var tile: Dictionary = tiles[tid]
		var price: int = int(tile.get("price", 0))
		if bool(mortgaged_tiles.get(tid, false)):
			total += floori(float(price) * 0.5)
		else:
			total += price
		var b_lvl: int = clampi(int(property_buildings.get(tid, 0)), 0, 5)
		if b_lvl > 0:
			total += b_lvl * floori(float(int(tile.get("house_cost", 50))) * 0.5)
	return total

func _compute_team_net_worth(team_id: int) -> int:
	if team_id < 0:
		return 0
	var has_alive: bool = false
	var team_props: Array[int] = []
	for p: Dictionary in players:
		if int(p.get("team_id", -1)) != team_id:
			continue
		if not bool(p.get("bankrupt", false)):
			has_alive = true
		for tid_v: Variant in (p.get("properties", []) as Array):
			var tid: int = int(tid_v)
			if not (tid in team_props):
				team_props.append(tid)
	if not has_alive:
		return 0
	return int(_team_wallets.get(team_id, 0)) + _compute_properties_liquidation_value(team_props)

func _compute_individual_net_worth(player: Dictionary) -> int:
	if player.is_empty() or bool(player.get("bankrupt", false)):
		return 0
	var pid: int = int(player.get("id", -1))
	var own_props: Array[int] = []
	for tid_v: Variant in (player.get("properties", []) as Array):
		own_props.append(int(tid_v))
	var tid: int = get_player_team_id(pid)
	if not is_team_mode() or tid < 0:
		return int(player.get("money", 0)) + _compute_properties_liquidation_value(own_props)
	var alive_cnt: int = 0
	for member: Dictionary in players:
		if int(member.get("team_id", -1)) == tid and not bool(member.get("bankrupt", false)):
			alive_cnt += 1
	var wallet_cash: int = int(_team_wallets.get(tid, int(player.get("money", 0))))
	var cash_share: int = floori(float(wallet_cash) / float(maxi(1, alive_cnt)))
	return cash_share + _compute_properties_liquidation_value(own_props)

func _compute_player_net_worth(player: Dictionary) -> int:
	if player.is_empty() or bool(player.get("bankrupt", false)):
		return 0
	var pid: int = int(player.get("id", -1))
	var tid: int = get_player_team_id(pid)
	if is_team_mode() and tid >= 0:
		return _compute_team_net_worth(tid)
	return _compute_individual_net_worth(player)

func _check_dynamic_victory_conditions() -> bool:
	if not _is_accelerated_rules_mode() or not _match_active or current_state == TurnState.GAME_OVER:
		return false

	for p: Dictionary in players:
		if bool(p.get("bankrupt", false)):
			continue
		var pid: int = int(p.get("id", -1))
		var actor_label: String = ("Equipe %s" % str(p.get("team_name", ""))) if is_team_mode() else str(p.get("name", "Campeão"))
		var mono_count: int = _count_player_monopolies(pid)
		if _monopoly_goal > 0 and mono_count >= _monopoly_goal:
			var m_summary: String = "%s atingiu %d monopólios e venceu na Estância Dinâmica!" % [actor_label, mono_count]
			_trigger_victory(p, m_summary, "%d Monopólios" % _monopoly_goal)
			return true
		var net_worth: int = _compute_player_net_worth(p)
		if _net_worth_goal > 0 and net_worth >= _net_worth_goal:
			var n_summary: String = "%s alcançou %d Pilas de patrimônio e dominou a Estância Dinâmica!" % [actor_label, net_worth]
			_trigger_victory(p, n_summary, "Meta de Patrimônio")
			return true

	if _round_limit > 0 and current_round > _round_limit:
		var best_p: Dictionary = {}
		var best_worth: int = -999999999
		var best_cash: int = -999999999
		for p: Dictionary in players:
			if bool(p.get("bankrupt", false)):
				continue
			var w: int = _compute_player_net_worth(p)
			var c: int = int(p.get("money", 0))
			if best_p.is_empty() or w > best_worth or (w == best_worth and c > best_cash):
				best_p = p
				best_worth = w
				best_cash = c
		if not best_p.is_empty():
			var b_label: String = ("Equipe %s" % str(best_p.get("team_name", ""))) if is_team_mode() else str(best_p.get("name", "Campeão"))
			var r_summary: String = "Fim das %d rodadas! %s venceu por patrimônio (%d Pilas)!" % [_round_limit, b_label, best_worth]
			_trigger_victory(best_p, r_summary, "Maior Patrimônio (%d Rodadas)" % _round_limit)
			return true

	return false

func buy_current_property() -> void:
	if not _can_buy_current_tile():
		return
	var player: Dictionary = players[current_player_index]
	var pos: int = int(player["position"])
	var tile: Dictionary = tiles[pos]
	var price: int = int(tile.get("price", 0))

	_adjust_player_money(player, -price)
	property_owners[pos] = int(player["id"])
	var owned_props: Array = player["properties"]
	owned_props.append(pos)
	_selected_property_tile = pos
	_last_tile_summary = "%s comprou %s por %d Pilas!" % [str(player["name"]), str(tile["name"]), price]
	_log_both(_last_tile_summary)
	var buy_group: String = str(tile.get("group", ""))
	if str(tile.get("type", "")) == "PROPERTY" and buy_group != "" and _has_monopoly(int(player["id"]), buy_group):
		_play_sfx("monopoly")
	else:
		_play_sfx("buy")
	property_purchased.emit(int(player["id"]), pos, price)
	if board_view != null:
		board_view.update_ownership(property_owners, mortgaged_tiles)
		_broadcast_tile_pulse(pos, board_view.get_player_color(int(player["id"])), "COMPRADO!")
	_finish_post_move_step(player)
	_evaluate_secret_missions()
	if _is_puzzle_mode:
		check_puzzle_conditions()
	if current_state != TurnState.GAME_OVER:
		_sync_hud()
	if hud != null:
		hud.flash_action_feedback("positive")
	_broadcast_toast_event("Nova Escritura!", "%s adquiriu %s por P$ %d." % [str(player["name"]), str(tile["name"]), price], "positive")

func send_to_jail(player: Dictionary) -> void:
	var jail_idx: int = int(board_config.get("jail_tile_index", 10))
	player["position"] = jail_idx
	player["in_jail"] = true
	player["jail_turns"] = 0
	doubles_count = 0
	_has_extra_roll = false
	_inc_match_stat(int(player.get("id", -1)), "jail_visits", 1)
	if board_view != null:
		board_view.update_token_positions(players)
		_broadcast_tile_pulse(jail_idx, Color("#FF595E"), "PRO XADREZ!")
	_broadcast_toast_event("Pro Xadrez!", "%s foi direto para o Xadrez." % str(player["name"]), "negative")
	_play_sfx("jail")
	current_state = TurnState.MANAGEMENT

func _advance_turn_after_bankruptcy(finished_player_id: int) -> void:
	if not _match_active or current_state == TurnState.GAME_OVER or players.is_empty():
		return
	doubles_count = 0
	_has_extra_roll = false
	_last_creditor_id = -1
	_selected_property_tile = -1
	_bot_turn_token += 1
	_is_bot_thinking = false
	_is_animating = false
	_bot_traded_this_turn = false
	_player_auctioned_this_turn = false
	_pending_rent_charge.clear()
	if not _pending_trade_offer.is_empty():
		_pending_trade_offer.clear()
		if hud != null:
			hud.hide_trade_confirm_modal()
		if _is_network_host():
			network.broadcast_match_event(_active_net_session_id, "TRADE_OFFER_CLOSED", {})

	_advance_round_if_complete(finished_player_id)
	if _check_dynamic_victory_conditions():
		return

	var total_p: int = players.size()
	for _step: int in range(total_p):
		current_player_index = (current_player_index + 1) % total_p
		var candidate: Dictionary = players[current_player_index]
		if not bool(candidate.get("bankrupt", false)):
			break

	var next_p: Dictionary = players[current_player_index]
	if int(next_p.get("money", 0)) < 0 and not bool(next_p.get("bankrupt", false)):
		_last_creditor_id = int(next_p.get("debt_creditor_id", -1))
		if not _has_liquidatable_assets(int(next_p["id"])):
			_check_bankruptcy(next_p, true, _last_creditor_id)
			if current_state == TurnState.GAME_OVER:
				return
			_advance_turn_after_bankruptcy(int(next_p["id"]))
			return
		current_state = TurnState.MANAGEMENT
		_last_tile_summary = "%s precisa quitar dívida antes de prosseguir!" % str(next_p["name"])
	else:
		current_state = TurnState.WAITING_ROLL
		_last_tile_summary = "Aguardando %s rolar os dados..." % str(next_p["name"])

	_log_both("Vez de %s, tchê!" % str(next_p["name"]))
	if not bool(next_p.get("is_bot", false)) and current_state == TurnState.WAITING_ROLL:
		_play_sfx("turn_notify")
	_sync_active_player_highlight()
	_sync_hud()
	if not _is_online_match() and _match_active and current_state != TurnState.GAME_OVER:
		save_local_autosave()
	if hud != null:
		hud.flash_action_feedback("turn")
	if _pending_periodic_auction:
		var can_open_periodic: bool = (
			not _is_network_client()
			and not _applying_remote_state
			and not _is_puzzle_mode
			and not _is_animating
			and not _is_auction_active()
			and _pending_trade_offer.is_empty()
			and current_state == TurnState.WAITING_ROLL
			and _auction_round_flag != current_round
			and int(next_p.get("money", 0)) >= 0
		)
		if can_open_periodic:
			_pending_periodic_auction = false
			if start_periodic_land_auction():
				return
		elif int(next_p.get("money", 0)) >= 0:
			_pending_periodic_auction = false
	call_deferred("_maybe_start_bot_turn")

func end_turn() -> void:
	if not _can_end_turn():
		var blocked_p: Dictionary = players[current_player_index] if not players.is_empty() else {}
		if not blocked_p.is_empty() and int(blocked_p.get("money", 0)) < 0 and _has_liquidatable_assets(int(blocked_p["id"])):
			_log_both("Liquide seus bens! Venda construções ou hipoteque escrituras antes de encerrar o turno.")
			_sync_hud()
		return

	var current_player: Dictionary = players[current_player_index]
	if current_state == TurnState.EVALUATING:
		var pos: int = int(current_player["position"])
		if pos >= 0 and pos < tiles.size():
			var e_tile_name: String = str(tiles[pos]["name"])
			_log_both("%s passou sem comprar %s." % [str(current_player["name"]), e_tile_name])
			if _is_auction_on_decline_active() and not property_owners.has(pos):
				var et_type: String = str(tiles[pos].get("type", ""))
				if et_type == "PROPERTY" or et_type == "COMPANY":
					current_state = TurnState.MANAGEMENT
					if start_periodic_land_auction(pos, "Leilão Imediato!", "%s recusou %s — lote aberto em leilão!" % [str(current_player["name"]), e_tile_name]):
						return

	if int(current_player["money"]) < 0 and not bool(current_player.get("bankrupt", false)):
		if _has_liquidatable_assets(int(current_player["id"])):
			_log_both("Liquide seus bens antes de declarar falência!")
			_sync_hud()
			return
		_check_bankruptcy(current_player, true)
		if current_state == TurnState.GAME_OVER:
			_bot_turn_token += 1
			_is_bot_thinking = false
			_sync_hud()
			return

	if _is_puzzle_mode and int(current_player.get("id", -1)) == _puzzle_human_player_id:
		_puzzle_turns_used += 1
		check_puzzle_conditions()
		if _puzzle_completed_emitted or current_state == TurnState.GAME_OVER:
			_bot_turn_token += 1
			_is_bot_thinking = false
			return

	_advance_turn_after_bankruptcy(int(current_player["id"]))

func _validate_trade_proposal(
	sender_id: int,
	target_id: int,
	offer_tile: int,
	request_tile: int,
	cash_delta: int
) -> Dictionary:
	return _validate_trade_proposal_multi(
		sender_id,
		target_id,
		TradeAndAuctionHelper.normalize_tile_list(null, offer_tile),
		TradeAndAuctionHelper.normalize_tile_list(null, request_tile),
		cash_delta
	)

func _validate_trade_proposal_multi(
	sender_id: int,
	target_id: int,
	offer_tiles: Array[int],
	request_tiles: Array[int],
	cash_delta: int,
	offer_passes: int = 0,
	request_passes: int = 0
) -> Dictionary:
	if not _match_active or _is_animating or _is_auction_active() or current_state == TurnState.GAME_OVER or current_state == TurnState.MOVING:
		return { "ok": false, "reason": "Negociação indisponível neste momento." }

	var sender: Dictionary = _get_player_by_id(sender_id)
	var target: Dictionary = _get_player_by_id(target_id)
	if sender.is_empty() or target.is_empty() or sender_id == target_id:
		return { "ok": false, "reason": "Troca negada: participante inválido." }
	if bool(sender.get("bankrupt", false)) or bool(target.get("bankrupt", false)):
		return { "ok": false, "reason": "Troca negada: participante falido." }
	if offer_passes < 0 or request_passes < 0:
		return { "ok": false, "reason": "Quantidade de Passes de Porteira inválida." }
	if (offer_passes > 0 or request_passes > 0) and not is_passe_porteira_enabled():
		return { "ok": false, "reason": "Passes de Porteira só existem no modo Estância Dinâmica." }
	if int(sender.get("passes_porteira", 0)) < offer_passes:
		return { "ok": false, "reason": "Você não possui %d Passe(s) de Porteira." % offer_passes }
	if int(target.get("passes_porteira", 0)) < request_passes:
		return { "ok": false, "reason": "%s não possui %d Passe(s) de Porteira." % [str(target["name"]), request_passes] }

	var norm_offer: Array[int] = TradeAndAuctionHelper.normalize_tile_list(offer_tiles)
	var norm_req: Array[int] = TradeAndAuctionHelper.normalize_tile_list(request_tiles)
	var is_allied: bool = is_team_mode() and are_allied_players(sender_id, target_id)

	var counterpart: Dictionary = TradeAndAuctionHelper.evaluate_multi_trade_counterpart(
		norm_offer,
		norm_req,
		cash_delta,
		is_allied,
		offer_passes,
		request_passes
	)
	if not bool(counterpart.get("valid", false)):
		return { "ok": false, "reason": str(counterpart.get("reason", "Troca negada: selecione escrituras válidas.")) }

	for offer_tile: int in norm_offer:
		if offer_tile >= tiles.size() or not _is_owned_by_player_or_team(offer_tile, sender_id):
			return { "ok": false, "reason": "Troca negada: você não é dono dessa escritura." }
		if is_allied and int(property_owners.get(offer_tile, -1)) == target_id:
			return { "ok": false, "reason": "Troca negada: essa escritura já pertence a esse parceiro de equipe." }
		if _group_has_buildings(offer_tile):
			return { "ok": false, "reason": "Troca negada: remova as construções do grupo antes de trocar." }

	for request_tile: int in norm_req:
		if request_tile >= tiles.size() or not _is_owned_by_player_or_team(request_tile, target_id):
			return { "ok": false, "reason": "Troca negada: o outro jogador não possui essa escritura." }
		if is_allied and int(property_owners.get(request_tile, -1)) == sender_id:
			return { "ok": false, "reason": "Troca negada: essa escritura já pertence a você." }
		if _group_has_buildings(request_tile):
			return { "ok": false, "reason": "Troca negada: propriedade em grupo com construção não pode ser trocada." }

	if not is_allied:
		if cash_delta > 0 and int(sender["money"]) < cash_delta:
			return { "ok": false, "reason": "Troca negada: saldo insuficiente para dar %d Pilas." % cash_delta }
		var abs_cash: int = absi(cash_delta)
		if cash_delta < 0 and int(target["money"]) < abs_cash:
			return { "ok": false, "reason": "Troca negada: %s não tem %d Pilas em caixa." % [str(target["name"]), abs_cash] }

	var effective_cash: int = 0 if is_allied else cash_delta
	var parity: Dictionary = TradeAndAuctionHelper.evaluate_trade_parity_multi(
		norm_offer,
		norm_req,
		effective_cash,
		tiles,
		mortgaged_tiles,
		is_allied,
		offer_passes,
		request_passes
	)
	if not is_allied and not bool(parity.get("is_acceptable", false)):
		return {
			"ok": false,
			"reason": "Negócio recusado: disparidade patrimonial excessiva na Balança Campeira.",
			"parity": parity
		}

	return { "ok": true, "reason": "", "parity": parity }

func execute_trade(target_id: int, offer_tile: int, request_tile: int, cash_delta: int, partnership: Variant = false, offer_passes: int = 0, request_passes: int = 0) -> bool:
	return propose_trade(target_id, offer_tile, request_tile, cash_delta, partnership, offer_passes, request_passes)

func execute_trade_multi(target_id: int, offer_tiles: Array[int], request_tiles: Array[int], cash_delta: int, partnership: Variant = false, offer_passes: int = 0, request_passes: int = 0) -> bool:
	return propose_trade_multi(target_id, offer_tiles, request_tiles, cash_delta, partnership, offer_passes, request_passes)

func propose_trade(target_id: int, offer_tile: int, request_tile: int, cash_delta: int, partnership: Variant = false, offer_passes: int = 0, request_passes: int = 0) -> bool:
	return propose_trade_multi(
		target_id,
		TradeAndAuctionHelper.normalize_tile_list(null, offer_tile),
		TradeAndAuctionHelper.normalize_tile_list(null, request_tile),
		cash_delta,
		partnership,
		offer_passes,
		request_passes
	)

func propose_trade_multi(target_id: int, offer_tiles: Array[int], request_tiles: Array[int], cash_delta: int, partnership: Variant = false, offer_passes: int = 0, request_passes: int = 0) -> bool:
	if not _match_active or players.is_empty():
		return false
	if not _pending_trade_offer.is_empty():
		_log_both("Já existe uma proposta de troca aguardando confirmação.")
		return false
	var norm_offer: Array[int] = TradeAndAuctionHelper.normalize_tile_list(offer_tiles)
	var norm_req: Array[int] = TradeAndAuctionHelper.normalize_tile_list(request_tiles)
	var safe_waiver: int = _normalize_waiver_rounds(partnership)
	var sender: Dictionary = players[current_player_index]
	var sender_id: int = int(sender["id"])
	var check: Dictionary = _validate_trade_proposal_multi(sender_id, target_id, norm_offer, norm_req, cash_delta, offer_passes, request_passes)
	if not bool(check.get("ok", false)):
		_log_both(str(check.get("reason", "Troca inválida.")))
		return false

	var is_allied: bool = is_team_mode() and are_allied_players(sender_id, target_id)
	var effective_cash: int = 0 if is_allied else cash_delta
	var raw_parity: Variant = check.get("parity", {})
	var parity: Dictionary = (raw_parity as Dictionary).duplicate(true) if raw_parity is Dictionary else {}

	var target: Dictionary = _get_player_by_id(target_id)
	if bool(target.get("is_bot", false)):
		var accepted_by_bot: bool = bot_ai.evaluate_bot_multi_trade_offer(
			target,
			sender,
			norm_offer,
			norm_req,
			effective_cash,
			_build_bot_board_state(),
			current_round,
			is_market_push_round(),
			safe_waiver,
			offer_passes,
			request_passes
		)
		if accepted_by_bot:
			_commit_trade_agreement_multi(sender_id, target_id, norm_offer, norm_req, effective_cash, safe_waiver, offer_passes, request_passes)
			return true
		_log_both("%s [BOT] recusou a proposta de troca." % str(target["name"]))
		_broadcast_toast_event("Proposta Recusada", "%s [BOT] não aceitou os termos da negociação." % str(target["name"]), "warning")
		return false

	var offer_id: int = _next_trade_offer_id
	_next_trade_offer_id += 1
	var offer_names: Array[String] = []
	var offer_mort_map: Dictionary = {}
	for otid: int in norm_offer:
		if otid >= 0 and otid < tiles.size():
			offer_names.append(str(tiles[otid]["name"]))
			offer_mort_map[otid] = bool(mortgaged_tiles.get(otid, false))
	var req_names: Array[String] = []
	var req_mort_map: Dictionary = {}
	for rtid: int in norm_req:
		if rtid >= 0 and rtid < tiles.size():
			req_names.append(str(tiles[rtid]["name"]))
			req_mort_map[rtid] = bool(mortgaged_tiles.get(rtid, false))
	var formatted_sides: Dictionary = TradeAndAuctionHelper.format_trade_sides_multi(offer_names, req_names, effective_cash, offer_passes, request_passes)
	var first_off: int = norm_offer[0] if not norm_offer.is_empty() else -1
	var first_req: int = norm_req[0] if not norm_req.is_empty() else -1

	_pending_trade_offer = {
		"offer_id": offer_id,
		"sender_id": sender_id,
		"target_id": target_id,
		"sender_name": str(sender["name"]),
		"target_name": str(target["name"]),
		"target_peer_id": int(target.get("peer_id", 1)),
		"offer_tile": first_off,
		"request_tile": first_req,
		"offer_tiles": norm_offer.duplicate(),
		"request_tiles": norm_req.duplicate(),
		"cash_delta": effective_cash,
		"rent_waiver_rounds": 0 if is_allied else safe_waiver,
		"offer_passes": offer_passes,
		"request_passes": request_passes,
		"offer_mortgaged": bool(mortgaged_tiles.get(first_off, false)) if first_off >= 0 else false,
		"request_mortgaged": bool(mortgaged_tiles.get(first_req, false)) if first_req >= 0 else false,
		"offer_mortgaged_map": offer_mort_map,
		"request_mortgaged_map": req_mort_map,
		"gives_text": str(formatted_sides.get("sender_text", "Nada")),
		"receives_text": str(formatted_sides.get("target_text", "Nada")),
		"parity": parity
	}

	_log_both("%s enviou proposta de troca para %s (aguardando aceite)." % [str(sender["name"]), str(target["name"])])

	var target_peer: int = int(target.get("peer_id", 1))
	if _is_network_host() and target_peer > 1:
		network.send_match_event_to_peer(target_peer, _active_net_session_id, "TRADE_OFFER", _pending_trade_offer.duplicate(true))
		_broadcast_toast_event("Proposta Enviada!", "Aguardando %s aceitar ou recusar a troca." % str(target["name"]), "turn")
	elif hud != null:
		hud.hide_trade_modal()
		hud.show_trade_confirm_modal(_pending_trade_offer.duplicate(true))
	return true

func respond_to_trade_offer(offer_id: int, accepted: bool) -> void:
	if _pending_trade_offer.is_empty():
		return
	if int(_pending_trade_offer.get("offer_id", -1)) != offer_id:
		return

	var offer: Dictionary = _pending_trade_offer.duplicate(true)
	_pending_trade_offer.clear()
	if hud != null:
		hud.hide_trade_confirm_modal()
	if _is_network_host():
		network.broadcast_match_event(_active_net_session_id, "TRADE_OFFER_CLOSED", {})

	var sender_id: int = int(offer.get("sender_id", -1))
	var target_id: int = int(offer.get("target_id", -1))
	var target_name: String = str(offer.get("target_name", "Estanceiro"))

	if not accepted:
		_log_both("%s recusou a proposta de troca." % target_name)
		_broadcast_toast_event("Proposta Recusada", "%s recusou a negociação." % target_name, "warning")
		return

	var offer_tiles: Array[int] = TradeAndAuctionHelper.normalize_tile_list(offer.get("offer_tiles", null), int(offer.get("offer_tile", -1)))
	var req_tiles: Array[int] = TradeAndAuctionHelper.normalize_tile_list(offer.get("request_tiles", null), int(offer.get("request_tile", -1)))
	var cash_delta: int = int(offer.get("cash_delta", 0))
	var offer_waiver: int = int(offer.get("rent_waiver_rounds", 0))
	var offer_passes: int = int(offer.get("offer_passes", 0))
	var request_passes: int = int(offer.get("request_passes", 0))
	var off_mort_map: Dictionary = offer.get("offer_mortgaged_map", {}) as Dictionary if offer.get("offer_mortgaged_map", null) is Dictionary else {}
	var req_mort_map: Dictionary = offer.get("request_mortgaged_map", {}) as Dictionary if offer.get("request_mortgaged_map", null) is Dictionary else {}
	for otid: int in offer_tiles:
		var prev_mort: bool = bool(off_mort_map.get(otid, offer.get("offer_mortgaged", false)))
		if bool(mortgaged_tiles.get(otid, false)) != prev_mort:
			_log_both("Troca cancelada: estado de hipoteca de %s foi alterado durante a negociação." % str(tiles[otid].get("name", "Lote")))
			_sync_hud()
			return
	for rtid: int in req_tiles:
		var prev_req_mort: bool = bool(req_mort_map.get(rtid, offer.get("request_mortgaged", false)))
		if bool(mortgaged_tiles.get(rtid, false)) != prev_req_mort:
			_log_both("Troca cancelada: estado de hipoteca de %s foi alterado durante a negociação." % str(tiles[rtid].get("name", "Lote")))
			_sync_hud()
			return
	var check: Dictionary = _validate_trade_proposal_multi(sender_id, target_id, offer_tiles, req_tiles, cash_delta, offer_passes, request_passes)
	if not bool(check.get("ok", false)):
		_log_both(str(check.get("reason", "Proposta expirou ou ficou inválida.")))
		return

	_commit_trade_agreement_multi(sender_id, target_id, offer_tiles, req_tiles, cash_delta, offer_waiver, offer_passes, request_passes)

func _resolve_pending_trade_for_new_bot(new_bot_pid: int) -> void:
	if _pending_trade_offer.is_empty():
		return
	var target_id: int = int(_pending_trade_offer.get("target_id", -1))
	var sender_id: int = int(_pending_trade_offer.get("sender_id", -1))
	if target_id != new_bot_pid and sender_id != new_bot_pid:
		return
	var offer: Dictionary = _pending_trade_offer.duplicate(true)
	_pending_trade_offer.clear()
	if hud != null:
		hud.hide_trade_confirm_modal()
	if _is_network_host():
		network.broadcast_match_event(_active_net_session_id, "TRADE_OFFER_CLOSED", {})
	if target_id == new_bot_pid:
		var target_bot: Dictionary = _get_player_by_id(target_id)
		var sender_p: Dictionary = _get_player_by_id(sender_id)
		if not target_bot.is_empty() and not sender_p.is_empty() and bool(target_bot.get("is_bot", false)):
			var off_tiles: Array[int] = TradeAndAuctionHelper.normalize_tile_list(offer.get("offer_tiles", null), int(offer.get("offer_tile", -1)))
			var req_tiles: Array[int] = TradeAndAuctionHelper.normalize_tile_list(offer.get("request_tiles", null), int(offer.get("request_tile", -1)))
			var c_delta: int = int(offer.get("cash_delta", 0))
			var w_rounds: int = int(offer.get("rent_waiver_rounds", 0))
			var off_passes: int = int(offer.get("offer_passes", 0))
			var req_passes: int = int(offer.get("request_passes", 0))
			var accepted: bool = bot_ai.evaluate_bot_multi_trade_offer(
				target_bot,
				sender_p,
				off_tiles,
				req_tiles,
				c_delta,
				_build_bot_board_state(),
				current_round,
				is_market_push_round(),
				w_rounds,
				off_passes,
				req_passes
			)
			if accepted:
				var check: Dictionary = _validate_trade_proposal_multi(sender_id, target_id, off_tiles, req_tiles, c_delta, off_passes, req_passes)
				if bool(check.get("ok", false)):
					_commit_trade_agreement_multi(sender_id, target_id, off_tiles, req_tiles, c_delta, w_rounds, off_passes, req_passes)
					return
	_log_both("Proposta de troca encerrada após alteração de jogador na mesa.")

func _commit_trade_agreement(
	sender_id: int,
	target_id: int,
	offer_tile: int,
	request_tile: int,
	cash_delta: int,
	rent_waiver_rounds: Variant = 0,
	offer_passes: int = 0,
	request_passes: int = 0
) -> void:
	_commit_trade_agreement_multi(
		sender_id,
		target_id,
		TradeAndAuctionHelper.normalize_tile_list(null, offer_tile),
		TradeAndAuctionHelper.normalize_tile_list(null, request_tile),
		cash_delta,
		rent_waiver_rounds,
		offer_passes,
		request_passes
	)

func _commit_trade_agreement_multi(
	sender_id: int,
	target_id: int,
	offer_tiles: Array[int],
	request_tiles: Array[int],
	cash_delta: int,
	rent_waiver_rounds: Variant = 0,
	offer_passes: int = 0,
	request_passes: int = 0
) -> void:
	var sender: Dictionary = _get_player_by_id(sender_id)
	var target: Dictionary = _get_player_by_id(target_id)
	if sender.is_empty() or target.is_empty():
		return

	var norm_offer: Array[int] = TradeAndAuctionHelper.normalize_tile_list(offer_tiles)
	var norm_req: Array[int] = TradeAndAuctionHelper.normalize_tile_list(request_tiles)
	var is_allied: bool = is_team_mode() and are_allied_players(sender_id, target_id)
	var effective_cash: int = 0 if is_allied else cash_delta
	var abs_cash: int = absi(effective_cash)
	if effective_cash > 0:
		_adjust_player_money(sender, -effective_cash)
		_adjust_player_money(target, effective_cash)
	elif effective_cash < 0:
		_adjust_player_money(target, -abs_cash)
		_adjust_player_money(sender, abs_cash)

	var safe_off_p: int = maxi(0, offer_passes) if is_passe_porteira_enabled() else 0
	var safe_req_p: int = maxi(0, request_passes) if is_passe_porteira_enabled() else 0
	if safe_off_p > 0 or safe_req_p > 0:
		sender["passes_porteira"] = maxi(0, int(sender.get("passes_porteira", 0)) - safe_off_p + safe_req_p)
		target["passes_porteira"] = maxi(0, int(target.get("passes_porteira", 0)) - safe_req_p + safe_off_p)

	if int(sender["money"]) >= 0 and not players.is_empty() and int(players[current_player_index]["id"]) == sender_id:
		_last_creditor_id = -1

	var sender_props: Array = sender["properties"]
	var target_props: Array = target["properties"]
	for offer_tile: int in norm_offer:
		var old_off_owner: Dictionary = _get_player_by_id(property_owners.get(offer_tile, sender_id))
		if not old_off_owner.is_empty():
			(old_off_owner["properties"] as Array).erase(offer_tile)
		sender_props.erase(offer_tile)
		if not (offer_tile in target_props):
			target_props.append(offer_tile)
		property_owners[offer_tile] = target_id

	for request_tile: int in norm_req:
		var old_req_owner: Dictionary = _get_player_by_id(property_owners.get(request_tile, target_id))
		if not old_req_owner.is_empty():
			(old_req_owner["properties"] as Array).erase(request_tile)
		target_props.erase(request_tile)
		if not (request_tile in sender_props):
			sender_props.append(request_tile)
		property_owners[request_tile] = sender_id

	var sender_gives: Array[String] = []
	var target_gives: Array[String] = []
	for otid: int in norm_offer:
		sender_gives.append(str(tiles[otid]["name"]))
	if safe_off_p > 0:
		sender_gives.append("🎫 %d Passe(s) de Porteira" % safe_off_p)
	if effective_cash > 0:
		sender_gives.append("P$ %d" % effective_cash)
	for rtid: int in norm_req:
		target_gives.append(str(tiles[rtid]["name"]))
	if safe_req_p > 0:
		target_gives.append("🎫 %d Passe(s) de Porteira" % safe_req_p)
	if effective_cash < 0:
		target_gives.append("P$ %d" % abs_cash)

	var sender_label: String = "%s [BOT]" % str(sender["name"]) if bool(sender.get("is_bot", false)) else str(sender["name"])
	var target_label: String = "%s [BOT]" % str(target["name"]) if bool(target.get("is_bot", false)) else str(target["name"])
	var s_part: String = " + ".join(sender_gives) if not sender_gives.is_empty() else "acordo"
	var t_part: String = " + ".join(target_gives) if not target_gives.is_empty() else "acordo"

	var completed_mono: bool = false
	if not is_allied:
		for request_tile: int in norm_req:
			var req_g: String = str(tiles[request_tile].get("group", ""))
			if req_g != "" and _has_monopoly(sender_id, req_g):
				completed_mono = true
				break
		if not completed_mono:
			for offer_tile: int in norm_offer:
				var off_g: String = str(tiles[offer_tile].get("group", ""))
				if off_g != "" and _has_monopoly(target_id, off_g):
					completed_mono = true
					break

	if board_view != null:
		board_view.update_ownership(property_owners, mortgaged_tiles)
		var pulse_lbl: String = "GALPÃO!" if is_allied else "TROCA!"
		for offer_tile: int in norm_offer:
			_broadcast_tile_pulse(offer_tile, board_view.get_player_color(target_id), pulse_lbl)
		for request_tile: int in norm_req:
			_broadcast_tile_pulse(request_tile, board_view.get_player_color(sender_id), "MONOPÓLIO!" if completed_mono else pulse_lbl)
	_inc_match_stat(sender_id, "trades_completed", 1)
	_inc_match_stat(target_id, "trades_completed", 1)

	var safe_waiver: int = 0 if is_allied else _normalize_waiver_rounds(rent_waiver_rounds)
	if safe_waiver > 0:
		_register_rent_waiver_pact(sender_id, target_id, safe_waiver)
		_award_trophy_to_player(sender_id, "pacto_honra")
		_award_trophy_to_player(target_id, "pacto_honra")
		if is_passe_porteira_enabled():
			sender["passes_porteira"] = int(sender.get("passes_porteira", 0)) + 2
			target["passes_porteira"] = int(target.get("passes_porteira", 0)) + 2
			_log_both("🤝 Parceria Campeira firmada: cada estanceiro recebeu 2 Passes de Porteira!")
	_evaluate_secret_missions()

	var trade_msg: String = ""
	if is_allied:
		if not norm_offer.is_empty() and norm_req.is_empty():
			trade_msg = "Parceria de Galpão: %s repassou %s para %s." % [sender_label, s_part, target_label]
		elif not norm_req.is_empty() and norm_offer.is_empty():
			trade_msg = "Parceria de Galpão: %s recebeu %s de %s." % [sender_label, t_part, target_label]
		else:
			trade_msg = "Parceria de Galpão: %s e %s reorganizaram escrituras (%s ⇄ %s)." % [sender_label, target_label, s_part, t_part]
	else:
		var mono_suffix: String = " ★ Monopólio completo!" if completed_mono else ""
		var pact_suffix: String = " 🤝 Parceria sem aluguel (%d rod.)!" % safe_waiver if safe_waiver > 0 else ""
		trade_msg = "Negócio fechado: %s entregou %s para %s por %s.%s%s" % [sender_label, s_part, target_label, t_part, mono_suffix, pact_suffix]
	_log_both(trade_msg)
	_play_sfx("monopoly" if completed_mono else "trade")
	_last_tile_summary = trade_msg
	trade_multi_executed.emit(sender_id, target_id, norm_offer.duplicate(), norm_req.duplicate(), effective_cash, safe_waiver > 0, safe_off_p, safe_req_p)
	_sync_hud()
	if hud != null:
		hud.flash_action_feedback("positive")
	if is_allied:
		_broadcast_toast_event("Parceria de Galpão!", "%s ⇄ %s" % [sender_label, target_label], "positive")
	else:
		_broadcast_toast_event("Negócio Fechado!", "%s ⇄ %s (%s ↔ %s)" % [sender_label, target_label, s_part, t_part], "positive")

# --- Sistema de Leilão Periódico de Terrenos (regra de partida: 0, 3, 4 ou 5 rodadas) ---

func _pick_periodic_auction_tile() -> int:
	var unowned_all: Array[int] = []
	var owned_groups: Dictionary[String, bool] = {}
	for i: int in range(tiles.size()):
		var t: Dictionary = tiles[i]
		var t_type: String = str(t.get("type", ""))
		if property_owners.has(i):
			var grp: String = str(t.get("group", ""))
			if grp != "":
				owned_groups[grp] = true
		elif t_type == "PROPERTY" or t_type == "COMPANY":
			unowned_all.append(i)
	if unowned_all.is_empty():
		return -1

	var virgin_group_props: Array[int] = []
	for tid: int in unowned_all:
		var t_v: Dictionary = tiles[tid]
		if str(t_v.get("type", "")) == "PROPERTY":
			var grp_v: String = str(t_v.get("group", ""))
			if grp_v != "" and not owned_groups.has(grp_v):
				virgin_group_props.append(tid)

	var pool: Array[int] = virgin_group_props if not virgin_group_props.is_empty() else unowned_all
	if pool.size() > 1 and _last_periodic_auction_tile in pool:
		var filtered: Array[int] = []
		for tid: int in pool:
			if tid != _last_periodic_auction_tile:
				filtered.append(tid)
		if not filtered.is_empty():
			pool = filtered
	if _is_puzzle_mode:
		return pool[0]
	return pool[randi_range(0, pool.size() - 1)]

func _can_auction_owned_tile(player_id: int, tile_idx: int) -> bool:
	if not _match_active or _is_animating or _is_auction_active() or not _pending_trade_offer.is_empty() or _player_auctioned_this_turn or current_state == TurnState.GAME_OVER or current_state == TurnState.MOVING:
		return false
	if tile_idx < 0 or tile_idx >= tiles.size():
		return false
	if not _is_owned_by_player_or_team(tile_idx, player_id):
		return false
	var t_type: String = str(tiles[tile_idx].get("type", ""))
	if t_type != "PROPERTY" and t_type != "COMPANY":
		return false
	if mortgaged_tiles.get(tile_idx, false) or _group_has_buildings(tile_idx):
		return false
	return _count_active_players() >= 2

func start_owned_property_auction(tile_idx: int) -> bool:
	if not _match_active or _is_network_client() or _is_auction_active() or players.is_empty():
		return false
	if current_player_index < 0 or current_player_index >= players.size():
		return false
	var seller: Dictionary = players[current_player_index]
	var seller_id: int = int(seller.get("id", -1))
	if not _can_auction_owned_tile(seller_id, tile_idx):
		return false

	var tile: Dictionary = tiles[tile_idx]
	var t_type: String = str(tile.get("type", ""))
	var base_price: int = int(tile.get("price", 100))
	var min_bid: int = maxi(1, floori(float(base_price) * 0.5))
	var eligible: Array[int] = []
	var total_p: int = players.size()
	for offset: int in range(total_p):
		var p: Dictionary = players[(current_player_index + offset) % total_p]
		var pid: int = int(p.get("id", -1))
		if not are_allied_players(pid, seller_id) and not bool(p.get("bankrupt", false)) and int(p.get("money", 0)) >= min_bid:
			eligible.append(pid)
	if eligible.is_empty():
		_log_both("Nenhum adversário possui saldo mínimo (%d Pilas) para abrir leilão de %s." % [min_bid, str(tile.get("name", "Lote"))])
		return false

	var color_hex: String = str(tile.get("color", "#2D5248"))
	if color_hex == "":
		color_hex = "#2D5248"

	_player_auctioned_this_turn = true
	_auction_bot_token += 1
	_auction_state = {
		"active": true,
		"tile_index": tile_idx,
		"tile_name": str(tile.get("name", "Terreno")),
		"tile_type": t_type,
		"group_name": str(tile.get("group", "")),
		"color_hex": color_hex,
		"tile_price": base_price,
		"min_bid": min_bid,
		"current_bid": 0,
		"highest_bidder_id": -1,
		"highest_bidder_name": "",
		"seller_id": seller_id,
		"seller_name": str(seller.get("name", "Estanceiro")),
		"eligible_ids": eligible,
		"passed_ids": [],
		"turn_bidder_index": 0,
		"property_id": tile_idx,
		"time_remaining_seconds": AUCTION_CLOCK_SECONDS,
		"is_allied_winning": false
	}

	_log_both("=== LEILÃO PARTICULAR: %s ofertou %s (lance inicial %d Pilas)! ===" % [str(seller.get("name", "Estanceiro")), str(tile["name"]), min_bid])
	_broadcast_toast_event("Leilão de Terreno!", "%s colocou %s à venda a partir de P$ %d." % [str(seller.get("name", "Estanceiro")), str(tile["name"]), min_bid], "turn")
	if hud != null:
		hud.hide_deed_modal()
	_sync_auction_ui_and_network()
	_maybe_step_auction_bot()
	return true

func start_periodic_land_auction(forced_tile_idx: int = -1, custom_title: String = "", custom_detail: String = "") -> bool:
	if not _match_active or _is_network_client() or _is_auction_active() or current_state == TurnState.GAME_OVER:
		return false
	var tile_idx: int = forced_tile_idx if forced_tile_idx >= 0 else _pick_periodic_auction_tile()
	if tile_idx < 0 or tile_idx >= tiles.size() or property_owners.has(tile_idx):
		return false
	var tile: Dictionary = tiles[tile_idx]
	var t_type: String = str(tile.get("type", ""))
	if t_type != "PROPERTY" and t_type != "COMPANY":
		return false

	var base_price: int = int(tile.get("price", 100))
	var min_bid: int = maxi(1, floori(float(base_price) * 0.5))
	var eligible: Array[int] = []
	var total_p: int = players.size()
	var start_idx: int = clampi(current_player_index, 0, maxi(0, total_p - 1))
	for offset: int in range(total_p):
		var p: Dictionary = players[(start_idx + offset) % total_p]
		if not bool(p.get("bankrupt", false)) and int(p.get("money", 0)) >= min_bid:
			eligible.append(int(p["id"]))
	var has_rivals: bool = false
	for ea_i: int in range(eligible.size()):
		for eb_i: int in range(ea_i + 1, eligible.size()):
			if not are_allied_players(eligible[ea_i], eligible[eb_i]):
				has_rivals = true
				break
		if has_rivals:
			break
	if eligible.size() < 2 or not has_rivals:
		return false

	var color_hex: String = str(tile.get("color", "#2D5248"))
	if color_hex == "":
		color_hex = "#2D5248"

	_auction_bot_token += 1
	_auction_state = {
		"active": true,
		"tile_index": tile_idx,
		"tile_name": str(tile.get("name", "Terreno")),
		"tile_type": t_type,
		"group_name": str(tile.get("group", "")),
		"color_hex": color_hex,
		"tile_price": base_price,
		"min_bid": min_bid,
		"current_bid": 0,
		"highest_bidder_id": -1,
		"highest_bidder_name": "",
		"eligible_ids": eligible,
		"passed_ids": [],
		"turn_bidder_index": 0,
		"property_id": tile_idx,
		"time_remaining_seconds": AUCTION_CLOCK_SECONDS,
		"is_allied_winning": false
	}

	if custom_title != "":
		_log_both("=== %s %s (Preço base P$ %d • Lance inicial P$ %d)! ===" % [custom_title, str(tile["name"]), base_price, min_bid])
		_broadcast_toast_event(custom_title, custom_detail if custom_detail != "" else "%s em disputa a partir de P$ %d!" % [str(tile["name"]), min_bid], "chance")
	else:
		_auction_round_flag = current_round
		_log_both("=== LEILÃO DA RODADA %d: %s (Preço base P$ %d • Lance inicial P$ %d)! ===" % [current_round, str(tile["name"]), base_price, min_bid])
		_broadcast_toast_event("Leilão Aberto!", "%s em disputa a partir de P$ %d!" % [str(tile["name"]), min_bid], "turn")
	_last_periodic_auction_tile = tile_idx
	_sync_auction_ui_and_network()
	_maybe_step_auction_bot()
	return true

func _remove_from_active_auction(player_id: int) -> void:
	if not _is_auction_active():
		return
	var elig: Array = _auction_state.get("eligible_ids", [])
	var passed: Array = _auction_state.get("passed_ids", [])
	elig.erase(player_id)
	if not (player_id in passed):
		passed.append(player_id)
	_auction_state["eligible_ids"] = elig
	_auction_state["passed_ids"] = passed
	_advance_auction_turn(-1)

func _get_auction_current_bidder_id() -> int:
	if not _is_auction_active():
		return -1
	var elig: Array = _auction_state.get("eligible_ids", [])
	if elig.is_empty():
		return -1
	var idx: int = clampi(int(_auction_state.get("turn_bidder_index", 0)), 0, elig.size() - 1)
	return int(elig[idx])

func _get_auction_min_next_bid() -> int:
	var cur: int = int(_auction_state.get("current_bid", 0))
	var min_open: int = int(_auction_state.get("min_bid", 20))
	return min_open if cur <= 0 else (cur + 10)

func _is_auction_bidder_eligible(bidder_id: int) -> bool:
	if bidder_id < 0:
		return false
	for pid_var: Variant in (_auction_state.get("eligible_ids", []) as Array):
		if int(pid_var) == bidder_id:
			return true
	return false

func _auction_side_is_winning(bidder_id: int) -> bool:
	var high_id: int = int(_auction_state.get("highest_bidder_id", -1))
	if high_id < 0 or bidder_id < 0:
		return false
	return bidder_id == high_id or are_allied_players(bidder_id, high_id)

func _restart_auction_clock() -> void:
	_auction_state["time_remaining_seconds"] = AUCTION_CLOCK_SECONDS
	_auction_clock_emit_accum = 0.0

func submit_auction_bid(bidder_id: int, bid_amount: int) -> void:
	if not _is_auction_active() or not _is_auction_bidder_eligible(bidder_id):
		return
	var bidder: Dictionary = _get_player_by_id(bidder_id)
	if bidder.is_empty() or bool(bidder.get("bankrupt", false)):
		pass_auction_turn(bidder_id)
		return
	if _auction_side_is_winning(bidder_id):
		# Proteção de Equipe: quem lidera (ou seu aliado) não cobre o próprio lance.
		return

	var min_next: int = _get_auction_min_next_bid()
	var bidder_money: int = int(bidder.get("money", 0))
	if bid_amount < min_next or bid_amount > bidder_money:
		_log_both("Lance inválido de %s (%d Pilas)." % [str(bidder["name"]), bid_amount])
		return

	_auction_state["current_bid"] = bid_amount
	_auction_state["highest_bidder_id"] = bidder_id
	_auction_state["highest_bidder_name"] = "%s [BOT]" % str(bidder["name"]) if bool(bidder.get("is_bot", false)) else str(bidder["name"])

	# Anti-snipe: cada lance válido reinicia o relógio e invalida decisões de bot pendentes.
	_restart_auction_clock()
	_auction_bot_token += 1
	_log_both("Leilão: %s cobriu para %d Pilas!" % [str(_auction_state["highest_bidder_name"]), bid_amount])
	_play_sfx("auction_bid")
	_advance_auction_turn(bidder_id)

func pass_auction_turn(bidder_id: int) -> void:
	if not _is_auction_active() or not _is_auction_bidder_eligible(bidder_id):
		return
	if _auction_side_is_winning(bidder_id):
		# Proteção de Equipe: quem lidera (ou seu aliado) não passa nem abandona a disputa.
		return

	var bidder: Dictionary = _get_player_by_id(bidder_id)
	var b_name: String = str(bidder.get("name", "Estanceiro"))
	if bool(bidder.get("is_bot", false)):
		b_name += " [BOT]"
	var elig: Array = _auction_state.get("eligible_ids", [])
	var passed: Array = _auction_state.get("passed_ids", [])
	if not (bidder_id in passed):
		passed.append(bidder_id)
	elig.erase(bidder_id)
	_auction_state["eligible_ids"] = elig
	_auction_state["passed_ids"] = passed

	_log_both("Leilão: %s desistiu da disputa." % b_name)
	_advance_auction_turn(-1)

func _advance_auction_turn(just_bidder_id: int) -> void:
	if not _is_auction_active():
		return
	var elig: Array = _auction_state.get("eligible_ids", [])
	var winner_id: int = int(_auction_state.get("highest_bidder_id", -1))
	var next_min: int = _get_auction_min_next_bid()

	# Remover automaticamente quem não possui saldo para o próximo lance (exceto quem já detém o maior lance ou aliado)
	var filtered: Array[int] = []
	var has_opposing_contender: bool = false
	for pid_var: Variant in elig:
		var pid: int = int(pid_var)
		var p: Dictionary = _get_player_by_id(pid)
		if p.is_empty() or bool(p.get("bankrupt", false)):
			continue
		if pid == winner_id or int(p.get("money", 0)) >= next_min:
			filtered.append(pid)
			if winner_id >= 0 and not are_allied_players(pid, winner_id):
				has_opposing_contender = true
	_auction_state["eligible_ids"] = filtered

	if filtered.is_empty() or (winner_id >= 0 and not has_opposing_contender):
		_finalize_auction()
		return

	var next_idx: int = 0
	if just_bidder_id >= 0:
		var pos_in_f: int = filtered.find(just_bidder_id)
		next_idx = (pos_in_f + 1) % filtered.size() if pos_in_f >= 0 else 0
	else:
		next_idx = clampi(int(_auction_state.get("turn_bidder_index", 0)), 0, filtered.size() - 1)
		if int(filtered[next_idx]) == winner_id and filtered.size() > 1:
			next_idx = (next_idx + 1) % filtered.size()

	# Em modo de times, nunca pedir lance para aliado quando sua própria equipe já lidera o leilão
	if winner_id >= 0 and filtered.size() > 1:
		for _hop: int in range(filtered.size()):
			var cand_id: int = int(filtered[next_idx])
			if not are_allied_players(cand_id, winner_id):
				break
			next_idx = (next_idx + 1) % filtered.size()

	_auction_state["turn_bidder_index"] = next_idx
	_sync_auction_ui_and_network()
	_maybe_step_auction_bot()

func _finalize_auction() -> void:
	if not _is_auction_active():
		return
	_auction_bot_token += 1
	var tile_idx: int = int(_auction_state.get("tile_index", -1))
	var tile_name: String = str(_auction_state.get("tile_name", "Terreno"))
	var winner_id: int = int(_auction_state.get("highest_bidder_id", -1))
	var winning_bid: int = int(_auction_state.get("current_bid", 0))
	var seller_id: int = int(_auction_state.get("seller_id", -1))
	_auction_state.clear()
	auction_state_synced.emit({
		"active": false,
		"property_id": tile_idx,
		"current_bid": winning_bid,
		"highest_bidder_id": winner_id,
		"time_remaining_seconds": 0.0,
		"is_allied_winning": false
	})

	if winner_id >= 0 and winning_bid > 0 and tile_idx >= 0 and tile_idx < tiles.size():
		var winner: Dictionary = _get_player_by_id(winner_id)
		var is_valid_bank_sale: bool = (seller_id < 0 and not property_owners.has(tile_idx))
		var is_valid_player_sale: bool = (seller_id >= 0 and _is_owned_by_player_or_team(tile_idx, seller_id) and not are_allied_players(winner_id, seller_id))
		if (is_valid_bank_sale or is_valid_player_sale) and not winner.is_empty() and int(winner.get("money", 0)) >= winning_bid:
			_adjust_player_money(winner, -winning_bid)
			if seller_id >= 0:
				var seller: Dictionary = _get_player_by_id(property_owners.get(tile_idx, seller_id))
				if not seller.is_empty():
					_adjust_player_money(seller, winning_bid)
					(seller["properties"] as Array).erase(tile_idx)
					if int(seller["money"]) >= 0 and not players.is_empty() and are_allied_players(int(players[current_player_index].get("id", -1)), seller_id):
						_last_creditor_id = -1
			property_owners[tile_idx] = winner_id
			var w_props: Array = winner["properties"]
			if not (tile_idx in w_props):
				w_props.append(tile_idx)
			property_purchased.emit(winner_id, tile_idx, winning_bid)
			_inc_match_stat(winner_id, "auctions_won", 1)
			_play_sfx("auction_win")
			_award_trophy_to_player(winner_id, "arrematador")
			_evaluate_secret_missions()
			if seller_id >= 0:
				_log_both("Martelo batido! %s comprou %s de %s em leilão por %d Pilas!" % [str(winner["name"]), tile_name, str(_get_player_by_id(seller_id).get("name", "Vendedor")), winning_bid])
			else:
				_log_both("Martelo batido! %s arrematou %s no leilão por %d Pilas!" % [str(winner["name"]), tile_name, winning_bid])
			_broadcast_toast_event("Leilão Arrematado!", "%s levou %s por P$ %d." % [str(winner["name"]), tile_name, winning_bid], "positive")
			if board_view != null:
				board_view.update_ownership(property_owners, mortgaged_tiles)
				_broadcast_tile_pulse(tile_idx, board_view.get_player_color(winner_id), "ARREMATADO!")
		else:
			_log_both("Leilão encerrado sem arremate válido para %s." % tile_name)
	else:
		if seller_id >= 0:
			_log_both("Leilão encerrado sem lances — %s continua com o dono atual." % tile_name)
		else:
			_log_both("Leilão encerrado sem lances — %s permanece livre no Banco." % tile_name)

	_sync_hud()
	if hud != null:
		hud.hide_auction_modal()
	if not _pending_foreclosure_tiles.is_empty():
		_drain_foreclosure_queue()
		if _is_auction_active():
			return
	call_deferred("_maybe_start_bot_turn")

func _maybe_step_auction_bot() -> void:
	if not _is_auction_active() or _is_network_client():
		return
	var min_next: int = _get_auction_min_next_bid()
	var focus_id: int = _get_auction_current_bidder_id()
	var chosen_id: int = -1
	for pid_var: Variant in (_auction_state.get("eligible_ids", []) as Array):
		var pid: int = int(pid_var)
		var cand: Dictionary = _get_player_by_id(pid)
		if cand.is_empty() or not bool(cand.get("is_bot", false)) or bool(cand.get("bankrupt", false)):
			continue
		if _auction_side_is_winning(pid) or int(cand.get("money", 0)) < min_next:
			continue
		if chosen_id < 0 or pid == focus_id:
			chosen_id = pid
	if chosen_id < 0:
		return
	_auction_bot_token += 1
	_run_auction_bot_step(_auction_bot_token, chosen_id)

func _run_auction_bot_step(expected_token: int, bidder_id: int) -> void:
	if not is_inside_tree():
		return
	# Micro-pausa humanizada (0.6s a 1.2s) enquanto o bot avalia o lote; o relógio segue correndo.
	await get_tree().create_timer(bot_ai.get_auction_think_delay()).timeout
	if not is_inside_tree() or not _match_active or expected_token != _auction_bot_token or not _is_auction_active():
		return
	if not _is_auction_bidder_eligible(bidder_id) or _auction_side_is_winning(bidder_id):
		return
	var bidder: Dictionary = _get_player_by_id(bidder_id)
	var tile_idx: int = int(_auction_state.get("tile_index", -1))
	if bidder.is_empty() or tile_idx < 0 or tile_idx >= tiles.size():
		pass_auction_turn(bidder_id)
		return
	var bid_val: int = bot_ai.choose_auction_bid(
		bidder,
		tiles[tile_idx],
		tile_idx,
		int(_auction_state.get("current_bid", 0)),
		_get_auction_min_next_bid(),
		_build_bot_board_state()
	)
	if bid_val >= _get_auction_min_next_bid() and bid_val <= int(bidder.get("money", 0)):
		submit_auction_bid(bidder_id, bid_val)
	else:
		pass_auction_turn(bidder_id)

func _build_auction_payload() -> Dictionary:
	var focus_id: int = _get_auction_current_bidder_id()
	_auction_state["property_id"] = int(_auction_state.get("tile_index", -1))
	_auction_state["is_allied_winning"] = _auction_side_is_winning(focus_id)
	return _auction_state.duplicate(true)

# Cópia do estado para a HUD local: em partida online, o painel passa a agir pelo jogador local.
func _auction_state_for_viewer(local_pid: int) -> Dictionary:
	var view: Dictionary = _build_auction_payload()
	if local_pid >= 0 and _is_auction_bidder_eligible(local_pid):
		var elig: Array = view.get("eligible_ids", [])
		view["turn_bidder_index"] = elig.find(local_pid)
		view["is_allied_winning"] = _auction_side_is_winning(local_pid)
	return view

func _sync_auction_ui_and_network() -> void:
	var viewer_pid: int = _get_auction_viewer_player_id()
	var view_payload: Dictionary = _auction_state_for_viewer(viewer_pid)
	if hud != null:
		var local_pid: int = _get_local_player_id() if _is_online_match() else viewer_pid
		hud.refresh_auction_modal(view_payload, local_pid, _is_online_match())
	auction_state_synced.emit(view_payload)
	_sync_hud()

func _process(delta: float) -> void:
	if not _match_active or current_state == TurnState.GAME_OVER or not _is_auction_active():
		return
	var remaining: float = maxf(0.0, float(_auction_state.get("time_remaining_seconds", AUCTION_CLOCK_SECONDS)) - delta)
	_auction_state["time_remaining_seconds"] = remaining
	if remaining <= 0.0 and not _is_network_client():
		_finalize_auction()
		return
	_auction_clock_emit_accum += delta
	if _auction_clock_emit_accum >= 0.2:
		_auction_clock_emit_accum = 0.0
		auction_state_synced.emit(_auction_state_for_viewer(_get_auction_viewer_player_id()))

# --- Camada de Multiplayer P2P (ENet • Host Autoritativo) ---

func _on_host_room_requested(port: int, player_name: String) -> void:
	if network == null:
		return
	var err: Error = network.host_room(port, player_name)
	if err == OK:
		_broadcast_current_lobby()

func _on_join_room_requested(address: String, port: int, player_name: String) -> void:
	if network == null:
		return
	var _err: Error = network.join_room(address, port, player_name)

func _on_host_web_room_requested(signaling_url: String, player_name: String, turn_cfg: Dictionary) -> void:
	if network == null:
		return
	var err: Error = network.host_web_room(signaling_url, player_name, turn_cfg)
	if err == OK:
		_broadcast_current_lobby()

func _on_join_web_room_requested(signaling_url: String, room_code: String, player_name: String, turn_cfg: Dictionary) -> void:
	if network == null:
		return
	var _err: Error = network.join_web_room(signaling_url, room_code, player_name, turn_cfg)

func _on_network_web_room_code_changed(room_code: String) -> void:
	if setup_screen != null:
		setup_screen.set_web_room_code(room_code)
	if _is_network_host() and not _match_active and room_code != "":
		_broadcast_current_lobby()

func _on_disconnect_network_requested() -> void:
	if network == null:
		return
	if network.is_host() and _match_active:
		network.lock_room(false)
		network.broadcast_match_event(_active_net_session_id, "RETURN_TO_LOBBY", {
			"reason": "O Host encerrou a sala."
		})
	await network.flush_and_disconnect("Desconectado (Modo Local).")
	if _match_active:
		open_setup_screen()

func _on_lobby_config_changed() -> void:
	if _is_network_host() and not _match_active:
		if setup_screen != null and network != null:
			var snap: Dictionary = setup_screen.get_lobby_snapshot_for_network()
			var raw_slots: Variant = snap.get("slots", [])
			if raw_slots is Array and not (raw_slots as Array).is_empty():
				var host_name: String = ""
				for sl_v: Variant in (raw_slots as Array):
					if sl_v is Dictionary and int((sl_v as Dictionary).get("peer_id", 0)) == 1:
						host_name = str((sl_v as Dictionary).get("name", "")).strip_edges()
						break
				if host_name == "" and (raw_slots as Array)[0] is Dictionary:
					host_name = str(((raw_slots as Array)[0] as Dictionary).get("name", "")).strip_edges()
				if host_name != "":
					network.update_peer_display_name(1, host_name)
		_broadcast_current_lobby()

func _on_setup_lobby_pref_requested(pawn_idx: int, color_idx: int, player_name: String = "") -> void:
	if _is_network_client() and not _match_active and network != null:
		network.send_lobby_pref_to_host(pawn_idx, color_idx, player_name)

func _on_network_client_lobby_pref(sender_peer_id: int, pawn_idx: int, color_idx: int, player_name: String = "") -> void:
	if not _is_network_host() or _match_active or setup_screen == null:
		return
	var _applied: bool = setup_screen.apply_remote_peer_selection(sender_peer_id, pawn_idx, color_idx, player_name)
	var clean_name: String = player_name.strip_edges()
	if clean_name != "" and network != null:
		if clean_name.length() > 20:
			clean_name = clean_name.substr(0, 20)
		network.update_peer_display_name(sender_peer_id, clean_name)
	_broadcast_current_lobby()

func _broadcast_current_lobby() -> void:
	if not _is_network_host() or setup_screen == null:
		return
	var lobby_data: Dictionary = setup_screen.get_lobby_snapshot_for_network()
	network.broadcast_lobby_state(lobby_data)

func _on_network_status_changed(mode: int, status_text: String, connected_peers: Array[Dictionary]) -> void:
	if setup_screen != null:
		var t_mode: int = int(network.transport_mode) if network != null else 0
		var local_pid: int = network.get_local_peer_id() if network != null else 1
		var ready_flag: bool = network.is_session_established() if network != null else true
		var lan_lbl: String = network.get_lan_endpoint_label() if network != null else ""
		setup_screen.set_network_status(mode, status_text, connected_peers, local_pid, t_mode, ready_flag, lan_lbl)

func _on_network_lobby_synced(lobby_data: Dictionary) -> void:
	if setup_screen != null and _is_network_client():
		setup_screen.apply_remote_lobby_snapshot(lobby_data, network.get_local_peer_id())

func _on_network_peer_joined(_peer_id: int, _peer_name: String) -> void:
	if not _is_network_host():
		return
	if not _match_active:
		_broadcast_current_lobby()

func _on_network_prewarm_status_changed(state: String, detail: String) -> void:
	if setup_screen != null and setup_screen.has_method("set_prewarm_status"):
		setup_screen.call("set_prewarm_status", state, detail)

func _on_network_ping_updated(rtt_ms: int) -> void:
	if hud != null and hud.has_method("set_network_ping"):
		hud.call("set_network_ping", rtt_ms)

func _on_network_reaction_received(peer_id: int, reaction_id: String) -> void:
	var sender_name: String = "Estanceiro"
	var sender_pid: int = -1
	for p: Dictionary in players:
		if int(p.get("peer_id", 0)) == peer_id:
			sender_name = str(p.get("name", "Estanceiro"))
			sender_pid = int(p.get("id", -1))
			break
	if hud != null and hud.has_method("show_player_reaction"):
		hud.call("show_player_reaction", sender_pid, sender_name, reaction_id)
	_play_sfx("reaction")

func _on_network_peer_rejoined(peer_id: int, peer_name: String) -> void:
	if not _is_network_host():
		return
	if not _match_active:
		_broadcast_current_lobby()
		return
	var restored_pid: int = -1
	var restored_name: String = peer_name
	for p: Dictionary in players:
		if int(p.get("original_peer_id", 0)) == peer_id and not bool(p.get("bankrupt", false)):
			p["is_bot"] = false
			p["peer_id"] = peer_id
			p["bot_profile"] = ""
			restored_pid = int(p.get("id", -1))
			restored_name = str(p.get("name", peer_name))
			break
	if restored_pid >= 0:
		_log_both("%s reconectou e reassumiu sua vaga na mesa!" % restored_name)
		_broadcast_toast_event("Jogador Reconectou", "%s reassumiu o controle da estância." % restored_name, "positive")
		network.send_match_started_to_peer(peer_id, _active_net_session_id, _build_network_snapshot())
		if _is_accelerated_rules_mode() and _dynamic_secret_missions and _secret_missions.has(restored_pid):
			network.send_match_event_to_peer(peer_id, _active_net_session_id, "SECRET_MISSION", (_secret_missions[restored_pid] as Dictionary).duplicate(true))
		_sync_hud()

func _on_network_peer_left(peer_id: int, peer_name: String) -> void:
	if not _is_network_host():
		return
	if not _match_active:
		_broadcast_current_lobby()
		return

	for p_spec: Dictionary in players:
		if int(p_spec.get("peer_id", 0)) == peer_id:
			var spec_pid: int = int(p_spec.get("id", -1))
			if is_player_spectator(spec_pid) or bool(p_spec.get("bankrupt", false)):
				_spectator_players.erase(spec_pid)
				p_spec["peer_id"] = 0
				if network != null:
					network.set_peer_spectator(peer_id, false)
				_log_both("%s encerrou o modo espectador e saiu da mesa." % str(p_spec.get("name", peer_name)))
				_sync_hud()
				return

	# Em partida ativa: converte o jogador desconectado em [BOT] para nunca travar a mesa
	var converted_pid: int = -1
	var converted_active_turn: bool = false
	for i: int in range(players.size()):
		var p: Dictionary = players[i]
		if int(p.get("peer_id", 0)) == peer_id and not bool(p.get("bankrupt", false)):
			var hidden_arr: Array[String] = bot_ai.assign_hidden_profiles(1)
			var assigned_prof: String = hidden_arr[0] if not hidden_arr.is_empty() else BotAIClass.PROFILE_CONSERVADOR
			p["original_peer_id"] = peer_id
			p["original_name"] = str(p.get("name", peer_name))
			p["is_bot"] = true
			p["peer_id"] = 0
			p["bot_profile"] = assigned_prof
			converted_pid = int(p.get("id", -1))
			_log_both("%s desconectou — assumido por [BOT] para a partida continuar." % str(p.get("name", peer_name)))
			_broadcast_toast_event("Jogador Desconectou", "%s foi assumido por [BOT]." % str(p.get("name", peer_name)), "turn")
			if i == current_player_index:
				if current_state == TurnState.MOVING:
					_pending_bot_after_move = true
				else:
					converted_active_turn = true
			break
	if converted_pid >= 0:
		_resolve_pending_trade_for_new_bot(converted_pid)
	_sync_hud()
	if current_state != TurnState.GAME_OVER:
		if _is_auction_active():
			_maybe_step_auction_bot()
		elif converted_active_turn:
			call_deferred("_maybe_start_bot_turn")

func _on_network_error(message: String) -> void:
	if setup_screen != null:
		setup_screen.show_network_error(message)

func _on_network_host_disconnected(reason: String) -> void:
	_active_net_session_id = 0
	if _match_active:
		open_setup_screen()
	if setup_screen != null:
		setup_screen.show_network_error(reason)

func _build_network_snapshot() -> Dictionary:
	# Serializa o estado autoritativo OMITINDO completamente bot_profile (sigilo absoluto em rede!)
	var clean_players: Array[Dictionary] = []
	for p: Dictionary in players:
		var props_copy: Array[int] = []
		var raw_props: Array = p.get("properties", [])
		for tid_var: Variant in raw_props:
			props_copy.append(int(tid_var))
		clean_players.append({
			"id": int(p.get("id", 0)),
			"peer_id": int(p.get("peer_id", 0)),
			"name": str(p.get("name", "Estanceiro")),
			"money": int(p.get("money", 0)),
			"position": int(p.get("position", 0)),
			"in_jail": bool(p.get("in_jail", false)),
			"jail_turns": int(p.get("jail_turns", 0)),
			"jail_free_cards": int(p.get("jail_free_cards", 0)),
			"passes_porteira": int(p.get("passes_porteira", 0)),
			"properties": props_copy,
			"bankrupt": bool(p.get("bankrupt", false)),
			"is_bot": bool(p.get("is_bot", false)),
			"pawn_id": str(p.get("pawn_id", "cuia")),
			"pawn_name": str(p.get("pawn_name", "Cuia de Chimarrão")),
			"pawn_code": str(p.get("pawn_code", "CU")),
			"color_hex": str(p.get("color_hex", "")),
			"team_id": int(p.get("team_id", -1)),
			"team_name": str(p.get("team_name", "")),
			"team_color_hex": str(p.get("team_color_hex", ""))
		})

	var owners_out: Dictionary = {}
	for k: int in property_owners.keys():
		owners_out[k] = property_owners[k]
	var buildings_out: Dictionary = {}
	for k: int in property_buildings.keys():
		buildings_out[k] = property_buildings[k]
	var mortgaged_out: Dictionary = {}
	for k: int in mortgaged_tiles.keys():
		mortgaged_out[k] = mortgaged_tiles[k]

	var victory_out: Dictionary = {}
	if current_state == TurnState.GAME_OVER and not _last_victory_info.is_empty():
		victory_out = _last_victory_info.duplicate(true)
		victory_out.erase("color")

	var team_wallets_out: Dictionary = {}
	for tk: int in _team_wallets.keys():
		team_wallets_out[tk] = _team_wallets[tk]

	return {
		"session_id": _active_net_session_id,
		"team_mode": _team_mode,
		"team_wallets": team_wallets_out,
		"rent_waiver_pacts": _rent_waiver_pacts.duplicate(true),
		"players": clean_players,
		"property_owners": owners_out,
		"property_buildings": buildings_out,
		"mortgaged_tiles": mortgaged_out,
		"mortgaged_properties_rounds": _serialize_mortgage_rounds(),
		"pending_foreclosure_tiles": _pending_foreclosure_tiles.duplicate(),
		"bank_houses_left": bank_houses_left,
		"bank_hotels_left": bank_hotels_left,
		"current_player_index": current_player_index,
		"current_state": int(current_state),
		"current_round": current_round,
		"game_rules_mode": _game_rules_mode,
		"seasons_enabled": _seasons_enabled,
		"current_season_index": _current_season_index,
		"round_limit": _round_limit,
		"net_worth_goal": _net_worth_goal,
		"monopoly_goal": _monopoly_goal,
		"dynamic_initial_draft": _dynamic_initial_draft,
		"dynamic_secret_missions": _dynamic_secret_missions,
		"house_rules": _house_rules.duplicate(true),
		"has_extra_roll": _has_extra_roll,
		"last_dice_sum": _last_dice_sum,
		"last_tile_summary": _last_tile_summary,
		"is_animating": _is_animating,
		"is_market_push": is_market_push_round(),
		"free_lots": _count_unowned_buyables(),
		"next_auction_round": get_next_periodic_auction_round(),
		"pending_rent_charge": _pending_rent_charge.duplicate(true),
		"auction_state": _auction_state.duplicate(true),
		"victory_info": victory_out,
		"spectators": _spectator_players.duplicate()
	}

func _broadcast_state_if_host() -> void:
	if not _is_network_host() or not _match_active or _applying_remote_state or _active_net_session_id <= 0:
		return
	network.broadcast_state_snapshot(_active_net_session_id, _build_network_snapshot())

func _apply_network_snapshot(snapshot: Dictionary, is_initial_start: bool) -> void:
	_applying_remote_state = true
	var raw_players: Variant = snapshot.get("players", [])
	players.clear()
	if raw_players is Array:
		for item: Variant in (raw_players as Array):
			if item is Dictionary:
				var pd: Dictionary = (item as Dictionary).duplicate(true)
				pd["passes_porteira"] = int(pd.get("passes_porteira", 0))
				pd["bot_profile"] = ""
				players.append(pd)

	property_owners.clear()
	var raw_owners: Variant = snapshot.get("property_owners", {})
	if raw_owners is Dictionary:
		for k: Variant in (raw_owners as Dictionary).keys():
			property_owners[int(k)] = int((raw_owners as Dictionary)[k])

	property_buildings.clear()
	var raw_blds: Variant = snapshot.get("property_buildings", {})
	if raw_blds is Dictionary:
		for k: Variant in (raw_blds as Dictionary).keys():
			property_buildings[int(k)] = int((raw_blds as Dictionary)[k])

	mortgaged_tiles.clear()
	var raw_morts: Variant = snapshot.get("mortgaged_tiles", {})
	if raw_morts is Dictionary:
		for k: Variant in (raw_morts as Dictionary).keys():
			mortgaged_tiles[int(k)] = bool((raw_morts as Dictionary)[k])
	_load_mortgage_rounds(snapshot)

	bank_houses_left = int(snapshot.get("bank_houses_left", 32))
	bank_hotels_left = int(snapshot.get("bank_hotels_left", 12))
	current_player_index = clampi(int(snapshot.get("current_player_index", 0)), 0, maxi(0, players.size() - 1))
	current_state = int(snapshot.get("current_state", int(TurnState.WAITING_ROLL))) as TurnState
	current_round = maxi(1, int(snapshot.get("current_round", 1)))
	_game_rules_mode = str(snapshot.get("game_rules_mode", "classic"))
	_seasons_enabled = bool(snapshot.get("seasons_enabled", false))
	_current_season_index = posmod(int(snapshot.get("current_season_index", 0)), SEASON_ORDER.size())
	_round_limit = int(snapshot.get("round_limit", 0))
	_net_worth_goal = int(snapshot.get("net_worth_goal", 0))
	_monopoly_goal = int(snapshot.get("monopoly_goal", 0))
	_dynamic_initial_draft = bool(snapshot.get("dynamic_initial_draft", false))
	_dynamic_secret_missions = bool(snapshot.get("dynamic_secret_missions", false))
	var raw_hr: Variant = snapshot.get("house_rules", {})
	if raw_hr is Dictionary and not (raw_hr as Dictionary).is_empty():
		var hr_dict: Dictionary = raw_hr as Dictionary
		var def_auc: int = get_default_auction_interval_for_mode(_game_rules_mode)
		_house_rules = {
			"auction_on_decline": bool(hr_dict.get("auction_on_decline", false)),
			"starting_cash": clampi(int(hr_dict.get("starting_cash", 2558)), 1000, 10000),
			"rent_in_jail": bool(hr_dict.get("rent_in_jail", true)),
			"fim_de_safra": bool(hr_dict.get("fim_de_safra", false)),
			"auction_interval_rounds": _normalize_auction_interval(hr_dict.get("auction_interval_rounds", def_auc), def_auc)
		}
	_pending_periodic_auction = false
	_team_mode = str(snapshot.get("team_mode", "ffa"))
	_team_wallets.clear()
	var raw_tw: Variant = snapshot.get("team_wallets", {})
	if raw_tw is Dictionary:
		for tk: Variant in (raw_tw as Dictionary).keys():
			_team_wallets[int(tk)] = int((raw_tw as Dictionary)[tk])
	_rent_waiver_pacts.clear()
	var raw_pacts: Variant = snapshot.get("rent_waiver_pacts", [])
	if raw_pacts is Array:
		for p_item: Variant in (raw_pacts as Array):
			if p_item is Dictionary:
				_rent_waiver_pacts.append((p_item as Dictionary).duplicate(true))
	_has_extra_roll = bool(snapshot.get("has_extra_roll", false))
	_last_dice_sum = int(snapshot.get("last_dice_sum", 0))
	_last_tile_summary = str(snapshot.get("last_tile_summary", ""))
	_is_animating = bool(snapshot.get("is_animating", false))
	_is_bot_thinking = false
	_match_active = true
	var raw_auction: Variant = snapshot.get("auction_state", {})
	if raw_auction is Dictionary:
		_auction_state = (raw_auction as Dictionary).duplicate(true)
	else:
		_auction_state.clear()
	var raw_prc: Variant = snapshot.get("pending_rent_charge", {})
	if raw_prc is Dictionary:
		_pending_rent_charge = (raw_prc as Dictionary).duplicate(true)
	else:
		_pending_rent_charge.clear()

	_client_action_lock_until_msec = 0
	_spectator_players.clear()
	var raw_specs: Variant = snapshot.get("spectators", [])
	if raw_specs is Array:
		for sp_v: Variant in (raw_specs as Array):
			var sp_id: int = int(sp_v)
			if sp_id >= 0 and not (sp_id in _spectator_players):
				_spectator_players.append(sp_id)
	if network != null:
		for p_net: Dictionary in players:
			var p_net_id: int = int(p_net.get("id", -1))
			var p_net_peer: int = int(p_net.get("peer_id", 0))
			if not bool(p_net.get("is_bot", false)) and p_net_peer >= 1:
				network.set_peer_spectator(p_net_peer, is_player_spectator(p_net_id))

	if board_view != null:
		if is_initial_start:
			board_view.cancel_animations()
			if hud != null:
				board_view.set_viewport_rect(hud.get_board_viewport_rect())
			board_view.setup_tokens(players)
		var anim_active_now: bool = (not is_initial_start) and (Time.get_ticks_msec() < _client_move_anim_until_msec)
		_sync_board_visuals(anim_active_now)

	_sync_hud()
	if sound_manager != null:
		sound_manager.set_ambient_season(get_current_season_id())
	if hud != null:
		if _is_auction_active():
			hud.refresh_auction_modal(_auction_state_for_viewer(_get_local_player_id()), _get_local_player_id(), _is_online_match())
		else:
			hud.hide_auction_modal()

	var raw_victory: Variant = snapshot.get("victory_info", {})
	if current_state == TurnState.GAME_OVER and raw_victory is Dictionary and not (raw_victory as Dictionary).is_empty() and hud != null and not _victory_modal_shown:
		_victory_modal_shown = true
		var v_info: Dictionary = (raw_victory as Dictionary).duplicate(true)
		var v_hex: String = str(v_info.get("color_hex", "#E9C46A"))
		v_info["color"] = Color(v_hex)
		hud.show_victory_modal(v_info)

	_applying_remote_state = false

func _on_network_remote_match_started(session_id: int, snapshot: Dictionary) -> void:
	if not _is_network_client():
		return
	_active_net_session_id = session_id
	_match_session_token += 1
	_victory_modal_shown = false
	_client_move_anim_until_msec = 0
	_client_action_lock_until_msec = 0
	var is_headless_run: bool = DisplayServer.get_name() == "headless"
	if not is_headless_run:
		DisplayServer.screen_set_keep_on(true)
	if setup_screen != null:
		setup_screen.close_screen()
	if not is_headless_run and match_loading_overlay != null:
		match_loading_overlay.show_loading("CONECTANDO À ESTÂNCIA", "Sincronizando tabuleiro e jogadores da sala...")
	if board_view != null:
		board_view.cancel_animations()
		if is_headless_run:
			if not board_view.is_board_built():
				board_view.build_board(tiles)
			board_view.set_rendering_active(true)
		else:
			if not board_view.is_board_built():
				var progress_cb: Callable = Callable(match_loading_overlay, "set_progress") if match_loading_overlay != null else Callable()
				await board_view.build_board_async(tiles, progress_cb)
			elif match_loading_overlay != null:
				match_loading_overlay.set_progress(0.75, "Alinhando câmeras e peões campeiros...")
				var tree_ref: SceneTree = get_tree()
				if tree_ref != null and is_inside_tree():
					await tree_ref.process_frame
			board_view.set_rendering_active(true)
	if hud != null:
		hud.clear_log()
		hud.hide_all_modals()
		hud.set_match_ui_visible(true)
		var raw_logs: Variant = snapshot.get("initial_logs", [])
		if raw_logs is Array:
			for log_item: Variant in (raw_logs as Array):
				hud.push_log(str(log_item))
	_apply_network_snapshot(snapshot, true)
	if not is_headless_run and match_loading_overlay != null:
		match_loading_overlay.set_progress(1.0, "Partida sincronizada!")
		match_loading_overlay.hide_loading()

func _on_network_remote_state_received(session_id: int, snapshot: Dictionary) -> void:
	if not _is_network_client() or session_id != _active_net_session_id or not _match_active:
		return
	_apply_network_snapshot(snapshot, false)

func _on_network_remote_event_received(session_id: int, event_type: String, payload: Dictionary) -> void:
	if not _is_network_client() or session_id != _active_net_session_id:
		return
	match event_type:
		"LOG":
			if hud != null:
				hud.push_log(str(payload.get("msg", "")))
		"TOAST":
			if hud != null:
				hud.show_event_toast(
					str(payload.get("title", "")),
					str(payload.get("detail", "")),
					str(payload.get("tone", "positive")),
					int(payload.get("event_id", -1)),
					bool(payload.get("is_hero", false))
				)
		"SFX":
			var sfx_evt: String = str(payload.get("event", ""))
			if sfx_evt != "" and sound_manager != null:
				sound_manager.play_sfx(sfx_evt)
		"TROPHY_UNLOCK":
			var trophy_id: String = str(payload.get("trophy_id", ""))
			if trophy_id != "":
				unlock_trophy(trophy_id)
		"DICE_ANIM":
			if board_view != null:
				board_view.play_dice_roll(int(payload.get("d1", 1)), int(payload.get("d2", 1)))
		"PAWN_MOVE":
			var move_pid: int = int(payload.get("player_id", -1))
			var from_pos: int = int(payload.get("from_pos", 0))
			var steps: int = int(payload.get("steps", 0))
			var to_pos: int = int(payload.get("to_pos", posmod(from_pos + steps, maxi(1, tiles.size()))))
			_client_move_anim_until_msec = Time.get_ticks_msec() + maxi(550, steps * 220 + 250)
			for p: Dictionary in players:
				if int(p.get("id", -1)) == move_pid:
					p["position"] = to_pos
					break
			if board_view != null and move_pid >= 0:
				board_view.animate_token_move(move_pid, from_pos, steps, players)
		"TILE_PULSE":
			if board_view != null:
				board_view.play_tile_pulse(int(payload.get("tile", 0)), Color(str(payload.get("color_hex", "#F5CA5C"))), str(payload.get("text", "")))
		"CHANCE_CARD":
			var c_text: String = str(payload.get("card_text", ""))
			if board_view != null:
				board_view.play_chance_card_animation(c_text, 0.18)
			if hud != null:
				var dur_key: String = str(_preferences.get("chance_auto_duration", "default"))
				var auto_sec: float = float(CHANCE_AUTO_DURATIONS.get(dur_key, 4.5))
				hud.show_chance_card_modal({
					"player_name": str(payload.get("player_name", "Estanceiro")),
					"is_bot": bool(payload.get("is_bot", false)),
					"card_text": c_text,
					"effect_badge": str(payload.get("effect_badge", "")),
					"effect_tone": str(payload.get("effect_tone", "chance")),
					"manual_close": false,
					"duration_sec": minf(auto_sec, 4.5)
				})
		"TRADE_OFFER":
			if hud != null:
				hud.hide_trade_modal()
				hud.show_trade_confirm_modal(payload.duplicate(true))
		"TRADE_OFFER_CLOSED":
			if hud != null:
				hud.hide_trade_confirm_modal()
		"SECRET_MISSION":
			_local_secret_mission = payload.duplicate(true)
			if hud != null:
				hud.set_secret_mission(_local_secret_mission)
		"RETURN_TO_LOBBY":
			_reset_match_state()
			if setup_screen != null:
				setup_screen.open_screen()
				var reason: String = str(payload.get("reason", "O Host retornou à sala."))
				setup_screen.show_network_error(reason)

func _on_network_client_action(sender_peer_id: int, session_id: int, action_name: String, params: Dictionary) -> void:
	# Autoridade estrita do Host: valida sessão, estado e dono legítimo do turno!
	if not _is_network_host() or not _match_active:
		return
	if session_id != _active_net_session_id:
		return

	if action_name == "SPECTATOR_LEAVE":
		for p: Dictionary in players:
			if not bool(p.get("is_bot", false)) and int(p.get("peer_id", 0)) == sender_peer_id:
				var sp_pid: int = int(p.get("id", -1))
				if is_player_spectator(sp_pid):
					leave_spectator_match(sp_pid)
				break
		return

	if action_name == "tactical_ping":
		var sender_pid: int = -1
		for p: Dictionary in players:
			if not bool(p.get("is_bot", false)) and int(p.get("peer_id", 0)) == sender_peer_id:
				var cand_pid: int = int(p.get("id", -1))
				if not bool(p.get("bankrupt", false)) or is_player_spectator(cand_pid):
					sender_pid = cand_pid
					break
		if sender_pid < 0 or not _can_player_send_tactical_ping(sender_pid):
			return
		var t_idx: int = int(params.get("tile_idx", -1))
		var clean_type: String = str(params.get("ping_type", "")).strip_edges().to_lower()
		if not (clean_type in VALID_TACTICAL_PINGS):
			return
		if t_idx < 0 or t_idx >= tiles.size():
			return
		_dispatch_tactical_ping_authoritative(sender_pid, t_idx, clean_type)
		return

	if action_name == "RESIGN_TO_BOT" or action_name == "FORFEIT":
		for p: Dictionary in players:
			if not bool(p.get("is_bot", false)) and not bool(p.get("bankrupt", false)) and int(p.get("peer_id", 0)) == sender_peer_id:
				var target_pid: int = int(p.get("id", -1))
				if action_name == "RESIGN_TO_BOT":
					resign_to_bot(target_pid)
				else:
					forfeit_player(target_pid)
				break
		return

	if action_name == "TRADE_RESPOND":
		if _pending_trade_offer.is_empty():
			return
		if int(_pending_trade_offer.get("target_peer_id", -1)) != sender_peer_id:
			return
		respond_to_trade_offer(int(params.get("offer_id", -1)), bool(params.get("accept", false)))
		return

	if action_name == "AUCTION_BID" or action_name == "AUCTION_PASS":
		if not _is_auction_active():
			return
		var bidder_id: int = -1
		for net_p: Dictionary in players:
			var net_pid: int = int(net_p.get("id", -1))
			if not bool(net_p.get("is_bot", false)) and int(net_p.get("peer_id", 1)) == sender_peer_id and _is_auction_bidder_eligible(net_pid):
				bidder_id = net_pid
				break
		if bidder_id < 0:
			return
		if action_name == "AUCTION_BID":
			submit_auction_bid(bidder_id, int(params.get("amount", 0)))
		else:
			pass_auction_turn(bidder_id)
		return

	if _is_animating or _is_bot_thinking or _is_auction_active() or current_state == TurnState.GAME_OVER or current_state == TurnState.MOVING:
		return
	if players.is_empty() or current_player_index < 0 or current_player_index >= players.size():
		return
	var cur_p: Dictionary = players[current_player_index]
	if bool(cur_p.get("is_bot", false)) or bool(cur_p.get("bankrupt", false)):
		return
	if int(cur_p.get("peer_id", 1)) != sender_peer_id:
		return

	match action_name:
		"ROLL":
			roll_dice()
		"BUY":
			buy_current_property()
		"DECLINE":
			decline_buy_property()
		"BAIL":
			pay_bail()
		"JAIL_CARD":
			use_jail_free_card()
		"BUILD":
			build_on_property(int(params.get("tile_index", -1)))
		"SELL_BUILDING":
			sell_building_on_property(int(params.get("tile_index", -1)))
		"BUILD_CART":
			var raw_lvls: Variant = params.get("levels", {})
			if raw_lvls is Dictionary:
				apply_construction_cart(raw_lvls as Dictionary)
		"MORTGAGE":
			toggle_mortgage(int(params.get("tile_index", -1)))
		"AUCTION_OWNED":
			start_owned_property_auction(int(params.get("tile_index", -1)))
		"TRADE":
			var net_offer_tiles: Array[int] = TradeAndAuctionHelper.normalize_tile_list(
				params.get("offer_tiles", null),
				int(params.get("offer_tile", -1))
			)
			var net_req_tiles: Array[int] = TradeAndAuctionHelper.normalize_tile_list(
				params.get("request_tiles", null),
				int(params.get("request_tile", -1))
			)
			propose_trade_multi(
				int(params.get("target_id", -1)),
				net_offer_tiles,
				net_req_tiles,
				int(params.get("cash_delta", 0)),
				int(params.get("rent_waiver_rounds", 0)),
				int(params.get("offer_passes", 0)),
				int(params.get("request_passes", 0))
			)
		"USE_PASSE_PORTEIRA":
			use_passe_porteira()
		"PAY_PENDING_RENT":
			pay_pending_rent()
		"END_TURN":
			end_turn()

# --- LOTE-33 Helpers: Regras da Casa, Estatísticas, Reações e Auto-Save ---

func _is_owner_side_in_jail(owner_id: int) -> bool:
	if owner_id < 0:
		return false
	if not is_team_mode():
		var op: Dictionary = _get_player_by_id(owner_id)
		return (not op.is_empty()) and bool(op.get("in_jail", false))
	var found_alive: bool = false
	for p: Dictionary in players:
		if bool(p.get("bankrupt", false)):
			continue
		if are_allied_players(int(p.get("id", -1)), owner_id):
			found_alive = true
			if not bool(p.get("in_jail", false)):
				return false
	return found_alive

func _get_player_team_label(player: Dictionary, tid: int) -> String:
	var raw_name: String = str(player.get("team_name", "")).strip_edges()
	if raw_name != "":
		return raw_name
	return "Equipe %d" % (tid + 1)

func _format_public_player_name(player: Dictionary) -> String:
	if player.is_empty():
		return ""
	var raw_name: String = str(player.get("name", "Estanceiro"))
	if bool(player.get("is_bot", false)) and not raw_name.ends_with("[BOT]"):
		return "%s [BOT]" % raw_name
	return raw_name

func _init_match_stats() -> void:
	_spectator_players.clear()
	_match_stats.clear()
	_net_worth_history.clear()
	_team_net_worth_history.clear()
	_highest_rent_paid = {"amount": 0, "payer_id": -1, "receiver_id": -1, "tile_idx": -1}
	_dice_roll_frequencies.clear()
	for dice_sum: int in range(2, 13):
		_dice_roll_frequencies[dice_sum] = 0
	_lowest_cash_recovered.clear()
	_lowest_cash_round.clear()
	_total_mortgage_interest_paid.clear()
	_last_snapshot_round = -1
	for p: Dictionary in players:
		var pid: int = int(p.get("id", -1))
		if pid >= 0:
			_match_stats[pid] = {
				"rent_collected": 0,
				"rent_paid": 0,
				"jail_visits": 0,
				"builds_made": 0,
				"trades_completed": 0,
				"auctions_won": 0,
				"chance_cards_drawn": 0
			}
			var nw_arr: Array[int] = []
			_net_worth_history[pid] = nw_arr
			_total_mortgage_interest_paid[pid] = 0
			var start_cash: int = int(p.get("money", 0))
			if start_cash > 0:
				_lowest_cash_recovered[pid] = start_cash
				_lowest_cash_round[pid] = 0
			if is_team_mode():
				var tid: int = get_player_team_id(pid)
				if tid >= 0:
					var t_name: String = _get_player_team_label(p, tid)
					if not _team_net_worth_history.has(t_name):
						var t_arr: Array[int] = []
						_team_net_worth_history[t_name] = t_arr
	_record_net_worth_snapshot(0)

func _inc_match_stat(player_id: int, stat_key: String, delta: int = 1) -> void:
	if player_id < 0 or delta == 0:
		return
	if not _match_stats.has(player_id):
		_match_stats[player_id] = {
			"rent_collected": 0,
			"rent_paid": 0,
			"jail_visits": 0,
			"builds_made": 0,
			"trades_completed": 0,
			"auctions_won": 0,
			"chance_cards_drawn": 0
		}
	var st: Dictionary = _match_stats[player_id]
	st[stat_key] = int(st.get(stat_key, 0)) + delta

func _record_net_worth_snapshot(round_tag: int = -1) -> void:
	var effective_round: int = round_tag if round_tag >= 0 else current_round
	if round_tag >= 0 and round_tag == _last_snapshot_round:
		return
	for p: Dictionary in players:
		var pid: int = int(p.get("id", -1))
		if pid < 0:
			continue
		if not _net_worth_history.has(pid):
			var init_arr: Array[int] = []
			_net_worth_history[pid] = init_arr
		var p_hist: Array = _net_worth_history[pid]
		p_hist.append(_compute_individual_net_worth(p))
	if is_team_mode():
		var recorded_teams: Dictionary[String, bool] = {}
		for p: Dictionary in players:
			var tid: int = get_player_team_id(int(p.get("id", -1)))
			if tid < 0:
				continue
			var t_name: String = _get_player_team_label(p, tid)
			if recorded_teams.has(t_name):
				continue
			recorded_teams[t_name] = true
			if not _team_net_worth_history.has(t_name):
				var init_t_arr: Array[int] = []
				_team_net_worth_history[t_name] = init_t_arr
			var t_hist: Array = _team_net_worth_history[t_name]
			t_hist.append(_compute_team_net_worth(tid))
	_last_snapshot_round = effective_round

func _build_team_roles() -> Dictionary:
	var roles: Dictionary = {}
	if players.is_empty():
		return roles
	var groups: Dictionary[int, Array] = {}
	for p: Dictionary in players:
		var pid: int = int(p.get("id", -1))
		if pid < 0:
			continue
		var g_key: int = get_player_team_id(pid) if is_team_mode() else -1
		if not groups.has(g_key):
			var g_arr: Array[Dictionary] = []
			groups[g_key] = g_arr
		(groups[g_key] as Array).append(p)

	for g_key: int in groups.keys():
		var members: Array = groups[g_key]
		var assigned: Dictionary[int, bool] = {}
		var role_axes: Array[Dictionary] = [
			{ "label": "Construtor-Chefe", "axis": "builds" },
			{ "label": "Barão do Aluguel", "axis": "rent" },
			{ "label": "Negociador de Galpão", "axis": "deals" },
			{ "label": "Senhor das Escrituras", "axis": "props" },
			{ "label": "Âncora de Liquidez", "axis": "cash" }
		]
		for ax: Dictionary in role_axes:
			var axis_name: String = str(ax["axis"])
			var best_pid: int = -1
			var best_score: int = 0
			for m_v: Variant in members:
				var m: Dictionary = m_v as Dictionary
				var m_pid: int = int(m.get("id", -1))
				if m_pid < 0 or assigned.has(m_pid):
					continue
				var st: Dictionary = _match_stats.get(m_pid, {}) as Dictionary
				var score: int = 0
				match axis_name:
					"builds":
						score = int(st.get("builds_made", 0))
					"rent":
						score = int(st.get("rent_collected", 0))
					"deals":
						score = int(st.get("trades_completed", 0)) + int(st.get("auctions_won", 0))
					"props":
						score = (m.get("properties", []) as Array).size()
					"cash":
						if not bool(m.get("bankrupt", false)):
							score = maxi(0, int(m.get("money", 0)))
				if score > best_score:
					best_score = score
					best_pid = m_pid
			if best_pid >= 0 and best_score > 0:
				roles["p%d" % best_pid] = str(ax["label"])
				assigned[best_pid] = true

		for m_v: Variant in members:
			var m: Dictionary = m_v as Dictionary
			var m_pid: int = int(m.get("id", -1))
			if m_pid < 0 or assigned.has(m_pid):
				continue
			var st: Dictionary = _match_stats.get(m_pid, {}) as Dictionary
			var fallback_role: String = "Parceiro de Galpão" if is_team_mode() else "Tropeiro da Estância"
			if int(st.get("builds_made", 0)) > 0:
				fallback_role = "Construtor-Chefe"
			elif int(st.get("rent_collected", 0)) > 0:
				fallback_role = "Barão do Aluguel"
			elif int(st.get("trades_completed", 0)) + int(st.get("auctions_won", 0)) > 0:
				fallback_role = "Negociador de Galpão"
			elif (m.get("properties", []) as Array).size() > 0:
				fallback_role = "Senhor das Escrituras"
			elif not bool(m.get("bankrupt", false)) and int(m.get("money", 0)) > 0:
				fallback_role = "Âncora de Liquidez"
			roles["p%d" % m_pid] = fallback_role
	return roles

func _build_match_analytics(shown_rounds: int) -> Dictionary:
	var nw_hist_copy: Dictionary[int, Array] = {}
	for pid_k: int in _net_worth_history.keys():
		var src_arr: Array = _net_worth_history[pid_k]
		var dst_arr: Array[int] = []
		for v: Variant in src_arr:
			dst_arr.append(int(v))
		nw_hist_copy[pid_k] = dst_arr

	var team_nw_copy: Dictionary[String, Array] = {}
	for t_k: String in _team_net_worth_history.keys():
		var src_t_arr: Array = _team_net_worth_history[t_k]
		var dst_t_arr: Array[int] = []
		for v: Variant in src_t_arr:
			dst_t_arr.append(int(v))
		team_nw_copy[t_k] = dst_t_arr

	var players_meta: Array[Dictionary] = []
	var alive_lowest: Dictionary[int, int] = {}
	var alive_lowest_rounds: Dictionary[int, int] = {}
	for p: Dictionary in players:
		var pid: int = int(p.get("id", -1))
		if pid < 0:
			continue
		var is_bankrupt: bool = bool(p.get("bankrupt", false))
		var tid: int = get_player_team_id(pid)
		var st: Dictionary = _match_stats.get(pid, {}) as Dictionary
		players_meta.append({
			"id": pid,
			"name": _format_public_player_name(p),
			"is_bot": bool(p.get("is_bot", false)),
			"color_hex": str(p.get("color_hex", "")),
			"team_id": tid,
			"team_name": _get_player_team_label(p, tid) if (is_team_mode() and tid >= 0) else "",
			"team_color_hex": str(p.get("team_color_hex", "")) if is_team_mode() else "",
			"net_worth": _compute_individual_net_worth(p),
			"properties_count": (p.get("properties", []) as Array).size(),
			"rent_collected": int(st.get("rent_collected", 0)),
			"bankrupt": is_bankrupt,
			"pawn_id": str(p.get("pawn_id", "cuia"))
		})
		if not is_bankrupt and _lowest_cash_recovered.has(pid):
			alive_lowest[pid] = int(_lowest_cash_recovered[pid])
			alive_lowest_rounds[pid] = int(_lowest_cash_round.get(pid, 0))

	var hr_payer_id: int = int(_highest_rent_paid.get("payer_id", -1))
	var hr_receiver_id: int = int(_highest_rent_paid.get("receiver_id", -1))
	var hr_tile_idx: int = int(_highest_rent_paid.get("tile_idx", -1))
	var hr_payer: Dictionary = _get_player_by_id(hr_payer_id)
	var hr_receiver: Dictionary = _get_player_by_id(hr_receiver_id)
	var hr_tile_name: String = str(tiles[hr_tile_idx].get("name", "")) if (hr_tile_idx >= 0 and hr_tile_idx < tiles.size()) else ""
	var highest_rent_enriched: Dictionary = {
		"amount": int(_highest_rent_paid.get("amount", 0)),
		"payer_id": hr_payer_id,
		"receiver_id": hr_receiver_id,
		"tile_idx": hr_tile_idx,
		"payer_name": _format_public_player_name(hr_payer),
		"receiver_name": _format_public_player_name(hr_receiver),
		"tile_name": hr_tile_name
	}

	var dice_stats_copy: Dictionary[int, int] = {}
	for d_sum: int in range(2, 13):
		dice_stats_copy[d_sum] = int(_dice_roll_frequencies.get(d_sum, 0))

	var mortgage_int_copy: Dictionary[int, int] = {}
	for m_pid: int in _total_mortgage_interest_paid.keys():
		mortgage_int_copy[m_pid] = int(_total_mortgage_interest_paid[m_pid])

	return {
		"net_worth_history": nw_hist_copy,
		"team_net_worth_history": team_nw_copy,
		"rounds_total": shown_rounds,
		"is_team_mode": is_team_mode(),
		"players_meta": players_meta,
		"causos": {
			"highest_rent": highest_rent_enriched,
			"dice_stats": dice_stats_copy,
			"lowest_cash_recovered": alive_lowest,
			"lowest_cash_rounds": alive_lowest_rounds,
			"mortgage_interest": mortgage_int_copy
		},
		"team_roles": _build_team_roles()
	}

func _build_team_rankings() -> Array[Dictionary]:
	if not is_team_mode():
		return []
	var buckets: Dictionary[int, Dictionary] = {}
	for p: Dictionary in players:
		var tid: int = int(p.get("team_id", -1))
		if tid < 0:
			continue
		if not buckets.has(tid):
			buckets[tid] = {
				"team_id": tid,
				"team_name": _get_player_team_label(p, tid),
				"team_color_hex": str(p.get("team_color_hex", "#E9C46A")),
				"alive": false,
				"money": 0,
				"net_worth": 0,
				"properties_count": 0,
				"members": []
			}
		var b: Dictionary = buckets[tid]
		var mem_arr: Array = b["members"]
		var m_lbl: String = "%s [BOT]" % str(p.get("name", "")) if bool(p.get("is_bot", false)) else str(p.get("name", ""))
		mem_arr.append(m_lbl)
		if not bool(p.get("bankrupt", false)):
			b["alive"] = true
			b["money"] = int(p.get("money", 0))
			b["net_worth"] = _compute_player_net_worth(p)
		var pid: int = int(p.get("id", -1))
		if pid >= 0 and int(b["properties_count"]) == 0:
			b["properties_count"] = _get_actor_or_team_properties(pid).size()

	var list: Array[Dictionary] = []
	for tid_k: int in buckets.keys():
		var b: Dictionary = buckets[tid_k]
		var mems: Array[String] = []
		for mv: Variant in (b["members"] as Array):
			mems.append(str(mv))
		b["members_text"] = ", ".join(mems)
		b.erase("members")
		list.append(b)
	list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var a_alive: bool = bool(a.get("alive", false))
		var b_alive: bool = bool(b.get("alive", false))
		if a_alive != b_alive:
			return a_alive
		var a_nw: int = int(a.get("net_worth", 0))
		var b_nw: int = int(b.get("net_worth", 0))
		if a_nw != b_nw:
			return a_nw > b_nw
		return int(a.get("money", 0)) > int(b.get("money", 0))
	)
	return list

func _build_match_awards() -> Array[Dictionary]:
	var awards: Array[Dictionary] = []
	if players.is_empty():
		return awards
	var categories: Array[Dictionary] = [
		{ "key": "rent_collected", "label": "Barão do Aluguel", "suffix": " Pilas recebidos", "currency": true },
		{ "key": "builds_made", "label": "Mestre de Obras", "suffix": " construções", "currency": false },
		{ "key": "trades_completed", "label": "Negociador de Galpão", "suffix": " trocas", "currency": false },
		{ "key": "auctions_won", "label": "Martelo de Ouro", "suffix": " arremates", "currency": false },
		{ "key": "jail_visits", "label": "Freguês do Xadrez", "suffix": " idas ao Xadrez", "currency": false }
	]
	for cat: Dictionary in categories:
		var key_str: String = str(cat["key"])
		var best_val: int = 0
		var best_p: Dictionary = {}
		for p: Dictionary in players:
			var pid: int = int(p.get("id", -1))
			if pid < 0 or not _match_stats.has(pid):
				continue
			var val: int = int((_match_stats[pid] as Dictionary).get(key_str, 0))
			if val > best_val:
				best_val = val
				best_p = p
		if best_val > 0 and not best_p.is_empty():
			var p_disp: String = "%s [BOT]" % str(best_p.get("name", "")) if bool(best_p.get("is_bot", false)) else str(best_p.get("name", ""))
			var val_txt: String = ("P$ %d" % best_val) if bool(cat["currency"]) else ("%d%s" % [best_val, str(cat["suffix"])])
			awards.append({
				"title": str(cat["label"]),
				"player_name": p_disp,
				"value_text": val_txt
			})
	return awards

func send_local_reaction(reaction_id: String) -> void:
	if not _match_active or not GAUDERIO_REACTIONS.has(reaction_id):
		return
	var now_ms: int = Time.get_ticks_msec()
	if now_ms - _last_reaction_sent_msec < 3000:
		return
	_last_reaction_sent_msec = now_ms

	var sender_name: String = "Estanceiro"
	var sender_pid: int = -1
	if _is_online_match():
		sender_pid = _get_local_player_id()
	elif current_player_index >= 0 and current_player_index < players.size():
		sender_pid = int(players[current_player_index].get("id", -1))
	var sp: Dictionary = _get_player_by_id(sender_pid)
	if not sp.is_empty():
		sender_name = str(sp.get("name", "Estanceiro"))

	if _is_online_match() and network != null:
		network.send_reaction(reaction_id)
	if hud != null and hud.has_method("show_player_reaction"):
		hud.call("show_player_reaction", sender_pid, sender_name, reaction_id)
	_play_sfx("reaction")

func send_tactical_ping(tile_idx: int, ping_type: String, explicit_sender_id: int = -1) -> bool:
	if not _match_active or not is_team_mode():
		return false
	var clean_type: String = ping_type.strip_edges().to_lower()
	if not (clean_type in VALID_TACTICAL_PINGS):
		return false
	if tile_idx < 0 or tile_idx >= tiles.size():
		return false

	if _is_network_client() and explicit_sender_id < 0:
		var local_pid: int = _get_local_player_id()
		if not _can_player_send_tactical_ping(local_pid):
			return false
		network.send_tactical_ping_action(tile_idx, clean_type)
		network.emit_local_tactical_ping(local_pid, tile_idx, clean_type)
		return true

	var sender_pid: int = -1
	if explicit_sender_id >= 0:
		sender_pid = explicit_sender_id
	elif _is_online_match():
		sender_pid = _get_local_player_id()
	else:
		if is_local_player_spectator():
			var spec_pid: int = _get_local_spectator_player_id()
			if not _can_player_send_tactical_ping(spec_pid):
				return false
			sender_pid = spec_pid
		if sender_pid < 0 and current_player_index >= 0 and current_player_index < players.size():
			var cur_p: Dictionary = players[current_player_index]
			if not bool(cur_p.get("bankrupt", false)):
				sender_pid = int(cur_p.get("id", -1))
		if sender_pid < 0:
			for p: Dictionary in players:
				if not bool(p.get("bankrupt", false)) and not bool(p.get("is_bot", false)):
					sender_pid = int(p.get("id", -1))
					break

	return _dispatch_tactical_ping_authoritative(sender_pid, tile_idx, clean_type)

func _dispatch_tactical_ping_authoritative(sender_pid: int, tile_idx: int, clean_type: String) -> bool:
	if not _can_player_send_tactical_ping(sender_pid):
		return false
	var sender_team_id: int = get_player_team_id(sender_pid)
	if sender_team_id < 0:
		return false

	var team_list: Array = []
	if _active_team_pings.has(sender_team_id):
		var raw_list: Variant = _active_team_pings[sender_team_id]
		if raw_list is Array:
			for item: Variant in (raw_list as Array):
				if item is Dictionary:
					var entry: Dictionary = item as Dictionary
					if current_round - int(entry.get("round", 0)) <= TACTICAL_PING_BOT_TTL_ROUNDS:
						team_list.append(entry)
	team_list.append({
		"tile_idx": tile_idx,
		"ping_type": clean_type,
		"sender_id": sender_pid,
		"round": current_round
	})
	while team_list.size() > 8:
		team_list.remove_at(0)
	_active_team_pings[sender_team_id] = team_list

	var teams_map: Dictionary[int, int] = _build_player_teams_map()
	var allied_remote_peers: Array[int] = []
	var allowed_team_peers: Array[int] = []
	var deliver_to_local: bool = false
	for p: Dictionary in players:
		var pid: int = int(p.get("id", -1))
		if int(teams_map.get(pid, -1)) != sender_team_id:
			continue
		var p_eligible: bool = (not bool(p.get("bankrupt", false))) or is_player_spectator(pid)
		if not p_eligible:
			continue
		if not bool(p.get("is_bot", false)):
			var p_peer: int = int(p.get("peer_id", 0))
			if _is_online_match():
				if p_peer >= 2:
					if not (p_peer in allowed_team_peers):
						allowed_team_peers.append(p_peer)
					if pid != sender_pid and not (p_peer in allied_remote_peers):
						allied_remote_peers.append(p_peer)
				if p_peer == 1:
					deliver_to_local = true
			else:
				deliver_to_local = true
	if not _is_online_match() and sender_team_id >= 0:
		deliver_to_local = true

	if _is_online_match() and network != null:
		network.send_tactical_ping_to_peers(allied_remote_peers, _active_net_session_id, sender_pid, tile_idx, clean_type, allowed_team_peers)
		if deliver_to_local:
			network.emit_local_tactical_ping(sender_pid, tile_idx, clean_type)
	else:
		if network != null:
			network.emit_local_tactical_ping(sender_pid, tile_idx, clean_type)
		else:
			_on_network_tactical_ping_received(sender_pid, tile_idx, clean_type)
	return true

func _on_network_tactical_ping_received(sender_player_id: int, tile_idx: int, ping_type: String) -> void:
	if not is_team_mode() or tile_idx < 0 or tile_idx >= tiles.size():
		return
	var colors_map: Dictionary[int, Color] = _get_player_colors_map()
	var sender_color: Color = colors_map.get(sender_player_id, Color("#D4A017"))
	if board_view != null and board_view.has_method("spawn_tactical_ping"):
		board_view.spawn_tactical_ping(tile_idx, ping_type, sender_color)
	_play_sfx("reaction")

func _get_active_team_pings_snapshot() -> Dictionary:
	var out: Dictionary = {}
	if not is_team_mode():
		return out
	var teams_to_prune: Array[int] = []
	for team_id: int in _active_team_pings.keys():
		var kept_entries: Array = []
		var out_entries: Array = []
		var raw_list: Variant = _active_team_pings[team_id]
		if raw_list is Array:
			for item: Variant in (raw_list as Array):
				if item is Dictionary:
					var entry: Dictionary = item as Dictionary
					if current_round - int(entry.get("round", 0)) <= TACTICAL_PING_BOT_TTL_ROUNDS:
						kept_entries.append(entry)
						out_entries.append(entry.duplicate(true))
		if kept_entries.is_empty():
			teams_to_prune.append(team_id)
		else:
			_active_team_pings[team_id] = kept_entries
			out[team_id] = out_entries
	for tid: int in teams_to_prune:
		_active_team_pings.erase(tid)
	return out

func save_local_autosave() -> bool:
	if _is_puzzle_mode or _is_online_match() or not _match_active or players.is_empty() or current_state == TurnState.GAME_OVER:
		return false
	var owners_ser: Dictionary = {}
	for k: int in property_owners.keys():
		owners_ser[str(k)] = property_owners[k]
	var builds_ser: Dictionary = {}
	for k: int in property_buildings.keys():
		builds_ser[str(k)] = property_buildings[k]
	var morts_ser: Dictionary = {}
	for k: int in mortgaged_tiles.keys():
		morts_ser[str(k)] = mortgaged_tiles[k]
	var tw_ser: Dictionary = {}
	for k: int in _team_wallets.keys():
		tw_ser[str(k)] = _team_wallets[k]
	var acted_ser: Dictionary = {}
	for k: int in _acted_in_current_round.keys():
		acted_ser[str(k)] = _acted_in_current_round[k]
	var miss_ser: Dictionary = {}
	for k: int in _secret_missions.keys():
		miss_ser[str(k)] = (_secret_missions[k] as Dictionary).duplicate(true)
	var stats_ser: Dictionary = {}
	for k: int in _match_stats.keys():
		stats_ser[str(k)] = (_match_stats[k] as Dictionary).duplicate(true)
	var nw_hist_ser: Dictionary = {}
	for k: int in _net_worth_history.keys():
		nw_hist_ser[str(k)] = (_net_worth_history[k] as Array).duplicate()
	var team_nw_ser: Dictionary = {}
	for k: String in _team_net_worth_history.keys():
		team_nw_ser[k] = (_team_net_worth_history[k] as Array).duplicate()
	var dice_ser: Dictionary = {}
	for k: int in _dice_roll_frequencies.keys():
		dice_ser[str(k)] = _dice_roll_frequencies[k]
	var low_cash_ser: Dictionary = {}
	for k: int in _lowest_cash_recovered.keys():
		low_cash_ser[str(k)] = _lowest_cash_recovered[k]
	var low_round_ser: Dictionary = {}
	for k: int in _lowest_cash_round.keys():
		low_round_ser[str(k)] = _lowest_cash_round[k]
	var mort_int_ser: Dictionary = {}
	for k: int in _total_mortgage_interest_paid.keys():
		mort_int_ser[str(k)] = _total_mortgage_interest_paid[k]

	var payload: Dictionary = {
		"version": 1,
		"saved_at": Time.get_datetime_string_from_system(false, true),
		"players": players.duplicate(true),
		"property_owners": owners_ser,
		"property_buildings": builds_ser,
		"mortgaged_tiles": morts_ser,
		"mortgaged_properties_rounds": _serialize_mortgage_rounds(),
		"pending_foreclosure_tiles": _pending_foreclosure_tiles.duplicate(),
		"bank_houses_left": bank_houses_left,
		"bank_hotels_left": bank_hotels_left,
		"current_player_index": current_player_index,
		"current_state": int(current_state),
		"doubles_count": doubles_count,
		"current_round": current_round,
		"acted_in_current_round": acted_ser,
		"game_rules_mode": _game_rules_mode,
		"seasons_enabled": _seasons_enabled,
		"current_season_index": _current_season_index,
		"round_limit": _round_limit,
		"net_worth_goal": _net_worth_goal,
		"monopoly_goal": _monopoly_goal,
		"dynamic_initial_draft": _dynamic_initial_draft,
		"dynamic_secret_missions": _dynamic_secret_missions,
		"dynamic_options": _dynamic_options.duplicate(true),
		"house_rules": _house_rules.duplicate(true),
		"team_mode": _team_mode,
		"team_wallets": tw_ser,
		"rent_waiver_pacts": _rent_waiver_pacts.duplicate(true),
		"secret_missions": miss_ser,
		"match_stats": stats_ser,
		"net_worth_history": nw_hist_ser,
		"team_net_worth_history": team_nw_ser,
		"highest_rent_paid": _highest_rent_paid.duplicate(true),
		"dice_roll_frequencies": dice_ser,
		"lowest_cash_recovered": low_cash_ser,
		"lowest_cash_round": low_round_ser,
		"total_mortgage_interest_paid": mort_int_ser,
		"last_snapshot_round": _last_snapshot_round,
		"last_tile_summary": _last_tile_summary,
		"last_creditor_id": _last_creditor_id,
		"has_extra_roll": _has_extra_roll,
		"last_dice_sum": _last_dice_sum,
		"pending_rent_charge": _pending_rent_charge.duplicate(true),
		"spectator_players": _spectator_players.duplicate()
	}
	var f: FileAccess = FileAccess.open(autosave_file_path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(payload))
	f.close()
	return true

func clear_local_autosave() -> void:
	_autosave_service.clear_autosave(autosave_file_path)

func has_local_autosave() -> bool:
	return not get_autosave_summary().is_empty()

func get_autosave_summary() -> Dictionary:
	if not FileAccess.file_exists(autosave_file_path):
		return {}
	var raw_txt: String = FileAccess.get_file_as_string(autosave_file_path)
	if raw_txt.strip_edges() == "":
		return {}
	var parsed: Variant = JSON.parse_string(raw_txt)
	if not (parsed is Dictionary):
		return {}
	var d: Dictionary = parsed
	var raw_p: Variant = d.get("players", [])
	if not (raw_p is Array) or (raw_p as Array).is_empty():
		return {}
	return {
		"exists": true,
		"round": maxi(1, int(d.get("current_round", 1))),
		"players_count": (raw_p as Array).size(),
		"rules_mode": str(d.get("game_rules_mode", "dynamic")),
		"team_mode": str(d.get("team_mode", "ffa")),
		"saved_at": str(d.get("saved_at", ""))
	}

func resume_local_autosave() -> bool:
	if _is_online_match() or not FileAccess.file_exists(autosave_file_path):
		return false
	var raw_txt: String = FileAccess.get_file_as_string(autosave_file_path)
	var parsed: Variant = JSON.parse_string(raw_txt)
	if not (parsed is Dictionary):
		return false
	var data: Dictionary = parsed

	_reset_match_state()
	var raw_players: Variant = data.get("players", [])
	if not (raw_players is Array) or (raw_players as Array).is_empty():
		return false
	for p_item: Variant in (raw_players as Array):
		if p_item is Dictionary:
			var pd: Dictionary = (p_item as Dictionary).duplicate(true)
			var clean_props: Array[int] = []
			for tid_v: Variant in (pd.get("properties", []) as Array):
				clean_props.append(int(tid_v))
			pd["properties"] = clean_props
			pd["id"] = int(pd.get("id", 0))
			pd["peer_id"] = int(pd.get("peer_id", 0))
			pd["money"] = int(pd.get("money", 0))
			pd["position"] = int(pd.get("position", 0))
			pd["jail_turns"] = int(pd.get("jail_turns", 0))
			pd["jail_free_cards"] = int(pd.get("jail_free_cards", 0))
			pd["passes_porteira"] = int(pd.get("passes_porteira", 0))
			pd["team_id"] = int(pd.get("team_id", -1))
			players.append(pd)

	var raw_owners: Variant = data.get("property_owners", {})
	if raw_owners is Dictionary:
		for k: Variant in (raw_owners as Dictionary).keys():
			property_owners[int(k)] = int((raw_owners as Dictionary)[k])
	var raw_blds: Variant = data.get("property_buildings", {})
	if raw_blds is Dictionary:
		for k: Variant in (raw_blds as Dictionary).keys():
			property_buildings[int(k)] = int((raw_blds as Dictionary)[k])
	var raw_morts: Variant = data.get("mortgaged_tiles", {})
	if raw_morts is Dictionary:
		for k: Variant in (raw_morts as Dictionary).keys():
			mortgaged_tiles[int(k)] = bool((raw_morts as Dictionary)[k])
	_load_mortgage_rounds(data)
	var raw_tw: Variant = data.get("team_wallets", {})
	if raw_tw is Dictionary:
		for k: Variant in (raw_tw as Dictionary).keys():
			_team_wallets[int(k)] = int((raw_tw as Dictionary)[k])
	var raw_acted: Variant = data.get("acted_in_current_round", {})
	if raw_acted is Dictionary:
		for k: Variant in (raw_acted as Dictionary).keys():
			_acted_in_current_round[int(k)] = bool((raw_acted as Dictionary)[k])
	var raw_miss: Variant = data.get("secret_missions", {})
	if raw_miss is Dictionary:
		for k: Variant in (raw_miss as Dictionary).keys():
			if (raw_miss as Dictionary)[k] is Dictionary:
				_secret_missions[int(k)] = ((raw_miss as Dictionary)[k] as Dictionary).duplicate(true)
	var raw_stats: Variant = data.get("match_stats", {})
	if raw_stats is Dictionary:
		for k: Variant in (raw_stats as Dictionary).keys():
			if (raw_stats as Dictionary)[k] is Dictionary:
				_match_stats[int(k)] = ((raw_stats as Dictionary)[k] as Dictionary).duplicate(true)

	bank_houses_left = int(data.get("bank_houses_left", 32))
	bank_hotels_left = int(data.get("bank_hotels_left", 12))
	current_player_index = clampi(int(data.get("current_player_index", 0)), 0, maxi(0, players.size() - 1))
	current_state = int(data.get("current_state", int(TurnState.WAITING_ROLL))) as TurnState
	if current_state == TurnState.MOVING or current_state == TurnState.GAME_OVER:
		current_state = TurnState.WAITING_ROLL
	doubles_count = int(data.get("doubles_count", 0))
	current_round = maxi(1, int(data.get("current_round", 1)))
	_game_rules_mode = str(data.get("game_rules_mode", "dynamic"))
	_seasons_enabled = bool(data.get("seasons_enabled", false))
	_current_season_index = posmod(int(data.get("current_season_index", 0)), SEASON_ORDER.size())
	_round_limit = int(data.get("round_limit", 0))
	_net_worth_goal = int(data.get("net_worth_goal", 0))
	_monopoly_goal = int(data.get("monopoly_goal", 0))
	_dynamic_initial_draft = bool(data.get("dynamic_initial_draft", false))
	_dynamic_secret_missions = bool(data.get("dynamic_secret_missions", false))
	var raw_dyn: Variant = data.get("dynamic_options", {})
	if raw_dyn is Dictionary:
		set_dynamic_options(raw_dyn as Dictionary)
	var raw_hr: Variant = data.get("house_rules", {})
	if raw_hr is Dictionary:
		set_house_rules(raw_hr as Dictionary)
	_team_mode = str(data.get("team_mode", "ffa"))
	_rent_waiver_pacts.clear()
	var raw_pacts: Variant = data.get("rent_waiver_pacts", [])
	if raw_pacts is Array:
		for p_item: Variant in (raw_pacts as Array):
			if p_item is Dictionary:
				_rent_waiver_pacts.append((p_item as Dictionary).duplicate(true))
	_net_worth_history.clear()
	var raw_hist: Variant = data.get("net_worth_history", {})
	if raw_hist is Dictionary:
		for k: Variant in (raw_hist as Dictionary).keys():
			var vals_arr: Variant = (raw_hist as Dictionary)[k]
			if vals_arr is Array:
				var clean_nw: Array[int] = []
				for v: Variant in (vals_arr as Array):
					clean_nw.append(int(v))
				_net_worth_history[int(k)] = clean_nw
	elif raw_hist is Array:
		for h_item: Variant in (raw_hist as Array):
			if h_item is Dictionary:
				var vals_var: Variant = (h_item as Dictionary).get("values", {})
				if vals_var is Dictionary:
					for pid_k: Variant in (vals_var as Dictionary).keys():
						var pid_i: int = int(pid_k)
						if not _net_worth_history.has(pid_i):
							var init_nw: Array[int] = []
							_net_worth_history[pid_i] = init_nw
						(_net_worth_history[pid_i] as Array).append(int((vals_var as Dictionary)[pid_k]))

	_team_net_worth_history.clear()
	var raw_team_hist: Variant = data.get("team_net_worth_history", {})
	if raw_team_hist is Dictionary:
		for k: Variant in (raw_team_hist as Dictionary).keys():
			var vals_arr: Variant = (raw_team_hist as Dictionary)[k]
			if vals_arr is Array:
				var clean_tnw: Array[int] = []
				for v: Variant in (vals_arr as Array):
					clean_tnw.append(int(v))
				_team_net_worth_history[str(k)] = clean_tnw

	var raw_hrp: Variant = data.get("highest_rent_paid", {})
	if raw_hrp is Dictionary:
		var hrp_d: Dictionary = raw_hrp as Dictionary
		_highest_rent_paid = {
			"amount": int(hrp_d.get("amount", 0)),
			"payer_id": int(hrp_d.get("payer_id", -1)),
			"receiver_id": int(hrp_d.get("receiver_id", -1)),
			"tile_idx": int(hrp_d.get("tile_idx", -1))
		}
	else:
		_highest_rent_paid = {"amount": 0, "payer_id": -1, "receiver_id": -1, "tile_idx": -1}

	_dice_roll_frequencies.clear()
	for d_sum: int in range(2, 13):
		_dice_roll_frequencies[d_sum] = 0
	var raw_dice: Variant = data.get("dice_roll_frequencies", {})
	if raw_dice is Dictionary:
		for k: Variant in (raw_dice as Dictionary).keys():
			var d_key: int = int(k)
			if d_key >= 2 and d_key <= 12:
				_dice_roll_frequencies[d_key] = int((raw_dice as Dictionary)[k])

	_lowest_cash_recovered.clear()
	var raw_lc: Variant = data.get("lowest_cash_recovered", {})
	if raw_lc is Dictionary:
		for k: Variant in (raw_lc as Dictionary).keys():
			_lowest_cash_recovered[int(k)] = int((raw_lc as Dictionary)[k])

	_lowest_cash_round.clear()
	var raw_lcr: Variant = data.get("lowest_cash_round", {})
	if raw_lcr is Dictionary:
		for k: Variant in (raw_lcr as Dictionary).keys():
			_lowest_cash_round[int(k)] = int((raw_lcr as Dictionary)[k])

	_total_mortgage_interest_paid.clear()
	var raw_mi: Variant = data.get("total_mortgage_interest_paid", {})
	if raw_mi is Dictionary:
		for k: Variant in (raw_mi as Dictionary).keys():
			_total_mortgage_interest_paid[int(k)] = int((raw_mi as Dictionary)[k])

	_last_snapshot_round = int(data.get("last_snapshot_round", -1))
	_last_tile_summary = str(data.get("last_tile_summary", "Partida retomada"))
	_last_creditor_id = int(data.get("last_creditor_id", -1))
	_has_extra_roll = bool(data.get("has_extra_roll", false))
	_last_dice_sum = int(data.get("last_dice_sum", 0))
	var raw_prc: Variant = data.get("pending_rent_charge", {})
	if raw_prc is Dictionary:
		_pending_rent_charge = (raw_prc as Dictionary).duplicate(true)
	else:
		_pending_rent_charge.clear()
	_spectator_players.clear()
	var raw_specs: Variant = data.get("spectator_players", [])
	if raw_specs is Array:
		for sp_v: Variant in (raw_specs as Array):
			var sp_id: int = int(sp_v)
			if sp_id >= 0 and not (sp_id in _spectator_players):
				_spectator_players.append(sp_id)

	_match_active = true
	_match_session_token += 1
	_bot_turn_token += 1
	_reset_chance_deck()
	var is_headless_run: bool = DisplayServer.get_name() == "headless"
	if not is_headless_run and match_loading_overlay != null:
		match_loading_overlay.show_loading("RETOMANDO PARTIDA", "Reconstruindo estância e escrituras salvas...")
	if setup_screen != null:
		setup_screen.close_screen()
	if hud != null:
		hud.clear_log()
		hud.hide_all_modals()
		hud.set_match_ui_visible(true)
	if board_view != null:
		board_view.cancel_animations()
		if not board_view.is_board_built():
			board_view.build_board(tiles)
		board_view.set_rendering_active(true)
		if hud != null:
			board_view.set_viewport_rect(hud.get_board_viewport_rect())
		board_view.setup_tokens(players)
		_sync_board_visuals()
	if sound_manager != null:
		sound_manager.set_ambient_season(get_current_season_id())
	_log_both("Partida salva retomada! Rodada %d • Vez de %s." % [current_round, str(players[current_player_index].get("name", "Estanceiro"))])
	_sync_hud()
	if not is_headless_run and match_loading_overlay != null:
		match_loading_overlay.set_progress(1.0, "Partida retomada com sucesso!")
		call_deferred("_hide_loading_overlay_deferred")
	call_deferred("_maybe_start_bot_turn")
	return true

func _hide_loading_overlay_deferred() -> void:
	if match_loading_overlay != null and is_instance_valid(match_loading_overlay):
		match_loading_overlay.hide_loading()
