# Task Brief — Pacote de Ajustes "Polish v1.3" (Magnata do Pampa)

> Cole este arquivo inteiro no início de um **chat novo** do Antigravity IDE (executor: Gemini). Regras permanentes: `c:\Projetos\MagnataDoPampa\GEMINI.md` e `.antigravity/rules.md` (GDScript 2.0 tipado, zero `INTEGER_DIVISION`, sem placeholders, Moeda **Pila / `P$`**, sigilo `[BOT]`, Desktop vs Android via `PlatformConfig.is_mobile_ui_active()`, só 1 instância Godot/Blender por vez, editor gráfico fechado em validações).

## Ticket: POLISH-13 — Ajustes de UX/HUD, Lobby, Dados 3D, Eventos e Bugs
- **Agentes (skills):** `/ui` (principal), `/3d` (T4), `/core` (T10, T11), `/qa` (T13). Executar na ordem das fases abaixo.
- **Nível / Modelo sugerido:** Nível 1 (alto raciocínio) — arquivos gigantes; trabalhe em **fases com commit/validação por fase**.
- **Branch:** `feat/polish-v1-3` (criar a partir de `main`).
- **Versão base:** `v1.2.0` (build 24). Ao final, subir para `v1.3.0` conforme `docs/HANDOFF.md`/`data/version.json`.

## Objetivo
Reduzir poluição visual do HUD, enriquecer a informação estratégica, corrigir os dados 3D, mover a configuração de jogadores/formato para a etapa 3 do lobby, explicar melhor as mecânicas dos modos, repaginar Escrituras, dar mais impacto aos avisos suspensos (e corrigir duplicação em times) e revisar os eventos de **20 de Setembro** e **Leilão Periódico**. Além disso, caçar bugs.

## Mapa do código (já investigado — linhas aproximadas, confirme com grep)
| Área | Arquivo | Pontos de entrada |
|---|---|---|
| Lobby (wizard 3 etapas: 1 Modo · 2 Config & Sala · 3 Mesa & Estanceiros) | `ui/SetupScreen.gd` (≈3000 linhas) | `_build_ui` L336; stepper L557-575; barra **Jogadores/Times** L997-1060 (`_btn_team_ffa/2v2/3v3/2v2v2`, `_set_player_count` L1446); `MAX_PLAYERS=6`, `TEAM_PRESETS` L59; slots `_build_slot_card` L1237; regras `_build_rules_details_section` L1620-1900, `_set_rules_mode` L1934, `_refresh_rules_mode_buttons` L1937; `_set_wizard_step` L2464; botão alternar turno `_btn_turn_toggle` |
| Lobby Android | `ui/android/AndroidSetupScreen.gd` (≈960) | espelha o Desktop; `ui/desktop/DesktopSetupScreen.gd` é fino |
| HUD base | `ui/GameHUD.gd` (**≈10.900 linhas**) | `_round_label`/`_round_badge` L2638 e L10659-10679 (texto minúsculo `ROD. n`); `show_event_toast` L10638; `_layout_event_toast` L1320; `_build_deed_modal` L3260; `_build_portfolio_modal` L9684; `_build_settings_modal` L8878 (seção "Leilão Periódico de Terrenos" L9147-9170, resumo L9630); `_build_help_modal` L6847; `refresh_hud` |
| HUD Android | `ui/android/AndroidGameHUD.gd` | `_build_hero_zone` L248, `_build_tabs_zone` L443, `_build_action_dock_zone` L530, `refresh_hud` L754 |
| Toast/float | `ui/shared/FloatingTextSpawner.gd` (`spawn_toast`, `bind_core_manager`, `sync_players_balances`) | |
| Core | `core/GameManager.gd` (≈7300) | `_broadcast_toast_event` L2871 (HUD local + rede `"TOAST"`); handler remoto `"TOAST"` L6868; prefs `auction_interval_rounds` L213/686/704/3400; `_pending_periodic_auction` L190/5445; `_trigger_20_setembro_event` L4652 (chamado em `FREE_PARKING` L4645); `_pick_periodic_auction_tile` L5957; `start_periodic_land_auction` L6043; `roll_dice` L4277; `_build_deed_inspection_info` L2202; `get_current_season_id`; resumo de modo L1401/L1603 |
| 3D | `entities/Board3D.gd` (≈3100) | `_build_center_dice` L3160, `_create_single_die_3d` L3173 (usa `res://assets/models/dado_pampa.glb`, fallback procedural BoxMesh+pips), `_get_die_face_quaternion` L3229, `play_dice_roll` L3248, `_is_point_over_center_dice_screen` L2057 |
| Assets | `assets/models/dado_pampa.glb`, gerador `tools/blender/generate_3d_assets.py` | |

