# Handoff Rápido de Sessão — Magnata do Pampa

- **Branch atual:** `main`
- **Versão oficial:** `v1.1.1` (build `23`, commit base `876a950`, publicada em GitHub Releases)
- **Último marco entregue:**
  - **Correções Pós-v1.1.0 (UX, Câmera, Popups & Negociação Multi-Lotes):**
    - **Popups e valores no tabuleiro unificados:** removida conexão duplicada de `match_event_logged` no `FloatingTextSpawner`, unificado `show_event_toast` para usar somente o toast moderno e removidos rótulos `P$` duplicados em `_broadcast_tile_pulse`.
    - **Negociação Multi-Lotes & Preço Aprimorado (`CORE` + `BotAI` + `UI`):** suporte completo a múltiplos lotes em ambos os lados (`execute_trade_multi`, `evaluate_bot_multi_trade_offer`, arrays selecionáveis na HUD), entrada numérica direta em `LineEdit` (`KEYBOARD_TYPE_NUMBER`) com lados de dinheiro mutuamente exclusivos, botões `-50 / +50 / +100 / +250 / ×` e **`⚖ Equilibrar`**.
    - **Câmera destravada durante movimento:** zoom, pan e órbita assumem controle manual suave via `_take_manual_camera_control()` em `Board3D.gd` mesmo enquanto o peão salta pelas casas.
    - **Rolagem tátil Android sem toques acidentais:** `UIStyleTokens.configure_touch_scroll` / `configure_all_touch_scrolls` (`scroll_deadzone = 18px`, `MOUSE_FILTER_PASS` em controles roláveis, preservando sliders) e `bind_tap_callback` (disparo somente no release sem arraste `> 18px`) em HUD e Lobby.
  - **`UI-TRD-01` + `CORE-TRD-01` (Feira de Negócios com Balança Campeira — Desktop & Android):** Modal centralizado (`~920x620` no Desktop) e gaveta inferior *touch-first* (~80% da tela no Android `540x960`) em `ui/GameHUD.gd` + `ui/shared/UIStyleTokens.gd` + `TradeAndAuctionHelper` + `GameManager` / `BotAI`.
  - **`UI-AUC-01` + `CORE-AUC-01` (Leilão Dinâmico 5s):** Relógio regressivo de `5.0s`, lance inicial de `50%`, 4 ações diretas (`+P$ 20`, `+P$ 50`, `+P$ 100`, `Pular`) e proteção de equipe.
  - **Documentação Viva:** Guia Completo in-game (`_build_help_modal()` em `ui/GameHUD.gd`), `README.md` e este `docs/HANDOFF.md` atualizados.
- **Próximo foco sugerido:** Atualizar as 3 fontes de `docs/notebooklm_bundle/` no NotebookLM e planejar o próximo incremento em `docs/BACKLOG.json` (ou repaginação HUD de Partida / Carta do Lote no Stitch).

## Checklist de Troca de Chat ou Conta (10s)

1. Gere o Task Brief no NotebookLM / Gemini Web usando `docs/TASK_BRIEF_TEMPLATE.md`.
2. Abra um chat novo no Antigravity com o pool com maior cota disponível (`Claude Sonnet 5.5` ou `Gemini 4 Carbon` para execução; `Hydrogen` / `GPT-OSS 120B` para docs/ajustes leves).
3. Cole o Task Brief + informe o atalho (`/core`, `/ui`, `/3d`, `/net`, `/qa`, `/arquiteto`, `/pm`).
4. Ao concluir o ticket, rode `validate_and_commit.ps1 -TestMobile` e atualize este `docs/HANDOFF.md`.
