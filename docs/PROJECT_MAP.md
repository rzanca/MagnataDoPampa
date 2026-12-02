# Mapa Rápido do Projeto — Magnata do Pampa (`v1.0.0` / Build `21`)

> Leia este arquivo + `docs/HANDOFF.md` antes de abrir scripts longos. Economize tokens abrindo apenas os arquivos da sua tarefa.

## 1. Módulos Principais (`res://`)

| Pasta / Arquivo | Papel | Dono (`/atalho`) |
|---|---|---|
| `core/GameManager.gd` | FSM de turnos, economia (`P$ 2.558`), banco (`32` casas / `12` hotéis), times, falência | `/core` |
| `core/BotAI.gd` | IA `RefCounted` pura (perfis ocultos sob `[BOT]`) | `/core` |
| `core/PlatformConfig.gd`, `core/BuildInfo.gd` | Detecção Desktop vs Android (`MAGNATA_FORCE_MOBILE=1`) e metadados de build | `/core` |
| `core/NetworkManager.gd` | Host autoritativo (`peer_id = 1`), ENet LAN (`7777`), WSS Room Relay, fallback `[BOT]` | `/net` |
| `core/SoundManager.gd` | Áudio híbrido (`assets/audio/` + síntese procedural `AudioStreamWAV`) | `/3d` |
| `data/board_data.json`, `chance_cards.json`, `version.json` | Tabuleiro, cartas e versão oficial | `/core` / `/qa` |
| `entities/Board3D.gd` | Tabuleiro 3D isométrico + câmera 2D de conferência e peões `.glb` | `/3d` |
| `ui/GameHUD.gd`, `ui/SetupScreen.gd` | Base de HUD (incl. `_build_help_modal`) e Lobby | `/ui` |
| `ui/shared/` | `UIStyleTokens.gd`, `PlatformProfileAdapter.gd`, `MobileIconFactory.gd`, helpers de carrinho/troca/leilão, `IntroScreen.gd`, `MatchLoadingOverlay.gd` | `/ui` |
| `ui/desktop/` | `DesktopGameHUD.gd`, `DesktopSetupScreen.gd` (`1920x1080` + atalhos) | `/ui` |
| `ui/android/` | `AndroidGameHUD.gd`, `AndroidSetupScreen.gd` (`540x960` retrato, sem atalhos) | `/ui` |
| `tools/signaling_server/server.mjs` | Relay WebSocket + `/health` para multiplayer web/mobile | `/net` |
| `tools/audio/generate_gemini_audio.py`, `tools/art/generate_luxury_2d_art.py` | Pipelines via **Gemini API paga** (Lyria 3.5 / arte 2D) | `/3d` |
| `tools/blender/generate_3d_assets.py` | Geração headless de `.glb` para `assets/models/` | `/3d` |
| `tools/release/build_release.ps1` | Pipeline oficial Windows+Launcher `.zip` e Android `.apk` | `/qa` |
| `tools/launcher/` | Launcher Windows isolado via `.gdignore` | `/qa` |
| `tools/qa/run_sim_tests.gd` | Testes automatizados de simulação no Godot | `/qa` |

## 2. Sinais-Chave de Desacoplamento

- `GameManager`: `turn_state_changed`, `hud_state_synced`, `property_purchased`, `match_event_logged`, `match_finished`.
- `NetworkManager`: `lobby_synced`, `client_action_received`, `remote_match_started`, `remote_state_received`, `remote_event_received`, `host_disconnected`.
- `Board3D`: `tile_clicked`, `dice_clicked`, `hop_step_played`.
- `GameHUD` / `SetupScreen`: apenas emitem intenções do usuário; zero regra econômica em `ui/`.

## 3. Documentação & Contratos

- `docs/GDD.md`: regras, modos (`Estância Dinâmica`, `Clássico`, `FFA`/`2x2`/`3x3`) e economia.
- `docs/ARCHITECTURE.md`: contratos detalhados de sinais e snapshots.
- `docs/ui_specs/`: screenshots e specs exportadas do **Google Stitch** para novas telas.
- `docs/HANDOFF.md` & `docs/TASK_BRIEF_TEMPLATE.md`: ponto de retomada e formato de ticket enxuto.

## 4. Comandos Zero-Token (rodar em `magnata-do-pampa/`)

- **Preflight:** `powershell -ExecutionPolicy Bypass -File .\.antigravity\automation\preflight_check.ps1`
- **Validação Dual-Profile:** `powershell -ExecutionPolicy Bypass -File .\.antigravity\automation\validate_and_commit.ps1 -TestMobile -SkipCommit`
- **Bundle NotebookLM:** `powershell -ExecutionPolicy Bypass -File .\.antigravity\automation\export_notebooklm_bundle.ps1`
- **Release Local (sem GitHub):** `powershell -ExecutionPolicy Bypass -File .\tools\release\build_release.ps1 -Targets All -NoBump -SkipGitHubRelease`