## Whitelist de Arquivos (editar APENAS estes)
- `ui/SetupScreen.gd`, `ui/android/AndroidSetupScreen.gd`, `ui/desktop/DesktopSetupScreen.gd`
- `ui/GameHUD.gd`, `ui/android/AndroidGameHUD.gd`, `ui/desktop/DesktopGameHUD.gd`
- `ui/shared/FloatingTextSpawner.gd`, `ui/shared/UIStyleTokens.gd`, `ui/shared/MobileIconFactory.gd` (novo ícone "?"/info, se necessário), `ui/shared/ConstructionCartHelper.gd` (só se afetado)
- `core/GameManager.gd`, `core/BotAI.gd` (apenas se o leilão/evento exigir), `core/NetworkManager.gd` (somente se o payload de lobby mudar)
- `entities/Board3D.gd`, `entities/BoardView.gd`; `assets/models/dado_pampa.glb` + `tools/blender/generate_3d_assets.py` (T4)
- `data/chance_cards.json` / `data/board_data.json` **somente** se a revisão dos eventos exigir (valores base oficiais não mudam)
- Testes: `tests/*.gd` (adicionar/ajustar), `README.md`, `docs/HANDOFF.md`, `docs/BACKLOG.json`

## Contrato & Restrições
- **Sinais/payloads:** manter `hud_state_synced`, `turn_state_changed`, `start_match_requested(player_configs)`, `rules_mode_changed`, lobby_data (`player_count`, `rules_mode`, slots) compatíveis com host/cliente. Novos campos de snapshot (T6/T7) devem ser **aditivos** e tolerados por clientes antigos (`.get(key, default)`); incluir no snapshot de rede.
- Core nunca acessa nós de UI privados. HUD nunca expõe perfil interno de bot (`[BOT]` apenas).
- Todo texto novo em PT-BR; valores em `P$`. Android: alvos ≥ 48px (dock ≥ 72px), sem atalhos de teclado nos rótulos. Desktop: 1920×1080 com atalhos.
- Spec visual: seguir `docs/ui_specs/setup_lobby/magnata_do_pampa_design_system.md` e `UIStyleTokens`.
- Validar **Desktop e Android simulado** (`MAGNATA_FORCE_MOBILE=1`) em cada fase.

---

## Tarefas

### FASE A — Lobby e Configurações (`/ui`)

**T1 — Remover "Leilão Periódico" de Ajustes**
- Em `GameHUD._build_settings_modal` remover o bloco L9147-9170 (`auction_interval_rounds`, botões `a_btn`) e o trecho de resumo em ≈L9630 (`auc_interval`). Ajustes deve conter apenas preferências pessoais (cartas, conforto, áudio, gráficos).
- O intervalo do leilão é **regra da partida**, não preferência: mover para as regras de partida (Etapa 2 do lobby, dentro de `_build_rules_details_section`) como opção por modo (ver T11), salvo em `_house_rules` e sincronizado em `lobby_data`. Em `GameManager` passar a ler o intervalo do rule set da partida (ex.: `_house_rules["auction_interval_rounds"]`) em vez de `_preferences`. Manter leitura retrocompatível de `user://` (`cfg gameplay/auction_interval_rounds`) só como valor inicial padrão; remover do `_preferences` salvo/UI.
- Aceite: busca por "Leilão periódico" no modal de Ajustes = 0 resultados; a partida respeita o valor escolhido no lobby (inclusive em rede: cliente recebe do host).

