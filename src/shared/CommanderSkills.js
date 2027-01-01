import { PHANTOM_SHIP_TEMPLATE, TRAP_MAX_COUNT } from './constants.js';
import {
  createUnitFromTemplate,
  isInBounds,
  isTerrainBlocked,
  canPlaceUnit,
  placeUnitOnGrid,
  removeUnitFromGrid,
  autoPlaceFleet
} from './BoardEngine.js';

/**
 * Creates a linear horizontal shape of length `len`
 */
function makeLinearShape(len) {
  const shape = [];
  for (let i = 0; i < len; i++) {
    shape.push({ dx: i, dy: 0 });
  }
  return shape;
}

/**
 * DEPLOYMENT SKILL 1: Kael Vance - PHÂN TÁCH (SPLITTER)
 * Splits a unit of size > 1 into 2 smaller independent units:
 * - size 5 -> 3 + 2
 * - size 4 -> 2 + 2
 * - size 3 -> 2 + 1
 * - size 2 -> 1 + 1
 */
export function useSplitterSkill(board, targetUnitId) {
  if (board.commanderId !== 'SPLITTER') {
    return { valid: false, reason: 'Chỉ huy hiện tại không có kỹ năng Phân Tách.' };
  }
  if (board.skillUsed) {
    return { valid: false, reason: 'Kỹ năng Phân Tách đã được sử dụng!' };
  }

  const unitIdx = board.units.findIndex((u) => u.id === targetUnitId);
  if (unitIdx === -1) {
    return { valid: false, reason: 'Không tìm thấy đơn vị cần phân tách.' };
  }

  const unit = board.units[unitIdx];
  if (unit.size <= 1) {
    return { valid: false, reason: 'Đơn vị phải lớn hơn 1 ô mới có thể phân tách!' };
  }

  const wasPlaced = unit.placed;
  removeUnitFromGrid(board, unit.id);

  const sizeA = Math.ceil(unit.size / 2);
  const sizeB = Math.floor(unit.size / 2);
  const baseLabel = unit.shortName || unit.name;

  const partA = createUnitFromTemplate(unit, {
    id: `${unit.id}_split_a`,
    type: 'ship',
    name: `${baseLabel} [A]`,
    shortName: `${baseLabel} [A]`,
    size: sizeA,
    rotatable: sizeA > 1,
    isDecoy: false,
    isSplitPart: true,
    shape: makeLinearShape(sizeA)
  });

  const partB = createUnitFromTemplate(unit, {
    id: `${unit.id}_split_b`,
    type: 'ship',
    name: `${baseLabel} [B]`,
    shortName: `${baseLabel} [B]`,
    size: sizeB,
    rotatable: sizeB > 1,
    isDecoy: false,
    isSplitPart: true,
    shape: makeLinearShape(sizeB)
  });

  board.units.splice(unitIdx, 1, partA, partB);
  board.skillUsed = true;

  if (wasPlaced) {
    autoPlaceFleet(board, false);
  }

  return {
    valid: true,
    skill: 'SPLITTER',
    originalUnitId: targetUnitId,
    createdUnits: [partA, partB]
  };
}

/**
 * DEPLOYMENT SKILL 2: Vespera Noctis - THUYỀN MA (PHANTOM)
 * Adds a 3-cell Phantom Ship decoy to the player's fleet.
 */
export function usePhantomSkill(board, autoPlace = true) {
  if (board.commanderId !== 'PHANTOM') {
    return { valid: false, reason: 'Chỉ huy hiện tại không có kỹ năng Thuyền Ma.' };
  }
  if (board.skillUsed) {
    return { valid: false, reason: 'Thuyền Ma đã được triệu hồi!' };
  }

  const phantomUnit = createUnitFromTemplate(PHANTOM_SHIP_TEMPLATE, {
    isDecoy: true,
    isSplitPart: false
  });

  board.units.push(phantomUnit);
  board.skillUsed = true;

  if (autoPlace) {
    autoPlaceFleet(board, false);
  }

  return {
    valid: true,
    skill: 'PHANTOM',
    phantomUnit
  };
}

/**
 * DEPLOYMENT SKILL 3: Trần Đại Nghĩa - BẪY CẢM BIẾN (TRAPPER)
 * Places up to 6 1x1 sensor traps on the opponent's 10x10 board during deployment.
 */
