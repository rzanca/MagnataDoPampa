# Handoff Ativo — Magnata do Pampa

- **Branch atual:** `main`
- **Versão oficial atual:** `v1.3.0` (build 25)
- **Referência histórica:** [docs/archive/HANDOFF_HISTORY.md](archive/HANDOFF_HISTORY.md)

## Último Marco Entregue (CORE-MOD-02a..02d, INFRA-OPT-02b & QA-SUITE-02)

Concluídos os 4 primeiros serviços do Strangler Fig sobre `core/GameManager.gd` (`AutosaveService.gd`, `CardService.gd`, `MissionService.gd` e `PuzzleService.gd`), o hotfix do Parse-Gate (`INFRA-OPT-02b`: encerramento limpo do processo Godot no Windows sem travar o runner, corte de `gdformat`/`gdlint` não-bloqueante em arquivos legados `> 1000` linhas mantendo `gdparse` + guarda estática bloqueantes, e trava `[NO-READ-UNLESS-FAIL | READ-ONLY]` no `TASK_BRIEF_TEMPLATE.md`), o saneamento estrito (`=2`) de toda a suíte headless (`QA-SUITE-02`: 13/13 testes em `tests/` + `tools/qa/run_sim_tests.gd`), e a correção de lookup em `TypedDictionary` de `core/BotAI.gd`.

## Próximos 3 Tickets Prioritários do Backlog

| Ordem | Ticket | Foco Principal | Agente |
|---|---|---|---|
| 1 | `CORE-MOD-02e` | Delegar liquidação, patrimônio, hipotecas, Passe de Porteira e Fim de Safra para `EconomyService.gd` | `/core` |
| 2 | `CORE-MOD-02f` | Delegar monopólios, aluguéis e construção uniforme para `PropertyService.gd` | `/core` |
| 3 | `CORE-MOD-02g` | Delegar leilão dinâmico, anti-snipe e lances para `AuctionService.gd` | `/core` |

## Comandos Rápidos de Validação Local (PowerShell)

| Finalidade | Comando |
|---|---|
| Preflight do ambiente | `powershell -ExecutionPolicy Bypass -File .\.antigravity\automation\preflight_check.ps1` |
| Parse-Gate Shift-Left | `powershell -ExecutionPolicy Bypass -File .\tools\gates\verify_godot.ps1 -ChangedFiles "caminho/arquivo.gd" -TestScript "res://tests/test_puzzle_mode.gd"` |
| Validação Dual-Profile (sem commit) | `powershell -ExecutionPolicy Bypass -File .\.antigravity\automation\validate_and_commit.ps1 -TestMobile -SkipCommit` |
| Extrator de Símbolos (`SYMBOL_MAP.md` + `MONOLITH_SLICES.md`) | `powershell -ExecutionPolicy Bypass -File .\tools\gates\extract_symbols.ps1` |
| Bundle NotebookLM | `powershell -ExecutionPolicy Bypass -File .\.antigravity\automation\export_notebooklm_bundle.ps1` |

## Reference Cards Atômicos (`docs/cards/`)

- [core_services_api.md](cards/core/core_services_api.md) — APIs reais dos 10 serviços e sinais autoritativos
- [core_economy.md](cards/core/core_economy.md) — Invariantes financeiras, liquidação, Fim de Safra e Passes
- [ui_contracts.md](cards/ui/ui_contracts.md) — Matriz Android 540x960 vs Desktop 1920x1080, paleta e `PlatformProfileAdapter`
- [net_contracts.md](cards/net/net_contracts.md) — Topologia ENet/WSS, Pings Táticos, Espectador e Reconexão
- [SYMBOL_MAP.md](cards/SYMBOL_MAP.md) — Assinaturas públicas extraídas automaticamente
- [MONOLITH_SLICES.md](cards/MONOLITH_SLICES.md) — Índice `[inicio..fim]` de `GameManager.gd` e `GameHUD.gd`
