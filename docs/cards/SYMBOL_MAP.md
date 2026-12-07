# Symbol Map — Assinaturas Publicas

> Gerado automaticamente por `tools/gates/extract_symbols.ps1`. Contem apenas declaracoes publicas (`signal`, `enum`, `const`, `func`, `static func`) com assinaturas 100% integras.

## Core Services (res://core/services/)

### `res://core/services/AuctionService.gd`
```gdscript
const AUCTION_CLOCK_SECONDS: float = 5.0
const INITIAL_BID_RATIO: float = 0.50
const ANTI_SNIPE_MIN_SECONDS: float = 2.0
func compute_starting_bid(tile_price: int) -> int
func create_auction_state(tile_idx: int, starting_bid: int, eligible_bidders: Array[int], is_bank_foreclosure: bool = false,) -> Dictionary
func compute_min_next_bid(auction_state: Dictionary, min_increment: int = 10) -> int
func validate_bid(auction_state: Dictionary, bidder_id: int, amount: int, bidder_cash: int, min_increment: int = 1,) -> Dictionary
func apply_bid(auction_state: Dictionary, bidder_id: int, amount: int) -> Dictionary
func apply_pass(auction_state: Dictionary, bidder_id: int) -> Dictionary
func tick_clock(auction_state: Dictionary, delta: float) -> Dictionary
func should_trigger_periodic_auction(rules_mode: String, interval_rounds: int, current_round: int) -> bool
```

### `res://core/services/AutosaveService.gd`
```gdscript
func save_json_dict(file_path: String, payload: Dictionary) -> bool
func load_json_dict(file_path: String) -> Dictionary
func clear_autosave(file_path: String) -> void
func has_valid_autosave(file_path: String) -> bool
func get_autosave_summary(file_path: String) -> Dictionary
```

### `res://core/services/CardService.gd`
```gdscript
const FERIADAO_RATEIO_PER_RIVAL: int = 20
const FERIADAO_FALLBACK_GIFT: int = 25
func shuffle_deck(all_cards: Array[Dictionary]) -> Array[Dictionary]
func draw_next_card(deck: Array[Dictionary], all_cards: Array[Dictionary]) -> Dictionary
func compute_20_setembro_rateio(active_rivals_count: int) -> int
func is_seasonal_card_allowed(card: Dictionary, seasons_enabled: bool) -> bool
func filter_allowed_cards(all_cards: Array[Dictionary], seasons_enabled: bool) -> Array[Dictionary]
func resolve_seasonal_card_amount(card: Dictionary, seasons_enabled: bool, current_season_id: String) -> Dictionary
func describe_chance_card_effect(card: Dictionary, seasons_enabled: bool, current_season_id: String, pass_go_bonus: int) -> Dictionary
```

### `res://core/services/EconomyService.gd`
```gdscript
const STARTING_CASH: int = 2558
const PASS_GO_BONUS: int = 200
const FIM_DE_SAFRA_START_ROUND: int = 25
const FIM_DE_SAFRA_MORTGAGE_LIMIT_ROUNDS: int = 5
const PASSE_PORTEIRA_VALUATION: int = 150
func is_fim_de_safra_active(rules_mode: String, fim_de_safra_enabled: bool, current_round: int) -> bool
func get_fim_de_safra_tax_percent(rules_mode: String, fim_de_safra_enabled: bool, current_round: int) -> int
func get_fim_de_safra_snapshot(rules_mode: String, fim_de_safra_enabled: bool, current_round: int, mortgaged_tiles: Dictionary[int, bool] = {}, property_owners: Dictionary[int, int] = {}, mortgaged_properties_rounds: Dictionary[int, int] = {},) -> Dictionary
func compute_mortgage_value(tile_price: int) -> int
func compute_unmortgage_cost_from_mortgage(mortgage_val: int, interest_rate: float = 0.10) -> int
func compute_unmortgage_cost(tile_price: int, interest_rate: float = 0.10) -> int
func compute_building_sell_value(house_cost: int) -> int
func compute_properties_liquidation_value(player_id: int, tiles: Array[Dictionary], property_owners: Dictionary[int, int], property_buildings: Dictionary[int, int], mortgaged_tiles: Dictionary[int, bool],) -> int
func compute_liquidation_max(player_money: int, player_id: int, tiles: Array[Dictionary], property_owners: Dictionary[int, int], property_buildings: Dictionary[int, int], mortgaged_tiles: Dictionary[int, bool],) -> int
func compute_properties_liquidation_value_for_props(prop_ids: Array[int], tiles: Array[Dictionary], property_buildings: Dictionary[int, int], mortgaged_tiles: Dictionary[int, bool],) -> int
func compute_max_liquidatable_cash_for_props(prop_ids: Array[int], tiles: Array[Dictionary], property_buildings: Dictionary[int, int], mortgaged_tiles: Dictionary[int, bool],) -> int
func compute_team_net_worth(team_id: int, players: Array[Dictionary], team_wallets: Dictionary[int, int], tiles: Array[Dictionary], property_owners: Dictionary[int, int], property_buildings: Dictionary[int, int], mortgaged_tiles: Dictionary[int, bool],) -> int
func compute_individual_net_worth(player: Dictionary, players: Array[Dictionary], is_team: bool, team_wallets: Dictionary[int, int], tiles: Array[Dictionary], property_buildings: Dictionary[int, int], mortgaged_tiles: Dictionary[int, bool],) -> int
func compute_player_net_worth(player_id: int, players: Array[Dictionary], team_wallets: Dictionary[int, int], tiles: Array[Dictionary], property_owners: Dictionary[int, int], property_buildings: Dictionary[int, int], mortgaged_tiles: Dictionary[int, bool],) -> int
func check_passe_porteira_usable(rules_mode: String, pending_rent: Dictionary, passes_count: int) -> bool
```