export function useTrapperSkill(board, trapCoords = []) {
  if (board.commanderId !== 'TRAPPER') {
    return { valid: false, reason: 'Chỉ huy hiện tại không có kỹ năng Bẫy Cảm Biến.' };
  }
  if (!Array.isArray(trapCoords) || trapCoords.length === 0) {
    return { valid: false, reason: 'Hãy chọn ít nhất 1 ô để đặt bẫy cảm biến!' };
  }

  const uniqueTraps = [];
  const seen = new Set();
  for (const pt of trapCoords) {
    const tx = Number(pt.x);
    const ty = Number(pt.y);
    if (!isInBounds(tx, ty, board)) {
      return { valid: false, reason: 'Tọa độ đặt bẫy nằm ngoài bản đồ.' };
    }
    const key = `${tx},${ty}`;
    if (!seen.has(key)) {
      seen.add(key);
      uniqueTraps.push({ x: tx, y: ty });
      if (uniqueTraps.length >= TRAP_MAX_COUNT) break;
    }
  }

  board.plannedTraps = uniqueTraps;
  board.skillUsed = true;
  return {
    valid: true,
    skill: 'TRAPPER',
    traps: uniqueTraps
  };
}

/**
 * Applies a player's planned traps onto the opponent's board at battle start.
 */
export function applyPlannedTrapsToEnemy(trapperBoard, enemyBoard) {
  const traps = Array.isArray(trapperBoard.plannedTraps) ? trapperBoard.plannedTraps : [];
  const triggeredCells = [];
  for (const pt of traps) {
    const tx = Number(pt.x);
    const ty = Number(pt.y);
    if (!isInBounds(tx, ty, enemyBoard) || isTerrainBlocked(enemyBoard, tx, ty)) continue;
    const cell = enemyBoard.cells[ty][tx];
    if (cell.isShot) continue;
    cell.trapArmed = true;
    if (cell.unitId) {
      cell.trapTriggered = true;
      triggeredCells.push({ x: tx, y: ty });
    } else {
      cell.trapTriggered = false;
    }
  }
  return {
    armedCount: traps.length,
    triggeredCells
  };
}

/**
 * BATTLE SKILL 3: Akira Sato - DI TẢN (EVACUATOR)
 * Relocates any unsunk friendly unit (including damaged ones) to a new valid unshot location.
 * Preserves existing hit segments as hidden hits, clears old shot traces, and reveals all hits when struck again.
 */
export function useEvacuatorSkill(board, unitId, newAnchorX, newAnchorY, newOrientation = 'H') {
  if (board.commanderId !== 'EVACUATOR') {
    return { valid: false, reason: 'Chỉ huy hiện tại không có kỹ năng Di Tản.' };
  }
  if (board.skillUsed) {
    return { valid: false, reason: 'Kỹ năng Di Tản đã được sử dụng!' };
  }

  const unit = board.units.find((u) => u.id === unitId);
  if (!unit) {
    return { valid: false, reason: 'Không tìm thấy đơn vị cần di tản.' };
  }
  if (unit.isSunk) {
    return { valid: false, reason: 'Không thể di tản đơn vị đã bị đánh chìm!' };
  }

  const canMove = canPlaceUnit(board, unit, newAnchorX, newAnchorY, newOrientation, {
    ignoreUnitId: unit.id,
    forbidShotCells: true
  });

  if (!canMove) {
    return {
      valid: false,
      reason: 'Vị trí di tản không hợp lệ (tràn biên, trùng tàu khác hoặc ô đã bị địch bắn)!'
    };
  }

  // Record which local segment indices of the unit were already hit
  const oldCells = unit.cells.map((pt) => ({ x: pt.x, y: pt.y }));
  const oldHitSet = new Set(unit.hitCells || []);
  const hitIndices = [];
  for (let i = 0; i < oldCells.length; i++) {
    const key = `${oldCells[i].x},${oldCells[i].y}`;
    if (oldHitSet.has(key)) {
      hitIndices.push(i);
    }
  }

  // Clear old shot/hit/sonar traces on the vacated cells (keep trapArmed, clear trapTriggered since unit left)
  for (const pt of oldCells) {
    const oldCell = board.cells[pt.y][pt.x];
    oldCell.isShot = false;
    oldCell.isHit = false;
    oldCell.hiddenHit = false;
    oldCell.sonarDetected = false;
    oldCell.sonarScanned = false;
    oldCell.trapTriggered = false;
  }

  placeUnitOnGrid(board, unit.id, newAnchorX, newAnchorY, newOrientation, {
    forbidShotCells: true
  });

  // Trigger any armed enemy traps on the newly occupied cells
  for (const pt of unit.cells) {
    const ncell = board.cells[pt.y][pt.x];
    if (ncell.trapArmed && !ncell.isShot) {
      ncell.trapTriggered = true;
    }
  }

  // Preserve hit damage at new cells as hidden hits until enemy hits the unit again
  const newHitCells = [];
  for (const idx of hitIndices) {
    if (idx >= 0 && idx < unit.cells.length) {
      const npt = unit.cells[idx];
      newHitCells.push(`${npt.x},${npt.y}`);
      const newCell = board.cells[npt.y][npt.x];
      newCell.isShot = false;
      newCell.isHit = false;
      newCell.hiddenHit = true;
    }
  }
  unit.hitCells = newHitCells;

  board.skillUsed = true;
  board.lastEvac = {
    unitId: unit.id,
    oldCells,
    newCells: unit.cells.map((pt) => ({ x: pt.x, y: pt.y }))
  };

  return {
    valid: true,
    skill: 'EVACUATOR',
    unitId: unit.id,
    oldCells,
    newCells: unit.cells,
    preservedHits: newHitCells.length
  };
}

