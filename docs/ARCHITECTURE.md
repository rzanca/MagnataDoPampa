# Arquitetura Técnica — Magnata do Pampa (Godot 4.7.x — v1.3.0)

## 1. Estrutura Real do Projeto (`res://`)

- **Núcleo, Regras e Serviços (`core/`):**
  - `core/GameManager.gd`: orquestrador autoritativo do jogo (máquina de estados finita `TurnState`, modos **Estância Dinâmica**, **Tropeiro Express**, **Clássico Tradicional** e **Desafios do Tropeiro**, formatos `FFA`, `2x2`, `3x3` e `2x2x2`, economia em **Pilas (`P$`)**, Fim de Safra, Passes de Porteira, Feira de Negócios com Balança Campeira, leilões dinâmicos/periódicos/20 de Setembro, Pings Táticos, Modo Espectador/Oráculo, telemetria patrimonial, auto-save e integração multiplayer). `main.gd` estende diretamente `res://core/GameManager.gd` na cena raiz `main.tscn`.
  - `core/services/` (**10 serviços `RefCounted` puros**, sem `ui/` nem `SceneTree`): `EconomyService.gd`, `PropertyService.gd`, `AuctionService.gd`, `TradeService.gd`, `TurnFlowService.gd`, `CardService.gd`, `MissionService.gd`, `PuzzleService.gd`, `AutosaveService.gd` e `HudSnapshotBuilder.gd`. Contratos resumidos em `docs/cards/core/core_services_api.md`.
  - `core/PuzzleScenarioResource.gd`: recurso tipado dos cenários determinísticos dos **Desafios do Tropeiro** (fila fixa de dados, limite de turnos, objetivos e estrelas em `user://puzzle_progress.cfg`).
  - `core/BotAI.gd`: classe `RefCounted` pura responsável pela tomada de decisão tática dos bots sob **5 arquétipos ocultos** (`AGRESSIVO`, `CONSERVADOR`, `MONOPOLISTA`, `IMOBILIARIO`, `ESPECULADOR`), sempre mascarados como `[BOT]` na UI, nos logs e nos snapshots de rede. Consome Pings Táticos aliados (`TTL = 2` rodadas), avalia Balança Campeira e decide uso de Passe de Porteira.
  - `core/NetworkManager.gd`: camada de rede autoritativa (Host `peer_id = 1` + até `5` clientes = 2 a 6 jogadores) com suporte a **ENet (LAN/Desktop, porta 7777)** e **Multiplayer Web (Relay WSS em estrela no Render)** com `lock_room`, `reconnect_room` (token 5 min), Ping RTT, reações rápidas, `TACTICAL_PING` filtrado só para aliados e modo espectador aliado (`_spectator_peers`).
  - `core/PlatformConfig.gd`: Autoload (`PlatformConfig`) de detecção de perfil de plataforma (`desktop` vs. `android`) com suporte a `force_mobile_ui` e `MAGNATA_FORCE_MOBILE=1`. Consultado por `core/GameManager.gd` e encapsulado em `ui/` pelo `PlatformProfileAdapter`.
  - `core/SoundManager.gd`: motor híbrido de áudio (`.ogg`/`.wav`/`.mp3` externos em `assets/audio/` + síntese procedural `AudioStreamWAV` de fallback) com pool de 8 vozes, crossfade sazonal e pausa automática em background.
  - `core/BuildInfo.gd`: leitor de `res://data/version.json`, comparação SemVer/build e parser opcional de `releases/latest` no GitHub.
- **Dados Externos (`data/`):**
  - `data/board_data.json`: parâmetros econômicos base (`starting_money = 2558`, `pass_go_bonus = 200`, `bail_cost = 50`, `max_houses_bank = 32`, `max_hotels_bank = 12`) e as 40 casas do tabuleiro com campos `art_id`, `group`, `price`, `rent`, `house_cost`, `mortgage`.
  - `data/chance_cards.json`: baralho regional *Sorte ou Azar, Tchê!* (24 cartas, incluindo eventos sazonais).
  - `data/version.json`: metadados oficiais de versão (`version`, `build_number`, `github_repo`, `release_notes`).
