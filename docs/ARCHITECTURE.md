# Arquitetura Técnica — Magnata do Pampa (Godot 4.7.x)

## 1. Estrutura Real do Projeto (`res://`)

- **Núcleo e Regras (`core/`):**
  - `core/GameManager.gd`: orquestrador autoritativo do jogo (máquina de estados finita `TurnState`, modos **Estância Dinâmica**, **Tropeiro Express** e **Clássico Tradicional**, formatos `FFA`, `2x2`, `3x3` e `2x2x2`, economia em **Pilas (`P$`)**, cartas, construções, hipotecas, negociações, leilões, missões secretas, auto-save, estatísticas de partida, falência, vitória e integração multiplayer). `main.gd` estende diretamente `res://core/GameManager.gd` na cena raiz `main.tscn`.
  - `core/BotAI.gd`: classe `RefCounted` pura (zero dependência de UI ou `SceneTree`) responsável pela tomada de decisão tática dos bots sob **5 arquétipos ocultos** (`AGRESSIVO`, `CONSERVADOR`, `MONOPOLISTA`, `IMOBILIARIO`, `ESPECULADOR`), sempre mascarados como `[BOT]` na UI, nos logs e nos snapshots de rede.
  - `core/NetworkManager.gd`: camada de rede autoritativa (Host `peer_id = 1` + até `5` clientes = 2 a 6 jogadores) com suporte a **ENet (LAN/Desktop)** e **Multiplayer Web (Relay WSS em estrela no Render)** com `lock_room`, `reconnect_room`, Ping RTT e reações rápidas.
  - `core/PlatformConfig.gd`: Autoload (`PlatformConfig`) de detecção de perfil de plataforma (`desktop` vs. `android`) com suporte a `force_mobile_ui` e variável de ambiente `MAGNATA_FORCE_MOBILE` para simulação mobile no PC.
  - `core/SoundManager.gd`: motor híbrido de áudio (`.ogg`/`.wav`/`.mp3` externos em `assets/audio/` + síntese procedural `AudioStreamWAV` de fallback) com pool de vozes, crossfade sazonal e pausa automática em background.
  - `core/BuildInfo.gd`: leitor de `res://data/version.json`, comparação SemVer/build e parser opcional de `releases/latest` no GitHub.
- **Dados Externos (`data/`):**
  - `data/board_data.json`: parâmetros econômicos base (`starting_money = 2558`, `pass_go_bonus = 200`, `bail_cost = 50`, `max_houses_bank = 32`, `max_hotels_bank = 12`) e as 40 casas do tabuleiro com campos `art_id`, `group`, `price`, `rent`, `house_cost`, `mortgage`.
  - `data/chance_cards.json`: baralho regional *Sorte ou Azar, Tchê!* (24 cartas, incluindo eventos sazonais).
  - `data/version.json`: metadados oficiais de versão (`version`, `build_number`, `github_repo`, `release_notes`).
- **Visual e Entidades (`entities/` e `assets/`):**
  - `entities/Board3D.gd`: implementação 3D isométrica única com alternância fluida para câmera 2D de conferência, câmera dinâmica seguindo peão ativo, marcos 3D nos cantos, casas/hotéis 3D, ambientação externa de galpão e dados animados.
  - `assets/pawns/`, `assets/tiles/`, `assets/models/`, `assets/trophies/`, `assets/brand/` e `assets/audio/`: artes temáticas regionais gaúchas, modelos `.glb` e trilhas/efeitos.
- **Interface Híbrida (`ui/`):**
  - `ui/GameHUD.gd` e `ui/SetupScreen.gd`: camada base do HUD da partida e da tela de configuração/lobby (instanciados por `GameManager.gd`).
  - `ui/shared/`: componentes visuais comuns (`UIStyleTokens`, `PlatformProfileAdapter`, `MobileIconFactory`, `ConstructionCartHelper`, `TradeAndAuctionHelper`, `IntroScreen`, `MatchLoadingOverlay`) e formatação monetária oficial em Pilas (`P$`).
  - `ui/desktop/`: perfil dedicado Desktop (`1920x1080`, mouse/teclado, atalhos rápidos `[Espaço]`, `[C]`, `[R]`, `[E]`, `[F]`, `[L]`, `[N]`, `[Tab]`, `[Q/W/X]`, `[ESC]`, painel lateral compacto e dock de ações desktop).
  - `ui/android/`: perfil dedicado Android retrato (`540x960` expandido, toque, alvos ampliados, dock de polegar, ícones `MobileIconFactory` e ocultação de rótulos de atalhos de teclado).
