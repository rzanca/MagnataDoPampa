# Game Design Document (GDD) — Magnata do Pampa

## 1. Visão do Produto
- **Título:** Magnata do Pampa
- **Gênero:** Jogo de tabuleiro digital estratégico (Modo Clássico).
- **Ambientação e Estética:** Temática regional gaúcha com visual moderno e limpo (sem pixel art/retrô), usando `StyleBoxFlat`, tipografia clara, visão híbrida 3D isométrica e câmera 2D de conferência.
- **Plataformas Alvo:** Desktop e Android, com interfaces dedicadas (`ui/desktop/` e `ui/android/`), componentes comuns em `ui/shared/` e regras/estado isolados em `core/` e `data/`.

## 2. Loop Principal e Regras do Modo Clássico
- **Jogadores:** 2 a 6 participantes (humanos locais, bots com identidade oculta exibida como `[BOT]` e suporte multiplayer/P2P/online).
- **Economia Base:**
  - Saldo inicial: `P$ 2.558` (ou `1.800` / `2.558` / `3.500` via Regras da Casa).
  - Terrenos: a partir de `P$ 60`.
  - Limites do banco: `32` casas e `12` hotéis.
  - Monopólio: aluguel dobrado quando o dono possui todo o grupo de cor sem construções.
  - Companhias: `dice_sum * multiplier`.
  - Hipoteca / Deshipoteca: desipoteca com acréscimo de `+10%`.
  - Construção e Venda: equilíbrio por grupo de cor; venda de construções retorna metade do custo (`floori(float(house_cost) * 0.5)`).
  - Falência: liquidação prévia de ativos/construções quando possível; na falência real contra jogador, o credor recebe somente o caixa real disponível (zero dinheiro fabricado do nada), construções voltam ao banco e escrituras (com estado de hipoteca) vão ao credor; em dívida pública, propriedades livres voltam ao banco.

## 3. Critérios de Avaliação Crítica de Novas Ideias
- **Clareza de leitura:** A novidade facilita ou atrapalha entender quem é o dono, quanto custa o aluguel ou de quem é a vez?
- **Ergonomia por plataforma:** Funciona bem no mouse/teclado do Desktop e no toque do Android sem esconder o tabuleiro?
- **Impacto na economia e no ritmo:** Evita travas de turno, loops infinitos de troca/leilão ou inflação/quebra do saldo inicial de `P$ 2.558`?

## 4. Fluxos Refinados (Modo Clássico)
- **Gestão Centralizada na Carta do Lote:** O painel lateral exibe apenas `Estanceiros` e `Diário`, eliminando a aba separada de escrituras. Todas as ações individuais (`+Casa`, `-Casa`, `Hipotecar/Desipotecar`, `Ofertar em Troca`, `Propor Troca por Este Lote` e `Carrinho de Obras`) ficam reunidas na **Carta do Lote**, com acesso rápido pela carteira (`Minhas Escrituras` / `Quitar Dívida`) ou tocando qualquer casa no tabuleiro 3D/2D.
- **Evento Feriadão de 20 de Setembro (Casa 20 — Ativo em todos os modos, v1.3):**
  - Ao parar na casa `20` (`FREE_PARKING`), executa no máximo `1×` por turno do jogador:
    1. Havendo terrenos/companhias livres no Banco, `>= 2` jogadores/equipes solventes para o lance mínimo e ainda não tendo ocorrido/sido agendado leilão periódico na rodada (`_auction_round_flag`): convoca imediatamente um **Leilão Farroupilha** de um lote livre.
    2. Caso contrário (sem lote livre, sem quórum ou se já houve leilão na rodada): realiza o **Rateio de Chimarrão no Galpão** (`P$ 20` simbólicos de cada adversário solvente — soma zero, `1×` por equipe rival no modo times, creditado via `_adjust_player_money`) ou bônus único reduzido de `P$ 25` quando não houver adversários solventes.
