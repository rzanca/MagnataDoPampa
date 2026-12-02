# Handoff Rápido de Sessão — Magnata do Pampa

- **Branch atual:** `main`
- **Versão oficial:** `v1.1.0` (build `22`, commit base `e70183e`, publicada em GitHub Releases)
- **Último marco entregue:**
  - **`UI-TRD-01` + `CORE-TRD-01` (Feira de Negócios com Balança Campeira — Desktop & Android):** Modal centralizado (`~920x620` no Desktop, com atalhos `[ESC: Cancelar | Espaço: Confirmar]`) e gaveta inferior *touch-first* (~80% da tela no Android `540x960`, fundo `#1A1412`, cantos superiores `16px`, alvos `>= 48px` e zero menções a teclado) em `ui/GameHUD.gd` + tokens `#2E7D32`, `#F57F17`, `#B71C1C` em `ui/shared/UIStyleTokens.gd`. Integra duas colunas (`"Seu Oferecimento"` vs `"Sua Solicitação"`), **Escada Monetária** (`+P$ 50`, `+P$ 100`, `+P$ 250` + reset `×` via `TradeAndAuctionHelper`), **Balança Campeira** com agulha calibrada e bloqueio acima de `50%` contra rivais (sincronizado ao motor autoritativo de paridade em `GameManager` / `BotAI`), **Parceria de Galpão** para aliados `[ALIADO • <EQUIPE>]` (caixa compartilhado e repasse/troca livre das escrituras diretas) e selo de paridade no modal de confirmação ao destinatário.
  - **`UI-AUC-01` + `CORE-AUC-01` (Leilão Dinâmico 5s):** HUD de leilão em `ui/GameHUD.gd` conectada ao sinal autoritativo `auction_state_synced`, exibindo relógio regressivo de `5.0s` (com destaque visual nos últimos `2.0s`), lance inicial de `50%`, 4 botões diretos (`+P$ 20`, `+P$ 50`, `+P$ 100` e `Pular`) via `TradeAndAuctionHelper`, bloqueio de proteção de equipe (`is_allied_winning`) e layout mobile ancorado na zona do polegar com alvos `>= 48px` sem atalhos de teclado visíveis.
  - **Documentação Viva:** Guia Completo in-game (`_build_help_modal()` em `ui/GameHUD.gd`), `README.md` e este `docs/HANDOFF.md` sincronizados com a Feira de Negócios com Balança Campeira, Escada Monetária, Parceria de Galpão, Leilão Dinâmico e Setup/Lobby.
- **Próximo foco sugerido:** Atualizar as 3 fontes em `docs/notebooklm_bundle/` no NotebookLM e planejar a próxima feature (ex.: repaginação HUD de Partida / Carta do Lote no Stitch ou próximo item de `docs/BACKLOG.json`).

## Checklist de Troca de Chat ou Conta (10s)

1. Gere o Task Brief no NotebookLM / Gemini Web usando `docs/TASK_BRIEF_TEMPLATE.md`.
2. Abra um chat novo no Antigravity com o pool com maior cota disponível (`Claude Sonnet 5.5` ou `Gemini 4 Carbon` para execução; `Hydrogen` / `GPT-OSS 120B` para docs/ajustes leves).
3. Cole o Task Brief + informe o atalho (`/core`, `/ui`, `/3d`, `/net`, `/qa`, `/arquiteto`, `/pm`).
4. Ao concluir o ticket, rode `validate_and_commit.ps1 -TestMobile` e atualize este `docs/HANDOFF.md`.
