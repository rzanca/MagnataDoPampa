# Handoff Rápido de Sessão — Magnata do Pampa

- **Branch atual:** `main`
- **Versão oficial:** `v1.0.0` (build `21`, commit base `8066944`)
- **Último marco entregue:**
  - **`UI-AUC-01` + `CORE-AUC-01` (Leilão Dinâmico 5s):** HUD de leilão em `ui/GameHUD.gd` conectada ao sinal autoritativo `auction_state_synced`, exibindo relógio regressivo de `5.0s` (com destaque visual nos últimos `2.0s`), lance inicial de `50%`, 4 botões diretos (`+P$ 20`, `+P$ 50`, `+P$ 100` e `Pular`) via `TradeAndAuctionHelper`, bloqueio de proteção de equipe (`is_allied_winning`) e layout mobile ancorado na zona do polegar com alvos `>= 48px` sem atalhos de teclado visíveis.
  - **Setup/Lobby & Documentação Viva:** Guia Completo in-game (`_build_help_modal()` em `ui/GameHUD.gd`) e `README.md` sincronizados com o novo Leilão Dinâmico e a repaginação da Tela de Setup/Lobby (`[Espaço]`, `[Enter]`, `[ESC]` no Desktop e layout *touch-first* no Android).
- **Próximo foco sugerido:** Revisar o conjunto de mudanças no `git status`, comitar via `/qa` (`validate_and_commit.ps1 -TestMobile`) ou preparar o próximo incremento de release.

## Checklist de Troca de Chat ou Conta (10s)

1. Gere o Task Brief no NotebookLM / Gemini Web usando `docs/TASK_BRIEF_TEMPLATE.md`.
2. Abra um chat novo no Antigravity com o pool com maior cota disponível (`Claude Sonnet 5.5` ou `Gemini 4 Carbon` para execução; `Hydrogen` / `GPT-OSS 120B` para docs/ajustes leves).
3. Cole o Task Brief + informe o atalho (`/core`, `/ui`, `/3d`, `/net`, `/qa`, `/arquiteto`, `/pm`).
4. Ao concluir o ticket, rode `validate_and_commit.ps1 -TestMobile` e atualize este `docs/HANDOFF.md`.
