# Reference Card: Core Services API (`core/services/`)

> **Versão:** `v1.3.0` | **Regra:** GDScript 2.0 estritamente tipado, zero dependência de `ui/` ou `SceneTree` nos serviços puros.

## 1. Mapa dos 10 Serviços Alvo (`res://core/services/`)

| Serviço | Responsabilidade Principal | API Pública / Contratos-Chave |
|---|---|---|
| `EconomyService` | Caixa, patrimônio, falência e Fim de Safra | `adjust_money()`, `compute_net_worth()`, `compute_liquidation_max()`, `is_fim_de_safra_active()`, `get_fim_de_safra_tax_percent()` |
| `PropertyService` | Escrituras, monopólios, obras uniformes e hipoteca | `buy_property()`, `build_on_property()`, `apply_construction_cart()`, `sell_building()`, `toggle_mortgage()`, `unmortgage_cost()` |
| `AuctionService` | Leilão dinâmico (5s), periódico e Farroupilha | `start_auction()`, `place_bid()`, `pass_auction()`, `tick_auction_clock()`, `get_auction_snapshot()` |
| `TradeService` | Feira de Negócios multi-lotes, Passes e Balança | `execute_trade_multi()`, `validate_trade_offer()`, `can_trade_tile()`, `evaluate_parity()` |
| `TurnFlowService` | Máquina de Estados (`TurnState`), dados e Passe de Porteira | `roll_dice()`, `end_turn()`, `can_use_passe_porteira()`, `use_passe_porteira()`, `pay_pending_rent()` |
| `BoardRulesService` | Efeitos de casas especiais, Sorte/Revés e 20 de Setembro | `resolve_tile_landing()`, `draw_chance_card()`, `resolve_20_setembro()`, `apply_jail_rules()` |
| `MissionService` | Missões Secretas (`+600 Pilas`) e avaliação de equipe | `assign_secret_missions()`, `evaluate_secret_missions()`, `get_visible_objectives_for_player()` |
| `PuzzleService` | Desafios do Tropeiro determinísticos e estrelas `1..3` | `load_puzzle_scenario()`, `restart_current_puzzle()`, `check_puzzle_conditions()`, `get_puzzle_snapshot()` |
| `TelemetryService` | Histórico patrimonial, Causos da Partida e Auto-Save | `record_round_snapshot()`, `build_match_analytics()`, `save_local_autosave()`, `resume_local_autosave()` |
| `LobbyRosterService` | Slots `2..6`, formatos (`FFA`/`2x2`/`3x3`/`2x2x2`) e `[BOT]` | `setup_match()`, `sanitize_player_configs()`, `assign_team_wallets()`, `mask_bot_identity()` |

## 2. Sinais Autoritativos (`GameManager` -> `ui/`)

- `hud_state_synced(snapshot: Dictionary)`: fonte única de estado para HUD, carteira, banco, leilão, Fim de Safra, Passes e Puzzle.
- `turn_state_changed(new_state: int)`: transições de `TurnState` (`WAITING_ROLL`, `MOVING`, `EVALUATING`, `MANAGEMENT`, `GAME_OVER`).
- `auction_updated(auction_info: Dictionary)` / `match_finished(victory_info: Dictionary)` / `puzzle_completed(scenario_id: String, success: bool, stars: int)`.

## 3. Regras de Isolamento

1. **Zero acesso direto à UI:** `core/` nunca importa ou acessa nós de `ui/`; toda comunicação ocorre via sinais e snapshots imutáveis.
2. **Sigilo de Bots:** Perfis internos de `BotAI.gd` nunca vazam para snapshots, logs ou UI; exibir apenas `[BOT]`.
3. **Fontes atuais:** Enquanto a extração modular de `GameManager.gd` para `core/services/` progride, consultar `docs/cards/SYMBOL_MAP.md` para assinaturas exatas.
