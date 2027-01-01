import {
  TRAP_MAX_COUNT,
  COMMANDERS,
  MAPS,
  DEFAULT_MAP_ID,
  TERRAIN_NONE,
  TERRAIN_ICEBERG,
  getMapConfig
} from '../src/shared/constants.js';
import {
  areAllUnitsPlaced,
  isInBounds,
  generateIcebergCoords
} from '../src/shared/BoardEngine.js';
import { resolveFireShot } from '../src/shared/AmmoSystem.js';
import {
  useEvacuatorSkill,
  useSonarSkill,
  useFogSkill,
  useFlareSkill,
  applyPlannedTrapsToEnemy
} from '../src/shared/CommanderSkills.js';
import {
  compactOwnBoardForOwner,
  sanitizeEnemyBoardForViewer,
  sanitizeSkillResultForViewer,
  sanitizeShotResultForViewer
} from './boardSerializer.js';

const ROOM_CODE_CHARS = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
const QUICK_CHAT_COOLDOWN_MS = 1200;
const OPENING_COIN_TOSS_BUFFER_MS = 7000;

export function sendTo(ws, type, payload = {}) {
  if (ws && ws.readyState === 1) {
    ws.send(JSON.stringify({ type, payload }));
  }
}

function normalizePlayerName(raw, fallback) {
  const clean = String(raw || '').trim();
  return clean || fallback;
}

function createPlayerSlot(ws, name) {
  return {
    ws,
    name,
    commanderId: null,
    board: null,
    ready: false
  };
}

export class RoomManager {
  constructor({ getClients, send = sendTo, turnSafetyMs = 18500 } = {}) {
    this.rooms = new Map();
    this._getClients = getClients || (() => []);
    this._send = send;
    this._turnSafetyMs = turnSafetyMs;
  }

  get activeRoomCount() {
    return this.rooms.size;
  }

  generateRoomCode() {
    let code = '';
    do {
      code = '';
      for (let i = 0; i < 4; i++) {
        code += ROOM_CODE_CHARS.charAt(Math.floor(Math.random() * ROOM_CODE_CHARS.length));
      }
    } while (this.rooms.has(code));
    return code;
  }

  broadcastRoom(room, type, payloadBuilder) {
    room.players.forEach((p, idx) => {
      if (p && p.ws) {
        const data = typeof payloadBuilder === 'function' ? payloadBuilder(idx) : payloadBuilder;
        this._send(p.ws, type, data);
      }
    });
  }

  buildRoomUpdatePayload(room, playerIndex) {
    return {
      roomCode: room.code,
      roomName: room.roomName,
      hasPassword: Boolean(room.password),
      playerIndex,
      isHost: playerIndex === 0,
      playersCount: room.players.filter(Boolean).length,
      players: room.players.map((p) => (p ? { name: p.name } : null))
    };
  }

  buildBoardsForViewer(room, viewerIdx, revealEnemyBoard = false) {
    const myBoard = room.players[viewerIdx].board;
    const enemyBoard = room.players[1 - viewerIdx].board;
    return {
      myBoard: compactOwnBoardForOwner(myBoard),
      enemyBoard: revealEnemyBoard
        ? compactOwnBoardForOwner(enemyBoard)
        : sanitizeEnemyBoardForViewer(enemyBoard)
    };
  }

  pruneStaleLobbyRooms() {
    for (const [code, r] of this.rooms.entries()) {
      if (r.phase === 'LOBBY' && r.players[0] && r.players[0].ws.readyState !== 1) {
        this.clearTurnTimer(r);
        this.rooms.delete(code);
      }
    }
  }