- **Leilão Periódico como Regra da Partida (v1.3):** Configurado no Lobby (Etapa 2, sincronizado em `_house_rules["auction_interval_rounds"]`): `Desligado (0)` / `3` / `4` / `5` rodadas (padrão `3` em Estância Dinâmica e Tropeiro Express; `Desligado` no Clássico Tradicional), priorizando lotes de grupos de cor ainda sem dono e exibindo previsão no Painel de Status.
- **Liquidação Inteligente, Hipotecas e Falência Automática:** A Carteira (`Minhas Escrituras` / `Quitar Dívida`) oferece filtro rápido (`Todas | Hipotecáveis | Hipotecadas`) e ações de 1 clique (`Hipotecar`, `Desipotecar +10%`, `-Casa 50%`); se a soma máxima liquidável for insuficiente para cobrir a dívida (`saldo + patrimonio_liquidavel < 0`), a falência automática é decretada sem travar em cliques inúteis.
- **Leilão de Escritura Própria:** Pela Carta do Lote, o dono pode colocar escritura livre de construções e sem hipoteca em leilão entre adversários (máximo 1 por turno), recebendo o valor arrematado.
- **Desistência / Passar Vaga para `[BOT]`:** Humano local (com `>= 2` participantes ativos) ou cliente online pode passar sua vaga para `[BOT]` sem encerrar a mesa dos demais.
- **Áudio Procedural & Controles:** `SoundManager` procedural via `AudioStreamWAV` com opções de Mudo, Volume e Sons de Passos/UI persistidas em `preferences.cfg`.
## 5. Evolução de Identidade Própria (PILA, Estações, Áudio, Câmera/UX & 3D)
- **Moeda Oficial:** **PILA** (`P$ 2.558` em cards/tabuleiro/HUD e `"2.558 Pilas"` em textos e logs narrativos).
- **Modos de Partida e Estações do Pampa:**
  - **Estância Dinâmica (padrão anti-tédio):** inicia com draft de `2` escrituras aleatórias por estanceiro, **Estações do Pampa** rotacionando a cada `3` rodadas (*Primavera*, *Verão*, *Outono*, *Inverno* com modificadores econômicos reais) e condições ágeis de encerramento (`30` rodadas por maior patrimônio líquido, `3` monopólios ou `12.000 Pilas` líquidos).
  - **Clássico Tradicional:** mantém todas as regras tradicionais puras (`0` cartas iniciais, sem limite de rodadas).
- **Baralho Sazonal (*Sorte ou Azar, Tchê!*):** `24` cartas incluindo eventos e problemas climáticos sazonais (geada negra, estiagem, enchente de arroio, gafanhotos, safra recorde, vindima, leilão de terneiros e festival de inverno).
- **Áudio Temático Gaúcho (`SoundManager`):** síntese procedural multi-harmônica inspirada em acordeon/fandango, violão pampeano dedilhado, trote de casco, dados na madeira, tilintar de Pilas e martelo de remate.
- **Exploração & UX Livre:** câmera com pan/arraste e zoom suave (`scroll` / pinça / atalhos), foco dinâmico bem próximo ao peão durante a caminhada, e todos os popups/modais do HUD arrastáveis pela barra de título.
- **Identidade 3D & Artes de Marca:** centro do tabuleiro com brasão oficial, `40` artes de lotes renovadas sob o novo branding, fundo exclusivo para as cartas de Sorte ou Azar e modelos `.glb` gerados via Blender headless (6 peões, construções campeiras, dados chanfrados e enfeites temáticos nos lotes).