### `res://core/services/HudSnapshotBuilder.gd`
```gdscript
func sanitize_player_entry(player: Dictionary) -> Dictionary
func build_bank_stock_info(houses_left: int, hotels_left: int, max_houses: int = 32, max_hotels: int = 12) -> Dictionary
func build_base_snapshot(state: Dictionary) -> Dictionary
```

### `res://core/services/MissionService.gd`
```gdscript
const SECRET_MISSION_REWARD: int = 600
func is_mission_satisfied(mission_id: String, player_id: int, players: Array[Dictionary], tiles: Array[Dictionary], property_owners: Dictionary[int, int], property_buildings: Dictionary[int, int], mortgaged_tiles: Dictionary[int, bool], group_tile_cache: Dictionary[String, Array],) -> bool
func filter_visible_objectives(missions_by_player: Dictionary, viewer_id: int, players: Array[Dictionary]) -> Array[Dictionary]
func check_career_trophy_eligibility(trophy_id: String, winner_net_worth: int, is_team_mode: bool, rules_mode: String) -> bool
```

### `res://core/services/PropertyService.gd`
```gdscript
const BANK_MAX_HOUSES: int = 32
const BANK_MAX_HOTELS: int = 12
func has_color_monopoly(owner_id: int, group_name: String, group_tile_cache: Dictionary[String, Array], property_owners: Dictionary[int, int], players: Array[Dictionary],) -> bool
func has_mortgaged_in_group(group_name: String, group_tile_cache: Dictionary[String, Array], mortgaged_tiles: Dictionary[int, bool],) -> bool
func can_build_uniformly(tile_idx: int, target_level: int, group_tile_cache: Dictionary[String, Array], tiles: Array[Dictionary], property_buildings: Dictionary[int, int],) -> bool
func can_sell_uniformly(tile_idx: int, target_level: int, group_tile_cache: Dictionary[String, Array], tiles: Array[Dictionary], property_buildings: Dictionary[int, int],) -> bool
func validate_construction_cart(cart: Dictionary, player_id: int, player_money: int, bank_houses_left: int, bank_hotels_left: int, board_state: Dictionary, season_discount: float = 1.0,) -> Dictionary
func validate_target_levels_cart(raw_target_levels: Dictionary, player_id: int, player_money: int, bank_houses_left: int, bank_hotels_left: int, board_state: Dictionary, unit_buy_costs: Dictionary[int, int] = {}, unit_sell_values: Dictionary[int, int] = {}, season_discount: float = 1.0,) -> Dictionary
func compute_rent_for_tile(tile_idx: int, dice_sum: int, tiles: Array[Dictionary], group_tile_cache: Dictionary[String, Array], property_owners: Dictionary[int, int], property_buildings: Dictionary[int, int], mortgaged_tiles: Dictionary[int, bool], players: Array[Dictionary], season_id: String = "", default_company_mult: int = 10,) -> int
```

### `res://core/services/PuzzleService.gd`
```gdscript
const GROUP_ALIASES: Dictionary[String, String] = {
func normalize_group_alias(raw_group: String) -> String
func evaluate_objectives(objectives: Array[Dictionary], player_id: int, player_money: int, player_net_worth: int, player_bankrupt: bool, tiles: Array[Dictionary], property_owners: Dictionary[int, int], property_buildings: Dictionary[int, int], group_tile_cache: Dictionary[String, Array],) -> Array[Dictionary]
func are_all_objectives_met(results: Array[Dictionary]) -> bool
func compute_stars(turns_used: int, max_turns: int) -> int
```

