import http from 'node:http';
import os from 'node:os';
import { WebSocketServer } from 'ws';
import { resolveFireShot } from '../src/shared/AmmoSystem.js';
import {
  useEvacuatorSkill,
  useSonarSkill,
  useFogSkill,
  useFlareSkill,
  applyPlannedTrapsToEnemy
} from '../src/shared/CommanderSkills.js';

const PORT = Number(process.env.PORT) || 3006;
const SERVER_TURN_SAFETY_MS = 18500;
const rooms = new Map();

function clearRoomTurnTimer(room) {
  if (room && room.turnTimer) {
    clearTimeout(room.turnTimer);
    room.turnTimer = null;
  }
}

function handleRoomTurnTimeout(room, timedOutIdx) {
  if (!room || room.phase !== 'BATTLE') return;
  if (room.currentTurn !== timedOutIdx) return;
  clearRoomTurnTimer(room);

  const timedOutPlayer = room.players[timedOutIdx];
  if (timedOutPlayer && timedOutPlayer.board && timedOutPlayer.board.fogTurnsRemaining > 0) {
    timedOutPlayer.board.fogTurnsRemaining = Math.max(0, timedOutPlayer.board.fogTurnsRemaining - 1);
  }

  room.currentTurn = timedOutIdx === 0 ? 1 : 0;
  broadcastRoom(room, 'TURN_TIMEOUT', (idx) => {
    const myBoard = room.players[idx].board;
    const enemyBoard = room.players[idx === 0 ? 1 : 0].board;
    return {
      timedOutPlayerIndex: timedOutIdx,
      currentTurn: room.currentTurn,
      myBoard: compactOwnBoardForOwner(myBoard),
      enemyBoard: sanitizeEnemyBoardForViewer(enemyBoard)
    };
  });
  scheduleRoomTurnTimer(room);
}

function scheduleRoomTurnTimer(room, extraMs = 0) {
  clearRoomTurnTimer(room);
  if (!room || room.phase !== 'BATTLE') return;
  const expectedTurn = room.currentTurn;
  room.turnTimer = setTimeout(() => {
    handleRoomTurnTimeout(room, expectedTurn);
  }, SERVER_TURN_SAFETY_MS + extraMs);
}

const server = http.createServer((req, res) => {
  if (req.url === '/' || req.url === '/health') {
    res.writeHead(200, {
      'Content-Type': 'application/json',
      'Access-Control-Allow-Origin': '*'
    });
    res.end(JSON.stringify({
      status: 'ok',
      service: 'another-battle-ws',
      version: '2.2',
      features: ['FLARE', 'TRAPPER', 'TURN_TIMEOUT', 'QUICK_CHAT', 'PHANTOM_LOSE_TURN'],
      activeRooms: rooms.size,
      publicRooms: getPublicRoomList().length,
      clients: wss.clients.size
    }));
    return;
  }
  res.writeHead(404);
  res.end('Not found');
});

const wss = new WebSocketServer({ server });

// Keep WebSocket connections alive behind cloud proxies (Render/Cloudflare/Railway)
// Allow 2 missed intervals (~60s) so background browser tabs don't have their room killed prematurely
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
      // ignore
    }
  }
}, 30000);

wss.on('close', () => clearInterval(heartbeat));

function generateRoomCode() {
  const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  let code = '';
  do {
    code = '';
    for (let i = 0; i < 4; i++) {
      code += chars.charAt(Math.floor(Math.random() * chars.length));
    }
  } while (rooms.has(code));
  return code;
}

function sendTo(ws, type, payload = {}) {
  if (ws && ws.readyState === 1) {
    ws.send(JSON.stringify({ type, payload }));
  }
}

function broadcastRoom(room, type, payloadBuilder) {
  room.players.forEach((p, idx) => {
    if (p && p.ws) {
      const data = typeof payloadBuilder === 'function' ? payloadBuilder(idx) : payloadBuilder;
      sendTo(p.ws, type, data);
    }
  });
}