**T2 — Explicar mecânicas de Estância Dinâmica e Tropeiro Express**
- Em `SetupScreen._build_rules_details_section` (e espelho Android) cada opção/mecânica (Estações do Pampa, Missões Secretas +P$ 600, draft inicial, condições de vitória, Leilão ao Recusar, Fim de Safra, Leilão Periódico, etc.) ganha **ícone `ⓘ`/`?`** (botão ≥ 40px) que abre **popup** (reutilizar padrão de modal do projeto, `Fechar [ESC]` no desktop / `Voltar` no Android) com: *o que é*, *como funciona (passo a passo)*, *efeito nos números* (valores reais lidos de dados/constantes, nunca hardcode divergente) e *dica estratégica*. Complementar com `tooltip_text` descritivo no Desktop.
- Os cards dos modos na Etapa 1 (`_btn_rules_dynamic/express/classic`) ganham resumo de 2 linhas + ícone ⓘ para o popup completo do modo (duração típica, diferenças em relação ao Clássico).
- Centralizar textos em uma tabela única (ex.: `const RULE_HELP: Dictionary` em `ui/shared/` novo arquivo **ou** em `SetupScreen.gd`) reutilizada por Desktop/Android e pelo Guia Rápido (`_build_help_modal`) — evita divergência.
- Aceite: todas as opções visíveis de cada modo têm ⓘ funcional; popup abre/fecha por clique e teclado (desktop).

**T3 — Jogadores & Formato na Etapa 3 "Mesa & Estanceiros"**
- Mover a barra de quantidade de jogadores + formato (FFA / 2×2 / 3×3 / 2×2×2, preset temático) de L997-1060 (Etapa 2) para o topo da **Etapa 3**; Etapa 2 fica só com regras/sala/rede.
- Mostrar **sempre as 6 tags/slots** (`MAX_PLAYERS=6`), cada uma com toggle **Ativo/Inativo** (quem joga ou não) — substitui o conceito de "contagem" por seleção direta: ativar/desativar slot recalcula `_player_count` (mín. 2) respeitando o formato (2×2 exige 4, 3×3 exige 6, 2×2×2 exige 6; formato inválido → ajustar automaticamente ou destacar com mensagem clara em vez de silenciosamente falhar). Slot inativo fica esmaecido, mas visível, e não entra em `player_configs`.
- Ajuste rápido e preciso: stepper `−/+` + chips 2..6, atalhos de formato, indicador de equipe por cor (badges existentes `_slot_team_badges`), reatribuição de equipe com 1 toque. Preservar tipo de slot (Humano/Bot/Aberto em rede), nome, peão e cor existentes.
- Cuidar do fluxo online: host controla; clientes só leem (usar `_connected_peers` L2865 e `lobby_data` L2965-3000; manter `player_count`).
- Aceite: com 6 tags visíveis consigo ativar qualquer subconjunto (≥2) e iniciar; formatos de equipe validam; `start_match_requested` entrega apenas ativos; teste de regressão para 2, 4 e 6 jogadores em FFA e times.

### FASE B — HUD e informação (`/ui`)

**T5 — Reduzir poluição visual (informação duplicada)**
- Fazer inventário (tabela no PR/HANDOFF) de cada dado exibido em mais de um lugar do HUD (saldo, rodada, estação, jogador da vez, estoque de casas/hotéis, patrimônio, log + toast + float dizendo a mesma coisa). Definir **fonte única por informação** (ex.: saldo no cartão do jogador; rodada/estação/estoque no novo painel T7; eventos só por toast **ou** log, não ambos com mesmo texto).
- Remover/condensar redundâncias; manter logs completos no painel de Log. Desktop e Android.
- Aceite: nenhuma informação idêntica visível 2× simultaneamente na tela principal (conferir por screenshots/descrição).

**T6 — Informações estratégicas ampliadas**
- Exibir em painel compacto (expansível): **Patrimônio total** do jogador *ou da equipe* (em modo times, soma equipe + cada membro; reaproveitar cálculo de `NetWorthGraph`/`get_net_worth*` de `GameManager` — não duplicar fórmula), **terrenos livres na mesa** (contagem de `PROPERTY`/`COMPANY` sem dono), **objetivos de vitória ativos** (condições opcionais do modo, Missão Secreta pendente do jogador local — sem vazar missão de rivais, meta de patrimônio/rodadas restantes, bancarrota, desafio do tropeiro se puzzle), propriedades hipotecadas, ranking resumido.
- Adicionar ao snapshot `hud_state_synced` chaves aditivas (ex.: `free_lots`, `team_net_worth`, `active_objectives: Array[Dictionary]`); sincronizar na rede. Cobrir com `tests/test_net_worth_stats.gd`.
- Aceite: valores batem com cálculo do core em Desktop/Android, FFA e times; objetivos mudam ao alternar regras.

