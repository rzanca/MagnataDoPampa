#!/usr/bin/env node
/**
 * Magnata do Pampa — Servidor WebSocket de Sinalização & Room Relay (Topologia Estrela)
 * Zero dependências externas (usa apenas módulos nativos do Node.js 18+: http + crypto).
 *
 * Suporta salas por Código de Sala com 1 Host (peer_id = 1) + até 5 Clientes (peer_id = 2..6),
 * trava de partida em andamento (lock_room), reconexão resiliente (reconnect_room),
 * medição de latência (ping_rtt) e heartbeat real com timeout de Pong.
 *
 * Uso:
 *   node tools/signaling_server/server.mjs
 *   PORT=9080 node tools/signaling_server/server.mjs
 */

import http from "node:http";
import crypto from "node:crypto";

const PORT = Number(process.env.PORT || 9080);
const HOST = process.env.HOST || "0.0.0.0";
const MAX_CLIENTS_LIMIT = 5;
const MAX_PAYLOAD_BYTES = 512 * 1024;
const MAX_ROOMS = 200;
const MAX_ACTIVE_CLIENTS = 1200;
const RATE_LIMIT_WINDOW_MS = 1000;
const RATE_LIMIT_MAX_MSGS = 80;
const RECONNECT_GRACE_MS = 5 * 60 * 1000;
const WS_GUID = "258EAFA5-E914-47DA-95CA-C5AB0DC85B11";
const CODE_ALPHABET = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"; // sem 0/O/1/I
const HEARTBEAT_INTERVAL_MS = 25000;

const ALLOWED_RELAY_KINDS = new Set([
  "register_peer",
  "lobby_pref",
  "request_action",
  "sync_lobby",
  "match_started",
  "state_snapshot",
  "match_event",
  "reaction"
]);

/** @type {Set<WsClient>} */
const activeClients = new Set();
/** @type {Map<string, { code: string, host: WsClient, hostName: string, maxClients: number, nextPeerId: number, locked: boolean, clients: Map<number, { ws: WsClient, name: string, token: string }>, disconnectedTokens: Map<string, { peerId: number, name: string, disconnectedAt: number }> }>} */
const rooms = new Map();

function sanitizeLogStr(s) {
  return String(s || "").replace(/[\r\n\x00-\x1f]/g, " ").trim().slice(0, 32);
}

function logInfo(tag, message) {
  const ts = new Date().toISOString();
  console.log(`[${ts}] [${tag}] ${message}`);
}

function generateRoomCode() {
  for (let attempt = 0; attempt < 60; attempt++) {
    let code = "";
    for (let i = 0; i < 6; i++) {
      code += CODE_ALPHABET[crypto.randomInt(0, CODE_ALPHABET.length)];
    }
    if (!rooms.has(code)) return code;
  }
  while (true) {
    const code = crypto.randomBytes(3).toString("hex").toUpperCase();
    if (!rooms.has(code)) return code;
  }
}

function encodeWsFrame(payloadBuf, opcode = 0x1) {
  const len = payloadBuf.length;
  let header;
  if (len < 126) {
    header = Buffer.allocUnsafe(2);
    header[0] = 0x80 | opcode;
    header[1] = len;
  } else if (len < 65536) {
    header = Buffer.allocUnsafe(4);
    header[0] = 0x80 | opcode;
    header[1] = 126;
    header.writeUInt16BE(len, 2);
  } else {
    header = Buffer.allocUnsafe(10);
    header[0] = 0x80 | opcode;
    header[1] = 127;
    header.writeBigUInt64BE(BigInt(len), 2);
  }
  return Buffer.concat([header, payloadBuf]);
}

class WsClient {
  constructor(socket) {
    this.socket = socket;
    if (typeof socket.setNoDelay === "function") {
      socket.setNoDelay(true);
    }
    this.chunks = [];
    this.bufferedBytes = 0;
    this.fragments = [];
    this.fragmentedBytes = 0;
    this.fragmentOpcode = 0;
    this.closed = false;
    this.isAlive = true;
    this.roomCode = "";
    this.peerId = 0;
    this.isHost = false;
    this.name = "Estanceiro";
    this.reconnectToken = "";
    this.rateWindowStart = Date.now();
    this.rateCount = 0;
    activeClients.add(this);

    socket.on("data", (chunk) => this._onData(chunk));
    socket.on("close", () => this._handleClose());
    socket.on("error", () => this._handleClose());
  }

