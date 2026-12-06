# Handoff Ativo — Magnata do Pampa

- **Branch atual:** `main`
- **Versão oficial atual:** `v1.3.0` (build 25)
- **Referência histórica:** [docs/archive/HANDOFF_HISTORY.md](archive/HANDOFF_HISTORY.md)

## Último Marco Entregue (CORE-MOD-02 — 10/10 Serviços Core Delegados)

Concluída 100% da delegação modular (Strangler Fig) da camada `core/` em `core/GameManager.gd` para os 10 serviços puros `RefCounted` em `core/services/`: `AutosaveService.gd` (`02a`), `CardService.gd` (`02b`), `MissionService.gd` (`02c`), `PuzzleService.gd` (`02d`), `EconomyService.gd` (`02e`), `PropertyService.gd` (`02f`), `AuctionService.gd` (`02g`), `TradeService.gd` (`02h`), `TurnFlowService.gd` (`02i`) e `HudSnapshotBuilder.gd` (`02j`). Toda a suíte headless (`tests/` + `tools/qa/run_sim_tests.gd`) e o Dual-Profile (Desktop + Mobile) validados sob GDScript 2.0 estrito (`=2`) sem violações de guarda.

## Próximos 3 Tickets Prioritários do Backlog

| Ordem | Ticket | Foco Principal | Agente |
|---|---|---|---|
| 1 | `UI-MOD-02a` | Transferir `_build_deed_modal` de `ui/GameHUD.gd` para `ui/modals/DeedDetailModalController.gd` (Desktop 480px vs Android Bottom Sheet 520px + 6 degraus 72x64px) | `/ui` |
| 2 | `UI-MOD-02b` | Transferir `_build_trade_modal` de `ui/GameHUD.gd` para `ui/modals/TradeModalController.gd` (Desktop 920x620 vs Android gaveta >=72px) | `/ui` |
| 3 | `UI-MOD-02c` | Transferir `_build_victory_modal` de `ui/GameHUD.gd` para `ui/modals/VictoryModalController.gd` (pódio, NetWorthGraph e sigilo `[BOT]`) | `/ui` |

## Comandos Rápidos de Validação Local (PowerShell)

| Finalidade | Comando |
|---|---|
| Preflight do ambiente | `powershell -ExecutionPolicy Bypass -File .\.antigravity\automation\preflight_check.ps1` |
| Parse-Gate Shift-Left | `powershell -ExecutionPolicy Bypass -File .\tools\gates\verify_godot.ps1 -ChangedFiles "caminho/arquivo.gd" -TestScript "res://tests/test_deed_simulation.gd"` |
| Validação Dual-Profile (obrigatória em `ui/`) | `powershell -ExecutionPolicy Bypass -File .\.antigravity\automation\validate_and_commit.ps1 -TestMobile -SkipCommit` |
| Extrator de Símbolos (`SYMBOL_MAP.md` + `MONOLITH_SLICES.md`) | `powershell -ExecutionPolicy Bypass -File .\tools\gates\extract_symbols.ps1` |
| Bundle NotebookLM | `powershell -ExecutionPolicy Bypass -File .\.antigravity\automation\export_notebooklm_bundle.ps1` |

## Reference Cards Atômicos (`docs/cards/`)

- [core_services_api.md](cards/core/core_services_api.md) — APIs reais dos 10 serviços e sinais autoritativos
- [core_economy.md](cards/core/core_economy.md) — Invariantes financeiras, liquidação, Fim de Safra e Passes
- [ui_contracts.md](cards/ui/ui_contracts.md) — Matriz Android 540x960 vs Desktop 1920x1080, paleta e `PlatformProfileAdapter`
- [net_contracts.md](cards/net/net_contracts.md) — Topologia ENet/WSS, Pings Táticos, Espectador e Reconexão
- [SYMBOL_MAP.md](cards/SYMBOL_MAP.md) — Assinaturas públicas extraídas automaticamente
- [MONOLITH_SLICES.md](cards/MONOLITH_SLICES.md) — Índice `[inicio..fim]` de `GameManager.gd` e `GameHUD.gd`
