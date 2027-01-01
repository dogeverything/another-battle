import assert from 'node:assert/strict';
import {
  TOTAL_BASE_CELLS,
  UNIT_TEMPLATES,
  MAP_CLASSIC_12X12,
  MAP_FROZEN_SEA_12X26,
  TERRAIN_ICEBERG
} from '../src/shared/constants.js';
import {
  createPlayerBoard,
  canPlaceUnit,
  placeUnitOnGrid,
  autoPlaceFleet,
  areAllUnitsPlaced,
  getRemainingRealCells,
  isFleetDefeated,
  isTerrainBlocked
} from '../src/shared/BoardEngine.js';
import { resolveFireShot } from '../src/shared/AmmoSystem.js';
import {
  useSplitterSkill,
  usePhantomSkill,
  useTrapperSkill,
  applyPlannedTrapsToEnemy,
  useEvacuatorSkill,
  useSonarSkill,
  useFogSkill,
  useFlareSkill
} from '../src/shared/CommanderSkills.js';
import {
  sanitizeEnemyBoardForViewer,
  sanitizeSkillResultForViewer,
  sanitizeShotResultForViewer
} from '../server/boardSerializer.js';
import { RoomManager } from '../server/roomManager.js';

console.log('===============================================================');
console.log('   ANOTHER BATTLE - AUTOMATED CORE LOGIC VERIFICATION SUITE    ');
console.log('===============================================================\n');

// 1. Verify 22-cell Base Fleet & Command Base '+' shape
{
  const totalCells = UNIT_TEMPLATES.reduce((sum, u) => sum + u.size, 0);
  assert.equal(totalCells, 22, 'Total cells of base units must equal 22');
  assert.equal(TOTAL_BASE_CELLS, 22);

  const board = createPlayerBoard('SPLITTER');
  // Command base '+' cannot be placed at (0,0) because (-1,0) and (0,-1) are out of bounds
  const cmdBase = board.units.find((u) => u.id === 'command_base');
  assert.equal(canPlaceUnit(board, cmdBase, 0, 0, 'H'), false, 'Command base + cannot be at (0,0)');
  assert.equal(canPlaceUnit(board, cmdBase, 2, 2, 'H'), true, 'Command base + valid at (2,2)');
  placeUnitOnGrid(board, 'command_base', 2, 2, 'H');
  assert.equal(cmdBase.cells.length, 5);

  const autoOk = autoPlaceFleet(board, true);
  assert.equal(autoOk, true, 'Auto-place fleet must succeed');
  assert.equal(areAllUnitsPlaced(board), true);
  assert.equal(getRemainingRealCells(board), 22);
  console.log('  ✓ [TEST 1] Bản đồ 10x10 & Đội hình 6 đơn vị (22 ô, Căn cứ dấu +) hợp lệ.');
}

// 2. Verify Turn Rules & 3 Ammo Types (Standard 1x1, Cluster 3x3, Ricochet +2)
{
  const p1 = createPlayerBoard('SPLITTER');
  const p2 = createPlayerBoard('SPLITTER');
  placeUnitOnGrid(p2, 'scout', 4, 4, 'H'); // occupies (4,4) and (5,4)

  // Standard Miss -> keepTurn: false
  const missRes = resolveFireShot(p1, p2, 'STANDARD', 0, 0);
  assert.equal(missRes.valid, true);
  assert.equal(missRes.anyHit, false);
  assert.equal(missRes.keepTurn, false);

  // Standard Hit -> keepTurn: true
  const hitRes = resolveFireShot(p1, p2, 'STANDARD', 4, 4);
  assert.equal(hitRes.valid, true);
  assert.equal(hitRes.anyHit, true);
  assert.equal(hitRes.keepTurn, true);

  // Cluster 3x3 around (5,4) -> hits (5,4) and sinks scout, consumes 1 charge
  const clusterRes = resolveFireShot(p1, p2, 'CLUSTER', 5, 4);
  assert.equal(clusterRes.valid, true);
  assert.equal(clusterRes.anyHit, true);
  assert.equal(clusterRes.sunkUnits.length, 1);
  assert.equal(p1.ammo.CLUSTER, 0);

  // Second Cluster attempt must fail
  const clusterFail = resolveFireShot(p1, p2, 'CLUSTER', 8, 8);
  assert.equal(clusterFail.valid, false);

  // Ricochet shot -> hits primary + 2 random unshot cells (total 3 impacts)
  const ricochetRes = resolveFireShot(p1, p2, 'RICOCHET', 9, 9);
  assert.equal(ricochetRes.valid, true);
  assert.equal(ricochetRes.impacts.length, 3, 'Ricochet must impact 1 primary + 2 bounce cells');
  assert.equal(p1.ammo.RICOCHET, 0);
  console.log('  ✓ [TEST 2] Luật bắn tiếp khi trúng & 3 loại Đạn pháo (1x1, Chùm 3x3, Đạn nảy +2) hoạt động chuẩn xác.');
}