**T7 — Painel Rodada · Estação · Casas · Hotéis maior**
- Hoje: `_round_label` com `font_size _fs(10)` e badge pequeno. Criar painel de status de mesa legível (fonte ≥ 16–18 desktop, ≥ 14 sp Android com contraste alto): **Rodada n/N**, **Estação** (ícone + nome + efeito curto), **Casas disponíveis x/32**, **Hotéis disponíveis y/12** (lidos do banco do core; alerta de cor quando ≤ 5 casas / ≤ 2 hotéis, pois a escassez é decisão tática), próximo evento (ex.: "Leilão em 2 rodadas").
- Aceite: legível a 1920×1080 e 540×960 sem sobrepor tabuleiro/dock.

**T8 — Repaginar a tela de Escrituras**
- Redesenhar `_build_deed_modal` (L3260) e `_build_portfolio_modal` (L9684): grade por grupo de cor com progresso do monopólio (`2/3`), badges de estado (hipotecada, monopólio, obras 🏠/🏨), aluguel atual vs. com monopólio vs. por nível, custo de casa, valor de hipoteca/desipoteca (+10%), dono/equipe, ações (construir/vender/hipotecar/leiloar) com hierarquia clara e confirmação. Ordenar por grupo; filtro (Minhas / Livres / Hipotecadas / Equipe). Tipografia `UIStyleTokens`, `StyleBoxFlat`, sem pixel art.
- Usar `GameManager._build_deed_inspection_info` como fonte única de dados; não recalcular regras na UI. Respeitar regras de nivelamento (±1) e estoque.
- Aceite: todas as ações anteriores continuam acessíveis; `tests/test_deed_simulation.gd` passa; Android com cards táteis.

**T9 — Avisos suspensos (toasts) com mais impacto + dedupe em times**
- Impacto: nova hierarquia por tom (`positive/negative/chance/turn`): ícone grande, título ≥ 20px, barra de cor lateral, animação de entrada (escala+slide, ease-back), sombra, duração proporcional ao tamanho, som opcional, fila (máx. 1 grande + 2 compactos), eventos críticos (Leilão, 20 de Setembro, Falência, Estação, Missão) com variante "hero" centralizada. Respeitar a preferência `show_event_toasts`.
- **Duplicação (modo times):** investigar a causa raiz. Suspeitas: (a) `GameManager._broadcast_toast_event` mostra local **e** transmite `"TOAST"` ao host/clientes enquanto `FloatingTextSpawner.bind_core_manager` também dispara `spawn_toast`/floats a partir dos mesmos sinais; (b) `show_event_toast` (L10638) chama `_floating_spawner.spawn_toast` além do toast do HUD; (c) em times, eventos por jogador são emitidos por **cada membro/representante** (`_get_rival_representatives`, loops de aliados) ou o saldo compartilhado gera um float por membro (`sync_players_balances`); (d) host recebe de volta o próprio broadcast (`_applying_remote_state`). Corrigir com **ID de evento + janela de dedupe** (`title+detail+tone` hash em ~1,5 s) no `show_event_toast`, e emissão única por evento no core; floats de saldo compartilhado agregados por equipe.
- Aceite: teste novo `tests/test_toast_dedupe.gd` — em FFA, 2×2 e 3×3, um evento gera exatamente 1 toast; host e cliente exibem 1 vez.

### FASE C — 3D (`/3d`)