- **Ferramentas, Launcher, Sinalização e Automação (`tools/` e `builds/`):**
  - `tools/generate_pawn_art.gd`, `tools/generate_tile_art.gd` e `tools/blender/generate_3d_assets.py`: geradores de artes 2D e modelos 3D `.glb`.
  - `tools/audio/generate_gemini_audio.py`: gerador de trilhas sazonais via Gemini `lyria-3.5`.
  - `tools/launcher/`: projeto Godot 4.7 separado do Launcher Inicial (`MagnataDoPampaLauncher.exe`), isolado do projeto principal via `tools/launcher/.gdignore`.
  - `tools/signaling_server/`: servidor WebSocket Node.js (`server.mjs`) para **Room Relay WSS** com heartbeat Pong timeout, trava de sala e reconexão (ignorado pelo Godot via `.gdignore`).
  - `tools/release/`: scripts de build/exportação unificada (`build_release.ps1`, `export_builds.ps1` e `configure_android_export.ps1`, isolados via `.gdignore`).
  - `tools/qa/`: scripts de teste e simulação automatizada (`run_sim_tests.gd`).
  - `builds/`: pasta de saída local (`latest/`, `releases/`, `manifest.json`), ignorada tanto pelo Godot (`.gdignore`) quanto pelo Git (`.gitignore`).

---

## 2. Máquina de Estados Finita (`GameManager.TurnState`)

`core/GameManager.gd` controla todo o fluxo do Modo Clássico através do enum:

```gdscript
enum TurnState {
	WAITING_ROLL, # Aguardando jogador rolar os dados (ou pagar fiança / usar carta livre no Xadrez)
	MOVING,       # Animação de dados e deslocamento do peão entre casas (entrada bloqueada)
	EVALUATING,   # Casa disponível sem dono: jogador escolhe Comprar ou Recusar (sempre opcional)
	MANAGEMENT,   # Pós-ação do turno: construir/vender equilibrado, hipotecar/desipotecar, negociar, encerrar turno
	GAME_OVER     # Restou 1 estanceiro solvente; modal de vitória exibido
}
```

### Regras Invariantes do Fluxo de Turnos
- Comprar terreno ou companhia em `EVALUATING` é **sempre opcional** (`buy_current_property()` ou `decline_buy_property()` / `end_turn()`).
- Ações administrativas válidas (hipoteca, desipoteca `+10%`, venda equilibrada a `floori(float(house_cost) * 0.5)`, negociação, uso de carta *Sair Livre do Xadrez* ou pagamento de fiança) nunca travam o encerramento do turno.
- Duplas consecutivas concedem rolagem extra (`_has_extra_roll = true`); 3 duplas seguidas enviam ao Xadrez (`send_to_jail()`).
- Ao encerrar cada ciclo completo de jogadores ativos, `current_round` avança; a cada `3` rodadas (`TRADE_CYCLE_INTERVAL = 3`), ativa o ciclo *Feira de Negócios*.
- Falência de bot conclui transferência/devolução de bens e avança o turno automaticamente sem aguardar clique humano.

---

## 3. Contratos e Sinais Reais do Núcleo e da Apresentação

### 3.1. `core/GameManager.gd` (Núcleo Autoritativo)
**Sinais emitidos pelo núcleo para desacoplamento de UI híbrida (Desktop/Android):**
- `turn_state_changed(state: int, player_id: int, round_number: int)` — emitido a cada transição de fase/sincronização de estado do turno.
- `hud_state_synced(snapshot: Dictionary)` — payload normalizado do estado visível da partida (sem `bot_profile`) para consumo independente por adaptadores `ui/desktop/` e `ui/android/`.
- `property_purchased(player_id: int, tile_index: int, price: int)` — emitido quando uma escritura é adquirida.
- `match_event_logged(message: String)` — emitido para espelhamento de eventos públicos do Diário.
- `match_finished(victory_info: Dictionary)` — emitido ao alcançar `TurnState.GAME_OVER`.