// 3. Verify Commander 1: Kael Vance (SPLITTER - Phân tách)
{
  const board = createPlayerBoard('SPLITTER');
  const splitRes = useSplitterSkill(board, 'carrier'); // 5 cells -> 3 + 2
  assert.equal(splitRes.valid, true);
  assert.equal(splitRes.createdUnits[0].size, 3);
  assert.equal(splitRes.createdUnits[1].size, 2);
  assert.equal(board.units.length, 7); // 6 - 1 + 2 = 7 units
  autoPlaceFleet(board, true);
  assert.equal(areAllUnitsPlaced(board), true);
  assert.equal(getRemainingRealCells(board), 22, 'Total real cells after split must remain 22');
  console.log('  ✓ [TEST 3] Chỉ huy Kael Vance (Phân tách): Tách đơn vị lớn thành 2 đơn vị nhỏ, bảo toàn 22 ô máu.');
}

// 4. Verify Commander 2: Vespera Noctis (PHANTOM - Thuyền ma)
{
  const p1 = createPlayerBoard('SPLITTER');
  const p2 = createPlayerBoard('PHANTOM');
  const phRes = usePhantomSkill(p2, false);
  assert.equal(phRes.valid, true);
  autoPlaceFleet(p2, true);

  const decoy = p2.units.find((u) => u.isDecoy);
  assert.ok(decoy, 'Phantom decoy unit must exist');
  assert.equal(decoy.size, 3);
  assert.equal(getRemainingRealCells(p2), 22, 'Phantom decoy must not count toward 22 real HP cells');

  // Shooting first 2 cells of Phantom reports HIT without revealing decoy yet (attacker still keeps turn)
  const [c1, c2, c3] = decoy.cells;
  const s1 = resolveFireShot(p1, p2, 'STANDARD', c1.x, c1.y);
  assert.equal(s1.anyHit, true);
  assert.equal(s1.keepTurn, true);
  assert.equal(s1.revealedDecoys.length, 0);

  const s2 = resolveFireShot(p1, p2, 'STANDARD', c2.x, c2.y);
  assert.equal(s2.anyHit, true);
  assert.equal(s2.keepTurn, true);
  assert.equal(s2.revealedDecoys.length, 0);

  // Shooting 3rd cell destroys & reveals Phantom decoy -> attacker LOSES turn (keepTurn === false)!
  const s3 = resolveFireShot(p1, p2, 'STANDARD', c3.x, c3.y);
  assert.equal(s3.anyHit, true);
  assert.equal(s3.revealedDecoys.length, 1, '3rd hit on Phantom must reveal decoy');
  assert.equal(s3.keepTurn, false, 'Destroying Phantom decoy must make opponent lose their turn');
  assert.equal(getRemainingRealCells(p2), 22, 'Sinking Phantom decoy does not reduce real HP');
  console.log('  ✓ [TEST 4] Chỉ huy Vespera Noctis (Thuyền ma): Mồi nhử 3 ô báo Trúng và khiến đối phương mất lượt khi bắn hạ.');
}