  sendPing() {
    if (this.closed || this.socket.destroyed) return;
    try {
      this.socket.write(encodeWsFrame(Buffer.alloc(0), 0x9));
    } catch {
      this._handleClose();
    }
  }

  sendJson(obj) {
    if (this.closed || this.socket.destroyed) return;
    const buf = Buffer.from(JSON.stringify(obj), "utf8");
    try {
      this.socket.write(encodeWsFrame(buf, 0x1));
    } catch {
      this._handleClose();
    }
  }

  close() {
    if (this.closed) return;
    try {
      if (!this.socket.destroyed) {
        this.socket.write(encodeWsFrame(Buffer.alloc(0), 0x8));
      }
    } catch {
      // ignore
    }
    this._handleClose();
  }

  _consumeBuffer() {
    if (this.chunks.length === 0) return Buffer.alloc(0);
    if (this.chunks.length === 1) return this.chunks[0];
    const merged = Buffer.concat(this.chunks, this.bufferedBytes);
    this.chunks = [merged];
    return merged;
  }

  _setRemainder(buf) {
    if (buf.length === 0) {
      this.chunks = [];
      this.bufferedBytes = 0;
    } else {
      const copy = Buffer.from(buf);
      this.chunks = [copy];
      this.bufferedBytes = copy.length;
    }
  }

  _onData(chunk) {
    if (this.closed) return;
    if (this.bufferedBytes + chunk.length > MAX_PAYLOAD_BYTES * 2) {
      this._handleClose();
      return;
    }
    this.chunks.push(chunk);
    this.bufferedBytes += chunk.length;
    let buf = this._consumeBuffer();

    while (!this.closed && buf.length >= 2) {
      const b0 = buf[0];
      const b1 = buf[1];
      const fin = (b0 & 0x80) !== 0;
      const opcode = b0 & 0x0f;
      const masked = (b1 & 0x80) !== 0;
      let payloadLen = b1 & 0x7f;
      let offset = 2;

      if (payloadLen === 126) {
        if (buf.length < 4) break;
        payloadLen = buf.readUInt16BE(2);
        offset = 4;
      } else if (payloadLen === 127) {
        if (buf.length < 10) break;
        const bigLen = buf.readBigUInt64BE(2);
        if (bigLen > BigInt(MAX_PAYLOAD_BYTES)) {
          this._handleClose();
          return;
        }
        payloadLen = Number(bigLen);
        offset = 10;
      }

      if (payloadLen > MAX_PAYLOAD_BYTES) {
        this._handleClose();
        return;
      }

      const maskLen = masked ? 4 : 0;
      if (buf.length < offset + maskLen + payloadLen) break;

      const maskKey = masked ? buf.subarray(offset, offset + 4) : null;
      offset += maskLen;
      const payload = Buffer.from(buf.subarray(offset, offset + payloadLen));
      buf = buf.subarray(offset + payloadLen);

      if (masked && maskKey) {
        for (let i = 0; i < payload.length; i++) {
          payload[i] ^= maskKey[i % 4];
        }
      }

      this.isAlive = true;

      if (opcode === 0x8) {
        this._handleClose();
        return;
      }
      if (opcode === 0x9) {
        if (payload.length <= 125) {
          try {
            this.socket.write(encodeWsFrame(payload, 0xa));
          } catch {
            this._handleClose();
            return;
          }
        }
        continue;
      }
      if (opcode === 0xa) {
        this.isAlive = true;
        continue;
      }
      if (opcode === 0x2) {
        // Frames binários não são usados no protocolo JSON
        this.fragments = [];
        this.fragmentedBytes = 0;
        this.fragmentOpcode = 0;
        continue;
      }
      if (opcode === 0x1) {
        if (fin) {
          this.fragments = [];
          this.fragmentedBytes = 0;
          this.fragmentOpcode = 0;
          this._handleText(payload.toString("utf8"));
        } else {
          this.fragmentOpcode = opcode;
          this.fragments = [payload];
          this.fragmentedBytes = payload.length;
        }
        continue;
      }
      if (opcode === 0x0 && this.fragments.length > 0) {
        this.fragmentedBytes += payload.length;
        if (this.fragmentedBytes > MAX_PAYLOAD_BYTES) {
          this.fragments = [];
          this.fragmentedBytes = 0;
          this._handleClose();
          return;
        }
        this.fragments.push(payload);
        if (fin) {
          const combined = Buffer.concat(this.fragments, this.fragmentedBytes);
          const fOp = this.fragmentOpcode;
          this.fragments = [];
          this.fragmentedBytes = 0;
          this.fragmentOpcode = 0;
          if (fOp === 0x1) {
            this._handleText(combined.toString("utf8"));
          }
        }
      }
    }

    if (!this.closed) {
      this._setRemainder(buf);
    }
  }