- **Visual e Entidades (`entities/` e `assets/`):**
  - `entities/Board3D.gd`: implementação 3D isométrica única com alternância fluida para câmera 2D de conferência, câmera dinâmica seguindo peão ativo, foco em aliado/visão livre no espectador (`focus_on_player`, `set_spectator_free_camera`), Pings Táticos 3D (`spawn_tactical_ping`), marcos 3D nos cantos, casas/hotéis 3D, ambientação externa de galpão e dados 3D (`dado_pampa.glb`) com física determinística em *Tween* único.
  - `assets/pawns/`, `assets/tiles/`, `assets/models/`, `assets/trophies/`, `assets/brand/` e `assets/audio/`: 41 artes 2D (`512x512` com mipmaps), 19 modelos `.glb` Blender, 6 troféus e trilhas Lyria 3.5.
- **Interface Híbrida (`ui/`):**
  - `ui/GameHUD.gd` e `ui/SetupScreen.gd`: camada base do HUD da partida e do Lobby em 3 etapas (instanciados por `GameManager.gd`).
  - `ui/modals/` (**3 controladores autônomos de modais**): `DeedDetailModalController.gd`, `TradeModalController.gd` e `VictoryModalController.gd`.
  - `ui/shared/`: componentes e helpers comuns (`UIStyleTokens.gd`, `PlatformProfileAdapter.gd`, `MobileIconFactory.gd`, `ConstructionCartHelper.gd`, `TradeAndAuctionHelper.gd`, `FloatingTextSpawner.gd`, `NetWorthGraph.gd`, `RulesHelpData.gd`, `IntroScreen.gd`, `MatchLoadingOverlay.gd`).
  - `ui/desktop/`: perfil dedicado Desktop (`1920x1080`, mouse/teclado, atalhos rápidos, Painel de Status, Painel Estratégico, Carta do Lote lateral `480px`, Feira `920x620`, Pós-Partida 2 colunas `1380x820`).
  - `ui/android/`: perfil dedicado Android retrato (`540x960` expandido, toque, alvos `>= 72px` no polegar / `>= 48px` secundários, `scroll_deadzone = 18px`, ícones `MobileIconFactory`, zero rótulos de atalhos de teclado).
- **Testes, Gates, Ferramentas e Automação (`tests/`, `tools/`, `docs/` e `builds/`):**
  - `tests/`: **13 testes headless** (`test_20_setembro.gd`, `test_auction_system.gd`, `test_deed_simulation.gd`, `test_dice_faces.gd`, `test_fim_de_safra.gd`, `test_net_worth_stats.gd`, `test_passe_porteira.gd`, `test_puzzle_mode.gd`, `test_setup_roster.gd`, `test_spectator_network.gd`, `test_tactical_pings.gd`, `test_toast_dedupe.gd`, `test_trade_parity.gd`).
  - `tools/gates/`: Parse-Gate Shift-Left (`verify_godot.ps1`: `gdformat`/`gdlint`/`gdparse` + `--import` + timeout `120s` + Regra dos Três Pontos) e extrator de assinaturas (`extract_symbols.ps1` → `docs/cards/SYMBOL_MAP.md`).
  - `tools/qa/`: suíte de simulação automatizada (`run_sim_tests.gd`).
  - `tools/art/`, `tools/audio/`, `tools/blender/`, `tools/launcher/`, `tools/signaling_server/`, `tools/release/`: subprojetos/pipelines isolados do Godot principal via `.gdignore`.
  - `docs/`: `GDD.md`, `ARCHITECTURE.md`, `PROJECT_MAP.md`, `HANDOFF_ACTIVE.md`, `BACKLOG.json`, `TASK_BRIEF_TEMPLATE.md`, `cards/` (Reference Cards + `SYMBOL_MAP.md`), `ui_specs/` (specs Google Stitch) e `archive/`.
  - `builds/`: pasta de saída local (`latest/`, `releases/`, `manifest.json`), ignorada pelo Godot (`.gdignore`) e Git (`.gitignore`).

---

## 2. Máquina de Estados Finita (`GameManager.TurnState`)

`core/GameManager.gd` controla todo o fluxo da partida através do enum:

```gdscript
enum TurnState {
	WAITING_ROLL, # Aguardando jogador rolar os dados (ou pagar fiança / usar carta livre no Xadrez)
	MOVING,       # Animação de dados e deslocamento do peão entre casas (entrada bloqueada)
	EVALUATING,   # Casa disponível sem dono: jogador escolhe Comprar ou Recusar (sempre opcional)
	MANAGEMENT,   # Pós-ação do turno: construir/vender equilibrado, hipotecar/desipotecar, negociar, encerrar turno
	GAME_OVER     # Condição de vitória atingida; modal de vitória + NetWorthGraph + Causos exibido
}
```

