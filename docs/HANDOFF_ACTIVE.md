# Handoff Ativo — Magnata do Pampa

- **Branch atual:** `main`
- **Versão oficial atual:** `v1.3.0` (build `25`)
- **Referência histórica:** [`docs/archive/HANDOFF_HISTORY.md`](archive/HANDOFF_HISTORY.md)

## Último Marco Entregue (`INFRA-OPT-01` & `INFRA-OPT-02` — Governança KV-Cache & Parse-Gate Multi-Sinal v1.3.0)

Concluídos os tickets `TOOL-GATE-01`, `DOCS-CARDS-01`, `CORE-MOD-01`, `UI-MOD-01`, `QA-SUITE-01`, `INFRA-OPT-01` e `INFRA-OPT-02` sobre a v1.3.0 (`POLISH-13`): `.antigravity/rules.md` enxuto (`37` linhas) estabilizado para KV-Cache, `docs/TASK_BRIEF_TEMPLATE.md` com testes `[READ-ONLY]` e Circuit Breaker, backlog fatiado em sub-tickets atômicos (`CORE-MOD-02a..j` e `UI-MOD-02a..c`), `SYMBOL_MAP.md` 100% íntegro sem truncamento `...`, índice de fatias `MONOLITH_SLICES.md` para `GameManager.gd` e `GameHUD.gd`, e `verify_godot.ps1` blindado com guarda de instância única, guarda arquitetural estática pré-Godot, validação multi-sinal, compressor de falhas raiz e resumo JSON na última linha de `stdout`.

## Próximos 3 Tickets Prioritários do Backlog

| Ordem | Ticket | Foco Principal | Agente |
|---|---|---|---|
| 1 | `CORE-MOD-02a` | Delegar persistência local de `GameManager.gd` para `AutosaveService.gd` | `/core` |
| 2 | `CORE-MOD-02b` | Delegar baralho regional e rateio 20 de Setembro para `CardService.gd` | `/core` |
| 3 | `CORE-MOD-02c` | Delegar verificação de Missões Secretas e elegibilidade de troféus para `MissionService.gd` | `/core` |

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
