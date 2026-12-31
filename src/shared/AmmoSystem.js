import {
  isInBounds,
  isTerrainBlocked,
  getGridWidth,
  getGridHeight,
  isFleetDefeated,
  isCommandBaseId
} from './BoardEngine.js';
import { restoreRandomSkillOnBaseSunk } from './CommanderSkills.js';

/**
 * Fires a single cell impact and returns detailed result for that cell
 */
export function applyCellImpact(targetBoard, x, y) {
  if (!isInBounds(x, y, targetBoard)) return null;
  if (isTerrainBlocked(targetBoard, x, y)) return null;
  const cell = targetBoard.cells[y][x];
  if (cell.isShot) return null;

  cell.isShot = true;
  cell.sonarDetected = false;
  cell.trapArmed = false;
  cell.trapTriggered = false;

  if (!cell.unitId) {
    cell.isHit = false;
    return {
      x,
      y,
      outcome: 'MISS',
      isHit: false,
      unitSunk: null,
      decoyRevealed: null
    };
  }

  const unit = targetBoard.units.find((u) => u.id === cell.unitId);
  cell.isHit = true;
  cell.hiddenHit = false;
  const key = `${x},${y}`;
  const revealedHiddenHits = [];
  if (unit) {
    if (!unit.hitCells.includes(key)) {
      unit.hitCells.push(key);
    }
    // Reveal any concealed prior hit marks on this unit (from Evacuator relocation)
    for (const pt of unit.cells || []) {
      const ucell = targetBoard.cells[pt.y][pt.x];
      if (ucell.hiddenHit) {
        ucell.hiddenHit = false;
        ucell.isShot = true;
        ucell.isHit = true;
        ucell.sonarDetected = false;
        ucell.trapArmed = false;
        ucell.trapTriggered = false;
        revealedHiddenHits.push({ x: pt.x, y: pt.y });
      }
    }
  }

  let unitSunk = null;
  let decoyRevealed = null;

  if (unit && unit.hitCells.length >= unit.size) {
    unit.isSunk = true;
    if (unit.isDecoy) {
      unit.decoyRevealed = true;
      decoyRevealed = {
        id: unit.id,
        name: unit.name,
        cells: unit.cells
      };
    } else {
      unitSunk = {
        id: unit.id,
        name: unit.name,
        size: unit.size,
        cells: unit.cells
      };
    }
  }

  return {
    x,
    y,
    outcome: 'HIT',
    isHit: true,
    unitId: unit ? unit.id : cell.unitId,
    unitSunk,
    decoyRevealed,
    revealedHiddenHits
  };
}

function pickFogDeflectedTarget(defenderBoard, targetX, targetY, rng) {
  const emptyUnshotOther = [];
  const emptyUnshotAll = [];
  const anyUnshot = [];
  const h = getGridHeight(defenderBoard);
  const w = getGridWidth(defenderBoard);
  for (let fy = 0; fy < h; fy++) {
    for (let fx = 0; fx < w; fx++) {
      if (isTerrainBlocked(defenderBoard, fx, fy)) continue;
      const fcell = defenderBoard.cells[fy][fx];
      if (fcell.isShot) continue;
      const pt = { x: fx, y: fy };
      anyUnshot.push(pt);
      if (!fcell.unitId) {
        emptyUnshotAll.push(pt);
        if (fx !== targetX || fy !== targetY) {
          emptyUnshotOther.push(pt);
        }
      }
    }
  }
  const pickPool =
    emptyUnshotOther.length > 0
      ? emptyUnshotOther
      : emptyUnshotAll.length > 0
        ? emptyUnshotAll
        : anyUnshot;
  if (pickPool.length === 0) return null;
  return pickPool[Math.floor(rng() * pickPool.length)];
}

function collectClusterCoords(defenderBoard, centerX, centerY, fogDeflected) {
  const coords = [];
  for (let dy = -1; dy <= 1; dy++) {
    for (let dx = -1; dx <= 1; dx++) {
      const cx = centerX + dx;
      const cy = centerY + dy;
      if (!isInBounds(cx, cy, defenderBoard) || isTerrainBlocked(defenderBoard, cx, cy) || defenderBoard.cells[cy][cx].isShot) continue;
      if (fogDeflected && defenderBoard.cells[cy][cx].unitId) continue;
      coords.push({ x: cx, y: cy });
    }
  }
  if (coords.length === 0 && fogDeflected && !isTerrainBlocked(defenderBoard, centerX, centerY) && !defenderBoard.cells[centerY][centerX].isShot) {
    coords.push({ x: centerX, y: centerY });
  }
  return coords;
}

function collectUnshotBouncePool(defenderBoard, fogDeflected) {
  const pool = [];
  const h = getGridHeight(defenderBoard);
  const w = getGridWidth(defenderBoard);
  for (let y = 0; y < h; y++) {
    for (let x = 0; x < w; x++) {
      if (isTerrainBlocked(defenderBoard, x, y)) continue;
      const rc = defenderBoard.cells[y][x];
      if (rc.isShot) continue;
      if (fogDeflected && rc.unitId) continue;
      pool.push({ x, y });
    }
  }
  return pool;
}

