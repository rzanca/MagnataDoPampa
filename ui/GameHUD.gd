extends CanvasLayer

signal roll_pressed
signal buy_pressed
signal decline_buy_pressed
signal bail_pressed
signal use_jail_card_pressed
signal property_selected(tile_index: int)
signal build_pressed(tile_index: int)
signal sell_building_pressed(tile_index: int)
signal mortgage_pressed(tile_index: int)
signal build_cart_applied(target_levels: Dictionary)
signal end_turn_pressed
signal trade_executed(target_id: int, offer_tile: int, request_tile: int, cash_delta: int, rent_waiver_rounds: int)
signal trade_multi_executed(target_id: int, offer_tiles: Array[int], request_tiles: Array[int], cash_delta: int, rent_waiver_rounds: int, offer_passes: int, request_passes: int)
signal trade_offer_responded(offer_id: int, accepted: bool)
signal auction_bid_submitted(bid_amount: int)
signal auction_pass_submitted
signal auction_owned_requested(tile_index: int)
signal leave_to_bot_requested
signal forfeit_match_requested
signal menu_requested
signal restart_match_requested
signal quit_game_requested
signal trophies_requested
signal camera_toggle_requested
signal camera_follow_toggle_requested
signal camera_reset_requested
signal camera_zoom_in_requested
signal camera_zoom_out_requested
signal camera_rotate_left_requested
signal camera_rotate_right_requested
signal inspect_tile_requested(tile_index: int)
signal player_inspected(player_id: int)
signal board_layout_updated(board_rect: Rect2)
signal settings_updated(settings_data: Dictionary)
signal chance_card_dismissed
signal reaction_selected(reaction_id: String)
signal tactical_ping_requested(tile_idx: int, ping_type: String)
signal use_passe_porteira_pressed
signal pay_pending_rent_pressed
signal spectator_camera_focus_requested(player_id: int)
signal spectator_leave_requested
signal puzzle_restart_requested

const UIStyleTokens = preload("res://ui/shared/UIStyleTokens.gd")
const PlatformProfileAdapter = preload("res://ui/shared/PlatformProfileAdapter.gd")
const TradeAndAuctionHelper = preload("res://ui/shared/TradeAndAuctionHelper.gd")
const ConstructionCartHelper = preload("res://ui/shared/ConstructionCartHelper.gd")
const MobileIconFactory = preload("res://ui/shared/MobileIconFactory.gd")
const DeedDetailModalControllerClass = preload("res://ui/modals/DeedDetailModalController.gd")
const TradeModalControllerClass = preload("res://ui/modals/TradeModalController.gd")
const VictoryModalControllerClass = preload("res://ui/modals/VictoryModalController.gd")

var _deed_modal_ctrl: DeedDetailModalControllerClass = DeedDetailModalControllerClass.new()
var _trade_modal_ctrl: TradeModalControllerClass = TradeModalControllerClass.new()
var _victory_modal_ctrl: VictoryModalControllerClass = VictoryModalControllerClass.new()
const FloatingTextSpawner = preload("res://ui/shared/FloatingTextSpawner.gd")
const NetWorthGraphClass = preload("res://ui/shared/NetWorthGraph.gd")
const PuzzleScenarioClass = preload("res://core/PuzzleScenarioResource.gd")

const STATUS_BG_DEFAULT: Color = Color(UIStyleTokens.BG_STATUS_DEFAULT)
const STATUS_BORDER_DEFAULT: Color = Color(UIStyleTokens.BORDER_GOLD)

const TAB_PLAYERS: int = 0
const TAB_LOG: int = 1

var _profile_adapter: RefCounted = null
var _is_touch_mode: bool = false
var _bold_font: SystemFont = null
var _pawn_textures: Dictionary[String, Texture2D] = {}
var _feedback_tween: Tween = null

# Raiz de HUD da partida + Camada de Modais (acima do SetupScreen)
var _hud_root: Control
var _modal_layer: CanvasLayer

# Barra flutuante sobre o tabuleiro + Toast não-bloqueante de eventos
var _board_quick_bar: PanelContainer
var _btn_camera: Button
var _btn_cam_follow: Button
var _btn_cam_reset: Button
var _btn_cam_rot_left: Button
var _btn_cam_rot_right: Button
var _btn_zoom_out: Button
var _btn_zoom_in: Button
var _btn_help: Button
var _btn_settings: Button
var _btn_sound: Button
var _btn_pause: Button
var _toast_panel: PanelContainer
var _toast_style: StyleBoxFlat
var _toast_title_label: Label
var _toast_detail_label: Label
var _toast_tween: Tween = null
var _floating_spawner: Control = null
var _cached_cam_follow: bool = true

# Painel Lateral Direito Responsivo
var _side_panel: PanelContainer
var _status_card: PanelContainer
var _status_card_style: StyleBoxFlat
var _hero_accent_style: StyleBoxFlat
var _hero_avatar_frame_style: StyleBoxFlat
var _hero_avatar_tex: TextureRect
var _hero_name_label: Label
var _hero_money_label: Label
var _hero_phase_badge_style: StyleBoxFlat
var _hero_phase_label: Label
var _hero_pawn_name_label: Label
var _round_badge: PanelContainer
var _round_badge_style: StyleBoxFlat
var _round_label: Label
var _bank_label: Label
var _tile_info_label: Label
var _mission_bar: PanelContainer
var _mission_bar_style: StyleBoxFlat
var _mission_label: Label

# Abas centrais (Estanceiros | Diário)
var _active_tab: int = TAB_PLAYERS
var _tab_buttons: Array[Button] = []
var _tab_panels: Array[Control] = []
var _players_box: VBoxContainer
var _ticker_panel: PanelContainer
var _ticker_scroll: ScrollContainer
var _ticker_hdr_label: Label
var _ticker_label: Label
var _log_label: Label
var _log_scroll: ScrollContainer
var _log_entries: Array[Dictionary] = []
var _log_filter: String = "all"
var _log_filter_btns: Dictionary[String, Button] = {}
var _cached_active_pid: int = -1
var _cached_season_info: Dictionary = {}
var _cached_fim_de_safra: Dictionary = {}
var _fds_banner: PanelContainer = null
var _fds_label: Label = null

# Dock Contextual Inferior
var _dock_card: PanelContainer
var _bot_banner: PanelContainer
var _bot_banner_label: Label
var _human_dock_vbox: VBoxContainer
var _jail_row: HBoxContainer
var _btn_bail: Button
var _btn_jail_card: Button
var _primary_action_row: HBoxContainer
var _btn_roll: Button
var _btn_buy: Button
var _btn_decline: Button
var _btn_end_turn: Button
var _secondary_action_row: HBoxContainer
var _btn_trade_open: Button
var _btn_cart_open: Button
var _btn_deeds_jump: Button

# Modais dedicados (layer 20)
var _deed_overlay: Control
var _deed_card: PanelContainer
var _deed_card_style: StyleBoxFlat
var _deed_drag_pill_row: HBoxContainer
var _deed_scroll: ScrollContainer
var _deed_banner: PanelContainer
var _deed_banner_hatch_rect: TextureRect
var _deed_close_top_btn: Button
var _deed_title_label: Label
var _deed_banner_title_label: Label
var _deed_group_label: Label
var _deed_mortgage_banner: PanelContainer
var _deed_mortgage_hatch_rect: TextureRect
var _deed_mortgage_banner_label: Label
var _deed_mortgage_hatch_tex: ImageTexture = null
var _deed_header_info_row: HBoxContainer
var _deed_owner_header_label: Label
var _deed_header_art_frame: PanelContainer
var _deed_header_art: TextureRect
var _deed_kpi_row: HBoxContainer
var _deed_kpi_price_val: Label
var _deed_kpi_rent_title: Label
var _deed_kpi_rent_val: Label
var _deed_kpi_group_val: Label
var _deed_sim_container: VBoxContainer
var _deed_sim_header_row: HBoxContainer
var _deed_sim_grid: GridContainer
var _deed_sim_buttons: Array[Button] = []
var _deed_sim_info_box: PanelContainer
var _deed_sim_rent_label: Label
var _deed_sim_cost_label: Label
var _deed_sim_roi_label: Label
var _deed_sim_note_label: Label
var _deed_sim_levels: Array[Dictionary] = []
var _deed_sim_selected_level: int = 0
var _deed_sim_is_mortgaged: bool = false
var _deed_sim_has_monopoly: bool = false
var _deed_body_box: VBoxContainer
var _deed_details_box: VBoxContainer
var _deed_body_art: TextureRect
var _deed_secondary_actions_grid: GridContainer
var _deed_sell_btn: Button
var _deed_cart_btn: Button
var _deed_auction_btn: Button
var _deed_state_pills_row: HFlowContainer = null
var _deed_pending_confirm_action: String = ""
var _deed_confirm_deadline_ms: int = 0
var _deed_footer_panel: PanelContainer
var _deed_footer_vbox: VBoxContainer
var _deed_footer_top_row: HBoxContainer
var _deed_footer_sub_row: HBoxContainer
var _deed_primary_btn: Button
var _deed_primary_mode: String = ""
var _deed_mortgage_btn: Button
var _deed_trade_action_btn: Button
var _deed_trade_action_mode: String = ""
var _deed_open_tile_idx: int = -1
var _deed_trade_target_id: int = -1
var _deed_trade_tile_idx: int = -1
var _deed_cart_group: String = ""
var _tactical_ping_panel: PanelContainer = null
var _tactical_ping_title_label: Label = null
var _tactical_ping_buttons: Dictionary[String, Button] = {}
var _tactical_ping_toast_panel: PanelContainer = null
var _tactical_ping_toast_label: Label = null
var _tactical_ping_toast_tween: Tween = null

var _cart_overlay: Control
var _cart_card: PanelContainer
var _cart_scroll: ScrollContainer
var _cart_list_box: VBoxContainer
var _cart_summary_label: Label
var _cart_bank_label: Label
var _cart_confirm_btn: Button
var _cart_draft_levels: Dictionary[int, int] = {}
var _cart_focus_group: String = ""

var _trade_overlay: Control
var _trade_shell_margin: MarginContainer
var _trade_card: PanelContainer
var _trade_card_style: StyleBoxFlat
var _trade_drag_pill_row: HBoxContainer
var _trade_close_top_btn: Button
var _trade_ally_header_pill: PanelContainer
var _trade_target_select: OptionButton
var _trade_offer_title_label: Label
var _trade_request_title_label: Label
var _trade_offer_total_label: Label
var _trade_request_total_label: Label
var _trade_offer_lots_box: VBoxContainer
var _trade_request_lots_box: VBoxContainer
var _trade_offer_cash_box: VBoxContainer
var _trade_request_cash_box: VBoxContainer
var _trade_offer_cash_label: Label
var _trade_request_cash_label: Label
var _trade_offer_cash_input: LineEdit
var _trade_request_cash_input: LineEdit
var _trade_offer_step_grid: GridContainer
var _trade_request_step_grid: GridContainer
var _trade_offer_step_btns: Array[Button] = []
var _trade_request_step_btns: Array[Button] = []
var _trade_ally_wallet_panel: PanelContainer
var _trade_waiver_btn: Button
var _trade_balance_summary_label: Label
var _trade_balance_equalize_btn: Button
var _trade_balance_pill: PanelContainer
var _trade_balance_pill_style: StyleBoxFlat
var _trade_balance_pill_label: Label
var _trade_balance_center_zone_style: StyleBoxFlat
var _trade_balance_needle: Panel
var _trade_balance_diff_label: Label
var _trade_summary_label: Label
var _trade_shortcut_hint_label: Label
var _trade_cancel_btn: Button
var _trade_confirm_btn: Button
var _trade_selected_offer_tiles: Array[int] = []
var _trade_selected_request_tiles: Array[int] = []
var _trade_offer_cash: int = 0
var _trade_request_cash: int = 0
var _trade_cash_value: int = 0
var _trade_offer_passes: int = 0
var _trade_request_passes: int = 0
var _trade_offer_passes_box: VBoxContainer = null
var _trade_request_passes_box: VBoxContainer = null
var _trade_offer_passes_label: Label = null
var _trade_request_passes_label: Label = null
var _trade_offer_passes_minus_btn: Button = null
var _trade_offer_passes_plus_btn: Button = null
var _trade_request_passes_minus_btn: Button = null
var _trade_request_passes_plus_btn: Button = null
var _trade_waiver_enabled: bool = false
var _updating_trade_cash_inputs: bool = false

var _trade_confirm_overlay: Control
var _trade_confirm_card: PanelContainer
var _trade_confirm_title_label: Label
var _trade_confirm_parity_row: HBoxContainer
var _trade_confirm_parity_pill: PanelContainer
var _trade_confirm_parity_style: StyleBoxFlat
var _trade_confirm_parity_label: Label
var _trade_confirm_gives_label: Label
var _trade_confirm_receives_label: Label
var _trade_confirm_pact_label: Label
var _trade_confirm_offer_id: int = -1

var _auction_overlay: Control
var _auction_shell_margin: MarginContainer
var _auction_card: PanelContainer
var _auction_banner: PanelContainer
var _auction_title_label: Label
var _auction_meta_label: Label
var _auction_clock_panel: PanelContainer
var _auction_clock_style: StyleBoxFlat
var _auction_clock_label: Label
var _auction_clock_bar: ProgressBar
var _auction_clock_bar_fill: StyleBoxFlat
var _auction_bid_label: Label
var _auction_turn_label: Label
var _auction_actions_grid: GridContainer
var _auction_btn_20: Button
var _auction_btn_50: Button
var _auction_btn_100: Button
var _auction_btn_pass: Button
var _auction_min_next_val: int = 0
var _auction_cur_bid_val: int = 0
var _auction_quick_vals: Array[int] = [20, 50, 100]
var _auction_last_local_pid: int = -1
var _auction_last_is_online: bool = false
var _auction_has_viewer_ctx: bool = false

var _pause_overlay: Control
var _pause_restart_btn: Button
var _pause_bot_leave_btn: Button
var _pause_forfeit_btn: Button
var _pause_menu_btn: Button
var _pause_quit_btn: Button
var _help_overlay: Control
var _help_card: PanelContainer
var _trophies_overlay: Control
var _trophies_card: PanelContainer
var _trophies_list_box: VBoxContainer
var _trophies_summary_label: Label
var _tutorial_overlay: Control
var _tutorial_card: PanelContainer
var _tutorial_step_label: Label
var _tutorial_title_label: Label
var _tutorial_body_label: Label
var _tutorial_icon_tex: TextureRect
var _tutorial_prev_btn: Button
var _tutorial_next_btn: Button
var _tutorial_step_idx: int = 0

var _victory_overlay: Control
var _victory_card: PanelContainer = null
var _victory_card_style: StyleBoxFlat = null
var _victory_shell: Control = null
var _victory_scroll: ScrollContainer = null
var _victory_banner: PanelContainer
var _victory_title_label: Label
var _victory_subtitle_label: Label
var _victory_net_worth_label: Label = null
var _victory_pawn_frame: PanelContainer
var _victory_pawn_tex: TextureRect
var _victory_pawn_name_label: Label
var _victory_podium_grid: GridContainer = null
var _victory_roles_box: VBoxContainer = null
var _victory_graph: Control = null
var _victory_causos_grid: GridContainer = null
var _victory_awards_box: VBoxContainer = null
var _victory_table_rows_box: VBoxContainer = null
var _victory_stats_box: VBoxContainer
var _victory_replay_btn: Button
var _victory_export_btn: Button = null
var _victory_menu_btn: Button = null
var _victory_built_mobile: bool = false
var _victory_toast_panel: PanelContainer = null
var _victory_toast_label: Label = null
var _victory_toast_tween: Tween = null
var _victory_export_busy: bool = false
var _last_victory_info: Dictionary = {}
var _last_victory_analytics: Dictionary = {}
var _brand_banner_tex: Texture2D = null
var _brand_emblem_tex: Texture2D = null
var _trophy_textures: Dictionary[String, Texture2D] = {}
var _help_scroll: ScrollContainer = null
var _trophies_scroll: ScrollContainer = null
var _transition_overlay: Control = null
var _transition_title_lbl: Label = null
var _transition_sub_lbl: Label = null

# Estado de identidade Multiplayer P2P (ENet LAN / WebRTC Web)
var _net_is_online: bool = false
var _net_is_host: bool = false
var _net_local_peer_id: int = 0
var _net_local_player_id: int = -1
var _net_wait_text: String = ""
var _net_transport_label: String = "ONLINE"
var _net_room_code: String = ""
var _net_identity_bar: PanelContainer
var _net_identity_style: StyleBoxFlat
var _net_identity_label: Label
var _net_ping_ms: int = -1
var _net_ping_label: Label = null
var _btn_reaction_toggle: Button = null
var _reaction_strip_panel: PanelContainer = null

var _chance_overlay: Control
var _chance_card: PanelContainer
var _chance_player_label: Label
var _chance_effect_badge: PanelContainer
var _chance_effect_badge_style: StyleBoxFlat
var _chance_effect_label: Label
var _chance_text_label: Label
var _chance_hint_label: Label
var _chance_close_btn: Button
var _chance_anim_tween: Tween = null
var _chance_timer_token: int = 0
var _chance_is_active: bool = false

var _portfolio_overlay: Control
var _portfolio_card: PanelContainer
var _portfolio_scroll: ScrollContainer
var _portfolio_banner: PanelContainer
var _portfolio_avatar_frame: PanelContainer
var _portfolio_avatar_tex: TextureRect
var _portfolio_name_label: Label
var _portfolio_meta_label: Label
var _portfolio_money_label: Label
var _portfolio_monopoly_wrap: VBoxContainer
var _portfolio_monopoly_box: HFlowContainer
var _portfolio_list_box: VBoxContainer
var _portfolio_empty_label: Label
var _portfolio_cart_btn: Button
var _portfolio_debt_banner: PanelContainer
var _portfolio_debt_label: Label
var _portfolio_passes_badge: PanelContainer = null
var _portfolio_passes_label: Label = null
var _portfolio_filter_btns: Dictionary[String, Button] = {}
var _portfolio_filter: String = "all"
var _portfolio_open_pid: int = -1
var _portfolio_last_info: Dictionary = {}

var _passe_prompt_panel: PanelContainer = null
var _passe_prompt_summary_label: Label = null
var _passe_prompt_use_btn: Button = null
var _passe_prompt_pay_btn: Button = null
var _passe_prompt_layout_bound: bool = false

var _settings_overlay: Control
var _settings_target_row: HBoxContainer
var _settings_target_select: OptionButton
var _settings_mode_btns: Dictionary[String, Button] = {}
var _settings_dur_btns: Dictionary[String, Button] = {}
var _settings_dur_row_box: VBoxContainer
var _settings_bot_speed_btns: Dictionary[String, Button] = {}
var _settings_cam_follow_btns: Dictionary[String, Button] = {}
var _settings_scale_btns: Dictionary[String, Button] = {}
var _settings_toast_btns: Dictionary[String, Button] = {}
var _settings_audio_btns: Dictionary[String, Button] = {}
var _settings_volume_btns: Dictionary[String, Button] = {}
var _settings_step_sfx_btns: Dictionary[String, Button] = {}
var _settings_ambient_btns: Dictionary[String, Button] = {}
var _settings_ambient_vol_btns: Dictionary[String, Button] = {}
var _settings_display_btns: Dictionary[String, Button] = {}
var _settings_res_btns: Dictionary[String, Button] = {}
var _settings_quality_btns: Dictionary[String, Button] = {}
var _settings_intro_btns: Dictionary[String, Button] = {}
var _settings_res_row_box: VBoxContainer
var _settings_note_label: Label
var _settings_card: PanelContainer
var _settings_scroll: ScrollContainer
var _settings_target_key: String = "global"
var _comfort_text_scale: float = 1.0
var _show_event_toasts: bool = true
var _prefs_cache: Dictionary = {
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
	"player_chance_overrides": {}
}

# Cache de estado da UI
var _cached_players: Array[Dictionary] = []
var _cached_current_idx: int = 0
var _cached_tiles: Array[Dictionary] = []
var _cached_player_colors: Dictionary[int, Color] = {}
var _cached_owned_options: Array[Dictionary] = []
var _cached_selected_tile: int = -1
var _cached_owners_map: Dictionary[int, int] = {}
var _cached_buildings_map: Dictionary[int, int] = {}
var _cached_mortgaged_map: Dictionary[int, bool] = {}
var _cached_tradable_map: Dictionary[int, bool] = {}
var _cached_houses_left: int = 32
var _cached_hotels_left: int = 12
var _cached_is_bot_turn: bool = false
var _cached_is_2d_cam: bool = false
var _cached_is_team_mode: bool = false
var _cached_is_dynamic_mode: bool = false
var _cached_can_use_passe_porteira: bool = false
var _cached_pending_rent: Dictionary = {}
var _cached_passes_by_pid: Dictionary[int, int] = {}
var _cached_player_teams_by_pid: Dictionary[int, int] = {}
var _cached_spectators: Array[int] = []
var _cached_is_local_spectator: bool = false
var _cached_spectator_team_name: String = ""
var _cached_spectator_allies: Array[Dictionary] = []
var _cached_turn_state: int = 0
var _cached_active_turn_pid: int = -1
var _cached_turn_round: int = 1
var _cached_current_tile_index: int = 0
var _cached_current_tile_type: String = ""
var _cached_current_tile_owner_id: int = -1
var _cached_current_tile_name: String = ""
var _cached_active_turn_name: String = ""
var _cached_match_active: bool = true

# T7: Painel de Status da Mesa (Rodada, Estação, Casas, Hotéis, Próximo Evento)
var _status_strip_panel: PanelContainer = null
var _status_round_label: Label = null
var _status_season_label: Label = null
var _status_houses_label: Label = null
var _status_hotels_label: Label = null
var _status_next_event_label: Label = null

# T6: Painel Estratégico Expansível
var _strategic_panel: PanelContainer = null
var _strategic_toggle_btn: Button = null
var _strategic_body: VBoxContainer = null
var _strategic_summary_label: Label = null
var _strategic_networth_box: VBoxContainer = null
var _strategic_table_label: Label = null
var _strategic_objectives_box: VBoxContainer = null
var _strategic_expanded: bool = false
var _cached_max_houses_bank: int = 32
var _cached_max_hotels_bank: int = 12
var _cached_unmortgage_rate: float = 0.1
var _cached_free_lots: int = 0
var _cached_mortgaged_total: int = 0
var _cached_next_auction_round: int = 0
var _cached_auction_interval: int = 0
var _cached_round_limit: int = 0
var _cached_net_worth_goal: int = 0
var _cached_monopoly_goal: int = 0
var _cached_is_market_push: bool = false
var _cached_team_net_worths: Dictionary = {}
var _cached_player_net_worths: Dictionary = {}
var _cached_active_objectives: Array[Dictionary] = []

# T9: Deduplicação de Toasts
const TOAST_DEDUPE_WINDOW_MS: int = 1500
var _seen_toast_event_ids: Dictionary[int, int] = {}
var _recent_toast_keys: Dictionary[String, int] = {}
var _accepted_toast_count: int = 0

# Modo Espectador + Oráculo do Pampa
var _spectator_banner: PanelContainer = null
var _spectator_badge_label: Label = null
var _spectator_hint_label: Label = null
var _spectator_cam_row: HBoxContainer = null
var _spectator_cam_buttons: Array[Button] = []
var _spectator_free_cam_btn: Button = null
var _spectator_2d_btn: Button = null
var _spectator_leave_btn: Button = null
var _spectator_focused_pid: int = -1
var _spectator_bottom_dock: PanelContainer = null
var _oracle_panel: PanelContainer = null
var _oracle_score_label: Label = null
var _oracle_prompt_label: Label = null
var _oracle_status_label: Label = null
var _oracle_choice_buttons: Dictionary[String, Button] = {}
var _spectator_ping_dock: PanelContainer = null
var _spectator_ping_buttons: Dictionary[String, Button] = {}
var _oracle_toast_panel: PanelContainer = null
var _oracle_toast_label: Label = null
var _oracle_toast_tween: Tween = null
var _deed_readonly_badge: PanelContainer = null
var _deed_is_read_only_spectator: bool = false
var _deed_can_spectator_ping: bool = false
var _oracle_points: int = 0
var _oracle_hits: int = 0
var _oracle_guesses: int = 0
var _oracle_round_key: String = ""
var _oracle_guessed_key: String = ""
var _oracle_resolved_key: String = ""
var _oracle_selected_choice: String = ""
var _oracle_open_for_guess: bool = false
var _oracle_target_pid: int = -1
var _oracle_target_name: String = ""
var _oracle_target_team_id: int = -1
var _oracle_last_feedback: String = ""

var _cached_puzzle: Dictionary = {}
var _puzzle_goals_expanded: bool = true
var _puzzle_banner: PanelContainer = null
var _puzzle_title_label: Label = null
var _puzzle_turns_label: Label = null
var _puzzle_dice_row: HFlowContainer = null
var _puzzle_restart_btn: Button = null
var _puzzle_goals_panel: PanelContainer = null
var _puzzle_goals_toggle_btn: Button = null
var _puzzle_goals_list: VBoxContainer = null
var _puzzle_result_overlay: Control = null
var _puzzle_result_card: PanelContainer = null
var _puzzle_result_title_label: Label = null
var _puzzle_result_stars_label: Label = null
var _puzzle_result_desc_label: Label = null
var _puzzle_result_restart_btn: Button = null
var _puzzle_result_lobby_btn: Button = null

var _last_board_rect: Rect2 = Rect2(18.0, 18.0, 1418.0, 1044.0)
var _last_layout_vp_size: Vector2 = Vector2.ZERO

func _is_mobile_ping_ui() -> bool:
	return PlatformProfileAdapter.resolve_is_mobile(get_tree()) or _is_touch_mode

func _is_mobile_deed_ui() -> bool:
	return PlatformProfileAdapter.resolve_is_mobile(get_tree()) or _is_touch_mode

func _is_mobile_victory_ui() -> bool:
	return PlatformProfileAdapter.resolve_is_mobile(get_tree()) or _is_touch_mode

func _is_mobile_spectator_ui() -> bool:
	return PlatformProfileAdapter.resolve_is_mobile(get_tree()) or _is_touch_mode

func _is_mobile_puzzle_ui() -> bool:
	return PlatformProfileAdapter.resolve_is_mobile(get_tree()) or _is_touch_mode

func _resolve_platform_profile() -> RefCounted:
	return PlatformProfileAdapter.create_for_mobile_flag(PlatformProfileAdapter.resolve_is_mobile(get_tree()))

func get_ui_profile_id() -> String:
	if _profile_adapter != null:
		return str(_profile_adapter.get("profile_name"))
	return "android" if _is_touch_mode else "desktop"

func bind_core_signals(core_manager: Node) -> void:
	if core_manager == null:
		return
	if core_manager.has_signal("turn_state_changed"):
		var cb: Callable = Callable(self, "_on_base_core_turn_state_changed")
		if not core_manager.is_connected("turn_state_changed", cb):
			core_manager.connect("turn_state_changed", cb)
	_connect_core_auction_signal(core_manager)
	_connect_core_hud_state_signal(core_manager)
	_connect_core_puzzle_signal(core_manager)

func bind_network_signals(net_manager: Node) -> void:
	if net_manager == null:
		return
	if net_manager.has_signal("tactical_ping_received"):
		var ping_cb: Callable = Callable(self, "_on_network_tactical_ping_received")
		if not net_manager.is_connected("tactical_ping_received", ping_cb):
			net_manager.connect("tactical_ping_received", ping_cb)

func _connect_core_hud_state_signal(core_manager: Node) -> void:
	if core_manager == null or not core_manager.has_signal("hud_state_synced"):
		return
	var hs_cb: Callable = Callable(self, "_on_core_hud_state_synced")
	if not core_manager.is_connected("hud_state_synced", hs_cb):
		core_manager.connect("hud_state_synced", hs_cb)

func _connect_core_puzzle_signal(core_manager: Node) -> void:
	if core_manager == null or not core_manager.has_signal("puzzle_completed"):
		return
	var puz_cb: Callable = Callable(self, "show_puzzle_result_modal")
	if not core_manager.is_connected("puzzle_completed", puz_cb):
		core_manager.connect("puzzle_completed", puz_cb)

func _on_core_hud_state_synced(snapshot: Dictionary) -> void:
	_cached_is_team_mode = bool(snapshot.get("is_team_mode", false))
	_cached_is_dynamic_mode = bool(snapshot.get("is_dynamic_mode", false))
	_cached_can_use_passe_porteira = bool(snapshot.get("can_use_passe_porteira", false))
	_cached_turn_state = int(snapshot.get("state", 0))
	_cached_active_turn_pid = int(snapshot.get("current_player_id", -1))
	_cached_turn_round = maxi(1, int(snapshot.get("current_round", 1)))
	_cached_match_active = bool(snapshot.get("match_active", true))
	_cached_is_local_spectator = bool(snapshot.get("is_local_spectator", false))
	_cached_spectator_team_name = str(snapshot.get("spectator_team_name", "")).strip_edges()
	_cached_current_tile_index = int(snapshot.get("current_tile_index", 0))
	_cached_current_tile_type = str(snapshot.get("current_tile_type", "")).strip_edges()
	_cached_current_tile_owner_id = int(snapshot.get("current_tile_owner_id", -1))
	_cached_current_tile_name = str(snapshot.get("current_tile_name", "")).strip_edges()

	_cached_spectators.clear()
	var raw_specs: Variant = snapshot.get("spectators", [])
	if raw_specs is Array:
		for sp_var: Variant in (raw_specs as Array):
			_cached_spectators.append(int(sp_var))

	_cached_spectator_allies.clear()
	var raw_allies: Variant = snapshot.get("spectator_allies", [])
	if raw_allies is Array:
		for ally_var: Variant in (raw_allies as Array):
			if ally_var is Dictionary:
				_cached_spectator_allies.append((ally_var as Dictionary).duplicate(true))

	var raw_pr: Variant = snapshot.get("pending_rent", {})
	if raw_pr is Dictionary:
		_cached_pending_rent = (raw_pr as Dictionary).duplicate(true)
	else:
		_cached_pending_rent.clear()
	_cached_passes_by_pid.clear()
	_cached_player_teams_by_pid.clear()
	_cached_active_turn_name = ""
	var raw_players: Variant = snapshot.get("players", [])
	if raw_players is Array:
		for p_var: Variant in (raw_players as Array):
			if p_var is Dictionary:
				var p_dict: Dictionary = p_var as Dictionary
				var p_id: int = int(p_dict.get("id", -1))
				if p_id >= 0:
					_cached_passes_by_pid[p_id] = maxi(0, int(p_dict.get("passes_porteira", 0)))
					_cached_player_teams_by_pid[p_id] = int(p_dict.get("team_id", -1))
					if p_id == _cached_active_turn_pid:
						_cached_active_turn_name = str(p_dict.get("name", "Estanceiro"))
	if _cached_active_turn_name == "":
		_cached_active_turn_name = str(snapshot.get("current_player_name", "")).strip_edges()
	if _cached_active_turn_name == "" and _cached_active_turn_pid >= 0:
		var fallback_p: Dictionary = _find_cached_player_by_id(_cached_active_turn_pid)
		if not fallback_p.is_empty():
			_cached_active_turn_name = str(fallback_p.get("name", "Estanceiro"))
	if _cached_active_turn_name == "":
		_cached_active_turn_name = "Estanceiro"

	var raw_fds: Variant = snapshot.get("fim_de_safra", {})
	if raw_fds is Dictionary:
		_cached_fim_de_safra = (raw_fds as Dictionary).duplicate(true)
	else:
		_cached_fim_de_safra = {}
	_refresh_fim_de_safra_banner()
	if _tactical_ping_panel != null:
		if _deed_is_read_only_spectator:
			_tactical_ping_panel.visible = _deed_can_spectator_ping and _deed_open_tile_idx >= 0
		else:
			_tactical_ping_panel.visible = _cached_is_team_mode and _deed_open_tile_idx >= 0
	_refresh_passe_porteira_prompt()
	_process_oracle_turn_sync()
	_refresh_spectator_hud()
	if _cached_is_local_spectator:
		if _human_dock_vbox != null:
			_human_dock_vbox.visible = false
		if _bot_banner != null:
			_bot_banner.visible = false
		if _dock_card != null:
			_dock_card.visible = false
	var raw_puz: Variant = snapshot.get("puzzle", {})
	if raw_puz is Dictionary:
		_cached_puzzle = (raw_puz as Dictionary).duplicate(true)
	else:
		_cached_puzzle = {}
	_refresh_puzzle_hud()

	_cached_houses_left = int(snapshot.get("bank_houses_left", _cached_houses_left))
	_cached_hotels_left = int(snapshot.get("bank_hotels_left", _cached_hotels_left))
	_cached_max_houses_bank = maxi(1, int(snapshot.get("max_houses_bank", _cached_max_houses_bank)))
	_cached_max_hotels_bank = maxi(1, int(snapshot.get("max_hotels_bank", _cached_max_hotels_bank)))
	_cached_unmortgage_rate = float(snapshot.get("unmortgage_interest_rate", _cached_unmortgage_rate))
	_cached_free_lots = maxi(0, int(snapshot.get("free_lots", _cached_free_lots)))
	_cached_mortgaged_total = maxi(0, int(snapshot.get("total_mortgaged_lots", 0)))
	_cached_next_auction_round = maxi(0, int(snapshot.get("next_auction_round", 0)))
	_cached_auction_interval = maxi(0, int(snapshot.get("auction_interval_rounds", 0)))
	_cached_round_limit = maxi(0, int(snapshot.get("round_limit", 0)))
	_cached_net_worth_goal = maxi(0, int(snapshot.get("net_worth_goal", 0)))
	_cached_monopoly_goal = maxi(0, int(snapshot.get("monopoly_goal", 0)))
	_cached_is_market_push = bool(snapshot.get("is_market_push", _cached_is_market_push))
	var raw_sinfo: Variant = snapshot.get("season_info", {})
	if raw_sinfo is Dictionary and not (raw_sinfo as Dictionary).is_empty():
		_cached_season_info = (raw_sinfo as Dictionary).duplicate(true)
	var raw_tnw: Variant = snapshot.get("team_net_worth", {})
	if raw_tnw is Dictionary:
		_cached_team_net_worths = (raw_tnw as Dictionary).duplicate(true)
	else:
		_cached_team_net_worths = {}
	var raw_pnw: Variant = snapshot.get("player_net_worths", {})
	if raw_pnw is Dictionary:
		_cached_player_net_worths = (raw_pnw as Dictionary).duplicate(true)
	else:
		_cached_player_net_worths = {}
	_cached_active_objectives.clear()
	var raw_objs: Variant = snapshot.get("active_objectives", [])
	if raw_objs is Array:
		for o_v: Variant in (raw_objs as Array):
			if o_v is Dictionary:
				_cached_active_objectives.append((o_v as Dictionary).duplicate(true))
	_refresh_table_status_strip()
	_refresh_strategic_panel()

func _get_player_passes_count(player_id: int) -> int:
	if player_id < 0:
		return 0
	if _cached_passes_by_pid.has(player_id):
		return maxi(0, int(_cached_passes_by_pid[player_id]))
	var p: Dictionary = _find_cached_player_by_id(player_id)
	if not p.is_empty():
		return maxi(0, int(p.get("passes_porteira", 0)))
	return 0

func _is_fim_de_safra_active_ui() -> bool:
	return bool(_cached_fim_de_safra.get("is_active", false))

# Retorna rodadas restantes (0..5) para a hipoteca do lote, ou -1 se não houver contagem ativa.
func _get_fim_de_safra_countdown(tile_idx: int) -> int:
	if tile_idx < 0 or not _is_fim_de_safra_active_ui():
		return -1
	var cds: Variant = _cached_fim_de_safra.get("mortgage_countdowns", {})
	if not (cds is Dictionary):
		return -1
	var cd_dict: Dictionary = cds
	if cd_dict.has(tile_idx):
		return int(cd_dict[tile_idx])
	if cd_dict.has(str(tile_idx)):
		return int(cd_dict[str(tile_idx)])
	return -1

func _make_fim_de_safra_warning(rounds_left: int) -> Label:
	var warn: Label = Label.new()
	warn.text = "⚠ Leilão bancário em %d rodada(s) se não quitar a hipoteca!" % rounds_left
	warn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	warn.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _bold_font != null:
		warn.add_theme_font_override("font", _bold_font)
	warn.add_theme_font_size_override("font_size", _fs(12.0))
	warn.add_theme_color_override("font_color", Color("#FF8A7A") if rounds_left <= 2 else Color("#F5CA5C"))
	return warn

func _build_fim_de_safra_banner() -> void:
	if _hud_root == null or _fds_banner != null:
		return
	_fds_banner = PanelContainer.new()
	_fds_banner.visible = false
	_fds_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mobile_ui: bool = _is_mobile_auction_ui()
	var fds_style: StyleBoxFlat = _make_panel_style("#1A1412", "#D4A017", 6 if mobile_ui else 8, 1 if mobile_ui else 2)
	fds_style.bg_color = Color("#8A1C14") if not mobile_ui else Color("#2A1612")
	fds_style.content_margin_left = 10.0
	fds_style.content_margin_right = 10.0
	fds_style.content_margin_top = 2.0 if mobile_ui else 6.0
	fds_style.content_margin_bottom = 2.0 if mobile_ui else 6.0
	_fds_banner.add_theme_stylebox_override("panel", fds_style)
	_hud_root.add_child(_fds_banner)
	_fds_label = Label.new()
	_fds_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fds_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_fds_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_fds_label.clip_text = mobile_ui
	if _bold_font != null:
		_fds_label.add_theme_font_override("font", _bold_font)
	_fds_label.add_theme_font_size_override("font_size", 11 if mobile_ui else 14)
	_fds_label.add_theme_color_override("font_color", Color("#FFE8A3"))
	_fds_banner.add_child(_fds_label)

func _refresh_fim_de_safra_banner() -> void:
	if _fds_banner == null or _fds_label == null:
		return
	var active: bool = _is_fim_de_safra_active_ui()
	_fds_banner.visible = active
	if not active:
		return
	var tax_pct: int = int(_cached_fim_de_safra.get("tax_percent", 0))
	if _is_mobile_auction_ui():
		_fds_label.text = "🍂 FIM DE SAFRA • Casa 0 Off • Taxa %d%%" % tax_pct
	else:
		_fds_label.text = "🍂 FIM DE SAFRA • Bônus Casa 0 Suspenso • Imposto Aluguel: %d%%" % tax_pct
	_layout_fim_de_safra_banner()

func _layout_fim_de_safra_banner() -> void:
	if _fds_banner == null or not _fds_banner.visible:
		return
	var rect: Rect2 = _last_board_rect
	if _is_mobile_auction_ui():
		var pill_w: float = minf(maxf(220.0, rect.size.x - 16.0), 320.0)
		_fds_banner.custom_minimum_size = Vector2(pill_w, 28.0)
		_fds_banner.size = Vector2(pill_w, 28.0)
		_fds_banner.position = Vector2(rect.position.x + (rect.size.x - pill_w) * 0.5, rect.end.y - 28.0 - 8.0)
	else:
		_fds_banner.custom_minimum_size = Vector2.ZERO
		_fds_banner.reset_size()
		var banner_w: float = _fds_banner.size.x
		_fds_banner.position = Vector2(rect.position.x + (rect.size.x - banner_w) * 0.5, 14.0)

func _connect_core_auction_signal(core_manager: Node) -> void:
	if core_manager == null or not core_manager.has_signal("auction_state_synced"):
		return
	var auc_cb: Callable = Callable(self, "_on_core_auction_state_synced")
	if not core_manager.is_connected("auction_state_synced", auc_cb):
		core_manager.connect("auction_state_synced", auc_cb)

func _on_core_auction_state_synced(auction_data: Dictionary) -> void:
	if auction_data.is_empty() or not bool(auction_data.get("active", false)):
		hide_auction_modal()
		return
	var use_online: bool = _net_is_online or (_auction_has_viewer_ctx and _auction_last_is_online)
	var viewer_pid: int = _auction_last_local_pid
	if use_online and _net_local_player_id >= 0:
		viewer_pid = _net_local_player_id
	refresh_auction_modal(auction_data, viewer_pid, use_online)

func _on_base_core_turn_state_changed(_state: int, _player_id: int, round_number: int) -> void:
	if round_number >= 1:
		_cached_turn_round = round_number
		_refresh_table_status_strip()

func _ready() -> void:
	layer = 2
	_profile_adapter = _resolve_platform_profile()
	_is_touch_mode = bool(_profile_adapter.get("is_mobile")) if _profile_adapter != null else false
	_bold_font = UIStyleTokens.create_bold_font()
	_preload_pawn_textures()
	_build_ui()
	_build_modals()
	_setup_floating_spawner()
	UIStyleTokens.configure_all_touch_scrolls(self)
	_switch_tab(TAB_PLAYERS)
	if get_parent() != null:
		_connect_core_auction_signal(get_parent())
		_connect_core_hud_state_signal(get_parent())
		_connect_core_puzzle_signal(get_parent())
	var vp: Viewport = get_viewport()
	if vp != null:
		vp.size_changed.connect(_update_responsive_layout)
	if _hud_root != null:
		_hud_root.resized.connect(_update_responsive_layout)
	call_deferred("_update_responsive_layout")
	call_deferred("_bind_floating_spawner")

func _setup_floating_spawner() -> void:
	if _hud_root == null or _floating_spawner != null:
		return
	_floating_spawner = FloatingTextSpawner.new()
	_hud_root.add_child(_floating_spawner)
	_floating_spawner.call("setup", _is_touch_mode, _bold_font)
	_floating_spawner.call("set_toasts_enabled", _show_event_toasts)

func _bind_floating_spawner() -> void:
	var core_mgr: Node = get_parent()
	if core_mgr != null:
		_connect_core_auction_signal(core_mgr)
		_connect_core_hud_state_signal(core_mgr)
		_connect_core_puzzle_signal(core_mgr)
	if _floating_spawner == null or not is_instance_valid(_floating_spawner):
		return
	if core_mgr == null:
		return
	_floating_spawner.call("bind_core_manager", core_mgr)
	_floating_spawner.call("set_board_view", core_mgr.get_node_or_null("Board3D"))

func _fs(base_px: float) -> int:
	var mult: float = float(_profile_adapter.get("font_scale")) if _profile_adapter != null else (1.22 if _is_touch_mode else 1.0)
	return roundi(base_px * mult)

func _bh(base_h: float) -> float:
	var mult: float = float(_profile_adapter.get("button_height_scale")) if _profile_adapter != null else (1.28 if _is_touch_mode else 1.0)
	return base_h * mult

func _try_load_tex_path(res_path: String) -> Texture2D:
	if res_path == "":
		return null
	if ResourceLoader.exists(res_path):
		var loaded: Resource = ResourceLoader.load(res_path)
		if loaded is Texture2D:
			return loaded as Texture2D
	var abs_path: String = ProjectSettings.globalize_path(res_path)
	if FileAccess.file_exists(abs_path):
		var img: Image = Image.load_from_file(abs_path)
		if img != null and not img.is_empty():
			return ImageTexture.create_from_image(img)
	return null

func _preload_pawn_textures() -> void:
	_pawn_textures.clear()
	var ids: Array[String] = ["cuia", "quero_quero", "espeto", "cavalo", "chapeu", "facao"]
	for pid: String in ids:
		var tex: Texture2D = _try_load_pawn_art(pid)
		if tex != null:
			_pawn_textures[pid] = tex
	_brand_banner_tex = _try_load_tex_path("res://assets/brand/magnata_banner.jpg")
	_brand_emblem_tex = _try_load_tex_path("res://assets/brand/magnata_emblem.png")
	_trophy_textures.clear()
	for tid: String in ["primeiro_galpao", "arrematador", "pacto_honra", "rei_da_soja", "esquadrao_pampa", "campeao_inverno"]:
		var t_tex: Texture2D = _try_load_tex_path("res://assets/trophies/%s.png" % tid)
		if t_tex != null:
			_trophy_textures[tid] = t_tex

func _normalize_pawn_id(pawn_id: String) -> String:
	var key: String = pawn_id.strip_edges().to_upper()
	match key:
		"CUIA", "CHIMARRAO":
			return "cuia"
		"QUERO_QUERO":
			return "quero_quero"
		"ESPETO", "CHURRASCO":
			return "espeto"
		"CAVALO":
			return "cavalo"
		"CHAPEU":
			return "chapeu"
		"FACAO":
			return "facao"
		_:
			return "cuia"

func _try_load_pawn_art(pawn_id: String) -> Texture2D:
	var canonical: String = _normalize_pawn_id(pawn_id)
	if _pawn_textures.has(canonical):
		return _pawn_textures[canonical]
	var path: String = "res://assets/pawns/%s.png" % canonical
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

func _try_load_deed_art(art_id: String) -> Texture2D:
	if art_id == "":
		return null
	var path: String = "res://assets/tiles/%s.png" % art_id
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

func _format_brl(amount: int) -> String:
	return UIStyleTokens.format_brl(amount)

func try_close_top_modal() -> bool:
	if _puzzle_result_overlay != null and _puzzle_result_overlay.visible:
		hide_puzzle_result_modal()
		menu_requested.emit()
		return true
	if _chance_overlay != null and _chance_overlay.visible:
		hide_chance_card_modal(true)
		return true
	if _tutorial_overlay != null and _tutorial_overlay.visible:
		hide_tutorial_modal()
		return true
	if _trophies_overlay != null and _trophies_overlay.visible:
		hide_trophies_modal()
		return true
	if _deed_overlay != null and _deed_overlay.visible:
		hide_deed_modal()
		return true
	if _cart_overlay != null and _cart_overlay.visible:
		hide_construction_cart_modal()
		return true
	if _portfolio_overlay != null and _portfolio_overlay.visible:
		hide_player_portfolio_modal()
		return true
	if _settings_overlay != null and _settings_overlay.visible:
		hide_settings_modal()
		return true
	if _help_overlay != null and _help_overlay.visible:
		hide_help_modal()
		return true
	if _trade_overlay != null and _trade_overlay.visible:
		hide_trade_modal()
		return true
	if _pause_overlay != null and _pause_overlay.visible:
		hide_pause_modal()
		return true
	return false

func _input(event: InputEvent) -> void:
	if event is InputEventKey:
		var key_event: InputEventKey = event
		if not key_event.pressed or key_event.echo:
			return
		if _chance_overlay != null and _chance_overlay.visible:
			if key_event.keycode == KEY_ESCAPE or key_event.keycode == KEY_SPACE or key_event.keycode == KEY_ENTER or key_event.keycode == KEY_KP_ENTER:
				hide_chance_card_modal(true)
				get_viewport().set_input_as_handled()
			return
		if _victory_overlay != null and _victory_overlay.visible and not _is_mobile_victory_ui():
			if key_event.keycode == KEY_SPACE:
				hide_victory_modal()
				restart_match_requested.emit()
				get_viewport().set_input_as_handled()
				return
			if key_event.keycode == KEY_P:
				_export_victory_poster_png()
				get_viewport().set_input_as_handled()
				return
			if key_event.keycode == KEY_ESCAPE:
				hide_victory_modal()
				menu_requested.emit()
				get_viewport().set_input_as_handled()
				return
		if _auction_overlay != null and _auction_overlay.visible and not _is_mobile_auction_ui():
			if (key_event.keycode == KEY_1 or key_event.keycode == KEY_KP_1) and _auction_btn_20 != null and not _auction_btn_20.disabled:
				auction_bid_submitted.emit(_auction_quick_vals[0])
				get_viewport().set_input_as_handled()
				return
			if (key_event.keycode == KEY_2 or key_event.keycode == KEY_KP_2) and _auction_btn_50 != null and not _auction_btn_50.disabled:
				auction_bid_submitted.emit(_auction_quick_vals[1])
				get_viewport().set_input_as_handled()
				return
			if (key_event.keycode == KEY_3 or key_event.keycode == KEY_KP_3) and _auction_btn_100 != null and not _auction_btn_100.disabled:
				auction_bid_submitted.emit(_auction_quick_vals[2])
				get_viewport().set_input_as_handled()
				return
			if key_event.keycode == KEY_P and _auction_btn_pass != null and not _auction_btn_pass.disabled:
				auction_pass_submitted.emit()
				get_viewport().set_input_as_handled()
				return
		if _trade_overlay != null and _trade_overlay.visible and not _is_mobile_auction_ui():
			if key_event.keycode == KEY_ESCAPE:
				hide_trade_modal()
				get_viewport().set_input_as_handled()
				return
			var vp_focus: Viewport = get_viewport()
			var focus_ctrl: Control = vp_focus.gui_get_focus_owner() if vp_focus != null else null
			if focus_ctrl != null and focus_ctrl.is_visible_in_tree() and (focus_ctrl is LineEdit or focus_ctrl is TextEdit):
				return
			if key_event.keycode == KEY_SPACE or key_event.keycode == KEY_ENTER or key_event.keycode == KEY_KP_ENTER:
				if _trade_confirm_btn != null and not _trade_confirm_btn.disabled:
					_emit_trade()
				get_viewport().set_input_as_handled()
				return
		if _deed_overlay != null and _deed_overlay.visible and not _is_mobile_deed_ui():
			var deed_vp_focus: Viewport = get_viewport()
			var deed_focus_ctrl: Control = deed_vp_focus.gui_get_focus_owner() if deed_vp_focus != null else null
			var deed_typing: bool = deed_focus_ctrl != null and deed_focus_ctrl.is_visible_in_tree() and (deed_focus_ctrl is LineEdit or deed_focus_ctrl is TextEdit)
			if not deed_typing:
				if key_event.keycode == KEY_ESCAPE:
					hide_deed_modal()
					if deed_vp_focus != null:
						deed_vp_focus.set_input_as_handled()
					return
				if key_event.keycode == KEY_C:
					if _deed_primary_btn != null and _deed_primary_btn.visible and not _deed_primary_btn.disabled:
						_trigger_deed_primary_action()
					if deed_vp_focus != null:
						deed_vp_focus.set_input_as_handled()
					return
				if key_event.keycode == KEY_H:
					if _deed_mortgage_btn != null and _deed_mortgage_btn.visible and not _deed_mortgage_btn.disabled and _deed_open_tile_idx >= 0:
						mortgage_pressed.emit(_deed_open_tile_idx)
					if deed_vp_focus != null:
						deed_vp_focus.set_input_as_handled()
					return
				if key_event.keycode == KEY_N:
					if _deed_trade_action_btn != null and _deed_trade_action_btn.visible and not _deed_trade_action_btn.disabled:
						_trigger_deed_trade_action()
					if deed_vp_focus != null:
						deed_vp_focus.set_input_as_handled()
					return
				if _cached_is_team_mode and not _is_mobile_ping_ui():
					var ping_key_type: String = ""
					if key_event.keycode == KEY_1 or key_event.keycode == KEY_KP_1:
						ping_key_type = "block"
					elif key_event.keycode == KEY_2 or key_event.keycode == KEY_KP_2:
						ping_key_type = "buy"
					elif key_event.keycode == KEY_3 or key_event.keycode == KEY_KP_3:
						ping_key_type = "save"
					elif key_event.keycode == KEY_4 or key_event.keycode == KEY_KP_4:
						ping_key_type = "focus"
					if ping_key_type != "":
						_emit_tactical_ping(ping_key_type)
						if deed_vp_focus != null:
							deed_vp_focus.set_input_as_handled()
						return
		if _cached_is_local_spectator and not _is_mobile_spectator_ui() and not has_blocking_modal_open():
			var spec_vp_focus: Viewport = get_viewport()
			var spec_focus_ctrl: Control = spec_vp_focus.gui_get_focus_owner() if spec_vp_focus != null else null
			var spec_typing: bool = spec_focus_ctrl != null and spec_focus_ctrl.is_visible_in_tree() and (spec_focus_ctrl is LineEdit or spec_focus_ctrl is TextEdit)
			if not spec_typing:
				if key_event.keycode == KEY_1 or key_event.keycode == KEY_KP_1:
					submit_oracle_guess("rival")
					if spec_vp_focus != null:
						spec_vp_focus.set_input_as_handled()
					return
				if key_event.keycode == KEY_2 or key_event.keycode == KEY_KP_2:
					submit_oracle_guess("friendly_neutral")
					if spec_vp_focus != null:
						spec_vp_focus.set_input_as_handled()
					return
				if key_event.keycode == KEY_3 or key_event.keycode == KEY_KP_3:
					submit_oracle_guess("chance_jail")
					if spec_vp_focus != null:
						spec_vp_focus.set_input_as_handled()
					return
				if key_event.keycode == KEY_ESCAPE:
					_cycle_spectator_camera()
					if spec_vp_focus != null:
						spec_vp_focus.set_input_as_handled()
					return
		if bool(_cached_puzzle.get("is_puzzle_mode", false)) and not _is_mobile_puzzle_ui():
			var puz_vp_focus: Viewport = get_viewport()
			var puz_focus_ctrl: Control = puz_vp_focus.gui_get_focus_owner() if puz_vp_focus != null else null
			var puz_typing: bool = puz_focus_ctrl != null and puz_focus_ctrl.is_visible_in_tree() and (puz_focus_ctrl is LineEdit or puz_focus_ctrl is TextEdit)
			if not puz_typing:
				var puz_result_open: bool = _puzzle_result_overlay != null and _puzzle_result_overlay.visible
				if key_event.keycode == KEY_R:
					if puz_result_open or not has_blocking_modal_open():
						hide_puzzle_result_modal()
						puzzle_restart_requested.emit()
						if puz_vp_focus != null:
							puz_vp_focus.set_input_as_handled()
						return
				if puz_result_open:
					if key_event.keycode == KEY_SPACE:
						hide_puzzle_result_modal()
						puzzle_restart_requested.emit()
						if puz_vp_focus != null:
							puz_vp_focus.set_input_as_handled()
						return
					if key_event.keycode == KEY_ESCAPE:
						hide_puzzle_result_modal()
						menu_requested.emit()
						if puz_vp_focus != null:
							puz_vp_focus.set_input_as_handled()
						return
		if key_event.keycode == KEY_ESCAPE:
			if try_close_top_modal():
				get_viewport().set_input_as_handled()

func has_blocking_modal_open() -> bool:
	if _puzzle_result_overlay != null and _puzzle_result_overlay.visible:
		return true
	if _auction_overlay != null and _auction_overlay.visible:
		return true
	if _trade_confirm_overlay != null and _trade_confirm_overlay.visible:
		return true
	if _cart_overlay != null and _cart_overlay.visible:
		return true
	if _chance_overlay != null and _chance_overlay.visible:
		return true
	if _tutorial_overlay != null and _tutorial_overlay.visible:
		return true
	if _trophies_overlay != null and _trophies_overlay.visible:
		return true
	if _portfolio_overlay != null and _portfolio_overlay.visible:
		return true
	if _settings_overlay != null and _settings_overlay.visible:
		return true
	if _deed_overlay != null and _deed_overlay.visible:
		return true
	if _trade_overlay != null and _trade_overlay.visible:
		return true
	if _pause_overlay != null and _pause_overlay.visible:
		return true
	if _help_overlay != null and _help_overlay.visible:
		return true
	if _victory_overlay != null and _victory_overlay.visible:
		return true
	return false

func set_match_ui_visible(is_visible: bool) -> void:
	if _hud_root != null:
		_hud_root.visible = is_visible
	if is_visible:
		_update_responsive_layout()
		call_deferred("_update_responsive_layout")

func get_board_viewport_rect() -> Rect2:
	return _last_board_rect

func _get_effective_viewport_size() -> Vector2:
	if _hud_root != null and _hud_root.size.x >= 320.0 and _hud_root.size.y >= 240.0:
		return _hud_root.size
	var vp: Viewport = get_viewport()
	if vp != null:
		return vp.get_visible_rect().size
	return Vector2.ZERO

func _is_portrait_mobile() -> bool:
	if not _is_touch_mode:
		return false
	var vp_size: Vector2 = _get_effective_viewport_size()
	if vp_size.x >= 320.0 and vp_size.y >= 240.0:
		return vp_size.y >= vp_size.x * 0.95
	return OS.get_name() == "Android"

func _apply_mobile_icon_button(btn: Button, icon_id: String, compact_label: String = "", tint: Color = Color("#FFF6D6"), icon_size_px: int = 24) -> void:
	if btn == null or not _is_touch_mode:
		return
	btn.icon = MobileIconFactory.get_icon(icon_id, tint)
	btn.expand_icon = true
	btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER if compact_label == "" else HORIZONTAL_ALIGNMENT_LEFT
	btn.add_theme_constant_override("icon_max_width", icon_size_px)
	btn.text = compact_label

func _update_responsive_layout() -> void:
	if _side_panel == null:
		return
	var vp_size: Vector2 = _get_effective_viewport_size()
	if vp_size.x < 320.0 or vp_size.y < 240.0:
		return
	_last_layout_vp_size = vp_size

	var pad: float = float(_profile_adapter.get("viewport_padding")) if _profile_adapter != null else (14.0 if _is_touch_mode else 18.0)
	var gap: float = float(_profile_adapter.get("panel_gap")) if _profile_adapter != null else (14.0 if _is_touch_mode else 16.0)
	var is_portrait: bool = _is_portrait_mobile()
	var usable_h: float = maxf(300.0, vp_size.y - pad * 2.0)

	if is_portrait:
		var board_w: float = maxf(320.0, vp_size.x - pad * 2.0)
		var board_h: float = clampf(board_w * 0.96, 360.0, vp_size.y * 0.54)
		var panel_top: float = pad + board_h + gap
		var panel_h: float = maxf(260.0, vp_size.y - panel_top - pad)

		_last_board_rect = Rect2(Vector2(pad, pad), Vector2(board_w, board_h))
		_side_panel.anchor_left = 0.0
		_side_panel.anchor_right = 1.0
		_side_panel.anchor_top = 0.0
		_side_panel.anchor_bottom = 1.0
		_side_panel.offset_left = pad
		_side_panel.offset_right = -pad
		_side_panel.offset_top = panel_top
		_side_panel.offset_bottom = -pad
		_side_panel.custom_minimum_size = Vector2(board_w, panel_h)

		if _ticker_panel != null:
			var tk_portrait_h: float = clampf(panel_h * 0.16, 70.0, 118.0)
			_ticker_panel.custom_minimum_size = Vector2(0.0, tk_portrait_h)
		if _board_quick_bar != null:
			_board_quick_bar.position = Vector2(pad + 8.0, pad + 8.0)
			_board_quick_bar.custom_minimum_size = Vector2(0.0, 0.0)
			_board_quick_bar.size = Vector2(minf(board_w - 16.0, 520.0), 0.0)
	else:
		var panel_w: float = float(_profile_adapter.call("compute_side_panel_width", vp_size.x)) if _profile_adapter != null else clampf(vp_size.x * 0.245, 430.0, 520.0)
		var board_w: float = maxf(360.0, vp_size.x - pad * 2.0 - gap - panel_w)

		_last_board_rect = Rect2(Vector2(pad, pad), Vector2(board_w, usable_h))
		_side_panel.anchor_left = 1.0
		_side_panel.anchor_right = 1.0
		_side_panel.anchor_top = 0.0
		_side_panel.anchor_bottom = 1.0
		_side_panel.offset_left = -(pad + panel_w)
		_side_panel.offset_right = -pad
		_side_panel.offset_top = pad
		_side_panel.offset_bottom = -pad
		_side_panel.custom_minimum_size = Vector2(panel_w, 0.0)

		if _ticker_panel != null:
			var ticker_h: float = clampf(usable_h * 0.215, 132.0, 226.0)
			_ticker_panel.custom_minimum_size = Vector2(0.0, ticker_h)
		if _board_quick_bar != null:
			_board_quick_bar.position = Vector2(pad + 14.0, pad + 14.0)

	if _settings_card != null:
		var set_w: float = clampf(vp_size.x * (0.90 if is_portrait else (0.72 if _is_touch_mode else 0.46)), 320.0 if is_portrait else 520.0, 820.0)
		_settings_card.custom_minimum_size = Vector2(minf(set_w, vp_size.x - 24.0), 0.0)
	if _settings_scroll != null:
		var max_scroll_h: float = clampf(vp_size.y * (0.56 if is_portrait else 0.62), 240.0, 620.0)
		_settings_scroll.custom_minimum_size = Vector2(0.0, max_scroll_h)
	if _portfolio_card != null:
		var port_w: float = clampf(vp_size.x * (0.90 if is_portrait else (0.72 if _is_touch_mode else 0.44)), 320.0 if is_portrait else 520.0, 780.0)
		_portfolio_card.custom_minimum_size = Vector2(minf(port_w, vp_size.x - 24.0), 0.0)
	if _portfolio_scroll != null:
		var port_scroll_h: float = clampf(vp_size.y * 0.48, 200.0, 500.0)
		_portfolio_scroll.custom_minimum_size = Vector2(0.0, port_scroll_h)
	if _cart_card != null:
		var cart_w: float = clampf(vp_size.x * (0.92 if is_portrait else (0.78 if _is_touch_mode else 0.50)), 320.0 if is_portrait else 560.0, 860.0)
		_cart_card.custom_minimum_size = Vector2(minf(cart_w, vp_size.x - 24.0), 0.0)
	if _cart_scroll != null:
		var cart_scroll_h: float = clampf(vp_size.y * 0.50, 220.0, 520.0)
		_cart_scroll.custom_minimum_size = Vector2(0.0, cart_scroll_h)
	_layout_deed_modal()
	_layout_victory_modal()
	if _tutorial_card != null:
		var tut_w: float = clampf(vp_size.x * (0.90 if is_portrait else 0.58), 320.0, 620.0)
		_tutorial_card.custom_minimum_size = Vector2(minf(tut_w, vp_size.x - 24.0), 0.0)
	if _help_card != null:
		var help_w: float = clampf(vp_size.x * (0.92 if is_portrait else (0.74 if _is_touch_mode else 0.48)), 320.0 if is_portrait else 560.0, 760.0)
		_help_card.custom_minimum_size = Vector2(minf(help_w, vp_size.x - 24.0), 0.0)
	if _help_scroll != null:
		_help_scroll.custom_minimum_size = Vector2(0.0, clampf(vp_size.y * (0.54 if is_portrait else 0.56), 240.0, 560.0))
	if _trophies_card != null:
		var tr_w: float = clampf(vp_size.x * (0.92 if is_portrait else (0.70 if _is_touch_mode else 0.44)), 320.0 if is_portrait else 500.0, 700.0)
		_trophies_card.custom_minimum_size = Vector2(minf(tr_w, vp_size.x - 24.0), 0.0)
	if _trophies_scroll != null:
		_trophies_scroll.custom_minimum_size = Vector2(0.0, clampf(vp_size.y * (0.52 if is_portrait else 0.50), 220.0, 520.0))

	_layout_event_toast()
	_layout_fim_de_safra_banner()
	_layout_passe_porteira_prompt()
	_layout_spectator_hud()
	_layout_puzzle_hud()
	if _floating_spawner != null and is_instance_valid(_floating_spawner):
		_floating_spawner.call("set_fallback_rect", _last_board_rect)

	board_layout_updated.emit(_last_board_rect)

func _layout_event_toast() -> void:
	if _toast_panel == null:
		return
	var board_w: float = maxf(320.0, _last_board_rect.size.x)
	var toast_w: float = clampf(board_w * 0.36, 290.0, 400.0) if _is_touch_mode else clampf(board_w * 0.27, 280.0, 380.0)
	var inner_w: float = maxf(220.0, toast_w - 28.0)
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
		_last_board_rect.position.y + 58.0
	)
	_layout_tactical_ping_toast()
	_layout_passe_porteira_prompt()

func _ensure_passe_porteira_prompt() -> void:
	if _passe_prompt_panel != null or _hud_root == null:
		return
	var is_mobile: bool = _is_mobile_ping_ui()
	_passe_prompt_panel = PanelContainer.new()
	_passe_prompt_panel.visible = false
	_passe_prompt_panel.z_index = 55
	var prompt_style: StyleBoxFlat = _make_panel_style("#132519", "#D4A017", 12, 2)
	var bg_col: Color = Color("#132519")
	bg_col.a = 0.96
	prompt_style.bg_color = bg_col
	prompt_style.content_margin_left = 14.0
	prompt_style.content_margin_right = 14.0
	prompt_style.content_margin_top = 10.0
	prompt_style.content_margin_bottom = 10.0
	prompt_style.shadow_size = 14
	prompt_style.shadow_color = Color(0.0, 0.0, 0.0, 0.55)
	_passe_prompt_panel.add_theme_stylebox_override("panel", prompt_style)
	_hud_root.add_child(_passe_prompt_panel)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.add_theme_constant_override("separation", 8)
	_passe_prompt_panel.add_child(vbox)

	_passe_prompt_summary_label = Label.new()
	_passe_prompt_summary_label.text = "Aluguel: P$ 0"
	_passe_prompt_summary_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_passe_prompt_summary_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if _bold_font != null:
		_passe_prompt_summary_label.add_theme_font_override("font", _bold_font)
	_passe_prompt_summary_label.add_theme_font_size_override("font_size", _fs(13.5 if is_mobile else 14.0))
	_passe_prompt_summary_label.add_theme_color_override("font_color", Color("#FFF3C4"))
	vbox.add_child(_passe_prompt_summary_label)

	var btn_row: BoxContainer = VBoxContainer.new() if is_mobile else HBoxContainer.new()
	btn_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_row.add_theme_constant_override("separation", 8)
	vbox.add_child(btn_row)

	var btn_h: float = 50.0 if is_mobile else 42.0
	var btn_fs: int = _fs(13.0 if is_mobile else 13.0)

	_passe_prompt_use_btn = Button.new()
	_passe_prompt_use_btn.text = "Usar Passe de Porteira (0 restantes)"
	_passe_prompt_use_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if not is_mobile:
		_passe_prompt_use_btn.tooltip_text = "Anula esta cobrança de aluguel consumindo 1 Passe de Porteira"
	_apply_button_theme(_passe_prompt_use_btn, "#D4A017", "#E5B32B", "#B38610", "#FFF2C6", Color("#101713"), true, btn_h, btn_fs, 12.0, true)
	_passe_prompt_use_btn.custom_minimum_size = Vector2(0.0, btn_h)
	_passe_prompt_use_btn.pressed.connect(func() -> void: use_passe_porteira_pressed.emit())
	btn_row.add_child(_passe_prompt_use_btn)

	_passe_prompt_pay_btn = Button.new()
	_passe_prompt_pay_btn.text = "Pagar P$ 0"
	_passe_prompt_pay_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_apply_button_theme(_passe_prompt_pay_btn, "#24201E", "#362F2C", "#1A1412", "#D4A017", Color("#FFFDF5"), false, btn_h, btn_fs, 12.0, true)
	_passe_prompt_pay_btn.custom_minimum_size = Vector2(0.0, btn_h)
	_passe_prompt_pay_btn.pressed.connect(func() -> void: pay_pending_rent_pressed.emit())
	btn_row.add_child(_passe_prompt_pay_btn)

	if not _passe_prompt_layout_bound:
		_passe_prompt_layout_bound = true
		board_layout_updated.connect(func(_rect: Rect2) -> void: _layout_passe_porteira_prompt())

func _layout_passe_porteira_prompt() -> void:
	if _passe_prompt_panel == null or not _passe_prompt_panel.visible:
		return
	var is_mobile: bool = _is_mobile_ping_ui()
	var board_w: float = maxf(280.0, _last_board_rect.size.x)
	var prompt_w: float = clampf(board_w * (0.94 if is_mobile else 0.54), 270.0 if is_mobile else 420.0, 500.0 if is_mobile else 600.0)
	var inner_w: float = maxf(220.0, prompt_w - 28.0)
	if _passe_prompt_summary_label != null:
		_passe_prompt_summary_label.custom_minimum_size = Vector2(inner_w, 0.0)
	_passe_prompt_panel.custom_minimum_size = Vector2(prompt_w, 0.0)
	_passe_prompt_panel.size = Vector2(prompt_w, 0.0)
	_passe_prompt_panel.reset_size()
	var final_w: float = maxf(prompt_w, _passe_prompt_panel.size.x)
	var final_h: float = _passe_prompt_panel.size.y
	var bottom_margin: float = 42.0 if (is_mobile and _is_fim_de_safra_active_ui()) else 12.0
	_passe_prompt_panel.position = Vector2(
		_last_board_rect.position.x + (board_w - final_w) * 0.5,
		maxf(_last_board_rect.position.y + 8.0, _last_board_rect.end.y - final_h - bottom_margin)
	)

func _refresh_passe_porteira_prompt() -> void:
	var pending_pid: int = int(_cached_pending_rent.get("player_id", -1))
	var is_local_owner: bool = (not _net_is_online) or (pending_pid >= 0 and pending_pid == _net_local_player_id)
	var show_prompt: bool = _cached_is_dynamic_mode and _cached_can_use_passe_porteira and (not _cached_pending_rent.is_empty()) and (not _cached_is_bot_turn) and is_local_owner
	if not show_prompt:
		if _passe_prompt_panel != null:
			_passe_prompt_panel.visible = false
		return
	_ensure_passe_porteira_prompt()
	if _passe_prompt_panel == null:
		return
	var is_mobile: bool = _is_mobile_ping_ui()
	var tile_name: String = str(_cached_pending_rent.get("tile_name", "Propriedade"))
	var rent_amt: int = int(_cached_pending_rent.get("rent_amount", 0))
	var rem_passes: int = _get_player_passes_count(pending_pid)
	if _passe_prompt_summary_label != null:
		_passe_prompt_summary_label.text = "Aluguel em %s: %s" % [tile_name, _format_brl(rent_amt)]
	var btn_h: float = 50.0 if is_mobile else 42.0
	if _passe_prompt_use_btn != null:
		_passe_prompt_use_btn.text = "Usar Passe de Porteira (%d restantes)" % rem_passes
		_passe_prompt_use_btn.disabled = rem_passes <= 0
		_passe_prompt_use_btn.custom_minimum_size = Vector2(0.0, btn_h)
		_passe_prompt_use_btn.tooltip_text = "" if is_mobile else "Anula esta cobrança de aluguel consumindo 1 Passe de Porteira"
	if _passe_prompt_pay_btn != null:
		_passe_prompt_pay_btn.text = "Pagar %s" % _format_brl(rent_amt)
		_passe_prompt_pay_btn.custom_minimum_size = Vector2(0.0, btn_h)
	_passe_prompt_panel.visible = true
	_passe_prompt_panel.move_to_front()
	_layout_passe_porteira_prompt()

func _ensure_tactical_ping_toast() -> void:
	if _tactical_ping_toast_panel != null or _hud_root == null:
		return
	_tactical_ping_toast_panel = PanelContainer.new()
	_tactical_ping_toast_panel.visible = false
	_tactical_ping_toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tactical_ping_toast_panel.z_index = 60
	var toast_style: StyleBoxFlat = _make_panel_style("#132519", "#D4A017", 10, 2)
	var bg_col: Color = Color("#132519")
	bg_col.a = 0.95
	toast_style.bg_color = bg_col
	toast_style.content_margin_left = 14.0
	toast_style.content_margin_right = 14.0
	toast_style.content_margin_top = 8.0
	toast_style.content_margin_bottom = 8.0
	toast_style.shadow_size = 10
	toast_style.shadow_color = Color(0.0, 0.0, 0.0, 0.45)
	_tactical_ping_toast_panel.add_theme_stylebox_override("panel", toast_style)
	_hud_root.add_child(_tactical_ping_toast_panel)

	_tactical_ping_toast_label = Label.new()
	_tactical_ping_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tactical_ping_toast_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tactical_ping_toast_label.max_lines_visible = 2
	_tactical_ping_toast_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_tactical_ping_toast_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _bold_font != null:
		_tactical_ping_toast_label.add_theme_font_override("font", _bold_font)
	_tactical_ping_toast_label.add_theme_font_size_override("font_size", _fs(13.0))
	_tactical_ping_toast_label.add_theme_color_override("font_color", Color("#FFF3C4"))
	_tactical_ping_toast_panel.add_child(_tactical_ping_toast_label)

func _layout_tactical_ping_toast() -> void:
	if _tactical_ping_toast_panel == null:
		return
	var is_mobile: bool = _is_mobile_ping_ui()
	var board_w: float = maxf(280.0, _last_board_rect.size.x)
	var toast_w: float = clampf(board_w * 0.88, 250.0, 480.0) if is_mobile else clampf(board_w * 0.42, 300.0, 460.0)
	var inner_w: float = maxf(210.0, toast_w - 28.0)
	if _tactical_ping_toast_label != null:
		_tactical_ping_toast_label.custom_minimum_size = Vector2(inner_w, 0.0)
	_tactical_ping_toast_panel.custom_minimum_size = Vector2(toast_w, 0.0)
	_tactical_ping_toast_panel.size = Vector2(toast_w, 0.0)
	_tactical_ping_toast_panel.reset_size()
	var final_w: float = maxf(toast_w, _tactical_ping_toast_panel.size.x)
	var top_y: float = _last_board_rect.position.y + (10.0 if is_mobile else 58.0)
	_tactical_ping_toast_panel.position = Vector2(
		_last_board_rect.position.x + (board_w - final_w) * 0.5,
		top_y
	)

func hide_tactical_ping_toast() -> void:
	if _tactical_ping_toast_tween != null and _tactical_ping_toast_tween.is_valid():
		_tactical_ping_toast_tween.kill()
	_tactical_ping_toast_tween = null
	if _tactical_ping_toast_panel != null:
		_tactical_ping_toast_panel.visible = false

func _on_network_tactical_ping_received(sender_player_id: int, tile_idx: int, ping_type: String) -> void:
	_ensure_tactical_ping_toast()
	if _tactical_ping_toast_panel == null or _tactical_ping_toast_label == null:
		return

	var ally_name: String = "Aliado"
	for p: Dictionary in _cached_players:
		if int(p.get("id", -1)) == sender_player_id:
			var raw_name: String = str(p.get("name", "Aliado")).strip_edges()
			if raw_name == "":
				raw_name = "Aliado"
			if bool(p.get("is_bot", false)) and not raw_name.contains("[BOT]"):
				ally_name = "%s [BOT]" % raw_name
			else:
				ally_name = raw_name
			break

	var tile_name: String = "Casa #%d" % tile_idx
	if tile_idx >= 0 and tile_idx < _cached_tiles.size():
		tile_name = str(_cached_tiles[tile_idx].get("name", tile_name))

	var ping_label: String = "Foco aqui!"
	match ping_type.strip_edges().to_lower():
		"block":
			ping_label = "Bloqueie aqui!"
		"buy":
			ping_label = "Compre!"
		"save":
			ping_label = "Economize!"
		"focus":
			ping_label = "Foco aqui!"
		_:
			ping_label = "Foco aqui!"

	if _tactical_ping_toast_tween != null and _tactical_ping_toast_tween.is_valid():
		_tactical_ping_toast_tween.kill()
	_tactical_ping_toast_tween = null

	_tactical_ping_toast_label.text = "%s: 🎯 %s em %s" % [ally_name, ping_label, tile_name]
	_tactical_ping_toast_panel.visible = true
	_layout_tactical_ping_toast()

	if not is_inside_tree():
		_tactical_ping_toast_panel.modulate = Color(1.0, 1.0, 1.0, 1.0)
		return

	_tactical_ping_toast_panel.modulate = Color(1.0, 1.0, 1.0, 0.0)
	_tactical_ping_toast_tween = create_tween()
	_tactical_ping_toast_tween.tween_property(_tactical_ping_toast_panel, "modulate:a", 1.0, 0.2)
	_tactical_ping_toast_tween.tween_interval(2.2)
	_tactical_ping_toast_tween.tween_property(_tactical_ping_toast_panel, "modulate:a", 0.0, 0.6)
	_tactical_ping_toast_tween.tween_callback(func() -> void:
		if _tactical_ping_toast_panel != null:
			_tactical_ping_toast_panel.visible = false
	)

# --- Modo Espectador & Oráculo do Pampa ---

func _get_oracle_choice_specs() -> Array[Dictionary]:
	var is_mobile: bool = _is_mobile_spectator_ui()
	return [
		{
			"id": "rival",
			"label": "Lote Rival" if is_mobile else "[1] Lote Rival"
		},
		{
			"id": "friendly_neutral",
			"label": "Lote Amigo/Neutro" if is_mobile else "[2] Lote Amigo/Neutro"
		},
		{
			"id": "chance_jail",
			"label": "Sorte/Xadrez" if is_mobile else "[3] Sorte/Xadrez"
		}
	]

func _get_spectator_ping_specs() -> Array[Dictionary]:
	return [
		{"id": "block", "label": "Bloqueie!", "bg": "#8A1C14", "hover": "#A6261C", "pressed": "#6E150F", "border": "#D4A017", "fg": Color("#FFF5F2"), "primary": true},
		{"id": "buy", "label": "Compre!", "bg": "#1B3B2A", "hover": "#255039", "pressed": "#142B1F", "border": "#D4A017", "fg": Color("#FFEAA3"), "primary": false},
		{"id": "save", "label": "Economize!", "bg": "#1A1412", "hover": "#2B211E", "pressed": "#120E0D", "border": "#52B788", "fg": Color("#D8FFE8"), "primary": false},
		{"id": "focus", "label": "Foco!", "bg": "#1E88E5", "hover": "#2F98F2", "pressed": "#166BB8", "border": "#D4A017", "fg": Color("#FFFFFF"), "primary": false}
	]

func _ensure_spectator_hud() -> void:
	if _hud_root == null or _spectator_banner != null:
		return
	var is_mobile: bool = _is_mobile_spectator_ui()

	# 1. Banner Superior Azul Escuro (#162A42 / #132236, borda #D4A017)
	_spectator_banner = PanelContainer.new()
	_spectator_banner.name = "SpectatorBanner"
	_spectator_banner.visible = false
	_spectator_banner.z_index = 45
	_spectator_banner.mouse_filter = Control.MOUSE_FILTER_STOP
	var banner_style: StyleBoxFlat = _make_panel_style("#162A42", "#D4A017", 10, 2)
	banner_style.content_margin_left = 10.0 if is_mobile else 14.0
	banner_style.content_margin_right = 10.0 if is_mobile else 14.0
	banner_style.content_margin_top = 8.0
	banner_style.content_margin_bottom = 8.0
	banner_style.shadow_size = 12
	banner_style.shadow_color = Color(0.0, 0.0, 0.0, 0.48)
	_spectator_banner.add_theme_stylebox_override("panel", banner_style)
	_hud_root.add_child(_spectator_banner)

	var banner_vbox: VBoxContainer = VBoxContainer.new()
	banner_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	banner_vbox.add_theme_constant_override("separation", 8 if is_mobile else 6)
	_spectator_banner.add_child(banner_vbox)

	var top_row: HBoxContainer = HBoxContainer.new()
	top_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_row.add_theme_constant_override("separation", 8)
	banner_vbox.add_child(top_row)

	var badge_pill: PanelContainer = PanelContainer.new()
	var badge_style: StyleBoxFlat = _make_panel_style("#132236", "#D4A017", 6, 1)
	badge_style.content_margin_left = 10.0
	badge_style.content_margin_right = 10.0
	badge_style.content_margin_top = 4.0
	badge_style.content_margin_bottom = 4.0
	badge_pill.add_theme_stylebox_override("panel", badge_style)
	top_row.add_child(badge_pill)

	_spectator_badge_label = Label.new()
	_spectator_badge_label.text = "👁 MODO ESPECTADOR"
	if _bold_font != null:
		_spectator_badge_label.add_theme_font_override("font", _bold_font)
	_spectator_badge_label.add_theme_font_size_override("font_size", _fs(12.0 if is_mobile else 13.0))
	_spectator_badge_label.add_theme_color_override("font_color", Color("#F5D06F"))
	badge_pill.add_child(_spectator_badge_label)

	_spectator_hint_label = Label.new()
	_spectator_hint_label.text = "" if is_mobile else "[ESC] Alternar Câmera"
	_spectator_hint_label.visible = not is_mobile
	_spectator_hint_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_spectator_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_spectator_hint_label.add_theme_font_size_override("font_size", _fs(11.5))
	_spectator_hint_label.add_theme_color_override("font_color", Color("#B6CCBA"))
	top_row.add_child(_spectator_hint_label)

	var controls_flow: HFlowContainer = HFlowContainer.new()
	controls_flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	controls_flow.add_theme_constant_override("h_separation", 8)
	controls_flow.add_theme_constant_override("v_separation", 6)
	banner_vbox.add_child(controls_flow)

	_spectator_cam_row = HBoxContainer.new()
	_spectator_cam_row.add_theme_constant_override("separation", 6)
	controls_flow.add_child(_spectator_cam_row)

	var cam_btn_h: float = 40.0 if is_mobile else 34.0
	var cam_btn_fs: int = _fs(12.0 if is_mobile else 12.0)

	_spectator_free_cam_btn = Button.new()
	_spectator_free_cam_btn.text = "Visão Livre"
	_apply_button_theme(_spectator_free_cam_btn, "#132236", "#1D3554", "#0E1A2A", "#D4A017", Color("#EAEAEA"), false, cam_btn_h, cam_btn_fs, 8.0, true)
	_spectator_free_cam_btn.pressed.connect(func() -> void:
		_spectator_focused_pid = -1
		spectator_camera_focus_requested.emit(-1)
		_refresh_spectator_hud()
	)
	controls_flow.add_child(_spectator_free_cam_btn)

	_spectator_2d_btn = Button.new()
	_spectator_2d_btn.text = "2D/3D"
	_apply_button_theme(_spectator_2d_btn, "#132236", "#1D3554", "#0E1A2A", "#4F6354", Color("#EAEAEA"), false, cam_btn_h, cam_btn_fs, 8.0, true)
	_spectator_2d_btn.pressed.connect(func() -> void: camera_toggle_requested.emit())
	controls_flow.add_child(_spectator_2d_btn)

	_spectator_leave_btn = Button.new()
	_spectator_leave_btn.text = "Sair"
	_apply_button_theme(_spectator_leave_btn, "#8A1C14", "#A6261C", "#6B140E", "#D4A017", Color("#EAEAEA"), true, cam_btn_h, cam_btn_fs, 8.0, true)
	_spectator_leave_btn.pressed.connect(func() -> void: spectator_leave_requested.emit())
	controls_flow.add_child(_spectator_leave_btn)

	# 2. Dock Inferior de Espectador (Oráculo do Pampa + Pings Rápidos)
	_spectator_bottom_dock = PanelContainer.new()
	_spectator_bottom_dock.name = "SpectatorBottomDock"
	_spectator_bottom_dock.visible = false
	_spectator_bottom_dock.z_index = 45
	_spectator_bottom_dock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var empty_dock_sb: StyleBoxEmpty = StyleBoxEmpty.new()
	_spectator_bottom_dock.add_theme_stylebox_override("panel", empty_dock_sb)
	_hud_root.add_child(_spectator_bottom_dock)

	var dock_layout: BoxContainer = VBoxContainer.new() if is_mobile else HBoxContainer.new()
	dock_layout.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dock_layout.add_theme_constant_override("separation", 12 if is_mobile else 14)
	dock_layout.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_spectator_bottom_dock.add_child(dock_layout)

	# 2A. Painel Oráculo do Pampa (100% isolado de P$)
	_oracle_panel = PanelContainer.new()
	_oracle_panel.name = "OraclePanel"
	_oracle_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_oracle_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var oracle_style: StyleBoxFlat = _make_panel_style("#4A2840", "#D4A017", 10, 2)
	oracle_style.content_margin_left = 12.0
	oracle_style.content_margin_right = 12.0
	oracle_style.content_margin_top = 10.0
	oracle_style.content_margin_bottom = 10.0
	oracle_style.shadow_size = 12
	oracle_style.shadow_color = Color(0.0, 0.0, 0.0, 0.45)
	_oracle_panel.add_theme_stylebox_override("panel", oracle_style)
	dock_layout.add_child(_oracle_panel)

	var oracle_vbox: VBoxContainer = VBoxContainer.new()
	oracle_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	oracle_vbox.add_theme_constant_override("separation", 8)
	_oracle_panel.add_child(oracle_vbox)

	var oracle_hdr_row: HBoxContainer = HBoxContainer.new()
	oracle_hdr_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	oracle_hdr_row.add_theme_constant_override("separation", 8)
	oracle_vbox.add_child(oracle_hdr_row)

	var oracle_title_lbl: Label = Label.new()
	oracle_title_lbl.text = "✨ Oráculo do Pampa"
	oracle_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if _bold_font != null:
		oracle_title_lbl.add_theme_font_override("font", _bold_font)
	oracle_title_lbl.add_theme_font_size_override("font_size", _fs(14.5))
	oracle_title_lbl.add_theme_color_override("font_color", Color("#FFF3C4"))
	oracle_hdr_row.add_child(oracle_title_lbl)

	var score_pill: PanelContainer = PanelContainer.new()
	var score_style: StyleBoxFlat = _make_panel_style("#1A1412", "#D4A017", 6, 1)
	score_style.content_margin_left = 8.0
	score_style.content_margin_right = 8.0
	score_style.content_margin_top = 3.0
	score_style.content_margin_bottom = 3.0
	score_pill.add_theme_stylebox_override("panel", score_style)
	oracle_hdr_row.add_child(score_pill)

	_oracle_score_label = Label.new()
	_oracle_score_label.text = "Pontos de Chimarrão: 0 pts"
	if _bold_font != null:
		_oracle_score_label.add_theme_font_override("font", _bold_font)
	_oracle_score_label.add_theme_font_size_override("font_size", _fs(12.0))
	_oracle_score_label.add_theme_color_override("font_color", Color("#D4A017"))
	score_pill.add_child(_oracle_score_label)

	_oracle_prompt_label = Label.new()
	_oracle_prompt_label.text = "Aguardando próximo turno para palpite..."
	_oracle_prompt_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_oracle_prompt_label.add_theme_font_size_override("font_size", _fs(12.5))
	_oracle_prompt_label.add_theme_color_override("font_color", Color("#EAEAEA"))
	oracle_vbox.add_child(_oracle_prompt_label)

	var oracle_btn_grid: GridContainer = GridContainer.new()
	oracle_btn_grid.columns = 3
	oracle_btn_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	oracle_btn_grid.add_theme_constant_override("h_separation", 12 if is_mobile else 10)
	oracle_btn_grid.add_theme_constant_override("v_separation", 12 if is_mobile else 8)
	oracle_vbox.add_child(oracle_btn_grid)

	_oracle_choice_buttons.clear()
	var oracle_btn_h: float = 48.0 if is_mobile else 42.0
	var oracle_btn_fs: int = _fs(11.5 if is_mobile else 12.0)
	for spec: Dictionary in _get_oracle_choice_specs():
		var c_id: String = str(spec["id"])
		var c_btn: Button = Button.new()
		c_btn.text = str(spec["label"])
		c_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		c_btn.clip_text = true
		_apply_button_theme(c_btn, "#1A1412", "#2C221F", "#120E0D", "#4F6354", Color("#EAEAEA"), false, oracle_btn_h, oracle_btn_fs, 8.0, true)
		c_btn.custom_minimum_size = Vector2(0.0, oracle_btn_h)
		c_btn.pressed.connect(func() -> void: submit_oracle_guess(c_id))
		oracle_btn_grid.add_child(c_btn)
		_oracle_choice_buttons[c_id] = c_btn

	_oracle_status_label = Label.new()
	_oracle_status_label.text = ""
	_oracle_status_label.visible = false
	_oracle_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_oracle_status_label.add_theme_font_size_override("font_size", _fs(11.5))
	_oracle_status_label.add_theme_color_override("font_color", Color("#F5D06F"))
	oracle_vbox.add_child(_oracle_status_label)

	# 2B. Dock de Pings Rápidos (modo Times com aliados vivos)
	_spectator_ping_dock = PanelContainer.new()
	_spectator_ping_dock.name = "SpectatorPingDock"
	_spectator_ping_dock.visible = false
	_spectator_ping_dock.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_spectator_ping_dock.mouse_filter = Control.MOUSE_FILTER_STOP
	var ping_dock_style: StyleBoxFlat = _make_panel_style("#132236", "#D4A017", 10, 2)
	ping_dock_style.content_margin_left = 12.0
	ping_dock_style.content_margin_right = 12.0
	ping_dock_style.content_margin_top = 10.0
	ping_dock_style.content_margin_bottom = 10.0
	ping_dock_style.shadow_size = 12
	ping_dock_style.shadow_color = Color(0.0, 0.0, 0.0, 0.45)
	_spectator_ping_dock.add_theme_stylebox_override("panel", ping_dock_style)
	dock_layout.add_child(_spectator_ping_dock)

	var ping_dock_vbox: VBoxContainer = VBoxContainer.new()
	ping_dock_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ping_dock_vbox.add_theme_constant_override("separation", 8)
	_spectator_ping_dock.add_child(ping_dock_vbox)

	var ping_dock_title: Label = Label.new()
	ping_dock_title.text = "Pings Táticos da Equipe"
	if _bold_font != null:
		ping_dock_title.add_theme_font_override("font", _bold_font)
	ping_dock_title.add_theme_font_size_override("font_size", _fs(13.0))
	ping_dock_title.add_theme_color_override("font_color", Color("#F5D06F"))
	ping_dock_vbox.add_child(ping_dock_title)

	var ping_dock_grid: GridContainer = GridContainer.new()
	ping_dock_grid.columns = 4 if is_mobile else 2
	ping_dock_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ping_dock_grid.add_theme_constant_override("h_separation", 12 if is_mobile else 10)
	ping_dock_grid.add_theme_constant_override("v_separation", 12 if is_mobile else 8)
	ping_dock_vbox.add_child(ping_dock_grid)

	_spectator_ping_buttons.clear()
	var sp_ping_h: float = 48.0 if is_mobile else 42.0
	var sp_ping_fs: int = _fs(11.5 if is_mobile else 12.0)
	for p_spec: Dictionary in _get_spectator_ping_specs():
		var p_id: String = str(p_spec["id"])
		var p_btn: Button = Button.new()
		p_btn.text = str(p_spec["label"])
		p_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		p_btn.clip_text = true
		_apply_button_theme(
			p_btn,
			str(p_spec["bg"]),
			str(p_spec["hover"]),
			str(p_spec["pressed"]),
			str(p_spec["border"]),
			p_spec["fg"] as Color,
			bool(p_spec["primary"]),
			sp_ping_h,
			sp_ping_fs,
			8.0,
			true
		)
		p_btn.custom_minimum_size = Vector2(0.0, sp_ping_h)
		p_btn.pressed.connect(func() -> void: _emit_spectator_quick_ping(p_id))
		ping_dock_grid.add_child(p_btn)
		_spectator_ping_buttons[p_id] = p_btn

	# 3. Toast Efêmero Exclusivo do Oráculo
	_oracle_toast_panel = PanelContainer.new()
	_oracle_toast_panel.name = "OracleToast"
	_oracle_toast_panel.visible = false
	_oracle_toast_panel.z_index = 62
	_oracle_toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ot_style: StyleBoxFlat = _make_panel_style("#4A2840", "#D4A017", 10, 2)
	ot_style.content_margin_left = 14.0
	ot_style.content_margin_right = 14.0
	ot_style.content_margin_top = 8.0
	ot_style.content_margin_bottom = 8.0
	ot_style.shadow_size = 12
	ot_style.shadow_color = Color(0.0, 0.0, 0.0, 0.5)
	_oracle_toast_panel.add_theme_stylebox_override("panel", ot_style)
	_hud_root.add_child(_oracle_toast_panel)

	_oracle_toast_label = Label.new()
	_oracle_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_oracle_toast_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_oracle_toast_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _bold_font != null:
		_oracle_toast_label.add_theme_font_override("font", _bold_font)
	_oracle_toast_label.add_theme_font_size_override("font_size", _fs(13.5))
	_oracle_toast_label.add_theme_color_override("font_color", Color("#FFF3C4"))
	_oracle_toast_panel.add_child(_oracle_toast_label)

func _layout_spectator_hud() -> void:
	if _spectator_banner == null or _spectator_bottom_dock == null:
		return
	var vp_size: Vector2 = _get_effective_viewport_size()
	if vp_size.x < 320.0 or vp_size.y < 240.0:
		return
	var is_mobile: bool = _is_mobile_spectator_ui()

	if is_mobile:
		var pad: float = 8.0
		var dock_w: float = maxf(300.0, vp_size.x - pad * 2.0)
		_spectator_banner.position = Vector2(pad, pad)
		_spectator_banner.custom_minimum_size = Vector2(dock_w, 0.0)
		_spectator_banner.size = Vector2(dock_w, 0.0)
		_spectator_banner.reset_size()

		_spectator_bottom_dock.custom_minimum_size = Vector2(dock_w, 0.0)
		_spectator_bottom_dock.size = Vector2(dock_w, 0.0)
		_spectator_bottom_dock.reset_size()
		var b_h: float = maxf(_spectator_bottom_dock.size.y, _spectator_bottom_dock.get_combined_minimum_size().y)
		_spectator_bottom_dock.position = Vector2(pad, maxf(pad, vp_size.y - pad - b_h))
	else:
		var board_x: float = _last_board_rect.position.x
		var board_y: float = _last_board_rect.position.y
		var board_w: float = maxf(360.0, _last_board_rect.size.x)
		var board_h: float = maxf(300.0, _last_board_rect.size.y)

		_spectator_banner.position = Vector2(board_x, board_y)
		_spectator_banner.custom_minimum_size = Vector2(board_w, 0.0)
		_spectator_banner.size = Vector2(board_w, 0.0)
		_spectator_banner.reset_size()

		_spectator_bottom_dock.custom_minimum_size = Vector2(board_w, 0.0)
		_spectator_bottom_dock.size = Vector2(board_w, 0.0)
		_spectator_bottom_dock.reset_size()
		var d_h: float = maxf(_spectator_bottom_dock.size.y, _spectator_bottom_dock.get_combined_minimum_size().y)
		_spectator_bottom_dock.position = Vector2(board_x, board_y + board_h - d_h)

	if _oracle_toast_panel != null:
		var toast_w: float = clampf(vp_size.x * 0.86, 260.0, 480.0) if is_mobile else clampf(_last_board_rect.size.x * 0.44, 320.0, 500.0)
		if _oracle_toast_label != null:
			_oracle_toast_label.custom_minimum_size = Vector2(maxf(200.0, toast_w - 28.0), 0.0)
		_oracle_toast_panel.custom_minimum_size = Vector2(toast_w, 0.0)
		_oracle_toast_panel.size = Vector2(toast_w, 0.0)
		_oracle_toast_panel.reset_size()
		var t_x: float = (vp_size.x - _oracle_toast_panel.size.x) * 0.5 if is_mobile else (_last_board_rect.position.x + (_last_board_rect.size.x - _oracle_toast_panel.size.x) * 0.5)
		var t_y: float = _spectator_banner.position.y + _spectator_banner.size.y + 10.0
		_oracle_toast_panel.position = Vector2(t_x, t_y)

func _refresh_spectator_hud() -> void:
	var show_spec: bool = _cached_is_local_spectator and _cached_match_active
	if not show_spec:
		if _spectator_banner != null:
			_spectator_banner.visible = false
		if _spectator_bottom_dock != null:
			_spectator_bottom_dock.visible = false
		if _oracle_panel != null:
			_oracle_panel.visible = false
		if _spectator_ping_dock != null:
			_spectator_ping_dock.visible = false
		return

	_ensure_spectator_hud()
	if _spectator_banner == null or _spectator_bottom_dock == null:
		return

	var is_mobile: bool = _is_mobile_spectator_ui()
	_spectator_banner.visible = true
	_spectator_bottom_dock.visible = true
	if _oracle_panel != null:
		_oracle_panel.visible = true

	if _spectator_badge_label != null:
		if _cached_is_team_mode and _cached_spectator_team_name != "":
			_spectator_badge_label.text = "👁 MODO ESPECTADOR: %s" % _cached_spectator_team_name
		else:
			_spectator_badge_label.text = "👁 MODO ESPECTADOR"

	if _spectator_hint_label != null:
		_spectator_hint_label.visible = not is_mobile
		_spectator_hint_label.text = "" if is_mobile else "[ESC] Alternar Câmera"

	# Seletor dinâmico de aliados vivos
	if _spectator_cam_row != null:
		for ch: Node in _spectator_cam_row.get_children():
			ch.queue_free()
		_spectator_cam_buttons.clear()
		var cam_btn_h: float = 40.0 if is_mobile else 34.0
		var cam_btn_fs: int = _fs(12.0)
		for ally: Dictionary in _cached_spectator_allies:
			var a_id: int = int(ally.get("id", -1))
			if a_id < 0:
				continue
			var a_name: String = str(ally.get("name", "Aliado")).strip_edges()
			if a_name == "":
				a_name = "Aliado"
			var is_focused: bool = (_spectator_focused_pid == a_id)
			var a_btn: Button = Button.new()
			a_btn.text = a_name
			if is_focused:
				_apply_button_theme(a_btn, "#D4A017", "#E5B32B", "#B38610", "#FFF2C6", Color("#1A1412"), true, cam_btn_h, cam_btn_fs, 8.0, true)
			else:
				_apply_button_theme(a_btn, "#132236", "#1D3554", "#0E1A2A", "#4F6354", Color("#EAEAEA"), false, cam_btn_h, cam_btn_fs, 8.0, true)
			a_btn.pressed.connect(func() -> void:
				_spectator_focused_pid = a_id
				spectator_camera_focus_requested.emit(a_id)
				_refresh_spectator_hud()
			)
			_spectator_cam_row.add_child(a_btn)
			_spectator_cam_buttons.append(a_btn)

	if _spectator_free_cam_btn != null:
		var cam_btn_h2: float = 40.0 if is_mobile else 34.0
		if _spectator_focused_pid < 0:
			_apply_button_theme(_spectator_free_cam_btn, "#D4A017", "#E5B32B", "#B38610", "#FFF2C6", Color("#1A1412"), true, cam_btn_h2, _fs(12.0), 8.0, true)
		else:
			_apply_button_theme(_spectator_free_cam_btn, "#132236", "#1D3554", "#0E1A2A", "#D4A017", Color("#EAEAEA"), false, cam_btn_h2, _fs(12.0), 8.0, true)

	if _spectator_2d_btn != null:
		_spectator_2d_btn.text = "2D/3D"

	# Dock de Pings Rápidos (somente modo Times com aliados vivos)
	if _spectator_ping_dock != null:
		_spectator_ping_dock.visible = _cached_is_team_mode and not _cached_spectator_allies.is_empty()

	_refresh_oracle_panel_ui()
	_layout_spectator_hud()

func _refresh_oracle_panel_ui() -> void:
	if _oracle_panel == null:
		return
	var is_mobile: bool = _is_mobile_spectator_ui()
	if _oracle_score_label != null:
		_oracle_score_label.text = "Pontos de Chimarrão: %d pts" % _oracle_points
	if _oracle_prompt_label != null:
		var target_lbl: String = _oracle_target_name if _oracle_target_name != "" else _cached_active_turn_name
		if target_lbl == "":
			target_lbl = "o estanceiro"
		if _oracle_open_for_guess:
			_oracle_prompt_label.text = "Onde %s vai parar?" % target_lbl
		else:
			_oracle_prompt_label.text = "Aguardando próximo turno para palpite..."

	var oracle_btn_h: float = 48.0 if is_mobile else 42.0
	var oracle_btn_fs: int = _fs(11.5 if is_mobile else 12.0)
	for spec: Dictionary in _get_oracle_choice_specs():
		var c_id: String = str(spec["id"])
		var btn: Button = _oracle_choice_buttons.get(c_id, null)
		if btn == null:
			continue
		btn.text = str(spec["label"])
		btn.disabled = not _oracle_open_for_guess
		var is_selected: bool = (_oracle_selected_choice == c_id)
		if is_selected:
			_apply_button_theme(btn, "#D4A017", "#E5B32B", "#B38610", "#FFF2C6", Color("#1A1412"), true, oracle_btn_h, oracle_btn_fs, 8.0, true)
		else:
			_apply_button_theme(btn, "#1A1412", "#2C221F", "#120E0D", "#4F6354", Color("#EAEAEA"), false, oracle_btn_h, oracle_btn_fs, 8.0, true)
		btn.custom_minimum_size = Vector2(0.0, oracle_btn_h)

	if _oracle_status_label != null:
		_oracle_status_label.visible = (_oracle_last_feedback != "")
		_oracle_status_label.text = _oracle_last_feedback

func _get_cached_player_team_id(player_id: int) -> int:
	if player_id < 0:
		return -1
	if _cached_player_teams_by_pid.has(player_id):
		return int(_cached_player_teams_by_pid[player_id])
	var p: Dictionary = _find_cached_player_by_id(player_id)
	if not p.is_empty():
		return int(p.get("team_id", -1))
	return -1

func _classify_oracle_outcome(tile_type: String, owner_id: int, active_pid: int, active_team_id: int) -> String:
	var norm_type: String = tile_type.strip_edges().to_upper()
	if norm_type == "CHANCE" or norm_type == "JAIL" or norm_type == "GO_TO_JAIL":
		return "chance_jail"
	if (norm_type == "PROPERTY" or norm_type == "COMPANY") and owner_id >= 0:
		if owner_id == active_pid:
			return "friendly_neutral"
		var owner_team_id: int = _get_cached_player_team_id(owner_id)
		if _cached_is_team_mode and active_team_id >= 0 and owner_team_id == active_team_id:
			return "friendly_neutral"
		return "rival"
	return "friendly_neutral"

func _process_oracle_turn_sync() -> void:
	if not _cached_is_local_spectator or not _cached_match_active:
		return
	if _cached_active_turn_pid < 0:
		return
	var turn_key: String = "%d:%d" % [_cached_turn_round, _cached_active_turn_pid]
	if _cached_turn_state == 0:
		if turn_key != _oracle_round_key:
			_oracle_round_key = turn_key
			_oracle_guessed_key = ""
			_oracle_resolved_key = ""
			_oracle_selected_choice = ""
			_oracle_open_for_guess = true
			_oracle_target_pid = _cached_active_turn_pid
			_oracle_target_name = _cached_active_turn_name
			_oracle_target_team_id = _get_cached_player_team_id(_cached_active_turn_pid)
			_oracle_last_feedback = ""
	elif _cached_turn_state == 2 or _cached_turn_state == 3:
		if _oracle_round_key == turn_key and _oracle_resolved_key != turn_key:
			_oracle_resolved_key = turn_key
			_oracle_open_for_guess = false
			if _oracle_selected_choice != "":
				var outcome: String = _classify_oracle_outcome(
					_cached_current_tile_type,
					_cached_current_tile_owner_id,
					_oracle_target_pid,
					_oracle_target_team_id
				)
				if _oracle_selected_choice == outcome:
					_oracle_points += 100
					_oracle_hits += 1
					var hit_msg: String = "✨ Oráculo acertou! +100 Pontos de Chimarrão!"
					_oracle_last_feedback = hit_msg
					_show_oracle_toast(hit_msg)
				else:
					_oracle_last_feedback = "Palpite não bateu nesta jogada."

func _show_oracle_toast(msg: String) -> void:
	_ensure_spectator_hud()
	if _oracle_toast_panel != null and _oracle_toast_label != null:
		if _oracle_toast_tween != null and _oracle_toast_tween.is_valid():
			_oracle_toast_tween.kill()
		_oracle_toast_tween = null
		_oracle_toast_label.text = msg
		_oracle_toast_panel.visible = true
		_layout_spectator_hud()
		if is_inside_tree():
			_oracle_toast_panel.modulate = Color(1.0, 1.0, 1.0, 0.0)
			_oracle_toast_tween = create_tween()
			_oracle_toast_tween.tween_property(_oracle_toast_panel, "modulate:a", 1.0, 0.18)
			_oracle_toast_tween.tween_interval(2.0)
			_oracle_toast_tween.tween_property(_oracle_toast_panel, "modulate:a", 0.0, 0.5)
			_oracle_toast_tween.tween_callback(func() -> void:
				if _oracle_toast_panel != null:
					_oracle_toast_panel.visible = false
			)
		else:
			_oracle_toast_panel.modulate = Color(1.0, 1.0, 1.0, 1.0)
	show_event_toast("Oráculo do Pampa", msg, "positive")

## Submete um palpite do Oráculo do Pampa ("rival", "friendly_neutral" ou "chance_jail") para o turno atual.
func submit_oracle_guess(choice_id: String) -> bool:
	var norm_choice: String = choice_id.strip_edges().to_lower()
	if norm_choice != "rival" and norm_choice != "friendly_neutral" and norm_choice != "chance_jail":
		return false
	if not _cached_is_local_spectator or not _oracle_open_for_guess:
		return false
	if _oracle_round_key == "" or _oracle_resolved_key == _oracle_round_key:
		return false
	_oracle_selected_choice = norm_choice
	if _oracle_guessed_key != _oracle_round_key:
		_oracle_guessed_key = _oracle_round_key
		_oracle_guesses += 1
	var label_by_id: Dictionary[String, String] = {
		"rival": "Lote Rival",
		"friendly_neutral": "Lote Amigo/Neutro",
		"chance_jail": "Sorte/Xadrez"
	}
	_oracle_last_feedback = "Palpite registrado: %s" % str(label_by_id.get(norm_choice, norm_choice))
	_refresh_oracle_panel_ui()
	return true

## Retorna as estatísticas atuais do Oráculo do Pampa (Pontos de Chimarrão, acertos e palpites).
func get_oracle_stats() -> Dictionary:
	return {
		"points": _oracle_points,
		"hits": _oracle_hits,
		"guesses": _oracle_guesses
	}

## Reinicia a pontuação e o estado de palpites do Oráculo do Pampa para uma nova partida.
func reset_oracle_stats() -> void:
	_oracle_points = 0
	_oracle_hits = 0
	_oracle_guesses = 0
	_oracle_round_key = ""
	_oracle_guessed_key = ""
	_oracle_resolved_key = ""
	_oracle_selected_choice = ""
	_oracle_open_for_guess = false
	_oracle_target_pid = -1
	_oracle_target_name = ""
	_oracle_target_team_id = -1
	_oracle_last_feedback = ""
	if _oracle_toast_tween != null and _oracle_toast_tween.is_valid():
		_oracle_toast_tween.kill()
	_oracle_toast_tween = null
	if _oracle_toast_panel != null:
		_oracle_toast_panel.visible = false
	_refresh_oracle_panel_ui()

func _cycle_spectator_camera() -> void:
	if not _cached_is_local_spectator:
		return
	var ally_ids: Array[int] = []
	for ally: Dictionary in _cached_spectator_allies:
		var a_id: int = int(ally.get("id", -1))
		if a_id >= 0:
			ally_ids.append(a_id)

	if _cached_is_2d_cam:
		camera_toggle_requested.emit()
		if not ally_ids.is_empty():
			_spectator_focused_pid = ally_ids[0]
			spectator_camera_focus_requested.emit(_spectator_focused_pid)
		else:
			_spectator_focused_pid = -1
			spectator_camera_focus_requested.emit(-1)
		_refresh_spectator_hud()
		return

	if _spectator_focused_pid >= 0:
		var idx: int = ally_ids.find(_spectator_focused_pid)
		if idx >= 0 and idx + 1 < ally_ids.size():
			_spectator_focused_pid = ally_ids[idx + 1]
			spectator_camera_focus_requested.emit(_spectator_focused_pid)
		else:
			_spectator_focused_pid = -1
			spectator_camera_focus_requested.emit(-1)
		_refresh_spectator_hud()
		return

	camera_toggle_requested.emit()
	_refresh_spectator_hud()

func _emit_spectator_quick_ping(ping_type: String) -> void:
	if not _cached_is_local_spectator or not _cached_is_team_mode or _cached_spectator_allies.is_empty():
		return
	var target_tile: int = _deed_open_tile_idx
	if target_tile < 0 and _spectator_focused_pid >= 0:
		for ally: Dictionary in _cached_spectator_allies:
			if int(ally.get("id", -1)) == _spectator_focused_pid:
				target_tile = int(ally.get("position", _cached_current_tile_index))
				break
	if target_tile < 0:
		target_tile = _cached_current_tile_index
	if target_tile < 0:
		return
	tactical_ping_requested.emit(target_tile, ping_type)

# --- Estilos Modernos ---

func _make_panel_style(bg_hex: String = "#111A15", border_hex: String = "#C9A227", radius: int = 12, border_w: int = 2) -> StyleBoxFlat:
	return UIStyleTokens.make_panel_style(bg_hex, border_hex, radius, border_w)

func _make_btn_style(bg_hex: String, border_hex: String, border_w: int = 1, radius: int = 9, pressed_shift: bool = false, pad_h: float = 10.0) -> StyleBoxFlat:
	return UIStyleTokens.make_button_style(bg_hex, border_hex, border_w, radius, pressed_shift, pad_h)

func _apply_button_theme(
	btn: Button,
	normal_bg: String,
	hover_bg: String,
	pressed_bg: String,
	border_hex: String,
	text_col: Color = Color.WHITE,
	is_primary: bool = false,
	min_h: float = 38.0,
	font_sz: int = 13,
	pad_h: float = 10.0,
	bold_text: bool = false
) -> void:
	var bw: int = 2 if is_primary else 1
	var hover_border: String = "#FFF2C6" if is_primary else "#E9C46A"
	btn.custom_minimum_size = Vector2(0.0, min_h)
	btn.focus_mode = Control.FOCUS_NONE
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	if (is_primary or bold_text) and _bold_font != null:
		btn.add_theme_font_override("font", _bold_font)
	btn.add_theme_font_size_override("font_size", font_sz)
	btn.add_theme_color_override("font_color", text_col)
	btn.add_theme_color_override("font_hover_color", text_col)
	btn.add_theme_color_override("font_pressed_color", text_col)
	btn.add_theme_color_override("font_disabled_color", Color("#5B6D63"))
	btn.add_theme_stylebox_override("normal", _make_btn_style(normal_bg, border_hex, bw, 9, false, pad_h))
	btn.add_theme_stylebox_override("hover", _make_btn_style(hover_bg, hover_border, bw, 9, false, pad_h))
	btn.add_theme_stylebox_override("pressed", _make_btn_style(pressed_bg, "#F8E3A3", bw, 9, true, pad_h))
	btn.add_theme_stylebox_override("disabled", _make_btn_style("#141C18", "#233029", 1, 9, false, pad_h))
	btn.add_theme_stylebox_override("focus", _make_btn_style(hover_bg, "#F3C969", 2, 9, false, pad_h))

func flash_action_feedback(tone: String = "positive") -> void:
	if _status_card_style == null or not is_inside_tree():
		return
	if _feedback_tween != null and _feedback_tween.is_valid():
		_feedback_tween.kill()

	var flash_border: Color = Color("#52B788")
	var flash_bg: Color = Color("#1F3C2E")
	match tone:
		"warning":
			flash_border = Color("#F5CA5C")
			flash_bg = Color("#342A1B")
		"turn":
			flash_border = Color("#4EA8DE")
			flash_bg = Color("#182E3A")
		_:
			flash_border = Color("#52B788")
			flash_bg = Color("#1F3C2E")

	_status_card_style.border_color = flash_border
	_status_card_style.bg_color = flash_bg

	_feedback_tween = create_tween()
	_feedback_tween.set_parallel(true)
	_feedback_tween.set_trans(Tween.TRANS_CUBIC)
	_feedback_tween.set_ease(Tween.EASE_OUT)
	_feedback_tween.tween_property(_status_card_style, "border_color", STATUS_BORDER_DEFAULT, 0.55)
	_feedback_tween.tween_property(_status_card_style, "bg_color", STATUS_BG_DEFAULT, 0.55)

# --- Construção do HUD Principal ---

func _build_ui() -> void:
	_hud_root = Control.new()
	_hud_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hud_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_hud_root)

	# 1. Barra Flutuante Elegante no Topo Esquerdo do Tabuleiro (Câmera + Ajuda + Menu)
	_board_quick_bar = PanelContainer.new()
	var qb_style: StyleBoxFlat = _make_panel_style("#0E1813", "#C9A227", 12, 1)
	qb_style.bg_color = Color(0.055, 0.095, 0.075, 0.90)
	qb_style.content_margin_left = 8.0
	qb_style.content_margin_right = 8.0
	qb_style.content_margin_top = 6.0
	qb_style.content_margin_bottom = 6.0
	qb_style.shadow_size = 10
	qb_style.shadow_color = Color(0.0, 0.0, 0.0, 0.40)
	_board_quick_bar.add_theme_stylebox_override("panel", qb_style)
	_hud_root.add_child(_board_quick_bar)
	_build_fim_de_safra_banner()

	var qb_row: Container = HFlowContainer.new() if _is_touch_mode else HBoxContainer.new()
	if _is_touch_mode:
		qb_row.add_theme_constant_override("h_separation", 6)
		qb_row.add_theme_constant_override("v_separation", 6)
	else:
		qb_row.add_theme_constant_override("separation", 8)
	_board_quick_bar.add_child(qb_row)

	var qb_h: float = _bh(34.0)
	var qb_fs: int = _fs(12.0)

	_btn_camera = Button.new()
	_btn_camera.text = "" if _is_touch_mode else "Vista 3D [Tab]"
	_btn_camera.tooltip_text = "Alternar entre Vista 3D Isométrica e Vista 2D de conferência"
	_apply_button_theme(_btn_camera, "#183329", "#224A3B", "#12261F", "#2FA378", Color("#ECFFF5"), false, qb_h, qb_fs, 11.0, true)
	if _is_touch_mode:
		_btn_camera.custom_minimum_size = Vector2(qb_h, qb_h)
		_apply_mobile_icon_button(_btn_camera, "cam_3d", "", Color("#ECFFF5"), 24)
	_btn_camera.pressed.connect(func() -> void: camera_toggle_requested.emit())
	qb_row.add_child(_btn_camera)

	_btn_cam_follow = Button.new()
	_btn_cam_follow.text = "" if _is_touch_mode else "Foco Auto"
	_btn_cam_follow.tooltip_text = "Acompanhar automaticamente o peão da vez na Vista Isométrica"
	_apply_button_theme(_btn_cam_follow, "#1B362E", "#264C40", "#132620", "#52B788", Color("#D8FFE8"), false, qb_h, qb_fs, 10.0, true)
	if _is_touch_mode:
		_btn_cam_follow.custom_minimum_size = Vector2(qb_h, qb_h)
		_apply_mobile_icon_button(_btn_cam_follow, "cam_follow", "", Color("#D8FFE8"), 24)
	_btn_cam_follow.pressed.connect(func() -> void: camera_follow_toggle_requested.emit())
	qb_row.add_child(_btn_cam_follow)

	_btn_cam_reset = Button.new()
	_btn_cam_reset.text = "" if _is_touch_mode else "Centralizar"
	_btn_cam_reset.tooltip_text = "Voltar ao enquadramento geral do tabuleiro [X / Home]"
	_apply_button_theme(_btn_cam_reset, "#1A2721", "#253830", "#121C17", "#4D695B", Color("#E6F0EA"), false, qb_h, qb_fs, 10.0, true)
	if _is_touch_mode:
		_btn_cam_reset.custom_minimum_size = Vector2(qb_h, qb_h)
		_apply_mobile_icon_button(_btn_cam_reset, "cam_center", "", Color("#E6F0EA"), 22)
	_btn_cam_reset.pressed.connect(func() -> void: camera_reset_requested.emit())
	qb_row.add_child(_btn_cam_reset)

	_btn_cam_rot_left = Button.new()
	_btn_cam_rot_left.text = "⟲"
	_btn_cam_rot_left.tooltip_text = "Girar câmera -45° [Q / ←] (ou arraste com Botão Direito)"
	_btn_cam_rot_left.custom_minimum_size = Vector2(qb_h, qb_h)
	_apply_button_theme(_btn_cam_rot_left, "#18251F", "#24372E", "#121B17", "#4D695B", Color("#E6F0EA"), true, qb_h, qb_fs + 1, 8.0, true)
	_btn_cam_rot_left.pressed.connect(func() -> void: camera_rotate_left_requested.emit())
	qb_row.add_child(_btn_cam_rot_left)

	_btn_cam_rot_right = Button.new()
	_btn_cam_rot_right.text = "⟳"
	_btn_cam_rot_right.tooltip_text = "Girar câmera +45° [W / →] (ou arraste com Botão Direito)"
	_btn_cam_rot_right.custom_minimum_size = Vector2(qb_h, qb_h)
	_apply_button_theme(_btn_cam_rot_right, "#18251F", "#24372E", "#121B17", "#4D695B", Color("#E6F0EA"), true, qb_h, qb_fs + 1, 8.0, true)
	_btn_cam_rot_right.pressed.connect(func() -> void: camera_rotate_right_requested.emit())
	qb_row.add_child(_btn_cam_rot_right)

	_btn_zoom_out = Button.new()
	_btn_zoom_out.text = "" if _is_touch_mode else "-"
	_btn_zoom_out.tooltip_text = "Afastar câmera (ou use pinça na tela)" if _is_touch_mode else "Afastar câmera (ou use a roda do mouse)"
	_btn_zoom_out.custom_minimum_size = Vector2(qb_h, qb_h)
	_apply_button_theme(_btn_zoom_out, "#18251F", "#24372E", "#121B17", "#4D695B", Color("#E6F0EA"), true, qb_h, qb_fs + 2, 8.0, true)
	if _is_touch_mode:
		_apply_mobile_icon_button(_btn_zoom_out, "zoom_out", "", Color("#E6F0EA"), 22)
	_btn_zoom_out.pressed.connect(func() -> void: camera_zoom_out_requested.emit())
	qb_row.add_child(_btn_zoom_out)

	_btn_zoom_in = Button.new()
	_btn_zoom_in.text = "" if _is_touch_mode else "+"
	_btn_zoom_in.tooltip_text = "Aproximar câmera (ou use pinça na tela)" if _is_touch_mode else "Aproximar câmera (ou use a roda do mouse)"
	_btn_zoom_in.custom_minimum_size = Vector2(qb_h, qb_h)
	_apply_button_theme(_btn_zoom_in, "#18251F", "#24372E", "#121B17", "#4D695B", Color("#E6F0EA"), true, qb_h, qb_fs + 2, 8.0, true)
	if _is_touch_mode:
		_apply_mobile_icon_button(_btn_zoom_in, "zoom_in", "", Color("#E6F0EA"), 22)
	_btn_zoom_in.pressed.connect(func() -> void: camera_zoom_in_requested.emit())
	qb_row.add_child(_btn_zoom_in)

	_btn_help = Button.new()
	_btn_help.text = "" if _is_touch_mode else "Regras"
	_btn_help.tooltip_text = "Regras Rápidas do Magnata do Pampa"
	_apply_button_theme(_btn_help, "#1A2721", "#253830", "#121C17", "#4D695B", Color("#E6F0EA"), false, qb_h, qb_fs, 11.0, true)
	if _is_touch_mode:
		_btn_help.custom_minimum_size = Vector2(qb_h, qb_h)
		_apply_mobile_icon_button(_btn_help, "help", "", Color("#E6F0EA"), 22)
	_btn_help.pressed.connect(show_help_modal)
	qb_row.add_child(_btn_help)

	_btn_settings = Button.new()
	_btn_settings.text = "" if _is_touch_mode else "Ajustes"
	_btn_settings.tooltip_text = "Configurar carta de Sorte ou Azar, ritmo dos bots, câmera e som"
	_apply_button_theme(_btn_settings, "#1A2923", "#253B32", "#121E19", "#C9A227", Color("#F8E5A8"), false, qb_h, qb_fs, 11.0, true)
	if _is_touch_mode:
		_btn_settings.custom_minimum_size = Vector2(qb_h, qb_h)
		_apply_mobile_icon_button(_btn_settings, "settings", "", Color("#F8E5A8"), 22)
	_btn_settings.pressed.connect(show_settings_modal)
	qb_row.add_child(_btn_settings)

	_btn_sound = Button.new()
	_btn_sound.tooltip_text = "Ativar ou silenciar efeitos sonoros da partida"
	if _is_touch_mode:
		_btn_sound.custom_minimum_size = Vector2(qb_h, qb_h)
	_btn_sound.pressed.connect(func() -> void: _set_global_pref("audio_enabled", not bool(_prefs_cache.get("audio_enabled", true))))
	qb_row.add_child(_btn_sound)
	_refresh_sound_button()

	_btn_pause = Button.new()
	_btn_pause.text = "" if _is_touch_mode else "Menu"
	_btn_pause.tooltip_text = "Abrir Menu da Partida"
	_apply_button_theme(_btn_pause, "#1E2A24", "#2C3E35", "#151F1A", "#8B7432", Color("#F8E5A8"), false, qb_h, qb_fs, 11.0, true)
	if _is_touch_mode:
		_btn_pause.custom_minimum_size = Vector2(qb_h, qb_h)
		_apply_mobile_icon_button(_btn_pause, "menu", "", Color("#F8E5A8"), 22)
	_btn_pause.pressed.connect(show_pause_modal)
	qb_row.add_child(_btn_pause)

	# 1B. Toast Compacto Não-Bloqueante de Micro-Reações (compras, trocas, aluguel, rodadas)
	_toast_panel = PanelContainer.new()
	_toast_panel.visible = false
	_toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_style = _make_panel_style("#12231B", "#E9C46A", 11, 1)
	_toast_style.bg_color = Color(0.06, 0.12, 0.09, 0.92)
	_toast_style.content_margin_left = 14.0
	_toast_style.content_margin_right = 14.0
	_toast_style.content_margin_top = 7.0
	_toast_style.content_margin_bottom = 7.0
	_toast_style.shadow_size = 10
	_toast_style.shadow_color = Color(0.0, 0.0, 0.0, 0.42)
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
	_toast_title_label.add_theme_font_size_override("font_size", _fs(13.0))
	_toast_title_label.add_theme_color_override("font_color", Color("#F8D568"))
	toast_vb.add_child(_toast_title_label)

	_toast_detail_label = Label.new()
	_toast_detail_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_detail_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_toast_detail_label.max_lines_visible = 2
	_toast_detail_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_toast_detail_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_detail_label.add_theme_font_size_override("font_size", _fs(11.5))
	_toast_detail_label.add_theme_color_override("font_color", Color("#E8F2EC"))
	toast_vb.add_child(_toast_detail_label)

	_ensure_tactical_ping_toast()

	# 2. Painel Lateral Direito Executivo (3 Zonas: Hero -> Abas -> Dock Contextual)
	_side_panel = PanelContainer.new()
	_side_panel.anchor_left = 1.0
	_side_panel.anchor_right = 1.0
	_side_panel.anchor_top = 0.0
	_side_panel.anchor_bottom = 1.0
	_side_panel.offset_left = -486.0
	_side_panel.offset_right = -18.0
	_side_panel.offset_top = 18.0
	_side_panel.offset_bottom = -18.0
	var side_style: StyleBoxFlat = _make_panel_style("#0F1813", "#D4AF37", 16, 2)
	side_style.shadow_size = 16
	side_style.shadow_color = Color(0.0, 0.0, 0.0, 0.45)
	_side_panel.add_theme_stylebox_override("panel", side_style)
	_hud_root.add_child(_side_panel)

	var margin: MarginContainer = MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var m_pad: int = 12 if _is_touch_mode else 12
	margin.add_theme_constant_override("margin_left", m_pad)
	margin.add_theme_constant_override("margin_right", m_pad)
	margin.add_theme_constant_override("margin_top", m_pad)
	margin.add_theme_constant_override("margin_bottom", m_pad)
	_side_panel.add_child(margin)

	var root_vbox: VBoxContainer = VBoxContainer.new()
	root_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vbox.add_theme_constant_override("separation", 10)
	margin.add_child(root_vbox)

	_build_table_status_strip(root_vbox)
	_build_hero_zone(root_vbox)
	_build_strategic_info_panel(root_vbox)
	_build_tabs_zone(root_vbox)
	_build_action_dock_zone(root_vbox)

func _build_table_status_strip(parent: VBoxContainer) -> void:
	_status_strip_panel = PanelContainer.new()
	var sb: StyleBoxFlat = _make_panel_style("#102018", "#D4AF37", 11, 1)
	sb.content_margin_left = 12.0
	sb.content_margin_right = 12.0
	sb.content_margin_top = 8.0
	sb.content_margin_bottom = 8.0
	_status_strip_panel.add_theme_stylebox_override("panel", sb)
	parent.add_child(_status_strip_panel)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 4)
	_status_strip_panel.add_child(vb)

	var top_hb: HBoxContainer = HBoxContainer.new()
	top_hb.add_theme_constant_override("separation", 8)
	vb.add_child(top_hb)

	_status_round_label = Label.new()
	_status_round_label.text = "Rodada 1"
	if _bold_font != null:
		_status_round_label.add_theme_font_override("font", _bold_font)
	_status_round_label.add_theme_font_size_override("font_size", _fs(16.5))
	_status_round_label.add_theme_color_override("font_color", Color("#FFF3C4"))
	top_hb.add_child(_status_round_label)

	_status_season_label = Label.new()
	_status_season_label.text = "Clássico"
	_status_season_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_status_season_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_status_season_label.clip_text = true
	if _bold_font != null:
		_status_season_label.add_theme_font_override("font", _bold_font)
	_status_season_label.add_theme_font_size_override("font_size", _fs(15.5))
	_status_season_label.add_theme_color_override("font_color", Color("#A7E8BD"))
	top_hb.add_child(_status_season_label)

	var bot_hb: HBoxContainer = HBoxContainer.new()
	bot_hb.add_theme_constant_override("separation", 10)
	vb.add_child(bot_hb)

	_status_houses_label = Label.new()
	_status_houses_label.text = "🏠 32/32"
	if _bold_font != null:
		_status_houses_label.add_theme_font_override("font", _bold_font)
	_status_houses_label.add_theme_font_size_override("font_size", _fs(16.0))
	_status_houses_label.add_theme_color_override("font_color", Color("#95D5B2"))
	bot_hb.add_child(_status_houses_label)

	_status_hotels_label = Label.new()
	_status_hotels_label.text = "🏨 12/12"
	if _bold_font != null:
		_status_hotels_label.add_theme_font_override("font", _bold_font)
	_status_hotels_label.add_theme_font_size_override("font_size", _fs(16.0))
	_status_hotels_label.add_theme_color_override("font_color", Color("#95D5B2"))
	bot_hb.add_child(_status_hotels_label)

	_status_next_event_label = Label.new()
	_status_next_event_label.text = ""
	_status_next_event_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_status_next_event_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_status_next_event_label.clip_text = true
	_status_next_event_label.add_theme_font_size_override("font_size", _fs(14.5))
	_status_next_event_label.add_theme_color_override("font_color", Color("#F5CA5C"))
	bot_hb.add_child(_status_next_event_label)

func _build_strategic_info_panel(parent: VBoxContainer) -> void:
	_strategic_panel = PanelContainer.new()
	var sb: StyleBoxFlat = _make_panel_style("#0F1A14", "#355444", 10, 1)
	sb.content_margin_left = 10.0
	sb.content_margin_right = 10.0
	sb.content_margin_top = 6.0
	sb.content_margin_bottom = 6.0
	_strategic_panel.add_theme_stylebox_override("panel", sb)
	parent.add_child(_strategic_panel)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	_strategic_panel.add_child(vb)

	_strategic_toggle_btn = Button.new()
	_strategic_toggle_btn.text = "📊 Painel Estratégico  ▼"
	_strategic_toggle_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_strategic_toggle_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_apply_button_theme(_strategic_toggle_btn, "#15261D", "#1E3629", "#0E1A13", "#3E6350", Color("#E4F2EA"), false, 36.0, _fs(13.0), 8.0, true)
	_strategic_toggle_btn.pressed.connect(_toggle_strategic_panel)
	vb.add_child(_strategic_toggle_btn)

	_strategic_body = VBoxContainer.new()
	_strategic_body.visible = _strategic_expanded
	_strategic_body.add_theme_constant_override("separation", 6)
	vb.add_child(_strategic_body)

	_strategic_table_label = Label.new()
	_strategic_table_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_strategic_table_label.add_theme_font_size_override("font_size", _fs(12.5))
	_strategic_table_label.add_theme_color_override("font_color", Color("#A7E8BD"))
	_strategic_body.add_child(_strategic_table_label)

	var nw_hdr: Label = Label.new()
	nw_hdr.text = "PATRIMÔNIO TOTAL"
	if _bold_font != null:
		nw_hdr.add_theme_font_override("font", _bold_font)
	nw_hdr.add_theme_font_size_override("font_size", _fs(11.0))
	nw_hdr.add_theme_color_override("font_color", Color("#F5CA5C"))
	_strategic_body.add_child(nw_hdr)

	_strategic_networth_box = VBoxContainer.new()
	_strategic_networth_box.add_theme_constant_override("separation", 3)
	_strategic_body.add_child(_strategic_networth_box)

	var obj_hdr: Label = Label.new()
	obj_hdr.text = "OBJETIVOS ATIVOS"
	if _bold_font != null:
		obj_hdr.add_theme_font_override("font", _bold_font)
	obj_hdr.add_theme_font_size_override("font_size", _fs(11.0))
	obj_hdr.add_theme_color_override("font_color", Color("#F5CA5C"))
	_strategic_body.add_child(obj_hdr)

	_strategic_objectives_box = VBoxContainer.new()
	_strategic_objectives_box.add_theme_constant_override("separation", 3)
	_strategic_body.add_child(_strategic_objectives_box)

func _toggle_strategic_panel() -> void:
	_strategic_expanded = not _strategic_expanded
	if _strategic_body != null:
		_strategic_body.visible = _strategic_expanded
	_refresh_strategic_panel()
	if _mission_bar != null:
		var has_m: bool = _mission_label != null and _mission_label.text.strip_edges() != ""
		_mission_bar.visible = has_m and not _strategic_expanded

func _dict_lookup_int(d: Dictionary, key_int: int, fallback: int = 0) -> int:
	if d.has(key_int):
		return int(d[key_int])
	var key_str: String = str(key_int)
	if d.has(key_str):
		return int(d[key_str])
	return fallback

func _refresh_table_status_strip() -> void:
	if _status_round_label == null:
		return
	var safe_round: int = maxi(1, _cached_turn_round)
	var round_txt: String = "Rod. %d/%d" % [safe_round, _cached_round_limit] if _cached_round_limit > 0 else "Rodada %d" % safe_round
	if _cached_is_market_push:
		round_txt += " ★"
	_status_round_label.text = round_txt
	_status_round_label.add_theme_color_override("font_color", Color("#FFE082") if _cached_is_market_push else Color("#FFFDF5"))

	if _status_season_label != null:
		var s_label: String = str(_cached_season_info.get("label", "")).strip_edges()
		var s_short: String = str(_cached_season_info.get("short_label", "")).strip_edges()
		var s_effect: String = str(_cached_season_info.get("effect_desc", "")).strip_edges()
		var s_id: String = str(_cached_season_info.get("id", ""))
		var s_icon: String = "☀" if s_id == "VERAO" else ("🍂" if s_id == "OUTONO" else ("❄" if s_id == "INVERNO" else ("🌱" if s_id == "PRIMAVERA" else "⚖")))
		if s_label != "":
			_status_season_label.text = "%s %s" % [s_icon, s_label if _status_strip_panel != null and not _is_touch_mode else (s_short if s_short != "" else s_label)]
			var s_hex: String = str(_cached_season_info.get("color_hex", "#A7E8BD"))
			_status_season_label.add_theme_color_override("font_color", Color(s_hex) if s_hex != "" else Color("#A7E8BD"))
			if _status_strip_panel != null and s_effect != "":
				_status_strip_panel.tooltip_text = "%s: %s" % [s_label, s_effect]
		else:
			_status_season_label.text = "Clássico"
			_status_season_label.add_theme_color_override("font_color", Color("#B7C9BF"))

	if _status_houses_label != null:
		_status_houses_label.text = "🏠 %d/%d" % [_cached_houses_left, _cached_max_houses_bank]
		var h_col: Color = Color("#FF6B6B") if _cached_houses_left <= 0 else (Color("#F5CA5C") if _cached_houses_left <= 5 else Color("#95D5B2"))
		_status_houses_label.add_theme_color_override("font_color", h_col)

	if _status_hotels_label != null:
		_status_hotels_label.text = "🏨 %d/%d" % [_cached_hotels_left, _cached_max_hotels_bank]
		var ht_col: Color = Color("#FF6B6B") if _cached_hotels_left <= 0 else (Color("#F5CA5C") if _cached_hotels_left <= 2 else Color("#95D5B2"))
		_status_hotels_label.add_theme_color_override("font_color", ht_col)

	if _status_next_event_label != null:
		if _cached_next_auction_round > 0:
			var diff_r: int = maxi(0, _cached_next_auction_round - safe_round)
			if diff_r == 0:
				_status_next_event_label.text = "⚖ Leilão: esta rodada"
			elif diff_r == 1:
				_status_next_event_label.text = "⚖ Leilão: próx. rodada"
			else:
				_status_next_event_label.text = "⚖ Leilão: Rod. %d" % _cached_next_auction_round
			_status_next_event_label.add_theme_color_override("font_color", Color("#F5CA5C"))
		else:
			_status_next_event_label.text = "⚖ Leilão: Off"
			_status_next_event_label.add_theme_color_override("font_color", Color("#7F998A"))

func _refresh_strategic_panel() -> void:
	if _strategic_panel == null or _strategic_toggle_btn == null:
		return
	var active_nw: int = 0
	var active_nw_label: String = "P$ 0"
	if _cached_is_team_mode:
		var act_p: Dictionary = _find_cached_player_by_id(_cached_active_pid)
		var act_tid: int = int(act_p.get("team_id", -1))
		if act_tid >= 0:
			active_nw = _dict_lookup_int(_cached_team_net_worths, act_tid, 0)
			active_nw_label = "%s (Equipe)" % UIStyleTokens.format_pila(active_nw)
		else:
			active_nw = _dict_lookup_int(_cached_player_net_worths, _cached_active_pid, 0)
			active_nw_label = UIStyleTokens.format_pila(active_nw)
	else:
		active_nw = _dict_lookup_int(_cached_player_net_worths, _cached_active_pid, 0)
		active_nw_label = UIStyleTokens.format_pila(active_nw)

	var arrow: String = "▲" if _strategic_expanded else "▼"
	_strategic_toggle_btn.text = "📊 Patrimônio: %s • Livres: %d  %s" % [active_nw_label, _cached_free_lots, arrow]

	if not _strategic_expanded:
		return

	if _strategic_table_label != null:
		var auc_hint: String = (" • Próx. leilão: Rod. %d" % _cached_next_auction_round) if _cached_next_auction_round > 0 else ""
		_strategic_table_label.text = "Terrenos livres: %d • Hipotecados: %d%s" % [_cached_free_lots, _cached_mortgaged_total, auc_hint]

	if _strategic_networth_box != null:
		for ch: Node in _strategic_networth_box.get_children():
			ch.queue_free()
		if _cached_is_team_mode:
			var team_buckets: Dictionary[int, Array] = {}
			var team_order: Array[int] = []
			for p: Dictionary in _cached_players:
				var tid: int = int(p.get("team_id", -1))
				if tid < 0:
					continue
				if not team_buckets.has(tid):
					team_buckets[tid] = []
					team_order.append(tid)
				(team_buckets[tid] as Array).append(p)
			team_order.sort_custom(func(a: int, b: int) -> bool:
				return _dict_lookup_int(_cached_team_net_worths, a, 0) > _dict_lookup_int(_cached_team_net_worths, b, 0)
			)
			for tid: int in team_order:
				var members: Array = team_buckets[tid]
				if members.is_empty():
					continue
				var t_name: String = str((members[0] as Dictionary).get("team_name", "Equipe %d" % (tid + 1)))
				var t_nw: int = _dict_lookup_int(_cached_team_net_worths, tid, 0)
				var mem_parts: Array[String] = []
				for mv: Variant in members:
					var mp: Dictionary = mv as Dictionary
					var mpid: int = int(mp.get("id", -1))
					var mnw: int = _dict_lookup_int(_cached_player_net_worths, mpid, 0)
					var mname: String = "%s [BOT]" % str(mp.get("name", "")) if bool(mp.get("is_bot", false)) else str(mp.get("name", ""))
					mem_parts.append("%s: %s" % [mname, UIStyleTokens.format_pila(mnw)])
				var lbl: Label = Label.new()
				lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				lbl.text = "• %s: %s (%s)" % [t_name, UIStyleTokens.format_pila(t_nw), " | ".join(mem_parts)]
				lbl.add_theme_font_size_override("font_size", _fs(12.0))
				lbl.add_theme_color_override("font_color", Color("#E4F2EA"))
				_strategic_networth_box.add_child(lbl)
		else:
			var rank_rows: Array[Dictionary] = []
			for p: Dictionary in _cached_players:
				var p_id: int = int(p.get("id", -1))
				if p_id < 0:
					continue
				rank_rows.append({
					"name": "%s [BOT]" % str(p.get("name", "")) if bool(p.get("is_bot", false)) else str(p.get("name", "")),
					"nw": _dict_lookup_int(_cached_player_net_worths, p_id, 0),
					"bankrupt": bool(p.get("bankrupt", false))
				})
			rank_rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
				return int(a["nw"]) > int(b["nw"])
			)
			for idx: int in range(rank_rows.size()):
				var rr: Dictionary = rank_rows[idx]
				var lbl: Label = Label.new()
				lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				var suffix: String = " (FALIDO)" if bool(rr["bankrupt"]) else ""
				lbl.text = "%dº %s — %s%s" % [idx + 1, str(rr["name"]), UIStyleTokens.format_pila(int(rr["nw"])), suffix]
				lbl.add_theme_font_size_override("font_size", _fs(12.0))
				lbl.add_theme_color_override("font_color", Color("#8FA398") if bool(rr["bankrupt"]) else Color("#E4F2EA"))
				_strategic_networth_box.add_child(lbl)

	if _strategic_objectives_box != null:
		for ch: Node in _strategic_objectives_box.get_children():
			ch.queue_free()
		for obj: Dictionary in _cached_active_objectives:
			var lbl: Label = Label.new()
			lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			var mark: String = "✓ " if bool(obj.get("completed", false)) else "• "
			lbl.text = "%s%s: %s" % [mark, str(obj.get("label", "")), str(obj.get("detail", ""))]
			lbl.add_theme_font_size_override("font_size", _fs(12.0))
			lbl.add_theme_color_override("font_color", Color("#B7FFD6") if bool(obj.get("completed", false)) else Color("#D8ECE0"))
			_strategic_objectives_box.add_child(lbl)

func _build_hero_zone(parent: VBoxContainer) -> void:
	_status_card = PanelContainer.new()
	_status_card_style = _make_panel_style("#15251D", "#D4AF37", 12, 2)
	_status_card.add_theme_stylebox_override("panel", _status_card_style)
	parent.add_child(_status_card)

	var st_margin: MarginContainer = MarginContainer.new()
	st_margin.add_theme_constant_override("margin_left", 10)
	st_margin.add_theme_constant_override("margin_right", 11)
	st_margin.add_theme_constant_override("margin_top", 10)
	st_margin.add_theme_constant_override("margin_bottom", 10)
	_status_card.add_child(st_margin)

	var hero_shell: HBoxContainer = HBoxContainer.new()
	hero_shell.add_theme_constant_override("separation", 10)
	st_margin.add_child(hero_shell)

	var accent: Panel = Panel.new()
	accent.custom_minimum_size = Vector2(6.0, 0.0)
	accent.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_hero_accent_style = StyleBoxFlat.new()
	_hero_accent_style.bg_color = Color("#FFCA3A")
	_hero_accent_style.set_corner_radius_all(3)
	accent.add_theme_stylebox_override("panel", _hero_accent_style)
	hero_shell.add_child(accent)

	var hero_vbox: VBoxContainer = VBoxContainer.new()
	hero_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hero_vbox.add_theme_constant_override("separation", 6)
	hero_shell.add_child(hero_vbox)

	# Faixa compacta de identidade Online (LAN ENet / Servidor Web WSS)
	_build_net_identity_bar_contents(hero_vbox)

	# Linha Superior: Avatar do Peão + Nome + Saldo
	var top_row: HBoxContainer = HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 10)
	top_row.alignment = BoxContainer.ALIGNMENT_CENTER
	hero_vbox.add_child(top_row)

	var av_dim: float = 52.0 if _is_touch_mode else 44.0
	var avatar_frame: PanelContainer = PanelContainer.new()
	avatar_frame.custom_minimum_size = Vector2(av_dim, av_dim)
	_hero_avatar_frame_style = _make_panel_style("#0D1611", "#FFCA3A", 12, 2)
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
	name_cash_row.alignment = BoxContainer.ALIGNMENT_CENTER
	id_vbox.add_child(name_cash_row)

	_hero_name_label = Label.new()
	_hero_name_label.text = "Aguardando..."
	_hero_name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hero_name_label.clip_text = true
	if _bold_font != null:
		_hero_name_label.add_theme_font_override("font", _bold_font)
	_hero_name_label.add_theme_font_size_override("font_size", _fs(18.0))
	_hero_name_label.add_theme_color_override("font_color", Color("#FFFDF5"))
	name_cash_row.add_child(_hero_name_label)

	_hero_money_label = Label.new()
	_hero_money_label.text = "P$ 2.558"
	_hero_money_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hero_money_label.size_flags_horizontal = Control.SIZE_SHRINK_END
	if _bold_font != null:
		_hero_money_label.add_theme_font_override("font", _bold_font)
	_hero_money_label.add_theme_font_size_override("font_size", _fs(19.0))
	_hero_money_label.add_theme_color_override("font_color", Color("#7BF1A8"))
	name_cash_row.add_child(_hero_money_label)

	var meta_row: HBoxContainer = HBoxContainer.new()
	meta_row.add_theme_constant_override("separation", 6)
	meta_row.alignment = BoxContainer.ALIGNMENT_CENTER
	id_vbox.add_child(meta_row)

	var phase_badge: PanelContainer = PanelContainer.new()
	_hero_phase_badge_style = _make_panel_style("#1E4736", "#52B788", 6, 1)
	_hero_phase_badge_style.content_margin_left = 7.0
	_hero_phase_badge_style.content_margin_right = 7.0
	_hero_phase_badge_style.content_margin_top = 2.0
	_hero_phase_badge_style.content_margin_bottom = 2.0
	phase_badge.add_theme_stylebox_override("panel", _hero_phase_badge_style)
	meta_row.add_child(phase_badge)

	_hero_phase_label = Label.new()
	_hero_phase_label.text = "ROLAR"
	if _bold_font != null:
		_hero_phase_label.add_theme_font_override("font", _bold_font)
	_hero_phase_label.add_theme_font_size_override("font_size", _fs(10.0))
	_hero_phase_label.add_theme_color_override("font_color", Color("#E8FFF2"))
	phase_badge.add_child(_hero_phase_label)

	_hero_pawn_name_label = Label.new()
	_hero_pawn_name_label.text = ""
	_hero_pawn_name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hero_pawn_name_label.clip_text = true
	_hero_pawn_name_label.add_theme_font_size_override("font_size", _fs(11.0))
	_hero_pawn_name_label.add_theme_color_override("font_color", Color("#BDD3C6"))
	meta_row.add_child(_hero_pawn_name_label)
	_round_badge = null
	_round_label = null
	_bank_label = null

	# Faixa rebaixada do resumo da casa atual
	var tile_box: PanelContainer = PanelContainer.new()
	var tile_style: StyleBoxFlat = _make_panel_style("#0B1410", "#263B30", 8, 1)
	tile_style.content_margin_left = 10.0
	tile_style.content_margin_right = 10.0
	tile_style.content_margin_top = 6.0
	tile_style.content_margin_bottom = 6.0
	tile_box.add_theme_stylebox_override("panel", tile_style)
	hero_vbox.add_child(tile_box)

	_tile_info_label = Label.new()
	_tile_info_label.text = "Casa atual: -"
	_tile_info_label.add_theme_font_size_override("font_size", _fs(12.0))
	_tile_info_label.add_theme_color_override("font_color", Color("#EFF6F2"))
	_tile_info_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tile_box.add_child(_tile_info_label)

	_mission_bar = PanelContainer.new()
	_mission_bar.visible = false
	_mission_bar_style = _make_panel_style("#182112", "#D4AF37", 8, 1)
	_mission_bar_style.content_margin_left = 10.0
	_mission_bar_style.content_margin_right = 10.0
	_mission_bar_style.content_margin_top = 4.0
	_mission_bar_style.content_margin_bottom = 4.0
	_mission_bar.add_theme_stylebox_override("panel", _mission_bar_style)
	hero_vbox.add_child(_mission_bar)

	_mission_label = Label.new()
	_mission_label.text = ""
	_mission_label.add_theme_font_size_override("font_size", _fs(11.0))
	_mission_label.add_theme_color_override("font_color", Color("#F6DF8F"))
	_mission_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_mission_bar.add_child(_mission_label)

func _build_tabs_zone(parent: VBoxContainer) -> void:
	# Seletor segmentado de 2 abas (Estanceiros | Diário) — gestão de escrituras centralizada na Carta do Lote
	var tabs_bar: HBoxContainer = HBoxContainer.new()
	tabs_bar.add_theme_constant_override("separation", 6)
	parent.add_child(tabs_bar)

	var tab_titles: Array[String] = ["Estanceiros", "Diário"]
	_tab_buttons.clear()
	for i: int in range(tab_titles.size()):
		var t_btn: Button = Button.new()
		t_btn.text = tab_titles[i]
		t_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var tab_idx: int = i
		t_btn.pressed.connect(func() -> void: _switch_tab(tab_idx))
		tabs_bar.add_child(t_btn)
		_tab_buttons.append(t_btn)

	# Container principal das abas (expande verticalmente sem aperto e sem empurrar o dock)
	var tab_frame: PanelContainer = PanelContainer.new()
	tab_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tab_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tab_frame.custom_minimum_size = Vector2(0.0, 96.0)
	tab_frame.clip_contents = true
	var tf_style: StyleBoxFlat = _make_panel_style("#131D18", "#273B30", 12, 1)
	tf_style.content_margin_left = 10.0
	tf_style.content_margin_right = 10.0
	tf_style.content_margin_top = 10.0
	tf_style.content_margin_bottom = 10.0
	tab_frame.add_theme_stylebox_override("panel", tf_style)
	parent.add_child(tab_frame)

	_tab_panels.clear()

	# --- ABA 0: ESTANCEIROS + TICKER RECENTE ---
	var players_tab: VBoxContainer = VBoxContainer.new()
	players_tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	players_tab.size_flags_vertical = Control.SIZE_EXPAND_FILL
	players_tab.add_theme_constant_override("separation", 8)
	tab_frame.add_child(players_tab)
	_tab_panels.append(players_tab)

	var players_scroll: ScrollContainer = ScrollContainer.new()
	players_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	players_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	players_scroll.custom_minimum_size = Vector2(0.0, 64.0)
	players_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	players_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	players_tab.add_child(players_scroll)

	_players_box = VBoxContainer.new()
	_players_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_players_box.add_theme_constant_override("separation", 6)
	players_scroll.add_child(_players_box)

	_ticker_panel = PanelContainer.new()
	_ticker_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ticker_panel.size_flags_vertical = Control.SIZE_SHRINK_END
	_ticker_panel.custom_minimum_size = Vector2(0.0, 148.0 if not _is_touch_mode else 156.0)
	_ticker_panel.clip_contents = true
	var tk_style: StyleBoxFlat = _make_panel_style("#0B130F", "#2A4033", 9, 1)
	tk_style.content_margin_left = 10.0
	tk_style.content_margin_right = 10.0
	tk_style.content_margin_top = 8.0
	tk_style.content_margin_bottom = 8.0
	_ticker_panel.add_theme_stylebox_override("panel", tk_style)
	players_tab.add_child(_ticker_panel)

	var tk_vbox: VBoxContainer = VBoxContainer.new()
	tk_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tk_vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tk_vbox.add_theme_constant_override("separation", 5)
	_ticker_panel.add_child(tk_vbox)

	_ticker_hdr_label = Label.new()
	_ticker_hdr_label.text = "ÚLTIMAS ATUALIZAÇÕES"
	if _bold_font != null:
		_ticker_hdr_label.add_theme_font_override("font", _bold_font)
	_ticker_hdr_label.add_theme_font_size_override("font_size", _fs(10.5))
	_ticker_hdr_label.add_theme_color_override("font_color", Color("#E9C46A"))
	tk_vbox.add_child(_ticker_hdr_label)

	_ticker_scroll = ScrollContainer.new()
	_ticker_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ticker_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_ticker_scroll.custom_minimum_size = Vector2(0.0, 96.0)
	_ticker_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_ticker_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	tk_vbox.add_child(_ticker_scroll)

	_ticker_label = Label.new()
	_ticker_label.text = "Partida pronta para começar."
	_ticker_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_ticker_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ticker_label.add_theme_font_size_override("font_size", _fs(12.0))
	_ticker_label.add_theme_color_override("font_color", Color("#D8E6DD"))
	_ticker_scroll.add_child(_ticker_label)

	# --- ABA 1: DIÁRIO COMPLETO DA RODADA (COM FILTRO RÁPIDO) ---
	var log_tab: VBoxContainer = VBoxContainer.new()
	log_tab.size_flags_vertical = Control.SIZE_EXPAND_FILL
	log_tab.add_theme_constant_override("separation", 6)
	log_tab.visible = false
	tab_frame.add_child(log_tab)
	_tab_panels.append(log_tab)

	var log_filter_row: HBoxContainer = HBoxContainer.new()
	log_filter_row.add_theme_constant_override("separation", 4)
	log_tab.add_child(log_filter_row)

	_log_filter_btns.clear()
	var lf_specs: Array[Array] = [
		["all", "Tudo"],
		["trades", "Negócios"],
		["auctions", "Leilões"],
		["cards", "Cartas"]
	]
	for spec: Array in lf_specs:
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
	_log_scroll.custom_minimum_size = Vector2(0.0, 64.0)
	_log_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_log_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	log_tab.add_child(_log_scroll)

	_log_label = Label.new()
	_log_label.text = ""
	_log_label.add_theme_font_size_override("font_size", _fs(13.0))
	_log_label.add_theme_color_override("font_color", Color("#DDE8E1"))
	_log_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_log_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_log_scroll.add_child(_log_label)

func _build_action_dock_zone(parent: VBoxContainer) -> void:
	_dock_card = PanelContainer.new()
	_dock_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_dock_card.size_flags_vertical = Control.SIZE_SHRINK_END
	_dock_card.custom_minimum_size = Vector2(0.0, _bh(108.0))
	var dk_style: StyleBoxFlat = _make_panel_style("#14211A", "#324A3D", 12, 1)
	dk_style.content_margin_left = 10.0
	dk_style.content_margin_right = 10.0
	dk_style.content_margin_top = 10.0
	dk_style.content_margin_bottom = 10.0
	_dock_card.add_theme_stylebox_override("panel", dk_style)
	parent.add_child(_dock_card)

	var dock_vbox: VBoxContainer = VBoxContainer.new()
	dock_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dock_vbox.add_theme_constant_override("separation", 8)
	_dock_card.add_child(dock_vbox)

	# Banner calmo quando for turno de Bot
	_bot_banner = PanelContainer.new()
	_bot_banner.visible = false
	var bb_style: StyleBoxFlat = _make_panel_style("#132833", "#4EA8DE", 10, 1)
	bb_style.content_margin_left = 12.0
	bb_style.content_margin_right = 12.0
	bb_style.content_margin_top = 14.0
	bb_style.content_margin_bottom = 14.0
	_bot_banner.add_theme_stylebox_override("panel", bb_style)
	dock_vbox.add_child(_bot_banner)

	_bot_banner_label = Label.new()
	_bot_banner_label.text = "Turno do Bot..."
	_bot_banner_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if _bold_font != null:
		_bot_banner_label.add_theme_font_override("font", _bold_font)
	_bot_banner_label.add_theme_font_size_override("font_size", _fs(14.0))
	_bot_banner_label.add_theme_color_override("font_color", Color("#9BE0FF"))
	_bot_banner.add_child(_bot_banner_label)

	# Controles Humanos Contextuais
	_human_dock_vbox = VBoxContainer.new()
	_human_dock_vbox.add_theme_constant_override("separation", 8)
	dock_vbox.add_child(_human_dock_vbox)

	# Faixa Contextual do Xadrez (visível apenas quando preso)
	_jail_row = HBoxContainer.new()
	_jail_row.add_theme_constant_override("separation", 6)
	_jail_row.visible = false
	_human_dock_vbox.add_child(_jail_row)

	var jail_h: float = _bh(38.0)
	var jail_fs: int = _fs(12.0)

	_btn_bail = Button.new()
	_btn_bail.text = "Fiança P$50"
	_btn_bail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_apply_button_theme(_btn_bail, "#4D371F", "#6B4D2B", "#382716", "#E9C46A", Color("#FFF3D1"), false, jail_h, jail_fs, 8.0, true)
	_btn_bail.pressed.connect(func() -> void: bail_pressed.emit())
	_jail_row.add_child(_btn_bail)

	_btn_jail_card = Button.new()
	_btn_jail_card.text = "Carta Livre"
	_btn_jail_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_apply_button_theme(_btn_jail_card, "#1D4540", "#275E57", "#14312D", "#4EA8DE", Color.WHITE, false, jail_h, jail_fs, 8.0, true)
	_btn_jail_card.pressed.connect(func() -> void: use_jail_card_pressed.emit())
	_jail_row.add_child(_btn_jail_card)

	# Linha Principal (Hero Action: Rolar Dados OU Comprar/Recusar OU Passar a Vez)
	_primary_action_row = HBoxContainer.new()
	_primary_action_row.add_theme_constant_override("separation", 8)
	_human_dock_vbox.add_child(_primary_action_row)

	var prim_h: float = _bh(48.0)
	var prim_fs: int = _fs(15.0)

	_btn_roll = Button.new()
	_btn_roll.text = "Rolar Dados"
	_btn_roll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_apply_button_theme(_btn_roll, "#E5BE52", "#F6D472", "#CCA53A", "#FFF2C6", Color("#101713"), true, prim_h, prim_fs, 12.0, true)
	_btn_roll.pressed.connect(func() -> void: roll_pressed.emit())
	_primary_action_row.add_child(_btn_roll)

	_btn_buy = Button.new()
	_btn_buy.text = "Comprar"
	_btn_buy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_buy.size_flags_stretch_ratio = 1.35
	_apply_button_theme(_btn_buy, "#248762", "#2FA87B", "#1A6649", "#A8FF78", Color.WHITE, true, prim_h, prim_fs, 10.0, true)
	_btn_buy.pressed.connect(func() -> void: buy_pressed.emit())
	_primary_action_row.add_child(_btn_buy)

	_btn_decline = Button.new()
	_btn_decline.text = "Recusar"
	_btn_decline.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_decline.size_flags_stretch_ratio = 0.75
	_apply_button_theme(_btn_decline, "#3A4840", "#4C5E54", "#2B3630", "#E9C46A", Color("#F5F9F6"), false, prim_h, _fs(14.0), 10.0, true)
	_btn_decline.pressed.connect(func() -> void: decline_buy_pressed.emit())
	_primary_action_row.add_child(_btn_decline)

	_btn_end_turn = Button.new()
	_btn_end_turn.text = "Passar a Vez"
	_btn_end_turn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_apply_button_theme(_btn_end_turn, "#227557", "#2C946E", "#185740", "#A8FF78", Color.WHITE, true, prim_h, prim_fs, 12.0, true)
	_btn_end_turn.pressed.connect(func() -> void: end_turn_pressed.emit())
	_primary_action_row.add_child(_btn_end_turn)

	# Linha Secundária (Negociar + Atalho Escrituras)
	_secondary_action_row = HBoxContainer.new()
	_secondary_action_row.add_theme_constant_override("separation", 8)
	_human_dock_vbox.add_child(_secondary_action_row)

	var sec_h: float = _bh(38.0)
	var sec_fs: int = _fs(13.0)

	_btn_trade_open = Button.new()
	_btn_trade_open.text = "Negociar"
	_btn_trade_open.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_apply_button_theme(_btn_trade_open, "#1B3345", "#264861", "#142633", "#4EA8DE", Color("#E4F5FF"), false, sec_h, sec_fs, 10.0, true)
	_btn_trade_open.pressed.connect(show_trade_modal)
	_secondary_action_row.add_child(_btn_trade_open)

	if not _is_touch_mode:
		_btn_cart_open = Button.new()
		_btn_cart_open.text = "Obras"
		_btn_cart_open.tooltip_text = "Abrir Carrinho de Obras para construir casas e hotéis nos seus monopólios"
		_btn_cart_open.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_apply_button_theme(_btn_cart_open, "#1D3B2F", "#285241", "#132920", "#52B788", Color("#E8FFF2"), false, sec_h, sec_fs, 10.0, true)
		_btn_cart_open.pressed.connect(func() -> void: show_construction_cart_modal(""))
		_secondary_action_row.add_child(_btn_cart_open)

	_btn_deeds_jump = Button.new()
	_btn_deeds_jump.text = "Escrituras (0)"
	_btn_deeds_jump.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_apply_button_theme(_btn_deeds_jump, "#1B2E25", "#254033", "#13211A", "#52B788", Color("#E9F5EE"), false, sec_h, sec_fs, 10.0, true)
	_btn_deeds_jump.pressed.connect(func() -> void:
		if _cached_active_pid >= 0:
			player_inspected.emit(_cached_active_pid)
	)
	_secondary_action_row.add_child(_btn_deeds_jump)

func _switch_tab(tab_idx: int) -> void:
	_active_tab = clampi(tab_idx, 0, _tab_panels.size() - 1)
	var tab_h: float = _bh(36.0)
	var tab_fs: int = _fs(12.5)
	for i: int in range(_tab_panels.size()):
		_tab_panels[i].visible = (i == _active_tab)
	for i: int in range(_tab_buttons.size()):
		if i == _active_tab:
			_apply_button_theme(_tab_buttons[i], "#234938", "#2C5C47", "#1A372A", "#E9C46A", Color("#FFF6D6"), true, tab_h, tab_fs, 8.0, true)
		else:
			_apply_button_theme(_tab_buttons[i], "#15211B", "#1E2E26", "#101914", "#2B4035", Color("#A7BDB0"), false, tab_h, tab_fs, 8.0, false)

# --- Camada de Modais Dedicados (Layer 20) ---

func _build_modals() -> void:
	_ensure_tactical_ping_toast()
	_modal_layer = CanvasLayer.new()
	_modal_layer.layer = 20
	add_child(_modal_layer)

	_build_deed_modal()
	_build_construction_cart_modal()
	_build_trade_modal()
	_build_trade_confirm_modal()
	_build_auction_modal()
	_build_pause_modal()
	_build_help_modal()
	_build_trophies_modal()
	_build_tutorial_modal()
	_build_victory_modal()
	_build_chance_card_modal()
	_build_settings_modal()
	_build_portfolio_modal()
	_build_transition_overlay()

func _create_modal_backdrop(on_dismiss: Callable) -> Control:
	var overlay: Control = Control.new()
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.visible = false
	_modal_layer.add_child(overlay)

	var dim: ColorRect = ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.04, 0.03, 0.80)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	if on_dismiss.is_valid():
		dim.gui_input.connect(func(ev: InputEvent) -> void:
			if ev is InputEventMouseButton:
				var mb: InputEventMouseButton = ev
				if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
					on_dismiss.call()
		)
	overlay.add_child(dim)
	return overlay

func _enable_modal_drag(card: PanelContainer, handle: Control, overlay: Control = null) -> void:
	if card == null or handle == null:
		return
	card.set_meta("drag_offset", Vector2.ZERO)
	card.set_meta("drag_active", false)
	card.set_meta("drag_last_mouse", Vector2.ZERO)
	handle.mouse_filter = Control.MOUSE_FILTER_STOP
	handle.mouse_default_cursor_shape = Control.CURSOR_MOVE
	if handle.tooltip_text == "":
		handle.tooltip_text = "Arraste para mover a janela"
	handle.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton:
			var mb: InputEventMouseButton = ev
			if mb.button_index == MOUSE_BUTTON_LEFT:
				card.set_meta("drag_active", mb.pressed)
				card.set_meta("drag_last_mouse", mb.global_position)
		elif ev is InputEventMouseMotion:
			if bool(card.get_meta("drag_active", false)):
				var mm: InputEventMouseMotion = ev
				var prev_pos: Variant = card.get_meta("drag_last_mouse", mm.global_position)
				var delta: Vector2 = mm.global_position - (prev_pos as Vector2 if prev_pos is Vector2 else mm.global_position)
				card.set_meta("drag_last_mouse", mm.global_position)
				drag_modal_by(card, delta)
	)
	var center_parent: Container = card.get_parent() as Container
	if center_parent != null:
		center_parent.sort_children.connect(func() -> void: _apply_modal_drag_offset(card))
	if overlay != null:
		overlay.visibility_changed.connect(func() -> void:
			if not overlay.visible:
				reset_modal_drag(card)
			else:
				call_deferred("reset_modal_drag", card)
		)

func _add_modal_brand_banner(parent_vb: VBoxContainer, title_lbl: Label, banner_h: float = 58.0) -> PanelContainer:
	var banner_card: PanelContainer = PanelContainer.new()
	banner_card.clip_contents = true
	banner_card.custom_minimum_size = Vector2(0.0, banner_h)
	var b_sb: StyleBoxFlat = _make_panel_style("#14241C", "#C9A227", 11, 1)
	banner_card.add_theme_stylebox_override("panel", b_sb)
	parent_vb.add_child(banner_card)

	if _brand_banner_tex != null:
		var bg_tex: TextureRect = TextureRect.new()
		bg_tex.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		bg_tex.texture = _brand_banner_tex
		bg_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		bg_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		bg_tex.modulate = Color(1.0, 1.0, 1.0, 0.52)
		bg_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
		banner_card.add_child(bg_tex)

	var veil: ColorRect = ColorRect.new()
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	veil.color = Color(0.04, 0.08, 0.055, 0.70)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	banner_card.add_child(veil)

	var bm: MarginContainer = MarginContainer.new()
	bm.add_theme_constant_override("margin_left", 12)
	bm.add_theme_constant_override("margin_right", 12)
	bm.add_theme_constant_override("margin_top", 8)
	bm.add_theme_constant_override("margin_bottom", 8)
	banner_card.add_child(bm)

	var center_hb: HBoxContainer = HBoxContainer.new()
	center_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	center_hb.add_theme_constant_override("separation", 10)
	bm.add_child(center_hb)

	if _brand_emblem_tex != null:
		var emb: TextureRect = TextureRect.new()
		emb.texture = _brand_emblem_tex
		var dim: float = maxf(26.0, banner_h - 22.0)
		emb.custom_minimum_size = Vector2(dim, dim)
		emb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		emb.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		emb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		center_hb.add_child(emb)

	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center_hb.add_child(title_lbl)
	return banner_card

func _build_transition_overlay() -> void:
	_transition_overlay = Control.new()
	_transition_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_transition_overlay.visible = false
	_transition_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_modal_layer.add_child(_transition_overlay)

	if _brand_banner_tex != null:
		var bg_t: TextureRect = TextureRect.new()
		bg_t.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		bg_t.texture = _brand_banner_tex
		bg_t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		bg_t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		bg_t.modulate = Color(1.0, 1.0, 1.0, 0.55)
		_transition_overlay.add_child(bg_t)

	var veil: ColorRect = ColorRect.new()
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	veil.color = Color(0.035, 0.068, 0.048, 0.78)
	_transition_overlay.add_child(veil)

	var cc: CenterContainer = CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_transition_overlay.add_child(cc)

	var card: PanelContainer = PanelContainer.new()
	card.custom_minimum_size = Vector2(440.0 if _is_touch_mode else 520.0, 0.0)
	var c_sb: StyleBoxFlat = _make_panel_style("#0F1A14", "#D4AF37", 18, 2)
	c_sb.bg_color = Color(0.06, 0.11, 0.08, 0.94)
	c_sb.content_margin_left = 24.0
	c_sb.content_margin_right = 24.0
	c_sb.content_margin_top = 22.0
	c_sb.content_margin_bottom = 22.0
	card.add_theme_stylebox_override("panel", c_sb)
	cc.add_child(card)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 10)
	card.add_child(vb)

	if _brand_emblem_tex != null:
		var emb: TextureRect = TextureRect.new()
		emb.texture = _brand_emblem_tex
		emb.custom_minimum_size = Vector2(76.0, 76.0)
		emb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		emb.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		vb.add_child(emb)

	_transition_title_lbl = Label.new()
	_transition_title_lbl.text = "MAGNATA DO PAMPA"
	_transition_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if _bold_font != null:
		_transition_title_lbl.add_theme_font_override("font", _bold_font)
	_transition_title_lbl.add_theme_font_size_override("font_size", _fs(22.0))
	_transition_title_lbl.add_theme_color_override("font_color", Color("#F5D06F"))
	vb.add_child(_transition_title_lbl)

	_transition_sub_lbl = Label.new()
	_transition_sub_lbl.text = "Preparando mesa no galpão..."
	_transition_sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_transition_sub_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_transition_sub_lbl.add_theme_font_size_override("font_size", _fs(14.0))
	_transition_sub_lbl.add_theme_color_override("font_color", Color("#CFE6D8"))
	vb.add_child(_transition_sub_lbl)

func show_transition_banner(title_txt: String, sub_txt: String) -> void:
	if _transition_overlay == null:
		return
	if _transition_title_lbl != null:
		_transition_title_lbl.text = title_txt if title_txt != "" else "MAGNATA DO PAMPA"
	if _transition_sub_lbl != null:
		_transition_sub_lbl.text = sub_txt if sub_txt != "" else "Preparando partida..."
	_transition_overlay.move_to_front()
	_transition_overlay.visible = true

func hide_transition_banner() -> void:
	if _transition_overlay != null:
		_transition_overlay.visible = false

func reset_modal_drag(card: PanelContainer) -> void:
	if card == null:
		return
	card.set_meta("drag_offset", Vector2.ZERO)
	card.set_meta("drag_active", false)
	_apply_modal_drag_offset(card)

func drag_modal_by(card: PanelContainer, delta: Vector2) -> void:
	if card == null:
		return
	var raw_offset: Variant = card.get_meta("drag_offset", Vector2.ZERO)
	var cur_offset: Vector2 = raw_offset as Vector2 if raw_offset is Vector2 else Vector2.ZERO
	card.set_meta("drag_offset", cur_offset + delta)
	_apply_modal_drag_offset(card)

func _apply_modal_drag_offset(card: PanelContainer) -> void:
	if card == null:
		return
	var parent_ctrl: Control = card.get_parent() as Control
	var vp_size: Vector2 = Vector2(1280.0, 720.0)
	if parent_ctrl != null and parent_ctrl.size.x > 0.0 and parent_ctrl.size.y > 0.0:
		vp_size = parent_ctrl.size
	elif get_viewport() != null:
		vp_size = get_viewport().get_visible_rect().size
	var c_size: Vector2 = card.size
	if c_size.x <= 1.0 or c_size.y <= 1.0:
		c_size = card.get_combined_minimum_size()
	var base_pos: Vector2 = (vp_size - c_size) * 0.5
	var raw_offset: Variant = card.get_meta("drag_offset", Vector2.ZERO)
	var offset: Vector2 = raw_offset as Vector2 if raw_offset is Vector2 else Vector2.ZERO
	if offset == Vector2.ZERO:
		card.position = Vector2(clampf(base_pos.x, 8.0, maxf(8.0, vp_size.x - c_size.x - 8.0)), clampf(base_pos.y, 8.0, maxf(8.0, vp_size.y - c_size.y - 8.0)))
		return
	var desired: Vector2 = base_pos + offset
	var max_x: float = maxf(8.0, vp_size.x - c_size.x - 8.0)
	var max_y: float = maxf(8.0, vp_size.y - c_size.y - 8.0)
	var clamped: Vector2 = Vector2(clampf(desired.x, 8.0, max_x), clampf(desired.y, 8.0, max_y))
	card.set_meta("drag_offset", clamped - base_pos)
	card.position = clamped

# 1. Modal de Inspeção & Gestão Direta da Carta do Lote (Bottom Sheet Android / Painel Lateral Desktop)
func _make_deed_kpi_card(title_text: String) -> Dictionary:
	var card: PanelContainer = PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var kpi_sb: StyleBoxFlat = _make_panel_style(UIStyleTokens.DS_SURFACE_CONTAINER, UIStyleTokens.DS_OUTLINE, 8, 1)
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
	t_lbl.add_theme_font_size_override("font_size", _fs(11.0))
	t_lbl.add_theme_color_override("font_color", Color(UIStyleTokens.DS_ON_SURFACE_VARIANT))
	vb.add_child(t_lbl)

	var v_lbl: Label = Label.new()
	v_lbl.text = "—"
	if _bold_font != null:
		v_lbl.add_theme_font_override("font", _bold_font)
	v_lbl.add_theme_font_size_override("font_size", _fs(15.0))
	v_lbl.add_theme_color_override("font_color", Color(UIStyleTokens.DS_PRIMARY))
	vb.add_child(v_lbl)

	return { "card": card, "title": t_lbl, "value": v_lbl }

func _build_deed_modal() -> void:
	_deed_overlay = _create_modal_backdrop(hide_deed_modal)
	if _deed_overlay.get_child_count() > 0 and _deed_overlay.get_child(0) is ColorRect:
		(_deed_overlay.get_child(0) as ColorRect).color = Color(0.02, 0.04, 0.03, 0.45)
	_deed_overlay.resized.connect(_layout_deed_modal)
	_deed_mortgage_hatch_tex = UIStyleTokens.create_mortgage_hatch_texture(8)

	_deed_card = PanelContainer.new()
	_deed_card.clip_contents = true
	_deed_card.mouse_filter = Control.MOUSE_FILTER_STOP
	_deed_card_style = _make_panel_style(UIStyleTokens.DS_SURFACE_DIM, UIStyleTokens.DS_PRIMARY, 0, 2)
	_deed_card_style.content_margin_left = 0.0
	_deed_card_style.content_margin_right = 0.0
	_deed_card_style.content_margin_top = 0.0
	_deed_card_style.content_margin_bottom = 0.0
	_deed_card.add_theme_stylebox_override("panel", _deed_card_style)
	_deed_overlay.add_child(_deed_card)

	var card_vbox: VBoxContainer = VBoxContainer.new()
	card_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card_vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card_vbox.add_theme_constant_override("separation", 0)
	_deed_card.add_child(card_vbox)

	# Alça centralizada visível apenas no Bottom Sheet mobile (56x6px)
	_deed_drag_pill_row = HBoxContainer.new()
	_deed_drag_pill_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_deed_drag_pill_row.custom_minimum_size = Vector2(0.0, 22.0)
	_deed_drag_pill_row.visible = false
	card_vbox.add_child(_deed_drag_pill_row)

	var drag_pill: PanelContainer = PanelContainer.new()
	drag_pill.custom_minimum_size = Vector2(56.0, 6.0)
	drag_pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	drag_pill.add_theme_stylebox_override("panel", _make_panel_style(UIStyleTokens.DS_OUTLINE_VARIANT, UIStyleTokens.DS_OUTLINE_VARIANT, 3, 0))
	_deed_drag_pill_row.add_child(drag_pill)

	# Faixa de grupo de cor + título (mobile) + botão fechar
	_deed_banner = PanelContainer.new()
	_deed_banner.clip_contents = true
	_deed_banner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var banner_style: StyleBoxFlat = StyleBoxFlat.new()
	banner_style.bg_color = Color("#2D6A4F")
	banner_style.set_content_margin_all(0.0)
	_deed_banner.add_theme_stylebox_override("panel", banner_style)
	card_vbox.add_child(_deed_banner)

	_deed_banner_hatch_rect = TextureRect.new()
	_deed_banner_hatch_rect.texture = _deed_mortgage_hatch_tex
	_deed_banner_hatch_rect.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_deed_banner_hatch_rect.stretch_mode = TextureRect.STRETCH_TILE
	_deed_banner_hatch_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_deed_banner_hatch_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_deed_banner_hatch_rect.visible = false
	_deed_banner.add_child(_deed_banner_hatch_rect)

	var b_margin: MarginContainer = MarginContainer.new()
	b_margin.add_theme_constant_override("margin_left", 16)
	b_margin.add_theme_constant_override("margin_right", 16)
	b_margin.add_theme_constant_override("margin_top", 6)
	b_margin.add_theme_constant_override("margin_bottom", 6)
	_deed_banner.add_child(b_margin)

	var b_hbox: HBoxContainer = HBoxContainer.new()
	b_hbox.add_theme_constant_override("separation", 10)
	b_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	b_margin.add_child(b_hbox)

	var b_left_vbox: VBoxContainer = VBoxContainer.new()
	b_left_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_left_vbox.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b_left_vbox.add_theme_constant_override("separation", 2)
	b_hbox.add_child(b_left_vbox)

	_deed_group_label = Label.new()
	_deed_group_label.text = "ESCRITURA"
	_deed_group_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if _bold_font != null:
		_deed_group_label.add_theme_font_override("font", _bold_font)
	_deed_group_label.add_theme_font_size_override("font_size", _fs(11.5))
	b_left_vbox.add_child(_deed_group_label)

	_deed_banner_title_label = Label.new()
	_deed_banner_title_label.text = "Propriedade"
	_deed_banner_title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if _bold_font != null:
		_deed_banner_title_label.add_theme_font_override("font", _bold_font)
	_deed_banner_title_label.add_theme_font_size_override("font_size", _fs(18.0))
	b_left_vbox.add_child(_deed_banner_title_label)

	_deed_close_top_btn = Button.new()
	_deed_close_top_btn.text = "Voltar" if _is_touch_mode else "[ESC]"
	_deed_close_top_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_deed_close_top_btn.pressed.connect(hide_deed_modal)
	b_hbox.add_child(_deed_close_top_btn)

	# Faixa diagonal hachurada de Hipoteca (visível quando hipotecada)
	_deed_mortgage_banner = PanelContainer.new()
	_deed_mortgage_banner.visible = false
	_deed_mortgage_banner.clip_contents = true
	_deed_mortgage_banner.custom_minimum_size = Vector2(0.0, 30.0)
	var mb_style: StyleBoxFlat = StyleBoxFlat.new()
	mb_style.bg_color = Color(UIStyleTokens.DS_SURFACE_DIM)
	mb_style.set_content_margin_all(0.0)
	_deed_mortgage_banner.add_theme_stylebox_override("panel", mb_style)
	card_vbox.add_child(_deed_mortgage_banner)

	_deed_mortgage_hatch_rect = TextureRect.new()
	_deed_mortgage_hatch_rect.texture = _deed_mortgage_hatch_tex
	_deed_mortgage_hatch_rect.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_deed_mortgage_hatch_rect.stretch_mode = TextureRect.STRETCH_TILE
	_deed_mortgage_hatch_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_deed_mortgage_hatch_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_deed_mortgage_banner.add_child(_deed_mortgage_hatch_rect)

	var mb_center: CenterContainer = CenterContainer.new()
	mb_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_deed_mortgage_banner.add_child(mb_center)

	_deed_mortgage_banner_label = Label.new()
	_deed_mortgage_banner_label.text = "HIPOTECADA • SEM ALUGUEL"
	_deed_mortgage_banner_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if _bold_font != null:
		_deed_mortgage_banner_label.add_theme_font_override("font", _bold_font)
	_deed_mortgage_banner_label.add_theme_font_size_override("font_size", _fs(12.0))
	_deed_mortgage_banner_label.add_theme_color_override("font_color", Color(UIStyleTokens.DS_ON_SURFACE))
	_deed_mortgage_banner_label.add_theme_color_override("font_outline_color", Color(UIStyleTokens.DS_SURFACE_DIM))
	_deed_mortgage_banner_label.add_theme_constant_override("outline_size", 4)
	mb_center.add_child(_deed_mortgage_banner_label)

	# Cabeçalho Desktop: título + proprietário + arte do lote à direita
	var hdr_info_margin: MarginContainer = MarginContainer.new()
	hdr_info_margin.add_theme_constant_override("margin_left", 20)
	hdr_info_margin.add_theme_constant_override("margin_right", 20)
	hdr_info_margin.add_theme_constant_override("margin_top", 12)
	hdr_info_margin.add_theme_constant_override("margin_bottom", 10)
	card_vbox.add_child(hdr_info_margin)

	_deed_header_info_row = HBoxContainer.new()
	_deed_header_info_row.add_theme_constant_override("separation", 12)
	hdr_info_margin.add_child(_deed_header_info_row)
	hdr_info_margin.set_meta("is_deed_header_info_wrap", true)

	var hdr_left: VBoxContainer = VBoxContainer.new()
	hdr_left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr_left.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hdr_left.add_theme_constant_override("separation", 3)
	_deed_header_info_row.add_child(hdr_left)

	_deed_title_label = Label.new()
	_deed_title_label.text = "Propriedade"
	_deed_title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if _bold_font != null:
		_deed_title_label.add_theme_font_override("font", _bold_font)
	_deed_title_label.add_theme_font_size_override("font_size", _fs(22.0))
	_deed_title_label.add_theme_color_override("font_color", Color(UIStyleTokens.DS_ON_SURFACE))
	hdr_left.add_child(_deed_title_label)

	_deed_owner_header_label = Label.new()
	_deed_owner_header_label.text = "Disponível (Banco)"
	_deed_owner_header_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_deed_owner_header_label.add_theme_font_size_override("font_size", _fs(12.5))
	_deed_owner_header_label.add_theme_color_override("font_color", Color(UIStyleTokens.DS_ON_SURFACE_VARIANT))
	hdr_left.add_child(_deed_owner_header_label)

	_deed_readonly_badge = PanelContainer.new()
	_deed_readonly_badge.visible = false
	_deed_readonly_badge.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var ro_style: StyleBoxFlat = _make_panel_style("#162A42", "#D4A017", 6, 1)
	ro_style.content_margin_left = 8.0
	ro_style.content_margin_right = 8.0
	ro_style.content_margin_top = 2.0
	ro_style.content_margin_bottom = 2.0
	_deed_readonly_badge.add_theme_stylebox_override("panel", ro_style)
	hdr_left.add_child(_deed_readonly_badge)

	var ro_lbl: Label = Label.new()
	ro_lbl.text = "Somente Leitura • Consulta"
	if _bold_font != null:
		ro_lbl.add_theme_font_override("font", _bold_font)
	ro_lbl.add_theme_font_size_override("font_size", _fs(11.0))
	ro_lbl.add_theme_color_override("font_color", Color("#F5D06F"))
	_deed_readonly_badge.add_child(ro_lbl)

	_deed_header_art_frame = PanelContainer.new()
	_deed_header_art_frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_deed_header_art_frame.add_theme_stylebox_override("panel", _make_panel_style("#101814", UIStyleTokens.DS_PRIMARY, 8, 1))
	_deed_header_info_row.add_child(_deed_header_art_frame)

	_deed_header_art = TextureRect.new()
	_deed_header_art.custom_minimum_size = Vector2(54.0, 54.0)
	_deed_header_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_deed_header_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_deed_header_art_frame.add_child(_deed_header_art)

	# Barra fixa de 3 KPIs (sem rolagem)
	var kpi_margin: MarginContainer = MarginContainer.new()
	kpi_margin.add_theme_constant_override("margin_left", 16)
	kpi_margin.add_theme_constant_override("margin_right", 16)
	kpi_margin.add_theme_constant_override("margin_top", 8)
	kpi_margin.add_theme_constant_override("margin_bottom", 8)
	card_vbox.add_child(kpi_margin)

	_deed_kpi_row = HBoxContainer.new()
	_deed_kpi_row.add_theme_constant_override("separation", 8)
	_deed_kpi_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	kpi_margin.add_child(_deed_kpi_row)

	var kpi_price: Dictionary = _make_deed_kpi_card("Preço Base")
	_deed_kpi_price_val = kpi_price["value"] as Label
	_deed_kpi_row.add_child(kpi_price["card"] as PanelContainer)

	var kpi_rent: Dictionary = _make_deed_kpi_card("Aluguel")
	_deed_kpi_rent_title = kpi_rent["title"] as Label
	_deed_kpi_rent_val = kpi_rent["value"] as Label
	_deed_kpi_rent_val.add_theme_color_override("font_color", Color(UIStyleTokens.DS_ON_SURFACE))
	_deed_kpi_row.add_child(kpi_rent["card"] as PanelContainer)

	var kpi_group: Dictionary = _make_deed_kpi_card("Grupo")
	_deed_kpi_group_val = kpi_group["value"] as Label
	_deed_kpi_row.add_child(kpi_group["card"] as PanelContainer)

	# Simulador de Rentabilidade de 6 degraus (PROPERTY)
	var sim_margin: MarginContainer = MarginContainer.new()
	sim_margin.add_theme_constant_override("margin_left", 16)
	sim_margin.add_theme_constant_override("margin_right", 16)
	sim_margin.add_theme_constant_override("margin_top", 2)
	sim_margin.add_theme_constant_override("margin_bottom", 8)
	card_vbox.add_child(sim_margin)

	_deed_sim_container = VBoxContainer.new()
	_deed_sim_container.add_theme_constant_override("separation", 8)
	_deed_sim_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sim_margin.add_child(_deed_sim_container)

	_deed_sim_header_row = HBoxContainer.new()
	_deed_sim_header_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_deed_sim_container.add_child(_deed_sim_header_row)

	var sim_title: Label = Label.new()
	sim_title.text = "Simulador de Rentabilidade"
	sim_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if _bold_font != null:
		sim_title.add_theme_font_override("font", _bold_font)
	sim_title.add_theme_font_size_override("font_size", _fs(16.0))
	sim_title.add_theme_color_override("font_color", Color(UIStyleTokens.DS_ON_SURFACE))
	_deed_sim_header_row.add_child(sim_title)

	var sim_badge: Label = Label.new()
	sim_badge.text = "6 Níveis"
	if _bold_font != null:
		sim_badge.add_theme_font_override("font", _bold_font)
	sim_badge.add_theme_font_size_override("font_size", _fs(12.0))
	sim_badge.add_theme_color_override("font_color", Color(UIStyleTokens.DS_PRIMARY))
	_deed_sim_header_row.add_child(sim_badge)

	_deed_sim_grid = GridContainer.new()
	_deed_sim_grid.columns = 6
	_deed_sim_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_deed_sim_grid.add_theme_constant_override("h_separation", 8)
	_deed_sim_grid.add_theme_constant_override("v_separation", 6)
	_deed_sim_container.add_child(_deed_sim_grid)

	_deed_sim_buttons.clear()
	var tier_labels: Array[String] = ["Base", "1", "2", "3", "4", "Estância"]
	for tier_idx: int in range(tier_labels.size()):
		var tier_btn: Button = Button.new()
		tier_btn.text = tier_labels[tier_idx]
		tier_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tier_btn.clip_text = false
		var captured_lvl: int = tier_idx
		tier_btn.pressed.connect(func() -> void: _select_deed_sim_level(captured_lvl))
		_deed_sim_grid.add_child(tier_btn)
		_deed_sim_buttons.append(tier_btn)

	_deed_sim_info_box = PanelContainer.new()
	_deed_sim_info_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var sim_box_sb: StyleBoxFlat = _make_panel_style(UIStyleTokens.DS_SURFACE_LOW, UIStyleTokens.DS_OUTLINE, 8, 1)
	sim_box_sb.content_margin_left = 12.0
	sim_box_sb.content_margin_right = 12.0
	sim_box_sb.content_margin_top = 8.0
	sim_box_sb.content_margin_bottom = 8.0
	_deed_sim_info_box.add_theme_stylebox_override("panel", sim_box_sb)
	_deed_sim_container.add_child(_deed_sim_info_box)

	var sim_info_vb: VBoxContainer = VBoxContainer.new()
	sim_info_vb.add_theme_constant_override("separation", 4)
	_deed_sim_info_box.add_child(sim_info_vb)

	_deed_sim_rent_label = Label.new()
	_deed_sim_rent_label.text = "Aluguel Simulado: P$ 0 (+P$ 0)"
	_deed_sim_rent_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if _bold_font != null:
		_deed_sim_rent_label.add_theme_font_override("font", _bold_font)
	_deed_sim_rent_label.add_theme_font_size_override("font_size", _fs(14.5))
	_deed_sim_rent_label.add_theme_color_override("font_color", Color(UIStyleTokens.DS_PRIMARY))
	sim_info_vb.add_child(_deed_sim_rent_label)

	var sim_sub_row: HBoxContainer = HBoxContainer.new()
	sim_sub_row.add_theme_constant_override("separation", 8)
	sim_sub_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sim_info_vb.add_child(sim_sub_row)

	_deed_sim_cost_label = Label.new()
	_deed_sim_cost_label.text = "Custo Estimado: P$ 0*"
	_deed_sim_cost_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_deed_sim_cost_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_deed_sim_cost_label.add_theme_font_size_override("font_size", _fs(12.0))
	_deed_sim_cost_label.add_theme_color_override("font_color", Color(UIStyleTokens.DS_ON_SURFACE_VARIANT))
	sim_sub_row.add_child(_deed_sim_cost_label)

	_deed_sim_roi_label = Label.new()
	_deed_sim_roi_label.text = "Retorno: —"
	_deed_sim_roi_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	if _bold_font != null:
		_deed_sim_roi_label.add_theme_font_override("font", _bold_font)
	_deed_sim_roi_label.add_theme_font_size_override("font_size", _fs(12.0))
	_deed_sim_roi_label.add_theme_color_override("font_color", Color(UIStyleTokens.DS_ON_SURFACE))
	sim_sub_row.add_child(_deed_sim_roi_label)

	_deed_sim_note_label = Label.new()
	_deed_sim_note_label.text = "*Indica regra de construção uniforme no grupo."
	_deed_sim_note_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_deed_sim_note_label.add_theme_font_size_override("font_size", _fs(11.0))
	_deed_sim_note_label.add_theme_color_override("font_color", Color(UIStyleTokens.DS_ON_SURFACE_VARIANT))
	sim_info_vb.add_child(_deed_sim_note_label)

	# Área rolável para arte, detalhes, Fim de Safra, lotes irmãos, ações secundárias e Pings Táticos
	_deed_scroll = ScrollContainer.new()
	_deed_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_deed_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_deed_scroll.custom_minimum_size = Vector2(0.0, 72.0)
	_deed_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_deed_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	UIStyleTokens.configure_touch_scroll(_deed_scroll)
	card_vbox.add_child(_deed_scroll)

	var scroll_margin: MarginContainer = MarginContainer.new()
	scroll_margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll_margin.add_theme_constant_override("margin_left", 16)
	scroll_margin.add_theme_constant_override("margin_right", 16)
	scroll_margin.add_theme_constant_override("margin_top", 6)
	scroll_margin.add_theme_constant_override("margin_bottom", 10)
	_deed_scroll.add_child(scroll_margin)

	_deed_body_box = VBoxContainer.new()
	_deed_body_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_deeds_spacing_init(_deed_body_box, 8)
	scroll_margin.add_child(_deed_body_box)

	_deed_details_box = VBoxContainer.new()
	_deed_details_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_deeds_spacing_init(_deed_details_box, 6)
	_deed_body_box.add_child(_deed_details_box)

	var sec_act_h: float = maxf(_bh(40.0), 48.0) if _is_mobile_deed_ui() else _bh(38.0)
	var sec_act_fs: int = _fs(12.5)

	_deed_secondary_actions_grid = GridContainer.new()
	_deed_secondary_actions_grid.columns = 2
	_deed_secondary_actions_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_deed_secondary_actions_grid.add_theme_constant_override("h_separation", 8)
	_deed_secondary_actions_grid.add_theme_constant_override("v_separation", 8)
	_deed_secondary_actions_grid.visible = false
	_deed_body_box.add_child(_deed_secondary_actions_grid)

	_deed_sell_btn = Button.new()
	_deed_sell_btn.text = "-Casa"
	_deed_sell_btn.visible = false
	_deed_sell_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_apply_button_theme(_deed_sell_btn, "#3D2724", "#553631", "#2B1B19", "#C46E5F", Color.WHITE, false, sec_act_h, sec_act_fs, 8.0, true)
	_deed_sell_btn.pressed.connect(func() -> void:
		if _deed_open_tile_idx < 0:
			return
		var orig_lbl: String = _deed_sell_btn.text
		if orig_lbl != "Confirmar demolição?":
			_request_deed_confirm_action("sell", _deed_sell_btn, "Confirmar demolição?")
			return
		_deed_pending_confirm_action = ""
		sell_building_pressed.emit(_deed_open_tile_idx)
	)
	_deed_secondary_actions_grid.add_child(_deed_sell_btn)

	_deed_cart_btn = Button.new()
	_deed_cart_btn.text = "Carrinho de Obras"
	_deed_cart_btn.visible = false
	_deed_cart_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_apply_button_theme(_deed_cart_btn, "#1B3F31", "#265945", "#132E24", "#7BF1A8", Color("#E4FFF2"), true, sec_act_h, sec_act_fs, 8.0, true)
	_deed_cart_btn.pressed.connect(func() -> void:
		var fg: String = _deed_cart_group
		hide_deed_modal()
		show_construction_cart_modal(fg)
	)
	_deed_secondary_actions_grid.add_child(_deed_cart_btn)

	_deed_auction_btn = Button.new()
	_deed_auction_btn.text = "Leiloar Lote"
	_deed_auction_btn.visible = false
	_deed_auction_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_apply_button_theme(_deed_auction_btn, "#3C2D16", "#543F1F", "#2B2010", "#F5CA5C", Color("#FFF3C4"), false, sec_act_h, sec_act_fs, 8.0, true)
	_deed_auction_btn.pressed.connect(func() -> void:
		var auc_idx: int = _deed_open_tile_idx
		if auc_idx < 0:
			return
		if _deed_auction_btn.text != "Confirmar leilão?":
			_request_deed_confirm_action("auction", _deed_auction_btn, "Confirmar leilão?")
			return
		_deed_pending_confirm_action = ""
		auction_owned_requested.emit(auc_idx)
	)
	_deed_secondary_actions_grid.add_child(_deed_auction_btn)

	_tactical_ping_panel = PanelContainer.new()
	_tactical_ping_panel.visible = false
	_tactical_ping_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var ping_panel_style: StyleBoxFlat = _make_panel_style(UIStyleTokens.DS_SURFACE, UIStyleTokens.DS_PRIMARY, 10, 2)
	ping_panel_style.content_margin_left = 10.0
	ping_panel_style.content_margin_right = 10.0
	ping_panel_style.content_margin_top = 8.0
	ping_panel_style.content_margin_bottom = 8.0
	_tactical_ping_panel.add_theme_stylebox_override("panel", ping_panel_style)
	_deed_body_box.add_child(_tactical_ping_panel)

	var ping_vbox: VBoxContainer = VBoxContainer.new()
	ping_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ping_vbox.add_theme_constant_override("separation", 6)
	_tactical_ping_panel.add_child(ping_vbox)

	_tactical_ping_title_label = Label.new()
	_tactical_ping_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tactical_ping_title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if _bold_font != null:
		_tactical_ping_title_label.add_theme_font_override("font", _bold_font)
	_tactical_ping_title_label.add_theme_font_size_override("font_size", _fs(11.5))
	_tactical_ping_title_label.add_theme_color_override("font_color", Color("#F3C969"))
	ping_vbox.add_child(_tactical_ping_title_label)

	var ping_grid: GridContainer = GridContainer.new()
	ping_grid.columns = 2
	ping_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ping_grid.add_theme_constant_override("h_separation", 8)
	ping_grid.add_theme_constant_override("v_separation", 8)
	ping_vbox.add_child(ping_grid)

	_tactical_ping_buttons.clear()
	var ping_specs: Array[Dictionary] = [
		{"id": "block", "bg": "#8A1C14", "hover": "#A6261C", "pressed": "#6E150F", "border": "#D4A017", "fg": Color("#FFF5F2"), "primary": true},
		{"id": "buy", "bg": "#1B3B2A", "hover": "#255039", "pressed": "#142B1F", "border": "#D4A017", "fg": Color("#FFEAA3"), "primary": false},
		{"id": "save", "bg": "#1A1412", "hover": "#2B211E", "pressed": "#120E0D", "border": "#52B788", "fg": Color("#D8FFE8"), "primary": false},
		{"id": "focus", "bg": "#241E14", "hover": "#362D1E", "pressed": "#1A160F", "border": "#D4A017", "fg": Color("#FFF3C4"), "primary": false}
	]
	for spec: Dictionary in ping_specs:
		var p_id: String = str(spec["id"])
		var p_btn: Button = Button.new()
		p_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		p_btn.set_meta("ping_spec", spec)
		p_btn.pressed.connect(func() -> void: _emit_tactical_ping(p_id))
		ping_grid.add_child(p_btn)
		_tactical_ping_buttons[p_id] = p_btn

	# Barra de Ação Fixa (Zona do Polegar no Mobile / Dock Inferior com Atalhos no Desktop)
	_deed_footer_panel = PanelContainer.new()
	_deed_footer_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var footer_sb: StyleBoxFlat = StyleBoxFlat.new()
	footer_sb.bg_color = Color(UIStyleTokens.DS_SURFACE_CONTAINER)
	footer_sb.border_color = Color(UIStyleTokens.DS_OUTLINE)
	footer_sb.border_width_top = 1
	footer_sb.content_margin_left = 16.0
	footer_sb.content_margin_right = 16.0
	footer_sb.content_margin_top = 12.0
	footer_sb.content_margin_bottom = 12.0
	_deed_footer_panel.add_theme_stylebox_override("panel", footer_sb)
	card_vbox.add_child(_deed_footer_panel)

	_deed_footer_vbox = VBoxContainer.new()
	_deed_footer_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_deed_footer_vbox.add_theme_constant_override("separation", 12)
	_deed_footer_panel.add_child(_deed_footer_vbox)

	_deed_footer_top_row = HBoxContainer.new()
	_deed_footer_top_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_deed_footer_top_row.add_theme_constant_override("separation", 12)
	_deed_footer_vbox.add_child(_deed_footer_top_row)

	_deed_footer_sub_row = HBoxContainer.new()
	_deed_footer_sub_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_deed_footer_sub_row.add_theme_constant_override("separation", 12)
	_deed_footer_vbox.add_child(_deed_footer_sub_row)

	_deed_primary_btn = Button.new()
	_deed_primary_btn.text = "Construir"
	_deed_primary_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_deed_primary_btn.pressed.connect(_trigger_deed_primary_action)
	_deed_footer_top_row.add_child(_deed_primary_btn)

	_deed_mortgage_btn = Button.new()
	_deed_mortgage_btn.text = "Hipotecar"
	_deed_mortgage_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_deed_mortgage_btn.pressed.connect(func() -> void:
		if _deed_open_tile_idx < 0:
			return
		if not _deed_sim_is_mortgaged and _deed_mortgage_btn.text != "Confirmar hipoteca?":
			_request_deed_confirm_action("mortgage", _deed_mortgage_btn, "Confirmar hipoteca?")
			return
		_deed_pending_confirm_action = ""
		mortgage_pressed.emit(_deed_open_tile_idx)
	)
	_deed_footer_sub_row.add_child(_deed_mortgage_btn)

	_deed_trade_action_btn = Button.new()
	_deed_trade_action_btn.text = "Trocar"
	_deed_trade_action_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_deed_trade_action_btn.pressed.connect(_trigger_deed_trade_action)
	_deed_footer_sub_row.add_child(_deed_trade_action_btn)

	_refresh_tactical_ping_panel_ui()
	_layout_deed_modal()
	_layout_victory_modal()

func _layout_deed_modal() -> void:
	if _deed_card == null:
		return
	var is_mobile: bool = _is_mobile_deed_ui()
	var vp_size: Vector2 = _get_effective_viewport_size()
	var safe_vp_x: float = vp_size.x if vp_size.x >= 320.0 else (540.0 if is_mobile else 1920.0)
	var safe_vp_y: float = vp_size.y if vp_size.y >= 240.0 else (960.0 if is_mobile else 1080.0)

	if is_mobile:
		var sheet_h: float = clampf(UIStyleTokens.DEED_SHEET_HEIGHT_MOBILE, 420.0, maxf(420.0, safe_vp_y - 120.0))
		_deed_card.anchor_left = 0.0
		_deed_card.anchor_right = 1.0
		_deed_card.anchor_top = 1.0
		_deed_card.anchor_bottom = 1.0
		_deed_card.offset_left = 0.0
		_deed_card.offset_right = 0.0
		_deed_card.offset_top = -sheet_h
		_deed_card.offset_bottom = 0.0
		_deed_card.custom_minimum_size = Vector2(safe_vp_x, sheet_h)
		if _deed_card_style != null:
			_deed_card_style.bg_color = Color(UIStyleTokens.DS_SURFACE_DIM)
			_deed_card_style.border_color = Color(UIStyleTokens.DS_PRIMARY)
			_deed_card_style.corner_radius_top_left = 28
			_deed_card_style.corner_radius_top_right = 28
			_deed_card_style.corner_radius_bottom_left = 0
			_deed_card_style.corner_radius_bottom_right = 0
			_deed_card_style.border_width_top = 2
			_deed_card_style.border_width_left = 1
			_deed_card_style.border_width_right = 1
			_deed_card_style.border_width_bottom = 0
			_deed_card_style.shadow_size = 18
			_deed_card_style.shadow_color = Color(0.0, 0.0, 0.0, 0.50)
	else:
		var panel_w: float = minf(UIStyleTokens.DEED_PANEL_WIDTH_DESKTOP, maxf(360.0, safe_vp_x * 0.42))
		_deed_card.anchor_left = 1.0
		_deed_card.anchor_right = 1.0
		_deed_card.anchor_top = 0.0
		_deed_card.anchor_bottom = 1.0
		_deed_card.offset_left = -panel_w
		_deed_card.offset_right = 0.0
		_deed_card.offset_top = 0.0
		_deed_card.offset_bottom = 0.0
		_deed_card.custom_minimum_size = Vector2(panel_w, safe_vp_y)
		if _deed_card_style != null:
			_deed_card_style.bg_color = Color(UIStyleTokens.DS_SURFACE_DIM)
			_deed_card_style.border_color = Color(UIStyleTokens.DS_PRIMARY)
			_deed_card_style.set_corner_radius_all(0)
			_deed_card_style.border_width_left = 2
			_deed_card_style.border_width_top = 0
			_deed_card_style.border_width_right = 0
			_deed_card_style.border_width_bottom = 0
			_deed_card_style.shadow_size = 24
			_deed_card_style.shadow_color = Color(0.0, 0.0, 0.0, 0.55)

	if _deed_drag_pill_row != null:
		_deed_drag_pill_row.visible = is_mobile
	if _deed_banner_title_label != null:
		_deed_banner_title_label.visible = is_mobile
	if _deed_header_info_row != null:
		_deed_header_info_row.visible = not is_mobile
		if _deed_header_info_row.get_parent() is Control:
			(_deed_header_info_row.get_parent() as Control).visible = not is_mobile
	if _deed_sim_header_row != null:
		_deed_sim_header_row.visible = not is_mobile
	if _deed_kpi_rent_title != null:
		_deed_kpi_rent_title.text = "Aluguel" if is_mobile else "Aluguel Vigente"

	if _deed_close_top_btn != null:
		if is_mobile:
			_deed_close_top_btn.text = "✕"
			_apply_button_theme(_deed_close_top_btn, "#1A1412", "#2C221E", "#120E0D", UIStyleTokens.DS_OUTLINE, Color(UIStyleTokens.DS_ON_SURFACE), false, 64.0, _fs(20.0), 0.0, true)
			_deed_close_top_btn.custom_minimum_size = Vector2(64.0, 64.0)
		else:
			_deed_close_top_btn.text = "[ESC]"
			_apply_button_theme(_deed_close_top_btn, "#1A1412", "#2C221E", "#120E0D", UIStyleTokens.DS_OUTLINE, Color(UIStyleTokens.DS_ON_SURFACE), false, 36.0, _fs(11.5), 10.0, true)
			_deed_close_top_btn.custom_minimum_size = Vector2(68.0, 36.0)

	if _deed_scroll != null:
		_deed_scroll.custom_minimum_size = Vector2(0.0, 64.0 if is_mobile else 120.0)
		_deed_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL

	# Organiza botões da barra fixa na base (1 linha polegar no Mobile / 2 linhas com atalhos no Desktop)
	if _deed_footer_top_row != null and _deed_footer_sub_row != null:
		if is_mobile:
			_deed_footer_sub_row.visible = false
			if _deed_primary_btn != null and _deed_primary_btn.get_parent() != _deed_footer_top_row:
				_deed_primary_btn.reparent(_deed_footer_top_row)
			if _deed_mortgage_btn != null and _deed_mortgage_btn.get_parent() != _deed_footer_top_row:
				_deed_mortgage_btn.reparent(_deed_footer_top_row)
			if _deed_trade_action_btn != null and _deed_trade_action_btn.get_parent() != _deed_footer_top_row:
				_deed_trade_action_btn.reparent(_deed_footer_top_row)
			if _deed_primary_btn != null:
				_deed_footer_top_row.move_child(_deed_primary_btn, 0)
			if _deed_mortgage_btn != null:
				_deed_footer_top_row.move_child(_deed_mortgage_btn, mini(1, _deed_footer_top_row.get_child_count() - 1))
			if _deed_trade_action_btn != null:
				_deed_footer_top_row.move_child(_deed_trade_action_btn, mini(2, _deed_footer_top_row.get_child_count() - 1))
		else:
			_deed_footer_sub_row.visible = true
			if _deed_primary_btn != null and _deed_primary_btn.get_parent() != _deed_footer_top_row:
				_deed_primary_btn.reparent(_deed_footer_top_row)
			if _deed_mortgage_btn != null and _deed_mortgage_btn.get_parent() != _deed_footer_sub_row:
				_deed_mortgage_btn.reparent(_deed_footer_sub_row)
			if _deed_trade_action_btn != null and _deed_trade_action_btn.get_parent() != _deed_footer_sub_row:
				_deed_trade_action_btn.reparent(_deed_footer_sub_row)

	var act_h_primary: float = UIStyleTokens.DEED_MOBILE_ACTION_MIN_H if is_mobile else 52.0
	var act_h_sec: float = UIStyleTokens.DEED_MOBILE_ACTION_MIN_H if is_mobile else 46.0
	var act_fs_primary: int = _fs(15.0 if is_mobile else 14.5)
	var act_fs_sec: int = _fs(13.5 if is_mobile else 13.0)

	if _deed_primary_btn != null:
		_deed_primary_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_apply_button_theme(_deed_primary_btn, UIStyleTokens.DS_PRIMARY, UIStyleTokens.DS_PRIMARY_HOVER, "#B88912", "#FFF2C6", Color(UIStyleTokens.DS_ON_PRIMARY), true, act_h_primary, act_fs_primary, 12.0, true)
		if is_mobile:
			_deed_primary_btn.custom_minimum_size = Vector2(72.0, act_h_primary)
		else:
			_deed_primary_btn.custom_minimum_size = Vector2(0.0, act_h_primary)

	if _deed_mortgage_btn != null:
		_deed_mortgage_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER if is_mobile else Control.SIZE_EXPAND_FILL
		_apply_button_theme(_deed_mortgage_btn, UIStyleTokens.DS_SURFACE_DIM, "#2A221F", "#120E0D", UIStyleTokens.DS_OUTLINE, Color(UIStyleTokens.DS_ON_SURFACE), false, act_h_sec, act_fs_sec, 10.0, true)
		if is_mobile:
			_deed_mortgage_btn.custom_minimum_size = Vector2(102.0, act_h_sec)
		else:
			_deed_mortgage_btn.custom_minimum_size = Vector2(0.0, act_h_sec)

	if _deed_trade_action_btn != null:
		_deed_trade_action_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER if is_mobile else Control.SIZE_EXPAND_FILL
		_apply_button_theme(_deed_trade_action_btn, UIStyleTokens.DS_SURFACE_DIM, "#2A221F", "#120E0D", UIStyleTokens.DS_OUTLINE, Color(UIStyleTokens.DS_ON_SURFACE), false, act_h_sec, act_fs_sec, 10.0, true)
		if is_mobile:
			_deed_trade_action_btn.custom_minimum_size = Vector2(102.0, act_h_sec)
		else:
			_deed_trade_action_btn.custom_minimum_size = Vector2(0.0, act_h_sec)

	var sec_h: float = maxf(_bh(40.0), 48.0) if is_mobile else _bh(38.0)
	if _deed_sell_btn != null:
		_deed_sell_btn.custom_minimum_size = Vector2(0.0, sec_h)
	if _deed_cart_btn != null:
		_deed_cart_btn.custom_minimum_size = Vector2(0.0, sec_h)
	if _deed_auction_btn != null:
		_deed_auction_btn.custom_minimum_size = Vector2(0.0, sec_h)

	if not _deed_sim_levels.is_empty():
		_select_deed_sim_level(_deed_sim_selected_level)
	_refresh_tactical_ping_panel_ui()

func _select_deed_sim_level(lvl: int) -> void:
	var is_mobile: bool = _is_mobile_deed_ui()
	var vp_size: Vector2 = _get_effective_viewport_size()
	var safe_vp_x: float = vp_size.x if vp_size.x >= 320.0 else (540.0 if is_mobile else 1920.0)
	_deed_sim_selected_level = clampi(lvl, 0, 5)
	var tier_h: float = UIStyleTokens.DEED_TIER_BTN_SIZE_MOBILE.y if is_mobile else 52.0
	var tier_min_w: float = UIStyleTokens.DEED_TIER_BTN_SIZE_MOBILE.x if (is_mobile and safe_vp_x >= 520.0) else 0.0
	var tier_fs: int = _fs(11.5 if is_mobile else 12.0)

	for idx: int in range(_deed_sim_buttons.size()):
		var btn: Button = _deed_sim_buttons[idx]
		if btn == null:
			continue
		var selected: bool = (idx == _deed_sim_selected_level)
		if selected:
			_apply_button_theme(btn, UIStyleTokens.DS_SURFACE_HIGH, "#2B4232", "#1A291F", UIStyleTokens.DS_PRIMARY, Color(UIStyleTokens.DS_PRIMARY), true, tier_h, tier_fs, 2.0, true)
		else:
			_apply_button_theme(btn, UIStyleTokens.DS_SURFACE_CONTAINER, "#2E2A27", "#1A1412", UIStyleTokens.DS_OUTLINE, Color(UIStyleTokens.DS_ON_SURFACE_VARIANT), false, tier_h, tier_fs, 2.0, false)
		btn.custom_minimum_size = Vector2(tier_min_w, tier_h)

	if _deed_sim_selected_level < 0 or _deed_sim_selected_level >= _deed_sim_levels.size():
		return
	var sim: Dictionary = _deed_sim_levels[_deed_sim_selected_level]
	var target_rent: int = int(sim.get("target_rent", 0))
	var rent_delta: int = int(sim.get("rent_delta", 0))
	var inc_cost: int = int(sim.get("incremental_cost", 0))
	var uniform_cost: int = int(sim.get("group_uniform_cost", 0))
	var payback: float = float(sim.get("payback_visits", 0.0))
	var is_buildable: bool = bool(sim.get("is_buildable", false))
	var cur_lvl: int = int(sim.get("current_level", 0))

	var delta_str: String = "+%s" % UIStyleTokens.format_pila(rent_delta) if rent_delta >= 0 else UIStyleTokens.format_pila(rent_delta)
	if _deed_sim_rent_label != null:
		_deed_sim_rent_label.text = "Aluguel Simulado: %s (%s)" % [UIStyleTokens.format_pila(target_rent), delta_str]

	var cost_text: String = "Custo Estimado: %s*" % UIStyleTokens.format_pila(inc_cost)
	if uniform_cost > inc_cost:
		cost_text += " (Uniforme grupo: %s)" % UIStyleTokens.format_pila(uniform_cost)
	if _deed_sim_cost_label != null:
		_deed_sim_cost_label.text = cost_text

	if _deed_sim_roi_label != null:
		if payback > 0.0:
			var roi_fmt: String = ("%.1f" % payback).replace(".", ",")
			_deed_sim_roi_label.text = "Retorno: ~%s visitas" % roi_fmt
		else:
			_deed_sim_roi_label.text = "Retorno: —"

	if _deed_sim_note_label != null:
		if _deed_sim_selected_level > cur_lvl and not is_buildable:
			if _deed_sim_is_mortgaged:
				_deed_sim_note_label.text = "Lote hipotecado — desipoteque antes de construir."
			elif not _deed_sim_has_monopoly:
				_deed_sim_note_label.text = "Requer monopólio completo, sem hipotecas e estoque no Banco."
			else:
				_deed_sim_note_label.text = "Requer grupo sem hipotecas e estoque suficiente no Banco."
			_deed_sim_note_label.add_theme_color_override("font_color", Color("#F5CA5C"))
			_deed_sim_note_label.visible = true
		elif not is_mobile:
			_deed_sim_note_label.text = "*Indica regra de construção uniforme no grupo."
			_deed_sim_note_label.add_theme_color_override("font_color", Color(UIStyleTokens.DS_ON_SURFACE_VARIANT))
			_deed_sim_note_label.visible = true
		else:
			_deed_sim_note_label.visible = false

func _trigger_deed_primary_action() -> void:
	match _deed_primary_mode:
		"unmortgage":
			if _deed_open_tile_idx >= 0:
				mortgage_pressed.emit(_deed_open_tile_idx)
		"buy":
			buy_pressed.emit()
		"build":
			if _deed_open_tile_idx >= 0:
				build_pressed.emit(_deed_open_tile_idx)

func _trigger_deed_trade_action() -> void:
	if _deed_trade_action_mode == "offer":
		var off_idx: int = _deed_open_tile_idx
		hide_deed_modal()
		if off_idx >= 0:
			show_trade_modal(-1, -1, off_idx)
	elif _deed_trade_action_mode == "request":
		var t_id: int = _deed_trade_target_id
		var t_idx: int = _deed_trade_tile_idx
		hide_deed_modal()
		if t_id >= 0 and t_idx >= 0:
			show_trade_modal(t_id, t_idx, -1)

func _refresh_tactical_ping_panel_ui() -> void:
	var is_mobile: bool = _is_mobile_ping_ui()
	var btn_h: float = 50.0 if is_mobile else 40.0
	var btn_fs: int = _fs(13.0 if is_mobile else 12.0)
	if _tactical_ping_title_label != null:
		_tactical_ping_title_label.text = "Pings Táticos da Equipe" if is_mobile else "Pings Táticos da Equipe • Teclas [1]-[4]"

	var labels_map: Dictionary[String, String] = {
		"block": "Bloqueie aqui!" if is_mobile else "[1] Bloqueie aqui!",
		"buy": "Compre!" if is_mobile else "[2] Compre!",
		"save": "Economize!" if is_mobile else "[3] Economize!",
		"focus": "Foco aqui!" if is_mobile else "[4] Foco aqui!"
	}
	for p_id: String in _tactical_ping_buttons.keys():
		var p_btn: Button = _tactical_ping_buttons[p_id]
		if p_btn == null:
			continue
		var spec: Dictionary = p_btn.get_meta("ping_spec", {}) as Dictionary
		p_btn.text = str(labels_map.get(p_id, p_id))
		_apply_button_theme(
			p_btn,
			str(spec.get("bg", "#132519")),
			str(spec.get("hover", "#1E3A27")),
			str(spec.get("pressed", "#0F1D14")),
			str(spec.get("border", "#D4A017")),
			spec.get("fg", Color.WHITE) as Color,
			bool(spec.get("primary", false)),
			btn_h,
			btn_fs,
			8.0,
			true
		)
		p_btn.custom_minimum_size = Vector2(0.0, btn_h)

func _emit_tactical_ping(ping_type: String) -> void:
	if not _cached_is_team_mode or _deed_open_tile_idx < 0:
		return
	var target_tile: int = _deed_open_tile_idx
	tactical_ping_requested.emit(target_tile, ping_type)
	hide_deed_modal()

func _deeds_spacing_init(vb: VBoxContainer, sep: int) -> void:
	vb.add_theme_constant_override("separation", sep)

func _request_deed_confirm_action(action_key: String, btn: Button, confirm_label: String) -> void:
	_deed_pending_confirm_action = action_key
	_deed_confirm_deadline_ms = Time.get_ticks_msec() + 4000
	if btn != null:
		btn.text = confirm_label
		btn.add_theme_color_override("font_color", Color("#FFE5E5"))

func hide_deed_modal() -> void:
	_deed_open_tile_idx = -1
	_deed_primary_mode = ""
	_deed_trade_action_mode = ""
	_deed_pending_confirm_action = ""
	_deed_confirm_deadline_ms = 0
	_deed_is_read_only_spectator = false
	_deed_can_spectator_ping = false
	_deed_sim_levels.clear()
	if _deed_readonly_badge != null:
		_deed_readonly_badge.visible = false
	if _tactical_ping_panel != null:
		_tactical_ping_panel.visible = false
	if _deed_overlay != null:
		_deed_overlay.visible = false

func get_open_deed_tile_index() -> int:
	if _deed_overlay != null and _deed_overlay.visible:
		return _deed_open_tile_idx
	return -1

func _add_deed_kv_row(label_text: String, value_text: String, highlight: bool = false, value_color: Color = Color("#F2F7F4")) -> void:
	var target_box: VBoxContainer = _deed_details_box if _deed_details_box != null else _deed_body_box
	if target_box == null:
		return
	var row: HBoxContainer = HBoxContainer.new()
	var k_lbl: Label = Label.new()
	k_lbl.text = ("▶ %s" % label_text) if highlight else label_text
	k_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if highlight and _bold_font != null:
		k_lbl.add_theme_font_override("font", _bold_font)
	k_lbl.add_theme_font_size_override("font_size", _fs(13.5))
	k_lbl.add_theme_color_override("font_color", Color("#F3C969") if highlight else Color(UIStyleTokens.DS_ON_SURFACE_VARIANT))
	row.add_child(k_lbl)

	var v_lbl: Label = Label.new()
	v_lbl.text = value_text
	v_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	if highlight and _bold_font != null:
		v_lbl.add_theme_font_override("font", _bold_font)
	v_lbl.add_theme_font_size_override("font_size", _fs(13.5))
	v_lbl.add_theme_color_override("font_color", Color("#A8FF78") if highlight else value_color)
	row.add_child(v_lbl)
	if highlight:
		var pill_wrap: PanelContainer = PanelContainer.new()
		var hl_sb: StyleBoxFlat = _make_panel_style("#182E22", "#52B788", 7, 1)
		hl_sb.content_margin_left = 8.0
		hl_sb.content_margin_right = 8.0
		hl_sb.content_margin_top = 3.0
		hl_sb.content_margin_bottom = 3.0
		pill_wrap.add_theme_stylebox_override("panel", hl_sb)
		pill_wrap.add_child(row)
		target_box.add_child(pill_wrap)
	else:
		target_box.add_child(row)

func show_deed_modal(info: Dictionary) -> void:
	if _deed_overlay == null:
		return
	_deed_overlay.move_to_front()
	var target_box: VBoxContainer = _deed_details_box if _deed_details_box != null else _deed_body_box
	if target_box != null:
		for child: Node in target_box.get_children():
			child.queue_free()
	_deed_body_art = null
	_deed_pending_confirm_action = ""
	_deed_confirm_deadline_ms = 0

	var is_mobile: bool = _is_mobile_deed_ui()
	if _deed_close_top_btn != null:
		_deed_close_top_btn.text = "Voltar" if (is_mobile or _is_touch_mode) else "[ESC]"
	var tile: Dictionary = info.get("tile", {})
	var tile_type: String = str(tile.get("type", ""))
	var tile_name: String = str(tile.get("name", "Casa"))
	var group_name: String = str(tile.get("group", ""))
	var is_owned: bool = bool(info.get("is_owned", false))
	var is_mortgaged: bool = bool(info.get("is_mortgaged", false))
	var building_lvl: int = int(info.get("building_level", 0))
	var has_monopoly: bool = bool(info.get("has_monopoly", false))
	var is_owner_active: bool = bool(info.get("is_owner_active", false))

	var banner_hex: String = str(tile.get("color", ""))
	if banner_hex == "":
		banner_hex = "#2D5248" if tile_type == "COMPANY" else "#23362C"

	var banner_color: Color = Color(banner_hex)
	var banner_style: StyleBoxFlat = StyleBoxFlat.new()
	banner_style.bg_color = banner_color
	banner_style.set_content_margin_all(0.0)
	_deed_banner.add_theme_stylebox_override("panel", banner_style)

	var header_text_col: Color = Color("#101713") if banner_color.get_luminance() > 0.56 else Color(UIStyleTokens.DS_ON_SURFACE)
	if is_mortgaged:
		header_text_col = Color(UIStyleTokens.DS_ON_SURFACE)
	if _deed_title_label != null:
		_deed_title_label.text = tile_name
	if _deed_banner_title_label != null:
		_deed_banner_title_label.text = tile_name
		_deed_banner_title_label.add_theme_color_override("font_color", header_text_col)
	if _deed_group_label != null:
		_deed_group_label.add_theme_color_override("font_color", header_text_col)

	if _deed_banner_hatch_rect != null:
		_deed_banner_hatch_rect.visible = is_mortgaged
	if _deed_mortgage_banner != null:
		_deed_mortgage_banner.visible = is_mortgaged

	if _deed_owner_header_label != null:
		if is_owned:
			var hdr_owner_name: String = str(info.get("owner_name", "-"))
			var hdr_owner_pawn: String = str(info.get("owner_pawn", ""))
			var hdr_owner_team: String = str(info.get("owner_team_name", ""))
			var hdr_owner_str: String = "%s (%s)" % [hdr_owner_name, hdr_owner_pawn] if hdr_owner_pawn != "" else hdr_owner_name
			if hdr_owner_team != "":
				hdr_owner_str += " • %s" % hdr_owner_team
			_deed_owner_header_label.text = "Proprietário: %s" % hdr_owner_str
		elif tile_type == "PROPERTY" or tile_type == "COMPANY":
			_deed_owner_header_label.text = "Disponível no Banco"
		else:
			_deed_owner_header_label.text = "Casa Especial do Tabuleiro"

	if target_box != null and (tile_type == "PROPERTY" or tile_type == "COMPANY"):
		var pills_flow: HFlowContainer = HFlowContainer.new()
		pills_flow.add_theme_constant_override("h_separation", 6)
		pills_flow.add_theme_constant_override("v_separation", 6)
		target_box.add_child(pills_flow)
		var g_ow: int = int(info.get("group_owned_count", 0))
		var g_tot: int = int(info.get("group_total_count", 0))
		if is_mortgaged:
			pills_flow.add_child(_make_status_pill("HIPOTECADA", "#4A1E22", "#FF6B6B", Color("#FFD0D0")))
		if has_monopoly:
			pills_flow.add_child(_make_status_pill("★ MONOPÓLIO (%d/%d)" % [g_ow, maxi(1, g_tot)], "#3A2F12", "#F5CA5C", Color("#FFF3C4")))
		elif tile_type == "PROPERTY" and g_tot > 0:
			pills_flow.add_child(_make_status_pill("GRUPO %d/%d" % [g_ow, g_tot], "#16261E", "#3D5C4B", Color("#C9DFD2")))
		if building_lvl >= 5:
			pills_flow.add_child(_make_status_pill("🏨 ESTÂNCIA", "#52161E", "#F5CA5C", Color("#FFE89E")))
		elif building_lvl > 0:
			pills_flow.add_child(_make_status_pill("🏠 %d CASA(S)" % building_lvl, "#163D2C", "#52B788", Color("#B7FFD6")))

	var art_tex: Texture2D = _try_load_deed_art(str(tile.get("art_id", "")))
	var art_modulate: Color = Color(0.70, 0.70, 0.70, 0.45) if is_mortgaged else Color.WHITE
	if _deed_header_art != null and _deed_header_art_frame != null:
		_deed_header_art.modulate = art_modulate
		if art_tex != null:
			_deed_header_art.texture = art_tex
			_deed_header_art_frame.visible = true
		else:
			_deed_header_art.texture = null
			_deed_header_art_frame.visible = false

	if art_tex != null and target_box != null and is_mobile:
		var art_center: CenterContainer = CenterContainer.new()
		var art_frame: PanelContainer = PanelContainer.new()
		art_frame.add_theme_stylebox_override("panel", _make_panel_style("#101814", UIStyleTokens.DS_PRIMARY, 10, 1))
		_deed_body_art = TextureRect.new()
		_deed_body_art.texture = art_tex
		_deed_body_art.modulate = art_modulate
		_deed_body_art.custom_minimum_size = Vector2(78.0, 78.0)
		_deed_body_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_deed_body_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		art_frame.add_child(_deed_body_art)
		art_center.add_child(art_frame)
		target_box.add_child(art_center)

	# KPIs fixos e Simulador
	var kpi_wrap: Control = _deed_kpi_row.get_parent() as Control if _deed_kpi_row != null else null
	var sim_wrap: Control = _deed_sim_container.get_parent() as Control if _deed_sim_container != null else null

	_deed_sim_levels.clear()
	_deed_sim_is_mortgaged = is_mortgaged
	_deed_sim_has_monopoly = has_monopoly

	if tile_type == "PROPERTY":
		_deed_group_label.text = "ESCRITURA DE TERRENO • GRUPO %s" % group_name.replace("_", " ")
		var price: int = int(tile.get("price", 0))
		var mortgage_val: int = int(info.get("mortgage_value", 0))
		var redeem_cost: int = int(info.get("redeem_cost", 0))
		var house_cost: int = int(tile.get("house_cost", 50))
		var rent_list: Array = tile.get("rent", [])
		var base_rent: int = int(rent_list[0]) if rent_list.size() > 0 else 0

		if kpi_wrap != null:
			kpi_wrap.visible = true
		if _deed_kpi_row != null:
			_deed_kpi_row.visible = true
			_deed_kpi_row.modulate = Color(1.0, 1.0, 1.0, 0.55) if is_mortgaged else Color.WHITE
		if _deed_kpi_price_val != null:
			_deed_kpi_price_val.text = UIStyleTokens.format_pila(price)
		if _deed_kpi_rent_val != null:
			if is_mortgaged:
				_deed_kpi_rent_val.text = UIStyleTokens.format_pila(0)
				_deed_kpi_rent_val.add_theme_color_override("font_color", Color("#FF758F"))
			else:
				var kpi_rent: int = int(info.get("current_rent", base_rent)) if is_owned else base_rent
				_deed_kpi_rent_val.text = UIStyleTokens.format_pila(kpi_rent)
				_deed_kpi_rent_val.add_theme_color_override("font_color", Color(UIStyleTokens.DS_ON_SURFACE))
		if _deed_kpi_group_val != null:
			var g_owned_cnt: int = int(info.get("group_owned_count", 0))
			var g_total_cnt: int = int(info.get("group_total_count", 0))
			_deed_kpi_group_val.text = "%d/%d" % [g_owned_cnt, g_total_cnt] if g_total_cnt > 0 else "—"

		var raw_sims: Variant = info.get("simulation_levels", [])
		if raw_sims is Array:
			for sim_var: Variant in (raw_sims as Array):
				if sim_var is Dictionary:
					_deed_sim_levels.append((sim_var as Dictionary).duplicate(true))
		var show_sim: bool = _deed_sim_levels.size() >= 6
		if _deed_sim_container != null:
			_deed_sim_container.visible = show_sim
		if sim_wrap != null:
			sim_wrap.visible = show_sim
		if show_sim:
			var default_sim_lvl: int = mini(5, building_lvl + 1) if (is_owned and has_monopoly and not is_mortgaged and building_lvl < 5) else clampi(building_lvl, 0, 5)
			_select_deed_sim_level(default_sim_lvl)

		_add_deed_kv_row("Preço de Compra", UIStyleTokens.format_pila(price))
		if target_box != null:
			target_box.add_child(HSeparator.new())

		var active_base: bool = is_owned and not is_mortgaged and building_lvl == 0 and not has_monopoly
		var active_mono: bool = is_owned and not is_mortgaged and building_lvl == 0 and has_monopoly
		_add_deed_kv_row("Aluguel Base (0 casas)", UIStyleTokens.format_pila(base_rent), active_base)
		_add_deed_kv_row("Aluguel Monopólio (sem casas)", UIStyleTokens.format_pila(base_rent * 2), active_mono)

		for lvl: int in range(1, mini(5, rent_list.size())):
			var lbl_str: String = "Com %d casa" % lvl if lvl == 1 else "Com %d casas" % lvl
			_add_deed_kv_row(lbl_str, UIStyleTokens.format_pila(int(rent_list[lvl])), is_owned and not is_mortgaged and building_lvl == lvl)
		if rent_list.size() > 5:
			_add_deed_kv_row("Com Estância", UIStyleTokens.format_pila(int(rent_list[5])), is_owned and not is_mortgaged and building_lvl >= 5)

		if target_box != null:
			target_box.add_child(HSeparator.new())
		var eff_house_cost: int = int(info.get("effective_house_cost", maxi(10, roundi(float(house_cost) * _get_house_cost_multiplier()))))
		var cost_lbl_text: String = UIStyleTokens.format_pila(eff_house_cost)
		if eff_house_cost < house_cost:
			cost_lbl_text = "%s (Outono -20%%; base %s)" % [UIStyleTokens.format_pila(eff_house_cost), UIStyleTokens.format_pila(house_cost)]
		var unmort_pct: int = roundi(float(info.get("unmortgage_interest_rate", _cached_unmortgage_rate)) * 100.0)
		_add_deed_kv_row("Custo de Construção (Casa/Estância)", cost_lbl_text)
		_add_deed_kv_row("Hipoteca / Desipoteca (+%d%%)" % unmort_pct, "%s  /  %s" % [UIStyleTokens.format_pila(mortgage_val), UIStyleTokens.format_pila(redeem_cost)])
		if target_box != null:
			target_box.add_child(HSeparator.new())
		_add_deed_ownership_rows(info)

		var raw_peers: Variant = info.get("group_peers", [])
		if raw_peers is Array and (raw_peers as Array).size() > 1 and target_box != null:
			target_box.add_child(HSeparator.new())
			var gp_hdr: Label = Label.new()
			gp_hdr.text = "Lotes do mesmo grupo (%s) — toque para alternar:" % group_name.replace("_", " ")
			gp_hdr.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			gp_hdr.add_theme_font_size_override("font_size", _fs(11.5))
			gp_hdr.add_theme_color_override("font_color", Color(UIStyleTokens.DS_ON_SURFACE_VARIANT))
			target_box.add_child(gp_hdr)

			var gp_flow: HFlowContainer = HFlowContainer.new()
			gp_flow.add_theme_constant_override("h_separation", 6)
			gp_flow.add_theme_constant_override("v_separation", 6)
			target_box.add_child(gp_flow)
			var chip_h: float = maxf(_bh(30.0), UIStyleTokens.TOUCH_MIN_HEIGHT) if is_mobile else _bh(30.0)
			for peer_var: Variant in (raw_peers as Array):
				if not (peer_var is Dictionary):
					continue
				var peer: Dictionary = peer_var as Dictionary
				var p_tid: int = int(peer.get("tile_index", -1))
				var p_name: String = str(peer.get("name", "Lote"))
				var p_curr: bool = bool(peer.get("is_current", false))
				var p_owned: bool = bool(peer.get("is_owned", false))
				var p_border: String = str(peer.get("owner_color_hex", "#4A6658")) if p_owned else "#4A6658"
				var chip_btn: Button = Button.new()
				chip_btn.text = "• %s" % p_name if p_curr else p_name
				chip_btn.disabled = p_curr
				var chip_bg: String = UIStyleTokens.DS_SURFACE_HIGH if p_curr else UIStyleTokens.DS_SURFACE_CONTAINER
				var chip_fg: Color = Color(UIStyleTokens.DS_PRIMARY) if p_curr else Color(UIStyleTokens.DS_ON_SURFACE)
				_apply_button_theme(chip_btn, chip_bg, "#2B4232", "#141E18", p_border, chip_fg, p_curr, chip_h, _fs(11.5), 10.0, true)
				if not p_curr and p_tid >= 0:
					chip_btn.pressed.connect(func() -> void: inspect_tile_requested.emit(p_tid))
				gp_flow.add_child(chip_btn)
	elif tile_type == "COMPANY":
		_deed_group_label.text = "ESCRITURA DE COMPANHIA"
		var price: int = int(tile.get("price", 0))
		var mult: int = int(tile.get("multiplier", 40))
		var mortgage_val: int = int(info.get("mortgage_value", 0))
		var redeem_cost: int = int(info.get("redeem_cost", 0))

		if kpi_wrap != null:
			kpi_wrap.visible = true
		if _deed_sim_container != null:
			_deed_sim_container.visible = false
		if sim_wrap != null:
			sim_wrap.visible = false
		if _deed_kpi_row != null:
			_deed_kpi_row.visible = true
			_deed_kpi_row.modulate = Color(1.0, 1.0, 1.0, 0.55) if is_mortgaged else Color.WHITE
		if _deed_kpi_price_val != null:
			_deed_kpi_price_val.text = UIStyleTokens.format_pila(price)
		if _deed_kpi_rent_val != null:
			if is_mortgaged:
				_deed_kpi_rent_val.text = UIStyleTokens.format_pila(0)
				_deed_kpi_rent_val.add_theme_color_override("font_color", Color("#FF758F"))
			else:
				_deed_kpi_rent_val.text = "%dx dados" % mult
				_deed_kpi_rent_val.add_theme_color_override("font_color", Color(UIStyleTokens.DS_ON_SURFACE))
		if _deed_kpi_group_val != null:
			_deed_kpi_group_val.text = "Cia"

		var unmort_pct_c: int = roundi(float(info.get("unmortgage_interest_rate", _cached_unmortgage_rate)) * 100.0)
		_add_deed_kv_row("Preço de Compra", UIStyleTokens.format_pila(price))
		_add_deed_kv_row("Regra de Aluguel", "%dx soma dos dados" % mult, is_owned and not is_mortgaged)
		_add_deed_kv_row("Hipoteca / Desipoteca (+%d%%)" % unmort_pct_c, "%s  /  %s" % [UIStyleTokens.format_pila(mortgage_val), UIStyleTokens.format_pila(redeem_cost)])
		if target_box != null:
			target_box.add_child(HSeparator.new())
		_add_deed_ownership_rows(info)
	else:
		_deed_group_label.text = "CASA ESPECIAL DO TABULEIRO"
		if _deed_kpi_row != null:
			_deed_kpi_row.visible = false
		if kpi_wrap != null:
			kpi_wrap.visible = false
		if _deed_sim_container != null:
			_deed_sim_container.visible = false
		if sim_wrap != null:
			sim_wrap.visible = false
		var desc_lbl: Label = Label.new()
		desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc_lbl.add_theme_font_size_override("font_size", _fs(14.0))
		desc_lbl.add_theme_color_override("font_color", Color(UIStyleTokens.DS_ON_SURFACE))
		match tile_type:
			"START":
				desc_lbl.text = "Ponto de Partida. Ao passar ou parar no Galpão Central, o estanceiro recebe o bônus da rodada."
			"CHANCE":
				desc_lbl.text = "Sorte ou Azar, Tchê! Ao parar nesta casa, saque uma carta do baralho central e aplique o efeito."
			"TAX":
				desc_lbl.text = "Imposto obrigatório: ao parar aqui, pague %s diretamente ao Banco." % UIStyleTokens.format_pila(int(tile.get("amount", 0)))
			"JAIL":
				desc_lbl.text = "Xadrez. Quem cai aqui normalmente está só de visita; quem foi preso precisa tirar dupla, usar Carta Livre ou pagar fiança."
			"GO_TO_JAIL":
				desc_lbl.text = "Vá direto para o Xadrez sem passar pelo Galpão Central e sem receber o bônus da partida."
			"FREE_PARKING":
				desc_lbl.text = "Feriadão de 20 de Setembro: Festa Farroupilha! Convoca imediatamente um Leilão Farroupilha de lote livre ou promove o Rateio de Chimarrão no Galpão (+P$ 20 de cada adversário solvente)."
			_:
				desc_lbl.text = "Casa #%d do tabuleiro." % int(tile.get("index", 0))
		if target_box != null:
			target_box.add_child(desc_lbl)

	_deed_open_tile_idx = int(info.get("tile_index", -1))
	_deed_trade_target_id = int(info.get("owner_id", -1))
	_deed_trade_tile_idx = _deed_open_tile_idx
	_deed_cart_group = group_name

	var is_read_only_spec: bool = bool(info.get("is_read_only_spectator", false))
	var can_spec_ping: bool = bool(info.get("can_spectator_ping", false))
	_deed_is_read_only_spectator = is_read_only_spec
	_deed_can_spectator_ping = can_spec_ping
	if _deed_readonly_badge != null:
		_deed_readonly_badge.visible = is_read_only_spec

	# Ações secundárias dentro da área rolável
	var show_sell: bool = (not is_read_only_spec) and is_owner_active and tile_type == "PROPERTY" and building_lvl > 0
	var show_cart: bool = (not is_read_only_spec) and bool(info.get("can_open_build_cart", false))
	var show_auction: bool = (not is_read_only_spec) and bool(info.get("can_auction_owned", false))
	if _deed_sell_btn != null:
		_deed_sell_btn.visible = show_sell
		_deed_sell_btn.text = str(info.get("sell_building_label", "-Casa")).replace("Hotel", "Estância")
		_deed_sell_btn.disabled = not bool(info.get("can_sell_building", false))
	if _deed_cart_btn != null:
		_deed_cart_btn.visible = show_cart
	if _deed_auction_btn != null:
		_deed_auction_btn.visible = show_auction
	if _deed_secondary_actions_grid != null:
		_deed_secondary_actions_grid.visible = (not is_read_only_spec) and (show_sell or show_cart or show_auction)

	# Barra de Ação Fixa (Primária contextual, Hipotecar e Trocar)
	var redeem_val: int = int(info.get("redeem_cost", 0))
	if _deed_primary_btn != null:
		if is_read_only_spec:
			_deed_primary_mode = ""
			_deed_primary_btn.visible = false
		elif is_owner_active and is_mortgaged and (tile_type == "PROPERTY" or tile_type == "COMPANY"):
			_deed_primary_mode = "unmortgage"
			var unmort_lbl: String = "Desipotecar (%s)" % UIStyleTokens.format_pila(redeem_val)
			_deed_primary_btn.text = unmort_lbl if is_mobile else ("%s [C]" % unmort_lbl)
			_deed_primary_btn.visible = true
			_deed_primary_btn.disabled = not bool(info.get("can_mortgage", false))
		elif bool(info.get("can_buy_tile", false)):
			_deed_primary_mode = "buy"
			var buy_lbl: String = str(info.get("buy_tile_label", "Comprar (%s)" % UIStyleTokens.format_pila(int(tile.get("price", 0)))))
			_deed_primary_btn.text = buy_lbl if is_mobile else ("%s [C]" % buy_lbl)
			_deed_primary_btn.visible = true
			_deed_primary_btn.disabled = false
		elif is_owner_active and tile_type == "PROPERTY":
			_deed_primary_mode = "build"
			var can_b: bool = bool(info.get("can_build", false))
			var b_label: String = "Construir"
			if can_b:
				var eff_b_cost: int = int(info.get("effective_house_cost", int(tile.get("house_cost", 50))))
				b_label = "+Estância (%s)" % UIStyleTokens.format_pila(eff_b_cost) if building_lvl == 4 else "+Casa (%s)" % UIStyleTokens.format_pila(eff_b_cost)
			elif building_lvl >= 5:
				b_label = "Estância Máxima"
			_deed_primary_btn.text = b_label if is_mobile else ("%s [C]" % b_label)
			_deed_primary_btn.visible = true
			_deed_primary_btn.disabled = not can_b
		else:
			_deed_primary_mode = ""
			_deed_primary_btn.visible = false

	if _deed_mortgage_btn != null:
		var show_mortgage: bool = (not is_read_only_spec) and is_owner_active and (tile_type == "PROPERTY" or tile_type == "COMPANY")
		_deed_mortgage_btn.visible = show_mortgage
		var mort_text: String = "Desipotecar" if is_mortgaged else "Hipotecar"
		_deed_mortgage_btn.text = mort_text if is_mobile else ("%s [H]" % mort_text)
		_deed_mortgage_btn.disabled = not bool(info.get("can_mortgage", false))

	if _deed_trade_action_btn != null:
		var can_offer: bool = (not is_read_only_spec) and bool(info.get("can_offer_in_trade", false))
		var can_prop: bool = (not is_read_only_spec) and bool(info.get("can_propose_trade", false)) and _deed_trade_target_id >= 0 and _deed_trade_tile_idx >= 0
		if can_offer:
			_deed_trade_action_mode = "offer"
			_deed_trade_action_btn.visible = true
			_deed_trade_action_btn.disabled = false
			_deed_trade_action_btn.text = "Trocar" if is_mobile else "Ofertar [N]"
		elif can_prop:
			_deed_trade_action_mode = "request"
			_deed_trade_action_btn.visible = true
			_deed_trade_action_btn.disabled = false
			_deed_trade_action_btn.text = "Trocar" if is_mobile else "Trocar [N]"
		else:
			_deed_trade_action_mode = ""
			_deed_trade_action_btn.visible = false
			_deed_trade_action_btn.disabled = true

	if _deed_footer_panel != null:
		_deed_footer_panel.visible = (not is_read_only_spec) and (
			(_deed_primary_btn != null and _deed_primary_btn.visible)
			or (_deed_mortgage_btn != null and _deed_mortgage_btn.visible)
			or (_deed_trade_action_btn != null and _deed_trade_action_btn.visible)
		)

	_refresh_tactical_ping_panel_ui()
	if _tactical_ping_panel != null:
		if is_read_only_spec:
			_tactical_ping_panel.visible = can_spec_ping and _deed_open_tile_idx >= 0
		else:
			_tactical_ping_panel.visible = _cached_is_team_mode and _deed_open_tile_idx >= 0

	_layout_deed_modal()
	_layout_victory_modal()
	_deed_overlay.visible = true

func _add_deed_ownership_rows(info: Dictionary) -> void:
	var target_box: VBoxContainer = _deed_details_box if _deed_details_box != null else _deed_body_box
	var is_owned: bool = bool(info.get("is_owned", false))
	var is_mortgaged: bool = bool(info.get("is_mortgaged", false))
	var building_lvl: int = int(info.get("building_level", 0))

	if is_owned:
		var owner_name: String = str(info.get("owner_name", "-"))
		var owner_pawn: String = str(info.get("owner_pawn", ""))
		var owner_text: String = "%s (%s)" % [owner_name, owner_pawn] if owner_pawn != "" else owner_name
		var owner_color: Color = info.get("owner_color", Color.WHITE)
		_add_deed_kv_row("Dono Atual", owner_text, false, owner_color)
		if is_mortgaged:
			_add_deed_kv_row("Estado da Escritura", "HIPOTECADA (sem aluguel)", false, Color("#FF758F"))
			var deed_cd: int = _get_fim_de_safra_countdown(int(info.get("tile_index", -1)))
			if deed_cd >= 0 and target_box != null:
				target_box.add_child(_make_fim_de_safra_warning(deed_cd))
		else:
			var build_str: String = "Ativa • Estância" if building_lvl >= 5 else ("Ativa • %d casa(s)" % building_lvl if building_lvl > 0 else "Ativa • Sem construções")
			_add_deed_kv_row("Estado da Escritura", build_str, false, Color("#A8FF78"))
	else:
		_add_deed_kv_row("Dono Atual", "Disponível (Banco)", false, Color("#E9C46A"))
		_add_deed_kv_row("Estado da Escritura", "Livre para compra", false, Color(UIStyleTokens.DS_ON_SURFACE_VARIANT))

# 2. Modal Dedicado da Feira de Negócios com Balança Campeira (Desktop 1920x1080 & Android 540x960)
func _layout_trade_modal() -> void:
	if _trade_card == null:
		return
	var is_mobile: bool = _is_mobile_auction_ui()
	var vp_size: Vector2 = _get_effective_viewport_size()
	var safe_vp_x: float = maxf(360.0, vp_size.x)
	var safe_vp_y: float = maxf(640.0, vp_size.y)

	if _trade_shell_margin != null:
		if is_mobile:
			_trade_shell_margin.add_theme_constant_override("margin_left", 0)
			_trade_shell_margin.add_theme_constant_override("margin_right", 0)
			_trade_shell_margin.add_theme_constant_override("margin_top", roundi(safe_vp_y * 0.16))
			_trade_shell_margin.add_theme_constant_override("margin_bottom", 0)
		else:
			_trade_shell_margin.add_theme_constant_override("margin_left", 24)
			_trade_shell_margin.add_theme_constant_override("margin_right", 24)
			_trade_shell_margin.add_theme_constant_override("margin_top", 20)
			_trade_shell_margin.add_theme_constant_override("margin_bottom", 20)

	if _trade_card_style != null:
		if is_mobile:
			_trade_card_style.bg_color = Color(UIStyleTokens.DS_SURFACE_DIM)
			_trade_card_style.border_color = Color(UIStyleTokens.DS_PRIMARY)
			_trade_card_style.border_width_top = 2
			_trade_card_style.border_width_left = 1
			_trade_card_style.border_width_right = 1
			_trade_card_style.border_width_bottom = 0
			_trade_card_style.corner_radius_top_left = 16
			_trade_card_style.corner_radius_top_right = 16
			_trade_card_style.corner_radius_bottom_left = 0
			_trade_card_style.corner_radius_bottom_right = 0
			_trade_card_style.shadow_size = 0
		else:
			_trade_card_style.bg_color = Color(UIStyleTokens.DS_SURFACE_LOW)
			_trade_card_style.border_color = Color(UIStyleTokens.DS_PRIMARY)
			_trade_card_style.set_border_width_all(2)
			_trade_card_style.set_corner_radius_all(10)
			_trade_card_style.shadow_size = 20
			_trade_card_style.shadow_color = Color(0.0, 0.0, 0.0, 0.55)

	if _trade_drag_pill_row != null:
		_trade_drag_pill_row.visible = is_mobile
	if _trade_close_top_btn != null:
		_trade_close_top_btn.visible = not is_mobile
	if _trade_shortcut_hint_label != null:
		_trade_shortcut_hint_label.visible = not is_mobile
	if _trade_offer_step_grid != null:
		_trade_offer_step_grid.columns = 3 if is_mobile else 5
	if _trade_request_step_grid != null:
		_trade_request_step_grid.columns = 3 if is_mobile else 5

	if is_mobile:
		_trade_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_trade_card.size_flags_vertical = Control.SIZE_SHRINK_END
		var drawer_h: float = clampf(roundf(safe_vp_y * 0.82), 540.0, safe_vp_y - 48.0)
		_trade_card.custom_minimum_size = Vector2(safe_vp_x, drawer_h)
	else:
		_trade_card.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		_trade_card.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var desk_w: float = minf(920.0, maxf(620.0, safe_vp_x - 48.0))
		var desk_h: float = minf(620.0, maxf(520.0, safe_vp_y - 48.0))
		_trade_card.custom_minimum_size = Vector2(desk_w, desk_h)

func _build_trade_cash_ladder_box(is_offer_side: bool, is_mobile: bool) -> VBoxContainer:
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
	lbl_title.add_theme_font_size_override("font_size", _fs(11.5 if is_mobile else 12.5))
	lbl_title.add_theme_color_override("font_color", Color(UIStyleTokens.DS_ON_SURFACE_VARIANT))
	top_row.add_child(lbl_title)

	var prefix_lbl: Label = Label.new()
	prefix_lbl.text = "P$"
	if _bold_font != null:
		prefix_lbl.add_theme_font_override("font", _bold_font)
	prefix_lbl.add_theme_font_size_override("font_size", _fs(13.0 if is_mobile else 14.0))
	prefix_lbl.add_theme_color_override("font_color", Color(UIStyleTokens.DS_PRIMARY))
	top_row.add_child(prefix_lbl)

	var input_h: float = 48.0 if is_mobile else 38.0
	var cash_edit: LineEdit = LineEdit.new()
	cash_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cash_edit.custom_minimum_size = Vector2(72.0, input_h)
	cash_edit.placeholder_text = "0"
	cash_edit.alignment = HORIZONTAL_ALIGNMENT_RIGHT
	cash_edit.max_length = 6
	cash_edit.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
	if _bold_font != null:
		cash_edit.add_theme_font_override("font", _bold_font)
	cash_edit.add_theme_font_size_override("font_size", _fs(14.0 if is_mobile else 15.0))
	cash_edit.add_theme_color_override("font_color", Color(UIStyleTokens.DS_PRIMARY))
	cash_edit.add_theme_color_override("font_placeholder_color", Color(UIStyleTokens.DS_OUTLINE_VARIANT))
	var edit_norm: StyleBoxFlat = _make_panel_style("#0D1611", UIStyleTokens.DS_OUTLINE, 6, 1)
	edit_norm.content_margin_left = 8.0
	edit_norm.content_margin_right = 8.0
	var edit_focus: StyleBoxFlat = _make_panel_style("#101D16", UIStyleTokens.DS_PRIMARY, 6, 2)
	edit_focus.content_margin_left = 8.0
	edit_focus.content_margin_right = 8.0
	cash_edit.add_theme_stylebox_override("normal", edit_norm)
	cash_edit.add_theme_stylebox_override("focus", edit_focus)
	var edit_offer_flag: bool = is_offer_side
	cash_edit.text_changed.connect(func(new_txt: String) -> void: _on_trade_cash_text_changed(edit_offer_flag, new_txt))
	cash_edit.text_submitted.connect(func(_new_txt: String) -> void: cash_edit.release_focus())
	top_row.add_child(cash_edit)

	var val_lbl: Label = Label.new()
	val_lbl.text = "Máx P$ 0"
	val_lbl.visible = not is_mobile
	val_lbl.add_theme_font_size_override("font_size", _fs(11.0))
	val_lbl.add_theme_color_override("font_color", Color(UIStyleTokens.DS_ON_SURFACE_VARIANT))
	top_row.add_child(val_lbl)

	var grid: GridContainer = GridContainer.new()
	grid.columns = 3 if is_mobile else 5
	grid.add_theme_constant_override("h_separation", 5)
	grid.add_theme_constant_override("v_separation", 5)
	box.add_child(grid)

	var step_h: float = 44.0
	var step_fs: int = _fs(11.5 if is_mobile else 12.0)
	var step_btns: Array[Button] = []

	var sub_btn: Button = Button.new()
	sub_btn.text = "-50"
	sub_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sub_btn.custom_minimum_size = Vector2(0.0, step_h)
	_apply_button_theme(
		sub_btn,
		UIStyleTokens.DS_SURFACE_DIM,
		"#382422",
		"#1A1110",
		UIStyleTokens.DS_OUTLINE,
		Color(UIStyleTokens.DS_ON_SURFACE),
		true,
		step_h,
		step_fs,
		6.0,
		true
	)
	sub_btn.pressed.connect(func() -> void: _on_trade_cash_step_pressed(edit_offer_flag, -50))
	grid.add_child(sub_btn)
	step_btns.append(sub_btn)

	for step_val: int in TradeAndAuctionHelper.TRADE_CASH_STEPS:
		var s_btn: Button = Button.new()
		s_btn.text = "+%d" % step_val
		s_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		s_btn.custom_minimum_size = Vector2(0.0, step_h)
		_apply_button_theme(
			s_btn,
			UIStyleTokens.DS_SURFACE_DIM,
			UIStyleTokens.DS_SURFACE_HIGH,
			"#120E0D",
			UIStyleTokens.DS_OUTLINE,
			Color(UIStyleTokens.DS_ON_SURFACE),
			true,
			step_h,
			step_fs,
			6.0,
			true
		)
		var captured_step: int = step_val
		s_btn.pressed.connect(func() -> void: _on_trade_cash_step_pressed(edit_offer_flag, captured_step))
		grid.add_child(s_btn)
		step_btns.append(s_btn)

	var clear_btn: Button = Button.new()
	clear_btn.text = "×"
	clear_btn.tooltip_text = "Zerar Pilas deste lado"
	clear_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	clear_btn.custom_minimum_size = Vector2(0.0, step_h)
	_apply_button_theme(
		clear_btn,
		UIStyleTokens.DS_SURFACE_DIM,
		UIStyleTokens.DS_SECONDARY,
		"#5C120D",
		UIStyleTokens.DS_SECONDARY,
		Color(UIStyleTokens.DS_ON_SURFACE),
		true,
		step_h,
		_fs(14.0),
		6.0,
		true
	)
	clear_btn.pressed.connect(func() -> void: _on_trade_cash_step_pressed(edit_offer_flag, 0))
	grid.add_child(clear_btn)
	step_btns.append(clear_btn)

	if is_offer_side:
		_trade_offer_cash_label = val_lbl
		_trade_offer_cash_input = cash_edit
		_trade_offer_step_grid = grid
		_trade_offer_step_btns = step_btns
	else:
		_trade_request_cash_label = val_lbl
		_trade_request_cash_input = cash_edit
		_trade_request_step_grid = grid
		_trade_request_step_btns = step_btns

	return box

func _build_trade_passes_selector_box(is_offer_side: bool, is_mobile: bool) -> VBoxContainer:
	var box: VBoxContainer = VBoxContainer.new()
	box.visible = false
	box.add_theme_constant_override("separation", 4)

	var hdr_lbl: Label = Label.new()
	hdr_lbl.text = "Passes de Porteira (P$ %d/un)" % TradeAndAuctionHelper.PASSE_PORTEIRA_VALUATION
	if _bold_font != null:
		hdr_lbl.add_theme_font_override("font", _bold_font)
	hdr_lbl.add_theme_font_size_override("font_size", _fs(11.0 if is_mobile else 11.5))
	hdr_lbl.add_theme_color_override("font_color", Color("#F8D568"))
	box.add_child(hdr_lbl)

	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(row)

	var btn_sz: Vector2 = Vector2(48.0, 48.0) if is_mobile else Vector2(38.0, 34.0)
	var btn_h: float = btn_sz.y
	var btn_fs: int = _fs(14.0 if is_mobile else 13.0)
	var side_flag: bool = is_offer_side

	var minus_btn: Button = Button.new()
	minus_btn.text = "-"
	_apply_button_theme(minus_btn, UIStyleTokens.DS_SURFACE_DIM, "#382422", "#1A1110", UIStyleTokens.DS_OUTLINE, Color(UIStyleTokens.DS_ON_SURFACE), true, btn_h, btn_fs, 8.0, true)
	minus_btn.custom_minimum_size = btn_sz
	minus_btn.pressed.connect(func() -> void: _on_trade_passes_step_pressed(side_flag, -1))
	row.add_child(minus_btn)

	var count_lbl: Label = Label.new()
	count_lbl.text = "🎫 0 / máx 0"
	count_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	count_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if _bold_font != null:
		count_lbl.add_theme_font_override("font", _bold_font)
	count_lbl.add_theme_font_size_override("font_size", _fs(12.0 if is_mobile else 12.5))
	count_lbl.add_theme_color_override("font_color", Color("#FFF3C4"))
	row.add_child(count_lbl)

	var plus_btn: Button = Button.new()
	plus_btn.text = "+"
	_apply_button_theme(plus_btn, UIStyleTokens.DS_SURFACE_DIM, UIStyleTokens.DS_SURFACE_HIGH, "#120E0D", UIStyleTokens.DS_PRIMARY, Color(UIStyleTokens.DS_PRIMARY), true, btn_h, btn_fs, 8.0, true)
	plus_btn.custom_minimum_size = btn_sz
	plus_btn.pressed.connect(func() -> void: _on_trade_passes_step_pressed(side_flag, 1))
	row.add_child(plus_btn)

	if is_offer_side:
		_trade_offer_passes_label = count_lbl
		_trade_offer_passes_minus_btn = minus_btn
		_trade_offer_passes_plus_btn = plus_btn
	else:
		_trade_request_passes_label = count_lbl
		_trade_request_passes_minus_btn = minus_btn
		_trade_request_passes_plus_btn = plus_btn

	return box

func _build_trade_modal() -> void:
	var is_mobile: bool = _is_mobile_auction_ui()
	_trade_overlay = _create_modal_backdrop(hide_trade_modal)
	_trade_overlay.resized.connect(_layout_trade_modal)

	_trade_shell_margin = MarginContainer.new()
	_trade_shell_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_trade_shell_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_trade_overlay.add_child(_trade_shell_margin)

	var h_center: HBoxContainer = HBoxContainer.new()
	h_center.alignment = BoxContainer.ALIGNMENT_CENTER
	h_center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h_center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	h_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_trade_shell_margin.add_child(h_center)

	_trade_card = PanelContainer.new()
	_trade_card_style = _make_panel_style(UIStyleTokens.DS_SURFACE_LOW, UIStyleTokens.DS_PRIMARY, 10, 2)
	_trade_card.add_theme_stylebox_override("panel", _trade_card_style)
	h_center.add_child(_trade_card)

	var root_vbox: VBoxContainer = VBoxContainer.new()
	root_vbox.add_theme_constant_override("separation", 0)
	root_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_trade_card.add_child(root_vbox)

	# --- CABEÇALHO + SELETOR DE PARTICIPANTE ---
	var header_panel: PanelContainer = PanelContainer.new()
	var hdr_sb: StyleBoxFlat = StyleBoxFlat.new()
	hdr_sb.bg_color = Color(UIStyleTokens.DS_SURFACE_DIM)
	hdr_sb.border_color = Color(UIStyleTokens.DS_OUTLINE)
	hdr_sb.border_width_bottom = 1
	hdr_sb.corner_radius_top_left = 14 if is_mobile else 8
	hdr_sb.corner_radius_top_right = 14 if is_mobile else 8
	hdr_sb.content_margin_left = 14.0 if is_mobile else 22.0
	hdr_sb.content_margin_right = 14.0 if is_mobile else 22.0
	hdr_sb.content_margin_top = 8.0 if is_mobile else 12.0
	hdr_sb.content_margin_bottom = 10.0 if is_mobile else 12.0
	header_panel.add_theme_stylebox_override("panel", hdr_sb)
	root_vbox.add_child(header_panel)
	if not is_mobile:
		_enable_modal_drag(_trade_card, header_panel, _trade_overlay)

	var hdr_vbox: VBoxContainer = VBoxContainer.new()
	hdr_vbox.add_theme_constant_override("separation", 8)
	header_panel.add_child(hdr_vbox)

	_trade_drag_pill_row = HBoxContainer.new()
	_trade_drag_pill_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_trade_drag_pill_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_trade_drag_pill_row.visible = is_mobile
	var drag_pill: Panel = Panel.new()
	drag_pill.custom_minimum_size = Vector2(48.0, 5.0)
	drag_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var dp_sb: StyleBoxFlat = StyleBoxFlat.new()
	dp_sb.bg_color = Color(UIStyleTokens.DS_OUTLINE_VARIANT)
	dp_sb.set_corner_radius_all(99)
	drag_pill.add_theme_stylebox_override("panel", dp_sb)
	_trade_drag_pill_row.add_child(drag_pill)
	hdr_vbox.add_child(_trade_drag_pill_row)

	var title_row: HBoxContainer = HBoxContainer.new()
	title_row.add_theme_constant_override("separation", 10)
	title_row.alignment = BoxContainer.ALIGNMENT_CENTER
	hdr_vbox.add_child(title_row)

	var title_col: VBoxContainer = VBoxContainer.new()
	title_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_col.add_theme_constant_override("separation", 1)
	title_row.add_child(title_col)

	var title_lbl: Label = Label.new()
	title_lbl.text = "Feira de Negócios"
	if _bold_font != null:
		title_lbl.add_theme_font_override("font", _bold_font)
	title_lbl.add_theme_font_size_override("font_size", _fs(19.0 if is_mobile else 21.0))
	title_lbl.add_theme_color_override("font_color", Color(UIStyleTokens.DS_ON_SURFACE))
	title_col.add_child(title_lbl)

	if not is_mobile:
		var sub_lbl: Label = Label.new()
		sub_lbl.text = "Troca direta de escrituras e Pilas entre estanceiros"
		sub_lbl.add_theme_font_size_override("font_size", _fs(12.0))
		sub_lbl.add_theme_color_override("font_color", Color(UIStyleTokens.DS_ON_SURFACE_VARIANT))
		title_col.add_child(sub_lbl)

	_trade_ally_header_pill = PanelContainer.new()
	_trade_ally_header_pill.visible = false
	_trade_ally_header_pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var ally_hdr_sb: StyleBoxFlat = _make_panel_style(UIStyleTokens.DS_PRIMARY, UIStyleTokens.DS_PRIMARY, 6, 1)
	ally_hdr_sb.content_margin_left = 8.0
	ally_hdr_sb.content_margin_right = 8.0
	ally_hdr_sb.content_margin_top = 3.0
	ally_hdr_sb.content_margin_bottom = 3.0
	_trade_ally_header_pill.add_theme_stylebox_override("panel", ally_hdr_sb)
	var ally_hdr_lbl: Label = Label.new()
	ally_hdr_lbl.text = "Parceria de Galpão"
	if _bold_font != null:
		ally_hdr_lbl.add_theme_font_override("font", _bold_font)
	ally_hdr_lbl.add_theme_font_size_override("font_size", _fs(11.0))
	ally_hdr_lbl.add_theme_color_override("font_color", Color(UIStyleTokens.DS_ON_PRIMARY))
	_trade_ally_header_pill.add_child(ally_hdr_lbl)
	title_row.add_child(_trade_ally_header_pill)

	_trade_close_top_btn = Button.new()
	_trade_close_top_btn.text = "Fechar [ESC]"
	_trade_close_top_btn.visible = not is_mobile
	_trade_close_top_btn.custom_minimum_size = Vector2(0.0, 44.0)
	_apply_button_theme(
		_trade_close_top_btn,
		UIStyleTokens.DS_SURFACE_LOW,
		UIStyleTokens.DS_SURFACE_HIGH,
		UIStyleTokens.DS_SURFACE_DIM,
		UIStyleTokens.DS_OUTLINE,
		Color(UIStyleTokens.DS_ON_SURFACE_VARIANT),
		false,
		44.0,
		_fs(12.0),
		12.0,
		true
	)
	_trade_close_top_btn.pressed.connect(hide_trade_modal)
	title_row.add_child(_trade_close_top_btn)

	var target_row: HBoxContainer = HBoxContainer.new()
	target_row.add_theme_constant_override("separation", 10)
	target_row.alignment = BoxContainer.ALIGNMENT_CENTER
	hdr_vbox.add_child(target_row)

	var p_lbl: Label = Label.new()
	p_lbl.text = "Participante:" if is_mobile else "Negociar com estanceiro:"
	if _bold_font != null:
		p_lbl.add_theme_font_override("font", _bold_font)
	p_lbl.add_theme_font_size_override("font_size", _fs(12.5 if is_mobile else 13.0))
	p_lbl.add_theme_color_override("font_color", Color(UIStyleTokens.DS_ON_SURFACE_VARIANT))
	target_row.add_child(p_lbl)

	var opt_h: float = 48.0 if is_mobile else 44.0
	_trade_target_select = OptionButton.new()
	_trade_target_select.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_trade_target_select.clip_text = true
	_trade_target_select.custom_minimum_size = Vector2(0.0, opt_h)
	_apply_button_theme(
		_trade_target_select,
		UIStyleTokens.DS_SURFACE_HIGH,
		"#293F31",
		UIStyleTokens.DS_SURFACE_LOW,
		UIStyleTokens.DS_PRIMARY,
		Color(UIStyleTokens.DS_ON_SURFACE),
		true,
		opt_h,
		_fs(13.0 if is_mobile else 13.5),
		12.0,
		true
	)
	_trade_target_select.item_selected.connect(func(_i: int) -> void:
		_trade_offer_passes = 0
		_trade_request_passes = 0
		_refresh_trade_dropdowns()
	)
	target_row.add_child(_trade_target_select)

	# --- CORPO CENTRAL: DUAS COLUNAS + OPÇÕES DE PARCERIA + BALANÇA CAMPEIRA ---
	var body_margin: MarginContainer = MarginContainer.new()
	body_margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body_margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_margin.add_theme_constant_override("margin_left", 12 if is_mobile else 22)
	body_margin.add_theme_constant_override("margin_right", 12 if is_mobile else 22)
	body_margin.add_theme_constant_override("margin_top", 10 if is_mobile else 14)
	body_margin.add_theme_constant_override("margin_bottom", 10 if is_mobile else 12)
	root_vbox.add_child(body_margin)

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

	# Coluna Esquerda: Seu Oferecimento
	var left_panel: PanelContainer = PanelContainer.new()
	left_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var left_sb: StyleBoxFlat = _make_panel_style(UIStyleTokens.DS_SURFACE_CONTAINER, UIStyleTokens.DS_OUTLINE, 8, 1)
	left_sb.content_margin_left = 10.0 if is_mobile else 14.0
	left_sb.content_margin_right = 10.0 if is_mobile else 14.0
	left_sb.content_margin_top = 10.0 if is_mobile else 12.0
	left_sb.content_margin_bottom = 10.0 if is_mobile else 12.0
	left_panel.add_theme_stylebox_override("panel", left_sb)
	cols.add_child(left_panel)

	var left_col: VBoxContainer = VBoxContainer.new()
	left_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_col.add_theme_constant_override("separation", 8)
	left_panel.add_child(left_col)

	var left_hdr: HBoxContainer = HBoxContainer.new()
	left_hdr.add_theme_constant_override("separation", 6)
	left_col.add_child(left_hdr)

	var l_lbl: Label = Label.new()
	l_lbl.text = "Seu Oferecimento"
	l_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l_lbl.clip_text = true
	if _bold_font != null:
		l_lbl.add_theme_font_override("font", _bold_font)
	l_lbl.add_theme_font_size_override("font_size", _fs(13.5 if is_mobile else 16.0))
	l_lbl.add_theme_color_override("font_color", Color(UIStyleTokens.DS_ON_SURFACE))
	left_hdr.add_child(l_lbl)
	_trade_offer_title_label = l_lbl

	_trade_offer_total_label = Label.new()
	_trade_offer_total_label.text = "P$ 0" if is_mobile else "Total: P$ 0"
	if _bold_font != null:
		_trade_offer_total_label.add_theme_font_override("font", _bold_font)
	_trade_offer_total_label.add_theme_font_size_override("font_size", _fs(12.0 if is_mobile else 13.5))
	_trade_offer_total_label.add_theme_color_override("font_color", Color(UIStyleTokens.DS_PRIMARY))
	left_hdr.add_child(_trade_offer_total_label)

	var offer_scroll: ScrollContainer = ScrollContainer.new()
	offer_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	offer_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	offer_scroll.custom_minimum_size = Vector2(0.0, 96.0 if is_mobile else 132.0)
	offer_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	UIStyleTokens.configure_touch_scroll(offer_scroll)
	left_col.add_child(offer_scroll)

	_trade_offer_lots_box = VBoxContainer.new()
	_trade_offer_lots_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_trade_offer_lots_box.add_theme_constant_override("separation", 6)
	offer_scroll.add_child(_trade_offer_lots_box)

	_trade_offer_passes_box = _build_trade_passes_selector_box(true, is_mobile)
	left_col.add_child(_trade_offer_passes_box)

	_trade_offer_cash_box = _build_trade_cash_ladder_box(true, is_mobile)
	left_col.add_child(_trade_offer_cash_box)

	# Coluna Direita: Sua Solicitação
	var right_panel: PanelContainer = PanelContainer.new()
	right_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var right_sb: StyleBoxFlat = _make_panel_style(UIStyleTokens.DS_SURFACE_CONTAINER, UIStyleTokens.DS_OUTLINE, 8, 1)
	right_sb.content_margin_left = 10.0 if is_mobile else 14.0
	right_sb.content_margin_right = 10.0 if is_mobile else 14.0
	right_sb.content_margin_top = 10.0 if is_mobile else 12.0
	right_sb.content_margin_bottom = 10.0 if is_mobile else 12.0
	right_panel.add_theme_stylebox_override("panel", right_sb)
	cols.add_child(right_panel)

	var right_col: VBoxContainer = VBoxContainer.new()
	right_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_col.add_theme_constant_override("separation", 8)
	right_panel.add_child(right_col)

	var right_hdr: HBoxContainer = HBoxContainer.new()
	right_hdr.add_theme_constant_override("separation", 6)
	right_col.add_child(right_hdr)

	var r_lbl: Label = Label.new()
	r_lbl.text = "Sua Solicitação"
	r_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r_lbl.clip_text = true
	if _bold_font != null:
		r_lbl.add_theme_font_override("font", _bold_font)
	r_lbl.add_theme_font_size_override("font_size", _fs(13.5 if is_mobile else 16.0))
	r_lbl.add_theme_color_override("font_color", Color(UIStyleTokens.DS_ON_SURFACE))
	right_hdr.add_child(r_lbl)
	_trade_request_title_label = r_lbl

	_trade_request_total_label = Label.new()
	_trade_request_total_label.text = "P$ 0" if is_mobile else "Total: P$ 0"
	if _bold_font != null:
		_trade_request_total_label.add_theme_font_override("font", _bold_font)
	_trade_request_total_label.add_theme_font_size_override("font_size", _fs(12.0 if is_mobile else 13.5))
	_trade_request_total_label.add_theme_color_override("font_color", Color(UIStyleTokens.DS_PRIMARY))
	right_hdr.add_child(_trade_request_total_label)

	var req_scroll: ScrollContainer = ScrollContainer.new()
	req_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	req_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	req_scroll.custom_minimum_size = Vector2(0.0, 96.0 if is_mobile else 132.0)
	req_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	UIStyleTokens.configure_touch_scroll(req_scroll)
	right_col.add_child(req_scroll)

	_trade_request_lots_box = VBoxContainer.new()
	_trade_request_lots_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_trade_request_lots_box.add_theme_constant_override("separation", 6)
	req_scroll.add_child(_trade_request_lots_box)

	_trade_request_passes_box = _build_trade_passes_selector_box(false, is_mobile)
	right_col.add_child(_trade_request_passes_box)

	_trade_request_cash_box = _build_trade_cash_ladder_box(false, is_mobile)
	right_col.add_child(_trade_request_cash_box)

	# Aviso de Caixa Compartilhado quando o alvo é Aliado (Parceria de Galpão)
	_trade_ally_wallet_panel = PanelContainer.new()
	_trade_ally_wallet_panel.visible = false
	var ally_note_sb: StyleBoxFlat = _make_panel_style(UIStyleTokens.DS_SURFACE_HIGH, UIStyleTokens.DS_PRIMARY, 8, 1)
	ally_note_sb.content_margin_left = 12.0
	ally_note_sb.content_margin_right = 12.0
	ally_note_sb.content_margin_top = 8.0
	ally_note_sb.content_margin_bottom = 8.0
	_trade_ally_wallet_panel.add_theme_stylebox_override("panel", ally_note_sb)
	var ally_note_lbl: Label = Label.new()
	ally_note_lbl.text = "Parceria de Galpão: o caixa em Pilas e a isenção de aluguel já são compartilhados pela equipe. Repasse ou troque escrituras livremente!"
	ally_note_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ally_note_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ally_note_lbl.add_theme_font_size_override("font_size", _fs(11.5 if is_mobile else 12.5))
	ally_note_lbl.add_theme_color_override("font_color", Color(UIStyleTokens.DS_ON_SURFACE))
	_trade_ally_wallet_panel.add_child(ally_note_lbl)
	body_vbox.add_child(_trade_ally_wallet_panel)

	# Toggle Parceria Campeira (Rival: 3 rodadas sem aluguel)
	var waiver_h: float = 44.0
	_trade_waiver_btn = Button.new()
	_trade_waiver_btn.toggle_mode = true
	_trade_waiver_btn.button_pressed = false
	_trade_waiver_btn.custom_minimum_size = Vector2(0.0, waiver_h)
	_trade_waiver_btn.text = "Parceria Campeira (3 rodadas sem aluguel): Desligada"
	_apply_button_theme(
		_trade_waiver_btn,
		UIStyleTokens.DS_SURFACE_DIM,
		UIStyleTokens.DS_SURFACE_HIGH,
		"#120E0D",
		UIStyleTokens.DS_OUTLINE,
		Color(UIStyleTokens.DS_ON_SURFACE_VARIANT),
		false,
		waiver_h,
		_fs(12.0 if is_mobile else 12.5),
		10.0,
		true
	)
	_trade_waiver_btn.toggled.connect(func(pressed: bool) -> void:
		_trade_waiver_enabled = pressed
		_sync_trade_waiver_btn_visual()
		_refresh_trade_summary()
	)
	body_vbox.add_child(_trade_waiver_btn)

	# --- COMPONENTE CENTRAL: BALANÇA CAMPEIRA ---
	var bal_panel: PanelContainer = PanelContainer.new()
	var bal_sb: StyleBoxFlat = _make_panel_style(UIStyleTokens.DS_SURFACE_DIM, UIStyleTokens.DS_OUTLINE, 8, 1)
	bal_sb.content_margin_left = 12.0 if is_mobile else 16.0
	bal_sb.content_margin_right = 12.0 if is_mobile else 16.0
	bal_sb.content_margin_top = 8.0 if is_mobile else 10.0
	bal_sb.content_margin_bottom = 8.0 if is_mobile else 10.0
	bal_panel.add_theme_stylebox_override("panel", bal_sb)
	body_vbox.add_child(bal_panel)

	var bal_vbox: VBoxContainer = VBoxContainer.new()
	bal_vbox.add_theme_constant_override("separation", 6)
	bal_panel.add_child(bal_vbox)

	var bal_top: HBoxContainer = HBoxContainer.new()
	bal_top.add_theme_constant_override("separation", 8)
	bal_top.alignment = BoxContainer.ALIGNMENT_CENTER
	bal_vbox.add_child(bal_top)

	var bal_title_lbl: Label = Label.new()
	bal_title_lbl.text = "⚖ Balança Campeira"
	if _bold_font != null:
		bal_title_lbl.add_theme_font_override("font", _bold_font)
	bal_title_lbl.add_theme_font_size_override("font_size", _fs(13.0 if is_mobile else 14.5))
	bal_title_lbl.add_theme_color_override("font_color", Color(UIStyleTokens.DS_ON_SURFACE))
	bal_top.add_child(bal_title_lbl)

	_trade_balance_summary_label = Label.new()
	_trade_balance_summary_label.text = "P$ 0 vs P$ 0"
	_trade_balance_summary_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_trade_balance_summary_label.clip_text = true
	if _bold_font != null:
		_trade_balance_summary_label.add_theme_font_override("font", _bold_font)
	_trade_balance_summary_label.add_theme_font_size_override("font_size", _fs(12.0 if is_mobile else 13.5))
	_trade_balance_summary_label.add_theme_color_override("font_color", Color(UIStyleTokens.DS_ON_SURFACE_VARIANT))
	bal_top.add_child(_trade_balance_summary_label)

	_trade_balance_equalize_btn = Button.new()
	_trade_balance_equalize_btn.text = "Equilibrar" if is_mobile else "⚖ Equilibrar"
	var eq_h: float = 44.0 if is_mobile else 34.0
	_trade_balance_equalize_btn.custom_minimum_size = Vector2(0.0, eq_h)
	_apply_button_theme(
		_trade_balance_equalize_btn,
		UIStyleTokens.DS_SURFACE_LOW,
		UIStyleTokens.DS_SURFACE_HIGH,
		"#101A14",
		UIStyleTokens.DS_PRIMARY,
		Color(UIStyleTokens.DS_PRIMARY),
		true,
		eq_h,
		_fs(11.0 if is_mobile else 12.0),
		8.0,
		true
	)
	_trade_balance_equalize_btn.pressed.connect(_on_trade_equalize_pressed)
	bal_top.add_child(_trade_balance_equalize_btn)

	_trade_balance_pill = PanelContainer.new()
	_trade_balance_pill_style = _make_panel_style(UIStyleTokens.BALANCE_FAIR, UIStyleTokens.BALANCE_FAIR, 6, 1)
	_trade_balance_pill_style.content_margin_left = 10.0
	_trade_balance_pill_style.content_margin_right = 10.0
	_trade_balance_pill_style.content_margin_top = 3.0
	_trade_balance_pill_style.content_margin_bottom = 3.0
	_trade_balance_pill.add_theme_stylebox_override("panel", _trade_balance_pill_style)
	_trade_balance_pill_label = Label.new()
	_trade_balance_pill_label.text = "Acordo Justo"
	if _bold_font != null:
		_trade_balance_pill_label.add_theme_font_override("font", _bold_font)
	_trade_balance_pill_label.add_theme_font_size_override("font_size", _fs(11.5 if is_mobile else 12.5))
	_trade_balance_pill_label.add_theme_color_override("font_color", Color.WHITE)
	_trade_balance_pill.add_child(_trade_balance_pill_label)
	bal_top.add_child(_trade_balance_pill)

	# Barra horizontal simétrica de equilíbrio + agulha calibrada
	var gauge_wrap: Control = Control.new()
	gauge_wrap.custom_minimum_size = Vector2(0.0, 18.0)
	gauge_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bal_vbox.add_child(gauge_wrap)

	var track_frame: PanelContainer = PanelContainer.new()
	track_frame.clip_contents = true
	track_frame.anchor_left = 0.0
	track_frame.anchor_right = 1.0
	track_frame.anchor_top = 0.0
	track_frame.anchor_bottom = 0.0
	track_frame.offset_top = 3.0
	track_frame.offset_bottom = 15.0
	track_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tf_sb: StyleBoxFlat = _make_panel_style(UIStyleTokens.DS_SURFACE_CONTAINER, UIStyleTokens.DS_OUTLINE, 6, 1)
	tf_sb.content_margin_left = 0.0
	tf_sb.content_margin_right = 0.0
	tf_sb.content_margin_top = 0.0
	tf_sb.content_margin_bottom = 0.0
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
		[UIStyleTokens.BALANCE_BLOCKED, 0.22, false]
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
			_trade_balance_center_zone_style = z_sb
		zones_hb.add_child(z_panel)

	_trade_balance_needle = Panel.new()
	_trade_balance_needle.anchor_left = 0.5
	_trade_balance_needle.anchor_right = 0.5
	_trade_balance_needle.anchor_top = 0.0
	_trade_balance_needle.anchor_bottom = 0.0
	_trade_balance_needle.offset_left = -5.0
	_trade_balance_needle.offset_right = 5.0
	_trade_balance_needle.offset_top = 0.0
	_trade_balance_needle.offset_bottom = 18.0
	_trade_balance_needle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var nd_sb: StyleBoxFlat = StyleBoxFlat.new()
	nd_sb.bg_color = Color(UIStyleTokens.DS_ON_SURFACE)
	nd_sb.border_color = Color(UIStyleTokens.DS_SURFACE_DIM)
	nd_sb.set_border_width_all(2)
	nd_sb.set_corner_radius_all(3)
	_trade_balance_needle.add_theme_stylebox_override("panel", nd_sb)
	gauge_wrap.add_child(_trade_balance_needle)

	var bal_meta_row: HBoxContainer = HBoxContainer.new()
	bal_meta_row.add_theme_constant_override("separation", 8)
	bal_vbox.add_child(bal_meta_row)

	_trade_summary_label = Label.new()
	_trade_summary_label.text = ""
	_trade_summary_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_trade_summary_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_trade_summary_label.add_theme_font_size_override("font_size", _fs(11.2 if is_mobile else 12.0))
	_trade_summary_label.add_theme_color_override("font_color", Color(UIStyleTokens.DS_ON_SURFACE_VARIANT))
	bal_meta_row.add_child(_trade_summary_label)

	_trade_balance_diff_label = Label.new()
	_trade_balance_diff_label.text = "Diferença: 0%"
	if _bold_font != null:
		_trade_balance_diff_label.add_theme_font_override("font", _bold_font)
	_trade_balance_diff_label.add_theme_font_size_override("font_size", _fs(11.2 if is_mobile else 12.0))
	_trade_balance_diff_label.add_theme_color_override("font_color", Color(UIStyleTokens.DS_ON_SURFACE))
	bal_meta_row.add_child(_trade_balance_diff_label)

	# --- BARRA INFERIOR DE AÇÃO (30% Cancelar / 70% Enviar Oferta de Negócio) ---
	var footer_panel: PanelContainer = PanelContainer.new()
	var ftr_sb: StyleBoxFlat = StyleBoxFlat.new()
	ftr_sb.bg_color = Color(UIStyleTokens.DS_SURFACE_DIM)
	ftr_sb.border_color = Color(UIStyleTokens.DS_OUTLINE)
	ftr_sb.border_width_top = 1
	ftr_sb.corner_radius_bottom_left = 0 if is_mobile else 8
	ftr_sb.corner_radius_bottom_right = 0 if is_mobile else 8
	ftr_sb.content_margin_left = 14.0 if is_mobile else 22.0
	ftr_sb.content_margin_right = 14.0 if is_mobile else 22.0
	ftr_sb.content_margin_top = 8.0 if is_mobile else 10.0
	ftr_sb.content_margin_bottom = 10.0 if is_mobile else 10.0
	footer_panel.add_theme_stylebox_override("panel", ftr_sb)
	root_vbox.add_child(footer_panel)

	var footer_vbox: VBoxContainer = VBoxContainer.new()
	footer_vbox.add_theme_constant_override("separation", 4)
	footer_panel.add_child(footer_vbox)

	var btn_row: HBoxContainer = HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 10 if is_mobile else 14)
	footer_vbox.add_child(btn_row)

	var cta_h: float = 48.0
	_trade_cancel_btn = Button.new()
	_trade_cancel_btn.text = "Cancelar Troca"
	_trade_cancel_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_trade_cancel_btn.size_flags_stretch_ratio = 0.30
	_trade_cancel_btn.custom_minimum_size = Vector2(0.0, cta_h)
	_apply_button_theme(
		_trade_cancel_btn,
		UIStyleTokens.DS_SECONDARY,
		"#A3241B",
		"#69140E",
		UIStyleTokens.DS_SECONDARY,
		Color(UIStyleTokens.DS_ON_SURFACE),
		true,
		cta_h,
		_fs(12.5 if is_mobile else 13.5),
		8.0,
		true
	)
	_trade_cancel_btn.pressed.connect(hide_trade_modal)
	btn_row.add_child(_trade_cancel_btn)

	_trade_confirm_btn = Button.new()
	_trade_confirm_btn.text = "Enviar Oferta de Negócio"
	_trade_confirm_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_trade_confirm_btn.size_flags_stretch_ratio = 0.70
	_trade_confirm_btn.custom_minimum_size = Vector2(0.0, cta_h)
	_apply_button_theme(
		_trade_confirm_btn,
		UIStyleTokens.DS_PRIMARY,
		UIStyleTokens.DS_PRIMARY_HOVER,
		"#B38610",
		UIStyleTokens.DS_PRIMARY,
		Color(UIStyleTokens.DS_ON_PRIMARY),
		true,
		cta_h,
		_fs(13.5 if is_mobile else 14.5),
		12.0,
		true
	)
	_trade_confirm_btn.pressed.connect(_emit_trade)
	btn_row.add_child(_trade_confirm_btn)

	_trade_shortcut_hint_label = Label.new()
	_trade_shortcut_hint_label.text = "[ESC: Cancelar | Espaço: Confirmar]"
	_trade_shortcut_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_trade_shortcut_hint_label.visible = not is_mobile
	_trade_shortcut_hint_label.add_theme_font_size_override("font_size", _fs(11.0))
	_trade_shortcut_hint_label.add_theme_color_override("font_color", Color(UIStyleTokens.DS_ON_SURFACE_VARIANT))
	footer_vbox.add_child(_trade_shortcut_hint_label)

	_layout_trade_modal()

func show_trade_modal(pre_target_id: int = -1, pre_request_tile: int = -1, pre_offer_tile: int = -1) -> void:
	if _trade_overlay == null:
		return
	_trade_offer_cash = 0
	_trade_request_cash = 0
	_trade_cash_value = 0
	_trade_offer_passes = 0
	_trade_request_passes = 0
	_trade_selected_offer_tiles.clear()
	_trade_selected_request_tiles.clear()
	_trade_waiver_enabled = false
	if _trade_waiver_btn != null:
		_trade_waiver_btn.set_pressed_no_signal(false)
		_sync_trade_waiver_btn_visual()
	_sync_trade_cash_inputs(true)
	_layout_trade_modal()
	_refresh_trade_targets(pre_target_id, pre_request_tile, pre_offer_tile)
	_trade_overlay.move_to_front()
	_trade_overlay.visible = true

func _sync_trade_waiver_btn_visual() -> void:
	if _trade_waiver_btn == null:
		return
	var is_mobile: bool = _is_mobile_auction_ui()
	var btn_h: float = 44.0
	if _trade_waiver_enabled:
		_trade_waiver_btn.text = "Parceria Campeira Ativa: 3 rodadas sem aluguel mútuo"
		_apply_button_theme(
			_trade_waiver_btn,
			UIStyleTokens.DS_SURFACE_HIGH,
			"#2C4636",
			UIStyleTokens.DS_SURFACE_LOW,
			UIStyleTokens.DS_PRIMARY,
			Color(UIStyleTokens.DS_ON_SURFACE),
			true,
			btn_h,
			_fs(12.0 if is_mobile else 12.5),
			10.0,
			true
		)
	else:
		_trade_waiver_btn.text = "Parceria Campeira (3 rodadas sem aluguel): Desligada"
		_apply_button_theme(
			_trade_waiver_btn,
			UIStyleTokens.DS_SURFACE_DIM,
			UIStyleTokens.DS_SURFACE_HIGH,
			"#120E0D",
			UIStyleTokens.DS_OUTLINE,
			Color(UIStyleTokens.DS_ON_SURFACE_VARIANT),
			false,
			btn_h,
			_fs(12.0 if is_mobile else 12.5),
			10.0,
			true
		)

func hide_trade_modal() -> void:
	if _trade_overlay != null:
		_trade_overlay.visible = false

func _get_selected_trade_target_id() -> int:
	if _trade_target_select == null or _trade_target_select.selected < 0:
		return -1
	var meta: Variant = _trade_target_select.get_selected_metadata()
	return int(meta) if meta != null else -1

func _find_cached_player_by_id(player_id: int) -> Dictionary:
	for p: Dictionary in _cached_players:
		if int(p.get("id", -1)) == player_id:
			return p
	return {}

func _is_selected_trade_target_allied() -> bool:
	if _cached_current_idx < 0 or _cached_current_idx >= _cached_players.size():
		return false
	var cur_team_id: int = int(_cached_players[_cached_current_idx].get("team_id", -1))
	if cur_team_id < 0:
		return false
	var target_p: Dictionary = _find_cached_player_by_id(_get_selected_trade_target_id())
	if target_p.is_empty():
		return false
	return int(target_p.get("team_id", -1)) == cur_team_id

func _get_trade_side_max_cash(is_offer_side: bool) -> int:
	if is_offer_side:
		if _cached_current_idx >= 0 and _cached_current_idx < _cached_players.size():
			return maxi(0, int(_cached_players[_cached_current_idx].get("money", 0)))
		return 0
	var target_p: Dictionary = _find_cached_player_by_id(_get_selected_trade_target_id())
	if not target_p.is_empty():
		return maxi(0, int(target_p.get("money", 0)))
	return 0

func _sync_trade_cash_inputs(force_update: bool = false) -> void:
	_updating_trade_cash_inputs = true
	if _trade_offer_cash_input != null and (force_update or not _trade_offer_cash_input.has_focus()):
		_trade_offer_cash_input.text = str(_trade_offer_cash) if _trade_offer_cash > 0 else ""
	if _trade_request_cash_input != null and (force_update or not _trade_request_cash_input.has_focus()):
		_trade_request_cash_input.text = str(_trade_request_cash) if _trade_request_cash > 0 else ""
	_updating_trade_cash_inputs = false

func _on_trade_cash_text_changed(is_offer_side: bool, raw_text: String) -> void:
	if _updating_trade_cash_inputs:
		return
	if _is_selected_trade_target_allied():
		_trade_offer_cash = 0
		_trade_request_cash = 0
		_trade_cash_value = 0
		_sync_trade_cash_inputs(true)
		_refresh_trade_summary()
		return
	var digits: String = ""
	for i: int in range(raw_text.length()):
		var ch: String = raw_text.substr(i, 1)
		if ch >= "0" and ch <= "9":
			digits += ch
	var max_limit: int = _get_trade_side_max_cash(is_offer_side)
	var parsed_val: int = clampi(int(digits) if digits != "" else 0, 0, max_limit)
	if is_offer_side:
		_trade_offer_cash = parsed_val
		if parsed_val > 0:
			_trade_request_cash = 0
	else:
		_trade_request_cash = parsed_val
		if parsed_val > 0:
			_trade_offer_cash = 0
	_trade_cash_value = _trade_offer_cash - _trade_request_cash

	var target_edit: LineEdit = _trade_offer_cash_input if is_offer_side else _trade_request_cash_input
	var normalized_str: String = str(parsed_val) if parsed_val > 0 else ""
	_updating_trade_cash_inputs = true
	if target_edit != null and target_edit.text != normalized_str:
		target_edit.text = normalized_str
		target_edit.caret_column = normalized_str.length()
	var opposite_edit: LineEdit = _trade_request_cash_input if is_offer_side else _trade_offer_cash_input
	if opposite_edit != null and parsed_val > 0 and opposite_edit.text != "":
		opposite_edit.text = ""
	_updating_trade_cash_inputs = false
	_refresh_trade_summary()

func _on_trade_cash_step_pressed(is_offer_side: bool, step_val: int) -> void:
	if _is_selected_trade_target_allied():
		_trade_offer_cash = 0
		_trade_request_cash = 0
		_trade_cash_value = 0
		_sync_trade_cash_inputs(true)
		_refresh_trade_summary()
		return
	var max_limit: int = _get_trade_side_max_cash(is_offer_side)
	if is_offer_side:
		if step_val > 0:
			_trade_request_cash = 0
		_trade_offer_cash = TradeAndAuctionHelper.apply_cash_step(_trade_offer_cash, step_val, max_limit)
	else:
		if step_val > 0:
			_trade_offer_cash = 0
		_trade_request_cash = TradeAndAuctionHelper.apply_cash_step(_trade_request_cash, step_val, max_limit)
	_trade_cash_value = _trade_offer_cash - _trade_request_cash
	_sync_trade_cash_inputs(true)
	_refresh_trade_summary()

func _on_trade_passes_step_pressed(is_offer_side: bool, delta: int) -> void:
	if not _cached_is_dynamic_mode:
		_trade_offer_passes = 0
		_trade_request_passes = 0
		_refresh_trade_summary()
		return
	if is_offer_side:
		var sender_pid: int = int(_cached_players[_cached_current_idx].get("id", -1)) if (_cached_current_idx >= 0 and _cached_current_idx < _cached_players.size()) else -1
		var max_off: int = _get_player_passes_count(sender_pid)
		_trade_offer_passes = clampi(_trade_offer_passes + delta, 0, max_off)
	else:
		var target_pid: int = _get_selected_trade_target_id()
		var max_req: int = _get_player_passes_count(target_pid)
		_trade_request_passes = clampi(_trade_request_passes + delta, 0, max_req)
	_refresh_trade_summary()

func _on_trade_equalize_pressed() -> void:
	if _is_selected_trade_target_allied() or _get_selected_trade_target_id() < 0:
		return
	var eff_off_passes: int = _trade_offer_passes if _cached_is_dynamic_mode else 0
	var eff_req_passes: int = _trade_request_passes if _cached_is_dynamic_mode else 0
	var offer_deeds_val: int = TradeAndAuctionHelper.calculate_properties_valuation(
		_trade_selected_offer_tiles, _cached_tiles, _cached_mortgaged_map
	) + maxi(0, eff_off_passes) * TradeAndAuctionHelper.PASSE_PORTEIRA_VALUATION
	var req_deeds_val: int = TradeAndAuctionHelper.calculate_properties_valuation(
		_trade_selected_request_tiles, _cached_tiles, _cached_mortgaged_map
	) + maxi(0, eff_req_passes) * TradeAndAuctionHelper.PASSE_PORTEIRA_VALUATION
	var diff: int = offer_deeds_val - req_deeds_val
	if diff > 0:
		_trade_request_cash = clampi(diff, 0, _get_trade_side_max_cash(false))
		_trade_offer_cash = 0
	elif diff < 0:
		_trade_offer_cash = clampi(-diff, 0, _get_trade_side_max_cash(true))
		_trade_request_cash = 0
	else:
		_trade_offer_cash = 0
		_trade_request_cash = 0
	_trade_cash_value = _trade_offer_cash - _trade_request_cash
	_sync_trade_cash_inputs(true)
	_refresh_trade_summary()

func _refresh_trade_targets(pre_target_id: int = -1, pre_request_tile: int = -1, pre_offer_tile: int = -1) -> void:
	if _trade_target_select == null:
		return
	var prev_target_meta: Variant = _trade_target_select.get_selected_metadata() if _trade_target_select.selected >= 0 else null
	var wanted_target_id: int = pre_target_id if pre_target_id >= 0 else (int(prev_target_meta) if prev_target_meta != null else -1)
	_trade_target_select.clear()
	var selected_idx: int = 0
	var cur_team_id: int = -1
	if _cached_current_idx >= 0 and _cached_current_idx < _cached_players.size():
		cur_team_id = int(_cached_players[_cached_current_idx].get("team_id", -1))

	for i: int in range(_cached_players.size()):
		if i == _cached_current_idx:
			continue
		var p: Dictionary = _cached_players[i]
		if bool(p.get("bankrupt", false)):
			continue
		var p_team_id: int = int(p.get("team_id", -1))
		var is_ally: bool = (cur_team_id >= 0 and p_team_id == cur_team_id)
		var pid: int = int(p.get("id", i))
		var bot_tag: String = " [BOT]" if bool(p.get("is_bot", false)) else ""
		var raw_team_name: String = str(p.get("team_name", "EQUIPE")).strip_edges().to_upper()
		if raw_team_name == "":
			raw_team_name = "EQUIPE"
		var team_tag: String = ""
		if is_ally:
			team_tag = " [ALIADO • %s]" % raw_team_name
		elif p_team_id >= 0:
			team_tag = " [%s]" % raw_team_name
		_trade_target_select.add_item("%s%s%s (%s)" % [str(p.get("name", "Estanceiro")), bot_tag, team_tag, _format_brl(int(p.get("money", 0)))])
		var item_idx: int = _trade_target_select.item_count - 1
		_trade_target_select.set_item_metadata(item_idx, pid)
		if wanted_target_id >= 0 and wanted_target_id == pid:
			selected_idx = item_idx

	if _trade_target_select.item_count > 0:
		_trade_target_select.select(selected_idx)
	_refresh_trade_dropdowns(pre_request_tile, pre_offer_tile)

func set_board_snapshot_meta(
	owners_map: Dictionary[int, int],
	buildings_map: Dictionary[int, int],
	mortgaged_map: Dictionary[int, bool],
	tradable_map: Dictionary[int, bool]
) -> void:
	_cached_owners_map = owners_map.duplicate()
	_cached_buildings_map = buildings_map.duplicate()
	_cached_mortgaged_map = mortgaged_map.duplicate()
	_cached_tradable_map = tradable_map.duplicate()

func _is_tile_tradable_in_cache(tile_idx: int) -> bool:
	if _cached_tradable_map.has(tile_idx):
		return bool(_cached_tradable_map[tile_idx])
	if _cached_buildings_map.get(tile_idx, 0) > 0:
		return false
	if tile_idx >= 0 and tile_idx < _cached_tiles.size():
		var g_name: String = str(_cached_tiles[tile_idx].get("group", ""))
		if g_name != "":
			for i: int in range(_cached_tiles.size()):
				var t: Dictionary = _cached_tiles[i]
				if str(t.get("type", "")) == "PROPERTY" and str(t.get("group", "")) == g_name:
					if _cached_buildings_map.get(i, 0) > 0:
						return false
	return true

func _collect_side_properties_for_player(ref_player: Dictionary, direct_only: bool = false) -> Array[int]:
	var out: Array[int] = []
	var seen: Dictionary[int, bool] = {}
	var ref_pid: int = int(ref_player.get("id", -1))
	var tid: int = int(ref_player.get("team_id", -1))
	if tid >= 0 and not direct_only:
		for p: Dictionary in _cached_players:
			if int(p.get("team_id", -1)) == tid:
				for t_v: Variant in (p.get("properties", []) as Array):
					var idx_i: int = int(t_v)
					if not seen.has(idx_i):
						seen[idx_i] = true
						out.append(idx_i)
	else:
		for t_v: Variant in (ref_player.get("properties", []) as Array):
			var idx_i: int = int(t_v)
			if direct_only and _cached_owners_map.has(idx_i) and int(_cached_owners_map.get(idx_i, ref_pid)) != ref_pid:
				continue
			if not seen.has(idx_i):
				seen[idx_i] = true
				out.append(idx_i)
	return out

func _get_tile_stripe_color(tile_idx: int) -> Color:
	if tile_idx >= 0 and tile_idx < _cached_tiles.size():
		var tile: Dictionary = _cached_tiles[tile_idx]
		var c_str: String = str(tile.get("color", ""))
		if c_str != "":
			return Color(c_str)
		var g_name: String = str(tile.get("group", ""))
		if g_name != "":
			return Color(_get_group_color_hex(g_name))
		if str(tile.get("type", "")) == "COMPANY":
			return Color("#4EA8DE")
	return Color(UIStyleTokens.DS_PRIMARY)

func _populate_trade_deeds_list(container: VBoxContainer, prop_indices: Array[int], selected_tiles: Array[int], is_offer_side: bool) -> void:
	if container == null:
		return
	for ch: Node in container.get_children():
		ch.queue_free()

	var is_mobile: bool = _is_mobile_auction_ui()
	if prop_indices.is_empty():
		var empty_lbl: Label = Label.new()
		empty_lbl.text = "Nenhuma escritura livre disponível."
		empty_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty_lbl.add_theme_font_size_override("font_size", _fs(11.5 if is_mobile else 12.5))
		empty_lbl.add_theme_color_override("font_color", Color(UIStyleTokens.DS_ON_SURFACE_VARIANT))
		container.add_child(empty_lbl)
		return

	var row_h: float = 48.0 if is_mobile else 44.0
	for tile_idx: int in prop_indices:
		var is_sel: bool = (tile_idx in selected_tiles)
		var tile: Dictionary = _cached_tiles[tile_idx]
		var is_mort: bool = bool(_cached_mortgaged_map.get(tile_idx, false))
		var val: int = TradeAndAuctionHelper.calculate_property_valuation(tile_idx, _cached_tiles, _cached_mortgaged_map)

		var btn: Button = Button.new()
		btn.text = ""
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0.0, row_h)
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

		var bg_hex: String = UIStyleTokens.DS_SURFACE_HIGH if is_sel else UIStyleTokens.DS_SURFACE_DIM
		var hover_hex: String = "#2A4032" if is_sel else UIStyleTokens.DS_SURFACE_LOW
		var border_hex: String = UIStyleTokens.DS_PRIMARY if is_sel else UIStyleTokens.DS_OUTLINE
		var border_w: int = 2 if is_sel else 1

		var sb_normal: StyleBoxFlat = _make_panel_style(bg_hex, border_hex, 6, border_w)
		var sb_hover: StyleBoxFlat = _make_panel_style(hover_hex, UIStyleTokens.DS_PRIMARY, 6, border_w)
		var sb_pressed: StyleBoxFlat = _make_panel_style(UIStyleTokens.DS_SURFACE_HIGH, UIStyleTokens.DS_PRIMARY, 6, 2)
		btn.add_theme_stylebox_override("normal", sb_normal)
		btn.add_theme_stylebox_override("hover", sb_hover)
		btn.add_theme_stylebox_override("pressed", sb_pressed)
		btn.add_theme_stylebox_override("focus", sb_hover)

		var inner_margin: MarginContainer = MarginContainer.new()
		inner_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		inner_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inner_margin.add_theme_constant_override("margin_left", 8)
		inner_margin.add_theme_constant_override("margin_right", 8)
		inner_margin.add_theme_constant_override("margin_top", 4)
		inner_margin.add_theme_constant_override("margin_bottom", 4)
		btn.add_child(inner_margin)

		var hb: HBoxContainer = HBoxContainer.new()
		hb.alignment = BoxContainer.ALIGNMENT_CENTER
		hb.add_theme_constant_override("separation", 7)
		hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inner_margin.add_child(hb)

		var stripe: ColorRect = ColorRect.new()
		stripe.custom_minimum_size = Vector2(6.0, 26.0)
		stripe.color = _get_tile_stripe_color(tile_idx)
		stripe.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hb.add_child(stripe)

		var name_lbl: Label = Label.new()
		var mort_suffix: String = " [Hip.]" if is_mort else ""
		name_lbl.text = "%s%s" % [str(tile.get("name", "Lote")), mort_suffix]
		name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_lbl.clip_text = true
		name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if is_sel and _bold_font != null:
			name_lbl.add_theme_font_override("font", _bold_font)
		name_lbl.add_theme_font_size_override("font_size", _fs(11.8 if is_mobile else 13.0))
		name_lbl.add_theme_color_override("font_color", Color(UIStyleTokens.DS_ON_SURFACE))
		hb.add_child(name_lbl)

		var val_lbl: Label = Label.new()
		val_lbl.text = _format_brl(val)
		val_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if _bold_font != null:
			val_lbl.add_theme_font_override("font", _bold_font)
		val_lbl.add_theme_font_size_override("font_size", _fs(11.5 if is_mobile else 12.5))
		val_lbl.add_theme_color_override("font_color", Color(UIStyleTokens.DS_PRIMARY))
		hb.add_child(val_lbl)

		var check_lbl: Label = Label.new()
		check_lbl.text = "✓" if is_sel else "○"
		check_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if _bold_font != null:
			check_lbl.add_theme_font_override("font", _bold_font)
		check_lbl.add_theme_font_size_override("font_size", _fs(13.0))
		check_lbl.add_theme_color_override("font_color", Color(UIStyleTokens.DS_PRIMARY if is_sel else UIStyleTokens.DS_OUTLINE_VARIANT))
		hb.add_child(check_lbl)

		var captured_idx: int = tile_idx
		var captured_offer: bool = is_offer_side
		btn.pressed.connect(func() -> void: _on_trade_deed_toggled(captured_offer, captured_idx))
		container.add_child(btn)

func _on_trade_deed_toggled(is_offer_side: bool, tile_idx: int) -> void:
	if is_offer_side:
		if tile_idx in _trade_selected_offer_tiles:
			_trade_selected_offer_tiles.erase(tile_idx)
		else:
			_trade_selected_offer_tiles.append(tile_idx)
	else:
		if tile_idx in _trade_selected_request_tiles:
			_trade_selected_request_tiles.erase(tile_idx)
		else:
			_trade_selected_request_tiles.append(tile_idx)
	_rebuild_trade_deed_columns()
	_refresh_trade_summary()

func _collect_filtered_trade_deeds(ref_player: Dictionary, direct_only: bool) -> Array[int]:
	var out: Array[int] = []
	if ref_player.is_empty():
		return out
	var raw_props: Array[int] = _collect_side_properties_for_player(ref_player, direct_only)
	for idx_int: int in raw_props:
		if idx_int >= 0 and idx_int < _cached_tiles.size() and _is_tile_tradable_in_cache(idx_int):
			out.append(idx_int)
	return out

func _rebuild_trade_deed_columns() -> void:
	var is_allied: bool = _is_selected_trade_target_allied()
	var active_p: Dictionary = _cached_players[_cached_current_idx] if (_cached_current_idx >= 0 and _cached_current_idx < _cached_players.size()) else {}
	var target_p: Dictionary = _find_cached_player_by_id(_get_selected_trade_target_id())
	var offer_props: Array[int] = _collect_filtered_trade_deeds(active_p, is_allied)
	var req_props: Array[int] = _collect_filtered_trade_deeds(target_p, is_allied)

	var filtered_offer: Array[int] = []
	for otid: int in _trade_selected_offer_tiles:
		if otid in offer_props and not (otid in filtered_offer):
			filtered_offer.append(otid)
	_trade_selected_offer_tiles = filtered_offer

	var filtered_req: Array[int] = []
	for rtid: int in _trade_selected_request_tiles:
		if rtid in req_props and not (rtid in filtered_req):
			filtered_req.append(rtid)
	_trade_selected_request_tiles = filtered_req

	_populate_trade_deeds_list(_trade_offer_lots_box, offer_props, _trade_selected_offer_tiles, true)
	_populate_trade_deeds_list(_trade_request_lots_box, req_props, _trade_selected_request_tiles, false)
	if _trade_offer_lots_box != null and _trade_offer_lots_box.get_parent() is ScrollContainer:
		UIStyleTokens.configure_touch_scroll(_trade_offer_lots_box.get_parent() as ScrollContainer)
	if _trade_request_lots_box != null and _trade_request_lots_box.get_parent() is ScrollContainer:
		UIStyleTokens.configure_touch_scroll(_trade_request_lots_box.get_parent() as ScrollContainer)

func _refresh_trade_dropdowns(pre_request_tile: int = -1, pre_offer_tile: int = -1) -> void:
	var is_allied: bool = _is_selected_trade_target_allied()
	if pre_offer_tile >= 0 and not (pre_offer_tile in _trade_selected_offer_tiles):
		_trade_selected_offer_tiles.append(pre_offer_tile)
	if pre_request_tile >= 0 and not (pre_request_tile in _trade_selected_request_tiles):
		_trade_selected_request_tiles.append(pre_request_tile)

	if is_allied:
		_trade_offer_cash = 0
		_trade_request_cash = 0
		_trade_cash_value = 0
		_trade_waiver_enabled = false
		if _trade_waiver_btn != null:
			_trade_waiver_btn.set_pressed_no_signal(false)
			_sync_trade_waiver_btn_visual()
	else:
		_trade_offer_cash = clampi(_trade_offer_cash, 0, _get_trade_side_max_cash(true))
		_trade_request_cash = clampi(_trade_request_cash, 0, _get_trade_side_max_cash(false))
		_trade_cash_value = _trade_offer_cash - _trade_request_cash

	_sync_trade_cash_inputs(true)
	_rebuild_trade_deed_columns()
	_refresh_trade_summary()

func _compute_balance_needle_ratio(val_offer: int, val_request: int, is_allied: bool) -> float:
	if is_allied or (val_offer == 0 and val_request == 0):
		return 0.50
	var max_val: float = maxf(float(maxi(val_offer, val_request)), 1.0)
	var signed_diff: float = clampf(float(val_offer - val_request) / max_val, -1.0, 1.0)
	var abs_diff: float = absf(signed_diff)
	var dir: float = 1.0 if signed_diff >= 0.0 else -1.0
	var offset: float = 0.0
	if abs_diff <= 0.20:
		offset = (abs_diff / 0.20) * 0.12
	elif abs_diff <= 0.50:
		offset = 0.12 + ((abs_diff - 0.20) / 0.30) * 0.16
	else:
		offset = 0.28 + ((abs_diff - 0.50) / 0.50) * 0.17
	return clampf(0.50 + dir * offset, 0.05, 0.95)

func _update_trade_confirm_btn_theme(enabled: bool) -> void:
	if _trade_confirm_btn == null:
		return
	var is_mobile: bool = _is_mobile_auction_ui()
	_trade_confirm_btn.disabled = not enabled
	if enabled:
		_apply_button_theme(
			_trade_confirm_btn,
			UIStyleTokens.DS_PRIMARY,
			UIStyleTokens.DS_PRIMARY_HOVER,
			"#B38610",
			UIStyleTokens.DS_PRIMARY,
			Color(UIStyleTokens.DS_ON_PRIMARY),
			true,
			48.0,
			_fs(13.5 if is_mobile else 14.5),
			12.0,
			true
		)
	else:
		_apply_button_theme(
			_trade_confirm_btn,
			UIStyleTokens.DS_SURFACE_CONTAINER,
			UIStyleTokens.DS_SURFACE_CONTAINER,
			UIStyleTokens.DS_SURFACE_CONTAINER,
			UIStyleTokens.DS_OUTLINE,
			Color(UIStyleTokens.DS_ON_SURFACE_VARIANT),
			true,
			48.0,
			_fs(13.5 if is_mobile else 14.5),
			12.0,
			true
		)

func _refresh_trade_summary() -> void:
	if _trade_summary_label == null:
		return
	var is_mobile: bool = _is_mobile_auction_ui()
	var is_allied: bool = _is_selected_trade_target_allied()
	var has_target: bool = (_get_selected_trade_target_id() >= 0)

	if _trade_ally_header_pill != null:
		_trade_ally_header_pill.visible = is_allied
	if _trade_offer_cash_box != null:
		_trade_offer_cash_box.visible = not is_allied
	if _trade_request_cash_box != null:
		_trade_request_cash_box.visible = not is_allied
	if _trade_ally_wallet_panel != null:
		_trade_ally_wallet_panel.visible = is_allied
	if _trade_waiver_btn != null:
		_trade_waiver_btn.visible = not is_allied

	var max_offer_cash: int = _get_trade_side_max_cash(true)
	var max_req_cash: int = _get_trade_side_max_cash(false)
	if not is_allied:
		_trade_offer_cash = clampi(_trade_offer_cash, 0, max_offer_cash)
		_trade_request_cash = clampi(_trade_request_cash, 0, max_req_cash)
		_trade_cash_value = _trade_offer_cash - _trade_request_cash
	else:
		_trade_offer_cash = 0
		_trade_request_cash = 0
		_trade_cash_value = 0

	if _trade_offer_cash_label != null:
		_trade_offer_cash_label.text = "Máx %s" % _format_brl(max_offer_cash)
	if _trade_request_cash_label != null:
		_trade_request_cash_label.text = "Máx %s" % _format_brl(max_req_cash)
	_sync_trade_cash_inputs(false)

	for b_idx_o: int in range(_trade_offer_step_btns.size()):
		var b_off: Button = _trade_offer_step_btns[b_idx_o]
		if b_idx_o == 0 or b_idx_o == _trade_offer_step_btns.size() - 1:
			b_off.disabled = is_allied or (not has_target) or (_trade_offer_cash <= 0)
		else:
			b_off.disabled = is_allied or (not has_target) or (_trade_offer_cash >= max_offer_cash)
	for b_idx_r: int in range(_trade_request_step_btns.size()):
		var b_req: Button = _trade_request_step_btns[b_idx_r]
		if b_idx_r == 0 or b_idx_r == _trade_request_step_btns.size() - 1:
			b_req.disabled = is_allied or (not has_target) or (_trade_request_cash <= 0)
		else:
			b_req.disabled = is_allied or (not has_target) or (_trade_request_cash >= max_req_cash)

	var sender_pid: int = int(_cached_players[_cached_current_idx].get("id", -1)) if (_cached_current_idx >= 0 and _cached_current_idx < _cached_players.size()) else -1
	var target_pid: int = _get_selected_trade_target_id()
	var max_offer_passes: int = _get_player_passes_count(sender_pid)
	var max_req_passes: int = _get_player_passes_count(target_pid)
	if not _cached_is_dynamic_mode:
		_trade_offer_passes = 0
		_trade_request_passes = 0
	else:
		_trade_offer_passes = clampi(_trade_offer_passes, 0, max_offer_passes)
		_trade_request_passes = clampi(_trade_request_passes, 0, max_req_passes)

	if _trade_offer_passes_box != null:
		_trade_offer_passes_box.visible = _cached_is_dynamic_mode
	if _trade_request_passes_box != null:
		_trade_request_passes_box.visible = _cached_is_dynamic_mode
	if _trade_offer_passes_label != null:
		_trade_offer_passes_label.text = "🎫 %d / máx %d" % [_trade_offer_passes, max_offer_passes]
	if _trade_request_passes_label != null:
		_trade_request_passes_label.text = "🎫 %d / máx %d" % [_trade_request_passes, max_req_passes]
	if _trade_offer_passes_minus_btn != null:
		_trade_offer_passes_minus_btn.disabled = (not _cached_is_dynamic_mode) or (not has_target) or (_trade_offer_passes <= 0)
	if _trade_offer_passes_plus_btn != null:
		_trade_offer_passes_plus_btn.disabled = (not _cached_is_dynamic_mode) or (not has_target) or (_trade_offer_passes >= max_offer_passes)
	if _trade_request_passes_minus_btn != null:
		_trade_request_passes_minus_btn.disabled = (not _cached_is_dynamic_mode) or (not has_target) or (_trade_request_passes <= 0)
	if _trade_request_passes_plus_btn != null:
		_trade_request_passes_plus_btn.disabled = (not _cached_is_dynamic_mode) or (not has_target) or (_trade_request_passes >= max_req_passes)

	if _trade_offer_title_label != null:
		var off_items_count: int = _trade_selected_offer_tiles.size() + _trade_offer_passes
		_trade_offer_title_label.text = ("Seu Oferecimento (%d)" % off_items_count) if off_items_count > 0 else "Seu Oferecimento"
	if _trade_request_title_label != null:
		var req_items_count: int = _trade_selected_request_tiles.size() + _trade_request_passes
		_trade_request_title_label.text = ("Sua Solicitação (%d)" % req_items_count) if req_items_count > 0 else "Sua Solicitação"

	if _trade_balance_equalize_btn != null:
		_trade_balance_equalize_btn.visible = not is_allied
		_trade_balance_equalize_btn.disabled = (not has_target) or (_trade_selected_offer_tiles.is_empty() and _trade_selected_request_tiles.is_empty() and _trade_offer_passes == 0 and _trade_request_passes == 0)

	var valuations: Dictionary = TradeAndAuctionHelper.calculate_multi_trade_side_valuations(
		_trade_selected_offer_tiles,
		_trade_selected_request_tiles,
		_trade_cash_value,
		_cached_tiles,
		_cached_mortgaged_map,
		_trade_offer_passes,
		_trade_request_passes
	)
	var val_offer: int = int(valuations.get("val_offer", 0))
	var val_request: int = int(valuations.get("val_request", 0))

	if _trade_offer_total_label != null:
		_trade_offer_total_label.text = _format_brl(val_offer) if is_mobile else ("Total: %s" % _format_brl(val_offer))
	if _trade_request_total_label != null:
		_trade_request_total_label.text = _format_brl(val_request) if is_mobile else ("Total: %s" % _format_brl(val_request))
	if _trade_balance_summary_label != null:
		_trade_balance_summary_label.text = "%s vs %s" % [_format_brl(val_offer), _format_brl(val_request)]

	var parity: Dictionary = TradeAndAuctionHelper.evaluate_trade_parity(val_offer, val_request, is_allied)
	var tier: String = str(parity.get("tier", "red"))
	var badge_color: Color = parity.get("color", Color(UIStyleTokens.BALANCE_BLOCKED)) as Color
	var badge_label: String = str(parity.get("label", "Proposta Inaceitável"))
	var diff_pct: int = roundi(float(parity.get("disparity_ratio", 0.0)) * 100.0)

	var nothing_selected: bool = (_trade_selected_offer_tiles.is_empty() and _trade_selected_request_tiles.is_empty() and _trade_cash_value == 0 and _trade_offer_passes == 0 and _trade_request_passes == 0)
	if nothing_selected and not is_allied:
		badge_color = Color(UIStyleTokens.DS_OUTLINE_VARIANT)
		badge_label = "Aguardando Itens"

	if _trade_balance_pill_style != null:
		_trade_balance_pill_style.bg_color = badge_color
		_trade_balance_pill_style.border_color = badge_color
	if _trade_balance_pill_label != null:
		_trade_balance_pill_label.text = badge_label
		var use_dark_text: bool = (tier == "team" or tier == "yellow") and not (nothing_selected and not is_allied)
		_trade_balance_pill_label.add_theme_color_override("font_color", Color(UIStyleTokens.DS_ON_PRIMARY) if use_dark_text else Color.WHITE)

	if _trade_balance_center_zone_style != null:
		var center_c: Color = Color(UIStyleTokens.DS_PRIMARY if is_allied else UIStyleTokens.BALANCE_FAIR)
		_trade_balance_center_zone_style.bg_color = Color(center_c.r, center_c.g, center_c.b, 0.92)

	if _trade_balance_needle != null:
		var n_ratio: float = _compute_balance_needle_ratio(val_offer, val_request, is_allied)
		_trade_balance_needle.anchor_left = n_ratio
		_trade_balance_needle.anchor_right = n_ratio
		_trade_balance_needle.offset_left = -5.0
		_trade_balance_needle.offset_right = 5.0

	if _trade_balance_diff_label != null:
		_trade_balance_diff_label.text = "Caixa Compartilhado" if is_allied else ("Diferença: %d%%" % diff_pct)

	var check: Dictionary = TradeAndAuctionHelper.evaluate_multi_trade_counterpart(
		_trade_selected_offer_tiles,
		_trade_selected_request_tiles,
		_trade_cash_value,
		is_allied,
		_trade_offer_passes,
		_trade_request_passes
	)
	var counterpart_ok: bool = bool(check.get("valid", false))
	var parity_ok: bool = bool(parity.get("is_acceptable", false))
	var can_submit: bool = has_target and counterpart_ok and parity_ok
	_update_trade_confirm_btn_theme(can_submit)

	if not has_target:
		_trade_summary_label.text = "Nenhum participante elegível para negociar."
		_trade_summary_label.add_theme_color_override("font_color", Color("#FF9999"))
	elif not counterpart_ok:
		_trade_summary_label.text = str(check.get("reason", "Selecione ao menos uma escritura."))
		_trade_summary_label.add_theme_color_override("font_color", Color(UIStyleTokens.DS_ON_SURFACE_VARIANT if nothing_selected else "#FF9999"))
	elif not parity_ok:
		_trade_summary_label.text = "Disparidade acima de 50% bloqueada pela Balança Campeira — clique em Equilibrar ou ajuste os lotes/Pilas."
		_trade_summary_label.add_theme_color_override("font_color", Color("#FF9999"))
	elif is_allied:
		_trade_summary_label.text = "Parceria de Galpão pronta: repasse ou troca direta entre aliados da mesma equipe."
		_trade_summary_label.add_theme_color_override("font_color", Color(UIStyleTokens.DS_PRIMARY))
	else:
		var waiver_note: String = " + Parceria Campeira (3 rod. sem aluguel)." if _trade_waiver_enabled else ""
		_trade_summary_label.text = "Proposta pronta para envio ao estanceiro destinatário.%s" % waiver_note
		_trade_summary_label.add_theme_color_override("font_color", Color("#B7F0CC"))

func _emit_trade() -> void:
	var target_id: int = _get_selected_trade_target_id()
	if target_id < 0:
		return
	var is_allied: bool = _is_selected_trade_target_allied()
	var effective_cash: int = 0 if is_allied else _trade_cash_value
	var offer_copy: Array[int] = _trade_selected_offer_tiles.duplicate()
	var req_copy: Array[int] = _trade_selected_request_tiles.duplicate()
	var off_passes_copy: int = _trade_offer_passes if _cached_is_dynamic_mode else 0
	var req_passes_copy: int = _trade_request_passes if _cached_is_dynamic_mode else 0
	var check: Dictionary = TradeAndAuctionHelper.evaluate_multi_trade_counterpart(
		offer_copy,
		req_copy,
		effective_cash,
		is_allied,
		off_passes_copy,
		req_passes_copy
	)
	if not bool(check.get("valid", false)):
		return
	var valuations: Dictionary = TradeAndAuctionHelper.calculate_multi_trade_side_valuations(
		offer_copy,
		req_copy,
		effective_cash,
		_cached_tiles,
		_cached_mortgaged_map,
		off_passes_copy,
		req_passes_copy
	)
	var parity: Dictionary = TradeAndAuctionHelper.evaluate_trade_parity(
		int(valuations.get("val_offer", 0)),
		int(valuations.get("val_request", 0)),
		is_allied
	)
	if not bool(parity.get("is_acceptable", false)):
		return
	var waiver_rounds: int = 0 if is_allied else (3 if _trade_waiver_enabled else 0)
	hide_trade_modal()
	trade_multi_executed.emit(target_id, offer_copy, req_copy, effective_cash, waiver_rounds, off_passes_copy, req_passes_copy)

# 2B. Modal de Confirmação Obrigatória de Proposta de Troca (Local ou Remoto P2P)
func _resolve_parity_badge_color(parity_dict: Dictionary) -> Color:
	var raw_c: Variant = parity_dict.get("color", null)
	if raw_c is Color:
		return raw_c as Color
	var tier: String = str(parity_dict.get("tier", ""))
	if tier == "team":
		return Color(UIStyleTokens.DS_PRIMARY)
	if tier == "green":
		return Color(UIStyleTokens.BALANCE_FAIR)
	if tier == "yellow":
		return Color(UIStyleTokens.BALANCE_WARN)
	if tier == "red":
		return Color(UIStyleTokens.BALANCE_BLOCKED)
	return Color(UIStyleTokens.BALANCE_FAIR)

func _build_trade_confirm_modal() -> void:
	var is_mobile: bool = _is_mobile_auction_ui()
	_trade_confirm_overlay = _create_modal_backdrop(Callable())

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_trade_confirm_overlay.add_child(center)

	_trade_confirm_card = PanelContainer.new()
	_trade_confirm_card.custom_minimum_size = Vector2(500.0 if is_mobile else 540.0, 0.0)
	var card_style: StyleBoxFlat = _make_panel_style(UIStyleTokens.DS_SURFACE_LOW, UIStyleTokens.DS_PRIMARY, 12, 2)
	card_style.shadow_size = 22
	card_style.shadow_color = Color(0.0, 0.0, 0.0, 0.68)
	_trade_confirm_card.add_theme_stylebox_override("panel", card_style)
	center.add_child(_trade_confirm_card)

	var margin: MarginContainer = MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 18 if is_mobile else 24)
	margin.add_theme_constant_override("margin_right", 18 if is_mobile else 24)
	margin.add_theme_constant_override("margin_top", 18 if is_mobile else 20)
	margin.add_theme_constant_override("margin_bottom", 18 if is_mobile else 20)
	_trade_confirm_card.add_child(margin)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	margin.add_child(vb)

	_trade_confirm_title_label = Label.new()
	_trade_confirm_title_label.text = "PROPOSTA DE NEGOCIAÇÃO"
	_trade_confirm_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_trade_confirm_title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if _bold_font != null:
		_trade_confirm_title_label.add_theme_font_override("font", _bold_font)
	_trade_confirm_title_label.add_theme_font_size_override("font_size", _fs(17.5 if is_mobile else 18.5))
	_trade_confirm_title_label.add_theme_color_override("font_color", Color(UIStyleTokens.DS_PRIMARY))
	vb.add_child(_trade_confirm_title_label)

	# Selo da Balança Campeira na confirmação ao destinatário
	_trade_confirm_parity_row = HBoxContainer.new()
	_trade_confirm_parity_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_trade_confirm_parity_row.add_theme_constant_override("separation", 8)
	_trade_confirm_parity_row.visible = false
	vb.add_child(_trade_confirm_parity_row)

	var bal_prefix: Label = Label.new()
	bal_prefix.text = "⚖ Balança Campeira:"
	if _bold_font != null:
		bal_prefix.add_theme_font_override("font", _bold_font)
	bal_prefix.add_theme_font_size_override("font_size", _fs(12.5))
	bal_prefix.add_theme_color_override("font_color", Color(UIStyleTokens.DS_ON_SURFACE_VARIANT))
	_trade_confirm_parity_row.add_child(bal_prefix)

	_trade_confirm_parity_pill = PanelContainer.new()
	_trade_confirm_parity_style = _make_panel_style(UIStyleTokens.BALANCE_FAIR, UIStyleTokens.BALANCE_FAIR, 6, 1)
	_trade_confirm_parity_style.content_margin_left = 10.0
	_trade_confirm_parity_style.content_margin_right = 10.0
	_trade_confirm_parity_style.content_margin_top = 3.0
	_trade_confirm_parity_style.content_margin_bottom = 3.0
	_trade_confirm_parity_pill.add_theme_stylebox_override("panel", _trade_confirm_parity_style)
	_trade_confirm_parity_label = Label.new()
	_trade_confirm_parity_label.text = "Acordo Justo"
	if _bold_font != null:
		_trade_confirm_parity_label.add_theme_font_override("font", _bold_font)
	_trade_confirm_parity_label.add_theme_font_size_override("font_size", _fs(12.5))
	_trade_confirm_parity_label.add_theme_color_override("font_color", Color.WHITE)
	_trade_confirm_parity_pill.add_child(_trade_confirm_parity_label)
	_trade_confirm_parity_row.add_child(_trade_confirm_parity_pill)

	var g_box: PanelContainer = PanelContainer.new()
	var g_sb: StyleBoxFlat = _make_panel_style(UIStyleTokens.DS_SURFACE_HIGH, UIStyleTokens.BALANCE_FAIR, 8, 1)
	g_sb.content_margin_left = 14.0
	g_sb.content_margin_right = 14.0
	g_sb.content_margin_top = 10.0
	g_sb.content_margin_bottom = 10.0
	g_box.add_theme_stylebox_override("panel", g_sb)
	vb.add_child(g_box)
	_trade_confirm_gives_label = Label.new()
	_trade_confirm_gives_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_trade_confirm_gives_label.add_theme_font_size_override("font_size", _fs(14.0))
	_trade_confirm_gives_label.add_theme_color_override("font_color", Color(UIStyleTokens.DS_ON_SURFACE))
	g_box.add_child(_trade_confirm_gives_label)

	var r_box: PanelContainer = PanelContainer.new()
	var r_sb: StyleBoxFlat = _make_panel_style(UIStyleTokens.DS_SURFACE_CONTAINER, UIStyleTokens.DS_OUTLINE, 8, 1)
	r_sb.content_margin_left = 14.0
	r_sb.content_margin_right = 14.0
	r_sb.content_margin_top = 10.0
	r_sb.content_margin_bottom = 10.0
	r_box.add_theme_stylebox_override("panel", r_sb)
	vb.add_child(r_box)
	_trade_confirm_receives_label = Label.new()
	_trade_confirm_receives_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_trade_confirm_receives_label.add_theme_font_size_override("font_size", _fs(14.0))
	_trade_confirm_receives_label.add_theme_color_override("font_color", Color("#FFD6DE"))
	r_box.add_child(_trade_confirm_receives_label)

	_trade_confirm_pact_label = Label.new()
	_trade_confirm_pact_label.visible = false
	_trade_confirm_pact_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_trade_confirm_pact_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_trade_confirm_pact_label.add_theme_font_size_override("font_size", _fs(13.0))
	_trade_confirm_pact_label.add_theme_color_override("font_color", Color("#8DF2B5"))
	vb.add_child(_trade_confirm_pact_label)

	var btn_row: HBoxContainer = HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 10)
	vb.add_child(btn_row)

	var btn_h: float = 48.0
	var btn_reject: Button = Button.new()
	btn_reject.text = "Recusar Proposta"
	btn_reject.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_reject.custom_minimum_size = Vector2(0.0, btn_h)
	_apply_button_theme(
		btn_reject,
		UIStyleTokens.DS_SECONDARY,
		"#A3241B",
		"#69140E",
		UIStyleTokens.DS_SECONDARY,
		Color(UIStyleTokens.DS_ON_SURFACE),
		true,
		btn_h,
		_fs(14.0),
		10.0,
		true
	)
	btn_reject.pressed.connect(func() -> void:
		var oid: int = _trade_confirm_offer_id
		hide_trade_confirm_modal()
		trade_offer_responded.emit(oid, false)
	)
	btn_row.add_child(btn_reject)

	var btn_accept: Button = Button.new()
	btn_accept.text = "Aceitar Troca"
	btn_accept.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_accept.custom_minimum_size = Vector2(0.0, btn_h)
	_apply_button_theme(
		btn_accept,
		UIStyleTokens.DS_PRIMARY,
		UIStyleTokens.DS_PRIMARY_HOVER,
		"#B38610",
		UIStyleTokens.DS_PRIMARY,
		Color(UIStyleTokens.DS_ON_PRIMARY),
		true,
		btn_h,
		_fs(14.0),
		10.0,
		true
	)
	btn_accept.pressed.connect(func() -> void:
		var oid: int = _trade_confirm_offer_id
		hide_trade_confirm_modal()
		trade_offer_responded.emit(oid, true)
	)
	btn_row.add_child(btn_accept)

func show_trade_confirm_modal(offer_data: Dictionary) -> void:
	if _trade_confirm_overlay == null:
		return
	if _trade_confirm_card != null:
		var vp_w: float = maxf(340.0, _get_effective_viewport_size().x)
		_trade_confirm_card.custom_minimum_size = Vector2(minf(500.0 if _is_mobile_auction_ui() else 540.0, vp_w - 28.0), 0.0)
	_trade_confirm_offer_id = int(offer_data.get("offer_id", -1))
	var s_name: String = str(offer_data.get("sender_name", "Estanceiro"))
	var t_name: String = str(offer_data.get("target_name", "Você"))
	_trade_confirm_title_label.text = "%s propôs uma troca para %s" % [s_name, t_name]
	_trade_confirm_gives_label.text = "Você recebe de %s:\n%s" % [s_name, str(offer_data.get("gives_text", "-"))]
	_trade_confirm_receives_label.text = "Você entrega em contrapartida:\n%s" % str(offer_data.get("receives_text", "-"))

	var raw_parity: Variant = offer_data.get("parity", {})
	if _trade_confirm_parity_row != null:
		if raw_parity is Dictionary and not (raw_parity as Dictionary).is_empty():
			var parity_d: Dictionary = raw_parity as Dictionary
			var p_label: String = str(parity_d.get("label", "")).strip_edges()
			var p_tier: String = str(parity_d.get("tier", ""))
			if p_label != "":
				var p_col: Color = _resolve_parity_badge_color(parity_d)
				if _trade_confirm_parity_style != null:
					_trade_confirm_parity_style.bg_color = p_col
					_trade_confirm_parity_style.border_color = p_col
				if _trade_confirm_parity_label != null:
					_trade_confirm_parity_label.text = p_label
					var dark_fg: bool = (p_tier == "team" or p_tier == "yellow")
					_trade_confirm_parity_label.add_theme_color_override("font_color", Color(UIStyleTokens.DS_ON_PRIMARY) if dark_fg else Color.WHITE)
				_trade_confirm_parity_row.visible = true
			else:
				_trade_confirm_parity_row.visible = false
		else:
			_trade_confirm_parity_row.visible = false

	var waiver_r: int = int(offer_data.get("rent_waiver_rounds", 0))
	if _trade_confirm_pact_label != null:
		if waiver_r > 0:
			_trade_confirm_pact_label.text = "Cláusula de Parceria: isenção mútua de aluguel por %d rodada(s)!" % waiver_r
			_trade_confirm_pact_label.visible = true
		else:
			_trade_confirm_pact_label.visible = false
	_trade_confirm_overlay.move_to_front()
	_trade_confirm_overlay.visible = true

func hide_trade_confirm_modal() -> void:
	if _trade_confirm_overlay != null:
		_trade_confirm_overlay.visible = false
	_trade_confirm_offer_id = -1

# 2C. Modal Dedicado de Leilão Dinâmico (5.0s + Lances Rápidos)
func _is_mobile_auction_ui() -> bool:
	return PlatformProfileAdapter.resolve_is_mobile(get_tree()) or _is_touch_mode

func _layout_auction_modal() -> void:
	if _auction_card == null:
		return
	var is_mobile: bool = _is_mobile_auction_ui()
	var vp_size: Vector2 = _get_effective_viewport_size()
	if _auction_shell_margin != null:
		var side_pad: int = 12 if is_mobile else 24
		var top_pad: int = 16 if is_mobile else 24
		var bottom_pad: int = 14 if is_mobile else 24
		_auction_shell_margin.add_theme_constant_override("margin_left", side_pad)
		_auction_shell_margin.add_theme_constant_override("margin_right", side_pad)
		_auction_shell_margin.add_theme_constant_override("margin_top", top_pad)
		_auction_shell_margin.add_theme_constant_override("margin_bottom", bottom_pad)
	if _auction_actions_grid != null:
		_auction_actions_grid.columns = 2 if is_mobile else 4
	if is_mobile:
		_auction_card.size_flags_vertical = Control.SIZE_SHRINK_END
		var mob_w: float = clampf(vp_size.x - 24.0, 296.0, 516.0)
		_auction_card.custom_minimum_size = Vector2(mob_w, 0.0)
	else:
		_auction_card.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var desk_w: float = clampf(vp_size.x * 0.42, 580.0, 680.0)
		_auction_card.custom_minimum_size = Vector2(minf(desk_w, maxf(320.0, vp_size.x - 48.0)), 0.0)

func _build_auction_modal() -> void:
	var is_mobile: bool = _is_mobile_auction_ui()
	_auction_overlay = _create_modal_backdrop(Callable())
	_auction_overlay.resized.connect(_layout_auction_modal)

	_auction_shell_margin = MarginContainer.new()
	_auction_shell_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_auction_shell_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_auction_overlay.add_child(_auction_shell_margin)

	var h_center: HBoxContainer = HBoxContainer.new()
	h_center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h_center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	h_center.alignment = BoxContainer.ALIGNMENT_CENTER
	h_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_auction_shell_margin.add_child(h_center)

	_auction_card = PanelContainer.new()
	_auction_card.size_flags_vertical = Control.SIZE_SHRINK_END if is_mobile else Control.SIZE_SHRINK_CENTER
	_auction_card.custom_minimum_size = Vector2(508.0 if is_mobile else 640.0, 0.0)
	var card_style: StyleBoxFlat = _make_panel_style("#111D17", "#F5D06F", 18, 2)
	card_style.shadow_size = 28
	card_style.shadow_color = Color(0.0, 0.0, 0.0, 0.72)
	_auction_card.add_theme_stylebox_override("panel", card_style)
	h_center.add_child(_auction_card)

	var main_vb: VBoxContainer = VBoxContainer.new()
	main_vb.add_theme_constant_override("separation", 0)
	_auction_card.add_child(main_vb)

	_auction_banner = PanelContainer.new()
	var ab_sb: StyleBoxFlat = StyleBoxFlat.new()
	ab_sb.bg_color = Color("#2D5248")
	ab_sb.corner_radius_top_left = 16
	ab_sb.corner_radius_top_right = 16
	_auction_banner.add_theme_stylebox_override("panel", ab_sb)
	main_vb.add_child(_auction_banner)
	if not is_mobile:
		_enable_modal_drag(_auction_card, _auction_banner, _auction_overlay)

	var bm: MarginContainer = MarginContainer.new()
	bm.add_theme_constant_override("margin_left", 16 if is_mobile else 22)
	bm.add_theme_constant_override("margin_right", 16 if is_mobile else 22)
	bm.add_theme_constant_override("margin_top", 12 if is_mobile else 14)
	bm.add_theme_constant_override("margin_bottom", 12 if is_mobile else 14)
	_auction_banner.add_child(bm)

	var banner_hb: HBoxContainer = HBoxContainer.new()
	banner_hb.add_theme_constant_override("separation", 10)
	banner_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	bm.add_child(banner_hb)

	var b_vb: VBoxContainer = VBoxContainer.new()
	b_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_vb.add_theme_constant_override("separation", 2)
	banner_hb.add_child(b_vb)

	var hdr_tag: Label = Label.new()
	hdr_tag.text = "LEILÃO DINÂMICO DO PAMPA"
	hdr_tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	if _bold_font != null:
		hdr_tag.add_theme_font_override("font", _bold_font)
	hdr_tag.add_theme_font_size_override("font_size", _fs(11.0))
	hdr_tag.add_theme_color_override("font_color", Color("#FFF3C4"))
	b_vb.add_child(hdr_tag)

	_auction_title_label = Label.new()
	_auction_title_label.text = "Terreno"
	_auction_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_auction_title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if _bold_font != null:
		_auction_title_label.add_theme_font_override("font", _bold_font)
	_auction_title_label.add_theme_font_size_override("font_size", _fs(19.0 if is_mobile else 20.5))
	_auction_title_label.add_theme_color_override("font_color", Color.WHITE)
	b_vb.add_child(_auction_title_label)

	_auction_clock_panel = PanelContainer.new()
	_auction_clock_panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_auction_clock_style = _make_panel_style("#10221A", "#F5D06F", 10, 2)
	_auction_clock_style.content_margin_left = 12.0
	_auction_clock_style.content_margin_right = 12.0
	_auction_clock_style.content_margin_top = 6.0
	_auction_clock_style.content_margin_bottom = 6.0
	_auction_clock_panel.add_theme_stylebox_override("panel", _auction_clock_style)
	banner_hb.add_child(_auction_clock_panel)

	_auction_clock_label = Label.new()
	_auction_clock_label.text = "⏱ %s" % TradeAndAuctionHelper.format_auction_clock(5.0)
	_auction_clock_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if _bold_font != null:
		_auction_clock_label.add_theme_font_override("font", _bold_font)
	_auction_clock_label.add_theme_font_size_override("font_size", _fs(16.5 if is_mobile else 17.5))
	_auction_clock_label.add_theme_color_override("font_color", Color("#FFF3C4"))
	_auction_clock_panel.add_child(_auction_clock_label)

	var body_m: MarginContainer = MarginContainer.new()
	body_m.add_theme_constant_override("margin_left", 16 if is_mobile else 22)
	body_m.add_theme_constant_override("margin_right", 16 if is_mobile else 22)
	body_m.add_theme_constant_override("margin_top", 14)
	body_m.add_theme_constant_override("margin_bottom", 16 if is_mobile else 18)
	main_vb.add_child(body_m)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	body_m.add_child(vb)

	_auction_clock_bar = ProgressBar.new()
	_auction_clock_bar.min_value = 0.0
	_auction_clock_bar.max_value = 5.0
	_auction_clock_bar.value = 5.0
	_auction_clock_bar.show_percentage = false
	_auction_clock_bar.custom_minimum_size = Vector2(0.0, 8.0)
	var bar_bg: StyleBoxFlat = StyleBoxFlat.new()
	bar_bg.bg_color = Color("#0A120E")
	bar_bg.set_corner_radius_all(4)
	_auction_clock_bar_fill = StyleBoxFlat.new()
	_auction_clock_bar_fill.bg_color = Color("#52B788")
	_auction_clock_bar_fill.set_corner_radius_all(4)
	_auction_clock_bar.add_theme_stylebox_override("background", bar_bg)
	_auction_clock_bar.add_theme_stylebox_override("fill", _auction_clock_bar_fill)
	vb.add_child(_auction_clock_bar)

	_auction_meta_label = Label.new()
	_auction_meta_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_auction_meta_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_auction_meta_label.add_theme_font_size_override("font_size", _fs(13.0))
	_auction_meta_label.add_theme_color_override("font_color", Color("#BDD3C6"))
	vb.add_child(_auction_meta_label)

	var bid_card: PanelContainer = PanelContainer.new()
	var bid_sb: StyleBoxFlat = _make_panel_style("#0B1410", "#355043", 10, 1)
	bid_sb.content_margin_left = 14.0
	bid_sb.content_margin_right = 14.0
	bid_sb.content_margin_top = 10.0
	bid_sb.content_margin_bottom = 10.0
	bid_card.add_theme_stylebox_override("panel", bid_sb)
	vb.add_child(bid_card)

	_auction_bid_label = Label.new()
	_auction_bid_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_auction_bid_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if _bold_font != null:
		_auction_bid_label.add_theme_font_override("font", _bold_font)
	_auction_bid_label.add_theme_font_size_override("font_size", _fs(15.0 if is_mobile else 15.5))
	_auction_bid_label.add_theme_color_override("font_color", Color("#F8D568"))
	bid_card.add_child(_auction_bid_label)

	_auction_turn_label = Label.new()
	_auction_turn_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_auction_turn_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if _bold_font != null:
		_auction_turn_label.add_theme_font_override("font", _bold_font)
	_auction_turn_label.add_theme_font_size_override("font_size", _fs(13.5))
	_auction_turn_label.add_theme_color_override("font_color", Color("#90E0EF"))
	vb.add_child(_auction_turn_label)

	_auction_actions_grid = GridContainer.new()
	_auction_actions_grid.columns = 2 if is_mobile else 4
	_auction_actions_grid.add_theme_constant_override("h_separation", 8)
	_auction_actions_grid.add_theme_constant_override("v_separation", 8)
	vb.add_child(_auction_actions_grid)

	var btn_h: float = maxf(TradeAndAuctionHelper.AUCTION_MIN_TOUCH_HEIGHT, _bh(46.0)) if is_mobile else 46.0
	var bid_fs: int = _fs(13.0 if is_mobile else 12.5)
	var increments: Array[int] = TradeAndAuctionHelper.AUCTION_QUICK_INCREMENTS
	var inc_20: int = increments[0] if increments.size() > 0 else 20
	var inc_50: int = increments[1] if increments.size() > 1 else 50
	var inc_100: int = increments[2] if increments.size() > 2 else 100

	_auction_btn_20 = Button.new()
	_auction_btn_20.text = "+P$ %d" % inc_20
	_auction_btn_20.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_apply_button_theme(_auction_btn_20, "#227557", "#2C946E", "#185740", "#A8FF78", Color.WHITE, true, btn_h, bid_fs, 8.0, true)
	_auction_btn_20.custom_minimum_size = Vector2(0.0, btn_h)
	if not is_mobile:
		_auction_btn_20.tooltip_text = "Dar lance rápido +P$ %d [1]" % inc_20
	_auction_btn_20.pressed.connect(func() -> void:
		if _auction_quick_vals.size() > 0:
			auction_bid_submitted.emit(_auction_quick_vals[0])
	)
	_auction_actions_grid.add_child(_auction_btn_20)

	_auction_btn_50 = Button.new()
	_auction_btn_50.text = "+P$ %d" % inc_50
	_auction_btn_50.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_apply_button_theme(_auction_btn_50, "#1D4434", "#275C46", "#143025", "#52B788", Color("#D8FFE8"), false, btn_h, bid_fs, 8.0, true)
	_auction_btn_50.custom_minimum_size = Vector2(0.0, btn_h)
	if not is_mobile:
		_auction_btn_50.tooltip_text = "Dar lance rápido +P$ %d [2]" % inc_50
	_auction_btn_50.pressed.connect(func() -> void:
		if _auction_quick_vals.size() > 1:
			auction_bid_submitted.emit(_auction_quick_vals[1])
	)
	_auction_actions_grid.add_child(_auction_btn_50)

	_auction_btn_100 = Button.new()
	_auction_btn_100.text = "+P$ %d" % inc_100
	_auction_btn_100.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_apply_button_theme(_auction_btn_100, "#1D4434", "#275C46", "#143025", "#52B788", Color("#D8FFE8"), false, btn_h, bid_fs, 8.0, true)
	_auction_btn_100.custom_minimum_size = Vector2(0.0, btn_h)
	if not is_mobile:
		_auction_btn_100.tooltip_text = "Dar lance rápido +P$ %d [3]" % inc_100
	_auction_btn_100.pressed.connect(func() -> void:
		if _auction_quick_vals.size() > 2:
			auction_bid_submitted.emit(_auction_quick_vals[2])
	)
	_auction_actions_grid.add_child(_auction_btn_100)

	_auction_btn_pass = Button.new()
	_auction_btn_pass.text = "Pular"
	_auction_btn_pass.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_apply_button_theme(_auction_btn_pass, "#4A2124", "#662D31", "#331618", "#FF758F", Color("#FFE8E8"), false, btn_h, _fs(13.5), 8.0, true)
	_auction_btn_pass.custom_minimum_size = Vector2(0.0, btn_h)
	if not is_mobile:
		_auction_btn_pass.tooltip_text = "Pular este leilão [P]"
	_auction_btn_pass.pressed.connect(func() -> void: auction_pass_submitted.emit())
	_auction_actions_grid.add_child(_auction_btn_pass)

	_layout_auction_modal()

func refresh_auction_modal(auction_data: Dictionary, local_player_id: int, is_online: bool) -> void:
	if _auction_overlay == null:
		return
	if auction_data.is_empty() or not bool(auction_data.get("active", false)):
		hide_auction_modal()
		return

	_auction_last_local_pid = local_player_id
	_auction_last_is_online = is_online
	_auction_has_viewer_ctx = true

	var is_mobile: bool = _is_mobile_auction_ui()
	_layout_auction_modal()

	var prop_id: int = int(auction_data.get("property_id", auction_data.get("tile_index", -1)))
	var fallback_tile: Dictionary = _cached_tiles[prop_id] if (prop_id >= 0 and prop_id < _cached_tiles.size()) else {}

	var tile_name: String = str(auction_data.get("tile_name", ""))
	if tile_name == "":
		tile_name = str(fallback_tile.get("name", "Terreno"))
	var base_price: int = int(auction_data.get("tile_price", fallback_tile.get("price", 100)))
	var min_open: int = int(auction_data.get("min_bid", TradeAndAuctionHelper.auction_opening_bid(base_price)))
	var cur_bid: int = int(auction_data.get("current_bid", 0))
	var high_id: int = int(auction_data.get("highest_bidder_id", -1))
	var high_name: String = str(auction_data.get("highest_bidder_name", ""))
	var seller_id: int = int(auction_data.get("seller_id", -1))
	var seller_name: String = str(auction_data.get("seller_name", ""))
	var color_hex: String = str(auction_data.get("color_hex", fallback_tile.get("color", "#2D5248")))
	if color_hex == "":
		color_hex = "#2D5248"
	var time_rem: float = maxf(0.0, float(auction_data.get("time_remaining_seconds", 5.0)))
	var allied_winning: bool = bool(auction_data.get("is_allied_winning", false))

	var high_team_name: String = ""
	if high_id >= 0:
		for p: Dictionary in _cached_players:
			if int(p.get("id", -1)) == high_id:
				if high_name == "":
					var raw_hn: String = str(p.get("name", "Estanceiro"))
					high_name = ("%s [BOT]" % raw_hn) if bool(p.get("is_bot", false)) else raw_hn
				if int(p.get("team_id", -1)) >= 0:
					high_team_name = str(p.get("team_name", ""))
				break

	var ab_sb: StyleBoxFlat = StyleBoxFlat.new()
	ab_sb.bg_color = Color(color_hex)
	ab_sb.corner_radius_top_left = 16
	ab_sb.corner_radius_top_right = 16
	_auction_banner.add_theme_stylebox_override("panel", ab_sb)
	_auction_title_label.text = tile_name

	# Relógio regressivo de 5.0s com destaque visual nos últimos 2.0s
	var is_urgent: bool = time_rem <= 2.0
	if _auction_clock_label != null:
		_auction_clock_label.text = "⏱ %s" % TradeAndAuctionHelper.format_auction_clock(time_rem)
		_auction_clock_label.add_theme_color_override("font_color", Color("#FFE3E3") if is_urgent else Color("#FFF3C4"))
	if _auction_clock_style != null:
		_auction_clock_style.bg_color = Color("#54161B") if is_urgent else Color("#10221A")
		_auction_clock_style.border_color = Color("#FF6B6B") if is_urgent else Color("#F5D06F")
	if _auction_clock_bar != null:
		_auction_clock_bar.value = clampf(time_rem, 0.0, 5.0)
	if _auction_clock_bar_fill != null:
		_auction_clock_bar_fill.bg_color = Color("#FF6B6B") if is_urgent else Color("#52B788")

	var seller_prefix: String = ("Vendedor: %s • " % seller_name) if (seller_id >= 0 and seller_name != "") else ""
	_auction_meta_label.text = "%sTabela: %s • Lance inicial (50%%): %s" % [seller_prefix, _format_brl(base_price), _format_brl(min_open)]

	var status_line: String = TradeAndAuctionHelper.format_auction_status(cur_bid, min_open, high_name, time_rem)
	if high_team_name != "" and cur_bid > 0:
		status_line += "\nEquipe %s na liderança — aliados não disputam contra o colega." % high_team_name
	_auction_bid_label.text = status_line

	_auction_cur_bid_val = cur_bid
	_auction_min_next_val = min_open if cur_bid <= 0 else (cur_bid + 10)
	_auction_quick_vals = TradeAndAuctionHelper.auction_quick_bid_amounts(_auction_cur_bid_val, _auction_min_next_val)

	var elig: Array = auction_data.get("eligible_ids", [])
	var passed_ids: Array = auction_data.get("passed_ids", [])
	var t_idx: int = clampi(int(auction_data.get("turn_bidder_index", 0)), 0, maxi(0, elig.size() - 1))
	var bidder_id: int = int(elig[t_idx]) if not elig.is_empty() else -1

	var bidder_name: String = "Estanceiro"
	var bidder_is_bot: bool = false
	var bidder_money: int = 0
	var found_bidder: bool = false
	for p: Dictionary in _cached_players:
		if int(p.get("id", -1)) == bidder_id:
			bidder_name = str(p.get("name", "Estanceiro"))
			bidder_is_bot = bool(p.get("is_bot", false))
			bidder_money = int(p.get("money", 0))
			found_bidder = true
			break

	var can_local_act: bool = false
	if elig.is_empty() and not found_bidder and _cached_players.is_empty():
		can_local_act = not allied_winning
		bidder_money = 999999
	else:
		can_local_act = (bidder_id >= 0 and not bidder_is_bot)
		if is_online:
			can_local_act = can_local_act and (bidder_id == local_player_id)

	var allow_actions: bool = can_local_act and (not allied_winning)

	if allied_winning:
		_auction_turn_label.add_theme_color_override("font_color", Color("#7BF1A8"))
		if high_team_name != "":
			_auction_turn_label.text = "Sua equipe (%s) já lidera o lote — lances e Pular bloqueados." % high_team_name
		else:
			_auction_turn_label.text = "Sua equipe / você já lidera o lote — aguardando o relógio zerar!"
	elif allow_actions:
		_auction_turn_label.add_theme_color_override("font_color", Color("#F8E5A8") if is_urgent else Color("#90E0EF"))
		var base_hint: String = ("Base 50%% (%s) + incremento" % _format_brl(min_open)) if cur_bid <= 0 else "Cada lance reinicia 5.0s"
		_auction_turn_label.text = "Seu saldo (%s): %s • %s" % [bidder_name, _format_brl(bidder_money), base_hint]
	elif local_player_id >= 0 and (local_player_id in passed_ids):
		_auction_turn_label.add_theme_color_override("font_color", Color("#BDD3C6"))
		_auction_turn_label.text = "Você pulou este lote • Aguardando encerramento do relógio..."
	elif bidder_is_bot:
		_auction_turn_label.add_theme_color_override("font_color", Color("#90E0EF"))
		_auction_turn_label.text = "Estanceiros [BOT] avaliando o lote antes do martelo..."
	else:
		_auction_turn_label.add_theme_color_override("font_color", Color("#90E0EF"))
		_auction_turn_label.text = "Aguardando lances de %s..." % bidder_name

	var increments: Array[int] = TradeAndAuctionHelper.AUCTION_QUICK_INCREMENTS
	var bid_20: int = _auction_quick_vals[0] if _auction_quick_vals.size() > 0 else (_auction_min_next_val + 20)
	var bid_50: int = _auction_quick_vals[1] if _auction_quick_vals.size() > 1 else (_auction_min_next_val + 50)
	var bid_100: int = _auction_quick_vals[2] if _auction_quick_vals.size() > 2 else (_auction_min_next_val + 100)
	var inc_20: int = increments[0] if increments.size() > 0 else 20
	var inc_50: int = increments[1] if increments.size() > 1 else 50
	var inc_100: int = increments[2] if increments.size() > 2 else 100

	_auction_btn_20.text = TradeAndAuctionHelper.format_quick_bid_label(inc_20, bid_20)
	_auction_btn_50.text = TradeAndAuctionHelper.format_quick_bid_label(inc_50, bid_50)
	_auction_btn_100.text = TradeAndAuctionHelper.format_quick_bid_label(inc_100, bid_100)
	_auction_btn_pass.text = "Pular"

	if is_mobile:
		var min_touch_h: float = maxf(TradeAndAuctionHelper.AUCTION_MIN_TOUCH_HEIGHT, _bh(46.0))
		_auction_btn_20.custom_minimum_size.y = min_touch_h
		_auction_btn_50.custom_minimum_size.y = min_touch_h
		_auction_btn_100.custom_minimum_size.y = min_touch_h
		_auction_btn_pass.custom_minimum_size.y = min_touch_h
		_auction_btn_20.tooltip_text = ""
		_auction_btn_50.tooltip_text = ""
		_auction_btn_100.tooltip_text = ""
		_auction_btn_pass.tooltip_text = ""

	_auction_btn_20.disabled = (not allow_actions) or (bidder_money < bid_20)
	_auction_btn_50.disabled = (not allow_actions) or (bidder_money < bid_50)
	_auction_btn_100.disabled = (not allow_actions) or (bidder_money < bid_100)
	_auction_btn_pass.disabled = not allow_actions

	_auction_overlay.move_to_front()
	_auction_overlay.visible = true

func hide_auction_modal() -> void:
	if _auction_overlay != null:
		_auction_overlay.visible = false

# 3. Modal de Pausa / Menu da Partida
func _build_pause_modal() -> void:
	_pause_overlay = _create_modal_backdrop(hide_pause_modal)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pause_overlay.add_child(center)

	var card: PanelContainer = PanelContainer.new()
	card.custom_minimum_size = Vector2(440.0 if _is_touch_mode else 400.0, 0.0)
	var card_style: StyleBoxFlat = _make_panel_style("#121D17", "#D4AF37", 18, 2)
	card_style.shadow_size = 24
	card_style.shadow_color = Color(0.0, 0.0, 0.0, 0.62)
	card.add_theme_stylebox_override("panel", card_style)
	center.add_child(card)

	var margin: MarginContainer = MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 24)
	margin.add_theme_constant_override("margin_right", 24)
	margin.add_theme_constant_override("margin_top", 22)
	margin.add_theme_constant_override("margin_bottom", 22)
	card.add_child(margin)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	margin.add_child(vbox)

	var title: Label = Label.new()
	title.text = "MENU DA PARTIDA"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if _bold_font != null:
		title.add_theme_font_override("font", _bold_font)
	title.add_theme_font_size_override("font_size", _fs(19.0))
	title.add_theme_color_override("font_color", Color("#F5D06F"))
	var pause_banner: PanelContainer = _add_modal_brand_banner(vbox, title, 56.0)
	_enable_modal_drag(card, pause_banner, _pause_overlay)

	var btn_h: float = _bh(44.0)
	var btn_fs: int = _fs(14.0)

	var b_resume: Button = Button.new()
	b_resume.text = "Continuar Partida"
	_apply_button_theme(b_resume, "#E5BE52", "#F6D472", "#CCA53A", "#FFF2C6", Color("#101713"), true, btn_h, btn_fs, 12.0, true)
	b_resume.pressed.connect(hide_pause_modal)
	vbox.add_child(b_resume)

	_pause_restart_btn = Button.new()
	_pause_restart_btn.text = "Reiniciar Partida Atual"
	_apply_button_theme(_pause_restart_btn, "#1E4234", "#285846", "#153026", "#52B788", Color.WHITE, false, btn_h, btn_fs, 12.0, true)
	_pause_restart_btn.pressed.connect(func() -> void:
		hide_pause_modal()
		restart_match_requested.emit()
	)
	vbox.add_child(_pause_restart_btn)

	var b_settings: Button = Button.new()
	b_settings.text = "Configurações"
	_apply_button_theme(b_settings, "#1A3229", "#24473A", "#12241D", "#C9A227", Color("#F8E5A8"), false, btn_h, btn_fs, 12.0, true)
	b_settings.pressed.connect(func() -> void:
		hide_pause_modal()
		show_settings_modal()
	)
	vbox.add_child(b_settings)

	var b_rules: Button = Button.new()
	b_rules.text = "Regras Rápidas"
	_apply_button_theme(b_rules, "#1B2E26", "#253F34", "#13211B", "#4D705F", Color("#E8F2EC"), false, btn_h, btn_fs, 12.0, true)
	b_rules.pressed.connect(func() -> void:
		hide_pause_modal()
		show_help_modal()
	)
	vbox.add_child(b_rules)

	var b_trophies: Button = Button.new()
	b_trophies.text = "Troféus de Carreira"
	_apply_button_theme(b_trophies, "#262313", "#38331B", "#1A180D", "#D4AF37", Color("#FFF2C6"), false, btn_h, btn_fs, 12.0, true)
	b_trophies.pressed.connect(func() -> void:
		hide_pause_modal()
		trophies_requested.emit()
	)
	vbox.add_child(b_trophies)

	_pause_bot_leave_btn = Button.new()
	_pause_bot_leave_btn.text = "Passar Vaga para [BOT]"
	_apply_button_theme(_pause_bot_leave_btn, "#18364A", "#214A66", "#112736", "#4EA8DE", Color("#D8F3FF"), false, btn_h, btn_fs, 12.0, true)
	_pause_bot_leave_btn.pressed.connect(func() -> void:
		hide_pause_modal()
		leave_to_bot_requested.emit()
	)
	vbox.add_child(_pause_bot_leave_btn)

	_pause_forfeit_btn = Button.new()
	_pause_forfeit_btn.text = "Declarar Desistência"
	_apply_button_theme(_pause_forfeit_btn, "#4D2024", "#6B2C32", "#361619", "#FF758F", Color("#FFE4E4"), false, btn_h, btn_fs, 12.0, true)
	_pause_forfeit_btn.pressed.connect(func() -> void:
		hide_pause_modal()
		forfeit_match_requested.emit()
	)
	vbox.add_child(_pause_forfeit_btn)

	_pause_menu_btn = Button.new()
	_pause_menu_btn.text = "Voltar à Tela Inicial"
	_apply_button_theme(_pause_menu_btn, "#3A2322", "#50302E", "#291817", "#C46E5F", Color("#FFE4E4"), false, btn_h, btn_fs, 12.0, true)
	_pause_menu_btn.pressed.connect(func() -> void:
		hide_pause_modal()
		menu_requested.emit()
	)
	vbox.add_child(_pause_menu_btn)

	_pause_quit_btn = Button.new()
	_pause_quit_btn.text = "Fechar o Jogo"
	_pause_quit_btn.visible = not OS.has_feature("web")
	_apply_button_theme(_pause_quit_btn, "#3E1B20", "#58272E", "#2A1216", "#C95D69", Color("#FFE4E8"), false, btn_h, btn_fs, 12.0, true)
	_pause_quit_btn.pressed.connect(func() -> void:
		hide_pause_modal()
		quit_game_requested.emit()
	)
	vbox.add_child(_pause_quit_btn)

func show_pause_modal() -> void:
	var active_count: int = 0
	var local_human_active: bool = false
	for p: Dictionary in _cached_players:
		if not bool(p.get("bankrupt", false)):
			active_count += 1
			if not bool(p.get("is_bot", false)):
				if not _net_is_online or int(p.get("id", -1)) == _net_local_player_id:
					local_human_active = true
	if _pause_bot_leave_btn != null:
		var can_pass_to_bot: bool = local_human_active and (active_count >= 2) and (not (_net_is_online and _net_is_host))
		_pause_bot_leave_btn.visible = can_pass_to_bot
		if _net_is_online and not _net_is_host:
			_pause_bot_leave_btn.text = "Passar Vaga para [BOT] e Sair"
		else:
			_pause_bot_leave_btn.text = "Passar Minha Vez para [BOT]"
	if _pause_forfeit_btn != null:
		_pause_forfeit_btn.visible = local_human_active and (active_count >= 2) and (not (_net_is_online and _net_is_host))
	if _pause_overlay != null:
		_pause_overlay.visible = true

func hide_pause_modal() -> void:
	if _pause_overlay != null:
		_pause_overlay.visible = false

# 4. Modal de Ajuda / Regras Rápidas (acessível no Lobby e na Partida)
func _build_help_modal() -> void:
	_help_overlay = _create_modal_backdrop(hide_help_modal)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_help_overlay.add_child(center)

	_help_card = PanelContainer.new()
	_help_card.custom_minimum_size = Vector2(510.0 if _is_touch_mode else 680.0, 0.0)
	var card_style: StyleBoxFlat = _make_panel_style("#121D17", "#D4AF37", 18, 2)
	card_style.shadow_size = 24
	card_style.shadow_color = Color(0.0, 0.0, 0.0, 0.62)
	_help_card.add_theme_stylebox_override("panel", card_style)
	center.add_child(_help_card)

	var margin: MarginContainer = MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 18 if _is_touch_mode else 22)
	margin.add_theme_constant_override("margin_right", 18 if _is_touch_mode else 22)
	margin.add_theme_constant_override("margin_top", 16)
	margin.add_theme_constant_override("margin_bottom", 18)
	_help_card.add_child(margin)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	margin.add_child(vbox)

	var title: Label = Label.new()
	title.text = "GUIA COMPLETO • MAGNATA DO PAMPA"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if _bold_font != null:
		title.add_theme_font_override("font", _bold_font)
	title.add_theme_font_size_override("font_size", _fs(18.0))
	title.add_theme_color_override("font_color", Color("#F5D06F"))
	var help_banner: PanelContainer = _add_modal_brand_banner(vbox, title, 58.0)
	_enable_modal_drag(_help_card, help_banner, _help_overlay)

	_help_scroll = ScrollContainer.new()
	_help_scroll.custom_minimum_size = Vector2(0.0, 420.0 if _is_touch_mode else 440.0)
	_help_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_help_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	vbox.add_child(_help_scroll)

	var tips_panel: PanelContainer = PanelContainer.new()
	tips_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var tp_style: StyleBoxFlat = _make_panel_style("#0B1410", "#273C31", 12, 1)
	tp_style.content_margin_left = 14.0
	tp_style.content_margin_right = 14.0
	tp_style.content_margin_top = 12.0
	tp_style.content_margin_bottom = 12.0
	tips_panel.add_theme_stylebox_override("panel", tp_style)
	_help_scroll.add_child(tips_panel)

	var tips_vbox: VBoxContainer = VBoxContainer.new()
	tips_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tips_vbox.add_theme_constant_override("separation", 10)
	tips_panel.add_child(tips_vbox)

	var is_mobile_help: bool = _is_mobile_auction_ui()
	var controls_text: String = (
		"Lobby touch-first em 3 etapas (1. Modo com resumos e botões ⓘ -> 2. Regras e Rede com explicações ⓘ -> 3. Mesa & Estanceiros com 6 vagas Ativo/Inativo, stepper/chips 2..6 e troca de equipe em 1 toque), zero rótulos de teclado. Na partida, o Painel de Status no topo mostra Rodada, Estação, estoque Casas/Hotéis e próximo Leilão, e o Painel Estratégico expansível mostra Patrimônio total, terrenos livres e objetivos. Toque nos dados 3D no centro ou em qualquer casa para abrir a Carta do Lote em Bottom Sheet (badges de monopólio/obras/hipoteca, Simulador de Rentabilidade em 6 degraus Base..Estância, botões diretos com confirmação em Demolir/Hipotecar/Leiloar e Pings da Equipe em Times), abra a Carteira (filtros Todas/Minhas/Equipe/Hipotecadas/Livres agrupados por cor), a Feira de Negócios (múltiplos lotes, Pilas diretos, -50/+50/+100/+250/× e Equilibrar na Balança Campeira) ou dê lances no Leilão Dinâmico (+P$ 20/+P$ 50/+P$ 100/Pular). Arraste com 1 dedo para câmera e use os botões superiores (3D/2D, Foco, ⟲/⟳ -45°/+45°, + e -)."
		if is_mobile_help
		else "Lobby em 3 etapas (1. Modo com resumos e ⓘ -> 2. Regras da Partida e Rede com ⓘ -> 3. Mesa & Estanceiros com 6 slots Ativo/Inativo, stepper/chips 2..6 e badge clicável de equipe): [Espaço] avança etapa, [Enter] inicia a peleia e [ESC] volta/fecha popups. Na partida: Painel de Status da Mesa no topo direito exibe Rodada, Estação, Casas/Hotéis e próximo Leilão; o Painel Estratégico expansível mostra Patrimônio por jogador/equipe, terrenos livres e Objetivos Ativos. Clique em qualquer casa para abrir a Carta do Lote (badges de estado, Simulador de Rentabilidade em 6 degraus, confirmação em ações de venda/hipoteca/leilão, atalhos [C], [H], [N], [1]-[4] Pings em Equipe e [ESC]) ou nos dados 3D para rolar. Câmera: arraste mouse, scroll zoom, [Tab] 3D/2D, [Q/←] e [W/→] giram e [X/Home] centraliza. Turno: [Espaço/Enter] Rolar/Passar • [C] Comprar • [R] Recusar • [E] Encerrar • [N] Feira de Negócios • [F] Fiança • [L] Carta Livre • Leilão: [1]/[2]/[3] (+P$ 20/+P$ 50/+P$ 100) e [P] Pular."
	)

	var rules_items: Array[Array] = [
		["1. Modos de Partida, ⓘ de Ajuda & Regras da Casa", "Cada modo na Etapa 1 e cada regra na Etapa 2 trazem resumo claro e botão ⓘ explicando funcionamento, números reais e dica estratégica. Estância Dinâmica: ritmo ágil com Draft inicial (2 lotes até P$ 200), Estações do Pampa, Missões Secretas (+P$ 600), Leilão Periódico (padrão a cada 3 rodadas) e metas opcionais de Rodadas, Monopólios ou Patrimônio. Tropeiro Express: partida turbo de 18 rodadas com 3 lotes no Draft inicial, Leilão ao Recusar e Leilão Periódico a cada 3 rodadas. Clássico Tradicional: regras puras sem draft/metas e Leilão Periódico Desligado por padrão. Regras da Casa permitem ajustar Saldo Inicial, Leilão ao Recusar, Leilão Periódico (Desligado / 3 / 4 / 5 rodadas), aluguel no Xadrez e Fim de Safra, além de Auto-Save Local direto do Lobby."],
		["2. Modo de Times (2x2, 3x3 e 2x2x2)", "Dispute em duplas 2x2 (4 jogadores), trios 3x3 (6 jogadores) ou 3 duplas 2x2x2 (6 jogadores: Maragatos, Chimangos e Farrapos). Na Etapa 3 do Lobby, os 6 slots ficam visíveis com alternância Ativo/Inativo e seletor direto de equipe por cartão. Cada integrante move seu próprio peão com a cor da equipe, mas caixa e escrituras são compartilhados! Estadia em lote de aliado é grátis, monopólios divididos permitem obras pelo Carrinho de Obras e aliados não disputam leilão contra o próprio time."],
		["3. Economia, Monopólios & Obras", "Saldo inicial padrão de P$ 2.558 (Pilas, ajustável nas Regras da Casa), +P$ 200 ao passar pelo Galpão Central e limite rígido de 32 casas e 12 estâncias no Banco (monitorados no Painel de Status com alerta de escassez). Possuir o grupo inteiro dobra o aluguel sem obras e libera construções equilibradas (venda devolve 50%). Na Carta do Lote, compare os 6 degraus do Simulador de Rentabilidade ou abra o Carrinho ('Obras') para construir em lote."],
		["4. Companhias, Hipotecas & Carteira Agrupada", "Companhias cobram (soma dos dados × fator 40x ou 50x). Hipotecar exige lote sem construções (com confirmação em 2 cliques na Carta do Lote); desipotecar custa +10%. Na Carteira de Escrituras, os lotes são agrupados por cor com progresso do monopólio (x/y) e filtros Rápidos: Todas, Minhas, Equipe (em times), Hipotecadas e Livres (mostrando terrenos disponíveis na mesa para compra/inspeção)."],
		["5. Feira de Negócios, Leilão Periódico & 20 de Setembro", "Na Feira de Negócios, troque múltiplos lotes + Passes de Porteira + Pilas em tempo real sob avaliação da Balança Campeira. O Leilão Dinâmico (5.0s anti-snipe, lance inicial 50%, +P$ 20/+P$ 50/+P$ 100/Pular) dispara ao recusar compra (quando ativo), por Leilão Periódico conforme o intervalo escolhido na Etapa 2 (Desligado, 3, 4 ou 5 rodadas — preferindo grupos sem dono e exibindo previsão no Painel de Status) ou no Feriadão de 20 de Setembro (Casa 20, ativo em todos os modos: convoca Leilão Farroupilha se ainda não houve leilão na rodada e houver lote livre; senão aplica Rateio de Chimarrão de P$ 20 por equipe/rival solvente sem inflação ou bônus mínimo de P$ 25)."],
		["6. Estações, Missões & Troféus", "Primavera (+25% Galpão e +20% iniciais), Verão (+25% Laranja/Vermelho/Amarelo), Outono (-20% obras) e Inverno (+25% impostos e -10% lotes sem obra). Cumpra sua Missão Secreta para ganhar +P$ 600 e desbloqueie os 6 Troféus de Carreira na Galeria (com Destaques do Galpão ao final da partida)."],
		["7. Multiplayer & Reações Gaúchas", "Jogue offline contra [BOT]s secretos, via P2P LAN (IP/porta 7777) ou Servidor Web multiplataforma com código de sala e Reações Gaúchas em tempo real ('Bah!', 'Tchê!', 'Barbaridade!', 'Capaz!', 'Baita negócio!'). Apenas o Host configura regras e equipe; se um convidado cair, um [BOT] assume e permite reconexão sem travar a mesa."],
		["8. Lobby, Controles & Câmera", controls_text],
		["9. Fim de Safra (Regra da Casa Opcional)", "Ative em Regras da Casa (Estância Dinâmica e Tropeiro Express; indisponível no Clássico Tradicional). A partir da rodada 25 o bônus do Galpão Central (Casa 0) é suspenso e todo aluguel recebido paga imposto progressivo ao Banco: +10% a cada 3 rodadas, de 10% (rodadas 25–27) até o teto de 50% (rodada 37+). O inquilino paga o valor integral; o dono recebe só o líquido. Hipotecas têm 5 rodadas para serem quitadas: vencido o prazo, o lote é desapropriado e vai a Leilão Bancário. Um banner no tabuleiro mostra a taxa atual, e a Carta do Lote e a Carteira exibem a contagem regressiva das escrituras hipotecadas."],
		["10. Pings Táticos de Galpão (Times 2x2, 3x3 e 2x2x2)", "Exclusivo dos modos de equipe: abra a Carta do Lote de qualquer propriedade para enviar um dos 4 comandos táticos ao seu time — 'Bloqueie aqui!', 'Compre!', 'Economize!' ou 'Foco aqui!'. Os pings exibem anel pulsante e etiqueta no tabuleiro (4.0s) além de aviso rápido no topo, com sigilo total: em partidas online, apenas aliados da sua equipe recebem o sinal (nunca adversários). Bots aliados ([BOT]) também interpretam os pings recentes da equipe para priorizar compras, poupar caixa ou impedir monopólios rivais."],
		["11. Passe de Porteira (Exclusivo Estância Dinâmica)", "Ao firmar uma Parceria Campeira (3 rodadas sem aluguel) na Feira de Negócios durante a Estância Dinâmica ou Tropeiro Express, cada participante recebe +2 fichas de Passe de Porteira (indisponível no Clássico Tradicional). Ao cair em propriedade rival, você pode gastar 1 Passe de Porteira para anular integralmente a cobrança do aluguel ou optar por pagar em Pilas. As fichas também podem ser negociadas na Feira de Negócios (avaliadas em P$ 150 cada na Balança Campeira)."],
		["12. Fim de Partida, Gráfico Patrimonial & Causos", (
			"Ao encerrar a peleia, o Painel Final exibe o Pódio com papéis complementares da equipe, o Gráfico de Evolução Patrimonial (NetWorthGraph) com alternador Equipes/Individual e barra superior fixa (arraste o dedo sobre o gráfico para inspecionar rodada a rodada sem ocluir os números), os 4 Causos da Partida (Rei do Pedágio, Zebra dos Dados, Fôlego do Pampa e Sócio do Banco) e o botão Compartilhar Resumo (PNG) que salva o pôster oficial em user://share_match.png."
			if is_mobile_help
			else "Ao encerrar a peleia, o Painel Final em 2 colunas reúne o Pódio Nobre com papéis complementares, a Tabela Comparativa, o Gráfico de Evolução Patrimonial (NetWorthGraph) com alternador Equipes/Individual e leitura por hover/arraste rodada a rodada, além dos 4 Causos da Partida (Rei do Pedágio, Zebra dos Dados, Fôlego do Pampa e Sócio do Banco). Atalhos pós-partida: [Espaço] Jogar de Novo, [P] Exportar PNG (salva pôster em user://share_match.png) e [ESC] Sair."
		)],
		["13. Modo Espectador & Oráculo do Pampa", (
			"Ao declarar falência enquanto restam aliados vivos em equipe (ou outros humanos em partidas online), você entra automaticamente no Modo Espectador: os controles de turno são ocultados, a barra superior azul permite focar a câmera em cada aliado vivo, usar Visão Livre, alternar 2D/3D ou Sair, e a Carta do Lote abre em modo Somente Leitura • Consulta mantendo os Pings Táticos da Equipe acessíveis (inclusive na barra inferior). No minigame Oráculo do Pampa, dê palpites sobre onde o jogador da vez vai parar (Lote Rival, Lote Amigo/Neutro ou Sorte/Xadrez) para acumular Pontos de Chimarrão — placar puramente recreativo, totalmente isolado de P$!"
			if is_mobile_help
			else "Ao declarar falência enquanto restam aliados vivos em equipe (ou outros humanos em partidas online), você entra automaticamente no Modo Espectador: os controles de turno são ocultados, a barra superior azul permite focar a câmera em cada aliado vivo, usar Visão Livre, alternar 2D/3D ou Sair, e a Carta do Lote abre em modo Somente Leitura • Consulta mantendo os Pings Táticos da Equipe acessíveis (inclusive na barra inferior). No minigame Oráculo do Pampa, dê palpites sobre onde o jogador da vez vai parar para acumular Pontos de Chimarrão — placar puramente recreativo, totalmente isolado de P$! Atalhos no Desktop (sem modal aberto): [1] Lote Rival, [2] Lote Amigo/Neutro, [3] Sorte/Xadrez e [ESC] Alternar Câmera de Espectador."
		)],
		["14. Desafios do Tropeiro (Modo Puzzle)", (
			"Acesse Desafios do Tropeiro na Etapa 1 do Lobby para enfrentar cenários solo com tabuleiro pré-montado, limite rígido de turnos e Fila de Dados Determinísticos visível no topo da tela. Acompanhe suas metas em tempo real no checklist retrátil (Objetivos X/Y), conquiste de 1 a 3 estrelas salvas localmente e toque no botão de reinício rápido no topo sempre que quiser testar outra estratégia em P$ / Pilas (alvos ampliados na zona do polegar)."
			if is_mobile_help
			else "Acesse Desafios do Tropeiro na Etapa 1 do Lobby para enfrentar cenários solo com tabuleiro pré-montado, limite rígido de turnos e Fila de Dados Determinísticos visível no topo da tela. Acompanhe suas metas em tempo real no checklist retrátil (Objetivos X/Y), conquiste de 1 a 3 estrelas salvas localmente e use o reinício instantâneo a qualquer momento. Atalhos no Desktop: [R] Reiniciar Cenário imediatamente e, na tela de resultado, [R] ou [Espaço] para Jogar Novamente e [ESC] para Voltar ao Lobby."
		)],
		["15. Painel da Mesa, Painel Estratégico & Avisos (v1.3)", "O novo Painel de Status concentra em leitura ampliada Rodada atual (com limite), Estação ativa, estoque de Casas e Hotéis (com alerta amarelo/vermelho na escassez) e previsão do Próximo Leilão — eliminando badges repetidos no cartão do jogador. Logo abaixo/no painel inferior, expanda o Painel Estratégico para acompanhar Patrimônio líquido consolidado (da equipe e membros, ou ranking individual), quantidade de Terrenos Livres/Hipotecados e Objetivos Ativos (incluindo apenas sua Missão Secreta). Os avisos suspensos (toasts) destacam eventos críticos com deduplicação em Times e rede."]
	]

	for entry: Array in rules_items:
		var item_vb: VBoxContainer = VBoxContainer.new()
		item_vb.add_theme_constant_override("separation", 3)
		var h_lbl: Label = Label.new()
		h_lbl.text = str(entry[0])
		if _bold_font != null:
			h_lbl.add_theme_font_override("font", _bold_font)
		h_lbl.add_theme_font_size_override("font_size", _fs(13.5))
		h_lbl.add_theme_color_override("font_color", Color("#F3C969"))
		item_vb.add_child(h_lbl)

		var d_lbl: Label = Label.new()
		d_lbl.text = str(entry[1])
		d_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		d_lbl.add_theme_font_size_override("font_size", _fs(12.2))
		d_lbl.add_theme_color_override("font_color", Color("#DAE7DF"))
		item_vb.add_child(d_lbl)
		tips_vbox.add_child(item_vb)

	var btn_ok: Button = Button.new()
	btn_ok.text = "Entendi" if is_mobile_help else "Entendi [ESC]"
	_apply_button_theme(btn_ok, "#E5BE52", "#F6D472", "#CCA53A", "#FFF2C6", Color("#101713"), true, _bh(44.0), _fs(14.5), 14.0, true)
	btn_ok.pressed.connect(hide_help_modal)
	vbox.add_child(btn_ok)

func show_help_modal() -> void:
	if _help_overlay != null:
		_help_overlay.visible = true

func hide_help_modal() -> void:
	if _help_overlay != null:
		_help_overlay.visible = false

func _build_trophies_modal() -> void:
	_trophies_overlay = _create_modal_backdrop(hide_trophies_modal)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_trophies_overlay.add_child(center)

	_trophies_card = PanelContainer.new()
	_trophies_card.custom_minimum_size = Vector2(510.0 if _is_touch_mode else 560.0, 0.0)
	var card_style: StyleBoxFlat = _make_panel_style("#121B16", "#D4AF37", 18, 2)
	card_style.shadow_size = 24
	card_style.shadow_color = Color(0.0, 0.0, 0.0, 0.65)
	_trophies_card.add_theme_stylebox_override("panel", card_style)
	center.add_child(_trophies_card)

	var margin: MarginContainer = MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 18 if _is_touch_mode else 22)
	margin.add_theme_constant_override("margin_right", 18 if _is_touch_mode else 22)
	margin.add_theme_constant_override("margin_top", 16)
	margin.add_theme_constant_override("margin_bottom", 18)
	_trophies_card.add_child(margin)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	margin.add_child(vbox)

	var title_lbl: Label = Label.new()
	title_lbl.text = "GALERIA DE TROFÉUS"
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if _bold_font != null:
		title_lbl.add_theme_font_override("font", _bold_font)
	title_lbl.add_theme_font_size_override("font_size", _fs(19.0))
	title_lbl.add_theme_color_override("font_color", Color("#F5D06F"))
	var tr_banner: PanelContainer = _add_modal_brand_banner(vbox, title_lbl, 58.0)
	_enable_modal_drag(_trophies_card, tr_banner, _trophies_overlay)

	_trophies_summary_label = Label.new()
	_trophies_summary_label.text = "0 de 6 troféus conquistados"
	_trophies_summary_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if _bold_font != null:
		_trophies_summary_label.add_theme_font_override("font", _bold_font)
	_trophies_summary_label.add_theme_font_size_override("font_size", _fs(13.0))
	_trophies_summary_label.add_theme_color_override("font_color", Color("#CFE6D8"))
	vbox.add_child(_trophies_summary_label)

	_trophies_scroll = ScrollContainer.new()
	_trophies_scroll.custom_minimum_size = Vector2(0.0, 380.0 if _is_touch_mode else 360.0)
	_trophies_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vbox.add_child(_trophies_scroll)

	_trophies_list_box = VBoxContainer.new()
	_trophies_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_trophies_list_box.add_theme_constant_override("separation", 9)
	_trophies_scroll.add_child(_trophies_list_box)

	var btn_close: Button = Button.new()
	btn_close.text = "Fechar" if _is_touch_mode else "Fechar [ESC]"
	_apply_button_theme(btn_close, "#E5BE52", "#F6D472", "#CCA53A", "#FFF2C6", Color("#101713"), true, _bh(44.0), _fs(14.5), 12.0, true)
	btn_close.pressed.connect(hide_trophies_modal)
	vbox.add_child(btn_close)

func show_trophies_modal(trophies: Array[Dictionary]) -> void:
	if _trophies_overlay == null or _trophies_list_box == null:
		return
	for ch: Node in _trophies_list_box.get_children():
		ch.queue_free()
	var unlocked_cnt: int = 0
	for item: Dictionary in trophies:
		var t_id: String = str(item.get("id", ""))
		var is_unlocked: bool = bool(item.get("unlocked", false))
		if is_unlocked:
			unlocked_cnt += 1
		var card: PanelContainer = PanelContainer.new()
		var c_sb: StyleBoxFlat = _make_panel_style("#182E22" if is_unlocked else "#121A16", "#E9C46A" if is_unlocked else "#2D4036", 12, 2 if is_unlocked else 1)
		c_sb.content_margin_left = 10.0
		c_sb.content_margin_right = 12.0
		c_sb.content_margin_top = 10.0
		c_sb.content_margin_bottom = 10.0
		card.add_theme_stylebox_override("panel", c_sb)
		_trophies_list_box.add_child(card)

		var row_hb: HBoxContainer = HBoxContainer.new()
		row_hb.add_theme_constant_override("separation", 12)
		row_hb.alignment = BoxContainer.ALIGNMENT_CENTER
		card.add_child(row_hb)

		var badge_frame: PanelContainer = PanelContainer.new()
		badge_frame.custom_minimum_size = Vector2(58.0, 58.0)
		var bf_sb: StyleBoxFlat = _make_panel_style("#0E1813", "#F5D06F" if is_unlocked else "#33473C", 12, 2 if is_unlocked else 1)
		bf_sb.content_margin_left = 3.0
		bf_sb.content_margin_right = 3.0
		bf_sb.content_margin_top = 3.0
		bf_sb.content_margin_bottom = 3.0
		badge_frame.add_theme_stylebox_override("panel", bf_sb)
		row_hb.add_child(badge_frame)

		var t_tex: Texture2D = _trophy_textures.get(t_id, null)
		if t_tex == null and t_id != "":
			t_tex = _try_load_tex_path("res://assets/trophies/%s.png" % t_id)
		var badge_img: TextureRect = TextureRect.new()
		badge_img.texture = t_tex if t_tex != null else _brand_emblem_tex
		badge_img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		badge_img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		badge_img.modulate = Color(1.0, 1.0, 1.0, 1.0) if is_unlocked else Color(0.45, 0.50, 0.47, 0.58)
		badge_frame.add_child(badge_img)

		var row_vb: VBoxContainer = VBoxContainer.new()
		row_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row_vb.add_theme_constant_override("separation", 3)
		row_hb.add_child(row_vb)

		var title_row: HBoxContainer = HBoxContainer.new()
		title_row.add_theme_constant_override("separation", 6)
		row_vb.add_child(title_row)

		var hdr_lbl: Label = Label.new()
		hdr_lbl.text = str(item.get("title", "Troféu"))
		hdr_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hdr_lbl.clip_text = true
		if _bold_font != null:
			hdr_lbl.add_theme_font_override("font", _bold_font)
		hdr_lbl.add_theme_font_size_override("font_size", _fs(14.5))
		hdr_lbl.add_theme_color_override("font_color", Color("#F8D568") if is_unlocked else Color("#8EA597"))
		title_row.add_child(hdr_lbl)

		var state_pill: PanelContainer = PanelContainer.new()
		var sp_sb: StyleBoxFlat = _make_panel_style("#265239" if is_unlocked else "#1A251F", "#52B788" if is_unlocked else "#3A4E43", 6, 1)
		sp_sb.content_margin_left = 7.0
		sp_sb.content_margin_right = 7.0
		sp_sb.content_margin_top = 2.0
		sp_sb.content_margin_bottom = 2.0
		state_pill.add_theme_stylebox_override("panel", sp_sb)
		title_row.add_child(state_pill)

		var state_lbl: Label = Label.new()
		state_lbl.text = "CONQUISTADO" if is_unlocked else "BLOQUEADO"
		if _bold_font != null:
			state_lbl.add_theme_font_override("font", _bold_font)
		state_lbl.add_theme_font_size_override("font_size", _fs(10.0))
		state_lbl.add_theme_color_override("font_color", Color("#A7F3D0") if is_unlocked else Color("#8FA497"))
		state_pill.add_child(state_lbl)

		var desc_lbl: Label = Label.new()
		desc_lbl.text = str(item.get("desc", ""))
		desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc_lbl.add_theme_font_size_override("font_size", _fs(12.2))
		desc_lbl.add_theme_color_override("font_color", Color("#E4F2EA") if is_unlocked else Color("#7A8D82"))
		row_vb.add_child(desc_lbl)

	if _trophies_summary_label != null:
		_trophies_summary_label.text = "%d de %d troféus conquistados" % [unlocked_cnt, trophies.size()]
	UIStyleTokens.configure_touch_scroll(_trophies_scroll)
	_trophies_overlay.move_to_front()
	_trophies_overlay.visible = true

func hide_trophies_modal() -> void:
	if _trophies_overlay != null:
		_trophies_overlay.visible = false

func _build_tutorial_modal() -> void:
	_tutorial_overlay = _create_modal_backdrop(Callable())

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tutorial_overlay.add_child(center)

	_tutorial_card = PanelContainer.new()
	_tutorial_card.custom_minimum_size = Vector2(560.0 if _is_touch_mode else 500.0, 0.0)
	var card_style: StyleBoxFlat = _make_panel_style("#111B15", "#D4AF37", 18, 2)
	card_style.shadow_size = 24
	card_style.shadow_color = Color(0.0, 0.0, 0.0, 0.72)
	_tutorial_card.add_theme_stylebox_override("panel", card_style)
	center.add_child(_tutorial_card)

	var margin: MarginContainer = MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 22)
	margin.add_theme_constant_override("margin_right", 22)
	margin.add_theme_constant_override("margin_top", 20)
	margin.add_theme_constant_override("margin_bottom", 20)
	_tutorial_card.add_child(margin)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	margin.add_child(vbox)

	_tutorial_step_label = Label.new()
	_tutorial_step_label.text = "GUIA RÁPIDO • PASSO 1 DE 4"
	_tutorial_step_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if _bold_font != null:
		_tutorial_step_label.add_theme_font_override("font", _bold_font)
	_tutorial_step_label.add_theme_font_size_override("font_size", _fs(11.5))
	_tutorial_step_label.add_theme_color_override("font_color", Color("#95D5B2"))
	vbox.add_child(_tutorial_step_label)

	var hero_icon_row: HBoxContainer = HBoxContainer.new()
	hero_icon_row.alignment = BoxContainer.ALIGNMENT_CENTER
	hero_icon_row.add_theme_constant_override("separation", 10)
	vbox.add_child(hero_icon_row)

	var icon_badge: PanelContainer = PanelContainer.new()
	var ib_sb: StyleBoxFlat = _make_panel_style("#182C21", "#D4AF37", 14, 2)
	ib_sb.content_margin_left = 10.0
	ib_sb.content_margin_right = 10.0
	ib_sb.content_margin_top = 10.0
	ib_sb.content_margin_bottom = 10.0
	icon_badge.add_theme_stylebox_override("panel", ib_sb)
	hero_icon_row.add_child(icon_badge)

	_tutorial_icon_tex = TextureRect.new()
	_tutorial_icon_tex.custom_minimum_size = Vector2(44.0, 44.0)
	_tutorial_icon_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_tutorial_icon_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon_badge.add_child(_tutorial_icon_tex)

	_tutorial_title_label = Label.new()
	_tutorial_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tutorial_title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if _bold_font != null:
		_tutorial_title_label.add_theme_font_override("font", _bold_font)
	_tutorial_title_label.add_theme_font_size_override("font_size", _fs(18.5))
	_tutorial_title_label.add_theme_color_override("font_color", Color("#F5D06F"))
	vbox.add_child(_tutorial_title_label)

	_tutorial_body_label = Label.new()
	_tutorial_body_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tutorial_body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tutorial_body_label.add_theme_font_size_override("font_size", _fs(13.5))
	_tutorial_body_label.add_theme_color_override("font_color", Color("#E4EFE8"))
	vbox.add_child(_tutorial_body_label)

	var nav_row: HBoxContainer = HBoxContainer.new()
	nav_row.add_theme_constant_override("separation", 10)
	vbox.add_child(nav_row)

	_tutorial_prev_btn = Button.new()
	_tutorial_prev_btn.text = "Anterior"
	_tutorial_prev_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_apply_button_theme(_tutorial_prev_btn, "#1D2C24", "#283D32", "#141F19", "#4B6959", Color("#D8EAE0"), false, _bh(42.0), _fs(13.5), 10.0, true)
	_tutorial_prev_btn.pressed.connect(func() -> void:
		if _tutorial_step_idx > 0:
			show_tutorial_modal(_tutorial_step_idx - 1)
	)
	nav_row.add_child(_tutorial_prev_btn)

	_tutorial_next_btn = Button.new()
	_tutorial_next_btn.text = "Próximo"
	_tutorial_next_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tutorial_next_btn.size_flags_stretch_ratio = 1.35
	_apply_button_theme(_tutorial_next_btn, "#E5BE52", "#F6D472", "#CCA53A", "#FFF2C6", Color("#101713"), true, _bh(42.0), _fs(14.0), 10.0, true)
	_tutorial_next_btn.pressed.connect(func() -> void:
		if _tutorial_step_idx < 3:
			show_tutorial_modal(_tutorial_step_idx + 1)
		else:
			_finish_tutorial_modal(false)
	)
	nav_row.add_child(_tutorial_next_btn)

	var skip_row: HBoxContainer = HBoxContainer.new()
	skip_row.add_theme_constant_override("separation", 8)
	vbox.add_child(skip_row)

	var btn_skip: Button = Button.new()
	btn_skip.text = "Pular agora"
	btn_skip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_apply_button_theme(btn_skip, "#17231D", "#22332A", "#101814", "#4A6656", Color("#BDD3C6"), false, _bh(36.0), _fs(12.0), 8.0, true)
	btn_skip.pressed.connect(func() -> void: _finish_tutorial_modal(false))
	skip_row.add_child(btn_skip)

	var btn_never: Button = Button.new()
	btn_never.text = "Não mostrar novamente"
	btn_never.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_apply_button_theme(btn_never, "#2B1E1F", "#3D2A2C", "#1F1516", "#8F5056", Color("#FFD5D9"), false, _bh(36.0), _fs(12.0), 8.0, true)
	btn_never.pressed.connect(func() -> void: _finish_tutorial_modal(true))
	skip_row.add_child(btn_never)

func show_tutorial_modal(step_idx: int = 0) -> void:
	if _tutorial_overlay == null:
		return
	var steps: Array[Dictionary] = [
		{
			"icon": "cam_3d",
			"title": "Explore o Tabuleiro",
			"body": "Arraste com 1 dedo para passear pelo Pampa, faça movimento de pinça para zoom e use os ícones no topo para alternar 3D / 2D ou focar no seu peão."
		},
		{
			"icon": "dice",
			"title": "Comandos na Palma da Mão",
			"body": "Na sua vez, use os botões com ícones na base da tela para Rolar Dados, Comprar ou Recusar um lote livre e Passar a Vez."
		},
		{
			"icon": "deeds",
			"title": "Toque na Casa para Gerenciar",
			"body": "Toque em qualquer terreno do tabuleiro (ou no ícone de Escrituras) para abrir a Carta do Lote: construir casas/hotel, hipotecar ou levar a leilão."
		},
		{
			"icon": "trade",
			"title": "Negociações, Som e Ajustes",
			"body": "Proponha trocas pelo ícone de setas, acompanhe os estanceiros nas abas e personalize áudio ou reveja este guia quando quiser em Ajustes."
		}
	]
	_tutorial_step_idx = clampi(step_idx, 0, steps.size() - 1)
	var cur: Dictionary = steps[_tutorial_step_idx]
	_tutorial_step_label.text = "GUIA RÁPIDO • PASSO %d DE %d" % [_tutorial_step_idx + 1, steps.size()]
	_tutorial_title_label.text = str(cur.get("title", ""))
	_tutorial_body_label.text = str(cur.get("body", ""))
	if _tutorial_icon_tex != null:
		_tutorial_icon_tex.texture = MobileIconFactory.get_icon(str(cur.get("icon", "dice")), Color("#F5D06F"))
	if _tutorial_prev_btn != null:
		_tutorial_prev_btn.disabled = (_tutorial_step_idx == 0)
	if _tutorial_next_btn != null:
		_tutorial_next_btn.text = "Começar a Jogar!" if _tutorial_step_idx == steps.size() - 1 else "Próximo"
	_tutorial_overlay.move_to_front()
	_tutorial_overlay.visible = true

func hide_tutorial_modal() -> void:
	if _tutorial_overlay != null:
		_tutorial_overlay.visible = false

func _finish_tutorial_modal(disable_permanently: bool) -> void:
	hide_tutorial_modal()
	_prefs_cache["android_tutorial_seen"] = true
	if disable_permanently:
		_prefs_cache["android_tutorial_disabled"] = true
	settings_updated.emit(_prefs_cache.duplicate(true))

# 5. Modal de Vitória / Fim de Jogo (UI-STATS-01)
func _build_victory_modal() -> void:
	_victory_overlay = _create_modal_backdrop(Callable())
	_victory_overlay.resized.connect(_layout_victory_modal)

	_victory_shell = Control.new()
	_victory_shell.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_victory_shell.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_victory_overlay.add_child(_victory_shell)

	_rebuild_victory_card_for_profile(_is_mobile_victory_ui())
	_ensure_victory_toast()

func _ensure_victory_toast() -> void:
	if _victory_overlay == null or _victory_toast_panel != null:
		return
	_victory_toast_panel = PanelContainer.new()
	_victory_toast_panel.visible = false
	_victory_toast_panel.z_index = 90
	_victory_toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var t_style: StyleBoxFlat = UIStyleTokens.make_panel_style("#132519", "#D4A017", 10, 2)
	t_style.content_margin_left = 16.0
	t_style.content_margin_right = 16.0
	t_style.content_margin_top = 10.0
	t_style.content_margin_bottom = 10.0
	t_style.shadow_size = 14
	t_style.shadow_color = Color(0.0, 0.0, 0.0, 0.55)
	_victory_toast_panel.add_theme_stylebox_override("panel", t_style)
	_victory_toast_panel.anchor_left = 0.5
	_victory_toast_panel.anchor_right = 0.5
	_victory_toast_panel.anchor_top = 0.0
	_victory_toast_panel.anchor_bottom = 0.0
	_victory_toast_panel.offset_left = -210.0
	_victory_toast_panel.offset_right = 210.0
	_victory_toast_panel.offset_top = 18.0
	_victory_toast_panel.offset_bottom = 66.0
	_victory_overlay.add_child(_victory_toast_panel)

	_victory_toast_label = Label.new()
	_victory_toast_label.text = ""
	_victory_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_victory_toast_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if _bold_font != null:
		_victory_toast_label.add_theme_font_override("font", _bold_font)
	_victory_toast_label.add_theme_font_size_override("font_size", 14)
	_victory_toast_label.add_theme_color_override("font_color", Color("#FFF3C4"))
	_victory_toast_panel.add_child(_victory_toast_label)

func _show_victory_toast(msg: String) -> void:
	_ensure_victory_toast()
	if _victory_toast_panel == null or _victory_toast_label == null:
		return
	if _victory_toast_tween != null and _victory_toast_tween.is_valid():
		_victory_toast_tween.kill()
		_victory_toast_tween = null
	_victory_toast_label.text = msg
	_victory_toast_panel.modulate = Color(1.0, 1.0, 1.0, 1.0)
	_victory_toast_panel.visible = true
	_victory_toast_panel.move_to_front()
	if is_inside_tree():
		_victory_toast_tween = create_tween()
		_victory_toast_tween.tween_interval(3.0)
		_victory_toast_tween.tween_property(_victory_toast_panel, "modulate:a", 0.0, 0.5)
		_victory_toast_tween.tween_callback(func() -> void:
			if _victory_toast_panel != null and is_instance_valid(_victory_toast_panel):
				_victory_toast_panel.visible = false
		)

func _clear_control_children(ctrl: Control) -> void:
	if ctrl == null:
		return
	var children: Array[Node] = ctrl.get_children()
	for child: Node in children:
		ctrl.remove_child(child)
		child.queue_free()

func _rebuild_victory_card_for_profile(is_mobile: bool) -> void:
	if _victory_shell == null:
		return
	_clear_control_children(_victory_shell)
	_victory_built_mobile = is_mobile
	_victory_scroll = null
	_victory_stats_box = null
	_victory_table_rows_box = null

	_victory_card = PanelContainer.new()
	_victory_card_style = UIStyleTokens.make_panel_style(
		UIStyleTokens.DS_SURFACE if is_mobile else UIStyleTokens.DS_SURFACE_DIM,
		UIStyleTokens.DS_PRIMARY,
		0 if is_mobile else 10,
		0 if is_mobile else 2
	)
	if not is_mobile:
		_victory_card_style.shadow_size = 26
		_victory_card_style.shadow_color = Color(0.0, 0.0, 0.0, 0.65)
	_victory_card.add_theme_stylebox_override("panel", _victory_card_style)
	_victory_shell.add_child(_victory_card)

	if is_mobile:
		_build_victory_mobile_contents()
	else:
		_build_victory_desktop_contents()

	if _victory_replay_btn != null:
		_victory_replay_btn.visible = (not _net_is_online) or _net_is_host
		_victory_replay_btn.disabled = _net_is_online and not _net_is_host
	_layout_victory_modal()

func _build_victory_mobile_contents() -> void:
	var root_vbox: VBoxContainer = VBoxContainer.new()
	root_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vbox.add_theme_constant_override("separation", 0)
	_victory_card.add_child(root_vbox)

	_victory_scroll = ScrollContainer.new()
	_victory_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_victory_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_victory_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_victory_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	root_vbox.add_child(_victory_scroll)

	var scroll_margin: MarginContainer = MarginContainer.new()
	scroll_margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll_margin.add_theme_constant_override("margin_left", 16)
	scroll_margin.add_theme_constant_override("margin_right", 16)
	scroll_margin.add_theme_constant_override("margin_top", 16)
	scroll_margin.add_theme_constant_override("margin_bottom", 16)
	_victory_scroll.add_child(scroll_margin)

	var flow_vbox: VBoxContainer = VBoxContainer.new()
	flow_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	flow_vbox.add_theme_constant_override("separation", 16)
	scroll_margin.add_child(flow_vbox)

	# 1. Pódio de Vencedores
	_build_victory_podium_section(flow_vbox, true)

	# 2. Gráfico de Evolução Patrimonial (NetWorthGraph)
	var graph_panel: PanelContainer = PanelContainer.new()
	var graph_style: StyleBoxFlat = UIStyleTokens.make_panel_style(UIStyleTokens.DS_SURFACE_LOW, UIStyleTokens.DS_OUTLINE, 10, 1)
	graph_style.content_margin_left = 12.0
	graph_style.content_margin_right = 12.0
	graph_style.content_margin_top = 12.0
	graph_style.content_margin_bottom = 12.0
	graph_panel.add_theme_stylebox_override("panel", graph_style)
	flow_vbox.add_child(graph_panel)

	var graph_vbox: VBoxContainer = VBoxContainer.new()
	graph_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	graph_vbox.add_theme_constant_override("separation", 8)
	graph_panel.add_child(graph_vbox)

	var graph_hdr: Label = Label.new()
	graph_hdr.text = "Evolução Patrimonial"
	if _bold_font != null:
		graph_hdr.add_theme_font_override("font", _bold_font)
	graph_hdr.add_theme_font_size_override("font_size", 17)
	graph_hdr.add_theme_color_override("font_color", Color(UIStyleTokens.DS_ON_SURFACE))
	graph_vbox.add_child(graph_hdr)

	_victory_graph = NetWorthGraphClass.new()
	_victory_graph.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_victory_graph.custom_minimum_size = Vector2(0.0, 320.0)
	graph_vbox.add_child(_victory_graph)

	# 3. Causos da Partida + Destaques
	var causos_wrap: VBoxContainer = VBoxContainer.new()
	causos_wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	causos_wrap.add_theme_constant_override("separation", 8)
	flow_vbox.add_child(causos_wrap)

	var causos_hdr: Label = Label.new()
	causos_hdr.text = "Causos da Partida"
	if _bold_font != null:
		causos_hdr.add_theme_font_override("font", _bold_font)
	causos_hdr.add_theme_font_size_override("font_size", 18)
	causos_hdr.add_theme_color_override("font_color", Color(UIStyleTokens.DS_ON_SURFACE))
	causos_wrap.add_child(causos_hdr)

	_victory_causos_grid = GridContainer.new()
	_victory_causos_grid.columns = 2
	_victory_causos_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_victory_causos_grid.add_theme_constant_override("h_separation", 10)
	_victory_causos_grid.add_theme_constant_override("v_separation", 10)
	causos_wrap.add_child(_victory_causos_grid)

	_victory_awards_box = VBoxContainer.new()
	_victory_awards_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_victory_awards_box.add_theme_constant_override("separation", 6)
	causos_wrap.add_child(_victory_awards_box)

	_victory_stats_box = VBoxContainer.new()
	_victory_stats_box.visible = false
	causos_wrap.add_child(_victory_stats_box)

	UIStyleTokens.configure_touch_scroll(_victory_scroll)

	# 4. Barra de Ações Fixa na Zona do Polegar (fora do scroll, >= 72px, sep >= 12px, ZERO atalhos)
	var footer_panel: PanelContainer = PanelContainer.new()
	var footer_style: StyleBoxFlat = UIStyleTokens.make_panel_style(UIStyleTokens.DS_SURFACE_DIM, UIStyleTokens.DS_OUTLINE, 0, 0)
	footer_style.border_width_top = 1
	footer_style.content_margin_left = 14.0
	footer_style.content_margin_right = 14.0
	footer_style.content_margin_top = 12.0
	footer_style.content_margin_bottom = 14.0
	footer_panel.add_theme_stylebox_override("panel", footer_style)
	root_vbox.add_child(footer_panel)

	var footer_vbox: VBoxContainer = VBoxContainer.new()
	footer_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer_vbox.add_theme_constant_override("separation", 12)
	footer_panel.add_child(footer_vbox)

	_victory_export_btn = Button.new()
	_victory_export_btn.text = "Compartilhar Resumo (PNG)"
	_victory_export_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_apply_button_theme(_victory_export_btn, "#D4A017", "#E5B32B", "#B38610", "#FFF2C6", Color("#1A1412"), true, 72.0, 15, 12.0, true)
	_victory_export_btn.custom_minimum_size = Vector2(0.0, 72.0)
	_victory_export_btn.pressed.connect(func() -> void: _export_victory_poster_png())
	footer_vbox.add_child(_victory_export_btn)

	var bottom_row: HBoxContainer = HBoxContainer.new()
	bottom_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bottom_row.add_theme_constant_override("separation", 12)
	footer_vbox.add_child(bottom_row)

	_victory_replay_btn = Button.new()
	_victory_replay_btn.text = "Jogar de Novo"
	_victory_replay_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_apply_button_theme(_victory_replay_btn, "#2D6A4F", "#398261", "#1F4B37", "#D4A017", Color("#EAEAEA"), true, 72.0, 15, 10.0, true)
	_victory_replay_btn.custom_minimum_size = Vector2(0.0, 72.0)
	_victory_replay_btn.pressed.connect(func() -> void:
		hide_victory_modal()
		restart_match_requested.emit()
	)
	bottom_row.add_child(_victory_replay_btn)

	_victory_menu_btn = Button.new()
	_victory_menu_btn.text = "Menu / Lobby"
	_victory_menu_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_apply_button_theme(_victory_menu_btn, "#8A1C14", "#A4241B", "#6B140E", "#D4A017", Color("#EAEAEA"), true, 72.0, 15, 10.0, true)
	_victory_menu_btn.custom_minimum_size = Vector2(0.0, 72.0)
	_victory_menu_btn.pressed.connect(func() -> void:
		hide_victory_modal()
		menu_requested.emit()
	)
	bottom_row.add_child(_victory_menu_btn)

func _build_victory_desktop_contents() -> void:
	var outer_margin: MarginContainer = MarginContainer.new()
	outer_margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	outer_margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outer_margin.add_theme_constant_override("margin_left", 20)
	outer_margin.add_theme_constant_override("margin_right", 20)
	outer_margin.add_theme_constant_override("margin_top", 20)
	outer_margin.add_theme_constant_override("margin_bottom", 20)
	_victory_card.add_child(outer_margin)

	var cols_hbox: HBoxContainer = HBoxContainer.new()
	cols_hbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cols_hbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols_hbox.add_theme_constant_override("separation", 20)
	outer_margin.add_child(cols_hbox)

	# Coluna Esquerda (~42% largura): Pódio Nobre + Causos 2x2 + Barra de Ações
	var left_col: VBoxContainer = VBoxContainer.new()
	left_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_col.size_flags_stretch_ratio = 0.42
	left_col.add_theme_constant_override("separation", 12)
	cols_hbox.add_child(left_col)

	_build_victory_podium_section(left_col, false)

	var causos_panel: PanelContainer = PanelContainer.new()
	causos_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var causos_style: StyleBoxFlat = UIStyleTokens.make_panel_style(UIStyleTokens.DS_SURFACE_LOW, UIStyleTokens.DS_OUTLINE, 10, 1)
	causos_style.content_margin_left = 14.0
	causos_style.content_margin_right = 14.0
	causos_style.content_margin_top = 12.0
	causos_style.content_margin_bottom = 12.0
	causos_panel.add_theme_stylebox_override("panel", causos_style)
	left_col.add_child(causos_panel)

	var causos_inner_vb: VBoxContainer = VBoxContainer.new()
	causos_inner_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	causos_inner_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	causos_inner_vb.add_theme_constant_override("separation", 8)
	causos_panel.add_child(causos_inner_vb)

	var causos_hdr: Label = Label.new()
	causos_hdr.text = "Causos da Partida"
	if _bold_font != null:
		causos_hdr.add_theme_font_override("font", _bold_font)
	causos_hdr.add_theme_font_size_override("font_size", 18)
	causos_hdr.add_theme_color_override("font_color", Color(UIStyleTokens.DS_ON_SURFACE))
	causos_inner_vb.add_child(causos_hdr)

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

	_victory_causos_grid = GridContainer.new()
	_victory_causos_grid.columns = 2
	_victory_causos_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_victory_causos_grid.add_theme_constant_override("h_separation", 8)
	_victory_causos_grid.add_theme_constant_override("v_separation", 8)
	causos_scroll_vb.add_child(_victory_causos_grid)

	_victory_awards_box = VBoxContainer.new()
	_victory_awards_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_victory_awards_box.add_theme_constant_override("separation", 4)
	causos_scroll_vb.add_child(_victory_awards_box)

	_victory_stats_box = VBoxContainer.new()
	_victory_stats_box.visible = false
	causos_scroll_vb.add_child(_victory_stats_box)

	var actions_vb: VBoxContainer = VBoxContainer.new()
	actions_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	actions_vb.add_theme_constant_override("separation", 8)
	left_col.add_child(actions_vb)

	_victory_replay_btn = Button.new()
	_victory_replay_btn.text = "Jogar de Novo [Espaço]"
	_victory_replay_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_apply_button_theme(_victory_replay_btn, "#D4A017", "#E5B32B", "#B38610", "#FFF2C6", Color("#1A1412"), true, 48.0, 15, 14.0, true)
	_victory_replay_btn.pressed.connect(func() -> void:
		hide_victory_modal()
		restart_match_requested.emit()
	)
	actions_vb.add_child(_victory_replay_btn)

	var actions_row: HBoxContainer = HBoxContainer.new()
	actions_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	actions_row.add_theme_constant_override("separation", 10)
	actions_vb.add_child(actions_row)

	_victory_export_btn = Button.new()
	_victory_export_btn.text = "Exportar PNG [P]"
	_victory_export_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_apply_button_theme(_victory_export_btn, "#1E2D22", "#293E2F", "#152018", "#D4A017", Color("#EAEAEA"), false, 46.0, 13.5, 12.0, true)
	_victory_export_btn.pressed.connect(func() -> void: _export_victory_poster_png())
	actions_row.add_child(_victory_export_btn)

	_victory_menu_btn = Button.new()
	_victory_menu_btn.text = "Sair [ESC]"
	_victory_menu_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_apply_button_theme(_victory_menu_btn, "#8A1C14", "#A4241B", "#6B140E", "#D4A017", Color("#EAEAEA"), true, 46.0, 13.5, 12.0, true)
	_victory_menu_btn.pressed.connect(func() -> void:
		hide_victory_modal()
		menu_requested.emit()
	)
	actions_row.add_child(_victory_menu_btn)

	# Coluna Direita (~58% largura): NetWorthGraph Expandido + Tabela Comparativa
	var right_col: PanelContainer = PanelContainer.new()
	right_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_col.size_flags_stretch_ratio = 0.58
	var right_style: StyleBoxFlat = UIStyleTokens.make_panel_style(UIStyleTokens.DS_SURFACE_LOW, UIStyleTokens.DS_OUTLINE, 10, 1)
	right_style.content_margin_left = 18.0
	right_style.content_margin_right = 18.0
	right_style.content_margin_top = 16.0
	right_style.content_margin_bottom = 16.0
	right_col.add_theme_stylebox_override("panel", right_style)
	cols_hbox.add_child(right_col)

	var right_vb: VBoxContainer = VBoxContainer.new()
	right_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_vb.add_theme_constant_override("separation", 12)
	right_col.add_child(right_vb)

	var chart_title: Label = Label.new()
	chart_title.text = "Evolução Patrimonial"
	if _bold_font != null:
		chart_title.add_theme_font_override("font", _bold_font)
	chart_title.add_theme_font_size_override("font_size", 20)
	chart_title.add_theme_color_override("font_color", Color(UIStyleTokens.DS_ON_SURFACE))
	right_vb.add_child(chart_title)

	_victory_graph = NetWorthGraphClass.new()
	_victory_graph.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_victory_graph.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_victory_graph.custom_minimum_size = Vector2(0.0, 380.0)
	right_vb.add_child(_victory_graph)

	# Tabela Comparativa
	var table_panel: PanelContainer = PanelContainer.new()
	table_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var table_style: StyleBoxFlat = UIStyleTokens.make_panel_style(UIStyleTokens.DS_SURFACE_CONTAINER, UIStyleTokens.DS_OUTLINE, 8, 1)
	table_panel.add_theme_stylebox_override("panel", table_style)
	right_vb.add_child(table_panel)

	var table_vb: VBoxContainer = VBoxContainer.new()
	table_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	table_vb.add_theme_constant_override("separation", 0)
	table_panel.add_child(table_vb)

	var tbl_hdr_panel: PanelContainer = PanelContainer.new()
	var hdr_style: StyleBoxFlat = UIStyleTokens.make_panel_style(UIStyleTokens.DS_SURFACE_DIM, UIStyleTokens.DS_OUTLINE, 6, 0)
	hdr_style.border_width_bottom = 1
	hdr_style.content_margin_left = 12.0
	hdr_style.content_margin_right = 12.0
	hdr_style.content_margin_top = 8.0
	hdr_style.content_margin_bottom = 8.0
	tbl_hdr_panel.add_theme_stylebox_override("panel", hdr_style)
	table_vb.add_child(tbl_hdr_panel)

	var tbl_hdr_row: HBoxContainer = HBoxContainer.new()
	tbl_hdr_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tbl_hdr_row.add_theme_constant_override("separation", 8)
	tbl_hdr_panel.add_child(tbl_hdr_row)

	for col_spec: Array in [
		["Equipe / Estanceiro", 1.5, HORIZONTAL_ALIGNMENT_LEFT],
		["Patrimônio Final", 1.1, HORIZONTAL_ALIGNMENT_RIGHT],
		["Escrituras", 0.7, HORIZONTAL_ALIGNMENT_RIGHT],
		["Aluguéis Recebidos", 1.1, HORIZONTAL_ALIGNMENT_RIGHT]
	]:
		var h_lbl: Label = Label.new()
		h_lbl.text = str(col_spec[0])
		h_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h_lbl.size_flags_stretch_ratio = float(col_spec[1])
		h_lbl.horizontal_alignment = int(col_spec[2]) as HorizontalAlignment
		if _bold_font != null:
			h_lbl.add_theme_font_override("font", _bold_font)
		h_lbl.add_theme_font_size_override("font_size", 11)
		h_lbl.add_theme_color_override("font_color", Color(UIStyleTokens.DS_ON_SURFACE_VARIANT))
		tbl_hdr_row.add_child(h_lbl)

	var tbl_scroll: ScrollContainer = ScrollContainer.new()
	tbl_scroll.custom_minimum_size = Vector2(0.0, 160.0)
	tbl_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tbl_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	tbl_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	table_vb.add_child(tbl_scroll)

	_victory_table_rows_box = VBoxContainer.new()
	_victory_table_rows_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_victory_table_rows_box.add_theme_constant_override("separation", 0)
	tbl_scroll.add_child(_victory_table_rows_box)

func _build_victory_podium_section(parent: VBoxContainer, is_mobile: bool) -> void:
	_victory_banner = PanelContainer.new()
	_victory_banner.clip_contents = true
	var banner_style: StyleBoxFlat = UIStyleTokens.make_panel_style(
		UIStyleTokens.DS_SURFACE_DIM if is_mobile else UIStyleTokens.DS_SURFACE_LOW,
		UIStyleTokens.DS_PRIMARY,
		10,
		1 if is_mobile else 2
	)
	banner_style.content_margin_left = 14.0 if is_mobile else 16.0
	banner_style.content_margin_right = 14.0 if is_mobile else 16.0
	banner_style.content_margin_top = 14.0 if is_mobile else 16.0
	banner_style.content_margin_bottom = 14.0 if is_mobile else 16.0
	_victory_banner.add_theme_stylebox_override("panel", banner_style)
	parent.add_child(_victory_banner)

	var podium_vb: VBoxContainer = VBoxContainer.new()
	podium_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	podium_vb.add_theme_constant_override("separation", 10)
	_victory_banner.add_child(podium_vb)

	var top_row: HBoxContainer = HBoxContainer.new()
	top_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_row.add_theme_constant_override("separation", 12)
	podium_vb.add_child(top_row)

	var frame_dim: float = 58.0 if is_mobile else 66.0
	_victory_pawn_frame = PanelContainer.new()
	_victory_pawn_frame.custom_minimum_size = Vector2(frame_dim, frame_dim)
	var frame_style: StyleBoxFlat = UIStyleTokens.make_panel_style(UIStyleTokens.DS_SURFACE, UIStyleTokens.DS_PRIMARY, 32, 2)
	frame_style.content_margin_left = 6.0
	frame_style.content_margin_right = 6.0
	frame_style.content_margin_top = 6.0
	frame_style.content_margin_bottom = 6.0
	_victory_pawn_frame.add_theme_stylebox_override("panel", frame_style)
	top_row.add_child(_victory_pawn_frame)

	_victory_pawn_tex = TextureRect.new()
	_victory_pawn_tex.custom_minimum_size = Vector2(frame_dim - 14.0, frame_dim - 14.0)
	_victory_pawn_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_victory_pawn_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_victory_pawn_frame.add_child(_victory_pawn_tex)

	var hdr_vb: VBoxContainer = VBoxContainer.new()
	hdr_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr_vb.add_theme_constant_override("separation", 2)
	top_row.add_child(hdr_vb)

	_victory_subtitle_label = Label.new()
	_victory_subtitle_label.text = "FIM DE PELEIA • 1 RODADA"
	_victory_subtitle_label.clip_text = true
	if _bold_font != null:
		_victory_subtitle_label.add_theme_font_override("font", _bold_font)
	_victory_subtitle_label.add_theme_font_size_override("font_size", 11)
	_victory_subtitle_label.add_theme_color_override("font_color", Color(UIStyleTokens.DS_PRIMARY))
	hdr_vb.add_child(_victory_subtitle_label)

	_victory_title_label = Label.new()
	_victory_title_label.text = "Campeão"
	_victory_title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if _bold_font != null:
		_victory_title_label.add_theme_font_override("font", _bold_font)
	_victory_title_label.add_theme_font_size_override("font_size", 24 if is_mobile else 26)
	_victory_title_label.add_theme_color_override("font_color", Color(UIStyleTokens.DS_ON_SURFACE))
	hdr_vb.add_child(_victory_title_label)

	_victory_net_worth_label = Label.new()
	_victory_net_worth_label.text = "P$ 0"
	if _bold_font != null:
		_victory_net_worth_label.add_theme_font_override("font", _bold_font)
	_victory_net_worth_label.add_theme_font_size_override("font_size", 18 if is_mobile else 19)
	_victory_net_worth_label.add_theme_color_override("font_color", Color(UIStyleTokens.DS_PRIMARY))
	hdr_vb.add_child(_victory_net_worth_label)

	_victory_pawn_name_label = Label.new()
	_victory_pawn_name_label.text = "Cuia de Chimarrão"
	_victory_pawn_name_label.clip_text = true
	_victory_pawn_name_label.add_theme_font_size_override("font_size", 11)
	_victory_pawn_name_label.add_theme_color_override("font_color", Color(UIStyleTokens.DS_ON_SURFACE_VARIANT))
	hdr_vb.add_child(_victory_pawn_name_label)

	_victory_podium_grid = GridContainer.new()
	_victory_podium_grid.columns = 3
	_victory_podium_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_victory_podium_grid.add_theme_constant_override("h_separation", 8)
	_victory_podium_grid.add_theme_constant_override("v_separation", 8)
	podium_vb.add_child(_victory_podium_grid)

	_victory_roles_box = VBoxContainer.new()
	_victory_roles_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_victory_roles_box.add_theme_constant_override("separation", 5)
	podium_vb.add_child(_victory_roles_box)

func _layout_victory_modal() -> void:
	if _victory_overlay == null or _victory_shell == null:
		return
	var is_mobile: bool = _is_mobile_victory_ui()
	if is_mobile != _victory_built_mobile or _victory_card == null:
		_rebuild_victory_card_for_profile(is_mobile)
		if not _last_victory_info.is_empty():
			_populate_victory_modal_data(_last_victory_info)
		return
	var vp_size: Vector2 = _get_effective_viewport_size()
	if vp_size.x < 320.0 or vp_size.y < 240.0:
		vp_size = Vector2(540.0, 960.0) if is_mobile else Vector2(1920.0, 1080.0)
	if is_mobile:
		_victory_card.anchor_left = 0.0
		_victory_card.anchor_right = 1.0
		_victory_card.anchor_top = 0.0
		_victory_card.anchor_bottom = 1.0
		_victory_card.offset_left = 0.0
		_victory_card.offset_right = 0.0
		_victory_card.offset_top = 0.0
		_victory_card.offset_bottom = 0.0
		_victory_card.custom_minimum_size = vp_size
		if _victory_graph != null:
			_victory_graph.custom_minimum_size = Vector2(0.0, 320.0)
	else:
		var card_w: float = minf(1380.0, maxf(680.0, vp_size.x - 48.0))
		var card_h: float = minf(820.0, maxf(500.0, vp_size.y - 48.0))
		_victory_card.anchor_left = 0.5
		_victory_card.anchor_right = 0.5
		_victory_card.anchor_top = 0.5
		_victory_card.anchor_bottom = 0.5
		_victory_card.offset_left = -card_w * 0.5
		_victory_card.offset_right = card_w * 0.5
		_victory_card.offset_top = -card_h * 0.5
		_victory_card.offset_bottom = card_h * 0.5
		_victory_card.custom_minimum_size = Vector2(card_w, card_h)
		if _victory_graph != null:
			_victory_graph.custom_minimum_size = Vector2(0.0, clampf(card_h * 0.45, 290.0, 390.0))

func _add_victory_stat_row(k_text: String, v_text: String, v_color: Color = Color("#F2F7F4"), big: bool = false) -> void:
	if _victory_stats_box == null:
		return
	var row: HBoxContainer = HBoxContainer.new()
	var k_lbl: Label = Label.new()
	k_lbl.text = k_text
	k_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	k_lbl.add_theme_font_size_override("font_size", _fs(13.0))
	k_lbl.add_theme_color_override("font_color", Color("#B7C9BE"))
	row.add_child(k_lbl)

	var v_lbl: Label = Label.new()
	v_lbl.text = v_text
	v_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	if _bold_font != null and big:
		v_lbl.add_theme_font_override("font", _bold_font)
	v_lbl.add_theme_font_size_override("font_size", _fs(16.0 if big else 13.0))
	v_lbl.add_theme_color_override("font_color", v_color)
	row.add_child(v_lbl)
	_victory_stats_box.add_child(row)

func _dict_lookup_int_or_str(dict: Dictionary, key_int: int, default_val: Variant = 0) -> Variant:
	if dict.has(key_int):
		return dict[key_int]
	var key_str: String = str(key_int)
	if dict.has(key_str):
		return dict[key_str]
	return default_val

func _build_victory_rankings_list(info: Dictionary, analytics: Dictionary) -> Array[Dictionary]:
	var is_team: bool = bool(analytics.get("is_team_mode", false)) or str(info.get("team_name", "")) != ""
	var raw_players_meta: Variant = analytics.get("players_meta", [])
	var players_meta: Array[Dictionary] = []
	if raw_players_meta is Array:
		for pm_v: Variant in (raw_players_meta as Array):
			if pm_v is Dictionary:
				players_meta.append(pm_v as Dictionary)

	var rent_by_team: Dictionary[String, int] = {}
	for pm: Dictionary in players_meta:
		var t_name: String = str(pm.get("team_name", "")).strip_edges()
		if t_name != "":
			rent_by_team[t_name] = int(rent_by_team.get(t_name, 0)) + int(pm.get("rent_collected", 0))

	var rows: Array[Dictionary] = []
	var raw_tr: Variant = info.get("team_rankings", [])
	if is_team and raw_tr is Array and not (raw_tr as Array).is_empty():
		for tr_v: Variant in (raw_tr as Array):
			if not (tr_v is Dictionary):
				continue
			var tr: Dictionary = tr_v as Dictionary
			var tr_name: String = str(tr.get("team_name", "Equipe"))
			rows.append({
				"label": tr_name,
				"net_worth": int(tr.get("net_worth", 0)),
				"properties_count": int(tr.get("properties_count", 0)),
				"rent_collected": int(rent_by_team.get(tr_name, 0)),
				"alive": bool(tr.get("alive", true)),
				"color_hex": str(tr.get("team_color_hex", "#D4A017"))
			})
		return rows

	if not players_meta.is_empty():
		var sorted_pm: Array[Dictionary] = players_meta.duplicate()
		sorted_pm.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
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
		for pm: Dictionary in sorted_pm:
			rows.append({
				"label": str(pm.get("name", "Estanceiro")),
				"net_worth": int(pm.get("net_worth", 0)),
				"properties_count": int(pm.get("properties_count", 0)),
				"rent_collected": int(pm.get("rent_collected", 0)),
				"alive": not bool(pm.get("bankrupt", false)),
				"color_hex": str(pm.get("color_hex", "#D4A017"))
			})
		return rows

	var fallback_name: String = str(info.get("name", "Campeão"))
	if bool(info.get("is_bot", false)) and not fallback_name.ends_with("[BOT]"):
		fallback_name = "%s [BOT]" % fallback_name
	rows.append({
		"label": ("Equipe %s" % str(info.get("team_name", ""))) if str(info.get("team_name", "")) != "" else fallback_name,
		"net_worth": int(info.get("net_worth", info.get("money", 0))),
		"properties_count": int(info.get("properties_count", 0)),
		"rent_collected": 0,
		"alive": true,
		"color_hex": str(info.get("color_hex", "#D4A017"))
	})
	return rows

func _build_causos_cards_data(analytics: Dictionary) -> Array[Dictionary]:
	var causos: Dictionary = analytics.get("causos", {}) as Dictionary
	var raw_players_meta: Variant = analytics.get("players_meta", [])
	var name_by_id: Dictionary[int, String] = {}
	if raw_players_meta is Array:
		for pm_v: Variant in (raw_players_meta as Array):
			if pm_v is Dictionary:
				var pm: Dictionary = pm_v as Dictionary
				name_by_id[int(pm.get("id", -1))] = str(pm.get("name", "Estanceiro"))

	# 1. Rei do Pedágio
	var hr: Dictionary = causos.get("highest_rent", {}) as Dictionary
	var hr_amt: int = int(hr.get("amount", 0))
	var hr_text: String = "Nenhum aluguel pesado foi cobrado nesta peleia."
	if hr_amt > 0:
		var hr_tile: String = str(hr.get("tile_name", "")).strip_edges()
		var hr_payer: String = str(hr.get("payer_name", "")).strip_edges()
		var hr_recv: String = str(hr.get("receiver_name", "")).strip_edges()
		var loc_part: String = " em %s" % hr_tile if hr_tile != "" else ""
		var actor_part: String = " (%s -> %s)" % [hr_payer if hr_payer != "" else "Inquilino", hr_recv if hr_recv != "" else "Dono"]
		hr_text = "Maior aluguel único: %s%s%s." % [UIStyleTokens.format_pila(hr_amt), loc_part, actor_part]

	# 2. Zebra dos Dados
	var dice_stats: Dictionary = causos.get("dice_stats", {}) as Dictionary
	var total_rolls: int = 0
	var zero_sums: Array[String] = []
	var rare_sum: int = 2
	var rare_cnt: int = 999999
	for d_sum: int in range(2, 13):
		var cnt: int = int(_dict_lookup_int_or_str(dice_stats, d_sum, 0))
		total_rolls += cnt
		if cnt == 0:
			zero_sums.append(str(d_sum))
		if cnt < rare_cnt:
			rare_cnt = cnt
			rare_sum = d_sum
	var dice_text: String = "Dados ainda não rolaram nesta mesa."
	if total_rolls > 0:
		if not zero_sums.is_empty():
			var shown_zeros: String = ", ".join(zero_sums.slice(0, 3))
			dice_text = "Soma %s não saiu nenhuma vez em %d jogada%s." % [shown_zeros, total_rolls, "" if total_rolls == 1 else "s"]
		else:
			dice_text = "Soma mais rara: %d (%d vez%s em %d jogadas)." % [rare_sum, rare_cnt, "" if rare_cnt == 1 else "es", total_rolls]

	# 3. Fôlego do Pampa
	var lowest_map: Dictionary = causos.get("lowest_cash_recovered", {}) as Dictionary
	var lowest_rounds: Dictionary = causos.get("lowest_cash_rounds", {}) as Dictionary
	var best_low_pid: int = -1
	var best_low_cash: int = 999999999
	for k_v: Variant in lowest_map.keys():
		var k_str: String = str(k_v).strip_edges()
		if not k_str.is_valid_int():
			continue
		var pid: int = int(k_str)
		var val: int = int(lowest_map[k_v])
		if val < best_low_cash:
			best_low_cash = val
			best_low_pid = pid
	var folego_text: String = "Nenhum sobrevivente precisou remar no aperto."
	if best_low_pid >= 0:
		var p_name: String = str(name_by_id.get(best_low_pid, "Estanceiro %d" % (best_low_pid + 1)))
		var r_num: int = int(_dict_lookup_int_or_str(lowest_rounds, best_low_pid, 0))
		var r_suffix: String = " na R%d" % r_num if r_num > 0 else ""
		folego_text = "%s recuperou após saldo de %s%s." % [p_name, UIStyleTokens.format_pila(best_low_cash), r_suffix]

	# 4. Sócio do Banco
	var mort_map: Dictionary = causos.get("mortgage_interest", {}) as Dictionary
	var best_mort_pid: int = -1
	var best_mort_val: int = 0
	for k_v: Variant in mort_map.keys():
		var k_str: String = str(k_v).strip_edges()
		if not k_str.is_valid_int():
			continue
		var pid: int = int(k_str)
		var val: int = int(mort_map[k_v])
		if val > best_mort_val:
			best_mort_val = val
			best_mort_pid = pid
	var socio_text: String = "Ninguém pagou juros de hipoteca ao Banco."
	if best_mort_pid >= 0 and best_mort_val > 0:
		var m_name: String = str(name_by_id.get(best_mort_pid, "Estanceiro %d" % (best_mort_pid + 1)))
		socio_text = "%s pagou %s em juros de desipoteca." % [m_name, UIStyleTokens.format_pila(best_mort_val)]

	return [
		{ "title": "Rei do Pedágio", "desc": hr_text },
		{ "title": "Zebra dos Dados", "desc": dice_text },
		{ "title": "Fôlego do Pampa", "desc": folego_text },
		{ "title": "Sócio do Banco", "desc": socio_text }
	]

func _make_causo_card(title_text: String, desc_text: String) -> PanelContainer:
	var card: PanelContainer = PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var st: StyleBoxFlat = UIStyleTokens.make_panel_style(UIStyleTokens.DS_SURFACE_CONTAINER, UIStyleTokens.DS_OUTLINE, 8, 1)
	st.content_margin_left = 11.0
	st.content_margin_right = 11.0
	st.content_margin_top = 9.0
	st.content_margin_bottom = 9.0
	card.add_theme_stylebox_override("panel", st)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 3)
	card.add_child(vb)

	var t_lbl: Label = Label.new()
	t_lbl.text = title_text
	if _bold_font != null:
		t_lbl.add_theme_font_override("font", _bold_font)
	t_lbl.add_theme_font_size_override("font_size", 13)
	t_lbl.add_theme_color_override("font_color", Color(UIStyleTokens.DS_PRIMARY))
	vb.add_child(t_lbl)

	var d_lbl: Label = Label.new()
	d_lbl.text = desc_text
	d_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d_lbl.add_theme_font_size_override("font_size", 12)
	d_lbl.add_theme_color_override("font_color", Color(UIStyleTokens.DS_ON_SURFACE_VARIANT))
	vb.add_child(d_lbl)
	return card

func show_victory_modal(info: Dictionary) -> void:
	if _victory_overlay == null:
		return
	hide_deed_modal()
	hide_trade_modal()
	hide_pause_modal()
	hide_help_modal()

	_last_victory_info = info.duplicate(true)
	var raw_analytics: Variant = info.get("analytics", {})
	_last_victory_analytics = (raw_analytics as Dictionary).duplicate(true) if raw_analytics is Dictionary else {}

	var is_mobile: bool = _is_mobile_victory_ui()
	if is_mobile != _victory_built_mobile or _victory_card == null:
		_rebuild_victory_card_for_profile(is_mobile)

	_populate_victory_modal_data(_last_victory_info)
	_layout_victory_modal()
	_victory_overlay.visible = true
	_victory_overlay.move_to_front()

func _populate_victory_modal_data(info: Dictionary) -> void:
	var analytics: Dictionary = _last_victory_analytics
	var is_mobile: bool = _victory_built_mobile

	var winner_name: String = str(info.get("name", "Campeão"))
	var is_bot: bool = bool(info.get("is_bot", false))
	var team_name: String = str(info.get("team_name", "")).strip_edges()
	var display_name: String = ("Equipe %s Campeã" % team_name) if team_name != "" else ("%s [BOT]" % winner_name if is_bot else winner_name)
	var rounds_played: int = maxi(1, int(info.get("rounds_played", analytics.get("rounds_total", 1))))
	var victory_reason: String = str(info.get("victory_reason", "")).strip_edges()
	var net_worth: int = int(info.get("net_worth", info.get("money", 0)))
	var winner_color: Color = info.get("color", Color(UIStyleTokens.DS_PRIMARY)) as Color
	var pawn_id: String = str(info.get("pawn_id", "cuia"))
	var pawn_name: String = str(info.get("pawn_name", "Cuia de Chimarrão"))
	var pawn_code: String = str(info.get("pawn_code", ""))

	if _victory_subtitle_label != null:
		var reason_part: String = " • %s" % victory_reason if victory_reason != "" else ""
		_victory_subtitle_label.text = "FIM DE PELEIA • %d RODADA%s%s" % [rounds_played, "" if rounds_played == 1 else "S", reason_part]
	if _victory_title_label != null:
		_victory_title_label.text = display_name
	if _victory_net_worth_label != null:
		var nw_suffix: String = "" if is_mobile else " Patrimônio Consolidado"
		_victory_net_worth_label.text = "%s%s" % [UIStyleTokens.format_pila(net_worth), nw_suffix]

	if _victory_pawn_frame != null:
		var f_style: StyleBoxFlat = UIStyleTokens.make_panel_style(UIStyleTokens.DS_SURFACE, UIStyleTokens.DS_PRIMARY, 32, 2)
		f_style.border_color = winner_color
		f_style.content_margin_left = 6.0
		f_style.content_margin_right = 6.0
		f_style.content_margin_top = 6.0
		f_style.content_margin_bottom = 6.0
		_victory_pawn_frame.add_theme_stylebox_override("panel", f_style)
	if _victory_pawn_tex != null:
		var pawn_tex: Texture2D = _try_load_pawn_art(pawn_id)
		_victory_pawn_tex.texture = pawn_tex if pawn_tex != null else _brand_emblem_tex
		_victory_pawn_tex.visible = (_victory_pawn_tex.texture != null)
	if _victory_pawn_name_label != null:
		_victory_pawn_name_label.text = "%s [%s]" % [pawn_name, pawn_code] if pawn_code != "" else pawn_name

	# Pódio 1º / 2º / 3º
	var rankings: Array[Dictionary] = _build_victory_rankings_list(info, analytics)
	if _victory_podium_grid != null:
		_clear_control_children(_victory_podium_grid)
		var top_n: int = mini(3, rankings.size())
		_victory_podium_grid.columns = maxi(1, top_n)
		for idx: int in range(top_n):
			var r_item: Dictionary = rankings[idx]
			var is_first: bool = (idx == 0)
			var p_card: PanelContainer = PanelContainer.new()
			p_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var p_style: StyleBoxFlat = UIStyleTokens.make_panel_style(
				UIStyleTokens.DS_SURFACE_HIGH if is_first else UIStyleTokens.DS_SURFACE_CONTAINER,
				UIStyleTokens.DS_PRIMARY if is_first else UIStyleTokens.DS_OUTLINE,
				6,
				2 if is_first else 1
			)
			p_style.content_margin_left = 8.0
			p_style.content_margin_right = 8.0
			p_style.content_margin_top = 6.0
			p_style.content_margin_bottom = 6.0
			p_card.add_theme_stylebox_override("panel", p_style)

			var p_vb: VBoxContainer = VBoxContainer.new()
			p_vb.add_theme_constant_override("separation", 2)
			p_card.add_child(p_vb)

			var rank_lbl: Label = Label.new()
			rank_lbl.text = "%dº LUGAR" % (idx + 1)
			if _bold_font != null:
				rank_lbl.add_theme_font_override("font", _bold_font)
			rank_lbl.add_theme_font_size_override("font_size", 10)
			rank_lbl.add_theme_color_override("font_color", Color(UIStyleTokens.DS_PRIMARY if is_first else UIStyleTokens.DS_ON_SURFACE_VARIANT))
			p_vb.add_child(rank_lbl)

			var name_lbl: Label = Label.new()
			name_lbl.text = str(r_item.get("label", ""))
			name_lbl.clip_text = true
			if _bold_font != null:
				name_lbl.add_theme_font_override("font", _bold_font)
			name_lbl.add_theme_font_size_override("font_size", 12)
			name_lbl.add_theme_color_override("font_color", Color(UIStyleTokens.DS_ON_SURFACE))
			p_vb.add_child(name_lbl)

			var nw_lbl: Label = Label.new()
			nw_lbl.text = UIStyleTokens.format_pila(int(r_item.get("net_worth", 0)))
			nw_lbl.add_theme_font_size_override("font_size", 12)
			nw_lbl.add_theme_color_override("font_color", Color(UIStyleTokens.DS_PRIMARY if is_first else UIStyleTokens.DS_ON_SURFACE_VARIANT))
			p_vb.add_child(nw_lbl)
			_victory_podium_grid.add_child(p_card)

	# Papéis Complementares (team_roles)
	if _victory_roles_box != null:
		_clear_control_children(_victory_roles_box)
		var team_roles: Dictionary = analytics.get("team_roles", {}) as Dictionary
		var raw_pm: Variant = analytics.get("players_meta", [])
		var pm_list: Array[Dictionary] = []
		if raw_pm is Array:
			for pm_v: Variant in (raw_pm as Array):
				if pm_v is Dictionary:
					pm_list.append(pm_v as Dictionary)
		if not team_roles.is_empty() and not pm_list.is_empty():
			var roles_flow: HFlowContainer = HFlowContainer.new()
			roles_flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			roles_flow.add_theme_constant_override("h_separation", 6)
			roles_flow.add_theme_constant_override("v_separation", 6)
			_victory_roles_box.add_child(roles_flow)
			for pm: Dictionary in pm_list:
				var pid: int = int(pm.get("id", -1))
				var role_str: String = str(team_roles.get("p%d" % pid, "")).strip_edges()
				if role_str == "":
					continue
				var badge: PanelContainer = PanelContainer.new()
				var b_style: StyleBoxFlat = UIStyleTokens.make_panel_style(UIStyleTokens.DS_SURFACE_CONTAINER, UIStyleTokens.DS_OUTLINE, 6, 1)
				b_style.content_margin_left = 8.0
				b_style.content_margin_right = 8.0
				b_style.content_margin_top = 4.0
				b_style.content_margin_bottom = 4.0
				badge.add_theme_stylebox_override("panel", b_style)

				var b_hb: HBoxContainer = HBoxContainer.new()
				b_hb.add_theme_constant_override("separation", 6)
				badge.add_child(b_hb)

				var p_icon_tex: Texture2D = _try_load_pawn_art(str(pm.get("pawn_id", "cuia")))
				if p_icon_tex != null:
					var ic: TextureRect = TextureRect.new()
					ic.custom_minimum_size = Vector2(18.0, 18.0)
					ic.texture = p_icon_tex
					ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
					ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
					b_hb.add_child(ic)

				var b_lbl: Label = Label.new()
				b_lbl.text = "%s: %s" % [str(pm.get("name", "Estanceiro")), role_str]
				b_lbl.add_theme_font_size_override("font_size", 11)
				b_lbl.add_theme_color_override("font_color", Color(UIStyleTokens.DS_ON_SURFACE))
				b_hb.add_child(b_lbl)
				roles_flow.add_child(badge)

	# Gráfico Patrimonial
	if _victory_graph != null and _victory_graph.has_method("set_analytics_data"):
		_victory_graph.call("set_analytics_data", analytics, is_mobile)

	# Causos da Partida + Oráculo da Rodada
	if _victory_causos_grid != null:
		_clear_control_children(_victory_causos_grid)
		var causos_cards: Array[Dictionary] = _build_causos_cards_data(analytics)
		for cc: Dictionary in causos_cards:
			_victory_causos_grid.add_child(_make_causo_card(str(cc["title"]), str(cc["desc"])))
		if _oracle_points > 0 or _oracle_guesses > 0:
			var oracle_card: PanelContainer = _make_causo_card(
				"Oráculo da Rodada",
				"%d Pontos de Chimarrão (%d/%d acertos)" % [_oracle_points, _oracle_hits, _oracle_guesses]
			)
			var o_st: StyleBoxFlat = UIStyleTokens.make_panel_style("#4A2840", UIStyleTokens.DS_PRIMARY, 8, 2)
			o_st.content_margin_left = 11.0
			o_st.content_margin_right = 11.0
			o_st.content_margin_top = 9.0
			o_st.content_margin_bottom = 9.0
			oracle_card.add_theme_stylebox_override("panel", o_st)
			_victory_causos_grid.add_child(oracle_card)

	# Destaques da Partida (match_awards)
	if _victory_awards_box != null:
		_clear_control_children(_victory_awards_box)
		var raw_awards: Variant = info.get("match_awards", [])
		if raw_awards is Array and not (raw_awards as Array).is_empty():
			for aw_v: Variant in (raw_awards as Array):
				if not (aw_v is Dictionary):
					continue
				var aw: Dictionary = aw_v as Dictionary
				var aw_panel: PanelContainer = PanelContainer.new()
				var aw_st: StyleBoxFlat = UIStyleTokens.make_panel_style(UIStyleTokens.DS_SURFACE_DIM, UIStyleTokens.DS_OUTLINE, 6, 1)
				aw_st.content_margin_left = 10.0
				aw_st.content_margin_right = 10.0
				aw_st.content_margin_top = 5.0
				aw_st.content_margin_bottom = 5.0
				aw_panel.add_theme_stylebox_override("panel", aw_st)
				var aw_lbl: Label = Label.new()
				aw_lbl.text = "Destaque • %s: %s (%s)" % [str(aw.get("title", "")), str(aw.get("player_name", "")), str(aw.get("value_text", ""))]
				aw_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				aw_lbl.add_theme_font_size_override("font_size", 11)
				aw_lbl.add_theme_color_override("font_color", Color(UIStyleTokens.DS_PRIMARY))
				aw_panel.add_child(aw_lbl)
				_victory_awards_box.add_child(aw_panel)

	# Tabela Comparativa (Desktop)
	if _victory_table_rows_box != null:
		_clear_control_children(_victory_table_rows_box)
		for idx: int in range(rankings.size()):
			var r_item: Dictionary = rankings[idx]
			var is_first: bool = (idx == 0)
			var row_panel: PanelContainer = PanelContainer.new()
			var r_st: StyleBoxFlat = UIStyleTokens.make_panel_style(
				UIStyleTokens.DS_SURFACE_HIGH if is_first else UIStyleTokens.DS_SURFACE_CONTAINER,
				UIStyleTokens.DS_OUTLINE,
				0,
				0
			)
			r_st.border_width_bottom = 1
			r_st.content_margin_left = 12.0
			r_st.content_margin_right = 12.0
			r_st.content_margin_top = 7.0
			r_st.content_margin_bottom = 7.0
			row_panel.add_theme_stylebox_override("panel", r_st)

			var row_hb: HBoxContainer = HBoxContainer.new()
			row_hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row_hb.add_theme_constant_override("separation", 8)
			row_panel.add_child(row_hb)

			var c_name: Label = Label.new()
			var alive_tag: String = "" if bool(r_item.get("alive", true)) else " (Falido)"
			c_name.text = "%dº %s%s" % [idx + 1, str(r_item.get("label", "")), alive_tag]
			c_name.clip_text = true
			c_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			c_name.size_flags_stretch_ratio = 1.5
			if _bold_font != null:
				c_name.add_theme_font_override("font", _bold_font)
			c_name.add_theme_font_size_override("font_size", 12)
			c_name.add_theme_color_override("font_color", Color(UIStyleTokens.DS_ON_SURFACE))
			row_hb.add_child(c_name)

			var c_nw: Label = Label.new()
			c_nw.text = UIStyleTokens.format_pila(int(r_item.get("net_worth", 0)))
			c_nw.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			c_nw.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			c_nw.size_flags_stretch_ratio = 1.1
			c_nw.add_theme_font_size_override("font_size", 12)
			c_nw.add_theme_color_override("font_color", Color(UIStyleTokens.DS_PRIMARY if is_first else UIStyleTokens.DS_ON_SURFACE))
			row_hb.add_child(c_nw)

			var c_props: Label = Label.new()
			c_props.text = str(int(r_item.get("properties_count", 0)))
			c_props.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			c_props.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			c_props.size_flags_stretch_ratio = 0.7
			c_props.add_theme_font_size_override("font_size", 12)
			c_props.add_theme_color_override("font_color", Color(UIStyleTokens.DS_ON_SURFACE))
			row_hb.add_child(c_props)

			var c_rent: Label = Label.new()
			c_rent.text = UIStyleTokens.format_pila(int(r_item.get("rent_collected", 0)))
			c_rent.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			c_rent.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			c_rent.size_flags_stretch_ratio = 1.1
			c_rent.add_theme_font_size_override("font_size", 12)
			c_rent.add_theme_color_override("font_color", Color(UIStyleTokens.DS_ON_SURFACE_VARIANT))
			row_hb.add_child(c_rent)

			_victory_table_rows_box.add_child(row_panel)

	if _victory_replay_btn != null:
		_victory_replay_btn.visible = (not _net_is_online) or _net_is_host
		_victory_replay_btn.disabled = _net_is_online and not _net_is_host
	if is_mobile and _victory_scroll != null:
		UIStyleTokens.configure_touch_scroll(_victory_scroll)

func _export_victory_poster_png() -> String:
	return await export_victory_poster_png()

func export_victory_poster_png() -> String:
	var out_path: String = "user://share_match.png"
	if _victory_export_busy:
		return out_path
	_victory_export_busy = true

	var vp: SubViewport = SubViewport.new()
	vp.size = Vector2i(540, 960)
	vp.transparent_bg = false
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	vp.render_target_clear_mode = SubViewport.CLEAR_MODE_ALWAYS

	var poster_root: Control = Control.new()
	poster_root.custom_minimum_size = Vector2(540.0, 960.0)
	poster_root.size = Vector2(540.0, 960.0)
	vp.add_child(poster_root)

	var bg: ColorRect = ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = Color("#132519")
	poster_root.add_child(bg)

	var margin: MarginContainer = MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 18)
	margin.add_theme_constant_override("margin_right", 18)
	margin.add_theme_constant_override("margin_top", 18)
	margin.add_theme_constant_override("margin_bottom", 18)
	poster_root.add_child(margin)

	var poster_vb: VBoxContainer = VBoxContainer.new()
	poster_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	poster_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	poster_vb.add_theme_constant_override("separation", 12)
	margin.add_child(poster_vb)

	# Cabeçalho Magnata do Pampa
	var hdr_panel: PanelContainer = PanelContainer.new()
	var hdr_st: StyleBoxFlat = UIStyleTokens.make_panel_style("#1A1412", "#D4A017", 10, 2)
	hdr_st.content_margin_left = 12.0
	hdr_st.content_margin_right = 12.0
	hdr_st.content_margin_top = 10.0
	hdr_st.content_margin_bottom = 10.0
	hdr_panel.add_theme_stylebox_override("panel", hdr_st)
	poster_vb.add_child(hdr_panel)

	var hdr_hb: HBoxContainer = HBoxContainer.new()
	hdr_hb.add_theme_constant_override("separation", 10)
	hdr_panel.add_child(hdr_hb)

	if _brand_emblem_tex != null:
		var emb: TextureRect = TextureRect.new()
		emb.custom_minimum_size = Vector2(40.0, 40.0)
		emb.texture = _brand_emblem_tex
		emb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		emb.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		hdr_hb.add_child(emb)

	var hdr_titles: VBoxContainer = VBoxContainer.new()
	hdr_titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr_titles.add_theme_constant_override("separation", 1)
	hdr_hb.add_child(hdr_titles)

	var brand_lbl: Label = Label.new()
	brand_lbl.text = "MAGNATA DO PAMPA"
	if _bold_font != null:
		brand_lbl.add_theme_font_override("font", _bold_font)
	brand_lbl.add_theme_font_size_override("font_size", 16)
	brand_lbl.add_theme_color_override("font_color", Color("#D4A017"))
	hdr_titles.add_child(brand_lbl)

	var rounds_total: int = maxi(1, int(_last_victory_info.get("rounds_played", _last_victory_analytics.get("rounds_total", 1))))
	var sub_lbl: Label = Label.new()
	sub_lbl.text = "RESUMO OFICIAL DA PELEIA • %d RODADAS" % rounds_total
	sub_lbl.add_theme_font_size_override("font_size", 11)
	sub_lbl.add_theme_color_override("font_color", Color("#B6CCBA"))
	hdr_titles.add_child(sub_lbl)

	# Pódio do Pôster
	var pod_panel: PanelContainer = PanelContainer.new()
	var pod_st: StyleBoxFlat = UIStyleTokens.make_panel_style("#1E2D22", "#D4A017", 10, 1)
	pod_st.content_margin_left = 12.0
	pod_st.content_margin_right = 12.0
	pod_st.content_margin_top = 10.0
	pod_st.content_margin_bottom = 10.0
	pod_panel.add_theme_stylebox_override("panel", pod_st)
	poster_vb.add_child(pod_panel)

	var pod_vb: VBoxContainer = VBoxContainer.new()
	pod_vb.add_theme_constant_override("separation", 8)
	pod_panel.add_child(pod_vb)

	var pod_top: HBoxContainer = HBoxContainer.new()
	pod_top.add_theme_constant_override("separation", 10)
	pod_vb.add_child(pod_top)

	var p_tex: Texture2D = _try_load_pawn_art(str(_last_victory_info.get("pawn_id", "cuia")))
	if p_tex != null:
		var p_img: TextureRect = TextureRect.new()
		p_img.custom_minimum_size = Vector2(52.0, 52.0)
		p_img.texture = p_tex
		p_img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		p_img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pod_top.add_child(p_img)

	var win_vb: VBoxContainer = VBoxContainer.new()
	win_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	win_vb.add_theme_constant_override("separation", 2)
	pod_top.add_child(win_vb)

	var w_team: String = str(_last_victory_info.get("team_name", "")).strip_edges()
	var w_name: String = str(_last_victory_info.get("name", "Campeão"))
	var w_is_bot: bool = bool(_last_victory_info.get("is_bot", false))
	var w_disp: String = ("Equipe %s Campeã" % w_team) if w_team != "" else ("%s [BOT]" % w_name if w_is_bot else w_name)

	var w_lbl: Label = Label.new()
	w_lbl.text = w_disp
	w_lbl.clip_text = true
	if _bold_font != null:
		w_lbl.add_theme_font_override("font", _bold_font)
	w_lbl.add_theme_font_size_override("font_size", 21)
	w_lbl.add_theme_color_override("font_color", Color("#EAEAEA"))
	win_vb.add_child(w_lbl)

	var w_nw: int = int(_last_victory_info.get("net_worth", _last_victory_info.get("money", 0)))
	var w_nw_lbl: Label = Label.new()
	w_nw_lbl.text = "%s Patrimônio Final" % UIStyleTokens.format_pila(w_nw)
	if _bold_font != null:
		w_nw_lbl.add_theme_font_override("font", _bold_font)
	w_nw_lbl.add_theme_font_size_override("font_size", 14)
	w_nw_lbl.add_theme_color_override("font_color", Color("#D4A017"))
	win_vb.add_child(w_nw_lbl)

	var poster_ranks: Array[Dictionary] = _build_victory_rankings_list(_last_victory_info, _last_victory_analytics)
	var pod_grid: GridContainer = GridContainer.new()
	pod_grid.columns = maxi(1, mini(3, poster_ranks.size()))
	pod_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pod_grid.add_theme_constant_override("h_separation", 6)
	pod_vb.add_child(pod_grid)
	for i: int in range(mini(3, poster_ranks.size())):
		var pr: Dictionary = poster_ranks[i]
		var pc: PanelContainer = PanelContainer.new()
		pc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var pst: StyleBoxFlat = UIStyleTokens.make_panel_style("#223428" if i == 0 else "#24201E", "#D4A017" if i == 0 else "#3A4D3E", 6, 1)
		pst.content_margin_left = 6.0
		pst.content_margin_right = 6.0
		pst.content_margin_top = 4.0
		pst.content_margin_bottom = 4.0
		pc.add_theme_stylebox_override("panel", pst)
		var pl: Label = Label.new()
		pl.text = "%dº %s\n%s" % [i + 1, str(pr["label"]), UIStyleTokens.format_pila(int(pr["net_worth"]))]
		pl.clip_text = true
		pl.add_theme_font_size_override("font_size", 10)
		pl.add_theme_color_override("font_color", Color("#EAEAEA"))
		pc.add_child(pl)
		pod_grid.add_child(pc)

	# Gráfico Patrimonial no Pôster
	var poster_graph_panel: PanelContainer = PanelContainer.new()
	var pg_st: StyleBoxFlat = UIStyleTokens.make_panel_style("#1E2D22", "#3A4D3E", 10, 1)
	pg_st.content_margin_left = 10.0
	pg_st.content_margin_right = 10.0
	pg_st.content_margin_top = 10.0
	pg_st.content_margin_bottom = 10.0
	poster_graph_panel.add_theme_stylebox_override("panel", pg_st)
	poster_vb.add_child(poster_graph_panel)

	var poster_graph: Control = NetWorthGraphClass.new()
	poster_graph.custom_minimum_size = Vector2(484.0, 320.0)
	poster_graph.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	poster_graph_panel.add_child(poster_graph)
	poster_graph.call("set_analytics_data", _last_victory_analytics, true)
	if _victory_graph != null and _victory_graph.has_method("get_view_mode"):
		poster_graph.call("set_view_mode", str(_victory_graph.call("get_view_mode")))
		poster_graph.call("set_scrub_index", int(_victory_graph.call("get_scrub_index")))

	# 4 Cards de Causos no Pôster
	var poster_causos: GridContainer = GridContainer.new()
	poster_causos.columns = 2
	poster_causos.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	poster_causos.size_flags_vertical = Control.SIZE_EXPAND_FILL
	poster_causos.add_theme_constant_override("h_separation", 8)
	poster_causos.add_theme_constant_override("v_separation", 8)
	poster_vb.add_child(poster_causos)
	for cc: Dictionary in _build_causos_cards_data(_last_victory_analytics):
		poster_causos.add_child(_make_causo_card(str(cc["title"]), str(cc["desc"])))

	var foot_lbl: Label = Label.new()
	foot_lbl.text = "Magnata do Pampa • Estância & Pampa"
	foot_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	foot_lbl.add_theme_font_size_override("font_size", 11)
	foot_lbl.add_theme_color_override("font_color", Color("#B6CCBA"))
	poster_vb.add_child(foot_lbl)

	add_child(vp)
	var tree: SceneTree = get_tree()
	if tree != null:
		await tree.process_frame
		if DisplayServer.get_name() != "headless":
			vp.render_target_update_mode = SubViewport.UPDATE_ONCE
			await RenderingServer.frame_post_draw
		else:
			await tree.process_frame

	var img: Image = null
	if DisplayServer.get_name() != "headless":
		var vp_tex: ViewportTexture = vp.get_texture()
		if vp_tex != null:
			img = vp_tex.get_image()
	if img == null or img.is_empty():
		img = Image.create(540, 960, false, Image.FORMAT_RGB8)
		img.fill(Color("#132519"))
	else:
		img.convert(Image.FORMAT_RGB8)

	var user_dir_abs: String = ProjectSettings.globalize_path("user://")
	if user_dir_abs != "":
		DirAccess.make_dir_recursive_absolute(user_dir_abs)
	img.save_png(out_path)
	vp.queue_free()
	_victory_export_busy = false

	_show_victory_toast("📸 Resumo da partida salvo com sucesso!")
	show_event_toast("Pôster Salvo!", "📸 Resumo da partida salvo com sucesso!", "positive")
	return out_path

func hide_victory_modal() -> void:
	if _victory_overlay != null:
		_victory_overlay.visible = false
	if _victory_toast_panel != null:
		_victory_toast_panel.visible = false

# 6. Modal Dedicado de Carta de Sorte ou Azar (Automático ou Manual Configurável)
func _build_chance_card_modal() -> void:
	_chance_overlay = _create_modal_backdrop(Callable())

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_chance_overlay.add_child(center)

	_chance_card = PanelContainer.new()
	_chance_card.custom_minimum_size = Vector2(600.0 if _is_touch_mode else 540.0, 0.0)
	var card_style: StyleBoxFlat = _make_panel_style("#141F19", "#F5CA5C", 18, 2)
	card_style.shadow_size = 26
	card_style.shadow_color = Color(0.0, 0.0, 0.0, 0.65)
	_chance_card.add_theme_stylebox_override("panel", card_style)
	center.add_child(_chance_card)

	var card_vbox: VBoxContainer = VBoxContainer.new()
	card_vbox.add_theme_constant_override("separation", 0)
	_chance_card.add_child(card_vbox)

	var banner: PanelContainer = PanelContainer.new()
	var banner_style: StyleBoxFlat = StyleBoxFlat.new()
	banner_style.bg_color = Color("#C99A2E")
	banner_style.corner_radius_top_left = 16
	banner_style.corner_radius_top_right = 16
	banner.add_theme_stylebox_override("panel", banner_style)
	card_vbox.add_child(banner)

	var b_margin: MarginContainer = MarginContainer.new()
	b_margin.add_theme_constant_override("margin_left", 24)
	b_margin.add_theme_constant_override("margin_right", 24)
	b_margin.add_theme_constant_override("margin_top", 16)
	b_margin.add_theme_constant_override("margin_bottom", 14)
	banner.add_child(b_margin)

	var b_vbox: VBoxContainer = VBoxContainer.new()
	b_vbox.add_theme_constant_override("separation", 3)
	b_margin.add_child(b_vbox)

	var hdr_lbl: Label = Label.new()
	hdr_lbl.text = "SORTE OU AZAR, TCHÊ!"
	hdr_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if _bold_font != null:
		hdr_lbl.add_theme_font_override("font", _bold_font)
	hdr_lbl.add_theme_font_size_override("font_size", _fs(21.0))
	hdr_lbl.add_theme_color_override("font_color", Color("#101713"))
	b_vbox.add_child(hdr_lbl)

	_chance_player_label = Label.new()
	_chance_player_label.text = ""
	_chance_player_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if _bold_font != null:
		_chance_player_label.add_theme_font_override("font", _bold_font)
	_chance_player_label.add_theme_font_size_override("font_size", _fs(13.0))
	_chance_player_label.add_theme_color_override("font_color", Color("#223026"))
	b_vbox.add_child(_chance_player_label)
	_enable_modal_drag(_chance_card, banner, _chance_overlay)

	var body_panel: PanelContainer = PanelContainer.new()
	var bp_style: StyleBoxFlat = StyleBoxFlat.new()
	bp_style.bg_color = Color("#0D1913")
	bp_style.corner_radius_bottom_left = 16
	bp_style.corner_radius_bottom_right = 16
	body_panel.add_theme_stylebox_override("panel", bp_style)
	body_panel.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	card_vbox.add_child(body_panel)

	if ResourceLoader.exists("res://assets/brand/chance_card_bg.jpg"):
		var bg_tex: Texture2D = load("res://assets/brand/chance_card_bg.jpg") as Texture2D
		if bg_tex != null:
			var bg_rect: TextureRect = TextureRect.new()
			bg_rect.texture = bg_tex
			bg_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			bg_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			bg_rect.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			bg_rect.size_flags_vertical = Control.SIZE_EXPAND_FILL
			bg_rect.modulate = Color(0.92, 0.96, 0.92, 0.72)
			bg_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
			body_panel.add_child(bg_rect)

	var body_margin: MarginContainer = MarginContainer.new()
	body_margin.add_theme_constant_override("margin_left", 26)
	body_margin.add_theme_constant_override("margin_right", 26)
	body_margin.add_theme_constant_override("margin_top", 22)
	body_margin.add_theme_constant_override("margin_bottom", 22)
	body_panel.add_child(body_margin)

	var body_vbox: VBoxContainer = VBoxContainer.new()
	body_vbox.add_theme_constant_override("separation", 14)
	body_margin.add_child(body_vbox)

	var effect_center: CenterContainer = CenterContainer.new()
	body_vbox.add_child(effect_center)

	_chance_effect_badge = PanelContainer.new()
	_chance_effect_badge.visible = false
	_chance_effect_badge_style = _make_panel_style("#18382A", "#52B788", 10, 1)
	_chance_effect_badge_style.content_margin_left = 14.0
	_chance_effect_badge_style.content_margin_right = 14.0
	_chance_effect_badge_style.content_margin_top = 5.0
	_chance_effect_badge_style.content_margin_bottom = 5.0
	_chance_effect_badge.add_theme_stylebox_override("panel", _chance_effect_badge_style)
	effect_center.add_child(_chance_effect_badge)

	_chance_effect_label = Label.new()
	_chance_effect_label.text = ""
	_chance_effect_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if _bold_font != null:
		_chance_effect_label.add_theme_font_override("font", _bold_font)
	_chance_effect_label.add_theme_font_size_override("font_size", _fs(12.5))
	_chance_effect_label.add_theme_color_override("font_color", Color("#E8FFF2"))
	_chance_effect_badge.add_child(_chance_effect_label)

	var text_frame: PanelContainer = PanelContainer.new()
	var tf_style: StyleBoxFlat = _make_panel_style("#0B1410", "#C9A227", 12, 1)
	tf_style.bg_color = Color(0.035, 0.070, 0.052, 0.82)
	tf_style.content_margin_left = 18.0
	tf_style.content_margin_right = 18.0
	tf_style.content_margin_top = 18.0
	tf_style.content_margin_bottom = 18.0
	text_frame.add_theme_stylebox_override("panel", tf_style)
	body_vbox.add_child(text_frame)

	_chance_text_label = Label.new()
	_chance_text_label.text = ""
	_chance_text_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_chance_text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if _bold_font != null:
		_chance_text_label.add_theme_font_override("font", _bold_font)
	_chance_text_label.add_theme_font_size_override("font_size", _fs(17.5))
	_chance_text_label.add_theme_color_override("font_color", Color("#FFFDF5"))
	text_frame.add_child(_chance_text_label)

	_chance_hint_label = Label.new()
	_chance_hint_label.text = ""
	_chance_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_chance_hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_chance_hint_label.add_theme_font_size_override("font_size", _fs(12.5))
	_chance_hint_label.add_theme_color_override("font_color", Color("#A7C2B2"))
	body_vbox.add_child(_chance_hint_label)

	_chance_close_btn = Button.new()
	_chance_close_btn.text = "Continuar" if _is_touch_mode else "Continuar [Espaço / Enter]"
	_apply_button_theme(_chance_close_btn, "#E5BE52", "#F6D472", "#CCA53A", "#FFF2C6", Color("#101713"), true, _bh(46.0), _fs(15.0), 14.0, true)
	_chance_close_btn.pressed.connect(func() -> void: hide_chance_card_modal(true))
	body_vbox.add_child(_chance_close_btn)

func show_chance_card_modal(info: Dictionary) -> void:
	if _chance_overlay == null:
		chance_card_dismissed.emit()
		return
	_chance_timer_token += 1
	var my_token: int = _chance_timer_token
	_chance_is_active = true

	var p_name: String = str(info.get("player_name", "Estanceiro"))
	var is_bot: bool = bool(info.get("is_bot", false))
	var card_text: String = str(info.get("card_text", ""))
	var is_manual: bool = bool(info.get("manual_close", false)) and not is_bot
	var duration_sec: float = maxf(1.2, float(info.get("duration_sec", 4.5)))

	_chance_player_label.text = "%s [BOT]" % p_name if is_bot else p_name
	_chance_text_label.text = card_text

	var effect_badge: String = str(info.get("effect_badge", ""))
	var effect_tone: String = str(info.get("effect_tone", "chance"))
	if _chance_effect_badge != null and _chance_effect_label != null:
		_chance_effect_badge.visible = (effect_badge != "")
		if effect_badge != "":
			_chance_effect_label.text = effect_badge
			match effect_tone:
				"positive":
					_chance_effect_badge_style.bg_color = Color("#163D2C")
					_chance_effect_badge_style.border_color = Color("#52B788")
					_chance_effect_label.add_theme_color_override("font_color", Color("#B7FFD6"))
				"negative":
					_chance_effect_badge_style.bg_color = Color("#421B1D")
					_chance_effect_badge_style.border_color = Color("#FF6B6B")
					_chance_effect_label.add_theme_color_override("font_color", Color("#FFD0D0"))
				"move":
					_chance_effect_badge_style.bg_color = Color("#153147")
					_chance_effect_badge_style.border_color = Color("#4EA8DE")
					_chance_effect_label.add_theme_color_override("font_color", Color("#D2F0FF"))
				"jail":
					_chance_effect_badge_style.bg_color = Color("#4A2616")
					_chance_effect_badge_style.border_color = Color("#FF9F1C")
					_chance_effect_label.add_theme_color_override("font_color", Color("#FFE5B8"))
				"special":
					_chance_effect_badge_style.bg_color = Color("#2C3216")
					_chance_effect_badge_style.border_color = Color("#F5CA5C")
					_chance_effect_label.add_theme_color_override("font_color", Color("#FFF3C4"))
				_:
					_chance_effect_badge_style.bg_color = Color("#282313")
					_chance_effect_badge_style.border_color = Color("#E9C46A")
					_chance_effect_label.add_theme_color_override("font_color", Color("#FFF3C4"))

	_apply_comfort_text_scale()

	if is_manual:
		_chance_hint_label.text = "Fechamento manual — leia com calma e toque em Continuar."
		_chance_close_btn.text = "Continuar" if _is_touch_mode else "Continuar [Espaço / Enter]"
	else:
		var secs_i: int = maxi(1, ceili(duration_sec))
		if is_bot:
			_chance_hint_label.text = "Turno de Bot — fechamento automático em %ds (toque para pular)." % secs_i
		else:
			_chance_hint_label.text = "Fechamento automático em %ds (toque em Continuar para avançar antes)." % secs_i
		_chance_close_btn.text = "Continuar (%ds)" % secs_i

	_chance_overlay.visible = true
	if _chance_anim_tween != null and _chance_anim_tween.is_valid():
		_chance_anim_tween.kill()
	if _chance_card != null and is_inside_tree():
		_chance_card.modulate = Color(1.0, 1.0, 1.0, 0.0)
		_chance_card.pivot_offset = _chance_card.size * 0.5
		_chance_card.scale = Vector2(0.92, 0.92)
		_chance_anim_tween = create_tween()
		_chance_anim_tween.set_parallel(true)
		_chance_anim_tween.tween_property(_chance_card, "modulate:a", 1.0, 0.18).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_chance_anim_tween.tween_property(_chance_card, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	if not is_manual:
		_run_chance_auto_close(my_token, duration_sec, is_bot)

func _run_chance_auto_close(expected_token: int, duration_sec: float, is_bot: bool) -> void:
	var remaining: float = duration_sec
	while remaining > 0.0:
		if not is_inside_tree() or expected_token != _chance_timer_token or not _chance_is_active:
			return
		var secs_i: int = maxi(1, ceili(remaining))
		if _chance_close_btn != null:
			_chance_close_btn.text = "Continuar (%ds)" % secs_i
		if _chance_hint_label != null:
			if is_bot:
				_chance_hint_label.text = "Turno de Bot — fechamento automático em %ds (toque para pular)." % secs_i
			else:
				_chance_hint_label.text = "Fechamento automático em %ds (toque em Continuar para avançar antes)." % secs_i
		var step: float = minf(0.25, remaining)
		await get_tree().create_timer(step).timeout
		remaining -= step
	if expected_token == _chance_timer_token and _chance_is_active:
		hide_chance_card_modal(true)

func hide_chance_card_modal(emit_signal: bool = true) -> void:
	_chance_timer_token += 1
	if _chance_anim_tween != null and _chance_anim_tween.is_valid():
		_chance_anim_tween.kill()
	_chance_anim_tween = null
	var was_active: bool = _chance_is_active
	_chance_is_active = false
	if _chance_overlay != null:
		_chance_overlay.visible = false
	if emit_signal and was_active:
		chance_card_dismissed.emit()

# 7. Modal de Configurações e Conforto (acessível no Lobby e na Partida)
func _build_settings_modal() -> void:
	_settings_overlay = _create_modal_backdrop(hide_settings_modal)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_settings_overlay.add_child(center)

	_settings_card = PanelContainer.new()
	_settings_card.custom_minimum_size = Vector2(680.0 if _is_touch_mode else 620.0, 0.0)
	var card_style: StyleBoxFlat = _make_panel_style("#121D17", "#D4AF37", 18, 2)
	card_style.shadow_size = 24
	card_style.shadow_color = Color(0.0, 0.0, 0.0, 0.65)
	_settings_card.add_theme_stylebox_override("panel", card_style)
	center.add_child(_settings_card)

	var margin: MarginContainer = MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 24)
	margin.add_theme_constant_override("margin_right", 24)
	margin.add_theme_constant_override("margin_top", 20)
	margin.add_theme_constant_override("margin_bottom", 20)
	_settings_card.add_child(margin)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	margin.add_child(vbox)

	var title: Label = Label.new()
	title.text = "CONFIGURAÇÕES & CONFORTO"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if _bold_font != null:
		title.add_theme_font_override("font", _bold_font)
	title.add_theme_font_size_override("font_size", _fs(20.0))
	title.add_theme_color_override("font_color", Color("#F5D06F"))
	vbox.add_child(title)
	_enable_modal_drag(_settings_card, title, _settings_overlay)

	_settings_scroll = ScrollContainer.new()
	_settings_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_settings_scroll.custom_minimum_size = Vector2(0.0, 480.0)
	_settings_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_settings_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	vbox.add_child(_settings_scroll)

	var content_vb: VBoxContainer = VBoxContainer.new()
	content_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content_vb.add_theme_constant_override("separation", 12)
	_settings_scroll.add_child(content_vb)

	# --- Seção 1: Carta de Sorte ou Azar ---
	var sec1: PanelContainer = PanelContainer.new()
	var sec_style: StyleBoxFlat = _make_panel_style("#0B1410", "#273C31", 12, 1)
	sec_style.content_margin_left = 14.0
	sec_style.content_margin_right = 14.0
	sec_style.content_margin_top = 12.0
	sec_style.content_margin_bottom = 12.0
	sec1.add_theme_stylebox_override("panel", sec_style)
	content_vb.add_child(sec1)

	var s1_vb: VBoxContainer = VBoxContainer.new()
	s1_vb.add_theme_constant_override("separation", 9)
	sec1.add_child(s1_vb)

	var s1_hdr: Label = Label.new()
	s1_hdr.text = "CARTA DE SORTE OU AZAR"
	if _bold_font != null:
		s1_hdr.add_theme_font_override("font", _bold_font)
	s1_hdr.add_theme_font_size_override("font_size", _fs(13.0))
	s1_hdr.add_theme_color_override("font_color", Color("#F3C969"))
	s1_vb.add_child(s1_hdr)

	_settings_target_row = HBoxContainer.new()
	_settings_target_row.add_theme_constant_override("separation", 10)
	_settings_target_row.alignment = BoxContainer.ALIGNMENT_CENTER
	s1_vb.add_child(_settings_target_row)

	var target_lbl: Label = Label.new()
	target_lbl.text = "Aplicar para:"
	target_lbl.add_theme_font_size_override("font_size", _fs(12.5))
	target_lbl.add_theme_color_override("font_color", Color("#CFE0D6"))
	_settings_target_row.add_child(target_lbl)

	_settings_target_select = OptionButton.new()
	_settings_target_select.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_settings_target_select.custom_minimum_size = Vector2(0.0, _bh(38.0))
	_settings_target_select.add_theme_font_size_override("font_size", _fs(12.5))
	_settings_target_select.item_selected.connect(_on_settings_target_selected)
	_settings_target_row.add_child(_settings_target_select)

	var mode_lbl: Label = Label.new()
	mode_lbl.text = "Modo de fechamento do aviso:"
	mode_lbl.add_theme_font_size_override("font_size", _fs(12.5))
	mode_lbl.add_theme_color_override("font_color", Color("#CFE0D6"))
	s1_vb.add_child(mode_lbl)

	var mode_row: HBoxContainer = HBoxContainer.new()
	mode_row.add_theme_constant_override("separation", 8)
	s1_vb.add_child(mode_row)
	_settings_mode_btns.clear()
	var mode_specs: Array[Array] = [
		["inherit", "Usar Padrão"],
		["auto", "Automático"],
		["manual", "Manual (Botão)"]
	]
	for spec: Array in mode_specs:
		var m_key: String = str(spec[0])
		var m_btn: Button = Button.new()
		m_btn.text = str(spec[1])
		m_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		m_btn.pressed.connect(func() -> void: _set_chance_mode_pref(m_key))
		mode_row.add_child(m_btn)
		_settings_mode_btns[m_key] = m_btn

	_settings_dur_row_box = VBoxContainer.new()
	_settings_dur_row_box.add_theme_constant_override("separation", 6)
	s1_vb.add_child(_settings_dur_row_box)

	var dur_lbl: Label = Label.new()
	dur_lbl.text = "Duração no fechamento automático:"
	dur_lbl.add_theme_font_size_override("font_size", _fs(12.5))
	dur_lbl.add_theme_color_override("font_color", Color("#CFE0D6"))
	_settings_dur_row_box.add_child(dur_lbl)

	var dur_row: HBoxContainer = HBoxContainer.new()
	dur_row.add_theme_constant_override("separation", 8)
	_settings_dur_row_box.add_child(dur_row)
	_settings_dur_btns.clear()
	var dur_specs: Array[Array] = [
		["short", "Curto (2,5s)"],
		["default", "Padrão (4,5s)"],
		["long", "Longo (7,0s)"]
	]
	for spec: Array in dur_specs:
		var d_key: String = str(spec[0])
		var d_btn: Button = Button.new()
		d_btn.text = str(spec[1])
		d_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		d_btn.pressed.connect(func() -> void: _set_chance_duration_pref(d_key))
		dur_row.add_child(d_btn)
		_settings_dur_btns[d_key] = d_btn

	_settings_note_label = Label.new()
	_settings_note_label.text = "Turnos de bots sempre usam fechamento automático para nunca travar a partida."
	_settings_note_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_settings_note_label.add_theme_font_size_override("font_size", _fs(11.5))
	_settings_note_label.add_theme_color_override("font_color", Color("#8FA899"))
	s1_vb.add_child(_settings_note_label)

	# --- Seção 2: Conforto e Experiência ---
	var sec2: PanelContainer = PanelContainer.new()
	var sec2_style: StyleBoxFlat = _make_panel_style("#0B1410", "#273C31", 12, 1)
	sec2_style.content_margin_left = 14.0
	sec2_style.content_margin_right = 14.0
	sec2_style.content_margin_top = 12.0
	sec2_style.content_margin_bottom = 12.0
	sec2.add_theme_stylebox_override("panel", sec2_style)
	content_vb.add_child(sec2)

	var s2_vb: VBoxContainer = VBoxContainer.new()
	s2_vb.add_theme_constant_override("separation", 10)
	sec2.add_child(s2_vb)

	var s2_hdr: Label = Label.new()
	s2_hdr.text = "CONFORTO, CÂMERA & RITMO"
	if _bold_font != null:
		s2_hdr.add_theme_font_override("font", _bold_font)
	s2_hdr.add_theme_font_size_override("font_size", _fs(13.0))
	s2_hdr.add_theme_color_override("font_color", Color("#F3C969"))
	s2_vb.add_child(s2_hdr)

	# Ritmo dos Bots
	var bot_lbl: Label = Label.new()
	bot_lbl.text = "Ritmo de jogada dos bots:"
	bot_lbl.add_theme_font_size_override("font_size", _fs(12.5))
	bot_lbl.add_theme_color_override("font_color", Color("#CFE0D6"))
	s2_vb.add_child(bot_lbl)

	var bot_row: HBoxContainer = HBoxContainer.new()
	bot_row.add_theme_constant_override("separation", 8)
	s2_vb.add_child(bot_row)
	_settings_bot_speed_btns.clear()
	var bot_specs: Array[Array] = [
		["calm", "Calmo"],
		["normal", "Normal"],
		["fast", "Rápido"]
	]
	for spec: Array in bot_specs:
		var b_key: String = str(spec[0])
		var b_btn: Button = Button.new()
		b_btn.text = str(spec[1])
		b_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b_btn.pressed.connect(func() -> void: _set_global_pref("bot_speed", b_key))
		bot_row.add_child(b_btn)
		_settings_bot_speed_btns[b_key] = b_btn

	# Câmera Isométrica no Peão
	var cam_lbl: Label = Label.new()
	cam_lbl.text = "Câmera isométrica acompanhando o peão:"
	cam_lbl.add_theme_font_size_override("font_size", _fs(12.5))
	cam_lbl.add_theme_color_override("font_color", Color("#CFE0D6"))
	s2_vb.add_child(cam_lbl)

	var cam_row: HBoxContainer = HBoxContainer.new()
	cam_row.add_theme_constant_override("separation", 8)
	s2_vb.add_child(cam_row)
	_settings_cam_follow_btns.clear()
	var cam_specs: Array[Array] = [
		["on", "Acompanhar Peão"],
		["off", "Enquadramento Fixo"]
	]
	for spec: Array in cam_specs:
		var c_key: String = str(spec[0])
		var c_val: bool = (c_key == "on")
		var c_btn: Button = Button.new()
		c_btn.text = str(spec[1])
		c_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		c_btn.pressed.connect(func() -> void: _set_global_pref("camera_follow", c_val))
		cam_row.add_child(c_btn)
		_settings_cam_follow_btns[c_key] = c_btn

	# Conforto Visual (Escala de Leitura)
	var scale_lbl: Label = Label.new()
	scale_lbl.text = "Tamanho de leitura dos textos do HUD:"
	scale_lbl.add_theme_font_size_override("font_size", _fs(12.5))
	scale_lbl.add_theme_color_override("font_color", Color("#CFE0D6"))
	s2_vb.add_child(scale_lbl)

	var scale_row: HBoxContainer = HBoxContainer.new()
	scale_row.add_theme_constant_override("separation", 8)
	s2_vb.add_child(scale_row)
	_settings_scale_btns.clear()
	var scale_specs: Array[Array] = [
		["normal", "Padrão (100%)"],
		["large", "Ampliado (114%)"]
	]
	for spec: Array in scale_specs:
		var sc_key: String = str(spec[0])
		var sc_btn: Button = Button.new()
		sc_btn.text = str(spec[1])
		sc_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sc_btn.pressed.connect(func() -> void: _set_global_pref("ui_comfort_scale", sc_key))
		scale_row.add_child(sc_btn)
		_settings_scale_btns[sc_key] = sc_btn

	# Avisos Rápidos no Tabuleiro (Toasts)
	var toast_lbl: Label = Label.new()
	toast_lbl.text = "Avisos flutuantes rápidos sobre o tabuleiro:"
	toast_lbl.add_theme_font_size_override("font_size", _fs(12.5))
	toast_lbl.add_theme_color_override("font_color", Color("#CFE0D6"))
	s2_vb.add_child(toast_lbl)

	var toast_row: HBoxContainer = HBoxContainer.new()
	toast_row.add_theme_constant_override("separation", 8)
	s2_vb.add_child(toast_row)
	_settings_toast_btns.clear()
	var toast_specs: Array[Array] = [
		["on", "Exibir Avisos"],
		["off", "Modo Limpo"]
	]
	for spec: Array in toast_specs:
		var t_key: String = str(spec[0])
		var t_val: bool = (t_key == "on")
		var t_btn: Button = Button.new()
		t_btn.text = str(spec[1])
		t_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		t_btn.pressed.connect(func() -> void: _set_global_pref("show_event_toasts", t_val))
		toast_row.add_child(t_btn)
		_settings_toast_btns[t_key] = t_btn

	# --- Seção 3: Áudio & Efeitos Sonoros ---
	var sec3: PanelContainer = PanelContainer.new()
	var sec3_style: StyleBoxFlat = _make_panel_style("#0B1410", "#273C31", 12, 1)
	sec3_style.content_margin_left = 14.0
	sec3_style.content_margin_right = 14.0
	sec3_style.content_margin_top = 12.0
	sec3_style.content_margin_bottom = 12.0
	sec3.add_theme_stylebox_override("panel", sec3_style)
	content_vb.add_child(sec3)

	var s3_vb: VBoxContainer = VBoxContainer.new()
	s3_vb.add_theme_constant_override("separation", 10)
	sec3.add_child(s3_vb)

	var s3_hdr: Label = Label.new()
	s3_hdr.text = "ÁUDIO & EFEITOS SONOROS"
	if _bold_font != null:
		s3_hdr.add_theme_font_override("font", _bold_font)
	s3_hdr.add_theme_font_size_override("font_size", _fs(13.0))
	s3_hdr.add_theme_color_override("font_color", Color("#F3C969"))
	s3_vb.add_child(s3_hdr)

	var audio_lbl: Label = Label.new()
	audio_lbl.text = "Efeitos sonoros da partida:"
	audio_lbl.add_theme_font_size_override("font_size", _fs(12.5))
	audio_lbl.add_theme_color_override("font_color", Color("#CFE0D6"))
	s3_vb.add_child(audio_lbl)

	var audio_row: HBoxContainer = HBoxContainer.new()
	audio_row.add_theme_constant_override("separation", 8)
	s3_vb.add_child(audio_row)
	_settings_audio_btns.clear()
	var audio_specs: Array[Array] = [
		["on", "Som Ativo"],
		["off", "Silenciado (Mudo)"]
	]
	for spec: Array in audio_specs:
		var au_key: String = str(spec[0])
		var au_val: bool = (au_key == "on")
		var au_btn: Button = Button.new()
		au_btn.text = str(spec[1])
		au_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		au_btn.pressed.connect(func() -> void: _set_global_pref("audio_enabled", au_val))
		audio_row.add_child(au_btn)
		_settings_audio_btns[au_key] = au_btn

	var vol_lbl: Label = Label.new()
	vol_lbl.text = "Volume dos efeitos:"
	vol_lbl.add_theme_font_size_override("font_size", _fs(12.5))
	vol_lbl.add_theme_color_override("font_color", Color("#CFE0D6"))
	s3_vb.add_child(vol_lbl)

	var vol_row: HBoxContainer = HBoxContainer.new()
	vol_row.add_theme_constant_override("separation", 8)
	s3_vb.add_child(vol_row)
	_settings_volume_btns.clear()
	var vol_specs: Array[Array] = [
		["0.25", "25%"],
		["0.50", "50%"],
		["0.75", "75%"],
		["1.00", "100%"]
	]
	for spec: Array in vol_specs:
		var v_key: String = str(spec[0])
		var v_val: float = float(v_key)
		var v_btn: Button = Button.new()
		v_btn.text = str(spec[1])
		v_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v_btn.pressed.connect(func() -> void: _set_global_pref("audio_volume", v_val))
		vol_row.add_child(v_btn)
		_settings_volume_btns[v_key] = v_btn

	var step_lbl: Label = Label.new()
	step_lbl.text = "Sons sutis (passos dos peões e cliques):"
	step_lbl.add_theme_font_size_override("font_size", _fs(12.5))
	step_lbl.add_theme_color_override("font_color", Color("#CFE0D6"))
	s3_vb.add_child(step_lbl)

	var step_row: HBoxContainer = HBoxContainer.new()
	step_row.add_theme_constant_override("separation", 8)
	s3_vb.add_child(step_row)
	_settings_step_sfx_btns.clear()
	var step_specs: Array[Array] = [
		["on", "Passos e Cliques ON"],
		["off", "Só Alertas"]
	]
	for spec: Array in step_specs:
		var st_key: String = str(spec[0])
		var st_val: bool = (st_key == "on")
		var st_btn: Button = Button.new()
		st_btn.text = str(spec[1])
		st_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		st_btn.pressed.connect(func() -> void: _set_global_pref("audio_step_sfx", st_val))
		step_row.add_child(st_btn)
		_settings_step_sfx_btns[st_key] = st_btn

	var amb_lbl: Label = Label.new()
	amb_lbl.text = "Trilha Ambiente das Estações (Galpão / Vento):"
	amb_lbl.add_theme_font_size_override("font_size", _fs(12.5))
	amb_lbl.add_theme_color_override("font_color", Color("#CFE0D6"))
	s3_vb.add_child(amb_lbl)

	var amb_row: HBoxContainer = HBoxContainer.new()
	amb_row.add_theme_constant_override("separation", 8)
	s3_vb.add_child(amb_row)
	_settings_ambient_btns.clear()
	var amb_specs: Array[Array] = [
		["on", "Ambiente ON"],
		["off", "Ambiente OFF"]
	]
	for spec: Array in amb_specs:
		var am_key: String = str(spec[0])
		var am_val: bool = (am_key == "on")
		var am_btn: Button = Button.new()
		am_btn.text = str(spec[1])
		am_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		am_btn.pressed.connect(func() -> void: _set_global_pref("ambient_enabled", am_val))
		amb_row.add_child(am_btn)
		_settings_ambient_btns[am_key] = am_btn

	var amb_vol_lbl: Label = Label.new()
	amb_vol_lbl.text = "Volume do Ambiente:"
	amb_vol_lbl.add_theme_font_size_override("font_size", _fs(12.5))
	amb_vol_lbl.add_theme_color_override("font_color", Color("#CFE0D6"))
	s3_vb.add_child(amb_vol_lbl)

	var amb_vol_row: HBoxContainer = HBoxContainer.new()
	amb_vol_row.add_theme_constant_override("separation", 8)
	s3_vb.add_child(amb_vol_row)
	_settings_ambient_vol_btns.clear()
	var amb_vol_specs: Array[Array] = [
		["0.18", "Suave"],
		["0.35", "Médio"],
		["0.60", "Cheio"]
	]
	for spec: Array in amb_vol_specs:
		var av_key: String = str(spec[0])
		var av_val: float = float(av_key)
		var av_btn: Button = Button.new()
		av_btn.text = str(spec[1])
		av_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		av_btn.pressed.connect(func() -> void: _set_global_pref("ambient_volume", av_val))
		amb_vol_row.add_child(av_btn)
		_settings_ambient_vol_btns[av_key] = av_btn

	# --- Seção 4: Gráficos, Tela & Qualidade 3D ---
	var sec4: PanelContainer = PanelContainer.new()
	var sec4_style: StyleBoxFlat = _make_panel_style("#0B1410", "#273C31", 12, 1)
	sec4_style.content_margin_left = 14.0
	sec4_style.content_margin_right = 14.0
	sec4_style.content_margin_top = 12.0
	sec4_style.content_margin_bottom = 12.0
	sec4.add_theme_stylebox_override("panel", sec4_style)
	content_vb.add_child(sec4)

	var s4_vb: VBoxContainer = VBoxContainer.new()
	s4_vb.add_theme_constant_override("separation", 10)
	sec4.add_child(s4_vb)

	var s4_hdr: Label = Label.new()
	s4_hdr.text = "GRÁFICOS & TELA"
	if _bold_font != null:
		s4_hdr.add_theme_font_override("font", _bold_font)
	s4_hdr.add_theme_font_size_override("font_size", _fs(13.0))
	s4_hdr.add_theme_color_override("font_color", Color("#F3C969"))
	s4_vb.add_child(s4_hdr)

	_settings_display_btns.clear()
	_settings_res_btns.clear()
	if not _is_touch_mode and not OS.has_feature("web"):
		var disp_lbl: Label = Label.new()
		disp_lbl.text = "Modo de exibição:"
		disp_lbl.add_theme_font_size_override("font_size", _fs(12.5))
		disp_lbl.add_theme_color_override("font_color", Color("#CFE0D6"))
		s4_vb.add_child(disp_lbl)

		var disp_row: HBoxContainer = HBoxContainer.new()
		disp_row.add_theme_constant_override("separation", 8)
		s4_vb.add_child(disp_row)
		var disp_specs: Array[Array] = [
			["windowed", "Janela"],
			["borderless", "Sem Bordas"],
			["fullscreen", "Tela Cheia"]
		]
		for spec: Array in disp_specs:
			var dm_key: String = str(spec[0])
			var dm_btn: Button = Button.new()
			dm_btn.text = str(spec[1])
			dm_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			dm_btn.pressed.connect(func() -> void: _set_global_pref("display_mode", dm_key))
			disp_row.add_child(dm_btn)
			_settings_display_btns[dm_key] = dm_btn

		_settings_res_row_box = VBoxContainer.new()
		_settings_res_row_box.add_theme_constant_override("separation", 6)
		s4_vb.add_child(_settings_res_row_box)

		var res_lbl: Label = Label.new()
		res_lbl.text = "Resolução da janela:"
		res_lbl.add_theme_font_size_override("font_size", _fs(12.5))
		res_lbl.add_theme_color_override("font_color", Color("#CFE0D6"))
		_settings_res_row_box.add_child(res_lbl)

		var res_row: HBoxContainer = HBoxContainer.new()
		res_row.add_theme_constant_override("separation", 8)
		_settings_res_row_box.add_child(res_row)
		var res_specs: Array[String] = ["1280x720", "1366x768", "1600x900", "1920x1080"]
		for res_key: String in res_specs:
			var r_btn: Button = Button.new()
			r_btn.text = res_key
			r_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var res_val: String = res_key
			r_btn.pressed.connect(func() -> void: _set_global_pref("window_resolution", res_val))
			res_row.add_child(r_btn)
			_settings_res_btns[res_key] = r_btn

	var q3d_lbl: Label = Label.new()
	q3d_lbl.text = "Qualidade visual 3D (Antialiasing):"
	q3d_lbl.add_theme_font_size_override("font_size", _fs(12.5))
	q3d_lbl.add_theme_color_override("font_color", Color("#CFE0D6"))
	s4_vb.add_child(q3d_lbl)

	var q3d_row: HBoxContainer = HBoxContainer.new()
	q3d_row.add_theme_constant_override("separation", 8)
	s4_vb.add_child(q3d_row)
	_settings_quality_btns.clear()
	var q3d_specs: Array[Array] = [
		["low", "Leve"],
		["medium", "Média"],
		["high", "Alta"]
	]
	for spec: Array in q3d_specs:
		var q_key: String = str(spec[0])
		var q_btn: Button = Button.new()
		q_btn.text = str(spec[1])
		q_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		q_btn.pressed.connect(func() -> void: _set_global_pref("graphics_quality", q_key))
		q3d_row.add_child(q_btn)
		_settings_quality_btns[q_key] = q_btn

	var intro_lbl: Label = Label.new()
	intro_lbl.text = "Introdução Inicial:"
	intro_lbl.add_theme_font_size_override("font_size", _fs(12.5))
	intro_lbl.add_theme_color_override("font_color", Color("#CFE0D6"))
	s4_vb.add_child(intro_lbl)

	var intro_row: HBoxContainer = HBoxContainer.new()
	intro_row.add_theme_constant_override("separation", 8)
	s4_vb.add_child(intro_row)
	_settings_intro_btns.clear()
	var intro_specs: Array[Array] = [
		["show", "Exibir"],
		["skip", "Pular"]
	]
	for spec: Array in intro_specs:
		var in_key: String = str(spec[0])
		var skip_val: bool = (in_key == "skip")
		var in_btn: Button = Button.new()
		in_btn.text = str(spec[1])
		in_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		in_btn.pressed.connect(func() -> void: _set_global_pref("skip_intro", skip_val))
		intro_row.add_child(in_btn)
		_settings_intro_btns[in_key] = in_btn

	if _is_touch_mode:
		var tut_btn: Button = Button.new()
		tut_btn.text = "Rever Tutorial de Comandos (Mobile)"
		_apply_button_theme(tut_btn, "#183329", "#224A3B", "#12261F", "#52B788", Color("#E8FFF2"), false, _bh(38.0), _fs(13.0), 10.0, true)
		tut_btn.pressed.connect(func() -> void:
			_prefs_cache["android_tutorial_disabled"] = false
			hide_settings_modal()
			show_tutorial_modal(0)
		)
		content_vb.add_child(tut_btn)

	var btn_done: Button = Button.new()
	btn_done.text = "Concluir" if _is_touch_mode else "Concluir [ESC]"
	_apply_button_theme(btn_done, "#E5BE52", "#F6D472", "#CCA53A", "#FFF2C6", Color("#101713"), true, _bh(44.0), _fs(14.5), 14.0, true)
	btn_done.pressed.connect(hide_settings_modal)
	vbox.add_child(btn_done)

func apply_preferences(prefs: Dictionary) -> void:
	_prefs_cache = prefs.duplicate(true)
	if not _prefs_cache.has("player_chance_overrides") or not (_prefs_cache["player_chance_overrides"] is Dictionary):
		_prefs_cache["player_chance_overrides"] = {}
	var scale_key: String = str(_prefs_cache.get("ui_comfort_scale", "normal"))
	_comfort_text_scale = 1.14 if scale_key == "large" else 1.0
	_show_event_toasts = bool(_prefs_cache.get("show_event_toasts", true))
	if _floating_spawner != null and is_instance_valid(_floating_spawner):
		_floating_spawner.call("set_toasts_enabled", _show_event_toasts)
	_cached_cam_follow = bool(_prefs_cache.get("camera_follow", true))
	_refresh_cam_follow_button()
	_refresh_sound_button()
	_apply_comfort_text_scale()
	if _settings_overlay != null and _settings_overlay.visible:
		_refresh_settings_ui()

func _apply_comfort_text_scale() -> void:
	var s: float = _comfort_text_scale
	if _hero_name_label != null:
		_hero_name_label.add_theme_font_size_override("font_size", _fs(18.0 * s))
	if _hero_money_label != null:
		_hero_money_label.add_theme_font_size_override("font_size", _fs(19.0 * s))
	if _tile_info_label != null:
		_tile_info_label.add_theme_font_size_override("font_size", _fs(12.0 * s))
	if _ticker_hdr_label != null:
		_ticker_hdr_label.add_theme_font_size_override("font_size", _fs(10.5 * s))
	if _ticker_label != null:
		_ticker_label.add_theme_font_size_override("font_size", _fs(12.0 * s))
	if _log_label != null:
		_log_label.add_theme_font_size_override("font_size", _fs(13.0 * s))
	if _chance_text_label != null:
		_chance_text_label.add_theme_font_size_override("font_size", _fs(17.5 * s))

func show_settings_modal() -> void:
	if _settings_overlay == null:
		return
	_rebuild_settings_target_options()
	_refresh_settings_ui()
	_settings_overlay.visible = true

func hide_settings_modal() -> void:
	if _settings_overlay != null:
		_settings_overlay.visible = false

func _rebuild_settings_target_options() -> void:
	if _settings_target_select == null:
		return
	_settings_target_select.clear()
	_settings_target_select.add_item("Padrão da Partida (Todos os Humanos)")
	_settings_target_select.set_item_metadata(0, "global")

	var human_count: int = 0
	var selected_idx: int = 0
	if _hud_root != null and _hud_root.visible:
		for p: Dictionary in _cached_players:
			if bool(p.get("is_bot", false)):
				continue
			human_count += 1
			var pid_key: String = str(int(p.get("id", 0)))
			_settings_target_select.add_item("Jogador: %s" % str(p.get("name", "Humano")))
			var idx: int = _settings_target_select.item_count - 1
			_settings_target_select.set_item_metadata(idx, pid_key)
			if pid_key == _settings_target_key:
				selected_idx = idx

	if human_count == 0:
		_settings_target_key = "global"
		selected_idx = 0
	_settings_target_row.visible = (human_count > 0)
	_settings_target_select.select(selected_idx)
	var chosen_meta: Variant = _settings_target_select.get_selected_metadata()
	_settings_target_key = str(chosen_meta) if chosen_meta != null else "global"

func _on_settings_target_selected(idx: int) -> void:
	if _settings_target_select == null or idx < 0:
		return
	var meta: Variant = _settings_target_select.get_item_metadata(idx)
	_settings_target_key = str(meta) if meta != null else "global"
	_refresh_settings_ui()

func _style_seg_btn(btn: Button, active: bool) -> void:
	var seg_h: float = _bh(38.0)
	var seg_fs: int = _fs(12.5)
	if active:
		_apply_button_theme(btn, "#234938", "#2C5C47", "#1A372A", "#E9C46A", Color("#FFF6D6"), true, seg_h, seg_fs, 8.0, true)
	else:
		_apply_button_theme(btn, "#15211B", "#1E2E26", "#101914", "#2B4035", Color("#A7BDB0"), false, seg_h, seg_fs, 8.0, false)

func _set_chance_mode_pref(mode_key: String) -> void:
	if _settings_target_key == "global":
		if mode_key == "inherit":
			return
		_prefs_cache["chance_close_mode"] = mode_key
	else:
		var overrides: Dictionary = _prefs_cache.get("player_chance_overrides", {})
		if mode_key == "inherit":
			overrides.erase(_settings_target_key)
		else:
			var existing: Dictionary = {}
			if overrides.has(_settings_target_key) and overrides[_settings_target_key] is Dictionary:
				existing = (overrides[_settings_target_key] as Dictionary).duplicate(true)
			existing["mode"] = mode_key
			if not existing.has("duration"):
				existing["duration"] = str(_prefs_cache.get("chance_auto_duration", "default"))
			overrides[_settings_target_key] = existing
		_prefs_cache["player_chance_overrides"] = overrides
	_refresh_settings_ui()
	settings_updated.emit(_prefs_cache.duplicate(true))

func _set_chance_duration_pref(dur_key: String) -> void:
	if _settings_target_key == "global":
		_prefs_cache["chance_auto_duration"] = dur_key
	else:
		var overrides: Dictionary = _prefs_cache.get("player_chance_overrides", {})
		var existing: Dictionary = {}
		if overrides.has(_settings_target_key) and overrides[_settings_target_key] is Dictionary:
			existing = (overrides[_settings_target_key] as Dictionary).duplicate(true)
		if not existing.has("mode"):
			existing["mode"] = "auto"
		existing["duration"] = dur_key
		overrides[_settings_target_key] = existing
		_prefs_cache["player_chance_overrides"] = overrides
	_refresh_settings_ui()
	settings_updated.emit(_prefs_cache.duplicate(true))

func _set_global_pref(pref_key: String, value: Variant) -> void:
	_prefs_cache[pref_key] = value
	apply_preferences(_prefs_cache)
	settings_updated.emit(_prefs_cache.duplicate(true))

func _refresh_settings_ui() -> void:
	var is_global: bool = (_settings_target_key == "global")
	var active_mode: String = str(_prefs_cache.get("chance_close_mode", "auto"))
	var active_dur: String = str(_prefs_cache.get("chance_auto_duration", "default"))

	if not is_global:
		var overrides: Dictionary = _prefs_cache.get("player_chance_overrides", {})
		if overrides.has(_settings_target_key) and overrides[_settings_target_key] is Dictionary:
			var ov: Dictionary = overrides[_settings_target_key]
			active_mode = str(ov.get("mode", "inherit"))
			active_dur = str(ov.get("duration", active_dur))
		else:
			active_mode = "inherit"

	if _settings_mode_btns.has("inherit"):
		_settings_mode_btns["inherit"].visible = not is_global
	for m_key: String in _settings_mode_btns.keys():
		_style_seg_btn(_settings_mode_btns[m_key], m_key == active_mode)

	var effective_mode: String = active_mode
	if effective_mode == "inherit":
		effective_mode = str(_prefs_cache.get("chance_close_mode", "auto"))
	var dur_enabled: bool = (effective_mode == "auto")
	if _settings_dur_row_box != null:
		_settings_dur_row_box.modulate = Color(1.0, 1.0, 1.0, 1.0) if dur_enabled else Color(0.65, 0.72, 0.68, 0.75)
	for d_key: String in _settings_dur_btns.keys():
		var d_btn: Button = _settings_dur_btns[d_key]
		d_btn.disabled = not dur_enabled
		_style_seg_btn(d_btn, d_key == active_dur)

	var bot_speed: String = str(_prefs_cache.get("bot_speed", "normal"))
	for b_key: String in _settings_bot_speed_btns.keys():
		_style_seg_btn(_settings_bot_speed_btns[b_key], b_key == bot_speed)

	var cam_on: bool = bool(_prefs_cache.get("camera_follow", true))
	for c_key: String in _settings_cam_follow_btns.keys():
		_style_seg_btn(_settings_cam_follow_btns[c_key], (c_key == "on") == cam_on)

	var ui_sc: String = str(_prefs_cache.get("ui_comfort_scale", "normal"))
	for sc_key: String in _settings_scale_btns.keys():
		_style_seg_btn(_settings_scale_btns[sc_key], sc_key == ui_sc)

	var toasts_on: bool = bool(_prefs_cache.get("show_event_toasts", true))
	for t_key: String in _settings_toast_btns.keys():
		_style_seg_btn(_settings_toast_btns[t_key], (t_key == "on") == toasts_on)

	var audio_on: bool = bool(_prefs_cache.get("audio_enabled", true))
	for au_key: String in _settings_audio_btns.keys():
		_style_seg_btn(_settings_audio_btns[au_key], (au_key == "on") == audio_on)

	var cur_vol: float = float(_prefs_cache.get("audio_volume", 0.75))
	for v_key: String in _settings_volume_btns.keys():
		var v_btn: Button = _settings_volume_btns[v_key]
		v_btn.disabled = not audio_on
		_style_seg_btn(v_btn, absf(float(v_key) - cur_vol) < 0.08)

	var step_sfx_on: bool = bool(_prefs_cache.get("audio_step_sfx", true))
	for st_key: String in _settings_step_sfx_btns.keys():
		var st_btn: Button = _settings_step_sfx_btns[st_key]
		st_btn.disabled = not audio_on
		_style_seg_btn(st_btn, (st_key == "on") == step_sfx_on)

	var amb_on: bool = bool(_prefs_cache.get("ambient_enabled", true))
	for am_key: String in _settings_ambient_btns.keys():
		var am_btn: Button = _settings_ambient_btns[am_key]
		am_btn.disabled = not audio_on
		_style_seg_btn(am_btn, (am_key == "on") == amb_on)

	var cur_amb_vol: float = float(_prefs_cache.get("ambient_volume", 0.35))
	for av_key: String in _settings_ambient_vol_btns.keys():
		var av_btn: Button = _settings_ambient_vol_btns[av_key]
		av_btn.disabled = (not audio_on) or (not amb_on)
		_style_seg_btn(av_btn, absf(float(av_key) - cur_amb_vol) < 0.08)

	var disp_mode: String = str(_prefs_cache.get("display_mode", "windowed"))
	for dm_key: String in _settings_display_btns.keys():
		_style_seg_btn(_settings_display_btns[dm_key], dm_key == disp_mode)

	var is_win_mode: bool = (disp_mode == "windowed")
	if _settings_res_row_box != null:
		_settings_res_row_box.modulate = Color(1.0, 1.0, 1.0, 1.0) if is_win_mode else Color(0.65, 0.72, 0.68, 0.65)
	var win_res: String = str(_prefs_cache.get("window_resolution", "1600x900"))
	for r_key: String in _settings_res_btns.keys():
		var r_btn: Button = _settings_res_btns[r_key]
		r_btn.disabled = not is_win_mode
		_style_seg_btn(r_btn, r_key == win_res)

	var q3d: String = str(_prefs_cache.get("graphics_quality", "high"))
	for q_key: String in _settings_quality_btns.keys():
		_style_seg_btn(_settings_quality_btns[q_key], q_key == q3d)

	var skip_intro_on: bool = bool(_prefs_cache.get("skip_intro", false))
	for in_key: String in _settings_intro_btns.keys():
		_style_seg_btn(_settings_intro_btns[in_key], (in_key == "skip") == skip_intro_on)

# 8. Modal de Carteira / Escrituras do Estanceiro (Adversários ou Próprio Jogador)
func _build_portfolio_modal() -> void:
	_portfolio_overlay = _create_modal_backdrop(hide_player_portfolio_modal)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_portfolio_overlay.add_child(center)

	_portfolio_card = PanelContainer.new()
	_portfolio_card.custom_minimum_size = Vector2(640.0 if _is_touch_mode else 580.0, 0.0)
	var card_style: StyleBoxFlat = _make_panel_style("#121D17", "#D4AF37", 18, 2)
	card_style.shadow_size = 26
	card_style.shadow_color = Color(0.0, 0.0, 0.0, 0.65)
	_portfolio_card.add_theme_stylebox_override("panel", card_style)
	center.add_child(_portfolio_card)

	var card_vbox: VBoxContainer = VBoxContainer.new()
	card_vbox.add_theme_constant_override("separation", 0)
	_portfolio_card.add_child(card_vbox)

	_portfolio_banner = PanelContainer.new()
	var b_style: StyleBoxFlat = StyleBoxFlat.new()
	b_style.bg_color = Color("#1F4736")
	b_style.corner_radius_top_left = 16
	b_style.corner_radius_top_right = 16
	_portfolio_banner.add_theme_stylebox_override("panel", b_style)
	card_vbox.add_child(_portfolio_banner)
	_enable_modal_drag(_portfolio_card, _portfolio_banner, _portfolio_overlay)

	var bm: MarginContainer = MarginContainer.new()
	bm.add_theme_constant_override("margin_left", 20)
	bm.add_theme_constant_override("margin_right", 20)
	bm.add_theme_constant_override("margin_top", 14)
	bm.add_theme_constant_override("margin_bottom", 14)
	_portfolio_banner.add_child(bm)

	var header_row: HBoxContainer = HBoxContainer.new()
	header_row.add_theme_constant_override("separation", 12)
	header_row.alignment = BoxContainer.ALIGNMENT_CENTER
	bm.add_child(header_row)

	var av_sz: float = 52.0 if _is_touch_mode else 46.0
	_portfolio_avatar_frame = PanelContainer.new()
	_portfolio_avatar_frame.custom_minimum_size = Vector2(av_sz, av_sz)
	var af_style: StyleBoxFlat = _make_panel_style("#0D1611", "#FFFDF5", 12, 2)
	af_style.content_margin_left = 3.0
	af_style.content_margin_right = 3.0
	af_style.content_margin_top = 3.0
	af_style.content_margin_bottom = 3.0
	_portfolio_avatar_frame.add_theme_stylebox_override("panel", af_style)
	header_row.add_child(_portfolio_avatar_frame)

	_portfolio_avatar_tex = TextureRect.new()
	_portfolio_avatar_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portfolio_avatar_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_portfolio_avatar_frame.add_child(_portfolio_avatar_tex)

	var hdr_info: VBoxContainer = VBoxContainer.new()
	hdr_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr_info.add_theme_constant_override("separation", 2)
	header_row.add_child(hdr_info)

	_portfolio_name_label = Label.new()
	_portfolio_name_label.text = "Estanceiro"
	if _bold_font != null:
		_portfolio_name_label.add_theme_font_override("font", _bold_font)
	_portfolio_name_label.add_theme_font_size_override("font_size", _fs(19.0))
	_portfolio_name_label.add_theme_color_override("font_color", Color("#FFFDF5"))
	hdr_info.add_child(_portfolio_name_label)

	_portfolio_meta_label = Label.new()
	_portfolio_meta_label.text = ""
	_portfolio_meta_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_portfolio_meta_label.add_theme_font_size_override("font_size", _fs(12.0))
	_portfolio_meta_label.add_theme_color_override("font_color", Color("#E6F2EC"))
	hdr_info.add_child(_portfolio_meta_label)

	_portfolio_passes_badge = PanelContainer.new()
	_portfolio_passes_badge.visible = false
	_portfolio_passes_badge.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var passes_sb: StyleBoxFlat = _make_panel_style("#132519", "#D4A017", 8, 1)
	passes_sb.content_margin_left = 8.0
	passes_sb.content_margin_right = 8.0
	passes_sb.content_margin_top = 3.0
	passes_sb.content_margin_bottom = 3.0
	_portfolio_passes_badge.add_theme_stylebox_override("panel", passes_sb)
	hdr_info.add_child(_portfolio_passes_badge)

	_portfolio_passes_label = Label.new()
	_portfolio_passes_label.text = "🎫 0 Passes de Porteira"
	if _bold_font != null:
		_portfolio_passes_label.add_theme_font_override("font", _bold_font)
	_portfolio_passes_label.add_theme_font_size_override("font_size", _fs(11.5))
	_portfolio_passes_label.add_theme_color_override("font_color", Color("#F8D568"))
	_portfolio_passes_badge.add_child(_portfolio_passes_label)

	_portfolio_money_label = Label.new()
	_portfolio_money_label.text = "P$ 0"
	_portfolio_money_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	if _bold_font != null:
		_portfolio_money_label.add_theme_font_override("font", _bold_font)
	_portfolio_money_label.add_theme_font_size_override("font_size", _fs(19.0))
	_portfolio_money_label.add_theme_color_override("font_color", Color("#FFFDF5"))
	header_row.add_child(_portfolio_money_label)

	var body_m: MarginContainer = MarginContainer.new()
	body_m.add_theme_constant_override("margin_left", 20)
	body_m.add_theme_constant_override("margin_right", 20)
	body_m.add_theme_constant_override("margin_top", 14)
	body_m.add_theme_constant_override("margin_bottom", 18)
	card_vbox.add_child(body_m)

	var body_vb: VBoxContainer = VBoxContainer.new()
	body_vb.add_theme_constant_override("separation", 12)
	body_m.add_child(body_vb)

	_portfolio_monopoly_wrap = VBoxContainer.new()
	_portfolio_monopoly_wrap.add_theme_constant_override("separation", 5)
	_portfolio_monopoly_wrap.visible = false
	body_vb.add_child(_portfolio_monopoly_wrap)

	var mono_hdr: Label = Label.new()
	mono_hdr.text = "GRUPOS COMPLETOS (MONOPÓLIO — ALUGUEL 2×)"
	if _bold_font != null:
		mono_hdr.add_theme_font_override("font", _bold_font)
	mono_hdr.add_theme_font_size_override("font_size", _fs(11.0))
	mono_hdr.add_theme_color_override("font_color", Color("#F5CA5C"))
	_portfolio_monopoly_wrap.add_child(mono_hdr)

	_portfolio_monopoly_box = HFlowContainer.new()
	_portfolio_monopoly_box.add_theme_constant_override("h_separation", 6)
	_portfolio_monopoly_box.add_theme_constant_override("v_separation", 6)
	_portfolio_monopoly_wrap.add_child(_portfolio_monopoly_box)

	var list_hdr: Label = Label.new()
	list_hdr.text = "ESCRITURAS E HIPOTECAS (TOQUE PARA ABRIR A CARTA)"
	if _bold_font != null:
		list_hdr.add_theme_font_override("font", _bold_font)
	list_hdr.add_theme_font_size_override("font_size", _fs(11.0))
	list_hdr.add_theme_color_override("font_color", Color("#A7C2B2"))
	body_vb.add_child(list_hdr)

	_portfolio_debt_banner = PanelContainer.new()
	_portfolio_debt_banner.visible = false
	var db_sb: StyleBoxFlat = _make_panel_style("#3D1B1E", "#FF758F", 9, 1)
	db_sb.content_margin_left = 10.0
	db_sb.content_margin_right = 10.0
	db_sb.content_margin_top = 6.0
	db_sb.content_margin_bottom = 6.0
	_portfolio_debt_banner.add_theme_stylebox_override("panel", db_sb)
	body_vb.add_child(_portfolio_debt_banner)

	_portfolio_debt_label = Label.new()
	_portfolio_debt_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_portfolio_debt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if _bold_font != null:
		_portfolio_debt_label.add_theme_font_override("font", _bold_font)
	_portfolio_debt_label.add_theme_font_size_override("font_size", _fs(12.0))
	_portfolio_debt_label.add_theme_color_override("font_color", Color("#FFD6DD"))
	_portfolio_debt_banner.add_child(_portfolio_debt_label)

	var filter_row: HFlowContainer = HFlowContainer.new()
	filter_row.add_theme_constant_override("h_separation", 6)
	filter_row.add_theme_constant_override("v_separation", 6)
	body_vb.add_child(filter_row)
	_portfolio_filter_btns.clear()
	var filter_specs: Array[Array] = [
		["all", "Todas"],
		["mine", "Minhas"],
		["team", "Equipe"],
		["mortgaged", "Hipotecadas"],
		["free", "Livres"]
	]
	for spec: Array in filter_specs:
		var f_key: String = str(spec[0])
		var f_btn: Button = Button.new()
		f_btn.text = str(spec[1])
		f_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if _is_touch_mode:
			f_btn.custom_minimum_size = Vector2(0.0, UIStyleTokens.TOUCH_MIN_HEIGHT)
		f_btn.pressed.connect(func() -> void: _set_portfolio_filter(f_key))
		filter_row.add_child(f_btn)
		_portfolio_filter_btns[f_key] = f_btn

	_portfolio_scroll = ScrollContainer.new()
	_portfolio_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_portfolio_scroll.custom_minimum_size = Vector2(0.0, 340.0)
	_portfolio_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_portfolio_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	UIStyleTokens.configure_touch_scroll(_portfolio_scroll)
	body_vb.add_child(_portfolio_scroll)

	var scroll_inner: VBoxContainer = VBoxContainer.new()
	scroll_inner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll_inner.add_theme_constant_override("separation", 7)
	_portfolio_scroll.add_child(scroll_inner)

	_portfolio_empty_label = Label.new()
	_portfolio_empty_label.text = "Este estanceiro ainda não possui escrituras."
	_portfolio_empty_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_portfolio_empty_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_portfolio_empty_label.add_theme_font_size_override("font_size", _fs(13.5))
	_portfolio_empty_label.add_theme_color_override("font_color", Color("#8FA899"))
	scroll_inner.add_child(_portfolio_empty_label)

	_portfolio_list_box = VBoxContainer.new()
	_portfolio_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_portfolio_list_box.add_theme_constant_override("separation", 7)
	scroll_inner.add_child(_portfolio_list_box)

	var p_btn_row: HBoxContainer = HBoxContainer.new()
	p_btn_row.add_theme_constant_override("separation", 10)
	body_vb.add_child(p_btn_row)

	_portfolio_cart_btn = Button.new()
	_portfolio_cart_btn.text = "Carrinho de Obras"
	_portfolio_cart_btn.visible = false
	_portfolio_cart_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_apply_button_theme(_portfolio_cart_btn, "#1D4A38", "#27644C", "#143528", "#52B788", Color("#E4FFF2"), true, _bh(42.0), _fs(13.5), 12.0, true)
	_portfolio_cart_btn.pressed.connect(func() -> void:
		hide_player_portfolio_modal()
		show_construction_cart_modal("")
	)
	p_btn_row.add_child(_portfolio_cart_btn)

	var btn_close: Button = Button.new()
	btn_close.text = "Fechar" if _is_touch_mode else "Fechar [ESC]"
	btn_close.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_apply_button_theme(btn_close, "#213329", "#2E473A", "#17241D", "#D4AF37", Color.WHITE, false, _bh(42.0), _fs(14.0), 14.0, true)
	btn_close.pressed.connect(hide_player_portfolio_modal)
	p_btn_row.add_child(btn_close)

func show_player_portfolio_modal(info: Dictionary) -> void:
	if _portfolio_overlay == null:
		return
	_portfolio_last_info = info.duplicate(true)
	_portfolio_open_pid = int(info.get("id", -1))
	_render_portfolio_modal_contents()
	_portfolio_overlay.visible = true

func _set_portfolio_filter(filter_key: String) -> void:
	_portfolio_filter = filter_key
	if not _portfolio_last_info.is_empty():
		_render_portfolio_modal_contents()

func _render_portfolio_modal_contents() -> void:
	var info: Dictionary = _portfolio_last_info
	for ch: Node in _portfolio_monopoly_box.get_children():
		ch.queue_free()
	for ch: Node in _portfolio_list_box.get_children():
		ch.queue_free()

	var info_pid: int = int(info.get("id", -1))
	var p_name: String = str(info.get("name", "Estanceiro"))
	var is_bot: bool = bool(info.get("is_bot", false))
	var is_bankrupt: bool = bool(info.get("is_bankrupt", false))
	var in_jail: bool = bool(info.get("in_jail", false))
	var jail_cards: int = int(info.get("jail_free_cards", 0))
	var money: int = int(info.get("money", 0))
	var max_liq: int = int(info.get("max_liquidatable", 0))
	var can_manage_owner: bool = bool(info.get("can_manage_owner", false))
	var pawn_id: String = str(info.get("pawn_id", "cuia"))
	var pawn_name: String = str(info.get("pawn_name", ""))
	var p_color: Color = info.get("color", Color("#2A9D8F"))
	var houses_total: int = int(info.get("houses_total", 0))
	var hotels_total: int = int(info.get("hotels_total", 0))
	var mortgaged_count: int = int(info.get("mortgaged_count", 0))
	var monopolies: Array = info.get("monopolies", [])
	var deeds: Array = info.get("deeds", [])

	var b_style: StyleBoxFlat = StyleBoxFlat.new()
	b_style.bg_color = p_color.darkened(0.22)
	b_style.corner_radius_top_left = 16
	b_style.corner_radius_top_right = 16
	_portfolio_banner.add_theme_stylebox_override("panel", b_style)

	var text_col: Color = Color("#101713") if b_style.bg_color.get_luminance() > 0.52 else Color("#FFFDF5")
	var sub_col: Color = Color("#203028") if b_style.bg_color.get_luminance() > 0.52 else Color("#E4F2EA")
	_portfolio_avatar_tex.texture = _try_load_pawn_art(pawn_id)
	var team_name: String = str(info.get("team_name", ""))
	var base_disp: String = "%s [BOT]" % p_name if is_bot else p_name
	_portfolio_name_label.text = "%s • %s" % [base_disp, team_name] if team_name != "" else base_disp
	_portfolio_name_label.add_theme_color_override("font_color", text_col)
	_portfolio_money_label.text = "FALIDO" if is_bankrupt else _format_brl(money)
	_portfolio_money_label.add_theme_color_override("font_color", text_col)

	var summary_parts: Array[String] = []
	if pawn_name != "":
		summary_parts.append(pawn_name)
	summary_parts.append("%d escritura(s)" % deeds.size())
	if houses_total > 0 or hotels_total > 0:
		summary_parts.append("%d casa(s) • %d hotel(is)" % [houses_total, hotels_total])
	if mortgaged_count > 0:
		summary_parts.append("%d hipotecada(s)" % mortgaged_count)
	if in_jail:
		summary_parts.append("NO XADREZ")
	if jail_cards > 0:
		summary_parts.append("Carta Livre x%d" % jail_cards)
	_portfolio_meta_label.text = " • ".join(summary_parts)
	_portfolio_meta_label.add_theme_color_override("font_color", sub_col)

	var show_passes: bool = bool(info.get("is_dynamic_mode", _cached_is_dynamic_mode))
	var passes_count: int = maxi(0, int(info.get("passes_porteira", _get_player_passes_count(info_pid))))
	if _portfolio_passes_badge != null:
		_portfolio_passes_badge.visible = show_passes
	if _portfolio_passes_label != null:
		_portfolio_passes_label.text = "🎫 %d Passes de Porteira" % passes_count

	if _portfolio_debt_banner != null and _portfolio_debt_label != null:
		var show_debt: bool = (not is_bankrupt) and (money < 0)
		_portfolio_debt_banner.visible = show_debt
		if show_debt:
			_portfolio_debt_label.text = "DÍVIDA: -%s • Máximo liquidável em bens: %s (use os botões abaixo)" % [_format_brl(absi(money)), _format_brl(max_liq)]

	var free_entries: Array[Dictionary] = []
	for t_idx: int in range(_cached_tiles.size()):
		var t_def: Dictionary = _cached_tiles[t_idx]
		var t_type: String = str(t_def.get("type", ""))
		if (t_type == "PROPERTY" or t_type == "COMPANY") and not _cached_owners_map.has(t_idx):
			var g_lbl: String = str(t_def.get("group", ""))
			if g_lbl == "":
				g_lbl = "Companhia" if t_type == "COMPANY" else "Outros"
			var col_hex: String = str(t_def.get("color", ""))
			if col_hex == "":
				col_hex = "#4EA8DE" if t_type == "COMPANY" else "#365C4E"
			var price_v: int = int(t_def.get("price", 0))
			free_entries.append({
				"tile_index": t_idx,
				"name": str(t_def.get("name", "Lote %d" % t_idx)),
				"group": g_lbl,
				"color_hex": col_hex,
				"price": price_v,
				"mortgage_value": int(t_def.get("mortgage", floori(float(price_v) * 0.5))),
				"tile_type": t_type
			})

	var count_all: int = deeds.size()
	var count_mine: int = 0
	var count_team: int = deeds.size()
	var count_mortgaged: int = 0
	var count_free: int = free_entries.size()
	for d_item: Variant in deeds:
		if d_item is Dictionary:
			var dd: Dictionary = d_item
			if int(dd.get("owner_id", info_pid)) == info_pid:
				count_mine += 1
			if bool(dd.get("is_mortgaged", false)):
				count_mortgaged += 1

	if _portfolio_filter == "team" and not _cached_is_team_mode:
		_portfolio_filter = "all"
	if _portfolio_filter == "mortgageable":
		_portfolio_filter = "all"

	if _portfolio_filter_btns.has("all"):
		_portfolio_filter_btns["all"].text = "Todas (%d)" % count_all
	if _portfolio_filter_btns.has("mine"):
		_portfolio_filter_btns["mine"].visible = _cached_is_team_mode
		_portfolio_filter_btns["mine"].text = "Minhas (%d)" % count_mine
	if _portfolio_filter_btns.has("team"):
		_portfolio_filter_btns["team"].visible = _cached_is_team_mode
		_portfolio_filter_btns["team"].text = "Equipe (%d)" % count_team
	if _portfolio_filter_btns.has("mortgaged"):
		_portfolio_filter_btns["mortgaged"].text = "Hipotecadas (%d)" % count_mortgaged
	if _portfolio_filter_btns.has("free"):
		_portfolio_filter_btns["free"].text = "Livres (%d)" % count_free
	for f_key: String in _portfolio_filter_btns.keys():
		_style_seg_btn(_portfolio_filter_btns[f_key], f_key == _portfolio_filter)

	_portfolio_monopoly_wrap.visible = not monopolies.is_empty()
	for m_entry: Variant in monopolies:
		if not (m_entry is Dictionary):
			continue
		var m_dict: Dictionary = m_entry
		var m_group: String = str(m_dict.get("group", ""))
		var m_hex: String = str(m_dict.get("color_hex", "#E9C46A"))
		var badge: PanelContainer = PanelContainer.new()
		var badge_sb: StyleBoxFlat = _make_panel_style("#18281F", "#F5CA5C", 8, 2)
		badge_sb.border_width_left = 7
		badge_sb.border_color = Color(m_hex)
		badge_sb.content_margin_left = 10.0
		badge_sb.content_margin_right = 10.0
		badge_sb.content_margin_top = 4.0
		badge_sb.content_margin_bottom = 4.0
		badge.add_theme_stylebox_override("panel", badge_sb)
		var b_lbl: Label = Label.new()
		b_lbl.text = "★ %s" % m_group
		if _bold_font != null:
			b_lbl.add_theme_font_override("font", _bold_font)
		b_lbl.add_theme_font_size_override("font_size", _fs(11.5))
		b_lbl.add_theme_color_override("font_color", Color("#FFF3C4"))
		badge.add_child(b_lbl)
		_portfolio_monopoly_box.add_child(badge)

	var group_total_counts: Dictionary[String, int] = {}
	for t_def2: Dictionary in _cached_tiles:
		var g2: String = str(t_def2.get("group", ""))
		if g2 != "":
			group_total_counts[g2] = int(group_total_counts.get(g2, 0)) + 1

	var shown_count: int = 0
	if _portfolio_filter == "free":
		var free_groups_order: Array[String] = []
		var free_buckets: Dictionary[String, Array] = {}
		for fe: Dictionary in free_entries:
			var fg: String = str(fe.get("group", "Outros"))
			if not free_buckets.has(fg):
				free_buckets[fg] = []
				free_groups_order.append(fg)
			(free_buckets[fg] as Array).append(fe)

		for fg: String in free_groups_order:
			var bucket: Array = free_buckets[fg]
			if bucket.is_empty():
				continue
			var g_hex: String = str((bucket[0] as Dictionary).get("color_hex", "#4EA8DE"))
			var g_hdr_lbl: Label = Label.new()
			g_hdr_lbl.text = "%s • %d livre(s)" % [fg.replace("_", " "), bucket.size()]
			if _bold_font != null:
				g_hdr_lbl.add_theme_font_override("font", _bold_font)
			g_hdr_lbl.add_theme_font_size_override("font_size", _fs(11.5))
			g_hdr_lbl.add_theme_color_override("font_color", Color(g_hex).lightened(0.25))
			_portfolio_list_box.add_child(g_hdr_lbl)

			for fe_v: Variant in bucket:
				var fe: Dictionary = fe_v as Dictionary
				shown_count += 1
				var f_tid: int = int(fe.get("tile_index", -1))
				var free_card: PanelContainer = PanelContainer.new()
				var fc_sb: StyleBoxFlat = _make_panel_style("#12201A", "#2D473A", 10, 1)
				fc_sb.border_width_left = 9
				fc_sb.border_color = Color(g_hex)
				fc_sb.content_margin_left = 12.0
				fc_sb.content_margin_right = 12.0
				fc_sb.content_margin_top = 8.0
				fc_sb.content_margin_bottom = 8.0
				free_card.add_theme_stylebox_override("panel", fc_sb)
				if _is_touch_mode:
					free_card.custom_minimum_size = Vector2(0.0, UIStyleTokens.TOUCH_MIN_HEIGHT)
				free_card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
				var free_ref: int = f_tid
				UIStyleTokens.bind_tap_callback(free_card, func() -> void:
					if free_ref >= 0:
						hide_player_portfolio_modal()
						inspect_tile_requested.emit(free_ref)
				)
				_portfolio_list_box.add_child(free_card)

				var f_hb: HBoxContainer = HBoxContainer.new()
				f_hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
				f_hb.add_theme_constant_override("separation", 10)
				free_card.add_child(f_hb)

				var f_name: Label = Label.new()
				f_name.text = str(fe.get("name", "Lote"))
				f_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				f_name.mouse_filter = Control.MOUSE_FILTER_IGNORE
				if _bold_font != null:
					f_name.add_theme_font_override("font", _bold_font)
				f_name.add_theme_font_size_override("font_size", _fs(13.5))
				f_name.add_theme_color_override("font_color", Color("#FFFDF5"))
				f_hb.add_child(f_name)

				var f_price: Label = Label.new()
				f_price.text = "%s • Hip. %s" % [UIStyleTokens.format_pila(int(fe.get("price", 0))), UIStyleTokens.format_pila(int(fe.get("mortgage_value", 0)))]
				f_price.mouse_filter = Control.MOUSE_FILTER_IGNORE
				f_price.add_theme_font_size_override("font_size", _fs(12.0))
				f_price.add_theme_color_override("font_color", Color("#7BF1A8"))
				f_hb.add_child(f_price)
	else:
		var grouped_order: Array[String] = []
		var grouped_deeds: Dictionary[String, Array] = {}
		var group_owned_cnt: Dictionary[String, int] = {}
		for d_entry: Variant in deeds:
			if not (d_entry is Dictionary):
				continue
			var d: Dictionary = d_entry
			var d_group_key: String = str(d.get("group", "Outros"))
			if d_group_key == "":
				d_group_key = "Outros"
			group_owned_cnt[d_group_key] = int(group_owned_cnt.get(d_group_key, 0)) + 1
			var is_mort: bool = bool(d.get("is_mortgaged", false))
			var d_owner_id: int = int(d.get("owner_id", info_pid))
			if _portfolio_filter == "mortgaged" and not is_mort:
				continue
			if _portfolio_filter == "mine" and d_owner_id != info_pid:
				continue
			if not grouped_deeds.has(d_group_key):
				grouped_deeds[d_group_key] = []
				grouped_order.append(d_group_key)
			(grouped_deeds[d_group_key] as Array).append(d)

		for g_key: String in grouped_order:
			var g_list: Array = grouped_deeds[g_key]
			if g_list.is_empty():
				continue
			g_list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
				return int(a.get("tile_index", 0)) < int(b.get("tile_index", 0))
			)
			var g_col_hex: String = str((g_list[0] as Dictionary).get("color_hex", "#4EA8DE"))
			var g_tot: int = int(group_total_counts.get(g_key, g_list.size()))
			var g_ow: int = int(group_owned_cnt.get(g_key, g_list.size()))
			var g_hdr: Label = Label.new()
			var mono_mark: String = " ★ MONOPÓLIO" if bool((g_list[0] as Dictionary).get("has_monopoly", false)) else ""
			g_hdr.text = "%s (%d/%d)%s" % [g_key.replace("_", " "), g_ow, maxi(1, g_tot), mono_mark]
			if _bold_font != null:
				g_hdr.add_theme_font_override("font", _bold_font)
			g_hdr.add_theme_font_size_override("font_size", _fs(11.5))
			g_hdr.add_theme_color_override("font_color", Color("#F5CA5C") if mono_mark != "" else Color(g_col_hex).lightened(0.25))
			_portfolio_list_box.add_child(g_hdr)

			for d_item_v: Variant in g_list:
				var d: Dictionary = d_item_v as Dictionary
				var tid: int = int(d.get("tile_index", -1))
				var d_name: String = str(d.get("name", "Propriedade"))
				var d_hex: String = str(d.get("color_hex", "#4EA8DE"))
				var d_group: String = str(d.get("group", ""))
				var b_lvl: int = int(d.get("building_level", 0))
				var is_mort: bool = bool(d.get("is_mortgaged", false))
				var has_mono: bool = bool(d.get("has_monopoly", false))
				var rent_txt: String = str(d.get("rent_text", ""))
				shown_count += 1

				var row_card: PanelContainer = PanelContainer.new()
				var rc_sb: StyleBoxFlat = _make_panel_style("#16231C" if not is_mort else "#23191B", "#F5CA5C" if has_mono else "#283D32", 10, 2 if has_mono else 1)
				rc_sb.border_width_left = 9
				rc_sb.border_color = Color(d_hex)
				rc_sb.content_margin_left = 12.0
				rc_sb.content_margin_right = 12.0
				rc_sb.content_margin_top = 8.0
				rc_sb.content_margin_bottom = 8.0
				row_card.add_theme_stylebox_override("panel", rc_sb)
				if _is_touch_mode:
					row_card.custom_minimum_size = Vector2(0.0, UIStyleTokens.TOUCH_MIN_HEIGHT)
				row_card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
				var tile_ref: int = tid
				UIStyleTokens.bind_tap_callback(row_card, func() -> void:
					if tile_ref >= 0:
						hide_player_portfolio_modal()
						inspect_tile_requested.emit(tile_ref)
				)
				_portfolio_list_box.add_child(row_card)

				var row_vb: VBoxContainer = VBoxContainer.new()
				row_vb.add_theme_constant_override("separation", 6)
				row_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
				row_card.add_child(row_vb)

				var r_hb: HBoxContainer = HBoxContainer.new()
				r_hb.add_theme_constant_override("separation", 10)
				r_hb.alignment = BoxContainer.ALIGNMENT_CENTER
				r_hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
				row_vb.add_child(r_hb)

				var left_vb: VBoxContainer = VBoxContainer.new()
				left_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				left_vb.add_theme_constant_override("separation", 2)
				left_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
				r_hb.add_child(left_vb)

				var title_lbl: Label = Label.new()
				title_lbl.text = d_name
				title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
				if _bold_font != null:
					title_lbl.add_theme_font_override("font", _bold_font)
				title_lbl.add_theme_font_size_override("font_size", _fs(13.5))
				title_lbl.add_theme_color_override("font_color", Color("#C9A5A8") if is_mort else Color("#FFFDF5"))
				left_vb.add_child(title_lbl)

				var sub_parts: Array[String] = []
				if d_group != "":
					sub_parts.append(d_group)
				if rent_txt != "":
					sub_parts.append(rent_txt)
				var sub_lbl: Label = Label.new()
				sub_lbl.text = " • ".join(sub_parts)
				sub_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
				sub_lbl.add_theme_font_size_override("font_size", _fs(11.5))
				sub_lbl.add_theme_color_override("font_color", Color("#9CB6A7"))
				left_vb.add_child(sub_lbl)

				var status_hb: HBoxContainer = HBoxContainer.new()
				status_hb.add_theme_constant_override("separation", 6)
				status_hb.alignment = BoxContainer.ALIGNMENT_END
				status_hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
				r_hb.add_child(status_hb)

				if is_mort:
					status_hb.add_child(_make_status_pill("HIPOTECADA", "#4A1E22", "#FF6B6B", Color("#FFD0D0")))
				elif b_lvl >= 5:
					status_hb.add_child(_make_status_pill("ESTÂNCIA", "#52161E", "#F5CA5C", Color("#FFE89E")))
				elif b_lvl > 0:
					var c_txt: String = "1 CASA" if b_lvl == 1 else "%d CASAS" % b_lvl
					status_hb.add_child(_make_status_pill(c_txt, "#163D2C", "#52B788", Color("#B7FFD6")))
				elif has_mono:
					status_hb.add_child(_make_status_pill("★ 2×", "#3A2F12", "#F5CA5C", Color("#FFF3C4")))
				else:
					status_hb.add_child(_make_status_pill("TERRENO" if str(d.get("tile_type", "")) == "PROPERTY" else "CIA", "#192620", "#355043", Color("#B5C9BD")))

				if is_mort:
					var port_cd: int = _get_fim_de_safra_countdown(tid)
					if port_cd >= 0:
						row_vb.add_child(_make_fim_de_safra_warning(port_cd))

				if can_manage_owner:
					var can_sell: bool = bool(d.get("can_sell_building", false))
					var can_mort: bool = bool(d.get("can_mortgage", false))
					if can_sell or can_mort:
						var q_row: HBoxContainer = HBoxContainer.new()
						q_row.add_theme_constant_override("separation", 6)
						row_vb.add_child(q_row)
						var q_h: float = maxf(UIStyleTokens.TOUCH_MIN_HEIGHT, _bh(34.0)) if _is_touch_mode else _bh(32.0)
						var q_fs: int = _fs(11.5)
						if can_sell:
							var q_sell: Button = Button.new()
							q_sell.text = str(d.get("sell_building_label", "-Casa"))
							q_sell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
							_apply_button_theme(q_sell, "#3D2724", "#553631", "#2B1B19", "#C46E5F", Color.WHITE, false, q_h, q_fs, 8.0, true)
							q_sell.pressed.connect(func() -> void: sell_building_pressed.emit(tile_ref))
							q_row.add_child(q_sell)
						if can_mort:
							var q_mort: Button = Button.new()
							q_mort.text = str(d.get("mortgage_label", "Hipotecar"))
							q_mort.size_flags_horizontal = Control.SIZE_EXPAND_FILL
							if is_mort:
								_apply_button_theme(q_mort, "#1B4236", "#255949", "#132E26", "#52B788", Color("#E8FFF2"), false, q_h, q_fs, 8.0, true)
							else:
								_apply_button_theme(q_mort, "#2B323C", "#3B4553", "#1F242B", "#8FA3B8", Color.WHITE, false, q_h, q_fs, 8.0, true)
							q_mort.pressed.connect(func() -> void: mortgage_pressed.emit(tile_ref))
							q_row.add_child(q_mort)

	_portfolio_empty_label.visible = (shown_count == 0)
	if _portfolio_filter == "free" and shown_count == 0:
		_portfolio_empty_label.text = "Não há terrenos ou companhias livres no momento."
	elif deeds.is_empty():
		_portfolio_empty_label.text = "Este estanceiro ainda não possui escrituras."
	elif shown_count == 0:
		_portfolio_empty_label.text = "Nenhuma escritura corresponde ao filtro selecionado."
	if _portfolio_cart_btn != null:
		var can_cart_here: bool = (
			not _cached_is_bot_turn
			and info_pid >= 0
			and info_pid == _cached_active_pid
			and not monopolies.is_empty()
		)
		_portfolio_cart_btn.visible = can_cart_here
	UIStyleTokens.configure_touch_scroll(_portfolio_scroll)

func _make_status_pill(txt: String, bg_hex: String, border_hex: String, text_col: Color) -> PanelContainer:
	var pill: PanelContainer = PanelContainer.new()
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb: StyleBoxFlat = _make_panel_style(bg_hex, border_hex, 6, 1)
	sb.content_margin_left = 8.0
	sb.content_margin_right = 8.0
	sb.content_margin_top = 3.0
	sb.content_margin_bottom = 3.0
	pill.add_theme_stylebox_override("panel", sb)
	var lbl: Label = Label.new()
	lbl.text = txt
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _bold_font != null:
		lbl.add_theme_font_override("font", _bold_font)
	lbl.add_theme_font_size_override("font_size", _fs(10.5))
	lbl.add_theme_color_override("font_color", text_col)
	pill.add_child(lbl)
	return pill

func hide_player_portfolio_modal() -> void:
	_portfolio_open_pid = -1
	if _portfolio_overlay != null:
		_portfolio_overlay.visible = false

func get_open_portfolio_player_id() -> int:
	if _portfolio_overlay != null and _portfolio_overlay.visible:
		return _portfolio_open_pid
	return -1

# 9. Modal de Carrinho de Obras (Construção/Venda Equilibrada em Lote nos Monopólios)
func _build_construction_cart_modal() -> void:
	_cart_overlay = _create_modal_backdrop(hide_construction_cart_modal)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cart_overlay.add_child(center)

	_cart_card = PanelContainer.new()
	_cart_card.custom_minimum_size = Vector2(680.0 if _is_touch_mode else 620.0, 0.0)
	var card_style: StyleBoxFlat = _make_panel_style("#121E18", "#52B788", 18, 2)
	card_style.shadow_size = 26
	card_style.shadow_color = Color(0.0, 0.0, 0.0, 0.65)
	_cart_card.add_theme_stylebox_override("panel", card_style)
	center.add_child(_cart_card)

	var margin: MarginContainer = MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 22)
	margin.add_theme_constant_override("margin_right", 22)
	margin.add_theme_constant_override("margin_top", 18)
	margin.add_theme_constant_override("margin_bottom", 18)
	_cart_card.add_child(margin)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	margin.add_child(vbox)

	var hdr_row: HBoxContainer = HBoxContainer.new()
	hdr_row.add_theme_constant_override("separation", 10)
	vbox.add_child(hdr_row)
	_enable_modal_drag(_cart_card, hdr_row, _cart_overlay)

	var title_vb: VBoxContainer = VBoxContainer.new()
	title_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_vb.add_theme_constant_override("separation", 2)
	hdr_row.add_child(title_vb)

	var title_lbl: Label = Label.new()
	title_lbl.text = "CARRINHO DE OBRAS (MONOPÓLIOS)"
	if _bold_font != null:
		title_lbl.add_theme_font_override("font", _bold_font)
	title_lbl.add_theme_font_size_override("font_size", _fs(18.0))
	title_lbl.add_theme_color_override("font_color", Color("#9CF6B8"))
	title_vb.add_child(title_lbl)

	var sub_lbl: Label = Label.new()
	sub_lbl.text = "Planeje casas e hotéis respeitando o equilíbrio por grupo e o estoque do Banco."
	sub_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub_lbl.add_theme_font_size_override("font_size", _fs(11.5))
	sub_lbl.add_theme_color_override("font_color", Color("#A7C2B2"))
	title_vb.add_child(sub_lbl)

	_cart_bank_label = Label.new()
	_cart_bank_label.text = "Banco: %dC • %dH" % [_cached_max_houses_bank, _cached_max_hotels_bank]
	_cart_bank_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	if _bold_font != null:
		_cart_bank_label.add_theme_font_override("font", _bold_font)
	_cart_bank_label.add_theme_font_size_override("font_size", _fs(12.5))
	_cart_bank_label.add_theme_color_override("font_color", Color("#F5CA5C"))
	hdr_row.add_child(_cart_bank_label)

	_cart_scroll = ScrollContainer.new()
	_cart_scroll.custom_minimum_size = Vector2(0.0, 360.0 if _is_touch_mode else 320.0)
	_cart_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_cart_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	vbox.add_child(_cart_scroll)

	_cart_list_box = VBoxContainer.new()
	_cart_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_cart_list_box.add_theme_constant_override("separation", 10)
	_cart_scroll.add_child(_cart_list_box)

	var summary_panel: PanelContainer = PanelContainer.new()
	var sum_sb: StyleBoxFlat = _make_panel_style("#0E1712", "#2F4E3F", 10, 1)
	sum_sb.content_margin_left = 12.0
	sum_sb.content_margin_right = 12.0
	sum_sb.content_margin_top = 8.0
	sum_sb.content_margin_bottom = 8.0
	summary_panel.add_theme_stylebox_override("panel", sum_sb)
	vbox.add_child(summary_panel)

	_cart_summary_label = Label.new()
	_cart_summary_label.text = ""
	_cart_summary_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_cart_summary_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if _bold_font != null:
		_cart_summary_label.add_theme_font_override("font", _bold_font)
	_cart_summary_label.add_theme_font_size_override("font_size", _fs(12.5))
	_cart_summary_label.add_theme_color_override("font_color", Color("#E4F2EA"))
	summary_panel.add_child(_cart_summary_label)

	var btn_row: HBoxContainer = HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 8)
	vbox.add_child(btn_row)

	var btn_reset: Button = Button.new()
	btn_reset.text = "Zerar"
	btn_reset.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_reset.size_flags_stretch_ratio = 0.65
	_apply_button_theme(btn_reset, "#26302B", "#34433C", "#1A221E", "#5A7366", Color("#D8E8DE"), false, _bh(42.0), _fs(13.0), 10.0, true)
	btn_reset.pressed.connect(_reset_cart_draft)
	btn_row.add_child(btn_reset)

	var btn_cancel: Button = Button.new()
	btn_cancel.text = "Cancelar"
	btn_cancel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_cancel.size_flags_stretch_ratio = 0.75
	_apply_button_theme(btn_cancel, "#242D29", "#33403A", "#19201D", "#6C8477", Color.WHITE, false, _bh(42.0), _fs(13.5), 10.0, true)
	btn_cancel.pressed.connect(hide_construction_cart_modal)
	btn_row.add_child(btn_cancel)

	_cart_confirm_btn = Button.new()
	_cart_confirm_btn.text = "Confirmar Obras"
	_cart_confirm_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_cart_confirm_btn.size_flags_stretch_ratio = 1.4
	_apply_button_theme(_cart_confirm_btn, "#227557", "#2C946E", "#185740", "#A8FF78", Color.WHITE, true, _bh(42.0), _fs(14.0), 10.0, true)
	_cart_confirm_btn.pressed.connect(_apply_cart_confirm)
	btn_row.add_child(_cart_confirm_btn)

func show_construction_cart_modal(focus_group: String = "") -> void:
	if _cart_overlay == null or _cached_is_bot_turn:
		return
	if _cached_current_idx < 0 or _cached_current_idx >= _cached_players.size():
		return
	_cart_focus_group = focus_group
	_reset_cart_draft()
	_cart_overlay.visible = true

func hide_construction_cart_modal() -> void:
	if _cart_overlay != null:
		_cart_overlay.visible = false

func _get_allied_owner_ids(player_id: int) -> Array[int]:
	var allied: Array[int] = [player_id]
	var target_team_id: int = -1
	for p: Dictionary in _cached_players:
		if int(p.get("id", -1)) == player_id:
			target_team_id = int(p.get("team_id", -1))
			break
	if target_team_id >= 0:
		for p: Dictionary in _cached_players:
			var other_id: int = int(p.get("id", -1))
			if other_id >= 0 and int(p.get("team_id", -1)) == target_team_id and not (other_id in allied):
				allied.append(other_id)
	return allied

func _reset_cart_draft() -> void:
	_cart_draft_levels.clear()
	if _cached_current_idx >= 0 and _cached_current_idx < _cached_players.size():
		var pid: int = int(_cached_players[_cached_current_idx].get("id", _cached_current_idx))
		var allied_ids: Array[int] = _get_allied_owner_ids(pid)
		var monos: Array[Dictionary] = ConstructionCartHelper.collect_player_monopolies(
			pid, _cached_tiles, _cached_owners_map, _cached_mortgaged_map, allied_ids
		)
		for m: Dictionary in monos:
			var g_tiles: Array = m.get("tiles", [])
			for tid_var: Variant in g_tiles:
				var tid: int = int(tid_var)
				_cart_draft_levels[tid] = clampi(int(_cached_buildings_map.get(tid, 0)), 0, 5)
	_rebuild_construction_cart_ui()

func _step_cart_tile_level(tile_idx: int, delta: int) -> void:
	var cur_lvl: int = int(_cart_draft_levels.get(tile_idx, int(_cached_buildings_map.get(tile_idx, 0))))
	_cart_draft_levels[tile_idx] = clampi(cur_lvl + delta, 0, 5)
	_rebuild_construction_cart_ui()

func _apply_cart_confirm() -> void:
	var payload: Dictionary = {}
	for tid: int in _cart_draft_levels.keys():
		payload[tid] = int(_cart_draft_levels[tid])
	hide_construction_cart_modal()
	build_cart_applied.emit(payload)

func _rebuild_construction_cart_ui() -> void:
	if _cart_list_box == null:
		return
	for child: Node in _cart_list_box.get_children():
		child.queue_free()

	if _cached_current_idx < 0 or _cached_current_idx >= _cached_players.size():
		_cart_summary_label.text = "Nenhum jogador ativo."
		_cart_confirm_btn.disabled = true
		return

	var active_p: Dictionary = _cached_players[_cached_current_idx]
	var active_pid: int = int(active_p.get("id", _cached_current_idx))
	var active_money: int = int(active_p.get("money", 0))
	var allied_ids: Array[int] = _get_allied_owner_ids(active_pid)
	var monos: Array[Dictionary] = ConstructionCartHelper.collect_player_monopolies(
		active_pid, _cached_tiles, _cached_owners_map, _cached_mortgaged_map, allied_ids
	)

	if _cart_focus_group != "":
		var sorted_monos: Array[Dictionary] = []
		for m: Dictionary in monos:
			if str(m.get("group", "")) == _cart_focus_group:
				sorted_monos.append(m)
		for m: Dictionary in monos:
			if str(m.get("group", "")) != _cart_focus_group:
				sorted_monos.append(m)
		monos = sorted_monos

	if monos.is_empty():
		var empty_lbl: Label = Label.new()
		empty_lbl.text = "Você ainda não possui um grupo de cor completo (monopólio) para construir."
		empty_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty_lbl.add_theme_font_size_override("font_size", _fs(13.0))
		empty_lbl.add_theme_color_override("font_color", Color("#9CB6A7"))
		_cart_list_box.add_child(empty_lbl)
		_cart_bank_label.text = "Banco: %dC • %dH" % [_cached_houses_left, _cached_hotels_left]
		_cart_summary_label.text = "Complete todos os terrenos de uma mesma cor para liberar construções."
		_cart_confirm_btn.disabled = true
		return

	var house_mult: float = _get_house_cost_multiplier()
	var eval: Dictionary = ConstructionCartHelper.evaluate_cart_state(
		monos, _cached_tiles, _cached_buildings_map, _cart_draft_levels, _cached_houses_left, _cached_hotels_left, active_money, house_mult
	)
	var proj_houses: int = int(eval.get("projected_houses_left", _cached_houses_left))
	var proj_hotels: int = int(eval.get("projected_hotels_left", _cached_hotels_left))
	var net_cost: int = int(eval.get("net_cost", 0))
	var proj_money: int = int(eval.get("projected_money", active_money))
	var is_valid: bool = bool(eval.get("valid", false))
	var changed_count: int = int(eval.get("changed_count", 0))
	var reason: String = str(eval.get("reason", ""))

	_cart_bank_label.text = "Banco após obras: %dC • %dH" % [proj_houses, proj_hotels]
	_cart_bank_label.add_theme_color_override("font_color", Color("#FF758F") if (proj_houses < 0 or proj_hotels < 0) else Color("#F5CA5C"))

	for m: Dictionary in monos:
		var g_name: String = str(m.get("group", "")).replace("_", " ")
		var g_col_hex: String = str(m.get("color_hex", "#2A9D8F"))
		var any_mort: bool = bool(m.get("any_mortgaged", false))
		var g_tiles: Array = m.get("tiles", [])
		var is_focused: bool = (_cart_focus_group != "" and str(m.get("group", "")) == _cart_focus_group)

		var g_card: PanelContainer = PanelContainer.new()
		var g_sb: StyleBoxFlat = _make_panel_style("#16231C", "#F5CA5C" if is_focused else g_col_hex, 12, 2 if is_focused else 1)
		g_sb.content_margin_left = 12.0
		g_sb.content_margin_right = 12.0
		g_sb.content_margin_top = 10.0
		g_sb.content_margin_bottom = 10.0
		g_card.add_theme_stylebox_override("panel", g_sb)
		_cart_list_box.add_child(g_card)

		var g_vb: VBoxContainer = VBoxContainer.new()
		g_vb.add_theme_constant_override("separation", 6)
		g_card.add_child(g_vb)

		var g_hdr_hb: HBoxContainer = HBoxContainer.new()
		g_hdr_hb.add_theme_constant_override("separation", 8)
		g_vb.add_child(g_hdr_hb)

		var dot: Panel = Panel.new()
		dot.custom_minimum_size = Vector2(12.0, 12.0)
		var dot_sb: StyleBoxFlat = StyleBoxFlat.new()
		dot_sb.bg_color = Color(g_col_hex)
		dot_sb.set_corner_radius_all(3)
		dot.add_theme_stylebox_override("panel", dot_sb)
		g_hdr_hb.add_child(dot)

		var g_title: Label = Label.new()
		g_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		g_title.text = "GRUPO %s%s" % [g_name, " (DESIPOTEQUE ANTES DE CONSTRUIR)" if any_mort else ""]
		if _bold_font != null:
			g_title.add_theme_font_override("font", _bold_font)
		g_title.add_theme_font_size_override("font_size", _fs(12.5))
		g_title.add_theme_color_override("font_color", Color("#FF8FA3") if any_mort else Color("#FFE699"))
		g_hdr_hb.add_child(g_title)

		for tid_var: Variant in g_tiles:
			var tid: int = int(tid_var)
			if tid < 0 or tid >= _cached_tiles.size():
				continue
			var tile: Dictionary = _cached_tiles[tid]
			var base_l: int = clampi(int(_cached_buildings_map.get(tid, 0)), 0, 5)
			var draft_l: int = clampi(int(_cart_draft_levels.get(tid, base_l)), 0, 5)
			var house_cost: int = int(tile.get("house_cost", 50))
			var eff_house_cost: int = maxi(10, roundi(float(house_cost) * house_mult))
			var sell_unit: int = floori(float(house_cost) * 0.5)

			var row_hb: HBoxContainer = HBoxContainer.new()
			row_hb.add_theme_constant_override("separation", 8)
			row_hb.alignment = BoxContainer.ALIGNMENT_CENTER
			g_vb.add_child(row_hb)

			var t_vb: VBoxContainer = VBoxContainer.new()
			t_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			t_vb.add_theme_constant_override("separation", 1)
			row_hb.add_child(t_vb)

			var t_name: Label = Label.new()
			t_name.text = str(tile.get("name", "Lote"))
			t_name.clip_text = true
			if _bold_font != null:
				t_name.add_theme_font_override("font", _bold_font)
			t_name.add_theme_font_size_override("font_size", _fs(13.0))
			t_name.add_theme_color_override("font_color", Color("#FFFDF5"))
			t_vb.add_child(t_name)

			var lvl_now_str: String = "Hotel" if base_l >= 5 else ("%dc" % base_l)
			var lvl_new_str: String = "Hotel" if draft_l >= 5 else ("%dc" % draft_l)
			var t_sub: Label = Label.new()
			var disc_tag: String = " (-20%)" if eff_house_cost < house_cost else ""
			t_sub.text = "Atual: %s -> Plano: %s • Obra %s%s | Venda +%s" % [lvl_now_str, lvl_new_str, _format_brl(eff_house_cost), disc_tag, _format_brl(sell_unit)]
			t_sub.add_theme_font_size_override("font_size", _fs(11.0))
			t_sub.add_theme_color_override("font_color", Color("#9CF6B8") if draft_l != base_l else Color("#9BB5A6"))
			t_vb.add_child(t_sub)

			var step_btn_h: float = _bh(34.0)
			var btn_minus: Button = Button.new()
			btn_minus.text = "−"
			btn_minus.custom_minimum_size = Vector2(40.0 if _is_touch_mode else 34.0, step_btn_h)
			btn_minus.disabled = (draft_l <= 0)
			_apply_button_theme(btn_minus, "#3D2724", "#553631", "#2B1B19", "#C46E5F", Color.WHITE, false, step_btn_h, _fs(15.0), 8.0, true)
			var minus_tid: int = tid
			btn_minus.pressed.connect(func() -> void: _step_cart_tile_level(minus_tid, -1))
			row_hb.add_child(btn_minus)

			var lvl_badge: Label = Label.new()
			lvl_badge.custom_minimum_size = Vector2(56.0, 0.0)
			lvl_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			lvl_badge.text = "HOTEL" if draft_l >= 5 else "%d C" % draft_l
			if _bold_font != null:
				lvl_badge.add_theme_font_override("font", _bold_font)
			lvl_badge.add_theme_font_size_override("font_size", _fs(13.0))
			lvl_badge.add_theme_color_override("font_color", Color("#FFE28A") if draft_l >= 5 else Color("#E8FFF2"))
			row_hb.add_child(lvl_badge)

			var btn_plus: Button = Button.new()
			btn_plus.text = "+"
			btn_plus.custom_minimum_size = Vector2(40.0 if _is_touch_mode else 34.0, step_btn_h)
			btn_plus.disabled = any_mort or (draft_l >= 5)
			_apply_button_theme(btn_plus, "#1D4A38", "#27644C", "#143528", "#52B788", Color.WHITE, false, step_btn_h, _fs(15.0), 8.0, true)
			var plus_tid: int = tid
			btn_plus.pressed.connect(func() -> void: _step_cart_tile_level(plus_tid, 1))
			row_hb.add_child(btn_plus)

	if changed_count == 0:
		_cart_summary_label.text = "Nenhuma alteração pendente. Ajuste + ou − nos terrenos."
		_cart_summary_label.add_theme_color_override("font_color", Color("#BDD3C6"))
		_cart_confirm_btn.text = "Confirmar Obras"
		_cart_confirm_btn.disabled = true
	elif not is_valid:
		_cart_summary_label.text = reason
		_cart_summary_label.add_theme_color_override("font_color", Color("#FF8FA3"))
		_cart_confirm_btn.text = "Ajustar Carrinho"
		_cart_confirm_btn.disabled = true
	else:
		var cost_txt: String = ("Custo líquido: %s" % _format_brl(net_cost)) if net_cost > 0 else (("Reembolso líquido: +%s" % _format_brl(absi(net_cost))) if net_cost < 0 else "Troca neutra (P$ 0)")
		_cart_summary_label.text = "%s • Saldo projetado: %s" % [cost_txt, _format_brl(proj_money)]
		_cart_summary_label.add_theme_color_override("font_color", Color("#A8FF78"))
		_cart_confirm_btn.text = "Confirmar (%d lote%s)" % [changed_count, "" if changed_count == 1 else "s"]
		_cart_confirm_btn.disabled = false
	UIStyleTokens.configure_touch_scroll(_cart_scroll)

func hide_all_modals() -> void:
	hide_chance_card_modal(true)
	hide_player_portfolio_modal()
	hide_construction_cart_modal()
	hide_settings_modal()
	hide_deed_modal()
	hide_trade_modal()
	hide_trade_confirm_modal()
	hide_auction_modal()
	hide_pause_modal()
	hide_help_modal()
	hide_trophies_modal()
	hide_tutorial_modal()
	hide_victory_modal()
	hide_puzzle_result_modal()
	hide_event_toast()
	hide_tactical_ping_toast()

func reset_hud() -> void:
	reset_hud_state()

func reset_hud_state() -> void:
	hide_all_modals()
	clear_log()
	_cached_players.clear()
	_cached_current_idx = 0
	_cached_active_pid = -1
	_cached_player_colors.clear()
	_cached_owned_options.clear()
	_cached_selected_tile = -1
	_cached_owners_map.clear()
	_cached_buildings_map.clear()
	_cached_mortgaged_map.clear()
	_cached_tradable_map.clear()
	_cart_draft_levels.clear()
	_cart_focus_group = ""
	_deed_open_tile_idx = -1
	_portfolio_open_pid = -1
	_portfolio_filter = "all"
	_portfolio_last_info.clear()
	_auction_last_local_pid = -1
	_auction_last_is_online = false
	_auction_has_viewer_ctx = false
	_cached_houses_left = 32
	_cached_hotels_left = 12
	_cached_is_bot_turn = false
	_cached_is_team_mode = false
	_cached_is_dynamic_mode = false
	_cached_can_use_passe_porteira = false
	_cached_pending_rent.clear()
	_cached_passes_by_pid.clear()
	_trade_offer_passes = 0
	_trade_request_passes = 0
	_cached_fim_de_safra.clear()
	_cached_puzzle.clear()
	_puzzle_goals_expanded = true
	_refresh_puzzle_hud()
	_apply_puzzle_mobile_dock_ergonomics(false)
	if _tactical_ping_panel != null:
		_tactical_ping_panel.visible = false
	hide_tactical_ping_toast()
	_refresh_passe_porteira_prompt()
	_refresh_fim_de_safra_banner()
	_switch_tab(TAB_PLAYERS)

func hide_event_toast() -> void:
	if _toast_tween != null and _toast_tween.is_valid():
		_toast_tween.kill()
	_toast_tween = null
	if _toast_panel != null:
		_toast_panel.visible = false

func should_accept_toast(title: String, detail: String, tone: String = "positive", event_id: int = -1, now_ms: int = -1) -> bool:
	var t_now: int = now_ms if now_ms >= 0 else Time.get_ticks_msec()
	var pruned_ids: Array[int] = []
	for eid: int in _seen_toast_event_ids.keys():
		if t_now - int(_seen_toast_event_ids[eid]) > 30000:
			pruned_ids.append(eid)
	for eid: int in pruned_ids:
		_seen_toast_event_ids.erase(eid)

	var pruned_keys: Array[String] = []
	for k: String in _recent_toast_keys.keys():
		if t_now - int(_recent_toast_keys[k]) > TOAST_DEDUPE_WINDOW_MS:
			pruned_keys.append(k)
	for k: String in pruned_keys:
		_recent_toast_keys.erase(k)

	if event_id >= 0:
		if _seen_toast_event_ids.has(event_id):
			return false
		_seen_toast_event_ids[event_id] = t_now

	var dedupe_key: String = "%s|%s|%s" % [
		title.strip_edges().to_lower(),
		detail.strip_edges().to_lower(),
		tone.strip_edges().to_lower()
	]
	if _recent_toast_keys.has(dedupe_key):
		return false
	_recent_toast_keys[dedupe_key] = t_now
	return true

func get_accepted_toast_count() -> int:
	return _accepted_toast_count

func reset_toast_dedupe_state() -> void:
	_seen_toast_event_ids.clear()
	_recent_toast_keys.clear()
	_accepted_toast_count = 0

func show_event_toast(title: String, detail: String, tone: String = "positive", event_id: int = -1, is_hero: bool = false) -> void:
	if _toast_tween != null and _toast_tween.is_valid():
		_toast_tween.kill()
		_toast_tween = null
	if _toast_panel != null:
		_toast_panel.visible = false
	if not _show_event_toasts:
		return
	if not should_accept_toast(title, detail, tone, event_id):
		return
	_accepted_toast_count += 1
	if not is_inside_tree():
		return
	if _hud_root != null and not _hud_root.visible:
		return
	if _floating_spawner != null and is_instance_valid(_floating_spawner):
		_floating_spawner.call("spawn_rich_toast", title, detail, tone, is_hero)

func _get_house_cost_multiplier() -> float:
	if str(_cached_season_info.get("id", "")) == "OUTONO":
		return 0.8
	return 1.0

func set_round_info(round_num: int, is_market_cycle: bool, season_info: Dictionary = {}) -> void:
	_cached_turn_round = maxi(1, round_num)
	_cached_is_market_push = is_market_cycle
	_cached_season_info = season_info.duplicate(true)
	_refresh_table_status_strip()

func set_secret_mission(mission: Dictionary) -> void:
	if _mission_bar == null or _mission_label == null:
		return
	if mission.is_empty():
		_mission_label.text = ""
		_mission_bar.visible = false
		return
	var title: String = str(mission.get("title", "Missão"))
	var desc: String = str(mission.get("desc", ""))
	var reward: int = int(mission.get("reward", 600))
	var completed: bool = bool(mission.get("completed", false))
	_mission_bar.visible = not _strategic_expanded
	if completed:
		_mission_label.text = "★ Missão Cumprida (%s): +P$ %d creditados!" % [title, reward]
		_mission_bar_style.bg_color = Color("#163826")
		_mission_bar_style.border_color = Color("#52B788")
		_mission_label.add_theme_color_override("font_color", Color("#B7FFD6"))
	else:
		_mission_label.text = "Missão Secreta (%s): %s (+P$ %d)" % [title, desc, reward]
		_mission_bar_style.bg_color = Color("#182112")
		_mission_bar_style.border_color = Color("#D4AF37")
		_mission_label.add_theme_color_override("font_color", Color("#F6DF8F"))

func set_camera_mode_label(is_2d: bool) -> void:
	_cached_is_2d_cam = is_2d
	if _btn_camera != null:
		if _is_touch_mode:
			_apply_mobile_icon_button(_btn_camera, "cam_2d" if is_2d else "cam_3d", "", Color("#ECFFF5"), 24)
			_btn_camera.tooltip_text = "Vista 2D ativa (toque para 3D)" if is_2d else "Vista 3D ativa (toque para 2D)"
		else:
			_btn_camera.text = "2D [Tab]" if is_2d else "3D [Tab]"
	if _btn_cam_rot_left != null:
		_btn_cam_rot_left.disabled = is_2d
	if _btn_cam_rot_right != null:
		_btn_cam_rot_right.disabled = is_2d
	_refresh_cam_follow_button()

func set_camera_follow_label(enabled: bool) -> void:
	_cached_cam_follow = enabled
	_refresh_cam_follow_button()

func _refresh_cam_follow_button() -> void:
	if _btn_cam_follow == null:
		return
	var qb_h: float = _bh(34.0)
	var qb_fs: int = _fs(12.0)
	if _cached_is_2d_cam:
		_btn_cam_follow.disabled = true
		if _is_touch_mode:
			_apply_mobile_icon_button(_btn_cam_follow, "cam_follow", "", Color("#869E90"), 22)
		else:
			_btn_cam_follow.text = "2D Fixa"
	else:
		_btn_cam_follow.disabled = false
		if _cached_cam_follow:
			_apply_button_theme(_btn_cam_follow, "#1B362E", "#264C40", "#132620", "#52B788", Color("#D8FFE8"), false, qb_h, qb_fs, 10.0, true)
			if _is_touch_mode:
				_apply_mobile_icon_button(_btn_cam_follow, "cam_follow", "", Color("#D8FFE8"), 24)
				_btn_cam_follow.tooltip_text = "Foco Automático no Peão: LIGADO"
			else:
				_btn_cam_follow.text = "Foco Auto"
		else:
			_apply_button_theme(_btn_cam_follow, "#202A25", "#2B3A33", "#161E1A", "#5A6F64", Color("#BFD1C7"), false, qb_h, qb_fs, 10.0, true)
			if _is_touch_mode:
				_apply_mobile_icon_button(_btn_cam_follow, "cam_follow", "", Color("#94A99D"), 22)
				_btn_cam_follow.tooltip_text = "Foco Automático no Peão: DESLIGADO"
			else:
				_btn_cam_follow.text = "Foco Fixo"

func _refresh_sound_button() -> void:
	if _btn_sound == null:
		return
	var qb_h: float = _bh(34.0)
	var qb_fs: int = _fs(12.0)
	var audio_on: bool = bool(_prefs_cache.get("audio_enabled", true))
	if audio_on:
		_apply_button_theme(_btn_sound, "#1B362E", "#264C40", "#132620", "#52B788", Color("#D8FFE8"), false, qb_h, qb_fs, 10.0, true)
		if _is_touch_mode:
			_apply_mobile_icon_button(_btn_sound, "sound_on", "", Color("#D8FFE8"), 22)
			_btn_sound.tooltip_text = "Som Ativo (toque para silenciar)"
		else:
			_btn_sound.text = "Som: ON"
	else:
		_apply_button_theme(_btn_sound, "#2B1E1E", "#3B2828", "#1E1414", "#A44A4A", Color("#F5C2C2"), false, qb_h, qb_fs, 10.0, true)
		if _is_touch_mode:
			_apply_mobile_icon_button(_btn_sound, "sound_off", "", Color("#F5C2C2"), 22)
			_btn_sound.tooltip_text = "Mudo (toque para ativar som)"
		else:
			_btn_sound.text = "Mudo"

func _classify_log_msg(msg: String) -> String:
	var low: String = msg.to_lower()
	if low.contains("leilão") or low.contains("leilao") or low.contains("martelo") or low.contains("arremat") or low.contains("lance"):
		return "auctions"
	if low.contains("carta") or low.contains("estação") or low.contains("estacao") or low.contains("feriadão") or low.contains("feriadao") or low.contains("xadrez") or low.contains("missão") or low.contains("missao"):
		return "cards"
	if low.contains("comprou") or low.contains("negoci") or low.contains("troca") or low.contains("aluguel") or low.contains("hipotec") or low.contains("constru") or low.contains("carrinho") or low.contains("vendeu") or low.contains("pilas"):
		return "trades"
	return "other"

func _set_log_filter(filter_key: String) -> void:
	_log_filter = filter_key if (filter_key in ["all", "trades", "auctions", "cards"]) else "all"
	_refresh_log_filter_buttons()
	_render_filtered_log()

func _refresh_log_filter_buttons() -> void:
	var lf_h: float = _bh(28.0)
	var lf_fs: int = _fs(11.0)
	for f_key: String in _log_filter_btns.keys():
		var f_btn: Button = _log_filter_btns[f_key]
		if f_btn == null:
			continue
		if f_key == _log_filter:
			_apply_button_theme(f_btn, "#234938", "#2C5C47", "#1A372A", "#E9C46A", Color("#FFF6D6"), true, lf_h, lf_fs, 7.0, true)
		else:
			_apply_button_theme(f_btn, "#121C17", "#1C2B23", "#0D1410", "#2E4539", Color("#9FB8AA"), false, lf_h, lf_fs, 7.0, false)

func _render_filtered_log() -> void:
	if _log_label == null:
		return
	var shown_lines: PackedStringArray = PackedStringArray()
	for entry: Dictionary in _log_entries:
		var cat: String = str(entry.get("cat", "other"))
		if _log_filter != "all" and cat != _log_filter:
			continue
		shown_lines.append("• " + str(entry.get("text", "")))
	if shown_lines.is_empty():
		_log_label.text = "Nenhum registro nesta categoria ainda." if _log_filter != "all" else ""
	else:
		_log_label.text = "\n".join(shown_lines)
	call_deferred("_scroll_log_to_bottom")

func clear_log() -> void:
	_log_entries.clear()
	reset_oracle_stats()
	if _floating_spawner != null and is_instance_valid(_floating_spawner):
		_floating_spawner.call("reset_tracking")
	if _log_label != null:
		_log_label.text = ""
	if _ticker_label != null:
		_ticker_label.text = "Partida iniciada! Aguardando a primeira jogada."

func push_log(msg: String) -> void:
	if _log_label == null:
		return
	_log_entries.append({"text": msg, "cat": _classify_log_msg(msg)})
	if _log_entries.size() > 64:
		_log_entries = _log_entries.slice(_log_entries.size() - 64, _log_entries.size())
	_render_filtered_log()
	if _ticker_label != null:
		var recent_lines: PackedStringArray = PackedStringArray()
		var start_idx: int = maxi(0, _log_entries.size() - 10)
		for idx: int in range(start_idx, _log_entries.size()):
			recent_lines.append("• " + str(_log_entries[idx].get("text", "")))
		_ticker_label.text = "\n".join(recent_lines)
	call_deferred("_scroll_log_to_bottom")

func _scroll_log_to_bottom() -> void:
	if _log_scroll != null:
		var vbar: VScrollBar = _log_scroll.get_v_scroll_bar()
		if vbar != null:
			_log_scroll.scroll_vertical = roundi(vbar.max_value)
	if _ticker_scroll != null:
		var t_vbar: VScrollBar = _ticker_scroll.get_v_scroll_bar()
		if t_vbar != null:
			_ticker_scroll.scroll_vertical = roundi(t_vbar.max_value)

# --- Atualização Completa do HUD ---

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
	_can_build: bool,
	_build_label: String,
	_can_sell_building: bool,
	_sell_building_label: String,
	_can_mortgage: bool,
	_mortgage_label: String,
	can_trade: bool,
	can_end: bool
) -> void:
	_cached_players = players
	_cached_current_idx = current_idx
	_cached_tiles = tiles
	_cached_player_colors = player_colors
	_cached_owned_options = owned_options
	_cached_selected_tile = selected_tile_idx
	_cached_houses_left = houses_left
	_cached_hotels_left = hotels_left
	_cached_is_bot_turn = is_bot_turn
	_refresh_passe_porteira_prompt()

	var live_vp_size: Vector2 = _get_effective_viewport_size()
	if live_vp_size.x >= 320.0 and live_vp_size.y >= 240.0 and not live_vp_size.is_equal_approx(_last_layout_vp_size):
		_update_responsive_layout()
	if _floating_spawner != null and is_instance_valid(_floating_spawner):
		_floating_spawner.call("set_fallback_rect", _last_board_rect)
		_floating_spawner.call("sync_players_balances", players)

	var has_active: bool = current_idx >= 0 and current_idx < players.size()
	var active_money: int = 0
	var active_name: String = "-"
	var active_in_jail: bool = false
	var active_pid: int = -1
	var active_is_real_bot: bool = false

	if has_active:
		var active_p: Dictionary = players[current_idx]
		active_pid = int(active_p.get("id", current_idx))
	_cached_active_pid = active_pid
	if has_active:
		var active_p: Dictionary = players[current_idx]
		var active_col: Color = player_colors.get(active_pid, Color("#FFCA3A"))
		active_name = str(active_p.get("name", "-"))
		active_is_real_bot = bool(active_p.get("is_bot", false))
		var active_tag: String = _format_player_net_tag(active_p)
		active_money = int(active_p.get("money", 0))
		var active_pawn_id: String = str(active_p.get("pawn_id", "cuia"))
		var active_pawn_name: String = str(active_p.get("pawn_name", ""))
		active_in_jail = bool(active_p.get("in_jail", false)) and not bool(active_p.get("bankrupt", false))

		_hero_accent_style.bg_color = active_col
		_hero_avatar_frame_style.border_color = active_col
		_hero_avatar_tex.texture = _try_load_pawn_art(active_pawn_id)

		_hero_name_label.text = "%s%s" % [active_name, active_tag]
		_hero_name_label.add_theme_color_override("font_color", Color("#90E0EF") if (active_is_real_bot or is_bot_turn) else Color("#FFFDF5"))

		_hero_money_label.text = _format_brl(active_money)
		_hero_money_label.add_theme_color_override("font_color", Color("#FF758F") if active_money < 0 else Color("#7BF1A8"))

		_hero_phase_label.text = state_name.to_upper()
		if active_is_real_bot or is_bot_turn:
			_hero_phase_badge_style.bg_color = Color("#163547")
			_hero_phase_badge_style.border_color = Color("#4EA8DE")
			_hero_phase_label.add_theme_color_override("font_color", Color("#D8F3FF"))
		elif active_in_jail:
			_hero_phase_badge_style.bg_color = Color("#4D2E1B")
			_hero_phase_badge_style.border_color = Color("#F3C969")
			_hero_phase_label.add_theme_color_override("font_color", Color("#FFF3D1"))
		else:
			_hero_phase_badge_style.bg_color = Color("#1F4736")
			_hero_phase_badge_style.border_color = Color("#52B788")
			_hero_phase_label.add_theme_color_override("font_color", Color("#E8FFF2"))

		var pawn_status_suffix: String = " • XADREZ" if active_in_jail else ""
		var active_team_name: String = str(active_p.get("team_name", ""))
		var team_prefix: String = ("[%s] " % active_team_name.to_upper()) if active_team_name != "" else ""
		_hero_pawn_name_label.text = "%s%s%s" % [team_prefix, active_pawn_name, pawn_status_suffix]
		_hero_pawn_name_label.add_theme_color_override("font_color", Color("#F8D568") if active_in_jail else Color("#BDD3C6"))
	else:
		_hero_name_label.text = "-"
		_hero_money_label.text = "P$ 0"
		_hero_phase_label.text = state_name.to_upper()
		_hero_pawn_name_label.text = ""

	_refresh_net_identity_banner(players, active_pid)

	_refresh_table_status_strip()
	_refresh_strategic_panel()
	_tile_info_label.text = tile_info

	# Atualizar badges das abas (Estanceiros | Diário)
	if _tab_buttons.size() >= 2:
		_tab_buttons[TAB_PLAYERS].text = "Estanceiros (%d)" % players.size()
		_tab_buttons[TAB_LOG].text = "Diário"

	_rebuild_players_list(players, current_idx, player_colors, is_bot_turn)

	var lock_controls: bool = is_bot_turn or _cached_is_local_spectator
	if lock_controls:
		hide_construction_cart_modal()

	# Dock Contextual Inferior (oculto em Modo Espectador para evitar qualquer ação de turno)
	if _cached_is_local_spectator:
		hide_trade_modal()
		if _dock_card != null:
			_dock_card.visible = false
		_bot_banner.visible = false
		_human_dock_vbox.visible = false
		_primary_action_row.visible = false
		_secondary_action_row.visible = false
		_jail_row.visible = false
		_refresh_spectator_hud()
		return
	_refresh_spectator_hud()

	if _dock_card != null:
		_dock_card.visible = true
	_bot_banner.visible = is_bot_turn and has_active
	_human_dock_vbox.visible = not is_bot_turn
	_primary_action_row.visible = not is_bot_turn
	_secondary_action_row.visible = not is_bot_turn
	if is_bot_turn and has_active:
		if _net_wait_text != "":
			_bot_banner_label.text = _net_wait_text
		elif active_is_real_bot:
			_bot_banner_label.text = "%s [BOT] está jogando..." % active_name
		else:
			_bot_banner_label.text = "Aguardando %s..." % active_name

	_jail_row.visible = (not is_bot_turn) and active_in_jail
	if _is_touch_mode:
		_apply_mobile_icon_button(_btn_bail, "jail_bail", bail_label.replace("Fiança ", ""), Color("#FFF3D1"), 22)
		_btn_bail.tooltip_text = bail_label
		_apply_mobile_icon_button(_btn_jail_card, "jail_card", "", Color.WHITE, 22)
		_btn_jail_card.tooltip_text = jail_card_label
	else:
		_btn_bail.text = "%s [F]" % bail_label
		_btn_jail_card.text = "%s [L]" % jail_card_label
	_btn_bail.disabled = lock_controls or not can_bail
	_btn_jail_card.disabled = lock_controls or not can_use_jail_card

	var show_eval_pair: bool = can_decline or can_buy
	var show_roll_main: bool = can_roll and not show_eval_pair

	_btn_roll.visible = show_roll_main
	if _is_touch_mode:
		_apply_mobile_icon_button(_btn_roll, "dice", "Rolar", Color("#101713"), 28)
		_btn_roll.tooltip_text = "Rolar Dados"
	else:
		_btn_roll.text = "Rolar Dados [Espaço]"
	_btn_roll.disabled = lock_controls or not can_roll

	_btn_buy.visible = show_eval_pair
	if _is_touch_mode:
		var buy_compact: String = buy_label.replace("Comprar ", "").replace("(", "").replace(")", "")
		_apply_mobile_icon_button(_btn_buy, "buy", buy_compact, Color.WHITE, 26)
		_btn_buy.tooltip_text = buy_label
	else:
		_btn_buy.text = "%s [C]" % buy_label
	_btn_buy.disabled = lock_controls or not can_buy

	_btn_decline.visible = show_eval_pair
	if _is_touch_mode:
		_apply_mobile_icon_button(_btn_decline, "decline", "", Color("#F5F9F6"), 24)
		_btn_decline.tooltip_text = "Recusar compra"
	else:
		_btn_decline.text = "Recusar [R]"
	_btn_decline.disabled = lock_controls or not can_decline

	_btn_end_turn.visible = (not show_roll_main) and (not show_eval_pair)
	_btn_end_turn.disabled = lock_controls or not can_end

	if active_money < 0 and _btn_end_turn.visible:
		if _is_touch_mode:
			_apply_mobile_icon_button(_btn_end_turn, "end_turn" if can_end else "deeds", "Falir" if can_end else "Liquidar", Color.WHITE, 24)
		else:
			_btn_end_turn.text = "Declarar Falência" if can_end else "Liquide seus bens"
	elif _btn_end_turn.visible and not can_end and not is_bot_turn:
		if _is_touch_mode:
			_apply_mobile_icon_button(_btn_end_turn, "end_turn", "...", Color.WHITE, 24)
		else:
			_btn_end_turn.text = "Aguarde..."
	elif primary_action == "END_TURN" and _btn_end_turn.visible:
		if _is_touch_mode:
			_apply_mobile_icon_button(_btn_end_turn, "end_turn", "Passar", Color.WHITE, 26)
			_btn_end_turn.tooltip_text = "Passar a Vez"
		else:
			_btn_end_turn.text = "Passar a Vez [E]"
	else:
		if _is_touch_mode:
			_apply_mobile_icon_button(_btn_end_turn, "end_turn", "Passar", Color.WHITE, 26)
			_btn_end_turn.tooltip_text = "Passar a Vez"
		else:
			_btn_end_turn.text = "Passar a Vez [E]"

	if _is_touch_mode:
		_apply_mobile_icon_button(_btn_trade_open, "trade", "", Color("#E4F5FF"), 24)
		_btn_trade_open.tooltip_text = "Propor Troca / Negociação"
	else:
		_btn_trade_open.text = "Negociar [N]"
	_btn_trade_open.disabled = lock_controls or not can_trade
	if lock_controls or not can_trade:
		hide_trade_modal()

	if _btn_cart_open != null:
		var has_cart_mono: bool = false
		if has_active and not lock_controls:
			var cart_allies: Array[int] = _get_allied_owner_ids(active_pid)
			has_cart_mono = not ConstructionCartHelper.collect_player_monopolies(
				active_pid, tiles, _cached_owners_map, _cached_mortgaged_map, cart_allies
			).is_empty()
		_btn_cart_open.disabled = lock_controls or (not has_cart_mono)
		_btn_cart_open.text = "Obras" if has_cart_mono else "Obras (Sem mon.)"

	if active_money < 0 and not owned_options.is_empty():
		_apply_button_theme(_btn_deeds_jump, "#592822", "#75352D", "#401C18", "#FF758F", Color("#FFE8E8"), true, _bh(38.0), _fs(13.0), 10.0, true)
		if _is_touch_mode:
			_apply_mobile_icon_button(_btn_deeds_jump, "deeds", "Quitar (%d)" % owned_options.size(), Color("#FFE8E8"), 22)
		else:
			_btn_deeds_jump.text = "Quitar Dívida (%d)" % owned_options.size()
	else:
		_apply_button_theme(_btn_deeds_jump, "#1B2E25", "#254033", "#13211A", "#52B788", Color("#E9F5EE"), false, _bh(38.0), _fs(13.0), 10.0, true)
		if _is_touch_mode:
			_apply_mobile_icon_button(_btn_deeds_jump, "deeds", "(%d)" % owned_options.size(), Color("#E9F5EE"), 22)
			_btn_deeds_jump.tooltip_text = "Minhas Escrituras (%d)" % owned_options.size()
		else:
			_btn_deeds_jump.text = "Escrituras (%d)" % owned_options.size()
	_btn_deeds_jump.disabled = not has_active
	_apply_puzzle_mobile_dock_ergonomics(bool(_cached_puzzle.get("is_puzzle_mode", false)))

func set_network_identity(is_online: bool, is_host: bool, local_peer_id: int, local_player_id: int, wait_text: String, transport_label: String = "ONLINE", room_code: String = "") -> void:
	_net_is_online = is_online
	_net_is_host = is_host
	_net_local_peer_id = local_peer_id
	_net_local_player_id = local_player_id
	_net_wait_text = wait_text
	_net_transport_label = transport_label if transport_label != "" else "ONLINE"
	_net_room_code = room_code.strip_edges().to_upper()
	if _net_identity_bar != null:
		_net_identity_bar.visible = _net_is_online
	if _pause_restart_btn != null:
		_pause_restart_btn.visible = (not _net_is_online) or _net_is_host
		_pause_restart_btn.disabled = _net_is_online and not _net_is_host
	if _pause_menu_btn != null:
		if _net_is_online:
			_pause_menu_btn.text = "Encerrar Sala Online" if _net_is_host else "Sair da Sala Online"
		else:
			_pause_menu_btn.text = "Voltar à Tela Inicial"
	if _victory_replay_btn != null:
		_victory_replay_btn.visible = (not _net_is_online) or _net_is_host
		_victory_replay_btn.disabled = _net_is_online and not _net_is_host
	if not _net_is_online:
		_net_ping_ms = -1
		if _net_ping_label != null:
			_net_ping_label.visible = false
		if _reaction_strip_panel != null:
			_reaction_strip_panel.visible = false

func _build_net_identity_bar_contents(hero_vbox: VBoxContainer) -> void:
	_net_identity_bar = PanelContainer.new()
	_net_identity_bar.visible = false
	_net_identity_style = _make_panel_style("#14332C", "#4EA8DE", 7, 1)
	_net_identity_style.content_margin_left = 8.0
	_net_identity_style.content_margin_right = 8.0
	_net_identity_style.content_margin_top = 3.0
	_net_identity_style.content_margin_bottom = 3.0
	_net_identity_bar.add_theme_stylebox_override("panel", _net_identity_style)
	hero_vbox.add_child(_net_identity_bar)

	var net_row: HBoxContainer = HBoxContainer.new()
	net_row.add_theme_constant_override("separation", 6)
	net_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_net_identity_bar.add_child(net_row)

	_net_identity_label = Label.new()
	_net_identity_label.text = "ONLINE • P2P"
	_net_identity_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_net_identity_label.clip_text = true
	if _bold_font != null:
		_net_identity_label.add_theme_font_override("font", _bold_font)
	_net_identity_label.add_theme_font_size_override("font_size", _fs(10.5))
	_net_identity_label.add_theme_color_override("font_color", Color("#C9F2FF"))
	net_row.add_child(_net_identity_label)

	_net_ping_label = Label.new()
	_net_ping_label.visible = false
	_net_ping_label.text = "-- ms"
	if _bold_font != null:
		_net_ping_label.add_theme_font_override("font", _bold_font)
	_net_ping_label.add_theme_font_size_override("font_size", _fs(10.0))
	_net_ping_label.add_theme_color_override("font_color", Color("#7BF1A8"))
	net_row.add_child(_net_ping_label)

	_btn_reaction_toggle = Button.new()
	_btn_reaction_toggle.text = "Reagir"
	_apply_button_theme(_btn_reaction_toggle, "#1B3B4D", "#25526B", "#132936", "#4EA8DE", Color("#E4F6FF"), false, 24.0 if not _is_touch_mode else 30.0, _fs(10.0), 6.0, true)
	_btn_reaction_toggle.pressed.connect(func() -> void:
		if _reaction_strip_panel != null:
			_reaction_strip_panel.visible = not _reaction_strip_panel.visible
	)
	net_row.add_child(_btn_reaction_toggle)

	_reaction_strip_panel = PanelContainer.new()
	_reaction_strip_panel.visible = false
	var r_sb: StyleBoxFlat = _make_panel_style("#0F2029", "#4EA8DE", 8, 1)
	r_sb.content_margin_left = 6.0
	r_sb.content_margin_right = 6.0
	r_sb.content_margin_top = 4.0
	r_sb.content_margin_bottom = 4.0
	_reaction_strip_panel.add_theme_stylebox_override("panel", r_sb)
	hero_vbox.add_child(_reaction_strip_panel)

	var r_grid: GridContainer = GridContainer.new()
	r_grid.columns = 3
	r_grid.add_theme_constant_override("h_separation", 4)
	r_grid.add_theme_constant_override("v_separation", 4)
	_reaction_strip_panel.add_child(r_grid)

	var rx_items: Array[Array] = [
		["bah", "Bah!"],
		["capaz", "Capaz!"],
		["barbaridade", "Barbaridade!"],
		["boa", "Boa!"],
		["tri", "Tri!"],
		["socorro", "Apuro!"]
	]
	for item: Array in rx_items:
		var rid: String = str(item[0])
		var rbtn: Button = Button.new()
		rbtn.text = str(item[1])
		rbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_apply_button_theme(rbtn, "#183342", "#22485E", "#11242E", "#5BB5E8", Color("#E8F8FF"), false, 26.0 if not _is_touch_mode else 34.0, _fs(10.5), 6.0, true)
		rbtn.pressed.connect(func() -> void:
			_reaction_strip_panel.visible = false
			reaction_selected.emit(rid)
		)
		r_grid.add_child(rbtn)

func set_network_ping(rtt_ms: int) -> void:
	_net_ping_ms = rtt_ms
	if _net_ping_label == null:
		return
	if not _net_is_online or _net_ping_ms <= 0:
		_net_ping_label.visible = false
		return
	_net_ping_label.visible = true
	_net_ping_label.text = "%dms" % _net_ping_ms
	if _net_ping_ms < 90:
		_net_ping_label.add_theme_color_override("font_color", Color("#7BF1A8"))
	elif _net_ping_ms < 200:
		_net_ping_label.add_theme_color_override("font_color", Color("#F5D06F"))
	else:
		_net_ping_label.add_theme_color_override("font_color", Color("#FF758F"))

func show_player_reaction(_player_id: int, player_name: String, reaction_id: String) -> void:
	var phrases: Dictionary[String, String] = {
		"bah": "Bah, tchê!",
		"capaz": "Capaz!",
		"barbaridade": "Barbaridade!",
		"boa": "Boa jogada!",
		"tri": "Tri legal!",
		"socorro": "Que apuro!"
	}
	var phrase: String = str(phrases.get(reaction_id, reaction_id))
	show_event_toast("Reação • %s" % player_name, phrase, "chance")

func _refresh_net_identity_banner(players: Array[Dictionary], active_pid: int) -> void:
	if _net_identity_bar == null or _net_identity_label == null or _net_identity_style == null:
		return
	_net_identity_bar.visible = _net_is_online
	if not _net_is_online:
		return
	var local_name: String = "Jogador"
	for p: Dictionary in players:
		if int(p.get("id", -1)) == _net_local_player_id:
			local_name = str(p.get("name", "Jogador"))
			break
	var role_lbl: String = "HOST" if _net_is_host else "CLIENTE"
	var code_part: String = " • SALA %s" % _net_room_code if _net_room_code != "" else ""
	var is_my_turn: bool = (_net_local_player_id >= 0 and active_pid == _net_local_player_id and _net_wait_text == "")
	if is_my_turn:
		_net_identity_label.text = "%s (%s)%s • SUA VEZ! (%s)" % [_net_transport_label, role_lbl, code_part, local_name]
		_net_identity_style.bg_color = Color("#1B4735")
		_net_identity_style.border_color = Color("#52B788")
		_net_identity_label.add_theme_color_override("font_color", Color("#D8FFE8"))
	else:
		_net_identity_label.text = "%s (%s)%s • Você: %s" % [_net_transport_label, role_lbl, code_part, local_name]
		_net_identity_style.bg_color = Color("#132C3C")
		_net_identity_style.border_color = Color("#4EA8DE")
		_net_identity_label.add_theme_color_override("font_color", Color("#C9F2FF"))

func _format_player_net_tag(p: Dictionary) -> String:
	if bool(p.get("is_bot", false)):
		return " [BOT]"
	if not _net_is_online:
		return ""
	var pid: int = int(p.get("id", -1))
	var p_peer: int = int(p.get("peer_id", 0))
	if pid == _net_local_player_id and _net_local_player_id >= 0:
		return " [VOCÊ • HOST]" if _net_is_host else " [VOCÊ]"
	if p_peer == 1:
		return " [HOST]"
	if p_peer > 1:
		return " [ONLINE]"
	return ""

func _get_player_monopoly_groups(player: Dictionary, tiles: Array[Dictionary], all_players: Array[Dictionary] = []) -> Array[String]:
	var result: Array[String] = []
	var owned_props: Array = []
	var team_id: int = int(player.get("team_id", -1))
	if team_id >= 0 and not all_players.is_empty():
		for other: Dictionary in all_players:
			if int(other.get("team_id", -1)) == team_id:
				for p_idx: Variant in other.get("properties", []):
					owned_props.append(p_idx)
	else:
		owned_props = player.get("properties", [])
	if owned_props.is_empty() or tiles.is_empty():
		return result
	var group_totals: Dictionary[String, int] = {}
	var group_owned: Dictionary[String, int] = {}
	for i: int in range(tiles.size()):
		var t: Dictionary = tiles[i]
		if str(t.get("type", "")) != "PROPERTY":
			continue
		var g: String = str(t.get("group", ""))
		if g == "":
			continue
		group_totals[g] = group_totals.get(g, 0) + 1
	for p_idx: Variant in owned_props:
		var tid: int = int(p_idx)
		if tid >= 0 and tid < tiles.size():
			var t: Dictionary = tiles[tid]
			if str(t.get("type", "")) == "PROPERTY":
				var g: String = str(t.get("group", ""))
				if g != "":
					group_owned[g] = group_owned.get(g, 0) + 1
	for g: String in group_totals.keys():
		if group_owned.get(g, 0) >= group_totals[g] and group_totals[g] > 0:
			result.append(g)
	return result

func _get_group_color_hex(group_name: String) -> String:
	for t: Dictionary in _cached_tiles:
		if str(t.get("type", "")) == "PROPERTY" and str(t.get("group", "")) == group_name:
			var c: String = str(t.get("color", ""))
			if c != "":
				return c
	return "#E9C46A"

func _build_monopoly_badges_row(mono_groups: Array[String]) -> HFlowContainer:
	var flow: HFlowContainer = HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 4)
	flow.add_theme_constant_override("v_separation", 4)
	flow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if mono_groups.is_empty():
		var none_lbl: Label = Label.new()
		none_lbl.text = "0 monopólios"
		none_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		none_lbl.add_theme_font_size_override("font_size", _fs(10.0))
		none_lbl.add_theme_color_override("font_color", Color("#7C9486"))
		flow.add_child(none_lbl)
		return flow
	for g_name: String in mono_groups:
		var g_hex: String = _get_group_color_hex(g_name)
		var pill: PanelContainer = PanelContainer.new()
		pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var psb: StyleBoxFlat = _make_panel_style("#18251D", "#F5CA5C", 5, 1)
		psb.border_width_left = 6
		psb.border_color = Color(g_hex)
		psb.content_margin_left = 6.0
		psb.content_margin_right = 6.0
		psb.content_margin_top = 1.0
		psb.content_margin_bottom = 1.0
		pill.add_theme_stylebox_override("panel", psb)
		var plbl: Label = Label.new()
		plbl.text = "★ %s" % g_name
		plbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if _bold_font != null:
			plbl.add_theme_font_override("font", _bold_font)
		plbl.add_theme_font_size_override("font_size", _fs(9.5))
		plbl.add_theme_color_override("font_color", Color("#FFF3C4"))
		pill.add_child(plbl)
		flow.add_child(pill)
	return flow

func _rebuild_players_list(players: Array[Dictionary], current_idx: int, player_colors: Dictionary[int, Color], is_bot_turn: bool) -> void:
	for child: Node in _players_box.get_children():
		child.queue_free()

	var is_teams: bool = false
	for p_chk: Dictionary in players:
		if int(p_chk.get("team_id", -1)) >= 0:
			is_teams = true
			break

	var mini_dim: float = 34.0 if _is_touch_mode else 28.0
	if is_teams:
		var team_order: Array[int] = []
		var team_buckets: Dictionary[int, Array] = {}
		for i: int in range(players.size()):
			var p: Dictionary = players[i]
			var tid_val: int = int(p.get("team_id", -1))
			if not team_buckets.has(tid_val):
				team_buckets[tid_val] = []
				team_order.append(tid_val)
			(team_buckets[tid_val] as Array).append({"idx": i, "player": p})

		for tid_val: int in team_order:
			var entries: Array = team_buckets[tid_val]
			if entries.is_empty():
				continue
			var first_p: Dictionary = (entries[0] as Dictionary)["player"]
			var first_pid: int = int(first_p.get("id", 0))
			var team_name: String = str(first_p.get("team_name", "Equipe %d" % (tid_val + 1)))
			var team_hex: String = str(first_p.get("team_color_hex", ""))
			var team_col: Color = Color(team_hex) if team_hex != "" else player_colors.get(first_pid, Color("#E9C46A"))
			var team_money: int = int(first_p.get("money", 0))
			var team_deeds: int = 0
			var team_all_bankrupt: bool = true
			var team_has_active: bool = false
			var team_monos: Array[String] = _get_player_monopoly_groups(first_p, _cached_tiles, players)

			for ent_v: Variant in entries:
				var ent: Dictionary = ent_v
				var ent_idx: int = int(ent["idx"])
				var ep: Dictionary = ent["player"]
				if ent_idx == current_idx:
					team_has_active = true
				if not bool(ep.get("bankrupt", false)):
					team_all_bankrupt = false
					team_money = int(ep.get("money", team_money))
				team_deeds += (ep.get("properties", []) as Array).size()

			var team_card: PanelContainer = PanelContainer.new()
			var t_bg: String = "#17271E" if team_has_active else "#101914"
			var t_sb: StyleBoxFlat = _make_panel_style(t_bg, "#24362C", 11, 2 if team_has_active else 1)
			t_sb.border_color = team_col if team_has_active else team_col.darkened(0.35)
			t_sb.border_width_left = 5
			t_sb.content_margin_left = 8.0
			t_sb.content_margin_right = 8.0
			t_sb.content_margin_top = 7.0
			t_sb.content_margin_bottom = 7.0
			team_card.add_theme_stylebox_override("panel", t_sb)
			_players_box.add_child(team_card)

			var team_vb: VBoxContainer = VBoxContainer.new()
			team_vb.add_theme_constant_override("separation", 5)
			team_card.add_child(team_vb)

			# Cabeçalho Conjunto da Equipe
			var th_row: HBoxContainer = HBoxContainer.new()
			th_row.add_theme_constant_override("separation", 6)
			th_row.alignment = BoxContainer.ALIGNMENT_CENTER
			team_vb.add_child(th_row)

			var t_title_lbl: Label = Label.new()
			t_title_lbl.text = "%s (%d mon. • %d esc.)" % [team_name.to_upper(), team_monos.size(), team_deeds]
			t_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			t_title_lbl.clip_text = true
			if _bold_font != null:
				t_title_lbl.add_theme_font_override("font", _bold_font)
			t_title_lbl.add_theme_font_size_override("font_size", _fs(12.5))
			t_title_lbl.add_theme_color_override("font_color", team_col.lightened(0.30))
			th_row.add_child(t_title_lbl)

			var t_cash_lbl: Label = Label.new()
			t_cash_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			t_cash_lbl.text = "FALIDO" if team_all_bankrupt else _format_brl(team_money)
			if _bold_font != null:
				t_cash_lbl.add_theme_font_override("font", _bold_font)
			t_cash_lbl.add_theme_font_size_override("font_size", _fs(13.5))
			t_cash_lbl.add_theme_color_override("font_color", Color("#73827A") if team_all_bankrupt else (Color("#FF758F") if team_money < 0 else Color("#A8FF78")))
			th_row.add_child(t_cash_lbl)

			team_vb.add_child(_build_monopoly_badges_row(team_monos))

			# Lista agrupada dos integrantes da Equipe
			for ent_v: Variant in entries:
				var ent: Dictionary = ent_v
				var ent_idx: int = int(ent["idx"])
				var p: Dictionary = ent["player"]
				var pid: int = int(p["id"])
				var is_active: bool = (ent_idx == current_idx)
				var is_bankrupt: bool = bool(p.get("bankrupt", false))
				var p_props_count: int = (p.get("properties", []) as Array).size()

				var m_btn_card: PanelContainer = PanelContainer.new()
				var m_sb: StyleBoxFlat = _make_panel_style("#1E3328" if is_active else "#0D1510", "#30483B", 8, 2 if is_active else 1)
				m_sb.border_color = Color("#FFE28A") if is_active else team_col.darkened(0.55)
				m_sb.content_margin_left = 7.0
				m_sb.content_margin_right = 8.0
				m_sb.content_margin_top = 4.0
				m_sb.content_margin_bottom = 4.0
				m_btn_card.add_theme_stylebox_override("panel", m_sb)
				m_btn_card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
				m_btn_card.tooltip_text = "Inspecionar escrituras e obras de %s" % team_name
				var inspected_pid: int = pid
				UIStyleTokens.bind_tap_callback(m_btn_card, func() -> void:
					player_inspected.emit(inspected_pid)
				)
				team_vb.add_child(m_btn_card)

				var m_row: HBoxContainer = HBoxContainer.new()
				m_row.add_theme_constant_override("separation", 7)
				m_row.alignment = BoxContainer.ALIGNMENT_CENTER
				m_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
				m_btn_card.add_child(m_row)

				var icon_panel: PanelContainer = PanelContainer.new()
				var mem_dim: float = mini_dim - 2.0
				icon_panel.custom_minimum_size = Vector2(mem_dim, mem_dim)
				icon_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
				var icon_sb: StyleBoxFlat = _make_panel_style("#0B130F", "#D4AF37", 7, 2)
				icon_sb.border_color = team_col
				icon_sb.content_margin_left = 2.0
				icon_sb.content_margin_right = 2.0
				icon_sb.content_margin_top = 2.0
				icon_sb.content_margin_bottom = 2.0
				icon_panel.add_theme_stylebox_override("panel", icon_sb)
				m_row.add_child(icon_panel)

				var icon_tex: TextureRect = TextureRect.new()
				icon_tex.texture = _try_load_pawn_art(str(p.get("pawn_id", "cuia")))
				icon_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				icon_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				icon_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
				icon_panel.add_child(icon_tex)

				var m_info_vb: VBoxContainer = VBoxContainer.new()
				m_info_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				m_info_vb.add_theme_constant_override("separation", 1)
				m_info_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
				m_row.add_child(m_info_vb)

				var role_tag: String = _format_player_net_tag(p)
				var is_local_me: bool = _net_is_online and (not bool(p.get("is_bot", false))) and (pid == _net_local_player_id)
				var m_name_lbl: Label = Label.new()
				m_name_lbl.text = "%s%s" % [str(p["name"]), role_tag]
				m_name_lbl.clip_text = true
				m_name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
				if (is_active or is_local_me) and _bold_font != null:
					m_name_lbl.add_theme_font_override("font", _bold_font)
				m_name_lbl.add_theme_font_size_override("font_size", _fs(12.0))
				if is_bankrupt:
					m_name_lbl.add_theme_color_override("font_color", Color("#73827A"))
				elif is_active:
					m_name_lbl.add_theme_color_override("font_color", Color("#90E0EF") if is_bot_turn else Color("#FFFDF5"))
				elif is_local_me:
					m_name_lbl.add_theme_color_override("font_color", Color("#9CF6B8"))
				else:
					m_name_lbl.add_theme_color_override("font_color", Color("#DCEAE2"))
				m_info_vb.add_child(m_name_lbl)

				var m_tags: Array[String] = []
				if is_bankrupt:
					m_tags.append("FALIDO")
				else:
					m_tags.append("%d esc." % p_props_count)
					if bool(p.get("in_jail", false)):
						m_tags.append("XADREZ")
					var jc_m: int = int(p.get("jail_free_cards", 0))
					if jc_m > 0:
						m_tags.append("Livre x%d" % jc_m)
				var m_sub_lbl: Label = Label.new()
				m_sub_lbl.text = " • ".join(m_tags)
				m_sub_lbl.clip_text = true
				m_sub_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
				m_sub_lbl.add_theme_font_size_override("font_size", _fs(10.0))
				m_sub_lbl.add_theme_color_override("font_color", Color("#F3C969") if bool(p.get("in_jail", false)) else Color("#90A99B"))
				m_info_vb.add_child(m_sub_lbl)

				var m_chev: Label = Label.new()
				m_chev.text = "▶" if is_active else "›"
				m_chev.mouse_filter = Control.MOUSE_FILTER_IGNORE
				m_chev.add_theme_font_size_override("font_size", _fs(13.0))
				m_chev.add_theme_color_override("font_color", Color("#F5D06F") if is_active else Color("#8EA89A"))
				m_row.add_child(m_chev)
		if _players_box != null and _players_box.get_parent() is ScrollContainer:
			UIStyleTokens.configure_touch_scroll(_players_box.get_parent() as ScrollContainer)
		return

	for i: int in range(players.size()):
		var p: Dictionary = players[i]
		var pid: int = int(p["id"])
		var p_col: Color = player_colors.get(pid, Color.WHITE)
		var is_active: bool = (i == current_idx)
		var is_bankrupt: bool = bool(p.get("bankrupt", false))
		var p_money: int = int(p["money"])
		var props: Array = p.get("properties", [])
		var props_count: int = props.size()
		var mono_groups: Array[String] = _get_player_monopoly_groups(p, _cached_tiles, players)

		var card: PanelContainer = PanelContainer.new()
		var bg_hex: String = "#1B2E24" if is_active else "#111A15"
		var bdr_col: Color = p_col if is_active else Color("#24362C")
		var sb: StyleBoxFlat = _make_panel_style(bg_hex, "#24362C", 10, 2 if is_active else 1)
		sb.border_color = bdr_col
		sb.content_margin_left = 8.0
		sb.content_margin_right = 10.0
		sb.content_margin_top = 6.0
		sb.content_margin_bottom = 6.0
		card.add_theme_stylebox_override("panel", sb)
		card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		card.tooltip_text = "Toque para inspecionar escrituras, construções e monopólios"
		var inspected_pid: int = pid
		UIStyleTokens.bind_tap_callback(card, func() -> void:
			player_inspected.emit(inspected_pid)
		)
		_players_box.add_child(card)

		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(row)

		var icon_panel: PanelContainer = PanelContainer.new()
		icon_panel.custom_minimum_size = Vector2(mini_dim, mini_dim)
		icon_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var icon_sb: StyleBoxFlat = _make_panel_style("#0B130F", "#D4AF37", 8, 2)
		icon_sb.border_color = p_col
		icon_sb.content_margin_left = 2.0
		icon_sb.content_margin_right = 2.0
		icon_sb.content_margin_top = 2.0
		icon_sb.content_margin_bottom = 2.0
		icon_panel.add_theme_stylebox_override("panel", icon_sb)
		row.add_child(icon_panel)

		var icon_tex: TextureRect = TextureRect.new()
		icon_tex.texture = _try_load_pawn_art(str(p.get("pawn_id", "cuia")))
		icon_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon_panel.add_child(icon_tex)

		var info_vb: VBoxContainer = VBoxContainer.new()
		info_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_vb.add_theme_constant_override("separation", 2)
		info_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(info_vb)

		var role_tag: String = _format_player_net_tag(p)
		var is_local_me: bool = _net_is_online and (not bool(p.get("is_bot", false))) and (pid == _net_local_player_id)
		var name_lbl: Label = Label.new()
		name_lbl.text = "%s%s" % [str(p["name"]), role_tag]
		name_lbl.clip_text = true
		name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if (is_active or is_local_me) and _bold_font != null:
			name_lbl.add_theme_font_override("font", _bold_font)
		name_lbl.add_theme_font_size_override("font_size", _fs(13.0))
		if is_bankrupt:
			name_lbl.add_theme_color_override("font_color", Color("#73827A"))
		elif is_active:
			name_lbl.add_theme_color_override("font_color", Color("#90E0EF") if is_bot_turn else Color("#FFFDF5"))
		elif is_local_me:
			name_lbl.add_theme_color_override("font_color", Color("#9CF6B8"))
		else:
			name_lbl.add_theme_color_override("font_color", Color("#E4EFE8"))
		info_vb.add_child(name_lbl)

		var tags: Array[String] = []
		if is_bankrupt:
			tags.append("FALIDO")
		else:
			tags.append("%d esc." % props_count)
			if not mono_groups.is_empty():
				tags.append("%d mon." % mono_groups.size())
			if bool(p.get("in_jail", false)):
				tags.append("XADREZ")
			var jc: int = int(p.get("jail_free_cards", 0))
			if jc > 0:
				tags.append("Livre x%d" % jc)

		var sub_lbl: Label = Label.new()
		sub_lbl.text = " • ".join(tags)
		sub_lbl.clip_text = true
		sub_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sub_lbl.add_theme_font_size_override("font_size", _fs(10.5))
		sub_lbl.add_theme_color_override("font_color", Color("#F3C969") if (bool(p.get("in_jail", false)) or not mono_groups.is_empty()) else Color("#95AE9F"))
		info_vb.add_child(sub_lbl)

		if not is_bankrupt and not mono_groups.is_empty():
			info_vb.add_child(_build_monopoly_badges_row(mono_groups))

		# Faixa visual instantânea dos grupos de cor/companhias possuídos (com borda dourada para monopólio completo)
		if not is_bankrupt and props_count > 0:
			var chips_flow: HFlowContainer = HFlowContainer.new()
			chips_flow.add_theme_constant_override("h_separation", 4)
			chips_flow.add_theme_constant_override("v_separation", 3)
			chips_flow.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var max_chips: int = mini(14, props_count)
			for c_idx: int in range(max_chips):
				var tid: int = int(props[c_idx])
				var chip_hex: String = "#4EA8DE"
				var chip_group: String = ""
				if tid >= 0 and tid < _cached_tiles.size():
					var t_data: Dictionary = _cached_tiles[tid]
					chip_group = str(t_data.get("group", ""))
					var col_str: String = str(t_data.get("color", ""))
					if col_str != "":
						chip_hex = col_str
				var is_mono_chip: bool = (chip_group != "") and (chip_group in mono_groups)
				var chip: Panel = Panel.new()
				chip.custom_minimum_size = Vector2(14.0 if _is_touch_mode else 11.0, 9.0 if _is_touch_mode else 7.0)
				chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
				var chip_sb: StyleBoxFlat = StyleBoxFlat.new()
				chip_sb.bg_color = Color(chip_hex)
				chip_sb.border_color = Color("#FFD166") if is_mono_chip else Color("#0A120E")
				chip_sb.set_border_width_all(2 if is_mono_chip else 1)
				chip_sb.set_corner_radius_all(2)
				chip.add_theme_stylebox_override("panel", chip_sb)
				chips_flow.add_child(chip)
			if props_count > max_chips:
				var more_lbl: Label = Label.new()
				more_lbl.text = "+%d" % (props_count - max_chips)
				more_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
				more_lbl.add_theme_font_size_override("font_size", _fs(9.5))
				more_lbl.add_theme_color_override("font_color", Color("#A7C2B2"))
				chips_flow.add_child(more_lbl)
			info_vb.add_child(chips_flow)

		var cash_lbl: Label = Label.new()
		cash_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		cash_lbl.size_flags_horizontal = Control.SIZE_SHRINK_END
		cash_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cash_lbl.text = "Falido" if is_bankrupt else _format_brl(p_money)
		if _bold_font != null:
			cash_lbl.add_theme_font_override("font", _bold_font)
		cash_lbl.add_theme_font_size_override("font_size", _fs(13.5))
		if is_bankrupt:
			cash_lbl.add_theme_color_override("font_color", Color("#73827A"))
		elif p_money < 0:
			cash_lbl.add_theme_color_override("font_color", Color("#FF758F"))
		elif is_active:
			cash_lbl.add_theme_color_override("font_color", Color("#A8FF78"))
		else:
			cash_lbl.add_theme_color_override("font_color", Color("#CBE0D3"))
		row.add_child(cash_lbl)

		var chevron_lbl: Label = Label.new()
		chevron_lbl.text = "›"
		chevron_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		chevron_lbl.add_theme_font_size_override("font_size", _fs(15.0))
		chevron_lbl.add_theme_color_override("font_color", Color("#8EA89A"))
		row.add_child(chevron_lbl)
	if _players_box != null and _players_box.get_parent() is ScrollContainer:
		UIStyleTokens.configure_touch_scroll(_players_box.get_parent() as ScrollContainer)


func _ensure_puzzle_hud() -> void:
	if _hud_root == null or _puzzle_banner != null:
		return
	var is_mobile: bool = _is_mobile_puzzle_ui()

	_puzzle_banner = PanelContainer.new()
	_puzzle_banner.name = "PuzzleBanner"
	_puzzle_banner.visible = false
	_puzzle_banner.z_index = 46
	_puzzle_banner.mouse_filter = Control.MOUSE_FILTER_STOP
	var banner_style: StyleBoxFlat = _make_panel_style("#1A1412", "#B86B35", 10, 2)
	banner_style.content_margin_left = 10.0 if is_mobile else 14.0
	banner_style.content_margin_right = 10.0 if is_mobile else 14.0
	banner_style.content_margin_top = 8.0
	banner_style.content_margin_bottom = 8.0
	banner_style.shadow_size = 12
	banner_style.shadow_color = Color(0.0, 0.0, 0.0, 0.52)
	_puzzle_banner.add_theme_stylebox_override("panel", banner_style)
	_hud_root.add_child(_puzzle_banner)

	var banner_vb: VBoxContainer = VBoxContainer.new()
	banner_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	banner_vb.add_theme_constant_override("separation", 6)
	_puzzle_banner.add_child(banner_vb)

	var top_row: HBoxContainer = HBoxContainer.new()
	top_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_row.add_theme_constant_override("separation", 8)
	banner_vb.add_child(top_row)

	var title_vb: VBoxContainer = VBoxContainer.new()
	title_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_vb.add_theme_constant_override("separation", 4)
	top_row.add_child(title_vb)

	_puzzle_title_label = Label.new()
	_puzzle_title_label.text = "Desafio do Tropeiro"
	_puzzle_title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if _bold_font != null:
		_puzzle_title_label.add_theme_font_override("font", _bold_font)
	_puzzle_title_label.add_theme_font_size_override("font_size", _fs(14.5 if is_mobile else 15.5))
	_puzzle_title_label.add_theme_color_override("font_color", Color("#D4A017"))
	title_vb.add_child(_puzzle_title_label)

	var turns_pill: PanelContainer = PanelContainer.new()
	turns_pill.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var turns_sb: StyleBoxFlat = _make_panel_style("#B86B35", "#D4A017", 6, 1)
	turns_sb.content_margin_left = 8.0
	turns_sb.content_margin_right = 8.0
	turns_sb.content_margin_top = 3.0
	turns_sb.content_margin_bottom = 3.0
	turns_pill.add_theme_stylebox_override("panel", turns_sb)
	title_vb.add_child(turns_pill)

	_puzzle_turns_label = Label.new()
	_puzzle_turns_label.text = "0 Turno(s) Restante(s)"
	if _bold_font != null:
		_puzzle_turns_label.add_theme_font_override("font", _bold_font)
	_puzzle_turns_label.add_theme_font_size_override("font_size", _fs(11.5 if is_mobile else 12.0))
	_puzzle_turns_label.add_theme_color_override("font_color", Color("#FFFDF5"))
	turns_pill.add_child(_puzzle_turns_label)

	_puzzle_restart_btn = Button.new()
	_puzzle_restart_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if is_mobile:
		_puzzle_restart_btn.text = "↻"
		_puzzle_restart_btn.tooltip_text = "Reiniciar Cenário"
		_apply_button_theme(_puzzle_restart_btn, "#24201E", "#332B26", "#1A1412", "#B86B35", Color("#D4A017"), true, 56.0, _fs(20.0), 8.0, true)
		_puzzle_restart_btn.custom_minimum_size = Vector2(56.0, 56.0)
	else:
		_puzzle_restart_btn.text = "↻ Reiniciar [R]"
		_puzzle_restart_btn.tooltip_text = "Reiniciar cenário instantaneamente"
		_apply_button_theme(_puzzle_restart_btn, "#24201E", "#332B26", "#1A1412", "#B86B35", Color("#D4A017"), true, 40.0, _fs(12.5), 12.0, true)
		_puzzle_restart_btn.custom_minimum_size = Vector2(148.0, 40.0)
	_puzzle_restart_btn.pressed.connect(func() -> void: puzzle_restart_requested.emit())
	top_row.add_child(_puzzle_restart_btn)

	_puzzle_dice_row = HFlowContainer.new()
	_puzzle_dice_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_puzzle_dice_row.add_theme_constant_override("h_separation", 6)
	_puzzle_dice_row.add_theme_constant_override("v_separation", 4)
	banner_vb.add_child(_puzzle_dice_row)

	_puzzle_goals_panel = PanelContainer.new()
	_puzzle_goals_panel.name = "PuzzleGoalsPanel"
	_puzzle_goals_panel.visible = false
	_puzzle_goals_panel.z_index = 46
	_puzzle_goals_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var goals_style: StyleBoxFlat = _make_panel_style("#1A1412", "#D4A017", 10, 1)
	goals_style.content_margin_left = 10.0
	goals_style.content_margin_right = 10.0
	goals_style.content_margin_top = 8.0
	goals_style.content_margin_bottom = 8.0
	goals_style.shadow_size = 10
	goals_style.shadow_color = Color(0.0, 0.0, 0.0, 0.45)
	_puzzle_goals_panel.add_theme_stylebox_override("panel", goals_style)
	_hud_root.add_child(_puzzle_goals_panel)

	var goals_vb: VBoxContainer = VBoxContainer.new()
	goals_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	goals_vb.add_theme_constant_override("separation", 6)
	_puzzle_goals_panel.add_child(goals_vb)

	_puzzle_goals_toggle_btn = Button.new()
	_puzzle_goals_toggle_btn.text = "Objetivos (0/0) ▾"
	_puzzle_goals_toggle_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_puzzle_goals_toggle_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_apply_button_theme(_puzzle_goals_toggle_btn, "#24201E", "#2F2A27", "#1A1412", "#B86B35", Color("#F5D06F"), true, 34.0 if is_mobile else 30.0, _fs(12.5), 10.0, true)
	_puzzle_goals_toggle_btn.pressed.connect(func() -> void:
		_puzzle_goals_expanded = not _puzzle_goals_expanded
		_refresh_puzzle_hud()
	)
	goals_vb.add_child(_puzzle_goals_toggle_btn)

	_puzzle_goals_list = VBoxContainer.new()
	_puzzle_goals_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_puzzle_goals_list.add_theme_constant_override("separation", 4)
	goals_vb.add_child(_puzzle_goals_list)


func _layout_puzzle_hud() -> void:
	var is_mobile: bool = _is_mobile_puzzle_ui()
	var vp_size: Vector2 = _get_effective_viewport_size()
	if _puzzle_result_card != null and vp_size.x >= 320.0:
		var res_w: float = clampf(vp_size.x * 0.92, 300.0, 500.0) if is_mobile else clampf(vp_size.x * 0.42, 480.0, 600.0)
		_puzzle_result_card.custom_minimum_size = Vector2(minf(res_w, vp_size.x - 16.0), 0.0)

	if _puzzle_banner == null or _puzzle_goals_panel == null:
		return
	var board_x: float = _last_board_rect.position.x
	var board_y: float = _last_board_rect.position.y
	var board_w: float = maxf(300.0, _last_board_rect.size.x)

	if is_mobile:
		_puzzle_banner.position = Vector2(board_x, board_y)
		_puzzle_banner.custom_minimum_size = Vector2(board_w, 0.0)
		_puzzle_banner.size = Vector2(board_w, 0.0)
		_puzzle_banner.reset_size()
		var banner_h: float = maxf(_puzzle_banner.size.y, _puzzle_banner.get_combined_minimum_size().y)

		_puzzle_goals_panel.position = Vector2(board_x, board_y + banner_h + 6.0)
		_puzzle_goals_panel.custom_minimum_size = Vector2(board_w, 0.0)
		_puzzle_goals_panel.size = Vector2(board_w, 0.0)
		_puzzle_goals_panel.reset_size()
	else:
		var qb_bottom: float = board_y + 14.0
		if _board_quick_bar != null and _board_quick_bar.visible:
			qb_bottom = _board_quick_bar.position.y + maxf(46.0, _board_quick_bar.size.y) + 8.0
		var banner_w: float = minf(maxf(360.0, board_w - 28.0), 860.0)
		_puzzle_banner.position = Vector2(board_x + 14.0, qb_bottom)
		_puzzle_banner.custom_minimum_size = Vector2(banner_w, 0.0)
		_puzzle_banner.size = Vector2(banner_w, 0.0)
		_puzzle_banner.reset_size()
		var banner_h: float = maxf(_puzzle_banner.size.y, _puzzle_banner.get_combined_minimum_size().y)

		var goals_w: float = minf(maxf(320.0, board_w - 28.0), 460.0)
		_puzzle_goals_panel.position = Vector2(board_x + 14.0, qb_bottom + banner_h + 6.0)
		_puzzle_goals_panel.custom_minimum_size = Vector2(goals_w, 0.0)
		_puzzle_goals_panel.size = Vector2(goals_w, 0.0)
		_puzzle_goals_panel.reset_size()


func _refresh_puzzle_hud() -> void:
	var is_puzzle: bool = bool(_cached_puzzle.get("is_puzzle_mode", false))
	if not is_puzzle:
		if _puzzle_banner != null:
			_puzzle_banner.visible = false
		if _puzzle_goals_panel != null:
			_puzzle_goals_panel.visible = false
		_apply_puzzle_mobile_dock_ergonomics(false)
		return

	_ensure_puzzle_hud()
	if _puzzle_banner == null or _puzzle_goals_panel == null:
		return

	_puzzle_banner.visible = true
	_puzzle_goals_panel.visible = true

	var title_txt: String = str(_cached_puzzle.get("title", "Desafio do Tropeiro"))
	var turns_rem: int = maxi(0, int(_cached_puzzle.get("turns_remaining", 0)))
	if _puzzle_title_label != null:
		_puzzle_title_label.text = title_txt
	if _puzzle_turns_label != null:
		_puzzle_turns_label.text = "%d Turno(s) Restante(s)" % turns_rem

	if _puzzle_dice_row != null:
		_clear_control_children(_puzzle_dice_row)
		var raw_queue: Variant = _cached_puzzle.get("dice_queue", [])
		var queue_arr: Array = raw_queue as Array if raw_queue is Array else []
		if queue_arr.is_empty():
			var empty_pill: PanelContainer = PanelContainer.new()
			var empty_sb: StyleBoxFlat = _make_panel_style("#24201E", "#4F6354", 6, 1)
			empty_sb.content_margin_left = 8.0
			empty_sb.content_margin_right = 8.0
			empty_sb.content_margin_top = 4.0
			empty_sb.content_margin_bottom = 4.0
			empty_pill.add_theme_stylebox_override("panel", empty_sb)
			var empty_lbl: Label = Label.new()
			empty_lbl.text = "Fila encerrada"
			empty_lbl.add_theme_font_size_override("font_size", _fs(11.5))
			empty_lbl.add_theme_color_override("font_color", Color("#B6CCBA"))
			empty_pill.add_child(empty_lbl)
			_puzzle_dice_row.add_child(empty_pill)
		else:
			for idx: int in range(queue_arr.size()):
				var item: Variant = queue_arr[idx]
				var d1: int = 1
				var d2: int = 1
				if item is Vector2i:
					var dv: Vector2i = item as Vector2i
					d1 = dv.x
					d2 = dv.y
				elif item is Dictionary:
					var dd: Dictionary = item as Dictionary
					d1 = int(dd.get("x", 1))
					d2 = int(dd.get("y", 1))
				var is_next: bool = (idx == 0)
				var badge_pill: PanelContainer = PanelContainer.new()
				var badge_sb: StyleBoxFlat = _make_panel_style("#223428" if is_next else "#24201E", "#D4A017" if is_next else "#B86B35", 6, 2 if is_next else 1)
				badge_sb.content_margin_left = 8.0
				badge_sb.content_margin_right = 8.0
				badge_sb.content_margin_top = 4.0
				badge_sb.content_margin_bottom = 4.0
				badge_pill.add_theme_stylebox_override("panel", badge_sb)

				var badge_lbl: Label = Label.new()
				var sum_val: int = d1 + d2
				badge_lbl.text = ("Próximo: 🎲 %d+%d = %d" % [d1, d2, sum_val]) if is_next else ("🎲 %d+%d = %d" % [d1, d2, sum_val])
				if is_next and _bold_font != null:
					badge_lbl.add_theme_font_override("font", _bold_font)
				badge_lbl.add_theme_font_size_override("font_size", _fs(11.5))
				badge_lbl.add_theme_color_override("font_color", Color("#FFF3C4") if is_next else Color("#EAEAEA"))
				badge_pill.add_child(badge_lbl)
				_puzzle_dice_row.add_child(badge_pill)

	var raw_objs: Variant = _cached_puzzle.get("objectives_status", [])
	var objs_arr: Array = raw_objs as Array if raw_objs is Array else []
	var total_objs: int = objs_arr.size()
	var met_objs: int = 0
	if _puzzle_goals_list != null:
		_clear_control_children(_puzzle_goals_list)
		for obj_var: Variant in objs_arr:
			if not (obj_var is Dictionary):
				continue
			var obj_dict: Dictionary = obj_var as Dictionary
			var met: bool = bool(obj_dict.get("met", false))
			if met:
				met_objs += 1
			var label_txt: String = str(obj_dict.get("label", ""))

			var row_pill: PanelContainer = PanelContainer.new()
			row_pill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var row_sb: StyleBoxFlat = _make_panel_style("#183322" if met else "#24201E", "#2E7D32" if met else "#B86B35", 6, 1)
			row_sb.content_margin_left = 8.0
			row_sb.content_margin_right = 8.0
			row_sb.content_margin_top = 5.0
			row_sb.content_margin_bottom = 5.0
			row_pill.add_theme_stylebox_override("panel", row_sb)

			var row_lbl: Label = Label.new()
			row_lbl.text = ("%s %s" % ["[✓]" if met else "[✗]", label_txt])
			row_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			row_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row_lbl.add_theme_font_size_override("font_size", _fs(12.0))
			row_lbl.add_theme_color_override("font_color", Color("#7BF1A8") if met else Color("#F3C969"))
			row_pill.add_child(row_lbl)
			_puzzle_goals_list.add_child(row_pill)
		_puzzle_goals_list.visible = _puzzle_goals_expanded

	if _puzzle_goals_toggle_btn != null:
		_puzzle_goals_toggle_btn.text = "Objetivos (%d/%d) %s" % [met_objs, total_objs, "▾" if _puzzle_goals_expanded else "▴"]

	_apply_puzzle_mobile_dock_ergonomics(true)
	_layout_puzzle_hud()


func _apply_puzzle_mobile_dock_ergonomics(is_puzzle_active: bool) -> void:
	if not _is_mobile_puzzle_ui():
		return
	var prim_h: float = 72.0 if is_puzzle_active else 50.0
	var sec_h: float = 72.0 if is_puzzle_active else 44.0
	var prim_sep: int = 12 if is_puzzle_active else 8
	var sec_sep: int = 12 if is_puzzle_active else 6

	if _human_dock_vbox != null:
		_human_dock_vbox.add_theme_constant_override("separation", 12 if is_puzzle_active else 6)
	if _primary_action_row != null:
		_primary_action_row.add_theme_constant_override("separation", prim_sep)
	if _secondary_action_row != null:
		_secondary_action_row.add_theme_constant_override("separation", sec_sep)

	for prim_btn: Button in [_btn_roll, _btn_buy, _btn_decline, _btn_end_turn]:
		if prim_btn != null:
			prim_btn.custom_minimum_size = Vector2(prim_btn.custom_minimum_size.x, prim_h)
	for sec_btn: Button in [_btn_trade_open, _btn_cart_open, _btn_deeds_jump]:
		if sec_btn != null:
			sec_btn.custom_minimum_size = Vector2(sec_btn.custom_minimum_size.x, sec_h)


func _ensure_puzzle_result_modal() -> void:
	if _puzzle_result_overlay != null or _modal_layer == null:
		return
	var is_mobile: bool = _is_mobile_puzzle_ui()
	_puzzle_result_overlay = _create_modal_backdrop(Callable())
	_puzzle_result_overlay.name = "PuzzleResultOverlay"

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_puzzle_result_overlay.add_child(center)

	_puzzle_result_card = PanelContainer.new()
	var card_sb: StyleBoxFlat = _make_panel_style("#1A1412", "#D4A017", 14, 2)
	card_sb.shadow_size = 24
	card_sb.shadow_color = Color(0.0, 0.0, 0.0, 0.68)
	_puzzle_result_card.add_theme_stylebox_override("panel", card_sb)
	center.add_child(_puzzle_result_card)

	var margin: MarginContainer = MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 18 if is_mobile else 24)
	margin.add_theme_constant_override("margin_right", 18 if is_mobile else 24)
	margin.add_theme_constant_override("margin_top", 18)
	margin.add_theme_constant_override("margin_bottom", 18)
	_puzzle_result_card.add_child(margin)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.add_theme_constant_override("separation", 12)
	margin.add_child(vbox)

	_puzzle_result_title_label = Label.new()
	_puzzle_result_title_label.text = "DESAFIO CONCLUÍDO!"
	_puzzle_result_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_puzzle_result_title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if _bold_font != null:
		_puzzle_result_title_label.add_theme_font_override("font", _bold_font)
	_puzzle_result_title_label.add_theme_font_size_override("font_size", _fs(20.0 if is_mobile else 22.0))
	_puzzle_result_title_label.add_theme_color_override("font_color", Color("#D4A017"))
	vbox.add_child(_puzzle_result_title_label)

	var stars_pill: PanelContainer = PanelContainer.new()
	stars_pill.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var stars_sb: StyleBoxFlat = _make_panel_style("#24201E", "#B86B35", 8, 1)
	stars_sb.content_margin_left = 14.0
	stars_sb.content_margin_right = 14.0
	stars_sb.content_margin_top = 6.0
	stars_sb.content_margin_bottom = 6.0
	stars_pill.add_theme_stylebox_override("panel", stars_sb)
	vbox.add_child(stars_pill)

	_puzzle_result_stars_label = Label.new()
	_puzzle_result_stars_label.text = "★ ★ ★ • 3/3 Estrelas"
	_puzzle_result_stars_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if _bold_font != null:
		_puzzle_result_stars_label.add_theme_font_override("font", _bold_font)
	_puzzle_result_stars_label.add_theme_font_size_override("font_size", _fs(16.0))
	_puzzle_result_stars_label.add_theme_color_override("font_color", Color("#F5D06F"))
	stars_pill.add_child(_puzzle_result_stars_label)

	_puzzle_result_desc_label = Label.new()
	_puzzle_result_desc_label.text = ""
	_puzzle_result_desc_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_puzzle_result_desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_puzzle_result_desc_label.add_theme_font_size_override("font_size", _fs(13.5))
	_puzzle_result_desc_label.add_theme_color_override("font_color", Color("#EAEAEA"))
	vbox.add_child(_puzzle_result_desc_label)

	var btn_box: BoxContainer = VBoxContainer.new() if is_mobile else HBoxContainer.new()
	btn_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_box.add_theme_constant_override("separation", 12)
	vbox.add_child(btn_box)

	var btn_h: float = 72.0 if is_mobile else 48.0

	_puzzle_result_restart_btn = Button.new()
	_puzzle_result_restart_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_apply_button_theme(_puzzle_result_restart_btn, "#D4A017", "#E5B32B", "#B8870F", "#FFF2C6", Color("#1A1412"), true, btn_h, _fs(15.0 if is_mobile else 14.0), 12.0, true)
	_puzzle_result_restart_btn.custom_minimum_size = Vector2(0.0, btn_h)
	_puzzle_result_restart_btn.pressed.connect(func() -> void:
		hide_puzzle_result_modal()
		puzzle_restart_requested.emit()
	)
	btn_box.add_child(_puzzle_result_restart_btn)

	_puzzle_result_lobby_btn = Button.new()
	_puzzle_result_lobby_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_apply_button_theme(_puzzle_result_lobby_btn, "#24201E", "#332B26", "#1A1412", "#B86B35", Color("#EAEAEA"), false, btn_h, _fs(14.5 if is_mobile else 13.5), 12.0, true)
	_puzzle_result_lobby_btn.custom_minimum_size = Vector2(0.0, btn_h)
	_puzzle_result_lobby_btn.pressed.connect(func() -> void:
		hide_puzzle_result_modal()
		menu_requested.emit()
	)
	btn_box.add_child(_puzzle_result_lobby_btn)


func show_puzzle_result_modal(scenario_id: String, success: bool, stars: int) -> void:
	_ensure_puzzle_result_modal()
	if _puzzle_result_overlay == null:
		return
	hide_deed_modal()
	hide_trade_modal()
	hide_pause_modal()
	hide_help_modal()

	var is_mobile: bool = _is_mobile_puzzle_ui()
	var sc_title: String = str(_cached_puzzle.get("title", "")).strip_edges()
	if sc_title == "" and scenario_id != "":
		for sc: PuzzleScenarioResource in PuzzleScenarioClass.build_builtin_scenarios():
			if sc != null and sc.scenario_id == scenario_id:
				sc_title = sc.title
				break
	if sc_title == "":
		sc_title = "Desafio do Tropeiro"

	var clean_stars: int = clampi(stars, 0, 3) if success else 0
	var star_chars: Array[String] = []
	for s_i: int in range(3):
		star_chars.append("★" if s_i < clean_stars else "☆")
	var stars_str: String = " ".join(PackedStringArray(star_chars))

	if _puzzle_result_card != null:
		var card_sb: StyleBoxFlat = _make_panel_style("#1A1412", "#D4A017" if success else "#B86B35", 14, 2)
		card_sb.shadow_size = 24
		card_sb.shadow_color = Color(0.0, 0.0, 0.0, 0.68)
		_puzzle_result_card.add_theme_stylebox_override("panel", card_sb)

	if _puzzle_result_title_label != null:
		_puzzle_result_title_label.text = "DESAFIO CONCLUÍDO!" if success else "DESAFIO NÃO CONCLUÍDO"
		_puzzle_result_title_label.add_theme_color_override("font_color", Color("#D4A017") if success else Color("#FF8A7A"))

	if _puzzle_result_stars_label != null:
		_puzzle_result_stars_label.text = "%s • %d/3 Estrelas" % [stars_str, clean_stars]
		_puzzle_result_stars_label.add_theme_color_override("font_color", Color("#F5D06F") if success else Color("#B6CCBA"))

	if _puzzle_result_desc_label != null:
		if success:
			_puzzle_result_desc_label.text = "%s superado com êxito! Seu progresso foi salvo." % sc_title
		else:
			_puzzle_result_desc_label.text = "Os objetivos de %s não foram cumpridos antes do limite de turnos ou houve falência." % sc_title

	if _puzzle_result_restart_btn != null:
		if success:
			_puzzle_result_restart_btn.text = "Jogar Novamente" if is_mobile else "Jogar Novamente [R / Espaço]"
		else:
			_puzzle_result_restart_btn.text = "Tentar Novamente" if is_mobile else "Tentar Novamente [R / Espaço]"

	if _puzzle_result_lobby_btn != null:
		_puzzle_result_lobby_btn.text = "Voltar ao Lobby" if is_mobile else "Voltar ao Lobby [ESC]"

	_layout_puzzle_hud()
	_puzzle_result_overlay.visible = true
	_puzzle_result_overlay.move_to_front()


func hide_puzzle_result_modal() -> void:
	if _puzzle_result_overlay != null:
		_puzzle_result_overlay.visible = false
