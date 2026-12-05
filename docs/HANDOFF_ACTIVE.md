# Handoff Ativo — Magnata do Pampa

- **Branch atual:** `main`
- **Versão oficial atual:** `v1.3.0` (build `25`)
- **Referência histórica:** [`docs/archive/HANDOFF_HISTORY.md`](archive/HANDOFF_HISTORY.md)

## Último Marco Entregue (`POLISH-13` — Polish & Modularização v1.3.0)

O marco `POLISH-13` consolidou a versão `v1.3.0` (build `25`) com desduplicação total da HUD (Painel de Status da Mesa e Painel Estratégico expansível sem vazar missão rival), overhaul determinístico dos dados 3D (`dado_pampa.glb` + `Tween` único com 3 quiques em `Board3D.gd`), Lobby Etapa 3 com 6 slots `Ativo/Inativo` e seletor de equipe, resumos de regras com popups `ⓘ` (`RulesHelpData.gd`), Carta do Lote e Carteira repaginadas, Toasts Hero/compactos com deduplicação por `event_id`, revisão do Leilão Periódico e Feriadão de 20 de Setembro, além da introdução da infraestrutura Shift-Left (`project.godot` estrito + `verify_godot.ps1`) e dos Reference Cards em `docs/cards/`.

## Próximos 3 Tickets Prioritários do Backlog

| Ordem | Ticket | Foco Principal | Agente |
|---|---|---|---|
| 1 | `CORE-MOD-01` | Extrair os 10 serviços puros de `GameManager.gd` para `res://core/services/` com conformidade total às regras estritas (`=2`) de `project.godot` | `/core` |
| 2 | `UI-MOD-01` | Extrair controladores de modais (`ui/modals/`) e adequar `main.gd`, `DesktopGameHUD.gd` e `tests/*.gd` às regras estritas (`unsafe_method_access=2`, `unused_parameter=2`) | `/ui` |
| 3 | `QA-SUITE-01` | Executar suíte completa de testes headless (`tests/test_*.gd`) via `verify_godot.ps1` e `validate_and_commit.ps1 -TestMobile` após conformidade estrita | `/qa` |

## Comandos Rápidos de Validação Local (PowerShell)

| Finalidade | Comando |
|---|---|
| Preflight do ambiente | `powershell -ExecutionPolicy Bypass -File .\.antigravity\automation\preflight_check.ps1` |
| Parse-Gate Shift-Left | `powershell -ExecutionPolicy Bypass -File .\tools\gates\verify_godot.ps1 -ChangedFiles "caminho/arquivo.gd" -TestScript "res://tests/test_puzzle_mode.gd"` |
| Validação Dual-Profile (sem commit) | `powershell -ExecutionPolicy Bypass -File .\.antigravity\automation\validate_and_commit.ps1 -TestMobile -SkipCommit` |
| Extrator de Símbolos (`SYMBOL_MAP.md`) | `powershell -ExecutionPolicy Bypass -File .\tools\gates\extract_symbols.ps1` |
| Bundle NotebookLM | `powershell -ExecutionPolicy Bypass -File .\.antigravity\automation\export_notebooklm_bundle.ps1` |

## Reference Cards Atômicos (`docs/cards/`)

- [`core_services_api.md`](cards/core/core_services_api.md) — APIs dos 10 serviços e sinais autoritativos
- [`core_economy.md`](cards/core/core_economy.md) — Invariantes financeiras, liquidação, Fim de Safra e Passes
- [`ui_contracts.md`](cards/ui/ui_contracts.md) — Matriz Android `540x960` vs Desktop `1920x1080`, paleta e `PlatformProfileAdapter`
- [`net_contracts.md`](cards/net/net_contracts.md) — Topologia ENet/WSS, Pings Táticos, Espectador e Reconexão
- [`SYMBOL_MAP.md`](cards/SYMBOL_MAP.md) — Assinaturas públicas extraídas automaticamente