## 6. Ambientação 3D Externa, Modo de Times & Profundidade Sazonal (v0.10.0)
- **Ambientação Externa na Vista 3D:** cenário campeiro de salão/galpão ao redor do tabuleiro na Vista 3D Isométrica (mesa rústica ampliada com pranchas, lampiões/braseiros quentes, conjunto de chimarrão, baú de escrituras e horizonte das coxilhas do Pampa), ocultado automaticamente na Vista 2D de conferência para manter leitura tática limpa.
- **Efeitos Visuais Sazonais no Tabuleiro 3D:** variação sutil de luz direcional, ambiente/céu e tonalidade do feltro conforme a estação ativa (*Primavera*, *Verão*, *Outono*, *Inverno*).
- **Modo de Times (`FFA`, `2x2` e `3x3`):** opção de partida todos contra todos (`FFA`), `2x2` (4 estanceiros) e `3x3` (6 estanceiros) com facções temáticas gaúchas (**Maragatos** vs **Chimangos**, **Estância Verde vs Ouro**, **Fronteira vs Serra**). Cada jogador move seu próprio peão, enquanto **caixa e escrituras/monopólios são compartilhados pela equipe** (aluguel zero entre aliados e falência/vitória por equipe).
- **Contratos de Parceria / Arrendamento Temporário:** em negociações entre adversários, opção de incluir pacto de isenção mútua de aluguel por `3` rodadas.
- **Missões Secretas & Conquistas:** objetivos secretos individuais na *Estância Dinâmica* (bônus único de `+600 Pilas`) e sistema persistente de **6 Troféus de Carreira** salvos em `user://achievements.cfg`.
- **Trilha Ambiente Dinâmica por Estação:** leito sonoro contínuo opcional gerado por `SoundManager` conforme a estação ativa, com controle liga/desliga e volume dedicados em *Ajustes*.

## 7. Experiência Vertical Mobile (Android) & Sinalização Render Cloud (v0.11.0)
- **Layout Vertical Exclusivo (Portrait):** orientação retrato nativa no Android (`window/handheld/orientation="portrait"` + `DisplayServer.SCREEN_PORTRAIT`), sem alterar o Desktop (`1920x1080`). Tabuleiro 3D/2D enquadrado no bloco superior (`~54%` da altura) com gestos táteis (pan + pinça de zoom) e painel/dock ergonômico na zona inferior do polegar.
- **Botões com Ícones Exclusivos (`MobileIconFactory`):** barra rápida superior e dock de turno no Android usam ícones temáticos anti-aliased no lugar de textos extensos, mantendo os atalhos textuais completos exclusivamente no Windows.
- **Tutorial de Primeiro Uso:** guia interativo em 4 passos na primeira partida mobile, com opções imediatas de **Pular agora** ou **Não mostrar novamente** (e atalho de reexibição em *Ajustes*), persistido em `user://preferences.cfg`.
- **Multiplayer Web via Render Cloud:** URL padrão configurada para `wss://magnata-do-pampa-signaling.onrender.com`, timeout estendido (`45s`) + *pre-warm* automático em `/health` contra *cold start*, e permissões `INTERNET` + `ACCESS_NETWORK_STATE` habilitadas no export Android.

## 8. Revolução v1.0 — Modo 2x2x2, Tropeiro Express, Resiliência Online, Áudio Lyria 3.5 & Overhaul Visual/UX
- **Novo Formato de Equipes `2x2x2` (3 Equipes × 2 Estanceiros = 6):**
  - Facções com paleta de alto contraste separada do dourado de monopólio (**Maragatos × Chimangos × Farrapos**, **Fronteira × Serra × Litoral**, **Pampa × Coxilha × Estância**).
  - Intercalação justa de turnos (`T0 → T1 → T2 → T0 → T1 → T2`), pódio `1º / 2º / 3º` na tela de vitória e continuação normal quando a 1ª equipe fale.
  - **Equilíbrio em Times (`2x2`, `3x3`, `2x2x2`):** `1` Missão Secreta compartilhada por equipe (`+600 Pilas` único); cartas globais (`COLLECT_FROM_ALL`, `PAY_ALL` e Rateio Casa 20) cobram/pagam `1×` por equipe rival; **Passar vaga para `[BOT]`** substitui *Desistir* enquanto houver aliado humano ativo.
- **Modo "Tropeiro Express" & "Regras da Casa":**
  - **Tropeiro Express (`express`):** preset ágil de 15–20 min com draft de `3` escrituras (`<= P$ 220`), **Leilão ao Recusar** ativo, teto de `18` rodadas, Estações e Missões Secretas ativas.
  - **Regras da Casa configuráveis pelo Host:** *Leilão ao Recusar Compra*, *Caixa Inicial* (`P$ 1.800 / P$ 2.558 / P$ 3.500`) e *Aluguel no Xadrez* (Ativo / Suspenso enquanto preso).
