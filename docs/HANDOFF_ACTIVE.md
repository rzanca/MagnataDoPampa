# Handoff Ativo — Magnata do Pampa

- **Branch atual:** `main`
- **Versão oficial atual:** `v1.3.0` (build 25)
- **Referência histórica:** [docs/archive/HANDOFF_HISTORY.md](archive/HANDOFF_HISTORY.md)

## Último Marco Entregue (CORE-MOD-02 + UI-MOD-02 — Modularização Estrutural 100% Concluída)

Concluída 100% da extração modular planejada sob o padrão Strangler Fig em GDScript 2.0 estrito (`=2`):
- **Camada `core/` (`CORE-MOD-02a..02j`):** 10/10 serviços puros `RefCounted` delegados (`AutosaveService`, `CardService`, `MissionService`, `PuzzleService`, `EconomyService`, `PropertyService`, `AuctionService`, `TradeService`, `TurnFlowService` e `HudSnapshotBuilder`).
- **Camada `ui/` (`UI-MOD-02a..02c`):** 3/3 controladores de modais híbridos Desktop/Android extraídos de `ui/GameHUD.gd` (`DeedDetailModalController`, `TradeModalController` e `VictoryModalController`), todos abaixo do teto de 1.000 linhas com `gdlint` zerado e validados em modo Dual-Profile (`Desktop` + `MAGNATA_FORCE_MOBILE=1`).

## Próximos Tickets Prioritários do Backlog

| Ordem | Ticket | Foco Principal | Agente |
|---|---|---|---|
| 1 | `CORE-PUZ-02` | Expandir catálogo de cenários determinísticos (`.tres` / built-ins) nos *Desafios do Tropeiro* (Fim de Safra, Passe de Porteira, Outono/desipoteca, virada via Leilão) e validar `1..3` estrelas + UI Desktop/Android | `/core` |

## Comandos Rápidos de Validação Local (PowerShell)

| Finalidade | Comando |
|---|---|
| Preflight do ambiente | `powershell -ExecutionPolicy Bypass -File .\.antigravity\automation\preflight_check.ps1` |
| Parse-Gate Shift-Left | `powershell -ExecutionPolicy Bypass -File .\tools\gates\verify_godot.ps1 -ChangedFiles "caminho/arquivo.gd" -TestScript "res://tests/test_puzzle_mode.gd"` |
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