function maybeRestoreSkillOnBaseSunk(attackerBoard, defenderBoard, sunkUnits, rng) {
  if (sunkUnits.length === 0) return null;
  const sunkABasePart = sunkUnits.some((su) => isCommandBaseId(su?.id));
  if (!sunkABasePart) return null;

  const allBasePartsSunk = (defenderBoard.units || []).every(
    (u) => !isCommandBaseId(u?.id) || Boolean(u.isSunk)
  );
  return allBasePartsSunk ? restoreRandomSkillOnBaseSunk(attackerBoard, rng) : null;
}

/**
 * Resolves firing a weapon (STANDARD 1x1, CLUSTER 3x3, or RICOCHET 1 + 2 random unshot cells)
 *
 * Rule:
 * - If at least 1 impacted cell is a HIT (real ship or unrevealed decoy), attacker gets a bonus turn (`keepTurn: true`).
 * - CLUSTER and RICOCHET consume 1 charge.
 */
export function resolveFireShot(attackerBoard, defenderBoard, ammoType, targetX, targetY, rng = Math.random) {
  if (!isInBounds(targetX, targetY, defenderBoard)) {
    return { valid: false, reason: 'Tọa độ nằm ngoài bản đồ.' };
  }

  const type = ammoType || 'STANDARD';
  const impacts = [];

  let effX = targetX;
  let effY = targetY;
  let fogDeflected = false;
  if ((attackerBoard.fogTurnsRemaining || 0) > 0) {
    const pickedFog = pickFogDeflectedTarget(defenderBoard, targetX, targetY, rng);
    if (pickedFog) {
      effX = pickedFog.x;
      effY = pickedFog.y;
      fogDeflected = true;
    }
  }

  if (type === 'STANDARD') {
    if (isTerrainBlocked(defenderBoard, effX, effY)) {
      return { valid: false, reason: 'Không thể bắn vào tảng băng!' };
    }
    if (defenderBoard.cells[effY][effX].isShot) {
      return { valid: false, reason: 'Ô này đã bị bắn trước đó!' };
    }
    const res = applyCellImpact(defenderBoard, effX, effY);
    if (res) impacts.push(res);
  } else if (type === 'CLUSTER') {
    if ((attackerBoard.ammo.CLUSTER || 0) <= 0) {
      return { valid: false, reason: 'Đã hết Tên Lửa 3x3!' };
    }

    const clusterCoords = collectClusterCoords(defenderBoard, effX, effY, fogDeflected);
    if (clusterCoords.length === 0) {
      return { valid: false, reason: 'Toàn bộ vùng 3x3 này đều đã bị bắn!' };
    }

    attackerBoard.ammo.CLUSTER = Math.max(0, (attackerBoard.ammo.CLUSTER || 1) - 1);
    for (const pt of clusterCoords) {
      const res = applyCellImpact(defenderBoard, pt.x, pt.y);
      if (res) impacts.push(res);
    }
  } else if (type === 'RICOCHET') {
    if ((attackerBoard.ammo.RICOCHET || 0) <= 0) {
      return { valid: false, reason: 'Đã hết Ngư Lôi!' };
    }
    if (isTerrainBlocked(defenderBoard, effX, effY)) {
      return { valid: false, reason: 'Không thể bắn ngư lôi vào tảng băng!' };
    }
    if (defenderBoard.cells[effY][effX].isShot) {
      return { valid: false, reason: 'Ô mục tiêu đầu tiên đã bị bắn trước đó!' };
    }

    attackerBoard.ammo.RICOCHET = Math.max(0, (attackerBoard.ammo.RICOCHET || 1) - 1);

    const primaryRes = applyCellImpact(defenderBoard, effX, effY);
    if (primaryRes) {
      primaryRes.bounceIndex = 0;
      impacts.push(primaryRes);
    }

    const unshotPool = collectUnshotBouncePool(defenderBoard, fogDeflected);
    for (let b = 1; b <= 2; b++) {
      if (unshotPool.length === 0) break;
      const randIdx = Math.floor(rng() * unshotPool.length);
      const picked = unshotPool.splice(randIdx, 1)[0];
      const bounceRes = applyCellImpact(defenderBoard, picked.x, picked.y);
      if (bounceRes) {
        bounceRes.bounceIndex = b;
        impacts.push(bounceRes);
      }
    }
  } else {
    return { valid: false, reason: 'Loại đạn không hợp lệ.' };
  }

  const anyHit = impacts.some((imp) => imp.isHit);
  const sunkUnits = impacts.filter((imp) => imp.unitSunk).map((imp) => imp.unitSunk);
  const revealedDecoys = impacts.filter((imp) => imp.decoyRevealed).map((imp) => imp.decoyRevealed);
  const gameOver = isFleetDefeated(defenderBoard);

  const restoredSkill = gameOver
    ? null
    : maybeRestoreSkillOnBaseSunk(attackerBoard, defenderBoard, sunkUnits, rng);

  if (fogDeflected && attackerBoard.fogTurnsRemaining > 0) {
    attackerBoard.fogTurnsRemaining = Math.max(0, attackerBoard.fogTurnsRemaining - 1);
  }

  const phantomTriggered = revealedDecoys.length > 0;

  return {
    valid: true,
    ammoType: type,
    targetX: effX,
    targetY: effY,
    fogDeflected,
    impacts,
    anyHit,
    keepTurn: anyHit && !gameOver && !phantomTriggered,
    sunkUnits,
    revealedDecoys,
    restoredSkill,
    gameOver
  };
}