- **Novas Experiências de Mesa & Retenção:**
  - **Auto-Save Local (`user://autosave.json`):** salva automaticamente a cada turno em partidas locais/solo com botão *"Retomar Partida Salva"* na Etapa 1.
  - **Reações Rápidas Gaúchas Online:** 6 balões rápidos com cooldown (`"Bah, tchê!"`, `"Baita negócio!"`, `"Capaz!"`, `"Aí doeu no bolso!"`, `"Bora pro remate!"`, `"Bom chimarrão!"`).
  - **Destaques do Galpão (Pós-Partida):** estatísticas e prêmios (*Maior Cobrador*, *Rei do Xadrez*, *Martelo de Ouro*, *Mestre Negociador*) + pódio de equipes.
  - **Espiar Tabuleiro:** botão discreto nos modais de Troca, Leilão e Obras para recolher o card e inspecionar o tabuleiro 3D/2D.
- **Rede Resiliente (WSS Relay + ENet LAN):**
  - Remoção de código morto WebRTC, Heartbeat real com timeout de Pong no `server.mjs`, `lock_room` contra late-join, `reconnect_room` com token de reconexão (5 min) após fallback `[BOT]`, medição de Ping RTT (`ms`), trava anti-duplo-clique de RTT e preservação da ordem `↑`/`↓` + swap de peões com `[BOT]` no Lobby.
- **Introdução, Loading Real, Renovação 2D/3D & Lyria 3.5:**
  - Splash escuro + `IntroScreen` pulável e `MatchLoadingOverlay` com build 3D lazy/assíncrono e `SubViewport` pausado no Setup (`UPDATE_DISABLED`).
  - Recriação dos `.glb` corrigindo telhados cisalhados, frentes (`+Z`), bandeira diagonal do RS, pedestal único e `join` de meshes; `512x512` full-bleed harmônico nas `35` artes de lotes e `6` peões com mipmaps e IBL; trilhas sazonais via `lyria-3.5` em `.ogg` gapless + síntese fallback sem engasgo; overhaul visual e de self-update do Launcher Windows e UX Desktop/Android.

