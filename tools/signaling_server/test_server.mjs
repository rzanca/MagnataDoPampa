#!/usr/bin/env node
/**
 * Testes automatizados de contrato e segurança do servidor WSS Relay (server.mjs).
 */
import assert from "node:assert/strict";
import net from "node:net";
import crypto from "node:crypto";
import { createSignalingServer } from "./server.mjs";

function connectWs(port) {
  return new Promise((resolve, reject) => {
    const key = crypto.randomBytes(16).toString("base64");
    const socket = net.createConnection({ port, host: "127.0.0.1" }, () => {
      socket.write(
        `GET / HTTP/1.1\r\nHost: 127.0.0.1:${port}\r\nUpgrade: websocket\r\nConnection: Upgrade\r\nSec-WebSocket-Key: ${key}\r\nSec-WebSocket-Version: 13\r\n\r\n`
      );
    });
    let upgraded = false;
    let buf = Buffer.alloc(0);
    const queue = [];
    let waiter = null;

    const emitMsg = (msg) => {
      if (waiter) {
        const w = waiter;
        waiter = null;
        w(msg);
      } else {
        queue.push(msg);
      }
    };

    socket.on("data", (chunk) => {
      buf = Buffer.concat([buf, chunk]);
      if (!upgraded) {
        const idx = buf.indexOf("\r\n\r\n");
        if (idx === -1) return;
        const hdr = buf.subarray(0, idx).toString("utf8");
        if (!hdr.includes("101 Switching Protocols")) {
          reject(new Error("Upgrade failed: " + hdr));
          return;
        }
        buf = buf.subarray(idx + 4);
        upgraded = true;
        resolve(api);
      }
      while (buf.length >= 2) {
        const opcode = buf[0] & 0x0f;
        let len = buf[1] & 0x7f;
        let off = 2;
        if (len === 126) {
          if (buf.length < 4) break;
          len = buf.readUInt16BE(2);
          off = 4;
        } else if (len === 127) {
          if (buf.length < 10) break;
          len = Number(buf.readBigUInt64BE(2));
          off = 10;
        }
        if (buf.length < off + len) break;
        const payload = buf.subarray(off, off + len);
        buf = buf.subarray(off + len);
        if (opcode === 0x1) {
          emitMsg(JSON.parse(payload.toString("utf8")));
        }
      }
    });
    socket.on("error", reject);

    const api = {
      send(obj) {
        const data = Buffer.from(JSON.stringify(obj), "utf8");
        const mask = crypto.randomBytes(4);
        let hdr;
        if (data.length < 126) {
          hdr = Buffer.alloc(2);
          hdr[0] = 0x81;
          hdr[1] = 0x80 | data.length;
        } else {
          hdr = Buffer.alloc(4);
          hdr[0] = 0x81;
          hdr[1] = 0x80 | 126;
          hdr.writeUInt16BE(data.length, 2);
        }
        const masked = Buffer.alloc(data.length);
        for (let i = 0; i < data.length; i++) masked[i] = data[i] ^ mask[i % 4];
        socket.write(Buffer.concat([hdr, mask, masked]));
      },
      nextMsg(timeoutMs = 3000) {
        if (queue.length > 0) return Promise.resolve(queue.shift());
        return new Promise((res, rej) => {
          const t = setTimeout(() => rej(new Error("Timeout waiting WS message")), timeoutMs);
          waiter = (m) => {
            clearTimeout(t);
            res(m);
          };
        });
      },
      close() {
        try {
          const hdr = Buffer.alloc(6);
          hdr[0] = 0x88;
          hdr[1] = 0x80;
          crypto.randomBytes(4).copy(hdr, 2);
          socket.write(hdr);
          socket.end();
        } catch {
          socket.destroy();
        }
      }
    };
  });
}

async function runTests() {
  const srv = createSignalingServer();
  await new Promise((r) => srv.listen(0, "127.0.0.1", r));
  const port = srv.address().port;

  try {
    // 1. Health endpoint + CORS + HEAD
    const healthRes = await fetch(`http://127.0.0.1:${port}/health?ping=1`);
    assert.equal(healthRes.status, 200);
    assert.equal(healthRes.headers.get("access-control-allow-origin"), "*");
    const healthJson = await healthRes.json();
    assert.equal(healthJson.ok, true);
    assert.equal(healthJson.relay, true);

    // 2. Reject invalid max_clients ("abc" / NaN)
    const badHost = await connectWs(port);
    badHost.send({ type: "create_room", name: "Tester", max_clients: "abc" });
    const badRes = await badHost.nextMsg();
    assert.equal(badRes.type, "error");
    badHost.close();

    // 3. Create room + Join room + Relay + Ping RTT
    const host = await connectWs(port);
    host.send({ type: "create_room", name: "Anfitriao", max_clients: 2 });
    const created = await host.nextMsg();
    assert.equal(created.type, "room_created");
    assert.equal(created.peer_id, 1);
    const code = created.room_code;
    assert.equal(code.length, 6);

    const guest1 = await connectWs(port);
    guest1.send({ type: "join_room", room_code: code, name: "Gauchinho" });
    const joined1 = await guest1.nextMsg();
    assert.equal(joined1.type, "room_joined");
    assert.equal(joined1.peer_id, 2);
    assert.ok(joined1.reconnect_token && joined1.reconnect_token.length >= 16);
    const hostNotif1 = await host.nextMsg();
    assert.equal(hostNotif1.type, "peer_joined");
    assert.equal(hostNotif1.peer_id, 2);

    // Ping RTT
    guest1.send({ type: "ping_rtt", ts: 123456 });
    const pong = await guest1.nextMsg();
    assert.equal(pong.type, "pong_rtt");
    assert.equal(pong.ts, 123456);

    // Relay reaction
    guest1.send({ type: "relay", kind: "reaction", b64: "YmFo", session_id: 1 });
    const relayed = await host.nextMsg();
    assert.equal(relayed.type, "relay");
    assert.equal(relayed.kind, "reaction");
    assert.equal(relayed.from_id, 2);

    // 4. Lock room blocks late join
    host.send({ type: "lock_room", locked: true });
    await new Promise((r) => setTimeout(r, 30));
    const lateGuest = await connectWs(port);
    lateGuest.send({ type: "join_room", room_code: code, name: "Atrasado" });
    const lateErr = await lateGuest.nextMsg();
    assert.equal(lateErr.type, "error");
    lateGuest.close();

    // 5. Disconnect guest1 -> host gets peer_left -> guest1 reconnects via reconnect_room
    guest1.close();
    const leftMsg = await host.nextMsg();
    assert.equal(leftMsg.type, "peer_left");
    assert.equal(leftMsg.peer_id, 2);

    const guest1Re = await connectWs(port);
    guest1Re.send({
      type: "reconnect_room",
      room_code: code,
      reconnect_token: joined1.reconnect_token,
      name: "Gauchinho"
    });
    const reJoined = await guest1Re.nextMsg();
    assert.equal(reJoined.type, "room_rejoined");
    assert.equal(reJoined.peer_id, 2);
    const hostRejoined = await host.nextMsg();
    assert.equal(hostRejoined.type, "peer_rejoined");
    assert.equal(hostRejoined.peer_id, 2);

    guest1Re.close();
    host.close();
    console.log("ALL SIGNALING SERVER TESTS PASSED");
  } finally {
    srv.closeAllConnections?.();
    srv.close();
  }
}

runTests().catch((err) => {
  console.error(err);
  process.exit(1);
});