### `res://core/services/TradeService.gd`
```gdscript
const PASSE_PORTEIRA_VALUATION: int = 150
func can_trade_tile(tile_idx: int, expected_owner_id: int, property_owners: Dictionary[int, int], property_buildings: Dictionary[int, int], tiles: Array[Dictionary], group_tile_cache: Dictionary[String, Array],) -> bool
func compute_side_valuation(tile_indices: Array[int], cash: int, passes: int, tiles: Array[Dictionary], mortgaged_tiles: Dictionary[int, bool],) -> int
func evaluate_parity(offer_value: int, request_value: int) -> Dictionary
func validate_multi_trade(sender_id: int, target_id: int, offer_tiles: Array[int], request_tiles: Array[int], cash_delta: int, offer_passes: int, request_passes: int, board_state: Dictionary, rules_mode: String,) -> Dictionary
```

### `res://core/services/TurnFlowService.gd`
```gdscript
const MAX_CONSECUTIVE_DOUBLES: int = 3
const JAIL_BAIL_COST: int = 50
func evaluate_dice_roll(d1: int, d2: int, prev_doubles: int) -> Dictionary
func compute_next_position(current_pos: int, steps: int, board_size: int = 40) -> Dictionary
func can_pay_jail_bail(player_cash: int, in_jail: bool, turn_state: int, waiting_roll_state: int, management_state: int = -1, jail_turns: int = 1, bail_cost: int = JAIL_BAIL_COST) -> bool
func find_next_alive_player_index(players: Array[Dictionary], current_idx: int) -> int
```

## UI Modals (res://ui/modals/)

### `res://ui/modals/DeedDetailModalController.gd`
```gdscript
const DESKTOP_PANEL_WIDTH: float = 480.0
const MOBILE_SHEET_HEIGHT: float = 520.0
const MOBILE_ACTION_MIN_H: float = 72.0
const MOBILE_TIER_BTN_SIZE: Vector2 = Vector2(72.0, 64.0)
func is_mobile_layout(tree: SceneTree) -> bool
func compute_modal_rect(vp_size: Vector2, tree: SceneTree) -> Rect2
func get_action_button_min_height(tree: SceneTree) -> float
func get_tier_button_size(tree: SceneTree) -> Vector2
func format_action_label(base_label: String, desktop_shortcut: String, tree: SceneTree) -> String
func build_triple_mortgage_state(is_mortgaged: bool, unmortgage_cost: int) -> Dictionary
func select_simulation_tier(simulation_levels: Array[Dictionary], tier_index: int) -> Dictionary
func open_deed(tile_idx: int, current_level: int = 0) -> void
func close_deed() -> void
func make_kpi_card(title_text: String, ctx: Dictionary) -> Dictionary
func build_modal(ctx: Dictionary) -> Dictionary
func layout_modal(ctx: Dictionary) -> void
```

### `res://ui/modals/TradeModalController.gd`
```gdscript
const DESKTOP_MODAL_SIZE: Vector2 = Vector2(920.0, 620.0)
const MOBILE_ACTION_MIN_H: float = 72.0
func is_mobile_layout(tree: SceneTree) -> bool
func compute_modal_rect(vp_size: Vector2, tree: SceneTree) -> Rect2
func get_action_button_min_height(tree: SceneTree) -> float
func reset_selection(new_target_id: int = -1) -> void
func toggle_offer_tile(tile_idx: int) -> void
func toggle_request_tile(tile_idx: int) -> void
func set_offer_passes(count: int, max_passes: int) -> int
func set_request_passes(count: int, max_passes: int) -> int
func compute_balance_summary(tiles: Array[Dictionary], mortgaged_map: Dictionary = {}) -> Dictionary
func layout_modal(ctx: Dictionary) -> void
func build_modal(ctx: Dictionary) -> Dictionary
```

### `res://ui/modals/VictoryModalController.gd`
```gdscript
const DESKTOP_MODAL_SIZE: Vector2 = Vector2(1380.0, 820.0)
const MOBILE_ACTION_MIN_H: float = 72.0
const SHARE_IMAGE_PATH: String = "user://share_match.png"
func is_mobile_layout(tree: SceneTree) -> bool
func compute_modal_rect(vp_size: Vector2, tree: SceneTree) -> Rect2
func get_action_button_min_height(tree: SceneTree) -> float
func format_action_label(base_label: String, desktop_shortcut: String, tree: SceneTree) -> String
func mask_bot_display_name(raw_name: String, is_bot: bool) -> String
func open_victory(victory_info: Dictionary) -> void
func close_victory() -> void
func get_share_output_path() -> String
func build_modal(ctx: Dictionary) -> Dictionary
func rebuild_card_for_profile(ctx: Dictionary) -> Dictionary
func layout_modal(ctx: Dictionary) -> void
func add_stat_row(ctx: Dictionary) -> void
func build_rankings_list(info: Dictionary, analytics: Dictionary) -> Array[Dictionary]
```