  _handleText(raw) {
    const now = Date.now();
    if (now - this.rateWindowStart >= RATE_LIMIT_WINDOW_MS) {
      this.rateWindowStart = now;
      this.rateCount = 0;
    }
    this.rateCount++;
    if (this.rateCount > RATE_LIMIT_MAX_MSGS) {
      this.sendJson({ type: "error", message: "Limite de taxa de mensagens excedido." });
      this.close();
      return;
    }

    let msg;
    try {
      msg = JSON.parse(raw);
    } catch {
      return;
    }
    if (!msg || typeof msg !== "object" || Array.isArray(msg)) return;
    handleSignalingMessage(this, msg);
  }

  _handleClose() {
    if (this.closed) return;
    this.closed = true;
    this.chunks = [];
    this.bufferedBytes = 0;
    this.fragments = [];
    this.fragmentedBytes = 0;
    activeClients.delete(this);
    handleClientDisconnect(this);
    try {
      if (!this.socket.destroyed) {
        this.socket.destroy();
      }
    } catch {
      // ignore
    }
  }
}

function handleSignalingMessage(client, msg) {
  const type = String(msg.type || "");

  if (type === "ping_rtt") {
    const ts = Number.isFinite(Number(msg.ts)) ? Number(msg.ts) : 0;
    client.sendJson({ type: "pong_rtt", ts });
    return;
  }

  if (type === "create_room") {
    handleClientDisconnect(client);
    if (rooms.size >= MAX_ROOMS) {
      client.sendJson({ type: "error", message: "Servidor temporariamente lotado de salas. Tente novamente em instantes." });
      return;
    }
    const rawMax = Number(msg.max_clients);
    if (msg.max_clients !== undefined && (!Number.isFinite(rawMax) || rawMax < 1)) {
      client.sendJson({ type: "error", message: "Configuração inválida de capacidade da sala." });
      return;
    }
    const maxClients = Number.isFinite(rawMax)
      ? Math.max(1, Math.min(MAX_CLIENTS_LIMIT, Math.trunc(rawMax)))
      : MAX_CLIENTS_LIMIT;
    const code = generateRoomCode();
    const hostName = sanitizeLogStr(msg.name || "Anfitrião").slice(0, 22) || "Anfitrião";
    client.roomCode = code;
    client.peerId = 1;
    client.isHost = true;
    client.name = hostName;
    client.reconnectToken = "";
    rooms.set(code, {
      code,
      host: client,
      hostName,
      maxClients,
      nextPeerId: 2,
      locked: false,
      clients: new Map(),
      disconnectedTokens: new Map()
    });
    logInfo("SALA +", `${code} criada por ${hostName} (até ${maxClients + 1} estanceiros)`);
    client.sendJson({ type: "room_created", room_code: code, peer_id: 1, relay_supported: true });
    return;
  }

  if (type === "join_room") {
    handleClientDisconnect(client);
    const code = String(msg.room_code || "").replace(/[^A-Za-z0-9]/g, "").toUpperCase();
    const guestName = sanitizeLogStr(msg.name || "Estanceiro").slice(0, 22) || "Estanceiro";
    const room = rooms.get(code);
    if (!room) {
      client.sendJson({ type: "error", message: `Sala '${code}' não encontrada. Confira o código com o Host.` });
      return;
    }
    if (room.locked) {
      client.sendJson({ type: "error", message: `A partida na sala ${code} já está em andamento.` });
      return;
    }
    if (room.clients.size >= room.maxClients) {
      client.sendJson({ type: "error", message: `A sala ${code} já atingiu o limite máximo de ${room.maxClients + 1} estanceiros.` });
      return;
    }
    const peerId = room.nextPeerId++;
    const reconnectToken = crypto.randomBytes(16).toString("hex");
    client.roomCode = code;
    client.peerId = peerId;
    client.isHost = false;
    client.name = guestName;
    client.reconnectToken = reconnectToken;
    room.clients.set(peerId, { ws: client, name: guestName, token: reconnectToken });

    logInfo("PEER +", `${guestName} (peer ${peerId}) entrou na sala ${code} (${room.clients.size + 1}/${room.maxClients + 1})`);
    client.sendJson({
      type: "room_joined",
      room_code: code,
      peer_id: peerId,
      reconnect_token: reconnectToken,
      host_name: room.hostName,
      relay_supported: true
    });
    room.host.sendJson({
      type: "peer_joined",
      peer_id: peerId,
      name: guestName,
      relay_supported: true
    });
    return;
  }

  if (type === "reconnect_room") {
    handleClientDisconnect(client);
    const code = String(msg.room_code || "").replace(/[^A-Za-z0-9]/g, "").toUpperCase();
    const token = String(msg.reconnect_token || "").trim();
    const room = rooms.get(code);
    if (!room || !token) {
      client.sendJson({ type: "error", message: "Sessão anterior expirada ou sala encerrada." });
      return;
    }
    const reservation = room.disconnectedTokens.get(token);
    if (!reservation) {
      client.sendJson({ type: "error", message: "Token de reconexão inválido ou expirado." });
      return;
    }
    if (Date.now() - reservation.disconnectedAt > RECONNECT_GRACE_MS) {
      room.disconnectedTokens.delete(token);
      client.sendJson({ type: "error", message: "Tempo máximo de reconexão expirado (5 min)." });
      return;
    }
    if (room.clients.has(reservation.peerId)) {
      client.sendJson({ type: "error", message: "Assento já reconectado em outra sessão." });
      return;
    }

    room.disconnectedTokens.delete(token);
    const peerId = reservation.peerId;
    const guestName = sanitizeLogStr(msg.name || reservation.name).slice(0, 22) || reservation.name;
    client.roomCode = code;
    client.peerId = peerId;
    client.isHost = false;
    client.name = guestName;
    client.reconnectToken = token;
    room.clients.set(peerId, { ws: client, name: guestName, token });

    logInfo("PEER REJOIN", `${guestName} (peer ${peerId}) reconectou na sala ${code}`);
    client.sendJson({
      type: "room_rejoined",
      room_code: code,
      peer_id: peerId,
      reconnect_token: token,
      host_name: room.hostName,
      relay_supported: true
    });
    room.host.sendJson({
      type: "peer_rejoined",
      peer_id: peerId,
      name: guestName
    });
    return;
  }

  if (type === "lock_room") {
    if (!client.isHost || !client.roomCode) return;
    const room = rooms.get(client.roomCode);
    if (!room) return;
    room.locked = Boolean(msg.locked);
    if (!room.locked) {
      room.disconnectedTokens.clear();
    }
    logInfo("SALA LOCK", `${room.code} locked=${room.locked}`);
    return;
  }

  if (type === "relay") {
    const room = rooms.get(client.roomCode);
    if (!room) return;
    const kind = String(msg.kind || "");
    if (!ALLOWED_RELAY_KINDS.has(kind)) return;

    const rawSession = Number(msg.session_id);
    const rawPawn = Number(msg.pawn_idx);
    const rawColor = Number(msg.color_idx);
    const relayed = {
      type: "relay",
      from_id: client.peerId,
      kind,
      session_id: Number.isFinite(rawSession) ? Math.trunc(rawSession) : 0,
      b64: typeof msg.b64 === "string" ? msg.b64 : "",
      name: typeof msg.name === "string" ? msg.name.trim().slice(0, 22) : "",
      pawn_idx: Number.isFinite(rawPawn) ? Math.trunc(rawPawn) : -1,
      color_idx: Number.isFinite(rawColor) ? Math.trunc(rawColor) : -1
    };

    if (!client.isHost) {
      room.host.sendJson(relayed);
      return;
    }
    const targetId = Number.isFinite(Number(msg.target_id)) ? Math.trunc(Number(msg.target_id)) : 0;
    if (targetId >= 2) {
      const entry = room.clients.get(targetId);
      if (entry) entry.ws.sendJson(relayed);
      return;
    }
    for (const entry of room.clients.values()) {
      entry.ws.sendJson(relayed);
    }
  }
}

