# Symbol Map — Assinaturas Publicas

> Gerado automaticamente por `tools/gates/extract_symbols.ps1`. Contem apenas declaracoes publicas (`signal`, `enum`, `const`, `func`).

## Core Services (res://core/services/)

### `res://core/services/AuctionService.gd`
```gdscript
const AUCTION_CLOCK_SECONDS: float = 5.0
const INITIAL_BID_RATIO: float = 0.50
const ANTI_SNIPE_MIN_SECONDS: float = 2.0
func compute_starting_bid(tile_price: int) -> int
func create_auction_state(
func validate_bid(
func apply_bid(auction_state: Dictionary, bidder_id: int, amount: int) -> Dictionary
func apply_pass(auction_state: Dictionary, bidder_id: int) -> Dictionary
func tick_clock(auction_state: Dictionary, delta: float) -> Dictionary
func should_trigger_periodic_auction(
```

### `res://core/services/AutosaveService.gd`
```gdscript
func save_json_dict(file_path: String, payload: Dictionary) -> bool
func load_json_dict(file_path: String) -> Dictionary
func clear_autosave(file_path: String) -> void
func has_valid_autosave(file_path: String) -> bool
```

### `res://core/services/CardService.gd`
```gdscript
const FERIADAO_RATEIO_PER_RIVAL: int = 20
const FERIADAO_FALLBACK_GIFT: int = 25
func shuffle_deck(all_cards: Array[Dictionary]) -> Array[Dictionary]
func draw_next_card(deck: Array[Dictionary], all_cards: Array[Dictionary]) -> Dictionary
func compute_20_setembro_rateio(active_rivals_count: int) -> int
func is_seasonal_card_allowed(card: Dictionary, seasons_enabled: bool) -> bool
```

### `res://core/services/EconomyService.gd`
```gdscript
const STARTING_CASH: int = 2558
const PASS_GO_BONUS: int = 200
const FIM_DE_SAFRA_START_ROUND: int = 25
const FIM_DE_SAFRA_MORTGAGE_LIMIT_ROUNDS: int = 5
const PASSE_PORTEIRA_VALUATION: int = 150
func is_fim_de_safra_active(
func get_fim_de_safra_tax_percent(
func get_fim_de_safra_snapshot(
func compute_mortgage_value(tile_price: int) -> int
func compute_unmortgage_cost(tile_price: int, interest_rate: float = 0.10) -> int
func compute_building_sell_value(house_cost: int) -> int
func compute_properties_liquidation_value(
func compute_liquidation_max(
func compute_team_net_worth(
func compute_player_net_worth(
func check_passe_porteira_usable(
```

### `res://core/services/HudSnapshotBuilder.gd`
```gdscript
func sanitize_player_entry(player: Dictionary) -> Dictionary
func build_bank_stock_info(
func build_base_snapshot(state: Dictionary) -> Dictionary
```

### `res://core/services/MissionService.gd`
```gdscript
const SECRET_MISSION_REWARD: int = 600
func is_mission_satisfied(
func filter_visible_objectives(
func check_career_trophy_eligibility(
```

### `res://core/services/PropertyService.gd`
```gdscript
const BANK_MAX_HOUSES: int = 32
const BANK_MAX_HOTELS: int = 12
func has_color_monopoly(
func has_mortgaged_in_group(
func can_build_uniformly(
func can_sell_uniformly(
func validate_construction_cart(
func compute_rent_for_tile(
```

### `res://core/services/PuzzleService.gd`
```gdscript
const GROUP_ALIASES: Dictionary[String, String] = {
func normalize_group_alias(raw_group: String) -> String
func evaluate_objectives(
func are_all_objectives_met(results: Array[Dictionary]) -> bool
func compute_stars(turns_used: int, max_turns: int) -> int
```

### `res://core/services/TradeService.gd`
```gdscript
const PASSE_PORTEIRA_VALUATION: int = 150
func can_trade_tile(
func compute_side_valuation(
func evaluate_parity(offer_value: int, request_value: int) -> Dictionary
func validate_multi_trade(
```

### `res://core/services/TurnFlowService.gd`
```gdscript
const MAX_CONSECUTIVE_DOUBLES: int = 3
const JAIL_BAIL_COST: int = 50
func evaluate_dice_roll(d1: int, d2: int, prev_doubles: int) -> Dictionary
func compute_next_position(current_pos: int, steps: int, board_size: int = 40) -> Dictionary
func can_pay_jail_bail(
func find_next_alive_player_index(players: Array[Dictionary], current_idx: int) -> int
```

## UI Modals (res://ui/modals/)

### `res://ui/modals/DeedDetailModalController.gd`
```gdscript
const PlatformProfileAdapter = preload("res://ui/shared/PlatformProfileAdapter.gd")
const UIStyleTokens = preload("res://ui/shared/UIStyleTokens.gd")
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
```

### `res://ui/modals/TradeModalController.gd`
```gdscript
const PlatformProfileAdapter = preload("res://ui/shared/PlatformProfileAdapter.gd")
const TradeAndAuctionHelper = preload("res://ui/shared/TradeAndAuctionHelper.gd")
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
func compute_balance_summary(
```

### `res://ui/modals/VictoryModalController.gd`
```gdscript
const PlatformProfileAdapter = preload("res://ui/shared/PlatformProfileAdapter.gd")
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
```

