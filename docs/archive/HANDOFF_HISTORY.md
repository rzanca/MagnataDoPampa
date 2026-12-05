# Handoff Histórico — Magnata do Pampa (Arquivo Cumulativo)

> **Nota:** Este arquivo preserva o histórico detalhado das sessões anteriores. Para o estado ativo da sessão atual, consulte [`docs/HANDOFF_ACTIVE.md`](../HANDOFF_ACTIVE.md).

- **Branch:** `main`
- **Versão arquivada:** `v1.3.0` (build `25`, ticket `POLISH-13` executado em 4 fases sobre `v1.2.0` / `309c6c8`)

---

## Histórico de Marcos Entregues

### `POLISH-13` — Polish v1.3 (v1.3.0, build 25)
- **Inventário T5 (Fonte única por informação — Antes vs Depois):**
  | Dado | Antes (Duplicação) | Depois (Fonte Única) |
  |---|---|---|
  | Rodada & Estação | Mini-badge `_round_badge`/`_round_label` (`10px`) no Hero + painel de turno | Painel de Status da Mesa (`T7`: `_status_strip_panel`, `16.5px` Desktop / `15px` Android) |
  | Estoque Banco (Casas/Hotéis) | Texto minúsculo `_bank_label` (`11px`) no Hero + resumo no Carrinho | Painel de Status da Mesa (`T7`: `🏠 x/M` e `🏨 y/H` lidos de `board_config` com alerta de escassez) |
  | Evento Recente / Diário | Mini-ticker `_ticker_panel` (`"AGORA:"`) no Hero Android + Toasts + Aba `Diário` | Toast rico temporário (`T9`) + histórico completo exclusivamente na aba `Diário` |
  | Missão Secreta Local | `_mission_bar` sempre visível + duplicação potencial em painel estratégico | `_mission_bar` recolhido automaticamente quando o Painel Estratégico (`T6`) está expandido (`active_objectives` passa a ser fonte única) |
  | Saldo compartilhado (Times) | `_adjust_player_money` replicando delta por colega -> 2–3 floats idênticos em `FloatingTextSpawner` | `FloatingTextSpawner.sync_players_balances()` deduplica por `team_id` (`1` float por mudança de equipe) |
  | Avisos em Equipe / Rede | Loop em `_evaluate_secret_missions()` chamava toast por aliado local no hotseat + `TOAST` sem `event_id` | `_toast_event_seq` (`event_id`) + janela `1500ms` por chave normalizada no `GameHUD.show_event_toast` + emissão local única |
- **Diagnóstico T4 (`dado_pampa.glb` & `entities/Board3D.gd`):**
  1. *Asset `.glb` (pré-fix):* Nó raiz `dado_pampa` (`Node3D`, escala `1,1,1`), `1` filho `MeshInstance3D` (`DadoPampa`), AABB `(-0.334..+0.334)`, `4` superfícies (`DadoIvory`, `PipGold`, `PipRed`, `PipDark`). **Causa raiz visual:** `add_box("DieCube", bevel=0.068)` marcava todas as faces planas com `use_smooth = True` sem `EdgeSplit`, gerando sombras manchadas nas faces planas sob o *GL Compatibility*. **Correção em `tools/blender/generate_3d_assets.py`:** flag `--only`, cubo exato `0.66` centrado na origem `(0,0,0)`, `use_smooth = False` nas `6` faces planas + modificador `EDGE_SPLIT` (`32°`), pips alinhados `+Z/+Y=1, -Z/-Y=6, -Y/+Z=2, +Y/-Z=5, +X=3, -X=4`.
  2. *Física e rotação em `Board3D.gd` (pré-fix):* dois `Tween` separados (`pos_tw` e `rot_tw`) com interpolação errática de `"quaternion"`, falta de tracking/cancelamento em `_dice_roll_tween` e ranges de `targets` (`-2.65..-1.90` vs `-1.45..-0.75`) permitindo distância mínima de `0.45` (< diagonal `~0.93` do dado). **Correção:** `DICE_REST_Y = 0.41`, `pick_dice_rest_positions()` garantindo separação XZ `>= 0.92` (`>= 0.85`) e distância `>= 1.65` do baralho `(1.52, 0.90)`, e `Tween` único via `tween_method` com 3 quiques decrescentes e tumble eixo-ângulo com `slerp` terminando exatamente em `final_quat` e `target_pos`. Clique central `_is_point_over_center_dice_screen` ampliado para os dados e área da arena em 3D/2D.
