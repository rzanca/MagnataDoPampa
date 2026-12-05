# Reference Card: Contratos de Rede & Equipe (`core/NetworkManager.gd`)

> **Modos suportados:** Local (Solo/Hotseat), P2P LAN (ENet porta `7777`) e Multiplayer Web (WSS Room Relay / WebRTC via `tools/signaling_server/server.mjs`).

## 1. Topologia de Rede e Autoridade

- **Host Autoritativo:** `peer_id = 1` detém o estado canônico (`GameManager`), valida todas as ações e distribui snapshots (`hud_state_synced`, `auction_updated`, `match_finished`).
- **Clientes:** Até **5 clientes** conectados simultaneamente (total de `2` a `6` estanceiros na mesa em **FFA**, **2x2**, **3x3** ou **2x2x2**).
- **Lobby Etapa 3:** Seleção exclusiva de peões/cores em tempo real; localização de host por `peer_id == 1` (nunca assumir índice `0`).
- **Fallback `[BOT]`:** Quando um cliente desconecta definitivamente em partida ativa, sua vaga é assumida por `[BOT]` sem travar Leilão, Troca ou `MOVING` (exceto saída voluntária de espectador).

## 2. Pings Táticos de Equipe (`NET-PING-01`)

- **Comandos válidos:** `block`, `buy`, `save`, `focus` (ativos apenas em modos de equipe `2x2`, `3x3`, `2x2x2`).
- **Despacho e Isolamento Estrito:**
  - Cliente -> Host via `NetworkManager.send_tactical_ping_action(tile_idx, ping_type)`.
  - Host -> Aliados via `send_tactical_ping_to_peers` / `emit_local_tactical_ping`, filtrando `allowed_team_peers` exclusivamente para `peer_id`s da mesma equipe (incluindo espectadores aliados).
  - **Sigilo absoluto:** Adversários nunca recebem o sinal `tactical_ping_received(sender_player_id, tile_idx, ping_type)` nem dados de `team_tactical_pings`.
- **Integração IA & 3D:** `BotAI` consome `team_tactical_pings` com TTL de `2` rodadas (`TACTICAL_PING_BOT_TTL_ROUNDS = 2`); `Board3D.spawn_tactical_ping()` exibe anel pulsante + `Label3D` por `4.0s`.

## 3. Modo Espectador Aliado & Reconexão

- **Espectador Pós-Falência (`NET-SPEC-01`):**
  - Em falência individual dentro de equipe com aliado vivo (`_has_alive_ally`), `_enter_spectator_mode` mantém o `peer_id` conectado (`_spectator_peers` / `set_peer_spectator`).
  - Recebe Carta do Lote em modo somente leitura (`is_read_only_spectator = true`), mantém Pings Táticos ativos (`can_spectator_ping`) e pode alternar câmera entre aliados vivos ou `Visão Livre`.
  - Ao acionar `leave_spectator_match()`, desconecta da mesa sem converter a vaga em `[BOT]`.
- **Reconexão e Resiliência (`server.mjs` / `NetworkManager`):**
  - Token de reconexão (`reconnect_room`) válido por **5 minutos** para retomada de sessão após queda transitória.
  - Heartbeat WebSocket (`Pong timeout`, `setNoDelay`, `lock_room`, `ping_rtt` com lock anti-duplo-clique).