### Regras Invariantes do Fluxo de Turnos
- Comprar terreno ou companhia em `EVALUATING` é **sempre opcional** (`buy_current_property()` ou `decline_buy_property()` / `end_turn()`).
- Ações administrativas válidas (hipoteca, desipoteca `+10%`, venda equilibrada a `floori(float(house_cost) * 0.5)`, negociação, uso de Passe de Porteira, uso de carta *Sair Livre do Xadrez* ou fiança) nunca travam o encerramento do turno.
- Duplas consecutivas concedem rolagem extra (`_has_extra_roll = true`); `3` duplas seguidas enviam ao Xadrez (`send_to_jail()`).
- **Leilão Periódico** configurável em `_house_rules["auction_interval_rounds"]` (`0 / 3 / 4 / 5` rodadas); **Feriadão de 20 de Setembro (Casa 20)** ativo em todos os modos (`1×` por turno, sem duplicar leilão na rodada).
- **Fim de Safra** (opcional, rodada `25+`, bloqueado no Clássico): zera bônus da Casa 0, retém imposto progressivo (`10%` a `50%`) sobre aluguéis e aplica prazo de `5` rodadas para hipotecas antes de Leilão Bancário compulsório.
- **Desafios do Tropeiro (Puzzles):** fila determinística de dados (`PuzzleScenarioResource`), teto rígido de turnos e avaliação em tempo real dos objetivos (`PuzzleService`).
- Falência de bot conclui transferência/devolução de bens e avança o turno automaticamente; falência de jogador humano com aliado vivo em equipe ativa o **Modo Espectador** sem derrubar a conexão.

---

## 3. Contratos e Sinais Reais do Núcleo e da Apresentação

### 3.1. `core/GameManager.gd` (Núcleo Autoritativo)
**Sinais emitidos pelo núcleo para desacoplamento de UI híbrida (Desktop/Android):**
- `turn_state_changed(state: int, player_id: int, round_number: int)` — emitido a cada transição de fase/sincronização de estado do turno.
- `hud_state_synced(snapshot: Dictionary)` — payload normalizado do estado visível da partida (sem `bot_profile`, contendo jogadores, equipes, banco, estação, leilão, Fim de Safra, Passes, espectador, puzzle e histórico patrimonial).
- `property_purchased(player_id: int, tile_index: int, price: int)` — emitido quando uma escritura é adquirida.
- `match_event_logged(message: String)` — emitido para espelhamento de eventos públicos do Diário.
- `match_finished(victory_info: Dictionary)` — emitido ao alcançar `TurnState.GAME_OVER` (inclui pódio, histórico `NetWorthGraph`, Causos e Oráculo).

**API pública de comandos do núcleo (acionada via sinais das UIs ou ações validadas no Host):**
- Ciclo de partida e Puzzles: `load_board_data()`, `load_chance_cards()`, `open_setup_screen()`, `start_match_from_setup(...)`, `setup_match(...)`, `start_puzzle_scenario(...)`, `restart_current_puzzle()`, `save_local_autosave()`, `resume_local_autosave()`, `has_local_autosave()`, `clear_local_autosave()`.
- Ações de turno e Passes: `roll_dice()`, `move_player(...)`, `evaluate_tile(...)`, `buy_current_property()`, `decline_buy_property()`, `pay_bail()`, `use_jail_free_card()`, `use_passe_porteira()`, `pay_pending_rent()`, `send_to_jail(player: Dictionary)`, `end_turn()`.
- Gestão patrimonial, leilões, trocas, equipes e espectador: `build_on_property(tile_idx: int)`, `sell_building_on_property(tile_idx: int)`, `toggle_mortgage(tile_idx: int)`, `apply_construction_cart(...)`, `execute_trade_multi(...)`, `send_tactical_ping(...)`, `submit_oracle_bet(...)`, `leave_spectator_match()`, `toggle_camera_view()`, `is_team_mode()` (`"2v2"`, `"3v3"`, `"2v2v2"`), `send_reaction(reaction_id: String)`.
- Modos & Regras da Casa: `_game_rules_mode` (`"dynamic"`, `"express"`, `"classic"`, `"puzzle"`) e `house_rules` (`auction_on_decline`, `auction_interval_rounds`, `starting_cash`, `rent_in_jail`, `fim_de_safra_enabled`).