## 9. Sistemas Estratégicos, Retenção e Puzzles (v1.1 e v1.2)
- **Leilão Dinâmico (5s Anti-Snipe) & Texto Flutuante (v1.1):** todo leilão abre em `50%` do valor do lote com cronômetro regressivo de `5.0s` (extensão anti-snipe `>= 2.0s` a cada lance), botões rápidos `+P$ 20`, `+P$ 50`, `+P$ 100` e `Pular`, proteção automática contra disputa entre aliados e textos flutuantes (`FloatingTextSpawner`) para eventos de caixa e aluguel.
- **Feira de Negócios com Balança Campeira, Múltiplos Lotes & Parceria de Galpão (v1.1):** seleção simultânea de múltiplos lotes de cada lado, valor em Pilas editável diretamente ou via escada monetária (`-50 / +50 / +100 / +250 / ×`) e botão `⚖ Equilibrar`. A **Balança Campeira** (`TradeAndAuctionHelper` + `TradeService`) avalia escrituras (hipotecadas a `50%`), Passes de Porteira (`P$ 150`) e caixa em três faixas: **Acordo Justo** (`<= 20%`, verde), **Proposta Desigual** (`20.1%–50%`, amarelo) e **Proposta Inaceitável** (`> 50%`, vermelho — bloqueada entre rivais na UI, `GameManager` e `BotAI`). Entre aliados de equipe, ativa-se a **Parceria de Galpão** permitindo repasses unilaterais ou assimétricos.
- **Fim de Safra *(Regra da Casa opcional — v1.2)*:** mecânica anti-arrasto disponível na *Estância Dinâmica* e *Tropeiro Express* (bloqueada no *Clássico Tradicional*). A partir da **rodada 25**: (1) bônus da Casa `0` cai para `P$ 0`; (2) imposto progressivo retido pelo Banco sobre aluguéis recebidos (`10%` rodadas 25–27, `20%` 28–30, `30%` 31–33, `40%` 34–36, `50%` 37+); (3) hipotecas têm prazo de `5` rodadas para quitação antes de **Leilão Bancário** compulsório.
- **Pings Táticos de Galpão *(Exclusivo de Equipes — v1.2)*:** 4 sinais acionáveis pela Carta do Lote (`Bloqueie aqui!`, `Compre!`, `Economize!`, `Foco aqui!`) com marcador 3D/2D pulsante (`4.0s`), toast da equipe (`3.0s`), **sigilo autoritativo em rede** (adversários nunca recebem) e reação tática de `[BOT]`s aliados por `2` rodadas.
- **Passes de Porteira *(Exclusivo Estância Dinâmica / Tropeiro Express — v1.2)*:** firmar uma **Parceria Campeira** concede `+2` fichas a cada parte (bloqueado no *Clássico*). Ao cair em lote rival, o jogador pode gastar `1` Passe para zerar o aluguel ou negociar fichas na Feira de Negócios (`P$ 150` cada na Balança Campeira).
- **Carta do Lote com Simulador 6 Degraus & Pós-Partida Analítico (v1.2):** Carta do Lote em Painel Lateral (`480px` Desktop) ou Bottom Sheet (`520px` Android) com 3 KPIs fixos, **Simulador de Rentabilidade** (`Base` a `Estância`) e **Triplo Sinal de Hipoteca** (`alpha 0.45`, faixa hachurada, CTA `Desipotecar`). Tela de Fim de Partida equipada com **`NetWorthGraph`** (séries por equipe/individual com scrubbing anti-oclusão), **4 Causos da Partida** (*Rei do Pedágio*, *Zebra dos Dados*, *Fôlego do Pampa*, *Sócio do Banco*) e exportação de pôster PNG (`user://share_match.png` em `540x960`).
- **Modo Espectador Pós-Falência & Oráculo do Pampa (v1.2):** jogador falido com aliado vivo em equipe (ou em mesa online ativa) entra em **Modo Espectador** com câmera focada em aliados / Visão Livre / 2D-3D, Carta do Lote em `Somente Leitura • Consulta` mantendo **Pings Táticos** ativos e minigame **Oráculo do Pampa** (palpites por turno que rendem **Pontos de Chimarrão**, `+100 pts` por acerto, 100% isolados de `P$`).
- **Desafios do Tropeiro *(Modo Puzzle Solo Determinístico — v1.2)*:** Hub na Etapa 1 do Lobby com cenários tipados (`core/PuzzleScenarioResource.gd`), **Fila de Dados Determinísticos** visível, teto rígido de turnos, **Checklist Retrátil de Objetivos**, reinício instantâneo e progresso de **1 a 3 estrelas** salvo em `user://puzzle_progress.cfg`.

## 10. Polish v1.3 (`POLISH-13`) — Clareza de Mesa, Escrituras, Lobby Etapa 3 & Dados 3D
- **Lobby Repaginado em 3 Etapas:** Etapa 1 ganha resumos de 2 linhas + botões `ⓘ` por modo; Etapa 2 concentra regras da partida e conexão (com `ⓘ` explicativos via `ui/shared/RulesHelpData.gd` e migração do **Leilão Periódico** de Ajustes para Regras da Casa); Etapa 3 passa a exibir todos os `6` slots com toggle **Ativo/Inativo**, stepper/chips `2..6`, atalhos de formato e troca de equipe com 1 clique/toque.
- **HUD Desduplicado, Painel da Mesa & Painel Estratégico:** remoção de badges minúsculos duplicados do Hero e ticker redundante no Android; novo **Painel de Status** (Rodada, Estação, Casas `x/32`, Hotéis `y/12` com alerta de escassez e Próximo Leilão) e **Painel Estratégico** expansível (Patrimônio consolidado por equipe/membro ou ranking FFA, terrenos livres, hipotecas e Objetivos Ativos sem vazar missões secretas de rivais).
- **Escrituras, Avisos & Dados 3D:** Carta do Lote com badges de estado (`MONOPÓLIO x/y`, `HIPOTECADA`, obras), confirmação inline em ações críticas, Carteira agrupada por grupo de cor com filtro `Livres`, toasts (`FloatingTextSpawner.spawn_rich_toast`) com hierarquia visual/variante Hero + deduplicação `event_id`/`1.5s` e agregação de floats de saldo compartilhado por equipe; `dado_pampa.glb` reconstruído com faces planas nítidas e física em *Tween* único sem interpenetracão.