function getPublicRoomList() {
  const list = [];
  for (const [code, r] of rooms.entries()) {
    if (r.phase === 'LOBBY' && r.players[0] && r.players[0].ws.readyState !== 1) {
      rooms.delete(code);
      continue;
    }
    if (!r.isQuickMatch && r.phase === 'LOBBY' && r.players[0] && !r.players[1]) {
      list.push({
        roomCode: r.code,
        roomName: r.roomName || `Phòng ${r.code}`,
        hostName: r.players[0].name || 'Chỉ Huy 1',
        hasPassword: Boolean(r.password),
        playersCount: 1
      });
    }
  }
  return list;
}

function broadcastRoomList() {
  const roomsPayload = { rooms: getPublicRoomList() };
  for (const client of wss.clients) {
    if (client.readyState === 1 && !client.roomCode) {
      sendTo(client, 'ROOM_LIST', roomsPayload);
    }
  }
}

function compactCell(cell, includeOwnerFields) {
  const out = {};
  if (cell.isShot) out.isShot = true;
  if (cell.isHit) out.isHit = true;
  if (cell.sonarDetected) out.sonarDetected = true;
  if (cell.sonarScanned) out.sonarScanned = true;
  if (includeOwnerFields) {
    if (cell.unitId) out.unitId = cell.unitId;
    if (cell.hiddenHit) out.hiddenHit = true;
  } else {
    if (cell.trapArmed) out.trapArmed = true;
    if (cell.trapTriggered) out.trapTriggered = true;
  }
  return out;
}

/**
 * Compacts owner's own board for network transmission (omits default false/null fields and enemy traps)
 */
function compactOwnBoardForOwner(myBoard) {
  return {
    commanderId: myBoard.commanderId,
    cells: myBoard.cells.map((row) => row.map((cell) => compactCell(cell, true))),
    units: myBoard.units,
    ammo: myBoard.ammo,
    skillUsed: myBoard.skillUsed,
    fogTurnsRemaining: myBoard.fogTurnsRemaining
  };
}

/**
 * Sanitizes & compacts enemy board for Fog of War before sending to client:
 * - Only reveals unit positions if unit isSunk === true
 * - If Phantom decoy has < 3 hits, hides that it is a decoy so hits look like real ship hits
 * - Omits default false/null cell fields (~85% smaller JSON payload)
 */
function sanitizeEnemyBoardForViewer(enemyBoard) {
  const safeCells = enemyBoard.cells.map((row) =>
    row.map((cell) => compactCell(cell, false))
  );

  const safeUnits = enemyBoard.units.map((u) => {
    if (u.isSunk) {
      return { ...u };
    }
    return {
      id: u.id,
      name: u.isDecoy ? 'Tàu Bí Ẩn' : u.name,
      shortName: u.isDecoy ? '???' : u.shortName,
      size: u.size,
      isDecoy: false, // Hide decoy status until sunk!
      placed: true,
      cells: [],
      hitCells: (u.hitCells || []).map((_, i) => `hidden_${i}`),
      isSunk: false,
      decoyRevealed: false
    };
  });

  return {
    commanderId: enemyBoard.commanderId,
    cells: safeCells,
    units: safeUnits,
    ammo: enemyBoard.ammo,
    skillUsed: enemyBoard.skillUsed,
    fogTurnsRemaining: enemyBoard.fogTurnsRemaining
  };
}