## Contratos Chave (PuzzleResource & UI Shared)

### `res://core/PuzzleScenarioResource.gd`
```gdscript
const PUZZLE_PROGRESS_PATH: String = "user://puzzle_progress.cfg"
const BUILTIN_SCENARIO_PATHS: Array[String] = [
static func load_progress(path: String = PUZZLE_PROGRESS_PATH) -> Dictionary
static func save_scenario_progress(scenario_id: String, stars: int, path: String = PUZZLE_PROGRESS_PATH) -> void
static func load_scenario_from_path(path: String) -> PuzzleScenarioResource
static func build_builtin_scenarios() -> Array[PuzzleScenarioResource]
```

### `res://ui/shared/PlatformProfileAdapter.gd`
```gdscript
const PROFILE_DESKTOP: String = "desktop"
const PROFILE_ANDROID: String = "android"
static func resolve_is_mobile(tree: SceneTree) -> bool
static func create_desktop_profile() -> RefCounted
static func create_android_profile() -> RefCounted
static func create_for_mobile_flag(mobile_active: bool) -> RefCounted
func compute_side_panel_width(viewport_width: float) -> float
func compute_toast_width(board_width: float) -> float
func compute_setup_columns(viewport_width: float) -> int
```

### `res://ui/shared/TradeAndAuctionHelper.gd`
```gdscript
const TRADE_CASH_STEPS: Array[int] = [50, 100, 250]
const PASSE_PORTEIRA_VALUATION: int = 150
const BANK_MAX_HOUSES: int = 32
const BANK_MAX_HOTELS: int = 12
static func apply_cash_step(current_cash: int, step: int, max_limit: int) -> int
static func normalize_tile_list(raw_tiles: Variant, fallback_single: int = -1) -> Array[int]
static func calculate_property_valuation(tile_idx: int, tiles_data: Array, mortgaged_map: Dictionary) -> int
static func calculate_properties_valuation(tile_indices: Array[int], tiles_data: Array, mortgaged_map: Dictionary) -> int
static func calculate_multi_trade_side_valuations(offer_tiles: Array[int], request_tiles: Array[int], cash_delta: int, tiles_data: Array, mortgaged_map: Dictionary, offer_passes: int = 0, request_passes: int = 0) -> Dictionary
static func evaluate_trade_parity_multi(offer_tiles: Array[int], request_tiles: Array[int], cash_delta: int, tiles_data: Array, mortgaged_map: Dictionary, is_allied: bool = false, offer_passes: int = 0, request_passes: int = 0) -> Dictionary
static func calculate_trade_side_valuations(offer_tile: int, request_tile: int, cash_delta: int, tiles_data: Array, mortgaged_map: Dictionary) -> Dictionary
static func evaluate_trade_parity(val_offer: int, val_request: int, is_allied: bool) -> Dictionary
static func evaluate_multi_trade_counterpart(offer_tiles: Array[int], request_tiles: Array[int], cash_delta: int, is_allied: bool = false, offer_passes: int = 0, request_passes: int = 0) -> Dictionary
static func evaluate_trade_counterpart(offer_tile: int, request_tile: int, cash_delta: int, is_allied: bool = false) -> Dictionary
static func format_trade_sides_multi(offer_names: Array[String], request_names: Array[String], cash_delta: int, offer_passes: int = 0, request_passes: int = 0) -> Dictionary
static func format_trade_sides(offer_name: String, request_name: String, cash_delta: int) -> Dictionary
const AUCTION_QUICK_INCREMENTS: Array[int] = [20, 50, 100]
const AUCTION_MIN_TOUCH_HEIGHT: float = 48.0
static func auction_opening_bid(face_value: int) -> int
static func auction_quick_bid_amounts(current_bid: int, min_next_bid: int) -> Array[int]
static func format_quick_bid_label(increment: int, resulting_bid: int) -> String
static func format_auction_clock(time_remaining_seconds: float) -> String
static func format_auction_status(current_bid: int, min_bid: int, highest_bidder_name: String, time_remaining_seconds: float = -1.0) -> String
static func calculate_deed_simulation(tile_idx: int, target_level: int, tiles_data: Array, buildings_map: Dictionary, owners_map: Dictionary, mortgaged_map: Dictionary, bank_houses_left: int = -1, bank_hotels_left: int = -1, player_teams: Dictionary = {}, house_cost_multiplier: float = 1.0) -> Dictionary
static func calculate_all_deed_simulations(tile_idx: int, tiles_data: Array, buildings_map: Dictionary, owners_map: Dictionary, mortgaged_map: Dictionary, bank_houses_left: int = -1, bank_hotels_left: int = -1, player_teams: Dictionary = {}, house_cost_multiplier: float = 1.0) -> Array[Dictionary]
```