### 3.2. `core/BotAI.gd` (IA Pura — `RefCounted`)
Não emite sinais nem acessa `SceneTree`/UI. Expõe funções determinísticas/heurísticas puras:
- `assign_hidden_profiles(bot_count: int) -> Array[String]`
- Reservas por perfil: `get_buy_reserve(profile)`, `get_build_reserve(profile)`, `get_unmortgage_reserve(profile)`
- Decisões de turno: `should_use_jail_free_card(...)`, `should_pay_bail(...)`, `should_buy_property(...)`, `should_use_passe_porteira(...)`, `choose_building_to_buy(...)`, `choose_tile_to_unmortgage(...)`, `choose_liquidation_action(...)`
- Negociação e Pings: `choose_bot_trade_proposal(...)`, `evaluate_bot_trade_offer(...)` (respeitando Balança Campeira e Pings Táticos aliados com `TTL = 2` rodadas)
- Mensagens temáticas neutras (sem revelar arquétipo): `get_flavor_message(event_key, bot_name)`

### 3.3. `entities/Board3D.gd` (Tabuleiro 3D/2D Único)
**Sinais emitidos:**
- `tile_clicked(tile_index: int)` — disparado ao clicar/tocar qualquer uma das 40 casas do tabuleiro para inspeção de escritura.
- `dice_clicked()` — disparado ao clicar nos dados 3D sobre a mesa.
- `camera_view_changed(is_2d: bool)` — emitido ao alternar entre 3D isométrico e 2D de conferência.
- `hop_step_played()` — sincronização de áudio/passos durante o salto do peão.

**Métodos públicos principais:**
- Construção e estado: `build_board(tiles)`, `build_board_async(tiles, progress_cb)`, `get_player_color(player_id)`, `update_ownership(owners_map, mortgaged_map, player_teams)`, `update_buildings(buildings_map)`, `setup_tokens(players)`, `update_token_positions(players)`, `set_viewport_rect(rect)`, `set_render_paused(paused)`.
- Câmera, Espectador e Efeitos: `toggle_camera_view()`, `is_2d_camera_active()`, `set_camera_follow_enabled(enabled)`, `is_camera_follow_enabled()`, `reset_camera_focus()`, `set_active_player(player_id)`, `focus_on_player(player_id)`, `set_spectator_free_camera(enabled)`, `spawn_tactical_ping(tile_idx, ping_type, team_color)`, `animate_token_move(...)`, `play_dice_roll(d1, d2)`, `play_tile_pulse(...)`, `play_chance_card_animation(...)`, `apply_season_visuals(season_id)`, `cancel_animations()`.

### 3.4. `ui/GameHUD.gd`, `ui/modals/` e `ui/SetupScreen.gd`
- `GameHUD.gd` emite apenas intenções do usuário (`roll_pressed`, `buy_pressed`, `decline_buy_pressed`, `bail_pressed`, `use_jail_card_pressed`, `end_turn_pressed`, `build_pressed`, `sell_building_pressed`, `mortgage_pressed`, `trade_multi_executed`, `tactical_ping_requested`, `oracle_bet_submitted`, `puzzle_restart_requested`, `camera_toggle_requested`, etc.) — **zero regra econômica na UI**.
- `ui/modals/` (`DeedDetailModalController`, `TradeModalController`, `VictoryModalController`) encapsula layout Desktop/Android, seleção de degraus/lotes e formatação de rótulos (sem atalhos de teclado no Android).
- `SetupScreen.gd` organiza o Lobby em 3 etapas (**1. Modo + Hub Puzzles** → **2. Regras & Conexão com `ⓘ`** → **3. Mesa & 6 Slots Ativo/Inativo**).

### 3.5. `core/NetworkManager.gd`
- Emite `network_status_changed`, `web_room_code_changed`, `lobby_synced`, `peer_joined_room`, `peer_left_room`, `peer_rejoined`, `connection_failed_error`, `host_disconnected`, `client_action_received`, `remote_match_started`, `remote_state_received`, `remote_event_received`, `ping_updated`, `prewarm_status_changed`, `reaction_received` e `tactical_ping_received` (restrito aos aliados da mesma equipe).

---

## 4. Separação Híbrida de UI (`ui/shared/`, `ui/modals/`, `ui/desktop/`, `ui/android/`)