**T4 — Dados 3D "horríveis/bugados"**
- Diagnóstico obrigatório antes de codar (anotar no HANDOFF): (1) `dado_pampa.glb` (91 KB) — checar escala, pivô/origem, orientação dos eixos e **qual face aponta para cima por valor** (o mapeamento de `_get_die_face_quaternion` assume +Y=1, +Z=2, +X=3, −X=4, −Z=5, −Y=6; o GLB pode divergir), materiais/normais invertidas, número de nós (instancia 2 cópias; ver se o `.import` gera mesh com escala ≠ 1). (2) `play_dice_roll`: dois `Tween` independentes (posição e rotação) com duração de rotação (0,85 s) diferente da de posição (0,85 s mas encadeada) → dado pode terminar em face errada ou "deslizar" sem rolar; início sem rolamento no chão; alvos aleatórios podem **sobrepor** os dois dados e fazer interseção; dados caem fora da área do centro; o resultado visual deve **sempre** coincidir com `d1/d2` do core. (3) `_center_root`/`rest_positions` — dados interpenetrando o baralho (`_deck_root` em (1.52, 0.08, 0.90)) ou o logo central; (4) resolução do clique `_is_point_over_center_dice_screen`.
- Solução recomendada: fixar a topologia do dado (reexportar `.glb` via `tools/blender/generate_3d_assets.py` com origem no centro, 0,66 de aresta, pips em relevo, bevel, material marfim + pips escuros/vermelho na face 1, UV simples) **ou** usar o fallback procedural corrigido; criar tabela de orientação validada por teste (face N → vetor +Y mundial); animação em um único Tween paralelo com `tween_method` interpolando posição (arcos com 2–3 quiques decrescentes) + rotação por slerp com giros inteiros extras, final exato em `final_quat`; separação mínima entre dados (≥ 0,8) e limites da arena; sombra/contato suave; sem jitter no repouso. Performance: Compatibility renderer, poucas malhas.
- Aceite: 100 rolagens simuladas (teste headless: aplicar `final_quat`, medir face superior) → 100% coincidem com os valores do core; dados nunca se sobrepõem entre si nem com baralho; visual limpo em câmera isométrica e 2D de conferência; rodar Blender **sozinho** (sem Godot aberto) se reexportar.

### FASE D — Regras e Eventos (`/core`)

**T10 — Revisar o evento "20 de Setembro"** (`_trigger_20_setembro_event`, casa `FREE_PARKING`)
Achados:
- O comentário diz "Modo Clássico (Opção A)", mas o evento dispara em **todos** os modos; `board_data.json` precisa confirmar o `type` da casa. Decidir e documentar: evento ativo em todos os modos **ou** só nos escolhidos; mostrar no popup de regras (T2).
- Sempre convoca leilão se existe lote livre → alta chance de **colidir com Leilão Periódico** na mesma volta (dois leilões consecutivos) e de abuso (cair no Galpão = leilão grátis de lote aleatório sem custo ao jogador). Proposta: um único leilão por rodada (flag `_auction_round_flag`), cooldown entre eventos; se o periódico já está pendente/executou na rodada, 20 de Setembro cai para o rateio.
- Rateio: `+20` por adversário solvente, mas não valida **alvo de equipe** (aliados pagam a si mesmos?) — `_get_rival_representatives` deve excluir aliados; garantir soma zero, nunca deixar rival negativo/bankrupt; em times, creditar caixa **compartilhado** corretamente (`_adjust_player_money`).
- `bank_gift = 50` gera dinheiro do nada (quebra "soma zero" do rateio e inflaciona); revisar: reduzir/condicionar (ex.: só se não houver outro efeito) e registrar em estatísticas/logs.
- Efeito e texto devem ser claros: título único em toast "hero" (T9), log narrativo "Pilas", SFX `festival`, pulso no tile; sincronização de rede (`TILE_PULSE`/`TOAST`) sem duplicar; bots (`BotAI`) devem participar do leilão normalmente.
- Aceite: teste `tests/test_20_setembro.gd` cobrindo: com lote livre → leilão 1×; sem lote → rateio; sem rivais solventes → fallback; times (aliado não paga aliado); sem dupla coleta no mesmo turno.

**T11 — Revisar Leilão a cada 3 rodadas** (`GameManager` L3400 e L5445, `start_periodic_land_auction` L6043, `_pick_periodic_auction_tile` L5957)
Achados/ações:
- Gatilho: `current_round >= N and round % N == 0` com `_pending_periodic_auction`; disparado no **início da rodada**, mas resolvido em `_start_turn…` (L5445) — pode iniciar leilão durante estado inconsistente (jogador em `MOVING`/`MANAGEMENT`, dívida pendente, trade pendente, puzzle, espectador); validar `_is_animating`, `_pending_trade_offer`, `current_state`, rede. Flag é limpa em L900/L1574 (reset) — conferir que não fica "presa" e que **não dispara 2× na mesma rodada** (reconexão/`_applying_remote_state`).
- Seleção do lote: `randi_range` puro, **não determinístico/justo** em rede (host decide; ok) e em puzzle (`deterministic_dice_queue`) — usar RNG semeado ou excluir o modo puzzle; preferir lotes de grupos que ainda não têm dono, evitar sempre o mesmo.
- Eligibilidade: exige ≥2 solventes e rivais (`has_rivals`); em times, equipe vencedora deve pagar do caixa compartilhado — conferir `are_allied_players`.
- Configuração: intervalo vira **regra de partida** (T1) com opções `Desligado / 3 / 4 / 5` e padrão por modo (Estância Dinâmica: 3; Tropeiro Express: 3; Clássico: Desligado — regras puras), explicado no popup ⓘ (T2). Corrigir comentário "a cada 3 ou 4 rodadas".
- Mostrar no painel T7 "Próximo leilão: rodada X" e anúncio hero ao iniciar.
- Aceite: `tests/test_auction_system.gd` estendido: intervalo 0/3/5; sem duplicação com 20 de Setembro; sem lote livre → não agenda; rede cliente nunca inicia leilão local.

