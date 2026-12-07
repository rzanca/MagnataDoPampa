# Handoff Ativo — Magnata do Pampa

- **Branch atual:** `main`
- **Versão oficial atual:** `v1.3.0` (build 25)
- **Referência histórica:** [docs/archive/HANDOFF_HISTORY.md](archive/HANDOFF_HISTORY.md)

## Último Marco Entregue (CORE-MOD-02 + UI-MOD-02 + CORE-PUZ-02 — Ciclo Arquitetural Concluído)

Concluído o ciclo completo de modularização estrutural e fundação de dados sob GDScript 2.0 estrito (`=2`):
- **Camada `core/` (`CORE-MOD-02a..02j`):** 10/10 serviços puros `RefCounted` delegados (`AutosaveService`, `CardService`, `MissionService`, `PuzzleService`, `EconomyService`, `PropertyService`, `AuctionService`, `TradeService`, `TurnFlowService` e `HudSnapshotBuilder`).
- **Camada `ui/` (`UI-MOD-02a..02c`):** 3/3 controladores de modais híbridos extraídos de `ui/GameHUD.gd` (`DeedDetailModalController`, `TradeModalController` e `VictoryModalController`), todos abaixo de 1.000 linhas com `gdlint` zerado e validados em modo Dual-Profile (`Desktop` + `MAGNATA_FORCE_MOBILE=1`).
- **Desafios do Tropeiro (`CORE-PUZ-02`):** Migração dos 4 cenários para arquivos físicos `res://data/puzzles/*.tres` carregados via `ResourceLoader.load` + `duplicate(true)` (compatível com Windows/Android) e suporte técnico a overrides de regras/estação/rodada/Passes/Fim de Safra/Leilão em `load_puzzle_scenario`.

## Próximos Tickets Prioritários do Backlog

| Ordem | Ticket | Foco Principal | Agente |
|---|---|---|---|
| 1 | `QA-FIX-01` | Blindar flake de RNG (Missão Secreta) no bloco `(d)` de `tests/test_passe_porteira.gd` | `/qa` |
| 2 | `CORE-PUZ-03` | Redesenhar e expandir o catálogo criativo de desafios em `data/puzzles/*.tres` | `/core` |

## Comandos Rápidos de Validação Local (PowerShell)

| Finalidade | Comando |
|---|---|
| Preflight do ambiente | `powershell -ExecutionPolicy Bypass -File .\.antigravity\automation\preflight_check.ps1` |
| Parse-Gate Shift-Left | `powershell -ExecutionPolicy Bypass -File .\tools\gates\verify_godot.ps1 -ChangedFiles "caminho/arquivo.gd" -TestScript "res://tests/test_puzzle_mode.gd"` |
| Validação Dual-Profile (obrigatória em `ui/`) | `powershell -ExecutionPolicy Bypass -File .\.antigravity\automation\validate_and_commit.ps1 -TestMobile -SkipCommit` |
| Extrator de Símbolos (`SYMBOL_MAP.md` + `MONOLITH_SLICES.md`) | `powershell -ExecutionPolicy Bypass -File .\tools\gates\extract_symbols.ps1` |
| Bundle NotebookLM | `powershell -ExecutionPolicy Bypass -File .\.antigravity\automation\export_notebooklm_bundle.ps1` |
| Build Local de Revisão (Windows + Android, sem bump) | `powershell -ExecutionPolicy Bypass -File .\tools\release\build_release.ps1 -Targets All -NoBump -SkipGitHubRelease` |