### Regra de Ouro de Desacoplamento de Plataforma
- Em **`core/` (`GameManager.gd`)**: o par de telas é instanciado via `PlatformConfig.is_mobile_ui_active()` (`true` → `AndroidGameHUD` + `AndroidSetupScreen`; `false` → `DesktopGameHUD` + `DesktopSetupScreen`).
- Em **`ui/` (`GameHUD.gd`, `SetupScreen.gd`, `ui/android/*`, `ui/desktop/*`, `ui/modals/*`)**: **PROIBIDO** referenciar `PlatformConfig` diretamente — usar exclusivamente `PlatformProfileAdapter.resolve_is_mobile(get_tree())`.
- Nenhuma regra econômica, de turnos, construção, hipoteca, falência ou IA é duplicada em `ui/`.

| Camada | Caminho | Responsabilidade |
|---|---|---|
| **Compartilhado** | `res://ui/shared/` | `UIStyleTokens.gd` (paleta flat luxo + `P$`), `PlatformProfileAdapter.gd`, `MobileIconFactory.gd`, `ConstructionCartHelper.gd`, `TradeAndAuctionHelper.gd`, `FloatingTextSpawner.gd` (toasts Hero/compactos + dedupe), `NetWorthGraph.gd`, `RulesHelpData.gd`, `IntroScreen.gd`, `MatchLoadingOverlay.gd`. |
| **Modais** | `res://ui/modals/` | `DeedDetailModalController.gd`, `TradeModalController.gd`, `VictoryModalController.gd`. |
| **Desktop** | `res://ui/desktop/` | `DesktopGameHUD.gd`, `DesktopSetupScreen.gd` (`1920x1080`, mouse/teclado, atalhos discretos, painéis acoplados). |
| **Android** | `res://ui/android/` | `AndroidGameHUD.gd`, `AndroidSetupScreen.gd` (`540x960` retrato expandido, toque `>= 72px`/`>= 48px`, `scroll_deadzone = 18px`, dock de polegar, zero atalhos de teclado). |

---

## 5. Parâmetros Base, Qualidade e Validação Shift-Left

- **Economia base:** saldo inicial `P$ 2.558` (configurável em Regras da Casa), terrenos `P$ 60..400`, `32` casas e `12` hotéis no banco, monopólio `2x` sem obras, companhias `dice_sum * multiplier`, desipoteca `+10%`, venda equilibrada `floori(float(house_cost) * 0.5)` e falência soma zero.
- **Qualidade estrita:** GDScript 2.0 100% tipado, 5 avisos como erro (`=2`) em `project.godot` (`untyped_declaration`, `integer_division`, `unused_variable`, `unused_parameter`, `unsafe_method_access`) e apenas **1 instância do Godot por vez** em validações/exportações headless.
- **Contratos atômicos:** detalhes operacionais em `docs/cards/core/core_economy.md`, `docs/cards/core/core_services_api.md`, `docs/cards/ui/ui_contracts.md`, `docs/cards/net/net_contracts.md` e `docs/cards/SYMBOL_MAP.md`.

---

## 6. Comandos Oficiais de Validação, Extração e Release

- **Preflight & sincronia de regras:** `powershell -ExecutionPolicy Bypass -File .\.antigravity\automation\preflight_check.ps1`
- **Parse-Gate Shift-Left:** `powershell -ExecutionPolicy Bypass -File .\tools\gates\verify_godot.ps1 -ChangedFiles "caminho/arquivo.gd" -TestScript "res://tests/test_puzzle_mode.gd"`
- **Validação Dual-Profile (Desktop + Android simulado):** `powershell -ExecutionPolicy Bypass -File .\.antigravity\automation\validate_and_commit.ps1 -TestMobile -SkipCommit`
- **Extrator de Símbolos & Bundle NotebookLM:**
  - `powershell -ExecutionPolicy Bypass -File .\tools\gates\extract_symbols.ps1`
  - `powershell -ExecutionPolicy Bypass -File .\.antigravity\automation\export_notebooklm_bundle.ps1`
- **Exportação Automatizada (Windows + Android + Launcher):**
  - `powershell -ExecutionPolicy Bypass -File .\tools\release\build_release.ps1 -Targets All` (flags: `-BumpPatch`, `-BumpMinor`, `-NoBump`, `-SkipGitHubRelease`)
- **Servidor Relay WSS local e testes:** `node .\tools\signaling_server\server.mjs` e `node .\tools\signaling_server\test_server.mjs`