function handleClientDisconnect(client) {
  if (!client.roomCode) return;
  const code = client.roomCode;
  const room = rooms.get(code);
  client.roomCode = "";
  if (!room) return;

  if (client.isHost) {
    logInfo("SALA -", `${code} encerrada (Host desconectou)`);
    for (const entry of room.clients.values()) {
      entry.ws.sendJson({ type: "host_left", reason: "O Host encerrou a sala de sinalização." });
      entry.ws.roomCode = "";
    }
    rooms.delete(code);
  } else if (room.clients.has(client.peerId)) {
    const entry = room.clients.get(client.peerId);
    room.clients.delete(client.peerId);
    if (room.locked && entry && entry.token) {
      room.disconnectedTokens.set(entry.token, {
        peerId: client.peerId,
        name: entry.name,
        disconnectedAt: Date.now()
      });
    }
    logInfo("PEER -", `peer ${client.peerId} saiu da sala ${code}`);
    room.host.sendJson({ type: "peer_left", peer_id: client.peerId });
  }
}

export function createSignalingServer() {
  const srv = http.createServer((req, res) => {
    const reqPath = String(req.url || "/").split("?")[0];
    if (reqPath === "/health") {
      const payload = JSON.stringify({
        ok: true,
        service: "magnata-do-pampa-signaling",
        active_rooms: rooms.size,
        active_clients: activeClients.size,
        relay: true
      });
      res.writeHead(200, {
        "Content-Type": "application/json; charset=utf-8",
        "Access-Control-Allow-Origin": "*",
        "Access-Control-Allow-Methods": "GET, HEAD, OPTIONS"
      });
      if (req.method === "HEAD") {
        res.end();
      } else {
        res.end(payload);
      }
      return;
    }
    res.writeHead(200, {
      "Content-Type": "text/plain; charset=utf-8",
      "Access-Control-Allow-Origin": "*"
    });
    res.end("Magnata do Pampa Web Multiplayer Relay Server (WebSocket)\n");
  });

  srv.keepAliveTimeout = 65000;
  srv.headersTimeout = 66000;

  srv.on("upgrade", (req, socket) => {
    socket.on("error", () => {});
    if (activeClients.size >= MAX_ACTIVE_CLIENTS) {
      socket.destroy();
      return;
    }
    const upgradeHdr = String(req.headers["upgrade"] || "").toLowerCase();
    const key = req.headers["sec-websocket-key"];
    if (upgradeHdr !== "websocket" || !key || typeof key !== "string") {
      socket.destroy();
      return;
    }
    const accept = crypto.createHash("sha1").update(key + WS_GUID).digest("base64");
    const headers = [
      "HTTP/1.1 101 Switching Protocols",
      "Upgrade: websocket",
      "Connection: Upgrade",
      `Sec-WebSocket-Accept: ${accept}`,
      "\r\n"
    ];
    try {
      socket.write(headers.join("\r\n"));
      new WsClient(socket);
    } catch {
      socket.destroy();
    }
  });

  return srv;
}