/**
 * BATTLE SKILL 4: Lyra Chen - QUÉT SONAR (SONAR)
 * Scans a 3x3 area on the enemy board and reveals which unshot cells contain enemy units.
 */
export function useSonarSkill(attackerBoard, defenderBoard, centerX, centerY) {
  if (attackerBoard.commanderId !== 'SONAR') {
    return { valid: false, reason: 'Chỉ huy hiện tại không có kỹ năng Quét Sonar.' };
  }
  if (attackerBoard.skillUsed) {
    return { valid: false, reason: 'Kỹ năng Quét Sonar đã được sử dụng!' };
  }
  if (!isInBounds(centerX, centerY, defenderBoard)) {
    return { valid: false, reason: 'Tọa độ quét Sonar nằm ngoài bản đồ.' };
  }

  const scannedCells = [];
  const detectedCells = [];

  for (let dy = -1; dy <= 1; dy++) {
    for (let dx = -1; dx <= 1; dx++) {
      const cx = centerX + dx;
      const cy = centerY + dy;
      if (isInBounds(cx, cy, defenderBoard)) {
        const cell = defenderBoard.cells[cy][cx];
        cell.sonarScanned = true;
        const hasUnit = !isTerrainBlocked(defenderBoard, cx, cy) && Boolean(cell.unitId) && !cell.isShot;
        if (hasUnit) {
          cell.sonarDetected = true;
          detectedCells.push({ x: cx, y: cy });
        }
        scannedCells.push({ x: cx, y: cy, detected: hasUnit });
      }
    }
  }

  attackerBoard.skillUsed = true;

  return {
    valid: true,
    skill: 'SONAR',
    centerX,
    centerY,
    scannedCells,
    detectedCells
  };
}

/**
 * BATTLE SKILL 5: Viktor Krane - SƯƠNG MÙ (FOG)
 * Covers the opponent's observation radar in thick smoke for 2 of the opponent's turns.
 */
export function useFogSkill(attackerBoard, defenderBoard, topLeftX = 0, topLeftY = 0) {
  if (attackerBoard.commanderId !== 'FOG') {
    return { valid: false, reason: 'Chỉ huy hiện tại không có kỹ năng Sương Mù.' };
  }
  if (attackerBoard.skillUsed) {
    return { valid: false, reason: 'Kỹ năng Sương Mù đã được sử dụng!' };
  }
  const tx = Number(topLeftX);
  const ty = Number(topLeftY);
  if (!Number.isInteger(tx) || !Number.isInteger(ty) || !isInBounds(tx, ty, attackerBoard)) {
    return { valid: false, reason: 'Tọa độ Sương Mù nằm ngoài bản đồ.' };
  }

  const gw = attackerBoard.gridWidth || (attackerBoard.cells?.[0]?.length || 10);
  const gh = attackerBoard.gridHeight || (attackerBoard.cells?.length || 10);
  const spanW = Math.min(4, gw);
  const spanH = Math.min(4, gh);
  const ax = Math.max(0, Math.min(gw - spanW, tx));
  const ay = Math.max(0, Math.min(gh - spanH, ty));

  const sunkKeys = new Set();
  for (const u of attackerBoard.units || []) {
    if (u.isSunk) {
      for (const pt of u.cells || []) {
        sunkKeys.add(`${pt.x},${pt.y}`);
      }
    }
  }

  const zoneCells = [];
  const clearedCells = [];
  for (let cy = ay; cy < ay + spanH; cy++) {
    for (let cx = ax; cx < ax + spanW; cx++) {
      zoneCells.push({ x: cx, y: cy });
      const cell = attackerBoard.cells?.[cy]?.[cx];
      if (!cell || (cell.terrain && cell.terrain !== 'NONE') || sunkKeys.has(`${cx},${cy}`)) {
        continue;
      }
      const hadTrace = Boolean(cell.isShot || cell.sonarDetected || cell.trapTriggered);
      cell.sonarDetected = false;
      cell.sonarScanned = false;
      if (cell.trapTriggered) {
        cell.trapTriggered = false;
        cell.trapArmed = false;
      }
      if (cell.isShot) {
        if (cell.isHit) {
          cell.isShot = false;
          cell.isHit = false;
          cell.hiddenHit = true;
        } else {
          cell.isShot = false;
          cell.isHit = false;
        }
      }
      if (hadTrace) {
        clearedCells.push({ x: cx, y: cy });
      }
    }
  }

  attackerBoard.skillUsed = true;
  attackerBoard.lastFogZone = {
    x: ax,
    y: ay,
    width: spanW,
    height: spanH,
    clearedCount: clearedCells.length
  };
  defenderBoard.fogTurnsRemaining = 2;

  return {
    valid: true,
    skill: 'FOG',
    fogTurnsRemaining: defenderBoard.fogTurnsRemaining,
    anchorX: ax,
    anchorY: ay,
    zoneCells,
    clearedCells,
    clearedCount: clearedCells.length
  };
}