// 5. Verify Commander 3, 4, 5: Akira Sato (EVACUATOR), Lyra Chen (SONAR), Viktor Krane (FOG)
{
  const pEvac = createPlayerBoard('EVACUATOR');
  const pEnemy = createPlayerBoard('SONAR');
  placeUnitOnGrid(pEvac, 'battleship', 0, 0, 'H'); // (0,0),(1,0),(2,0),(3,0)
  // Hit 2 cells of battleship before evacuating
  resolveFireShot(pEnemy, pEvac, 'STANDARD', 1, 0);
  resolveFireShot(pEnemy, pEvac, 'STANDARD', 2, 0);
  const bship = pEvac.units.find((u) => u.id === 'battleship');
  assert.equal(bship.hitCells.length, 2);

  // Cannot relocate onto shot cell (1,0)
  const badEvac = useEvacuatorSkill(pEvac, 'battleship', 1, 0, 'V');
  assert.equal(badEvac.valid, false);

  // Relocate damaged battleship to unshot cells (6,2)..(6,5)
  const evacRes = useEvacuatorSkill(pEvac, 'battleship', 6, 2, 'V');
  assert.equal(evacRes.valid, true);
  assert.equal(evacRes.preservedHits, 2);
  assert.equal(bship.anchorX, 6);
  assert.equal(bship.anchorY, 2);
  assert.equal(bship.orientation, 'V');
  // Old shot traces cleared
  assert.equal(pEvac.cells[0][1].isShot, false);
  assert.equal(pEvac.cells[0][2].isShot, false);
  // New hit cells are hidden until hit again
  assert.equal(pEvac.cells[3][6].hiddenHit, true);
  assert.equal(pEvac.cells[3][6].isShot, false);
  assert.equal(pEvac.cells[4][6].hiddenHit, true);
  assert.equal(pEvac.cells[4][6].isShot, false);

  // Next hit on relocated battleship reveals all hidden hits
  const hitAfterEvac = resolveFireShot(pEnemy, pEvac, 'STANDARD', 6, 2);
  assert.equal(hitAfterEvac.anyHit, true);
  assert.equal(pEvac.cells[3][6].isShot, true);
  assert.equal(pEvac.cells[3][6].isHit, true);
  assert.equal(pEvac.cells[3][6].hiddenHit, false);
  assert.equal(pEvac.cells[4][6].isShot, true);
  assert.equal(pEvac.cells[4][6].isHit, true);
  assert.equal(pEvac.cells[4][6].hiddenHit, false);
  assert.equal(bship.hitCells.length, 3);
  assert.equal(bship.isSunk, false);

  // Final hit sinks battleship
  const sinkAfterEvac = resolveFireShot(pEnemy, pEvac, 'STANDARD', 6, 5);
  assert.equal(bship.isSunk, true);
  assert.equal(sinkAfterEvac.sunkUnits.length, 1);

  const pSonar = createPlayerBoard('SONAR');
  const pTarget = createPlayerBoard('EVACUATOR');
  placeUnitOnGrid(pTarget, 'scout', 5, 5, 'V');
  const sonarRes = useSonarSkill(pSonar, pTarget, 5, 5);
  assert.equal(sonarRes.valid, true);
  assert.equal(sonarRes.detectedCells.length, 2, 'Sonar must detect both cells of scout');

  const pFog = createPlayerBoard('FOG');
  placeUnitOnGrid(pFog, 'battleship', 1, 1, 'H'); // (1,1),(2,1),(3,1),(4,1) - unsunk
  placeUnitOnGrid(pFog, 'scout', 2, 3, 'H'); // (2,3),(3,3) - will be sunk inside 4x4
  // Mark traces inside 4x4 [1..4, 1..4]
  resolveFireShot(pSonar, pFog, 'STANDARD', 1, 1); // unsunk HIT inside 4x4
  resolveFireShot(pSonar, pFog, 'STANDARD', 4, 4); // MISS inside 4x4
  resolveFireShot(pSonar, pFog, 'STANDARD', 2, 3); // sink scout #1
  resolveFireShot(pSonar, pFog, 'STANDARD', 3, 3); // sink scout #2
  pFog.cells[1][2].sonarDetected = true; // inside 4x4 -> MUST clear
  pFog.cells[1][3].trapTriggered = true; // inside 4x4 -> MUST clear
  pFog.cells[1][3].trapArmed = true;
  // Mark traces OUTSIDE 4x4 (e.g. 8,8) -> MUST stay intact!
  pFog.cells[8][8].sonarDetected = true;
  pFog.cells[8][8].trapTriggered = true;
  pFog.cells[8][8].isShot = true;

  const fogRes = useFogSkill(pFog, pSonar, 1, 1);
  assert.equal(fogRes.valid, true);
  assert.equal(pSonar.fogTurnsRemaining, 2, 'Opponent must have 2 turns of fog');
  assert.equal(fogRes.anchorX, 1);
  assert.equal(fogRes.anchorY, 1);
  assert.equal(fogRes.zoneCells.length, 16);
  // Inside 4x4 checks
  assert.equal(pFog.cells[4][4].isShot, false, 'MISS inside 4x4 must be cleared');
  assert.equal(pFog.cells[1][1].isShot, false, 'Unsunk HIT inside 4x4 must be concealed');
  assert.equal(pFog.cells[1][1].isHit, false);
  assert.equal(pFog.cells[1][1].hiddenHit, true, 'Unsunk HIT inside 4x4 must become hiddenHit');
  const fogBship = pFog.units.find((u) => u.id === 'battleship');
  assert.equal(fogBship.hitCells.length, 1, 'Fog must NOT heal battleship damage');
  assert.equal(pFog.cells[1][2].sonarDetected, false, 'sonarDetected inside 4x4 must be cleared');
  assert.equal(pFog.cells[1][3].trapTriggered, false, 'trapTriggered inside 4x4 must be cleared');
  assert.equal(pFog.cells[1][3].trapArmed, false);
  // Sunk scout inside 4x4 must stay sunk/visible
  assert.equal(pFog.cells[3][2].isShot, true, 'Sunk unit cell inside 4x4 must NOT be cleared');
  assert.equal(pFog.cells[3][2].isHit, true);
  // Outside 4x4 checks (user requirement: scoped strictly to 4x4!)
  assert.equal(pFog.cells[8][8].sonarDetected, true, 'sonarDetected outside 4x4 must remain intact');
  assert.equal(pFog.cells[8][8].trapTriggered, true, 'trapTriggered outside 4x4 must remain intact');
  assert.equal(pFog.cells[8][8].isShot, true, 'isShot outside 4x4 must remain intact');

  // Verify edge clamping on a fresh FOG board: (8,9) on 10x10 clamps to (6,6)
  const pFogClamp = createPlayerBoard('FOG');
  const pFogClampDef = createPlayerBoard('SONAR');
  const clampRes = useFogSkill(pFogClamp, pFogClampDef, 8, 9);
  assert.equal(clampRes.valid, true);
  assert.equal(clampRes.anchorX, 6, 'Fog 4x4 x must clamp to gridWidth-4');
  assert.equal(clampRes.anchorY, 6, 'Fog 4x4 y must clamp to gridHeight-4');

  // Flare is blocked by thick fog
  const blockedFlare = useFlareSkill(pSonar, pFog, 4, 4);
  assert.equal(blockedFlare.valid, false, 'Flare must be blocked while under thick fog');

  // Opponent shot under fog is deflected to another random unshot cell and decrements fog to 1
  const fogShot = resolveFireShot(pSonar, pFog, 'STANDARD', 9, 9);
  assert.equal(fogShot.valid, true);
  assert.equal(fogShot.fogDeflected, true, 'Shot under fog must be deflected');
  assert.equal(fogShot.anyHit, false, 'Deflected shot under fog must 100% miss');
  assert.equal(pSonar.fogTurnsRemaining, 1);

  // Flare Recon 3x3: reports presence only without setting sonarDetected
  const pFlareAtk = createPlayerBoard('SPLITTER');
  const pFlareDef = createPlayerBoard('SONAR');
  placeUnitOnGrid(pFlareDef, 'scout', 4, 4, 'H');
  const flRes = useFlareSkill(pFlareAtk, pFlareDef, 4, 4);
  assert.equal(flRes.valid, true);
  assert.equal(flRes.enemyDetected, true);
  assert.equal(pFlareDef.cells[4][4].sonarDetected, false);
  assert.equal(pFlareAtk.ammo.FLARE, 0);

  // Command Base sunk restores 1 random skill for attacker
  const pCbAtk = createPlayerBoard('FOG');
  const pCbDef = createPlayerBoard('SPLITTER');
  placeUnitOnGrid(pCbDef, 'command_base', 2, 2, 'H');
  placeUnitOnGrid(pCbDef, 'scout', 8, 8, 'H');
  pCbAtk.ammo.CLUSTER = 0;
  pCbAtk.ammo.RICOCHET = 0;
  pCbAtk.ammo.FLARE = 0;
  pCbAtk.skillUsed = true;
  let cbLast = null;
  for (const pt of [{ x: 2, y: 2 }, { x: 1, y: 2 }, { x: 3, y: 2 }, { x: 2, y: 1 }, { x: 2, y: 3 }]) {
    cbLast = resolveFireShot(pCbAtk, pCbDef, 'STANDARD', pt.x, pt.y);
  }
  assert.ok(cbLast.restoredSkill && cbLast.restoredSkill.skillId, 'Command Base sunk must restore 1 random universal skill');
  assert.notEqual(cbLast.restoredSkill.skillId, 'COMMANDER_SKILL', 'Command Base sunk must never restore commander skill');
  assert.equal(pCbAtk.skillUsed, true, 'Commander skill must remain used');
  assert.equal(pCbAtk.ammo[cbLast.restoredSkill.skillId], 1);

  // Split Command Base: reward triggers ONLY when BOTH split parts are sunk
  const pScbAtk = createPlayerBoard('SONAR');
  const pScbDef = createPlayerBoard('SPLITTER');
  useSplitterSkill(pScbDef, 'command_base');
  placeUnitOnGrid(pScbDef, 'command_base_split_a', 0, 0, 'H');
  placeUnitOnGrid(pScbDef, 'command_base_split_b', 0, 2, 'H');
  placeUnitOnGrid(pScbDef, 'scout', 8, 8, 'H');
  let scb1 = null;
  for (const pt of [{ x: 0, y: 0 }, { x: 1, y: 0 }, { x: 2, y: 0 }]) {
    scb1 = resolveFireShot(pScbAtk, pScbDef, 'STANDARD', pt.x, pt.y);
  }
  assert.equal(scb1.restoredSkill, null, 'Sinking 1st half of split Command Base must not trigger reward');
  let scb2 = null;
  for (const pt of [{ x: 0, y: 2 }, { x: 1, y: 2 }]) {
    scb2 = resolveFireShot(pScbAtk, pScbDef, 'STANDARD', pt.x, pt.y);
  }
  assert.ok(scb2.restoredSkill && scb2.restoredSkill.skillId, 'Sinking 2nd half of split Command Base must trigger reward');

  // 6th Commander: Trần Đại Nghĩa (TRAPPER - Việt Nam) 6x 1x1 traps
  const pTrap = createPlayerBoard('TRAPPER');
  const pOpp = createPlayerBoard('EVACUATOR');
  placeUnitOnGrid(pOpp, 'scout', 2, 2, 'H'); // (2,2), (3,2)
  const trapRes = useTrapperSkill(pTrap, [
    { x: 2, y: 2 }, { x: 8, y: 8 }, { x: 0, y: 9 },
    { x: 5, y: 5 }, { x: 9, y: 0 }, { x: 4, y: 7 }, { x: 1, y: 1 }
  ]);
  assert.equal(trapRes.valid, true);
  assert.equal(trapRes.traps.length, 6, 'Trần Đại Nghĩa must cap traps at 6');
  const applied = applyPlannedTrapsToEnemy(pTrap, pOpp);
  assert.equal(applied.triggeredCells.length, 1);
  assert.equal(pOpp.cells[2][2].trapTriggered, true);
  assert.equal(pOpp.cells[8][8].trapArmed, true);
  assert.equal(pOpp.cells[8][8].trapTriggered, false);
  // Evacuating into armed trap triggers it
  useEvacuatorSkill(pOpp, 'scout', 8, 8, 'H');
  assert.equal(pOpp.cells[8][8].trapTriggered, true);
  assert.equal(pOpp.cells[2][2].trapTriggered, false);
  console.log('  ✓ [TEST 5] Chỉ huy Akira Sato (Di tản), Lyra Chen (Sonar), Viktor Krane (Sương mù), Trần Đại Nghĩa (6 Bẫy 1x1) hoạt động chuẩn xác.');
}