const isMainEntry = process.argv[1] && import.meta.url.endsWith(process.argv[1].replace(/\\/g, "/").split("/").pop() || "");
if (isMainEntry) {
  const server = createSignalingServer();

  const heartbeatTimer = setInterval(() => {
    const now = Date.now();
    for (const client of Array.from(activeClients)) {
      if (!client.isAlive) {
        logInfo("HEARTBEAT", `Timeout de Pong para peer ${client.peerId || 0} (sala ${client.roomCode || "-"})`);
        client._handleClose();
        continue;
      }
      client.isAlive = false;
      client.sendPing();
    }
    for (const room of rooms.values()) {
      for (const [tok, resv] of room.disconnectedTokens.entries()) {
        if (now - resv.disconnectedAt > RECONNECT_GRACE_MS) {
          room.disconnectedTokens.delete(tok);
        }
      }
    }
  }, HEARTBEAT_INTERVAL_MS);
  heartbeatTimer.unref();

  const shutdown = (sig) => {
    logInfo("SHUTDOWN", `Encerrando servidor por ${sig}...`);
    clearInterval(heartbeatTimer);
    for (const client of Array.from(activeClients)) {
      client.close();
    }
    server.close(() => process.exit(0));
    setTimeout(() => process.exit(0), 1500).unref();
  };

  process.on("SIGTERM", () => shutdown("SIGTERM"));
  process.on("SIGINT", () => shutdown("SIGINT"));

  server.listen(PORT, HOST, () => {
    logInfo("READY", `Magnata do Pampa — Relay WebSocket ativo em ws://${HOST}:${PORT} (health: /health)`);
  });
}