/**
 * UNIVERSAL TACTICAL SKILL: PHÁO SÁNG TRINH SÁT (FLARE 3x3)
 * Scans a 3x3 region and reports ONLY whether an enemy unit is present (no exact cell revealed).
 */
export function useFlareSkill(attackerBoard, defenderBoard, centerX, centerY) {
  if ((attackerBoard.fogTurnsRemaining || 0) > 0) {
    return { valid: false, reason: 'Sương mù dày đặc đang vô hiệu hóa Pháo Sáng Trinh Sát!' };
  }
  if ((attackerBoard.ammo.FLARE || 0) <= 0) {
    return { valid: false, reason: 'Đã hết Pháo Sáng Trinh Sát!' };
  }
  if (!isInBounds(centerX, centerY, defenderBoard)) {
    return { valid: false, reason: 'Tọa độ pháo sáng nằm ngoài bản đồ.' };
  }

  const scannedCells = [];
  let enemyDetected = false;
  for (let dy = -1; dy <= 1; dy++) {
    for (let dx = -1; dx <= 1; dx++) {
      const cx = centerX + dx;
      const cy = centerY + dy;
      if (isInBounds(cx, cy, defenderBoard)) {
        scannedCells.push({ x: cx, y: cy });
        if (isTerrainBlocked(defenderBoard, cx, cy)) continue;
        const cell = defenderBoard.cells[cy][cx];
        if (cell.unitId && !cell.isShot) {
          enemyDetected = true;
        }
      }
    }
  }

  attackerBoard.ammo.FLARE = Math.max(0, (attackerBoard.ammo.FLARE || 1) - 1);
  return {
    valid: true,
    skill: 'FLARE',
    centerX,
    centerY,
    scannedCells,
    enemyDetected
  };
}

/**
 * Restores 1 random universal tactical charge (CLUSTER, RICOCHET, or FLARE) on `board`
 * when the opponent's Command Base is sunk. Never restores commander signature skills.
 */
export function restoreRandomSkillOnBaseSunk(board, rng = Math.random) {
  const usedPool = [];
  if ((board.ammo.CLUSTER || 0) <= 0) usedPool.push({ id: 'CLUSTER', label: 'Tên Lửa 3x3' });
  if ((board.ammo.RICOCHET || 0) <= 0) usedPool.push({ id: 'RICOCHET', label: 'Ngư Lôi +2' });
  if ((board.ammo.FLARE || 0) <= 0) usedPool.push({ id: 'FLARE', label: 'Pháo Sáng Trinh Sát' });

  const pool = usedPool.length > 0
    ? usedPool
    : [
        { id: 'CLUSTER', label: 'Tên Lửa 3x3' },
        { id: 'RICOCHET', label: 'Ngư Lôi +2' },
        { id: 'FLARE', label: 'Pháo Sáng Trinh Sát' }
      ];

  const picked = pool[Math.floor(rng() * pool.length)];
  board.ammo[picked.id] = (board.ammo[picked.id] || 0) + 1;

  return {
    skillId: picked.id,
    skillLabel: picked.label
  };
}