// 6. Verify Server Fog-of-War Serializer & RoomManager Lifecycle
{
  const enemy = createPlayerBoard('PHANTOM');
  usePhantomSkill(enemy, false);
  autoPlaceFleet(enemy, true);
  const sanitized = sanitizeEnemyBoardForViewer(enemy);
  // No unshot enemy cell may leak unitId or hiddenHit
  for (const row of sanitized.cells) {
    for (const c of row) {
      assert.equal(c.unitId, undefined, 'Enemy cell must never leak unitId');
      assert.equal(c.hiddenHit, undefined, 'Enemy cell must never leak hiddenHit');
    }
  }
  // Unsunk Phantom decoy must masquerade as non-decoy with empty cells
  const decoyView = sanitized.units.find((u) => u.id === 'phantom_decoy');
  assert.ok(decoyView);
  assert.equal(decoyView.isDecoy, false, 'Unsunk Phantom decoy must hide isDecoy flag');
  assert.equal(decoyView.cells.length, 0, 'Unsunk enemy unit must hide cells');

  // Evacuator result must strip newCells & unitId for opponent
  const evacSanitized = sanitizeSkillResultForViewer(
    'EVACUATOR',
    { valid: true, skill: 'EVACUATOR', unitId: 'scout', oldCells: [{ x: 0, y: 0 }], newCells: [{ x: 5, y: 5 }] },
    false
  );
  assert.equal(evacSanitized.unitId, undefined);
  assert.equal(evacSanitized.newCells, undefined);
  assert.equal(evacSanitized.oldCells.length, 1);

  // FOG result must strip 4x4 coordinates & clearedCells for opponent while keeping for actor
  const fogPayload = {
    valid: true,
    skill: 'FOG',
    fogTurnsRemaining: 2,
    anchorX: 2,
    anchorY: 3,
    zoneCells: [{ x: 2, y: 3 }],
    clearedCells: [{ x: 2, y: 3 }],
    clearedCount: 1
  };
  const fogOpp = sanitizeSkillResultForViewer('FOG', fogPayload, false);
  assert.equal(fogOpp.anchorX, undefined, 'Opponent must NOT see Fog 4x4 anchorX');
  assert.equal(fogOpp.anchorY, undefined, 'Opponent must NOT see Fog 4x4 anchorY');
  assert.equal(fogOpp.zoneCells, undefined);
  assert.equal(fogOpp.clearedCells, undefined);
  assert.equal(fogOpp.clearedCount, undefined);
  assert.equal(fogOpp.fogTurnsRemaining, 2);
  const fogActor = sanitizeSkillResultForViewer('FOG', fogPayload, true);
  assert.equal(fogActor.anchorX, 2, 'Actor keeps Fog 4x4 details');

  // RoomManager flow: create locked room, reject wrong password, join with right password, quick-match public room updates list
  const mkWs = () => ({ readyState: 1, roomCode: null, playerIndex: -1, messages: [] });
  const clients = [];
  const rm = new RoomManager({
    getClients: () => clients,
    send: (ws, type, payload) => ws.messages.push({ type, payload }),
    turnSafetyMs: 60000
  });
  const host = mkWs();
  const guest = mkWs();
  const watcher = mkWs();
  clients.push(host, guest, watcher);

  rm.createRoom(host, { playerName: 'Host', roomName: 'Alpha', password: '123' });
  const roomCode = host.roomCode;
  assert.ok(roomCode && rm.getPublicRoomList().length === 1);

  rm.joinRoom(guest, { roomCode, playerName: 'Guest', password: 'wrong' });
  assert.equal(guest.roomCode, null, 'Wrong password must not join room');
  assert.equal(guest.messages.at(-1).type, 'ROOM_ERROR');

  rm.joinRoom(guest, { roomCode, playerName: 'Guest', password: '123' });
  assert.equal(guest.roomCode, roomCode);
  assert.equal(rm.getPublicRoomList().length, 0, 'Full room must disappear from public list');

  // Shot result sanitizer must strip unitId from unsunk hits/decoys for attacker, but keep for defender & sunk units
  const rawShot = {
    valid: true,
    gameOver: false,
    impacts: [
      { x: 1, y: 1, isHit: true, unitId: 'phantom_decoy', unitSunk: null, decoyRevealed: null },
      { x: 2, y: 2, isHit: true, unitId: 'scout', unitSunk: { id: 'scout' }, decoyRevealed: null }
    ]
  };
  const atkShotView = sanitizeShotResultForViewer(rawShot, false);
  assert.equal(atkShotView.impacts[0].unitId, undefined, 'Attacker must not see unitId of unsunk/unrevealed hit');
  assert.equal(atkShotView.impacts[1].unitId, 'scout', 'Attacker may see unitId when unit is sunk');
  const defShotView = sanitizeShotResultForViewer(rawShot, true);
  assert.equal(defShotView.impacts[0].unitId, 'phantom_decoy', 'Defender keeps unitId for allied ship hit recoil');

  // Guest cannot start match; Host can
  rm.startMatch(guest);
  assert.equal(rm.rooms.get(roomCode).phase, 'LOBBY');
  rm.startMatch(host);
  assert.equal(rm.rooms.get(roomCode).phase, 'COMMANDER_SELECT');

  // Submit fleet rejects unplaced/invalid board, clamps cheated ammo/traps, and blocks re-submit in BATTLE
  const badBoard = createPlayerBoard('TRAPPER'); // unplaced!
  rm.submitFleet(host, { board: badBoard });
  assert.equal(rm.rooms.get(roomCode).players[0].ready, false, 'Unplaced board must be rejected');
  assert.equal(host.messages.at(-1).type, 'ACTION_ERROR');

  const hostBoard = createPlayerBoard('TRAPPER');
  autoPlaceFleet(hostBoard, true);
  hostBoard.ammo = { STANDARD: 999, CLUSTER: 99, RICOCHET: 99, FLARE: 99 };
  hostBoard.plannedTraps = Array.from({ length: 12 }, (_, i) => ({ x: i % 10, y: Math.floor(i / 10) }));
  rm.submitFleet(host, { board: hostBoard });
  const savedHostBoard = rm.rooms.get(roomCode).players[0].board;
  assert.equal(savedHostBoard.ammo.CLUSTER, 1, 'Server must reset cheated CLUSTER ammo to 1');
  assert.equal(savedHostBoard.plannedTraps.length, 6, 'Server must cap plannedTraps at 6');

  const guestBoard = createPlayerBoard('PHANTOM');
  usePhantomSkill(guestBoard, false);
  autoPlaceFleet(guestBoard, true);
  rm.submitFleet(guest, { board: guestBoard });
  assert.equal(rm.rooms.get(roomCode).phase, 'BATTLE');

  // Re-submitting fleet mid-battle must be ignored
  const msgCountBefore = host.messages.length;
  rm.submitFleet(host, { board: hostBoard });
  assert.equal(host.messages.length, msgCountBefore, 'Duplicate SUBMIT_FLEET during BATTLE must be ignored');

  // Disconnect cleans up room & notifies opponent
  rm.handleDisconnect(host);
  assert.equal(rm.activeRoomCount, 0);
  assert.equal(guest.roomCode, null);
  assert.ok(guest.messages.some((m) => m.type === 'OPPONENT_LEFT'), 'Guest must receive OPPONENT_LEFT');
  assert.equal(guest.messages.at(-1).type, 'ROOM_LIST', 'Detached guest receives updated ROOM_LIST');

  console.log('  ✓ [TEST 6] Server Fog-of-War Serializer & RoomManager (phòng, mật khẩu, phân quyền, ngắt kết nối) chuẩn xác.');
}