- **Caça a Bugs (Fase E — Achados e Correções):**
  1. *Toast duplicado de Missão Secreta em Hotseat Times:* `GameManager._evaluate_secret_missions()` disparava `hud.show_event_toast` dentro do loop de aliados para cada humano em `peer_id == 1` -> corrigido com emissão única local + `event_id` e `is_hero: true`.
  2. *Host inativo no slot 0 do Lobby Etapa 3:* `GameManager._on_lobby_config_changed` lia apenas `slots[0]` -> corrigido para localizar `peer_id == 1` antes do fallback de índice `0`.
  3. *Tick residual de relógio de leilão em `GAME_OVER`:* `GameManager._process(delta)` não verificava `current_state == TurnState.GAME_OVER` -> adicionada guarda explícita e reset de `_auction_clock_emit_accum = 0.0`.
  4. *Constante mágica no Carrinho de Obras e Carta do Lote:* `GameHUD` exibia `"Banco: 32C • 12H"` e `"+10%"` fixos -> substituídos pelos valores vindos do snapshot (`max_houses_bank`, `max_hotels_bank`, `unmortgage_interest_rate`).
  5. *Alvo tátil Android < 48px na barra secundária e erro off-tree em `FloatingTextSpawner`:* `AndroidGameHUD` teve `sec_h` elevado de `44px` para `48px` (`TOUCH_MIN_HEIGHT`); `FloatingTextSpawner._layout_toast_container`/`_get_toast_max_width` passaram a checar `is_inside_tree()`.
  6. *Estáticos:* `0` ocorrências de `R$`, `0` vazamentos de perfis de bots em `ui/`, `0` referências proibidas a `PlatformConfig`, `0` placeholders `pass`, e `0` `INTEGER_DIVISION` em toda a suíte.
- **Matriz Final de Entregas (`POLISH-13`):**
  - `T1 / T11`: `core/GameManager.gd`, `ui/GameHUD.gd`, `ui/SetupScreen.gd`, `ui/android/AndroidSetupScreen.gd` -> `tests/test_auction_system.gd` (**PASS**)
  - `T2`: `ui/shared/RulesHelpData.gd`, `ui/SetupScreen.gd`, `ui/android/AndroidSetupScreen.gd`, `ui/GameHUD.gd` -> `validate_and_commit.ps1 -TestMobile` (**PASS**)
  - `T3`: `ui/SetupScreen.gd`, `ui/android/AndroidSetupScreen.gd`, `core/GameManager.gd` -> `tests/test_setup_roster.gd` (**PASS**)
  - `T4`: `tools/blender/generate_3d_assets.py`, `assets/models/dado_pampa.glb`, `entities/Board3D.gd` -> `tests/test_dice_faces.gd` (**PASS**)
  - `T5 / T6 / T7`: `core/GameManager.gd`, `ui/GameHUD.gd`, `ui/android/AndroidGameHUD.gd` -> `tests/test_net_worth_stats.gd` (**PASS**)
  - `T8`: `core/GameManager.gd`, `ui/GameHUD.gd` -> `tests/test_deed_simulation.gd` (**PASS**)
  - `T9`: `core/GameManager.gd`, `ui/shared/FloatingTextSpawner.gd`, `ui/GameHUD.gd` -> `tests/test_toast_dedupe.gd` (**PASS**)
  - `T10`: `core/GameManager.gd`, `ui/GameHUD.gd` -> `tests/test_20_setembro.gd` (**PASS**)

### Marcos Anteriores (`v1.2.0` e anteriores)
- **`CORE-PUZ-01` + `UI-PUZ-01`:** Desafios do Tropeiro (`PuzzleScenarioResource.gd`, 4 cenários determinísticos, `deterministic_dice_queue`, `ConfigFile` em `user://puzzle_progress.cfg`, hub solo Desktop/Android).
- **`NET-SPEC-01` + `UI-SPEC-01`:** Modo Espectador pós-falência em equipe (`_spectator_peers`, `focus_on_player`, `set_spectator_free_camera`, Carta do Lote somente leitura com pings táticos e minigame Oráculo do Pampa em Pontos de Chimarrão).
- **`CORE-STATS-01` + `UI-STATS-01`:** Telemetria patrimonial rodada a rodada (`NetWorthGraph.gd` com `draw_line()`, Causos da Partida, exportação PNG `540x960` em `user://share_match.png`).
- **`CORE-DEED-01` + `UI-DEED-02`:** Simulador de Rentabilidade 6 Degraus (`TradeAndAuctionHelper.calculate_deed_simulation`) e Carta do Lote híbrida (Bottom Sheet `520px` Android / Painel `480px` Desktop + Triplo Sinal Visual de Hipoteca).
- **`CORE-PASS-01` + `UI-PASS-01`:** Passe de Porteira (`PASSE_PORTEIRA_VALUATION = 150`, exclusivo Estância Dinâmica, prompt contextual e Balança Campeira).
- **`NET-PING-01` + `UI-PING-01`:** Pings Táticos de Galpão (`block`, `buy`, `save`, `focus`) com sigilo autoritativo contra rivais e visualização 3D/2D.
- **`CORE-ECO-01` + `UI-ECO-01`:** Fim de Safra (rodada `25+`, suspensão de bônus da Casa 0, imposto progressivo até `50%` e leilão compulsório após `5` rodadas).
- **`UI-TRD-01` + `CORE-TRD-01` / `UI-AUC-01` + `CORE-AUC-01`:** Feira de Negócios multi-lotes com Balança Campeira e Leilão Dinâmico 5s.
