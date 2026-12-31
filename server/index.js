import http from 'node:http';
import os from 'node:os';
import { WebSocketServer } from 'ws';
import { RoomManager, sendTo } from './roomManager.js';

const PORT = Number(process.env.PORT) || 3006;
const HEARTBEAT_INTERVAL_MS = 30000;

const server = http.createServer((req, res) => {
  if (req.url === '/' || req.url === '/health') {
    res.writeHead(200, {
      'Content-Type': 'application/json',
      'Access-Control-Allow-Origin': '*'
    });
    res.end(
      JSON.stringify({
        status: 'ok',
        service: 'another-battle-ws',
        version: '2.2',
        features: ['FLARE', 'TRAPPER', 'TURN_TIMEOUT', 'QUICK_CHAT', 'PHANTOM_LOSE_TURN'],
        activeRooms: roomManager.activeRoomCount,
        publicRooms: roomManager.getPublicRoomList().length,
        clients: wss.clients.size
      })
    );
    return;
  }
  res.writeHead(404);
  res.end('Not found');
});

const wss = new WebSocketServer({ server });
const roomManager = new RoomManager({
  getClients: () => wss.clients,
  send: sendTo
});

const MESSAGE_HANDLERS = {
  PING: (ws) => sendTo(ws, 'PONG', {}),
  LIST_ROOMS: (ws) => roomManager.sendRoomList(ws),
  CREATE_ROOM: (ws, payload) => roomManager.createRoom(ws, payload),
  JOIN_ROOM: (ws, payload) => roomManager.joinRoom(ws, payload),
  LEAVE_ROOM: (ws) => roomManager.leaveRoom(ws),
  QUICK_MATCH: (ws, payload) => roomManager.quickMatch(ws, payload),
  CANCEL_QUICK_MATCH: (ws) => roomManager.cancelQuickMatch(ws),
  START_MATCH: (ws) => roomManager.startMatch(ws),
  SELECT_MAP: (ws, payload) => roomManager.selectMap(ws, payload),
  SELECT_COMMANDER: (ws, payload) => roomManager.selectCommander(ws, payload),
  SUBMIT_FLEET: (ws, payload) => roomManager.submitFleet(ws, payload),
  USE_SKILL: (ws, payload) => roomManager.useSkill(ws, payload),
  FIRE_SHOT: (ws, payload) => roomManager.fireShot(ws, payload),
  QUICK_CHAT: (ws, payload) => roomManager.quickChat(ws, payload),
  TURN_TIMEOUT: (ws) => roomManager.clientTurnTimeout(ws),
  REQUEST_REMATCH: (ws) => roomManager.requestRematch(ws)
};

// Keep WebSocket connections alive behind cloud proxies (Render/Cloudflare/Railway).
// Allow 2 missed intervals (~60s) so background browser tabs don't drop rooms prematurely.
const heartbeat = setInterval(() => {
  for (const client of wss.clients) {
    if (client.missedPongs >= 2) {
      client.terminate();
      continue;
    }
    client.missedPongs = (client.missedPongs || 0) + 1;
    try {
      client.ping();
    } catch {
      // ignore socket errors during ping
    }
  }
}, HEARTBEAT_INTERVAL_MS);

wss.on('close', () => clearInterval(heartbeat));

wss.on('connection', (ws, req) => {
  // Disable Nagle's algorithm so small tactical JSON frames flush immediately
  if (req?.socket && typeof req.socket.setNoDelay === 'function') {
    req.socket.setNoDelay(true);
  }
  ws.missedPongs = 0;
  ws.roomCode = null;
  ws.playerIndex = -1;

  ws.on('pong', () => {
    ws.missedPongs = 0;
  });

  // Immediately push current waiting rooms to newly connected lobby client
  roomManager.sendRoomList(ws);

  ws.on('message', (raw) => {
    let msg;
    try {
      msg = JSON.parse(raw.toString());
    } catch {
      return;
    }

    ws.missedPongs = 0;
    const handler = MESSAGE_HANDLERS[msg?.type];
    if (handler) {
      handler(ws, msg.payload || {});
    }
  });

  ws.on('close', () => {
    roomManager.handleDisconnect(ws);
  });
});

server.listen(PORT, '0.0.0.0', () => {
  console.log(`[AnotherBattle WS Server] Local:  ws://127.0.0.1:${PORT}`);
  const nets = os.networkInterfaces();
  for (const name of Object.keys(nets)) {
    for (const net of nets[name] || []) {
      if (net.family === 'IPv4' && !net.internal) {
        console.log(`[AnotherBattle WS Server] LAN:    ws://${net.address}:${PORT}`);
      }
    }
  }
});