### FASE E — Caça a bugs (`/qa`, transversal)
Procurar e corrigir (listar cada achado em `docs/HANDOFF.md`):
1. Rodar `preflight_check.ps1`, todos os `tests/*.gd` e `validate_and_commit.ps1 -TestMobile -SkipCommit`; tratar todo `WARNING`/`ERROR` (INTEGER_DIVISION, variáveis sem tipo, `pass`/funções vazias, sintaxe Godot 3).
2. `grep` por `R$` (deve ser `P$`/Pilas), por perfis de bot vazando em HUD/log/snapshot, por referências a `PlatformConfig` fora do adaptador permitido.
3. Estado preso em `TurnState` ao falir/leilão/troca/20 de Setembro; timers de leilão (`AUCTION_CLOCK_SECONDS`) sem cancelamento; `_auction_bot_token` consistente; tweens órfãos em `Board3D` (`_register_tween`/`_anim_token`) ao pausar/reiniciar partida.
4. Divergência Desktop × Android (campos do snapshot só tratados em um HUD), rótulos de atalho no Android, alvos < 48px.
5. Rede: host/cliente com estado divergente após `TOAST`/`TILE_PULSE`, spectator pós-falência recebendo eventos duplicados.
6. Vazamentos de nós: modais recriados a cada refresh em `GameHUD` (conferir `queue_free` antes de recriar), `Label` órfãos.
7. Constantes mágicas de regras duplicadas na UI (casas 32/hotéis 12, +10%, 0,5) → ler do core.

## Fases e ordem de execução sugerida
1. **A** (T1, T3, T2) → validar/commit local.
2. **D** (T11, T10) em paralelo lógico com T1 (dependência: T1 depende do formato do rule set de T11).
3. **B** (T5 → T7 → T6 → T8 → T9).
4. **C** (T4) — rodar Blender e Godot **separados**.
5. **E** — bugs + regressão geral + documentação.

## Documentação (obrigatório antes do commit)
- Atualizar `README.md` (controles, regras, UI) **e** `_build_help_modal` em `ui/GameHUD.gd` (Guia Rápido): novo local de jogadores/formato, ⓘ de regras, painel de status, leilão como regra de partida, 20 de Setembro revisado.
- Atualizar `docs/HANDOFF.md`, `docs/BACKLOG.json`, `docs/GDD.md` (se regras mudarem) e `data/version.json` (v1.3.0).

## Validação e Critério de Pronto
- Comando por fase: `powershell -ExecutionPolicy Bypass -File .\.antigravity\automation\validate_and_commit.ps1 -TestMobile -SkipCommit` (editor Godot fechado; uma instância pesada por vez).
- Testes existentes que **devem continuar passando:** `test_auction_system`, `test_deed_simulation`, `test_fim_de_safra`, `test_net_worth_stats`, `test_passe_porteira`, `test_puzzle_mode`, `test_spectator_network`, `test_tactical_pings`, `test_trade_parity`.
- Novos testes: `test_toast_dedupe`, `test_20_setembro`, `test_dice_faces` (T4), extensão de `test_auction_system` (T11), `test_setup_roster` (T3: slots ativos/formatos).
- **Pronto quando:** (1) todas as tarefas T1–T11 cumpridas com os aceites acima; (2) 0 erros estáticos e 0 `INTEGER_DIVISION` em Desktop e Android simulado; (3) todos os testes passam; (4) README + Guia Rápido atualizados; (5) commit na branch com mensagem por fase; (6) release só com pedido explícito (`tools/release/build_release.ps1 -SkipGitHubRelease` para teste local).
- Relatório final: tabela tarefa → arquivos alterados → teste → status, e lista de bugs adicionais encontrados/corrigidos/pendentes.