### `res://ui/shared/ConstructionCartHelper.gd`
```gdscript
static func collect_player_monopolies(player_id: int, tiles: Array[Dictionary], owners_map: Dictionary[int, int], mortgaged_map: Dictionary[int, bool], allied_ids: Array[int] = []) -> Array[Dictionary]
static func evaluate_cart_state(monopolies: Array[Dictionary], tiles: Array[Dictionary], base_buildings: Dictionary[int, int], draft_buildings: Dictionary[int, int], bank_houses_left: int, bank_hotels_left: int, player_money: int, house_cost_multiplier: float = 1.0) -> Dictionary
```

### `res://ui/shared/FloatingTextSpawner.gd`
```gdscript
const GAIN_COLOR: Color = Color(UIStyleTokens.DS_PRIMARY)
const LOSS_COLOR: Color = Color(UIStyleTokens.DS_SECONDARY)
const OUTLINE_COLOR: Color = Color(0.04, 0.05, 0.04, 0.96)
const SHADOW_COLOR: Color = Color(0.0, 0.0, 0.0, 0.85)
const TOAST_FADE_IN: float = 0.22
const TOAST_FADE_OUT: float = 0.28
const MAX_ACTIVE_TOASTS: int = 2
const MAX_ACTIVE_HERO_TOASTS: int = 1
const FLOAT_RISE_PX: float = 60.0
const FLOAT_DURATION: float = 1.2
const DESKTOP_TOAST_MAX_W: float = 520.0
const DESKTOP_TOAST_TITLE_SIZE: int = 20
const DESKTOP_TOAST_HERO_TITLE_SIZE: int = 22
const DESKTOP_TOAST_DETAIL_SIZE: int = 14
const DESKTOP_TOAST_TOP_Y: float = 18.0
const ANDROID_TOAST_TOP_Y: float = 70.0
const ANDROID_TOAST_WIDTH_RATIO: float = 0.90
const ANDROID_TOAST_TITLE_SIZE: int = 16
const ANDROID_TOAST_HERO_TITLE_SIZE: int = 18
const ANDROID_TOAST_DETAIL_SIZE: int = 12
signal floating_number_spawned(delta: int, player_id: int)
signal rich_toast_spawned(title: String, detail: String, tone: String, is_hero: bool)
func setup(is_mobile: bool, bold_font: SystemFont = null) -> void
func set_mobile_mode(is_mobile: bool) -> void
func set_toasts_enabled(enabled: bool) -> void
func set_board_view(board_view: Node) -> void
func set_fallback_rect(rect: Rect2) -> void
func reset_tracking() -> void
func get_last_sync_float_count() -> int
func get_active_compact_toast_count() -> int
func get_active_hero_toast_count() -> int
func bind_core_manager(core_manager: Node) -> void
func sync_players_balances(players: Array[Dictionary]) -> void
func spawn_toast(event_text: String, tone: String = "default") -> PanelContainer
func spawn_rich_toast(title: String, detail: String, tone: String = "positive", is_hero: bool = false) -> PanelContainer
func spawn_floating_number(delta: int, screen_pos: Vector2) -> Label
```

### `res://ui/shared/NetWorthGraph.gd`
```gdscript
const SERIES_PALETTE: PackedStringArray = [
const LINE_STYLE_NAMES: PackedStringArray = [
func set_analytics_data(analytics: Dictionary, is_mobile_mode: bool = false) -> void
func set_view_mode(mode_id: String) -> void
func get_view_mode() -> String
func set_scrub_index(idx: int) -> void
func get_scrub_index() -> int
func get_readout_text() -> String
```

### `res://ui/shared/RulesHelpData.gd`
```gdscript
const MODE_SUMMARIES: Dictionary[String, String] = {
static func get_mode_two_line_summary(mode_id: String) -> String
static func get_rule_help(key: String, context: Dictionary = {}) -> Dictionary
```