  getPublicRoomList() {
    this.pruneStaleLobbyRooms();
    const list = [];
    for (const r of this.rooms.values()) {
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

  broadcastRoomList() {
    const roomsPayload = { rooms: this.getPublicRoomList() };
    for (const client of this._getClients()) {
      if (client.readyState === 1 && !client.roomCode) {
        this._send(client, 'ROOM_LIST', roomsPayload);
      }
    }
  }

  clearTurnTimer(room) {
    if (room && room.turnTimer) {
      clearTimeout(room.turnTimer);
      room.turnTimer = null;
    }
  }

  scheduleTurnTimer(room, extraMs = 0) {
    this.clearTurnTimer(room);
    if (!room || room.phase !== 'BATTLE') return;
    const expectedTurn = room.currentTurn;
    room.turnTimer = setTimeout(() => {
      this.handleTurnTimeout(room, expectedTurn);
    }, this._turnSafetyMs + extraMs);
  }

  handleTurnTimeout(room, timedOutIdx) {
    if (!room || room.phase !== 'BATTLE' || room.currentTurn !== timedOutIdx) return;
    this.clearTurnTimer(room);

    const timedOutPlayer = room.players[timedOutIdx];
    if (timedOutPlayer?.board && timedOutPlayer.board.fogTurnsRemaining > 0) {
      timedOutPlayer.board.fogTurnsRemaining = Math.max(0, timedOutPlayer.board.fogTurnsRemaining - 1);
    }

    room.currentTurn = 1 - timedOutIdx;
    this.broadcastRoom(room, 'TURN_TIMEOUT', (idx) => ({
      timedOutPlayerIndex: timedOutIdx,
      currentTurn: room.currentTurn,
      ...this.buildBoardsForViewer(room, idx)
    }));
    this.scheduleTurnTimer(room);
  }

  _detachStaleLobbyRoom(ws, onlyQuickMatch = false) {
    if (!ws.roomCode || !this.rooms.has(ws.roomCode)) return;
    const prev = this.rooms.get(ws.roomCode);
    const matchesKind = !onlyQuickMatch || prev.isQuickMatch;
    if (matchesKind && prev.phase === 'LOBBY' && !prev.players[1]) {
      this.clearTurnTimer(prev);
      this.rooms.delete(ws.roomCode);
    }
    ws.roomCode = null;
    ws.playerIndex = -1;
  }

  // --- LOBBY & MATCHMAKING HANDLERS ---

  sendRoomList(ws) {
    this._send(ws, 'ROOM_LIST', { rooms: this.getPublicRoomList() });
  }

  createRoom(ws, payload = {}) {
    this._detachStaleLobbyRoom(ws, false);

    const code = this.generateRoomCode();
    const hostName = normalizePlayerName(payload.playerName, 'Chỉ Huy 1');
    const roomName = String(payload.roomName || '').trim() || `Phòng của ${hostName}`;
    const password = String(payload.password || '').trim();

    const room = {
      code,
      roomName,
      password,
      isQuickMatch: false,
      phase: 'LOBBY',
      mapId: DEFAULT_MAP_ID,
      mapSeed: Math.floor(Math.random() * 0x7fffffff),
      currentTurn: 0,
      turnTimer: null,
      players: [createPlayerSlot(ws, hostName), null]
    };
    this.rooms.set(code, room);
    ws.roomCode = code;
    ws.playerIndex = 0;

    this._send(ws, 'ROOM_CREATED', {
      roomCode: code,
      roomName,
      hasPassword: Boolean(password),
      playerIndex: 0,
      isHost: true
    });
    this.broadcastRoom(room, 'ROOM_UPDATED', (idx) => this.buildRoomUpdatePayload(room, idx));
    this.broadcastRoomList();
  }

  joinRoom(ws, payload = {}) {
    const code = String(payload.roomCode || '').trim().toUpperCase();
    const room = this.rooms.get(code);
    if (!room) {
      this._send(ws, 'ROOM_ERROR', { message: `Không tìm thấy phòng [${code}]!` });
      this.sendRoomList(ws);
      return;
    }
    if (room.players[1] !== null || room.phase !== 'LOBBY') {
      this._send(ws, 'ROOM_ERROR', { message: `Phòng [${code}] đã đầy hoặc đang trong trận!` });
      this.sendRoomList(ws);
      return;
    }
    if (room.password && String(payload.password || '').trim() !== room.password) {
      this._send(ws, 'ROOM_ERROR', { message: 'Mật khẩu phòng không chính xác!' });
      return;
    }

    const guestName = normalizePlayerName(payload.playerName, 'Chỉ Huy 2');
    room.players[1] = createPlayerSlot(ws, guestName);
    ws.roomCode = code;
    ws.playerIndex = 1;

    this._send(ws, 'ROOM_JOINED', {
      roomCode: code,
      roomName: room.roomName,
      hasPassword: Boolean(room.password),
      playerIndex: 1,
      isHost: false
    });
    this.broadcastRoom(room, 'ROOM_UPDATED', (idx) => this.buildRoomUpdatePayload(room, idx));
    this.broadcastRoomList();
  }

  leaveRoom(ws) {
    if (ws.roomCode && this.rooms.has(ws.roomCode)) {
      const room = this.rooms.get(ws.roomCode);
      const oppIdx = ws.playerIndex === 0 ? 1 : 0;
      const opp = room.players[oppIdx];
      if (ws.playerIndex === 0) {
        this.clearTurnTimer(room);
        if (opp && opp.ws) {
          opp.ws.roomCode = null;
          opp.ws.playerIndex = -1;
          this._send(opp.ws, 'OPPONENT_LEFT', { message: 'Chủ phòng đã đóng phòng.' });
        }
        this.rooms.delete(ws.roomCode);
      } else {
        room.players[1] = null;
        if (opp && opp.ws) {
          this.broadcastRoom(room, 'ROOM_UPDATED', (idx) => this.buildRoomUpdatePayload(room, idx));
        }
      }
      ws.roomCode = null;
      ws.playerIndex = -1;
    }
    this._send(ws, 'ROOM_LEFT', {});
    this.broadcastRoomList();
  }

  quickMatch(ws, payload = {}) {
    this._detachStaleLobbyRoom(ws, true);
    this.pruneStaleLobbyRooms();

    // 1. Prefer another waiting Quick Match player; 2. Fallback to any open public LOBBY room
    let openRoom = null;
    for (const r of this.rooms.values()) {
      if (
        r.isQuickMatch &&
        r.phase === 'LOBBY' &&
        r.players[0] &&
        !r.players[1] &&
        r.players[0].ws !== ws &&
        r.players[0].ws.readyState === 1
      ) {
        openRoom = r;
        break;
      }
    }
    if (!openRoom) {
      for (const r of this.rooms.values()) {
        if (
          !r.password &&
          r.phase === 'LOBBY' &&
          r.players[0] &&
          !r.players[1] &&
          r.players[0].ws !== ws &&
          r.players[0].ws.readyState === 1
        ) {
          openRoom = r;
          break;
        }
      }
    }

    if (openRoom) {
      const wasPublicLobbyRoom = !openRoom.isQuickMatch;
      const mapIds = Object.keys(MAPS);
      openRoom.isQuickMatch = true;
      openRoom.mapId = mapIds[Math.floor(Math.random() * mapIds.length)];
      openRoom.mapSeed = Math.floor(Math.random() * 0x7fffffff);
      openRoom.players[1] = createPlayerSlot(ws, normalizePlayerName(payload.playerName, 'Chỉ Huy 2'));
      ws.roomCode = openRoom.code;
      ws.playerIndex = 1;
      openRoom.phase = 'COMMANDER_SELECT';
      this.broadcastRoom(openRoom, 'MATCH_STARTED', (idx) => ({
        roomCode: openRoom.code,
        playerIndex: idx,
        isQuickMatch: true,
        mapId: openRoom.mapId,
        mapSeed: openRoom.mapSeed,
        players: openRoom.players.map((p) => (p ? { name: p.name } : null))
      }));
      if (wasPublicLobbyRoom) {
        this.broadcastRoomList();
      }
      return;
    }

    const code = this.generateRoomCode();
    const room = {
      code,
      roomName: '',
      password: '',
      isQuickMatch: true,
      phase: 'LOBBY',
      mapId: DEFAULT_MAP_ID,
      mapSeed: Math.floor(Math.random() * 0x7fffffff),
      currentTurn: 0,
      turnTimer: null,
      players: [createPlayerSlot(ws, normalizePlayerName(payload.playerName, 'Chỉ Huy 1')), null]
    };
    this.rooms.set(code, room);
    ws.roomCode = code;
    ws.playerIndex = 0;
    this._send(ws, 'QUICK_MATCH_WAITING', { playerIndex: 0 });
  }

  cancelQuickMatch(ws) {
    this._detachStaleLobbyRoom(ws, true);
    this._send(ws, 'QUICK_MATCH_CANCELLED', {});
  }

  startMatch(ws) {
    const room = this.rooms.get(ws.roomCode);
    if (!room || !room.players[0] || !room.players[1]) {
      this._send(ws, 'ROOM_ERROR', { message: 'Cần đủ 2 người chơi trong phòng để bắt đầu!' });
      return;
    }
    if (ws.playerIndex !== 0 || room.phase !== 'LOBBY') return;

    room.phase = 'COMMANDER_SELECT';
    room.mapSeed = Math.floor(Math.random() * 0x7fffffff);
    this.broadcastRoom(room, 'MATCH_STARTED', (idx) => ({
      roomCode: room.code,
      playerIndex: idx,
      mapId: room.mapId,
      mapSeed: room.mapSeed
    }));
  }

  selectMap(ws, payload = {}) {
    const room = this.rooms.get(ws.roomCode);
    if (!room || ws.playerIndex !== 0) return;
    if (room.phase !== 'LOBBY' && room.phase !== 'COMMANDER_SELECT') return;
    const requested = String(payload.mapId || DEFAULT_MAP_ID);
    room.mapId = MAPS[requested] ? requested : DEFAULT_MAP_ID;
    room.mapSeed = Math.floor(Math.random() * 0x7fffffff);
    this.broadcastRoom(room, 'MAP_SELECTED', {
      mapId: room.mapId,
      mapSeed: room.mapSeed
    });
  }

  // --- SETUP & BATTLE HANDLERS ---

  selectCommander(ws, payload = {}) {
    const room = this.rooms.get(ws.roomCode);
    const player = room?.players[ws.playerIndex];
    if (!room || !player) return;

    player.commanderId = payload.commanderId;
    const opp = room.players[1 - ws.playerIndex];
    if (opp && opp.ws) {
      this._send(opp.ws, 'OPPONENT_COMMANDER_LOCKED', {
        commanderId: payload.commanderId
      });
    }
  }

  submitFleet(ws, payload = {}) {
    const room = this.rooms.get(ws.roomCode);
    const player = room?.players[ws.playerIndex];
    if (!room || !player || room.phase !== 'COMMANDER_SELECT' || player.ready) return;

    const mcfg = getMapConfig(room.mapId);
    const expectedW = mcfg.gridWidth;
    const expectedH = mcfg.gridHeight;
    const board = payload.board;
    if (
      !board ||
      !Array.isArray(board.cells) ||
      board.cells.length !== expectedH ||
      !Array.isArray(board.cells[0]) ||
      board.cells[0].length !== expectedW ||
      !Array.isArray(board.units) ||
      !areAllUnitsPlaced(board)
    ) {
      this._send(ws, 'ACTION_ERROR', { message: 'Đội hình không hợp lệ! Hãy xếp đủ 22 ô đơn vị trước khi sẵn sàng.' });
      return;
    }

    // Enforce authoritative map terrain & reject any ship overlapping terrain
    board.mapId = mcfg.id;
    board.gridWidth = expectedW;
    board.gridHeight = expectedH;
    for (let y = 0; y < expectedH; y++) {
      for (let x = 0; x < expectedW; x++) {
        board.cells[y][x].terrain = TERRAIN_NONE;
      }
    }
    if ((mcfg.icebergCells || 0) > 0) {
      const iceCoords = generateIcebergCoords(expectedW, expectedH, mcfg.icebergCells, room.mapSeed, ws.playerIndex);
      for (const pt of iceCoords) {
        board.cells[pt.y][pt.x].terrain = TERRAIN_ICEBERG;
        if (board.cells[pt.y][pt.x].unitId) {
          this._send(ws, 'ACTION_ERROR', { message: 'Không thể xếp đơn vị đè lên tảng băng!' });
          return;
        }
      }
    }

    // Enforce server-authoritative starting resources & sanitized traps
    const cmdId = COMMANDERS[board.commanderId] ? board.commanderId : 'SPLITTER';
    board.commanderId = cmdId;
    board.ammo = { STANDARD: Infinity, CLUSTER: 1, RICOCHET: 1, FLARE: 1 };
    board.fogTurnsRemaining = 0;
    if (cmdId === 'TRAPPER' && Array.isArray(board.plannedTraps)) {
      const cleanTraps = [];
      const seen = new Set();
      for (const pt of board.plannedTraps) {
        const tx = Number(pt?.x);
        const ty = Number(pt?.y);
        if (!Number.isInteger(tx) || !Number.isInteger(ty) || !isInBounds(tx, ty, board)) continue;
        const key = `${tx},${ty}`;
        if (!seen.has(key)) {
          seen.add(key);
          cleanTraps.push({ x: tx, y: ty });
          if (cleanTraps.length >= TRAP_MAX_COUNT) break;
        }
      }
      board.plannedTraps = cleanTraps;
    } else {
      board.plannedTraps = [];
    }

    player.board = board;
    player.commanderId = cmdId;
    player.ready = true;

    const opp = room.players[1 - ws.playerIndex];
    if (opp && opp.ws) {
      this._send(opp.ws, 'OPPONENT_FLEET_READY', {});
    }

    if (room.players[0]?.ready && room.players[1]?.ready) {
      room.phase = 'BATTLE';
      room.currentTurn = Math.random() < 0.5 ? 0 : 1;
      applyPlannedTrapsToEnemy(room.players[0].board, room.players[1].board);
      applyPlannedTrapsToEnemy(room.players[1].board, room.players[0].board);
      this.broadcastRoom(room, 'BATTLE_START', (idx) => ({
        playerIndex: idx,
        currentTurn: room.currentTurn,
        mapId: room.mapId,
        mapSeed: room.mapSeed,
        ...this.buildBoardsForViewer(room, idx)
      }));
      this.scheduleTurnTimer(room, OPENING_COIN_TOSS_BUFFER_MS);
    }
  }

  useSkill(ws, payload = {}) {
    const room = this.rooms.get(ws.roomCode);
    if (!room || room.phase !== 'BATTLE' || room.currentTurn !== ws.playerIndex) return;

    const attacker = room.players[ws.playerIndex];
    const defender = room.players[1 - ws.playerIndex];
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
      res = useFogSkill(attacker.board, defender.board, params.x ?? 0, params.y ?? 0);
    }

    if (!res) {
      this._send(ws, 'ACTION_ERROR', { message: `Kỹ năng không được hỗ trợ: ${String(skillType)}` });
      return;
    }
    if (!res.valid) {
      this._send(ws, 'ACTION_ERROR', { message: res.reason });
      return;
    }

    this.scheduleTurnTimer(room);
    this.broadcastRoom(room, 'SKILL_USED', (idx) => ({
      byPlayerIndex: ws.playerIndex,
      skillResult: sanitizeSkillResultForViewer(skillType, res, idx === ws.playerIndex),
      currentTurn: room.currentTurn,
      ...this.buildBoardsForViewer(room, idx)
    }));
  }

  fireShot(ws, payload = {}) {
    const room = this.rooms.get(ws.roomCode);
    if (!room || room.phase !== 'BATTLE' || room.currentTurn !== ws.playerIndex) return;

    const attacker = room.players[ws.playerIndex];
    const defender = room.players[1 - ws.playerIndex];
    if (!attacker || !defender) return;

    const shotRes = resolveFireShot(
      attacker.board,
      defender.board,
      payload.ammoType,
      payload.x,
      payload.y
    );

    if (!shotRes.valid) {
      this._send(ws, 'ACTION_ERROR', { message: shotRes.reason });
      return;
    }

    if (!shotRes.keepTurn && !shotRes.gameOver) {
      room.currentTurn = 1 - ws.playerIndex;
    }
    if (shotRes.gameOver) {
      room.phase = 'FINISHED';
      this.clearTurnTimer(room);
    } else {
      this.scheduleTurnTimer(room);
    }

    this.broadcastRoom(room, 'SHOT_RESULT', (idx) => ({
      shooterIndex: ws.playerIndex,
      shotResult: sanitizeShotResultForViewer(shotRes, idx !== ws.playerIndex),
      currentTurn: room.currentTurn,
      winnerIndex: shotRes.gameOver ? ws.playerIndex : null,
      ...this.buildBoardsForViewer(room, idx, shotRes.gameOver)
    }));
  }

  quickChat(ws, payload = {}) {
    const room = this.rooms.get(ws.roomCode);
    if (!room || room.phase !== 'BATTLE') return;
    if (ws.playerIndex !== 0 && ws.playerIndex !== 1) return;

    const now = Date.now();
    if (ws.lastChatAt && now - ws.lastChatAt < QUICK_CHAT_COOLDOWN_MS) return;
    ws.lastChatAt = now;

    const text = String(payload.text || '').trim().slice(0, 42);
    if (!text) return;
    this.broadcastRoom(room, 'QUICK_CHAT', {
      byPlayerIndex: ws.playerIndex,
      text
    });
  }

  clientTurnTimeout(ws) {
    const room = this.rooms.get(ws.roomCode);
    if (!room || room.phase !== 'BATTLE' || room.currentTurn !== ws.playerIndex) return;
    this.handleTurnTimeout(room, ws.playerIndex);
  }

  requestRematch(ws) {
    const room = this.rooms.get(ws.roomCode);
    if (!room || !room.players[0] || !room.players[1] || room.phase !== 'FINISHED') return;

    this.clearTurnTimer(room);
    room.phase = 'COMMANDER_SELECT';
    room.currentTurn = 0;
    if (room.isQuickMatch) {
      const mapIds = Object.keys(MAPS);
      room.mapId = mapIds[Math.floor(Math.random() * mapIds.length)];
    }
    room.mapSeed = Math.floor(Math.random() * 0x7fffffff);
    room.players.forEach((p) => {
      if (p) {
        p.commanderId = null;
        p.board = null;
        p.ready = false;
      }
    });
    this.broadcastRoom(room, 'MATCH_STARTED', (idx) => ({
      roomCode: room.code,
      playerIndex: idx,
      isQuickMatch: Boolean(room.isQuickMatch),
      mapId: room.mapId,
      mapSeed: room.mapSeed
    }));
  }

  handleDisconnect(ws) {
    if (!ws.roomCode || !this.rooms.has(ws.roomCode)) return;
    const room = this.rooms.get(ws.roomCode);
    const opp = room.players[ws.playerIndex === 0 ? 1 : 0];
    if (opp && opp.ws) {
      opp.ws.roomCode = null;
      opp.ws.playerIndex = -1;
      this._send(opp.ws, 'OPPONENT_LEFT', {
        message: 'Đối phương đã rời khỏi phòng.'
      });
    }
    this.clearTurnTimer(room);
    this.rooms.delete(ws.roomCode);
    ws.roomCode = null;
    ws.playerIndex = -1;
    this.broadcastRoomList();
  }
}
