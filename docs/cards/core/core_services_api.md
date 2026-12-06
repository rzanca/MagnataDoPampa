# Reference Card: Core Services API (`core/services/`)

> **Versão:** `v1.3.0` | **Regra:** GDScript 2.0 estritamente tipado, zero dependência de `ui/` ou `SceneTree` nos serviços puros (`RefCounted`).

## 1. Mapa Real dos 10 Serviços (`res://core/services/`)

| Serviço (`class_name`) | Arquivo | Responsabilidade Principal | Funções Públicas Reais (`SYMBOL_MAP.md`) |
|---|---|---|---|
| `EconomyService` | `EconomyService.gd` | Caixa, patrimônio, liquidação, Fim de Safra e Passe de Porteira | `is_fim_de_safra_active()`, `get_fim_de_safra_tax_percent()`, `get_fim_de_safra_snapshot()`, `compute_mortgage_value()`, `compute_unmortgage_cost()`, `compute_building_sell_value()`, `compute_properties_liquidation_value()`, `compute_liquidation_max()`, `compute_team_net_worth()`, `compute_player_net_worth()`, `check_passe_porteira_usable()` |
| `PropertyService` | `PropertyService.gd` | Monopólios, hipotecas no grupo, construção/venda uniforme, carrinho e aluguel | `has_color_monopoly()`, `has_mortgaged_in_group()`, `can_build_uniformly()`, `can_sell_uniformly()`, `validate_construction_cart()`, `compute_rent_for_tile()` |
| `AuctionService` | `AuctionService.gd` | Leilão dinâmico (`5.0s`, anti-snipe `2.0s`), lance inicial `50%` e leilão periódico | `compute_starting_bid()`, `create_auction_state()`, `validate_bid()`, `apply_bid()`, `apply_pass()`, `tick_clock()`, `should_trigger_periodic_auction()` |
| `TradeService` | `TradeService.gd` | Feira de Negócios multi-lotes, Passes (`P$ 150`) e Balança Campeira | `can_trade_tile()`, `compute_side_valuation()`, `evaluate_parity()`, `validate_multi_trade()` |
| `TurnFlowService` | `TurnFlowService.gd` | Rolagem/duplas (`MAX_CONSECUTIVE_DOUBLES = 3`), posição, fiança (`P$ 50`) e próximo jogador vivo | `evaluate_dice_roll()`, `compute_next_position()`, `can_pay_jail_bail()`, `find_next_alive_player_index()` |
| `CardService` | `CardService.gd` | Baralho *Sorte ou Azar, Tchê!*, filtro sazonal e Rateio de 20 de Setembro (`P$ 20` / fallback `P$ 25`) | `shuffle_deck()`, `draw_next_card()`, `compute_20_setembro_rateio()`, `is_seasonal_card_allowed()` |
| `MissionService` | `MissionService.gd` | Missões Secretas (`+P$ 600`), sigilo de objetivos visíveis e elegibilidade de troféus | `is_mission_satisfied()`, `filter_visible_objectives()`, `check_career_trophy_eligibility()` |
| `PuzzleService` | `PuzzleService.gd` | Desafios do Tropeiro determinísticos, aliases de grupos, checklist e estrelas (`1..3`) | `normalize_group_alias()`, `evaluate_objectives()`, `are_all_objectives_met()`, `compute_stars()` |
| `AutosaveService` | `AutosaveService.gd` | Persistência JSON do Auto-Save local (`user://autosave_match.json`) | `save_json_dict()`, `load_json_dict()`, `clear_autosave()`, `has_valid_autosave()` |
| `HudSnapshotBuilder` | `HudSnapshotBuilder.gd` | Sanitização de jogadores (sigilo `[BOT]`), estoque do banco e base de `hud_state_synced` | `sanitize_player_entry()`, `build_bank_stock_info()`, `build_base_snapshot()` |

## 2. Sinais Autoritativos (`GameManager` -> `ui/`)

- `hud_state_synced(snapshot: Dictionary)`: fonte única de estado para HUD, Painel de Status, Painel Estratégico, carteira, banco, leilão, Fim de Safra, Passes, Modo Espectador e Puzzle.
- `turn_state_changed(state: int, player_id: int, round_number: int)`: transições de `TurnState` (`WAITING_ROLL`, `MOVING`, `EVALUATING`, `MANAGEMENT`, `GAME_OVER`).
- `property_purchased(player_id: int, tile_index: int, price: int)` / `match_event_logged(message: String)` / `match_finished(victory_info: Dictionary)`.

## 3. Regras de Isolamento e Delegação (`CORE-MOD-02`)

1. **Zero acesso direto à UI:** `core/` e `core/services/` nunca importam ou acessam nós de `ui/`; toda comunicação ocorre via sinais e snapshots imutáveis.
2. **Sigilo de Bots:** Perfis internos de `BotAI.gd` nunca vazam para snapshots, logs ou UI; `HudSnapshotBuilder.sanitize_player_entry()` garante exibição apenas como `[BOT]`.
3. **Delegação progressiva:** Os 10 serviços existem e são validados em `res://core/services/`; o ticket `CORE-MOD-02` conclui a migração física do corpo restante de `core/GameManager.gd` para delegar a esses serviços sem quebrar os 13 testes em `tests/`.
4. **Assinaturas exatas:** Consulte sempre `docs/cards/SYMBOL_MAP.md` (gerado por `tools/gates/extract_symbols.ps1`) antes de alterar parâmetros.
