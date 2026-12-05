# Mapa Rápido do Projeto — Magnata do Pampa (`v1.3.0` / Build `25`)

> Leia este arquivo + `docs/HANDOFF_ACTIVE.md` + o Reference Card do domínio (`docs/cards/`) antes de abrir scripts longos. Economize tokens abrindo apenas os arquivos da sua whitelist.

## 1. Módulos Principais (`res://`)

| Pasta / Arquivo | Papel | Dono (`/atalho`) |
|---|---|---|
| `core/GameManager.gd` | Orquestrador autoritativo: FSM de turnos, modos (`dynamic`/`express`/`classic`/`puzzle`), economia (`P$ 2.558`), times (`FFA`/`2x2`/`3x3`/`2x2x2`), Fim de Safra, Passes, Espectador e rede | `/core` |
| `core/services/` | **10 serviços `RefCounted` puros** (`Economy`, `Property`, `Auction`, `Trade`, `TurnFlow`, `Card`, `Mission`, `Puzzle`, `Autosave`, `HudSnapshotBuilder`) | `/core` |
| `core/PuzzleScenarioResource.gd` | Recurso tipado de cenários determinísticos dos **Desafios do Tropeiro** | `/core` |
| `core/BotAI.gd` | IA `RefCounted` pura (5 perfis ocultos sob `[BOT]`, Pings aliados TTL 2, Balança Campeira, Passe de Porteira) | `/core` |
| `core/PlatformConfig.gd`, `core/BuildInfo.gd` | Detecção Desktop vs Android (`MAGNATA_FORCE_MOBILE=1`, usada em `core/`) e metadados de build (`data/version.json`) | `/core` |
| `core/NetworkManager.gd` | Host autoritativo (`peer_id = 1`), ENet LAN (`7777`), WSS Room Relay, Pings sigilosos por equipe, Espectador aliado, fallback `[BOT]` e reconexão 5 min | `/net` |
| `core/SoundManager.gd` | Áudio híbrido (`assets/audio/` Lyria 3.5 + síntese procedural `AudioStreamWAV`, pool 8 vozes, crossfade sazonal) | `/3d` |
| `data/board_data.json`, `chance_cards.json`, `version.json` | Tabuleiro (40 casas), baralho (24 cartas) e versão oficial | `/core` / `/qa` |
| `entities/Board3D.gd` | Tabuleiro 3D isométrico + câmera 2D de conferência, dados 3D (`dado_pampa.glb`), Pings 3D, foco espectador e peões `.glb` | `/3d` |
| `ui/GameHUD.gd`, `ui/SetupScreen.gd` | Base de HUD (Status, Estratégico, Carteira, Help, Espectador/Oráculo, Puzzle) e Lobby 3 etapas | `/ui` |
| `ui/modals/` | **3 controladores de modais:** `DeedDetailModalController.gd`, `TradeModalController.gd`, `VictoryModalController.gd` | `/ui` |
| `ui/shared/` | `UIStyleTokens.gd`, `PlatformProfileAdapter.gd` *(obrigatório em `ui/`)*, `MobileIconFactory.gd`, `ConstructionCartHelper.gd`, `TradeAndAuctionHelper.gd`, `FloatingTextSpawner.gd`, `NetWorthGraph.gd`, `RulesHelpData.gd`, `IntroScreen.gd`, `MatchLoadingOverlay.gd` | `/ui` |
| `ui/desktop/` | `DesktopGameHUD.gd`, `DesktopSetupScreen.gd` (`1920x1080` + atalhos) | `/ui` |
| `ui/android/` | `AndroidGameHUD.gd`, `AndroidSetupScreen.gd` (`540x960` retrato, alvos `>= 72px`/`>= 48px`, zero atalhos) | `/ui` |
| `tests/` | **13 testes headless** (`test_20_setembro`, `test_auction_system`, `test_deed_simulation`, `test_dice_faces`, `test_fim_de_safra`, `test_net_worth_stats`, `test_passe_porteira`, `test_puzzle_mode`, `test_setup_roster`, `test_spectator_network`, `test_tactical_pings`, `test_toast_dedupe`, `test_trade_parity`) | `/qa` |
| `tools/gates/` | Parse-Gate Shift-Left (`verify_godot.ps1`) e extrator de assinaturas (`extract_symbols.ps1` → `docs/cards/SYMBOL_MAP.md`) | `/qa` |
| `tools/signaling_server/server.mjs` | Relay WebSocket + `/health` + heartbeat + `lock_room`/`reconnect_room` para multiplayer web/mobile | `/net` |
| `tools/audio/generate_gemini_audio.py`, `tools/art/generate_luxury_2d_art.py` | Pipelines via **Gemini API paga** (Lyria 3.5 / arte 2D `512x512`) | `/3d` |
| `tools/blender/generate_3d_assets.py` | Geração headless de 19 modelos `.glb` para `assets/models/` | `/3d` |
| `tools/release/build_release.ps1` | Pipeline oficial Windows+Launcher `.zip` e Android `.apk` | `/qa` |
| `tools/launcher/` | Launcher Windows (`960x560`) isolado via `.gdignore` | `/qa` |
| `tools/qa/run_sim_tests.gd` | Testes automatizados de simulação de partida no Godot | `/qa` |