wss.on('connection', (ws, req) => {
  // Disable Nagle's algorithm so small tactical JSON frames flush immediately
  if (req && req.socket && typeof req.socket.setNoDelay === 'function') {
    req.socket.setNoDelay(true);
  }
  ws.missedPongs = 0;
  ws.on('pong', () => {
    ws.missedPongs = 0;
  });
  ws.roomCode = null;
  ws.playerIndex = -1;

  // Immediately push current waiting rooms to newly connected lobby client
  sendTo(ws, 'ROOM_LIST', { rooms: getPublicRoomList() });

  ws.on('message', (raw) => {
    let msg;
    try {
      msg = JSON.parse(raw.toString());
    } catch {
      return;
    }

    ws.missedPongs = 0;
    const { type, payload = {} } = msg;

    if (type === 'PING') {
      sendTo(ws, 'PONG', {});
      return;
    }

    if (type === 'LIST_ROOMS') {
      sendTo(ws, 'ROOM_LIST', { rooms: getPublicRoomList() });
    } else if (type === 'CREATE_ROOM') {
      // Clean up any stale previous room owned by this socket before creating a new one
      if (ws.roomCode && rooms.has(ws.roomCode)) {
        const prev = rooms.get(ws.roomCode);
        if (prev.phase === 'LOBBY' && !prev.players[1]) {
          rooms.delete(ws.roomCode);
        }
        ws.roomCode = null;
        ws.playerIndex = -1;
      }
      const code = generateRoomCode();
      const hostName = String(payload.playerName || 'Chỉ Huy 1').trim() || 'Chỉ Huy 1';
      const roomName = String(payload.roomName || '').trim() || `Phòng của ${hostName}`;
      const password = String(payload.password || '').trim();
      const room = {
        code,
        roomName,
        password,
        isQuickMatch: false,
        phase: 'LOBBY',
        currentTurn: 0,
        players: [
          {
            ws,
            name: hostName,
            commanderId: null,
            board: null,
            ready: false
          },
          null
        ]
      };
      rooms.set(code, room);
      ws.roomCode = code;
      ws.playerIndex = 0;

      sendTo(ws, 'ROOM_CREATED', {
        roomCode: code,
        roomName,
        hasPassword: Boolean(password),
        playerIndex: 0,
        isHost: true
      });
      broadcastRoom(room, 'ROOM_UPDATED', (idx) => ({
        roomCode: code,
        roomName,
        hasPassword: Boolean(password),
        playerIndex: idx,
        isHost: idx === 0,
        playersCount: room.players.filter(Boolean).length,
        players: room.players.map((p) => (p ? { name: p.name } : null))
      }));
      broadcastRoomList();
    } else if (type === 'JOIN_ROOM') {
      const code = String(payload.roomCode || '').trim().toUpperCase();
      const room = rooms.get(code);
      if (!room) {
        sendTo(ws, 'ROOM_ERROR', { message: `Không tìm thấy phòng [${code}]!` });
        sendTo(ws, 'ROOM_LIST', { rooms: getPublicRoomList() });
        return;
      }
      if (room.players[1] !== null || room.phase !== 'LOBBY') {
        sendTo(ws, 'ROOM_ERROR', { message: `Phòng [${code}] đã đầy hoặc đang trong trận!` });
        sendTo(ws, 'ROOM_LIST', { rooms: getPublicRoomList() });
        return;
      }
      if (room.password && String(payload.password || '').trim() !== room.password) {
        sendTo(ws, 'ROOM_ERROR', { message: 'Mật khẩu phòng không chính xác!' });
        return;
      }

      room.players[1] = {
        ws,
        name: String(payload.playerName || 'Chỉ Huy 2').trim() || 'Chỉ Huy 2',
        commanderId: null,
        board: null,
        ready: false
      };
      ws.roomCode = code;
      ws.playerIndex = 1;

      sendTo(ws, 'ROOM_JOINED', {
        roomCode: code,
        roomName: room.roomName,
        hasPassword: Boolean(room.password),
        playerIndex: 1,
        isHost: false
      });
      broadcastRoom(room, 'ROOM_UPDATED', (idx) => ({
        roomCode: code,
        roomName: room.roomName,
        hasPassword: Boolean(room.password),
        playerIndex: idx,
        isHost: idx === 0,
        playersCount: 2,
        players: room.players.map((p) => (p ? { name: p.name } : null))
      }));
      broadcastRoomList();
    } else if (type === 'LEAVE_ROOM') {
      if (ws.roomCode && rooms.has(ws.roomCode)) {
        const room = rooms.get(ws.roomCode);
        const oppIdx = ws.playerIndex === 0 ? 1 : 0;
        const opp = room.players[oppIdx];
        if (ws.playerIndex === 0) {
          // Host left -> dissolve room and notify guest
          if (opp && opp.ws) {
            opp.ws.roomCode = null;
            opp.ws.playerIndex = -1;
            sendTo(opp.ws, 'OPPONENT_LEFT', { message: 'Chủ phòng đã đóng phòng.' });
          }
          rooms.delete(ws.roomCode);
        } else {
          // Guest left -> return room to 1/2 open state
          room.players[1] = null;
          if (opp && opp.ws) {
            broadcastRoom(room, 'ROOM_UPDATED', (idx) => ({
              roomCode: room.code,
              roomName: room.roomName,
              hasPassword: Boolean(room.password),
              playerIndex: idx,
              isHost: idx === 0,
              playersCount: 1,
              players: room.players.map((p) => (p ? { name: p.name } : null))
            }));
          }
        }
        ws.roomCode = null;
        ws.playerIndex = -1;
      }
      sendTo(ws, 'ROOM_LEFT', {});
      broadcastRoomList();
    } else if (type === 'QUICK_MATCH') {
      // Remove any previous waiting quick-match room owned by this socket
      if (ws.roomCode && rooms.has(ws.roomCode)) {
        const prev = rooms.get(ws.roomCode);
        if (prev.isQuickMatch && prev.phase === 'LOBBY' && !prev.players[1]) {
          rooms.delete(ws.roomCode);
        }
        ws.roomCode = null;
        ws.playerIndex = -1;
      }

      // Clean up any stale/dead waiting rooms first
      for (const [rCode, r] of rooms.entries()) {
        if (r.phase === 'LOBBY' && r.players[0] && r.players[0].ws.readyState !== 1) {
          rooms.delete(rCode);
        }
      }

      // 1. Prefer another waiting Quick Match player; 2. Fallback to any open LOBBY room
      let openRoom = null;
      for (const r of rooms.values()) {
        if (r.isQuickMatch && r.phase === 'LOBBY' && r.players[0] && !r.players[1] && r.players[0].ws !== ws && r.players[0].ws.readyState === 1) {
          openRoom = r;
          break;
        }
      }
      if (!openRoom) {
        for (const r of rooms.values()) {
          if (!r.password && r.phase === 'LOBBY' && r.players[0] && !r.players[1] && r.players[0].ws !== ws && r.players[0].ws.readyState === 1) {
            openRoom = r;
            break;
          }
        }
      }

      if (openRoom) {
        openRoom.players[1] = {
          ws,
          name: payload.playerName || 'Chỉ Huy 2',
          commanderId: null,
          board: null,
          ready: false
        };
        ws.roomCode = openRoom.code;
        ws.playerIndex = 1;
        // Auto-start match immediately without requiring room code or manual Start button
        openRoom.phase = 'COMMANDER_SELECT';
        broadcastRoom(openRoom, 'MATCH_STARTED', (idx) => ({
          roomCode: openRoom.code,
          playerIndex: idx,
          isQuickMatch: true,
          players: openRoom.players.map((p) => (p ? { name: p.name } : null))
        }));
      } else {
        const code = generateRoomCode();
        const room = {
          code,
          isQuickMatch: true,
          phase: 'LOBBY',
          currentTurn: 0,
          players: [
            {
              ws,
              name: payload.playerName || 'Chỉ Huy 1',
              commanderId: null,
              board: null,
              ready: false
            },
            null
          ]
        };
        rooms.set(code, room);
        ws.roomCode = code;
        ws.playerIndex = 0;
        sendTo(ws, 'QUICK_MATCH_WAITING', {
          playerIndex: 0
        });
      }
    } else if (type === 'CANCEL_QUICK_MATCH') {
      if (ws.roomCode && rooms.has(ws.roomCode)) {
        const room = rooms.get(ws.roomCode);
        if (room.isQuickMatch && room.phase === 'LOBBY' && !room.players[1]) {
          rooms.delete(ws.roomCode);
        }
        ws.roomCode = null;
        ws.playerIndex = -1;
      }
      sendTo(ws, 'QUICK_MATCH_CANCELLED', {});
    } else if (type === 'START_MATCH') {
      const room = rooms.get(ws.roomCode);
      if (!room || !room.players[0] || !room.players[1]) {
        sendTo(ws, 'ROOM_ERROR', { message: 'Cần đủ 2 người chơi trong phòng để bắt đầu!' });
        return;
      }
      room.phase = 'COMMANDER_SELECT';
      broadcastRoom(room, 'MATCH_STARTED', (idx) => ({
        roomCode: room.code,
        playerIndex: idx
      }));
    } else if (type === 'SELECT_COMMANDER') {
      const room = rooms.get(ws.roomCode);
      if (!room) return;
      const player = room.players[ws.playerIndex];
      if (!player) return;
      player.commanderId = payload.commanderId;

      const oppIdx = ws.playerIndex === 0 ? 1 : 0;
      const opp = room.players[oppIdx];
      if (opp && opp.ws) {
        sendTo(opp.ws, 'OPPONENT_COMMANDER_LOCKED', {
          commanderId: payload.commanderId
        });
      }
    } else if (type === 'SUBMIT_FLEET') {
      const room = rooms.get(ws.roomCode);
      if (!room) return;
      const player = room.players[ws.playerIndex];
      if (!player) return;

      player.board = payload.board;
      player.commanderId = payload.board.commanderId;
      player.ready = true;

      const oppIdx = ws.playerIndex === 0 ? 1 : 0;
      const opp = room.players[oppIdx];
      if (opp && opp.ws) {
        sendTo(opp.ws, 'OPPONENT_FLEET_READY', {});
      }

      if (room.players[0]?.ready && room.players[1]?.ready) {
        room.phase = 'BATTLE';
        room.currentTurn = Math.random() < 0.5 ? 0 : 1;
        applyPlannedTrapsToEnemy(room.players[0].board, room.players[1].board);
        applyPlannedTrapsToEnemy(room.players[1].board, room.players[0].board);
        broadcastRoom(room, 'BATTLE_START', (idx) => {
          const myBoard = room.players[idx].board;
          const enemyBoard = room.players[idx === 0 ? 1 : 0].board;
          return {
            playerIndex: idx,
            currentTurn: room.currentTurn,
            myBoard: compactOwnBoardForOwner(myBoard),
            enemyBoard: sanitizeEnemyBoardForViewer(enemyBoard)
          };
        });
        // Add +7000ms buffer on Turn 1 for the opening coin-toss animation
        scheduleRoomTurnTimer(room, 7000);
      }
    } else if (type === 'USE_SKILL') {
      const room = rooms.get(ws.roomCode);
      if (!room || room.phase !== 'BATTLE') return;
      if (room.currentTurn !== ws.playerIndex) return;

      const attacker = room.players[ws.playerIndex];
      const defender = room.players[ws.playerIndex === 0 ? 1 : 0];
      if (!attacker || !defender) return;

      const { skillType, params = {} } = payload;
      let res = null;
      if (skillType === 'EVACUATOR') {
        res = useEvacuatorSkill(attacker.board, params.unitId, params.x, params.y, params.orientation);
      } else if (skillType === 'SONAR') {
        res = useSonarSkill(attacker.board, defender.board, params.x, params.y);
      } else if (skillType === 'FLARE') {
        res = useFlareSkill(attacker.board, defender.board, params.x, params.y);
      } else if (skillType === 'FOG') {
        res = useFogSkill(attacker.board, defender.board);
      }

      if (res && res.valid) {
        scheduleRoomTurnTimer(room);
        broadcastRoom(room, 'SKILL_USED', (idx) => {
          const myBoard = room.players[idx].board;
          const enemyBoard = room.players[idx === 0 ? 1 : 0].board;
          // Sanitize EVACUATOR result for opponent: keep only subtle lift-off oldCells, never leak newCells/unitId!
          const safeSkillResult =
            skillType === 'EVACUATOR' && idx !== ws.playerIndex
              ? { valid: true, skill: 'EVACUATOR', oldCells: res.oldCells || [] }
              : res;
          return {
            byPlayerIndex: ws.playerIndex,
            skillResult: safeSkillResult,
            currentTurn: room.currentTurn,
            myBoard: compactOwnBoardForOwner(myBoard),
            enemyBoard: sanitizeEnemyBoardForViewer(enemyBoard)
          };
        });
      } else if (res) {
        sendTo(ws, 'ACTION_ERROR', { message: res.reason });
      } else {
        sendTo(ws, 'ACTION_ERROR', { message: `Kỹ năng không được hỗ trợ: ${String(skillType)}` });
      }
    } else if (type === 'FIRE_SHOT') {
      const room = rooms.get(ws.roomCode);
      if (!room || room.phase !== 'BATTLE') return;
      if (room.currentTurn !== ws.playerIndex) return;

      const attacker = room.players[ws.playerIndex];
      const defender = room.players[ws.playerIndex === 0 ? 1 : 0];
      if (!attacker || !defender) return;

      const shotRes = resolveFireShot(
        attacker.board,
        defender.board,
        payload.ammoType,
        payload.x,
        payload.y
      );

      if (!shotRes.valid) {
        sendTo(ws, 'ACTION_ERROR', { message: shotRes.reason });
        return;
      }

      if (!shotRes.keepTurn && !shotRes.gameOver) {
        room.currentTurn = ws.playerIndex === 0 ? 1 : 0;
      }
      if (shotRes.gameOver) {
        room.phase = 'FINISHED';
        clearRoomTurnTimer(room);
      } else {
        scheduleRoomTurnTimer(room);
      }

      broadcastRoom(room, 'SHOT_RESULT', (idx) => {
        const myBoard = room.players[idx].board;
        const enemyBoard = room.players[idx === 0 ? 1 : 0].board;
        return {
          shooterIndex: ws.playerIndex,
          shotResult: shotRes,
          currentTurn: room.currentTurn,
          winnerIndex: shotRes.gameOver ? ws.playerIndex : null,
          myBoard: compactOwnBoardForOwner(myBoard),
          enemyBoard: shotRes.gameOver ? compactOwnBoardForOwner(enemyBoard) : sanitizeEnemyBoardForViewer(enemyBoard)
        };
      });
    } else if (type === 'QUICK_CHAT') {
      const room = rooms.get(ws.roomCode);
      if (!room || room.phase !== 'BATTLE') return;
      if (ws.playerIndex !== 0 && ws.playerIndex !== 1) return;
      const now = Date.now();
      if (ws.lastChatAt && now - ws.lastChatAt < 1200) return;
      ws.lastChatAt = now;
      const text = String(payload.text || '').trim().slice(0, 42);
      if (!text) return;
      broadcastRoom(room, 'QUICK_CHAT', {
        byPlayerIndex: ws.playerIndex,
        text
      });
    } else if (type === 'TURN_TIMEOUT') {
      const room = rooms.get(ws.roomCode);
      if (!room || room.phase !== 'BATTLE') return;
      if (room.currentTurn !== ws.playerIndex) return;
      handleRoomTurnTimeout(room, ws.playerIndex);
    } else if (type === 'REQUEST_REMATCH') {
      const room = rooms.get(ws.roomCode);
      if (!room || !room.players[0] || !room.players[1]) return;
      clearRoomTurnTimer(room);
      room.phase = 'COMMANDER_SELECT';
      room.players.forEach((p) => {
        if (p) {
          p.commanderId = null;
          p.board = null;
          p.ready = false;
        }
      });
      broadcastRoom(room, 'MATCH_STARTED', (idx) => ({
        roomCode: room.code,
        playerIndex: idx
      }));
    }
  });

  ws.on('close', () => {
    if (ws.roomCode && rooms.has(ws.roomCode)) {
      const room = rooms.get(ws.roomCode);
      const oppIdx = ws.playerIndex === 0 ? 1 : 0;
      const opp = room.players[oppIdx];
      if (opp && opp.ws) {
        sendTo(opp.ws, 'OPPONENT_LEFT', {
          message: 'Đối phương đã rời khỏi phòng.'
        });
      }
      clearRoomTurnTimer(room);
      rooms.delete(ws.roomCode);
      broadcastRoomList();
    }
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