**API pública de comandos do núcleo (acionada via sinais das UIs ou ações validadas no Host):**
- Ciclo de partida: `load_board_data()`, `load_chance_cards()`, `open_setup_screen()`, `start_match_from_setup(player_configs: Array[Dictionary])`, `setup_match(player_configs: Array[Dictionary])`, `save_local_autosave()`, `resume_local_autosave()`, `has_local_autosave()`, `clear_local_autosave()`.
- Ações de turno: `roll_dice()`, `move_player(...)`, `evaluate_tile(...)`, `buy_current_property()`, `decline_buy_property()`, `pay_bail()`, `use_jail_free_card()`, `send_to_jail(player: Dictionary)`, `end_turn()`.
- Gestão patrimonial, leilões, equipes e câmera: `build_on_property(tile_idx: int)`, `sell_building_on_property(tile_idx: int)`, `toggle_mortgage(tile_idx: int)`, `apply_construction_cart(...)`, `execute_trade(...)`, `toggle_camera_view()`, `is_market_push_round()`, `is_team_mode()` (`"2v2"`, `"3v3"`, `"2v2v2"`), `send_reaction(reaction_id: String)`.
- Modos & Regras da Casa: `_game_rules_mode` (`"dynamic"`, `"express"`, `"classic"`) e `house_rules` (`auction_on_decline`, `starting_cash`, `rent_in_jail`).

### 3.2. `core/BotAI.gd` (IA Pura — `RefCounted`)
Não emite sinais nem acessa `SceneTree`/UI. Expõe funções determinísticas/heurísticas puras:
- `assign_hidden_profiles(bot_count: int) -> Array[String]`
- Reservas por perfil: `get_buy_reserve(profile)`, `get_build_reserve(profile)`, `get_unmortgage_reserve(profile)`
- Decisões de turno: `should_use_jail_free_card(...)`, `should_pay_bail(...)`, `should_buy_property(...)`, `choose_building_to_buy(...)`, `choose_tile_to_unmortgage(...)`, `choose_liquidation_action(...)`
- Negociação dinâmica entre bots: `choose_bot_trade_proposal(...)`, `evaluate_bot_trade_offer(...)`
- Mensagens temáticas neutras (sem revelar arquétipo): `get_flavor_message(event_key, bot_name)`

### 3.3. `entities/Board3D.gd` (Tabuleiro 3D/2D Único)
**Sinais emitidos:**
- `tile_clicked(tile_index: int)` — disparado ao clicar/tocar qualquer uma das 40 casas do tabuleiro para inspeção de escritura.
- `dice_clicked()` — disparado ao clicar nos dados 3D sobre a mesa.
- `camera_view_changed(is_2d: bool)` — emitido ao alternar entre 3D isométrico e 2D de conferência.

**Métodos públicos principais:**
- `Board3D.gd` (3D isométrico + conferência 2D): `build_board(tiles)`, `build_board_async(tiles, progress_cb)`, `get_player_color(player_id)`, `update_ownership(owners_map, mortgaged_map, player_teams)`, `update_buildings(buildings_map)`, `setup_tokens(players)`, `update_token_positions(players)`, `set_viewport_rect(rect)`, `set_render_paused(paused)`, `toggle_camera_view()`, `is_2d_camera_active()`, `set_camera_follow_enabled(enabled)`, `is_camera_follow_enabled()`, `reset_camera_focus()`, `set_active_player(player_id)`, `animate_token_move(...)`, `play_dice_roll(d1, d2)`, `play_tile_pulse(...)`, `play_chance_card_animation(...)`, `apply_season_visuals(season_id)`, `cancel_animations()`.