## 2. Sinais-Chave de Desacoplamento

- `GameManager`: `turn_state_changed`, `hud_state_synced`, `property_purchased`, `match_event_logged`, `match_finished`.
- `NetworkManager`: `lobby_synced`, `client_action_received`, `remote_match_started`, `remote_state_received`, `remote_event_received`, `tactical_ping_received`, `reaction_received`, `host_disconnected`.
- `Board3D`: `tile_clicked`, `dice_clicked`, `camera_view_changed`, `hop_step_played`.
- `GameHUD` / `SetupScreen` / `ui/modals/`: apenas emitem intenções do usuário; zero regra econômica em `ui/` e **uso exclusivo de `PlatformProfileAdapter.resolve_is_mobile(get_tree())`** (nunca `PlatformConfig` direto).

## 3. Documentação, Reference Cards & Contratos

- `docs/HANDOFF_ACTIVE.md`: marco atual, próximos 3 tickets prioritários e comandos rápidos (`docs/archive/HANDOFF_HISTORY.md` para histórico).
- `docs/cards/`: Reference Cards atômicos (`core_economy.md`, `core_services_api.md`, `ui_contracts.md`, `net_contracts.md`) + `SYMBOL_MAP.md`.
- `docs/GDD.md` & `README.md`: regras de domínio, modos, economia e guia do usuário.
- `docs/ARCHITECTURE.md`: contratos detalhados de sinais, serviços e UI híbrida.
- `docs/BACKLOG.json`: tickets ativos/abertos (`docs/archive/BACKLOG_HISTORY.json` para histórico concluído).
- `docs/ui_specs/`: specs e telas exportadas do **Google Stitch** (`deed_modal`, `endgame_analytics`, `setup_lobby`, `spectator_mode`, `tactical_pings`, `trade_fair`, `tropeiro_puzzles`).
- `docs/TASK_BRIEF_TEMPLATE.md`: formato Shift-Left de ticket (NotebookLM → Antigravity).

## 4. Comandos Zero-Token (rodar em `magnata-do-pampa/`)

- **Preflight & sincronia de regras:** `powershell -ExecutionPolicy Bypass -File .\.antigravity\automation\preflight_check.ps1`
- **Parse-Gate Shift-Left:** `powershell -ExecutionPolicy Bypass -File .\tools\gates\verify_godot.ps1 -ChangedFiles "caminho/arquivo.gd" -TestScript "res://tests/test_puzzle_mode.gd"`
- **Validação Dual-Profile:** `powershell -ExecutionPolicy Bypass -File .\.antigravity\automation\validate_and_commit.ps1 -TestMobile -SkipCommit`
- **Extrator de Símbolos:** `powershell -ExecutionPolicy Bypass -File .\tools\gates\extract_symbols.ps1`
- **Bundle NotebookLM (regera símbolos + 5 fontes + prompt):** `powershell -ExecutionPolicy Bypass -File .\.antigravity\automation\export_notebooklm_bundle.ps1`
- **Release Local (sem GitHub):** `powershell -ExecutionPolicy Bypass -File .\tools\release\build_release.ps1 -Targets All -NoBump -SkipGitHubRelease`