// =========================================================================
// TEST 7: Maps (12x12 Simple & 12x26 Frozen Sea) + Iceberg Terrain Rules
// =========================================================================
{
  const defaultBoard = createPlayerBoard('SPLITTER');
  assert.equal(defaultBoard.gridWidth, 10, 'Default map width must remain 10');
  assert.equal(defaultBoard.gridHeight, 10, 'Default map height must remain 10');

  const classicBoard = createPlayerBoard('SPLITTER', MAP_CLASSIC_12X12, 12345, 0);
  assert.equal(classicBoard.gridWidth, 12, 'Classic map width must be 12');
  assert.equal(classicBoard.gridHeight, 12, 'Classic map height must be 12');
  let classicIce = 0;
  for (const row of classicBoard.cells) {
    for (const c of row) {
      if (c.terrain === TERRAIN_ICEBERG) classicIce++;
    }
  }
  assert.equal(classicIce, 0, 'Classic 12x12 must have 0 icebergs');

  const frozenP0 = createPlayerBoard('SPLITTER', MAP_FROZEN_SEA_12X26, 77777, 0);
  const frozenP1 = createPlayerBoard('SONAR', MAP_FROZEN_SEA_12X26, 77777, 1);
  assert.equal(frozenP0.gridWidth, 13, 'Frozen Sea half-board width must be 13 (12x26 seamless)');
  assert.equal(frozenP0.gridHeight, 12, 'Frozen Sea height must be 12');
  assert.equal(frozenP1.gridWidth, 13);
  assert.equal(frozenP1.gridHeight, 12);

  const iceP0 = [];
  const iceP1 = [];
  for (let y = 0; y < 12; y++) {
    for (let x = 0; x < 13; x++) {
      if (frozenP0.cells[y][x].terrain === TERRAIN_ICEBERG) iceP0.push({ x, y });
      if (frozenP1.cells[y][x].terrain === TERRAIN_ICEBERG) iceP1.push({ x, y });
    }
  }
  assert.equal(iceP0.length, 8, 'Frozen Sea P0 must have exactly 8 iceberg cells');
  assert.equal(iceP1.length, 8, 'Frozen Sea P1 must have exactly 8 iceberg cells');

  // Verify across 20 random seeds: total cells == 8 and connected iceberg block count in [2, 5]
  const countIceBlocks = (board) => {
    const visited = new Set();
    let blocks = 0;
    const dirs = [[1, 0], [-1, 0], [0, 1], [0, -1]];
    for (let y = 0; y < board.gridHeight; y++) {
      for (let x = 0; x < board.gridWidth; x++) {
        const key = `${x},${y}`;
        if (board.cells[y][x].terrain !== TERRAIN_ICEBERG || visited.has(key)) continue;
        blocks++;
        const q = [[x, y]];
        visited.add(key);
        while (q.length > 0) {
          const [cx, cy] = q.shift();
          for (const [dx, dy] of dirs) {
            const nx = cx + dx;
            const ny = cy + dy;
            const nk = `${nx},${ny}`;
            if (nx >= 0 && nx < board.gridWidth && ny >= 0 && ny < board.gridHeight && !visited.has(nk) && board.cells[ny][nx].terrain === TERRAIN_ICEBERG) {
              visited.add(nk);
              q.push([nx, ny]);
            }
          }
        }
      }
    }
    return blocks;
  };
  for (let s = 1; s <= 20; s++) {
    const tb = createPlayerBoard('SPLITTER', MAP_FROZEN_SEA_12X26, s * 9973, s % 2);
    let cellsCount = 0;
    for (const row of tb.cells) for (const c of row) if (c.terrain === TERRAIN_ICEBERG) cellsCount++;
    const blocks = countIceBlocks(tb);
    assert.equal(cellsCount, 8, `Seed ${s}: must have exactly 8 iceberg cells`);
    assert.ok(blocks >= 2 && blocks <= 5, `Seed ${s}: iceberg block count (${blocks}) must be in [2, 5]`);
  }

  // Cannot place a unit overlapping an iceberg
  const firstIce = iceP0[0];
  const scout = frozenP0.units.find((u) => u.id === 'scout');
  assert.equal(canPlaceUnit(frozenP0, scout, firstIce.x, firstIce.y, 'H'), false, 'Cannot place unit on iceberg');

  // Auto-place fleet succeeds cleanly without touching icebergs
  assert.equal(autoPlaceFleet(frozenP0, true), true, 'autoPlaceFleet must succeed on Frozen Sea P0');
  assert.equal(autoPlaceFleet(frozenP1, true), true, 'autoPlaceFleet must succeed on Frozen Sea P1');
  for (const pt of iceP0) {
    assert.equal(frozenP0.cells[pt.y][pt.x].unitId, null, 'No unit may occupy an iceberg cell');
  }

  // Cannot shoot STANDARD or RICOCHET directly at iceberg; CLUSTER skips iceberg cells
  const targetIce = iceP1[0];
  const stdIceShot = resolveFireShot(frozenP0, frozenP1, 'STANDARD', targetIce.x, targetIce.y);
  assert.equal(stdIceShot.valid, false, 'STANDARD shot onto iceberg must be rejected');
  const ricoIceShot = resolveFireShot(frozenP0, frozenP1, 'RICOCHET', targetIce.x, targetIce.y);
  assert.equal(ricoIceShot.valid, false, 'RICOCHET shot onto iceberg must be rejected');
  const clusterNearIce = resolveFireShot(frozenP0, frozenP1, 'CLUSTER', targetIce.x, targetIce.y);
  assert.equal(clusterNearIce.valid, true, 'CLUSTER centered near/on iceberg must still impact surrounding water cells');
  for (const imp of clusterNearIce.impacts) {
    assert.equal(isTerrainBlocked(frozenP1, imp.x, imp.y), false, 'CLUSTER must skip iceberg cells');
  }

  // RoomManager SELECT_MAP syncs Frozen Sea mapId + mapSeed and enforces terrain on submitFleet
  const makeMockWs = () => ({ readyState: 1, roomCode: null, playerIndex: -1, messages: [] });
  const rm = new RoomManager({
    getClients: () => [],
    send: (ws, type, payload) => ws.messages.push({ type, payload }),
    turnSafetyMs: 60000
  });
  const host = makeMockWs();
  const guest = makeMockWs();
  rm.createRoom(host, { playerName: 'Host', roomName: 'Arctic' });
  rm.joinRoom(guest, { roomCode: host.roomCode, playerName: 'Guest' });
  rm.startMatch(host);
  rm.selectMap(host, { mapId: MAP_FROZEN_SEA_12X26 });
  const mapMsg = guest.messages.find((m) => m.type === 'MAP_SELECTED');
  assert.ok(mapMsg && mapMsg.payload.mapId === MAP_FROZEN_SEA_12X26, 'Guest must receive MAP_SELECTED for Frozen Sea');
  const seed = mapMsg.payload.mapSeed;

  const hBoard = createPlayerBoard('SPLITTER', MAP_FROZEN_SEA_12X26, seed, 0);
  const gBoard = createPlayerBoard('SONAR', MAP_FROZEN_SEA_12X26, seed, 1);
  autoPlaceFleet(hBoard, true);
  autoPlaceFleet(gBoard, true);
  rm.submitFleet(host, { board: hBoard });
  rm.submitFleet(guest, { board: gBoard });
  assert.equal(rm.rooms.get(host.roomCode).phase, 'BATTLE', 'Frozen Sea 12x26 online battle must start cleanly');
  rm.handleDisconnect(host);

  // Quick Match auto-picks a valid random map & broadcasts mapId + mapSeed to both players
  const q1 = makeMockWs();
  const q2 = makeMockWs();
  rm.quickMatch(q1, { playerName: 'QM1' });
  rm.quickMatch(q2, { playerName: 'QM2' });
  const qmStart1 = q1.messages.find((m) => m.type === 'MATCH_STARTED');
  const qmStart2 = q2.messages.find((m) => m.type === 'MATCH_STARTED');
  assert.ok(qmStart1 && qmStart2, 'Quick Match must broadcast MATCH_STARTED to both players');
  assert.equal(qmStart1.payload.isQuickMatch, true);
  assert.equal(qmStart1.payload.mapId, qmStart2.payload.mapId, 'Both Quick Match players must receive same random mapId');
  assert.equal(qmStart1.payload.mapSeed, qmStart2.payload.mapSeed, 'Both Quick Match players must receive same mapSeed');
  assert.ok([MAP_CLASSIC_12X12, MAP_FROZEN_SEA_12X26, 'CLASSIC_10X10'].includes(qmStart1.payload.mapId), 'Quick Match mapId must be a valid map');
  rm.handleDisconnect(q1);

  console.log('  ✓ [TEST 7] Hệ thống Bản Đồ 12x12, Biển Băng 12x26 (8 ô băng/bên), luật địa hình & đồng bộ Online chuẩn xác.');
}

console.log('\n===============================================================');
console.log('ALL 7/7 CORE & SERVER TEST SUITES PASSED (0 ERRORS)');
console.log('===============================================================');