### 3.4. `ui/GameHUD.gd` (HUD Base + Especializações por Plataforma)
**Sinais emitidos pela camada de HUD para o `GameManager`:**
- Ações de turno: `roll_pressed`, `buy_pressed`, `decline_buy_pressed`, `bail_pressed`, `use_jail_card_pressed`, `end_turn_pressed`
- Gestão de escrituras e trocas: `property_selected(tile_index: int)`, `build_pressed(tile_index: int)`, `sell_building_pressed(tile_index: int)`, `mortgage_pressed(tile_index: int)`, `trade_executed(target_id: int, offer_tile: int, request_tile: int, cash_delta: int)`
- Inspeção e navegação: `inspect_tile_requested(tile_index: int)`, `player_inspected(player_id: int)`, `menu_requested`, `restart_match_requested`
- Câmera e preferências: `camera_toggle_requested`, `camera_follow_toggle_requested`, `camera_reset_requested`, `board_layout_updated(board_rect: Rect2)`, `settings_updated(settings_data: Dictionary)`, `chance_card_dismissed`

### 3.5. `ui/SetupScreen.gd` e `core/NetworkManager.gd`
- `SetupScreen.gd`: emite `start_match_requested(player_configs)`, `help_requested`, `settings_requested`, `host_room_requested(port, player_name)`, `join_room_requested(address, port, player_name)`, `host_web_room_requested(signaling_url, player_name, turn_cfg)`, `join_web_room_requested(signaling_url, room_code, player_name, turn_cfg)`, `disconnect_network_requested`, `lobby_config_changed`.
- `NetworkManager.gd`: emite `network_status_changed(mode, status_text, connected_peers)`, `web_room_code_changed(room_code)`, `lobby_synced(lobby_data)`, `peer_joined_room(peer_id, peer_name)`, `peer_left_room(peer_id, peer_name)`, `peer_rejoined(peer_id, peer_name)`, `connection_failed_error(message)`, `host_disconnected(reason)`, `client_action_received(sender_peer_id, session_id, action_name, params)`, `remote_match_started(session_id, snapshot)`, `remote_state_received(session_id, snapshot)`, `remote_event_received(session_id, event_type, payload)`, `ping_updated(rtt_ms)`, `prewarm_status_changed(state, detail)`, `reaction_received(peer_id, reaction_id)`.

---

## 4. Separação Híbrida de UI (`ui/shared/`, `ui/desktop/`, `ui/android/`)

A escolha de perfil de interface é controlada exclusivamente pelo Autoload `PlatformConfig.is_mobile_ui_active()` (incluindo `force_mobile_ui` e `MAGNATA_FORCE_MOBILE=1` para testes mobile no PC):

| Camada | Caminho | Responsabilidade |
|---|---|---|
| **Compartilhado** | `res://ui/shared/UIStyleTokens.gd` | Paleta gaúcha moderna, criação padronizada de `StyleBoxFlat`, formatação monetária oficial em Pilas (`P$`) e constantes de layout. |
| **Compartilhado** | `res://ui/shared/PlatformProfileAdapter.gd` | Contrato tipado de perfil de plataforma (fator de fonte, altura mínima de botões, margens de viewport, visibilidade de atalhos de teclado e metadados de HUD) + factory `create_for_active_platform()`. |
| **Compartilhado** | `res://ui/shared/IntroScreen.gd` & `MatchLoadingOverlay.gd` | Tela de introdução inicial pulável e tela de carregamento assíncrono pré-partida responsivas para Desktop e Android. |
| **Desktop** | `res://ui/desktop/DesktopGameHUD.gd` | Especialização de `GameHUD` para Desktop (`1920x1080`): mouse/teclado, dicas de atalhos `[Espaço]/[C]/[R]/[E]/[F]/[L]/[N]/[Tab]/[Q/W/X]`, painel lateral equilibrado e `board_layout_updated` otimizado para tela ampla. |
| **Desktop** | `res://ui/desktop/DesktopSetupScreen.gd` | Especialização de `SetupScreen` para Desktop: grade de 2 ou 3 colunas (`2x2x2`) de estanceiros, barra de modo Local / P2P LAN ENet / Servidor Web WSS e atalhos de início rápido. |
| **Android** | `res://ui/android/AndroidGameHUD.gd` | Especialização de `GameHUD` para Android/Toque (`540x960` retrato): áreas de toque generosas (`>= 44px`), tipografia ampliada, rótulos limpos sem sufixos de teclado, tabuleiro centralizado, drawer expansível e dock de polegar. |
| **Android** | `res://ui/android/AndroidSetupScreen.gd` | Especialização de `SetupScreen` para Android/Toque: botões e controles ampliados para toque em retrato `540x960` e layout tela cheia. |

