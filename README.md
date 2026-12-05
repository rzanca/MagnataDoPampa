<div align="center">

<img src="assets/brand/magnata_emblem.png" alt="Magnata do Pampa" width="120" />

# Magnata do Pampa

**Jogo de tabuleiro estratégico digital com temática regional gaúcha, economia inspirada no Modo Clássico, tabuleiro 3D isométrico com câmera 2D tática de conferência e suporte híbrido para Windows Desktop e Android.**

[![Versão Atual](https://img.shields.io/badge/versão-v1.3.0%20(build%2025)-2d6a4f?style=for-the-badge)](https://github.com/rzanca/MagnataDoPampa/releases/latest)
[![Godot Engine](https://img.shields.io/badge/Godot-4.7.x%20GDScript-478cbf?style=for-the-badge&logo=godotengine&logoColor=white)](https://godotengine.org/)
[![Plataformas](https://img.shields.io/badge/Plataformas-Windows%20Desktop%20%2B%20Android-c9a227?style=for-the-badge)](https://github.com/rzanca/MagnataDoPampa/releases)

<br />

<img src="assets/brand/magnata_banner.jpg" alt="Banner Magnata do Pampa" width="760" />

</div>

---

## Sumário

- [Visão Geral](#-visão-geral)
- [Downloads e Instalação](#-downloads-e-instalação)
- [Modos de Partida e Formatos](#-modos-de-partida-e-formatos)
- [Mecânicas e Regras Econômicas](#-mecânicas-e-regras-econômicas)
- [O Tabuleiro do Pampa (40 Casas)](#-o-tabuleiro-do-pampa-40-casas)
- [Peões Campeiros em 3D](#-peões-campeiros-em-3d)
- [Sistemas Estratégicos e Gestão](#-sistemas-estratégicos-e-gestão)
- [Multiplayer (Local, P2P LAN e Web)](#-multiplayer-local-p2p-lan-e-web)
- [Experiência Dedicada por Plataforma (Windows e Android)](#-experiência-dedicada-por-plataforma-windows-e-android)
- [Áudio Procedural e Trilhas Sazonais](#-áudio-procedural-e-trilhas-sazonais)
- [Controles e Atalhos](#-controles-e-atalhos)
- [Arquitetura e Estrutura do Repositório](#-arquitetura-e-estrutura-do-repositório)
- [Desenvolvimento, Validação e Build](#-desenvolvimento-validação-e-build)

---

## 🎯 Visão Geral

**Magnata do Pampa** une as regras econômicas tradicionais do tabuleiro imobiliário brasileiro a uma ambientação moderna do Rio Grande do Sul. Os jogadores (*Estanceiros*) disputam o domínio territorial do Pampa administrando **Pilas (`P$`)**, negociando escrituras, erguendo casas campeiras e estâncias (hotéis), participando de remates competitivos e adaptando sua estratégia ao clima econômico da mesa.

### Destaques Principais
- **2 a 6 Estanceiros** em partidas solo contra bots inteligentes (`[BOT]`), passe-e-jogue local ou multiplayer online/LAN.
- **Clássico Tradicional, Estância Dinâmica, Tropeiro Express e Desafios do Tropeiro**, com **Regras da Casa** personalizáveis, **Auto-Save Local**, **Puzzles Solo Determinísticos** (dados fixos e estrelas em `user://puzzle_progress.cfg`) e formatos **FFA**, **`2x2`**, **`3x3`** e **`2x2x2`** (3 duplas).
- **Visão 3D Isométrica Interativa + Câmera 2D de Conferência:** orbite, gire, dê zoom ou alterne instantaneamente para vista superior limpa, com ambientação externa de galpão campeiro (mesa rústica, lampiões, conjunto de chimarrão, baú de escrituras e horizonte das coxilhas).
- **Introdução Inicial & Loading Real Assíncrono:** splash nativo + abertura pulável e construção progressiva do tabuleiro 3D ao entrar na partida.
- **Interfaces dedicadas por dispositivo:** layout amplo com mouse/teclado e Launcher auto-atualizável (`960x560`) no **Windows Desktop**, e interface retrato *mobile-first* projetada exclusivamente para o **Android**.

---

## 📦 Downloads e Instalação

As versões compiladas ficam disponíveis em **[GitHub Releases](https://github.com/rzanca/MagnataDoPampa/releases)**:

| Plataforma | Pacote Oficial | Como Usar |
|---|---|---|
| **Windows (x64)** | `MagnataDoPampa-Windows-vX.Y.Z.zip` | Extraia o `.zip` e execute `MagnataDoPampaLauncher.exe` (que verifica atualizações e fecha automaticamente ao iniciar `MagnataDoPampa.exe`). |
| **Android** | `MagnataDoPampa-vX.Y.Z.apk` | Baixe e instale o `.apk` diretamente no smartphone Android (orientação retrato nativa). |

> O catálogo local do build mais recente é publicado junto ao release em `manifest.json` com hash SHA-256 e número de build.

---

## 🕹️ Modos de Partida e Formatos

Ao configurar uma partida no Lobby (wizard em 3 etapas: **1. Modo** → **2. Config & Sala** → **3. Mesa & Estanceiros**), você escolhe o conjunto de regras e o formato de equipes:

### Conjuntos de Regras & Regras da Casa
| Modo | Características |
|---|---|
| **Estância Dinâmica** *(padrão ágil)* | Modo personalizável pelo Host (com resumo de 2 linhas e popups `ⓘ` para cada mecânica no Lobby): **Draft inicial** (2 escrituras até `P$ 200`), **Estações do Pampa**, **Missões Secretas** (`+600 Pilas`), **Passes de Porteira** (via Parceria Campeira), **Leilão Periódico** (padrão a cada `3` rodadas, configurável como `Desligado / 3 / 4 / 5`) e **condições de vitória opcionais** (Limite de Rodadas `20/30/40/Off`, Meta de Monopólios `2/3/4/Off` e Patrimônio `P$ 8k/12k/15k/Off`), mantendo a vitória por falência sempre ativa. |
| **Tropeiro Express** *(turbo)* | Partida enxuta pensada para sessões rápidas: limite de **`18` rodadas**, Draft inicial com **3 escrituras** até `P$ 200`, Estações, Missões e Leilão Periódico (`3` rodadas) ativos, além de **Leilão ao Recusar** habilitado por padrão. |
| **Clássico Tradicional** | Mantém a experiência tradicional pura: zero escrituras iniciais, sem estações sazonais, Leilão Periódico desligado por padrão e sem limite de rodadas — vence quem quebrar todos os adversários. |
| **Desafios do Tropeiro *(Modo Puzzle)*** | Cenários econômicos solo acessados na **Etapa 1 do Lobby**: tabuleiro pré-montado (`core/PuzzleScenarioResource.gd`), **Fila de Dados Determinísticos** visível, limite rígido de turnos, **Checklist Retrátil de Objetivos** em tempo real (`[✓]`/`[✗]`), reinício instantâneo e progresso de **1 a 3 estrelas** salvo localmente em `user://puzzle_progress.cfg`. |
| **Regras da Casa, Etapa 3 & Auto-Save** | Na **Etapa 2** (só regras/rede com `ⓘ`), personalize **Saldo Inicial**, **Leilão ao Recusar**, **Leilão Periódico** (`Desligado / 3 / 4 / 5` rodadas), **Aluguel no Xadrez** e **Fim de Safra**. Na **Etapa 3 ("Mesa & Estanceiros")**, todos os **6 slots** ficam sempre visíveis com toggle **Ativo/Inativo**, chips/stepper de `2..6` jogadores, atalhos de formato e troca de equipe com 1 toque. Partidas offline salvam automaticamente em `user://autosave_match.json`. |

### Formatos de Equipe (`FFA`, `2x2`, `3x3` e `2x2x2`)
- **Livre (FFA):** de `2` a `6` jogadores, cada um por si.
- **Times `2x2` (4 jogadores), `3x3` (6 jogadores em 2 trios) e `2x2x2` (6 jogadores em 3 duplas):** facções temáticas gaúchas (**Maragatos**, **Chimangos** e **Farrapos**; ou duelos *Fronteira vs Serra*, *Pampa Verde vs Ouro Campeiro*).
  - Cada jogador move o **próprio peão**, mas **caixa e escrituras/monopólios são compartilhados pela equipe** (com cor unificada no tabuleiro e lista agrupada no HUD).
  - Cair em propriedade de um aliado garante **estadia gratuita** (sem aluguel).
  - Monopólios divididos entre membros da mesma equipe permitem construir juntos pelo **Carrinho de Obras** e são destacados em dourado no tabuleiro 3D.
  - Cartas de **manutenção de construções** consideram as edificações do grupo da equipe, e em **leilões** aliados não disputam contra o lance já liderado pelo próprio time.
  - **Pings Táticos de Galpão:** exclusivos dos modos de equipe (`2x2`, `3x3` e `2x2x2`), permitem sinalizar qualquer propriedade pela **Carta do Lote** com 4 comandos (`Bloqueie aqui!`, `Compre!`, `Economize!` e `Foco aqui!`). Exibem marcador pulsante no tabuleiro (`4.0s` na vista 3D/2D) e toast rápido de `3.0s` para o time, com **sigilo tático autoritativo** (somente aliados da equipe recebem em rede; adversários nunca veem) e **reação de `[BOT]`s aliados** nos 2 turnos seguintes.

---

## 💰 Mecânicas e Regras Econômicas

| Regra | Valor / Comportamento Oficial |
|---|---|
| **Moeda Oficial** | **Pila** (`P$` na interface e tabuleiro, `"Pilas"` no Diário narrativo) |
| **Saldo Inicial** | `P$ 2.558` por estanceiro (ou caixa compartilhado em Times) |
| **Galpão Central (Partida)** | `+P$ 200` ao passar ou parar na Casa `0` (`+25%` na Primavera no modo dinâmico) |
| **Preços dos Terrenos** | De `P$ 60` (Grupo Marrom) até `P$ 400` (*Estância Real do Pampa*) |
| **Estoque do Banco** | Máximo de **`32` Casas Campeiras** e **`12` Estâncias (Hotéis)** |
| **Monopólio** | Possuir todo o grupo de cor (ou via aliados em equipe) **dobra o aluguel** dos terrenos sem construções e libera obras |
| **Companhias / Estações** | Aluguel = **`soma dos dados × multiplicador`** (`40x` ou `50x`) |
| **Construção e Venda Equilibradas** | Construir e demolir respeitam diferença máxima de `1` nível entre lotes do mesmo grupo; demolição devolve **50%** (`floor(house_cost * 0.5)`) |
| **Hipoteca e Desipoteca** | Hipotecar exige lote sem construções; desipotecar custa **`valor hipotecado + 10%`** |
| **Xadrez (Prisão)** | Sai pagando fiança de `P$ 50`, usando carta *Sair Livre do Xadrez* ou tirando dados iguais (até 3 tentativas). `3` duplas consecutivas enviam ao Xadrez |
| **Falência** | Antes de quebrar, a **Carteira / Quitar Dívida** permite liquidar construções e hipotecar lotes. Se `saldo + liquidação máxima < 0`, a falência ocorre automaticamente: contra jogador credor, construções voltam ao banco e escrituras (preservando hipotecas) passam ao credor; em dívida pública, retornam livres ao banco |

### 🍂 Fim de Safra *(Regra da Casa opcional — Estância Dinâmica e Tropeiro Express)*
Mecânica anti-arrasto ligada em **Regras da Casa** (desligada por padrão e **bloqueada no Clássico Tradicional**). A partir da **rodada 25**:

| Efeito | Comportamento |
|---|---|
| **Galpão Central (Casa 0)** | O bônus de passagem/movimento é **suspenso** (`P$ 0`). |
| **Imposto progressivo sobre aluguel** | O inquilino paga o aluguel integral; o proprietário recebe só o líquido e o Banco retém o imposto: `10%` (rodadas 25–27), `20%` (28–30), `30%` (31–33), `40%` (34–36) e `50%` (37+). |
| **Hipotecas com prazo** | Lotes hipotecados têm **5 rodadas** (contadas a partir da rodada 25) para serem quitados; vencido o prazo, o lote é desapropriado e vai a **Leilão Bancário** compulsório. |
| **Sinalização na HUD** | Banner `🍂 FIM DE SAFRA` no tabuleiro (pílula compacta no Android) com a taxa atual; Carta do Lote e Carteira mostram `⚠ Leilão bancário em N rodada(s)` nas escrituras hipotecadas. |


### Estações do Pampa *(Estância Dinâmica)*
As estações alternam automaticamente a cada **3 rodadas**, ajustando economia, trilha ambiente e iluminação 3D do tabuleiro:

| Estação | Efeito Econômico na Mesa |
|---|---|
| 🌸 **Primavera — *Brote no Pampa*** | `+25%` no bônus do Galpão Central e `+20%` em Companhias e lotes iniciais. |
| ☀️ **Verão — *Safra & Fandango*** | `+25%` nos aluguéis dos grupos **Laranja**, **Vermelho** e **Amarelo**. |
| 🍂 **Outono — *Vindima & Obras*** | `-20%` no custo para construir casas e estâncias. |
| ❄️ **Inverno — *Geada & Minuano*** | Impostos aumentam em `+25%` e lotes sem construções rendem `-10%`. |

---

## 🗺️ O Tabuleiro do Pampa (40 Casas)

O circuito possui **40 casas** temáticas do Rio Grande do Sul definidas externamente em `data/board_data.json`:

| Posições / Tipo | Casas e Valores (`P$`) |
|---|---|
| **Cantos Especiais** | `0` Galpão Central (Partida) · `10` Xadrez (Só de Visita) · `20` Feriadão de 20 de Setembro · `30` Te Mandaram pro Xadrez! |
| **Grupo Marrom** *(obra `P$ 50`)* | `1` Beco do Chimarrão (`P$ 60`) · `3` Vila da Bombacha (`P$ 60`) |
| **Grupo Azul Claro** *(obra `P$ 50`)* | `6` Passo do Quero-Quero (`P$ 100`) · `8` Rincão da Coxilha (`P$ 100`) · `9` Estância do Guapo (`P$ 120`) |
| **Grupo Rosa** *(obra `P$ 100`)* | `11` Serra do Umbu (`P$ 140`) · `13` Vale dos Vinhedos (`P$ 140`) · `14` Cânion do Itaimbezinho (`P$ 160`) |
| **Grupo Laranja** *(obra `P$ 100`)* | `16` Missões Jesuíticas (`P$ 180`) · `18` Fronteira da Paz (`P$ 180`) · `19` Capital da Soja (`P$ 200`) |
| **Grupo Vermelho** *(obra `P$ 150`)* | `21` Avenida Borges (`P$ 220`) · `23` Parque da Redenção (`P$ 220`) · `24` Orla do Guaíba (`P$ 240`) |
| **Grupo Amarelo** *(obra `P$ 150`)* | `26` Lago Negro (`P$ 260`) · `27` Rua Coberta (`P$ 260`) · `29` Cascata do Caracol (`P$ 280`) |
| **Grupo Verde** *(obra `P$ 200`)* | `31` Praia do Cassino (`P$ 300`) · `32` Guarita de Torres (`P$ 300`) · `34` Cais Embarcadero (`P$ 320`) |
| **Grupo Azul Escuro** *(obra `P$ 200`)* | `37` Bairro Moinhos de Vento (`P$ 350`) · `39` Estância Real do Pampa (`P$ 400`) |
| **Companhias (6)** | `5` Expresso Minuano (`P$ 200`, `50x`) · `12` Usina Hidroelétrica do Jacuí (`P$ 150`, `40x`) · `15` Viação Fandangueira (`P$ 200`, `50x`) · `25` Estaleiro Rio Grande (`P$ 200`, `50x`) · `28` Cooperativa Agrícola (`P$ 150`, `40x`) · `35` Aeroporto Salgado Filho (`P$ 200`, `50x`) |
| **Impostos (2)** | `4` Imposto da Erva-Mate (`P$ 200`) · `38` Taxa do Churrasco de Domingo (`P$ 100`) |
| **Sorte ou Azar, Tchê! (6)** | Casas `2`, `7`, `17`, `22`, `33` e `36` com **24 cartas** sazonais e temáticas em `data/chance_cards.json` |

---

## 🐎 Peões Campeiros em 3D

Cada jogador escolhe um peão exclusivo (modelos `.glb` em `assets/models/` + medalhas em `assets/pawns/`) e cor distinta (ou cor da equipe no modo Times):

1. **Cuia de Chimarrão** (`cuia`)
2. **Quero-Quero** (`quero_quero`)
3. **Espeto de Churrasco** (`espeto`)
4. **Cavalo Crioulo** (`cavalo`)
5. **Chapéu Gaúcho** (`chapeu`)
6. **Facão** (`facao`)

---

## 🧠 Sistemas Estratégicos e Gestão

- **Painel de Status Ampliado, Painel Estratégico & Avisos (v1.3):** no topo do HUD, um painel dedicado de alta legibilidade centraliza **Rodada**, **Estação**, estoque de **Casas (`x/32`)** e **Hotéis (`y/12`)** (com alerta amarelo/vermelho na escassez) e previsão do **Próximo Leilão**, eliminando repetições no cartão do jogador. O **Painel Estratégico expansível** exibe **Patrimônio total** (consolidado por equipe + membros em Times, ou ranking em FFA), **terrenos livres**, **hipotecas** e **Objetivos Ativos** (exibindo apenas a Missão Secreta local, sem vazar missões rivais). Avisos suspensos (*toasts*) trazem hierarquia visual por tom, barra lateral, animação `ease-back`, variante **Hero** para eventos críticos e deduplicação automática em Times (`2x2`/`3x3`/`2x2x2`) e rede.
- **Carta do Lote Unificada, Carteira Repaginada & Simulador 6 Degraus:** clique/toque em qualquer casa do tabuleiro 3D/2D para abrir a Carta do Lote com badges de estado (`MONOPÓLIO x/y`, `HIPOTECADA`, construções), **3 KPIs fixos**, **Simulador de Rentabilidade de 6 degraus** (`Base` a `Estância`), destaque da linha de aluguel vigente e confirmação em 2 passos para ações críticas (*Hipotecar*, *Demolir* e *Leiloar*). Na **Carteira de Escrituras**, as propriedades são agrupadas por cor com progresso do monopólio e filtros **`Todas / Minhas / Equipe / Hipotecadas / Livres`** (permitindo consultar terrenos disponíveis e abrir sua Carta diretamente).
- **Carrinho de Obras:** planeje construções em lote para todos os seus monopólios (e da equipe) simulando o custo em Pilas e o consumo do estoque do banco antes de confirmar tudo de uma só vez.
- **Dados 3D Revisados (`dado_pampa.glb`):** faces planas com normais nítidas (zero manchas no *GL Compatibility*), física em *Tween* único com quiques suaves, rolagem contínua para a face exata sorteada pelo núcleo e espaçamento garantido entre os dois dados e o baralho central.
- **Leilão Dinâmico (5s Anti-Snipe), Periódico & 20 de Setembro:** acionado ao recusar compra, por **Leilão Periódico** (regra configurável por partida em `Desligado / 3 / 4 / 5` rodadas, priorizando grupos sem dono e com guardas de turno/rede), ao ofertar escritura própria livre ou no **Feriadão de 20 de Setembro** (Casa `20`, ativo em todos os modos: convoca um único leilão por rodada quando há lote livre e quórum; caso contrário promove *Rateio de Chimarrão* de `P$ 20` por adversário/equipe rival solvente — sem aliados pagarem a si mesmos — ou bônus mínimo de `P$ 25` quando não há adversários solventes). Todo remate abre em `50%` com relógio anti-snipe de `5.0s` (`+P$ 20`, `+P$ 50`, `+P$ 100`, `Pular`) e proteção de equipe.
- **Feira de Negócios com Balança Campeira, Múltiplos Lotes & Parcerias:** selecione **um ou vários lotes** em **"Seu Oferecimento"** e **"Sua Solicitação"**, digite o valor em Pilas diretamente no campo numérico ou ajuste com `-50`, `+50`, `+100`, `+250`, `×` e o botão **`⚖ Equilibrar`** (respeitando o caixa disponível do pagador, com lados de dinheiro mutuamente exclusivos). O motor autoritativo de paridade (`TradeAndAuctionHelper` + `GameManager`) avalia a soma das escrituras (lotes hipotecados a `50%`) + **Passes de Porteira** (`P$ 150` cada) + Pilas em tempo real na **Balança Campeira**: **Acordo Justo** (`≤ 20%`, verde), **Proposta Desigual** (`20.1%–50%`, amarelo) e **Proposta Inaceitável** (`> 50%`, vermelho — bloqueando propostas abusivas entre rivais na UI, no `GameManager` e no `BotAI`). Entre rivais, inclui o toggle opcional de **Parceria Campeira** (`3` rodadas sem aluguel mútuo); entre colegas de equipe (`[ALIADO • EQUIPE]`), ativa-se a **Parceria de Galpão**, exibindo selo dourado com caixa compartilhado e liberando repasses unilaterais ou trocas assimétricas de múltiplos lotes diretos. O destinatário também visualiza o selo da Balança Campeira no modal de confirmação.
- **Passes de Porteira *(exclusivo Estância Dinâmica e Tropeiro Express)*:** ao firmar uma **Parceria Campeira**, ambos os estanceiros ganham **+2 fichas de Passe de Porteira** (exibidas na Carteira e indisponíveis no Clássico Tradicional). Ao cair em propriedade rival, um prompt contextual permite gastar **1 Passe de Porteira** para anular integralmente a cobrança do aluguel (ou optar por pagar em Pilas); as fichas também podem ser negociadas na Feira de Negócios (`P$ 150` na Balança Campeira).
- **Bots com Sigilo (`[BOT]`):** 5 arquétipos táticos ocultos em `core/BotAI.gd` (`AGRESSIVO`, `CONSERVADOR`, `MONOPOLISTA`, `IMOBILIARIO`, `ESPECULADOR`), jamais revelados no HUD, logs ou rede — exibidos apenas como `[BOT]`.
- **Missões Secretas, Troféus, Gráfico Patrimonial & Causos da Partida:** objetivos individuais secretos (`+600 Pilas` na *Estância Dinâmica* / *Tropeiro Express*), **6 Troféus persistentes** em `user://achievements.cfg` (*Primeiro Galpão*, *Martelo de Ouro*, *Pacto de Galpão*, *Rei da Safra*, *Esquadrão Campeiro* e *Soberano das Estações*), **Destaques do Galpão**, papéis complementares da equipe e tela completa de **Fim de Partida** com o **`NetWorthGraph`** (`ui/shared/NetWorthGraph.gd`: séries lineares em `P$` com paleta de alto contraste e estilos distintos, alternador `[Equipes] | [Individual]`, scrubbing por hover/arraste com barra superior fixa anti-oclusão), os **4 Causos da Partida** (*Rei do Pedágio*, *Zebra dos Dados*, *Fôlego do Pampa* e *Sócio do Banco*), o card **Oráculo da Rodada** quando houver palpites e **exportação do pôster oficial em PNG** (`user://share_match.png` opaco em `540x960`).
- **Modo Espectador Pós-Eliminação & Oráculo do Pampa:** ao falir enquanto restam aliados vivos em equipe (ou outros humanos em partidas online), o jogador entra automaticamente no **Modo Espectador** com ocultação dos controles de turno, barra superior azul-escura (`#162A42`/`#132236`) para focar a câmera suavemente nos aliados vivos (`Board3D.focus_on_player`), alternar **Visão Livre** (`set_spectator_free_camera`) ou **2D/3D** e sair da mesa. A **Carta do Lote** abre em modo **`Somente Leitura • Consulta`** mantendo os **Pings Táticos** ativos para a equipe (além do dock inferior rápido de pings `Bloqueie!`, `Compre!`, `Economize!` e `Foco!`). O minigame **Oráculo do Pampa** permite palpitar em cada turno (`Lote Rival`, `Lote Amigo/Neutro` ou `Sorte/Xadrez`) para acumular **Pontos de Chimarrão** (`+100 pts` por acerto), 100% isolados da moeda oficial `P$`.
- **Desafios do Tropeiro (Puzzles Solo Determinísticos):** Hub de seleção integrado à **Etapa 1 do Lobby** listando os 4 desafios iniciais (*Primeiro Monopólio*, *Obra no Galpão*, *O Cerco de Bagé* e *A Estância Real*) com prévia da fila de dados, limite de turnos e badge de estrelas (`user://puzzle_progress.cfg`). Durante a partida, a faixa superior em cobre e ouro exibe o contador de turnos, a **Fila de Dados Determinísticos** (`Próximo:` destacado), botão de reinício instantâneo, **Checklist Retrátil de Objetivos** e modal de conclusão/tentativa.
- **Passar Vaga para `[BOT]`:** em partidas locais ou online, é possível passar sua vaga para `[BOT]` pelo menu de pausa sem encerrar a mesa dos demais.

---

## 🌐 Multiplayer (Local, P2P LAN e Web)

1. **Modo Local:** solo contra `[BOT]`s ou passa-e-jogue na mesma tela, incluindo suporte a reordenação da mesa para formar times.
2. **P2P LAN (ENet Desktop):** conexão direta por IP e porta padrão `7777` (Host autoritativo `peer_id = 1` + até `5` clientes).
3. **Multiplayer Web (WSS Relay / WebRTC):** salas com código de 6 caracteres via servidor de sinalização em `wss://magnata-do-pampa-signaling.onrender.com` (com *pre-warm* automático contra *cold start*, servidores STUN Google/Cloudflare e suporte opcional a TURN para contornar CGNAT).
- **Reações Gaúchas em Tempo Real:** envie expressões rápidas (`Bah!`, `Tchê!`, `Barbaridade!`, `Capaz!`, `Baita negócio!`) exibidas para toda a mesa durante a partida.
- **Pings Táticos de Equipe com Sigilo Autoritativo:** nos modos `2x2`, `3x3` e `2x2x2`, o Host (`GameManager` + `NetworkManager`) filtra e entrega `TACTICAL_PING` exclusivamente aos `peer_id`s aliados da mesma equipe, mantendo sigilo contra adversários e acionando marcadores 3D/2D (`4.0s`), toast da equipe (`3.0s`) e prioridades táticas em `[BOT]`s aliados.
- **Isolamento Host vs Convidado:** apenas o Host configura regras, número de jogadores e formato de equipes; convidados visualizam a mesa sincronizada enquanto escolhem nome, peão e cor exclusivos.
- **Desconexão resiliente e reconexão:** se um cliente cai durante a partida, o Host assume automaticamente o jogador como `[BOT]` para a mesa não parar e permite que o jogador reassuma a vaga ao reconectar.

---

## 📱 Experiência Dedicada por Plataforma (Windows e Android)

A camada de visualização adapta-se automaticamente via `PlatformConfig` (`MAGNATA_FORCE_MOBILE=1` permite simular o perfil Android no PC):

### Windows Desktop (`ui/desktop/`)
- **Abertura & Loading:** splash nativo + `IntroScreen` pulável (configurável em *Ajustes → Introdução Inicial*) e tela de loading progressiva (`MatchLoadingOverlay`) enquanto o tabuleiro 3D é construído de forma assíncrona.
- **Setup/Lobby Repaginado:** wizard centralizado em 3 etapas com descrições dinâmicas dos modos, acesso direto ao **Hub de Desafios do Tropeiro** na Etapa 1 (`[ESC]` fecha o Hub) e navegação ágil por teclado (`[Espaço]` avança etapas, `[Enter]` inicia a peleia e `[ESC]` retorna).
- Resolução nativa `1920x1080` com opção em **Ajustes** de alternar **Janela / Sem Bordas / Tela Cheia**, resoluções e qualidade 3D (`Baixa`, `Média`, `Alta`).
- Tabuleiro 3D amplo à esquerda com barra lateral enxuta (`Estanceiros` e `Diário` com filtros), barra rápida superior, **HUD dos Desafios do Tropeiro** (faixa superior cobre/ouro com turnos restantes, fila de dados determinísticos, reinício instantâneo `[R]` e checklist retrátil de objetivos), **Carta do Lote** em Painel Lateral acoplado à direita (`480px`, altura total com Simulador de Rentabilidade de 6 degraus, Triplo Sinal de Hipoteca e atalhos `[C]`/`[H]`/`[N]`/`[ESC]`), **Modo Espectador** com barra azul superior, foco em aliados, pings rápidos e **Oráculo do Pampa** (`[1]`/`[2]`/`[3]` + `[ESC]` para ciclar câmera), **Feira de Negócios** centralizada (`~920x620`) com Balança Campeira, painel de **Leilão Dinâmico** em 4 colunas, dock de ações com atalhos de teclado e **Fim de Partida** centralizado em **2 colunas** (`1380x820`: Pódio Nobre + Causos 2x2 à esquerda; `NetWorthGraph` com leitura por hover e Tabela Comparativa à direita; atalhos `[Espaço]`, `[P]` e `[ESC]`).
- **Launcher renovado (`960x560`):** `MagnataDoPampaLauncher.exe` em layout de 2 colunas com badge de estado, notas de release, atalhos rápidos e atualização em 1 clique com verificação SHA-256 via GitHub Releases, fechando automaticamente ao abrir `MagnataDoPampa.exe`.

### Android Mobile-First (`ui/android/`)
- **Escala lógica nativa em retrato (`540x960` com expansão proporcional):** garante legibilidade nítida (`~2x DPI` em telas `1080x2400`) e zero texto microscópico.
- **Setup/Lobby *Touch-First* em 3 etapas:** topo com banner temático, cartões verticais táteis (`82px`) incluindo **Desafios do Tropeiro**, Hub rolável por toque (`scroll_deadzone = 18px`, botões `>= 54px`), explicação comparativa dos modos + toggles opcionais da Estância Dinâmica, opções avançadas STUN/TURN recolhidas por padrão, CTAs inferiores amplos (`62px`) e zero rótulos de atalhos de teclado.
- **HUD em 3 zonas + Gavetas na Zona do Polegar + Rolagem Tátil:** barra rápida de ícones + informações de turno no **topo**, tabuleiro 3D/2D amplo e **centralizado no meio da tela** (com zoom, pan e rotação livres mesmo durante o deslocamento do peão), abas compactas (`Estanceiros`/`Diário`) + dock do polegar fixo **em baixo** (elevado para `>= 72px` com separação `>= 12px` durante os **Desafios do Tropeiro**, além de faixa superior com fila de dados, checklist retrátil, botão tátil de reinício `56x56px` e modal de resultado com botões `>= 72px`, sem atalhos de teclado), **Modo Espectador** retrato (`540x960`) com barra superior de câmera entre aliados/Visão Livre/2D-3D e dock inferior no polegar (`>= 48px` e separação `>= 12px`, zero atalhos de teclado) reunindo Pings Rápidos e **Oráculo do Pampa** (Pontos de Chimarrão), rolagem tátil por arraste direto (`scroll_deadzone = 18px`) sem seleção acidental nas listas/menus, **Carta do Lote** em Modal Bottom Sheet (`520px`, topo `0..440px` visível para o tabuleiro, Simulador de Rentabilidade de 6 degraus com botões `64px` e barra de ação no polegar `>= 72px` sem atalhos de teclado — e modo `Somente Leitura • Consulta` no espectador), **Feira de Negócios** em gaveta inferior (~80% da tela, alvos `>= 48px`, múltiplos lotes, campo numérico direto + `-50/+50/+100/+250/×`, `Equilibrar` e Balança Campeira), **Leilão Dinâmico** ancorado na base da tela com 4 botões táteis amplos (`>= 48px`: `+P$ 20`, `+P$ 50`, `+P$ 100` e `Pular`) e **Fim de Partida** em fluxo único vertical rolável com `NetWorthGraph` (barra de leitura superior fixa anti-oclusão de polegar), Causos da Partida e barra fixa na zona do polegar (`>= 72px` por botão, separação `>= 12px`, zero atalhos de teclado).
- **Tutorial inicial de 4 passos** em toque e **Guia Completo rolável**, reexibíveis em *Ajustes* / *Regras*.

---

## 🔊 Áudio Procedural e Trilhas Sazonais (Lyria 3.5)

- **`core/SoundManager.gd`:** motor híbrido com **pool de 8 vozes** de efeitos, **crossfade suave entre dois decks** de música ambiente (`MENU`, `PRIMAVERA`, `VERAO`, `OUTONO`, `INVERNO`), pausa automática ao minimizar/perder foco (inclusive para SFX) e filtragem passa-baixas a `44.1 kHz`. Carrega automaticamente faixas externas `.ogg` / `.wav` / `.mp3` em `assets/audio/ambient/` e `assets/audio/sfx/`, mantendo síntese procedural como fallback garantido.
- **Geração de trilhas musicais via Gemini Lyria 3.5 (`tools/audio/generate_gemini_audio.py`):**

```powershell
# 1. Instale a SDK oficial do Google GenAI (e opcionalmente ffmpeg para conversão .ogg com fade)
pip install -U google-genai

# 2. Defina sua chave de API do Google AI Studio / Gemini na sessão atual
$env:GEMINI_API_KEY = "SUA_CHAVE_GEMINI_AQUI"

# 3. Gere as 5 trilhas instrumentais gaúchas (menu + 4 estações) em assets/audio/ambient/
python .\tools\audio\generate_gemini_audio.py
```

---

## ⌨️ Controles e Atalhos

### Teclado e Mouse (Desktop)
| Atalho | Ação |
|---|---|
| `Espaço` / `Enter` / `Esc` *(Lobby)* | Avançar etapa (`Espaço`), iniciar partida (`Enter`) ou voltar etapa (`Esc`) na tela de Setup |
| `Espaço` / `Enter` *(Partida)* | Rolar dados ou encerrar turno na fase de gestão |
| `C` / `R` | Comprar ou Recusar propriedade disponível |
| `E` | Encerrar turno |
| `F` / `L` | Pagar Fiança (`P$ 50`) ou usar carta *Sair Livre do Xadrez* |
| `N` | Abrir Feira de Negócios (`Espaço` confirma oferta válida, `Esc` cancela) |
| `1` / `2` / `3` e `P` *(Leilão)* | Lances rápidos (`+P$ 20`, `+P$ 50`, `+P$ 100`) ou `Pular` no Leilão Dinâmico |
| `1` / `2` / `3` / `4` *(Carta do Lote em Equipe)* | Pings Táticos da Equipe: `[1] Bloqueie aqui!`, `[2] Compre!`, `[3] Economize!`, `[4] Foco aqui!` |
| `1` / `2` / `3` e `Esc` *(Modo Espectador)* | Palpites no **Oráculo do Pampa** (`[1] Lote Rival`, `[2] Lote Amigo/Neutro`, `[3] Sorte/Xadrez`) e `[Esc]` para alternar foco da câmera entre aliados / Visão Livre / 2D-3D |
| `C` / `H` / `N` / `Esc` *(Carta do Lote)* | Ação primária `[C]` (Comprar / Construir / Desipotecar), `[H]` Hipotecar/Desipotecar, `[N]` Ofertar/Propor Troca e `[Esc]` Fechar Carta do Lote |
| `Tab` | Alternar câmera **3D Isométrica ↔ 2D de Conferência** |
| `Q` / `←` e `W` / `→` | Girar câmera 3D do tabuleiro em passos |
| `X` / `Home` | Centralizar / Resetar foco da câmera |
| `Esc` | Fechar modal aberto ou abrir Menu da Partida |
| `R` / `Espaço` / `Esc` *(Desafios do Tropeiro)* | `R` Reiniciar cenário instantaneamente · no resultado do desafio: `R` ou `Espaço` Jogar Novamente e `Esc` Voltar ao Lobby |
| `Espaço` / `P` / `Esc` *(Fim de Partida)* | `Espaço` Jogar de Novo · `P` Exportar Pôster PNG (`user://share_match.png`) · `Esc` Sair para o Menu |
| **Mouse / Scroll** | Arraste para mover a câmera, roda do mouse para zoom (inclusive durante a movimentação do peão) e clique no dado central ou em qualquer casa para interagir; no Fim de Partida, passe o mouse sobre o gráfico para inspecionar cada rodada |

### Gestos Táteis (Android)
- **Arrastar com 1 dedo:** navegar pelo tabuleiro 3D/2D (livre durante o movimento do peão) e rolar qualquer lista ou menu sem acionar botões acidentalmente; no **Fim de Partida**, arraste horizontalmente no `NetWorthGraph` para inspecionar cada rodada na barra de leitura superior fixa (zero atalhos de teclado).
- **Pinça (2 dedos):** zoom suave no tabuleiro (inclusive durante o movimento do peão).
- **Toque curto:** selecionar qualquer casa (Carta do Lote — com dock inferior tátil `>= 48px` de **Pings Táticos da Equipe** em modos `2x2`/`3x3`/`2x2x2`, sem rótulos de teclado), tocar nos dados 3D / botão `Rolar`, acionar os 4 botões rápidos (`>= 48px`) na zona inferior durante o **Leilão Dinâmico** ou interagir com os botões táteis (`>= 48px`, separação `>= 12px`) de **Pings Rápidos**, **Oráculo do Pampa** e câmera de aliados no **Modo Espectador** (zero atalhos de teclado).

---

## 🗂️ Arquitetura e Estrutura do Repositório

```text
magnata-do-pampa/
├── project.godot, export_presets.cfg, main.gd, main.tscn
├── README.md
├── core/                  # Regras autoritativas (GameManager FSM, BotAI, NetworkManager, SoundManager, PlatformConfig, BuildInfo)
│   └── services/          # 10 serviços puros RefCounted (Economy, Property, Auction, Trade, Card, Mission, Puzzle, TurnFlow, Autosave, HudSnapshotBuilder)
├── data/                  # board_data.json (40 casas), chance_cards.json (24 cartas), version.json
├── entities/              # Board3D.gd (3D isométrico IBL + câmera 2D de conferência + build assíncrono)
├── ui/
│   ├── SetupScreen.gd, GameHUD.gd
│   ├── desktop/           # DesktopSetupScreen.gd, DesktopGameHUD.gd
│   ├── android/           # AndroidSetupScreen.gd, AndroidGameHUD.gd
│   ├── modals/            # Controladores autônomos de modais (DeedDetail, Trade, Victory)
│   └── shared/            # IntroScreen, MatchLoadingOverlay, UIStyleTokens, PlatformProfileAdapter, helpers
├── assets/
│   ├── brand/             # Brasão, ícones (.ico/.png), banner e fundo de cartas
│   ├── trophies/          # 6 medalhões exclusivos dos Troféus de Carreira (.png)
│   ├── models/            # 19 modelos 3D (.glb) Blender: peões, dados, casas, estâncias, monumentos e companhias
│   ├── pawns/ & tiles/    # 41 artes em 512x512 com mipmaps habilitados (6 peões + 35 espaços)
│   └── audio/             # Pastas opcionais para trilhas sazonais (ambient/) e efeitos (sfx/)
├── docs/                  # GDD.md, ARCHITECTURE.md, BACKLOG.json, HANDOFF_ACTIVE.md, cards/ (Reference Cards + SYMBOL_MAP.md) e archive/
├── tools/
│   ├── art/               # (.gdignore) Gerador Python PIL+NumPy das 41 artes 2D em estilo brasão luxo
│   ├── gates/             # Parse-Gate Shift-Left (verify_godot.ps1) e extrator de assinaturas (extract_symbols.ps1)
│   ├── launcher/          # (.gdignore) Projeto Godot 4.7 standalone do Launcher Windows (960x560)
│   ├── signaling_server/  # (.gdignore) Servidor Node.js WSS de sinalização e relay (server.mjs)
│   ├── release/           # (.gdignore) Automação de build/exportação e publicação GitHub Releases
│   ├── audio/             # (.gdignore) Gerador oficial Gemini Lyria 3.5 (menu + 4 estações)
│   ├── qa/                # Suíte headless de simulação (run_sim_tests.gd)
│   └── blender/           # (.gdignore) Geração headless Blender 5.3 de 19 assets 3D .glb
└── builds/                # (.gdignore + .gitignore) Pacotes locais (.zip, .apk e manifest.json)
```

---

## 🛠️ Desenvolvimento, Validação e Build

### Pré-requisitos
- **Godot 4.7.x** (GDScript 2.0 com tipagem estática obrigatória e avisos estritos `=2` em `project.godot`: `untyped_declaration`, `integer_division`, `unused_variable`, `unused_parameter`, `unsafe_method_access`).
- **gdtoolkit 4.x** (`gdformat`, `gdlint`, `gdparse`) para pré-checagem local no Parse-Gate.
- **Node.js 18+** (opcional, caso deseje rodar o servidor de sinalização localmente).
- **Android SDK + Java/keytool** (necessários apenas para exportar o `.apk`).
- **GitHub CLI (`gh`)** autenticado (para publicação automática de releases).

> **Nota de ambiente:** execute apenas **1 instância do Godot por vez** durante validações ou exportações headless.

### Comandos Úteis

```powershell
# 1. Conferência rápida de regras, autoloads e .gdignore
powershell -ExecutionPolicy Bypass -File .\.antigravity\automation\preflight_check.ps1

# 2. Parse-Gate Shift-Left (gdtoolkit + import + timeout 120s + Regra dos Três Pontos)
powershell -ExecutionPolicy Bypass -File .\tools\gates\verify_godot.ps1 -ChangedFiles "core/services/EconomyService.gd" -TestScript "res://tests/test_deed_simulation.gd"

# 3. Validação dual-profile completa (Desktop + Android simulado) sem commit
powershell -ExecutionPolicy Bypass -File .\.antigravity\automation\validate_and_commit.ps1 -TestMobile -SkipCommit -TestScript "res://tests/test_deed_simulation.gd"

# 4. Atualizar Symbol Map (docs/cards/SYMBOL_MAP.md) e Bundle NotebookLM
powershell -ExecutionPolicy Bypass -File .\tools\gates\extract_symbols.ps1
powershell -ExecutionPolicy Bypass -File .\.antigravity\automation\export_notebooklm_bundle.ps1

# 5. Exportar Windows (Jogo + Launcher .zip) e Android (.apk) + publicar Release no GitHub
powershell -ExecutionPolicy Bypass -File .\tools\release\build_release.ps1 -Targets All -BumpPatch

# (Apenas teste local sem publicar no GitHub Releases)
powershell -ExecutionPolicy Bypass -File .\tools\release\build_release.ps1 -Targets All -NoBump -SkipGitHubRelease
```

```bash
# Rodar servidor local de sinalização WebSocket (porta padrão 9080)
node ./tools/signaling_server/server.mjs
```

```powershell
# Simular interface Android mobile-first no Windows Desktop
$env:MAGNATA_FORCE_MOBILE = "1"
```

---

<div align="center">

Desenvolvido em Godot 4.7 • **Magnata do Pampa**

</div>