### Regra de Ouro de Desacoplamento
- `GameManager.gd` instancia o par de telas via `PlatformConfig.is_mobile_ui_active()`:
  - `true` → `AndroidGameHUD` (`res://ui/android/AndroidGameHUD.gd`) + `AndroidSetupScreen` (`res://ui/android/AndroidSetupScreen.gd`).
  - `false` → `DesktopGameHUD` (`res://ui/desktop/DesktopGameHUD.gd`) + `DesktopSetupScreen` (`res://ui/desktop/DesktopSetupScreen.gd`).
- Nenhuma regra econômica, de turnos, construção, hipoteca, falência ou IA é duplicada em `ui/desktop/`, `ui/android/` ou `ui/shared/`.

---

## 5. Parâmetros Base e Diretrizes de Qualidade

- **Jogadores:** 2 a 6 (`FFA`, `2x2`, `3x3`, `2x2x2`; bots identificados apenas como `[BOT]`).
- **Economia base:** saldo inicial `P$ 2.558` (configurável em Regras da Casa), terrenos a partir de `P$ 60`, `32` casas e `12` hotéis no banco, monopólio dobrando aluguel de terreno sem construções, companhias por `dice_sum * multiplier`, desipoteca com `+10%`, venda equilibrada de construções a `floori(float(house_cost) * 0.5)` e falência preservando regras oficiais sem criação de dinheiro.
- **Qualidade:** GDScript 2.0 estritamente tipado, `0` avisos de `INTEGER_DIVISION` e execução de apenas 1 instância do Godot por vez durante validações e exportações headless.

---

## 6. Árvore Oficial do Repositório Unificado e Comandos

```text
magnata-do-pampa/
├── project.godot, export_presets.cfg, main.gd, main.tscn, .gitignore
├── core/                  # Regras autoritativas, BotAI, NetworkManager, PlatformConfig, SoundManager, BuildInfo
├── data/                  # board_data.json, chance_cards.json, version.json
├── entities/              # Board3D.gd
├── ui/                    # GameHUD, SetupScreen e especializações shared/ desktop/ android/
├── assets/                # Artes dos peões, casas, troféus, modelos 3D, áudio e brand/
├── docs/                  # ARCHITECTURE.md, GDD.md
├── tools/
│   ├── generate_pawn_art.gd, generate_tile_art.gd
│   ├── audio/             # (.gdignore) Gerador Lyria 3.5 (generate_gemini_audio.py)
│   ├── blender/           # (.gdignore) Gerador 3D headless (generate_3d_assets.py)
│   ├── launcher/          # (.gdignore) Projeto Godot do Launcher Inicial (.exe)
│   ├── signaling_server/  # (.gdignore) Servidor Node.js Room Relay WSS (server.mjs)
│   ├── release/           # (.gdignore) Atalhos build_release.ps1 e configure_android_export.ps1
│   └── qa/                # (.gdignore) Suíte de simulação headless (run_sim_tests.gd)
└── builds/                # (.gdignore + .gitignore) Artefatos gerados (.exe, .apk, .zip, manifest.json)
```

- **Exportação Automatizada (Windows + Android + Launcher):**
  - `powershell -ExecutionPolicy Bypass -File .\tools\release\build_release.ps1 -Targets All`
  - Flags úteis: `-BumpPatch`, `-BumpMinor`, `-NoBump`, `-GitHubRepo "usuario/repo"`, `-SkipGitHubRelease`.
- **Servidor Relay WSS local e testes:**
  - `node .\tools\signaling_server\server.mjs`
  - `node .\tools\signaling_server\test_server.mjs`
- **Launcher em desenvolvimento / produção:**
  - Código-fonte em `tools/launcher/` e executável exportado em `builds/latest/MagnataDoPampaLauncher.exe`.
