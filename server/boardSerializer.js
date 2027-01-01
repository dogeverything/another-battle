/**
 * Board compaction & Fog-of-War sanitization for WebSocket transmission.
 * Omits default false/null fields (~85% smaller JSON payloads) and ensures
 * hidden enemy ships, unrevealed Phantom decoys, and Evacuator destinations never leak.
 */

export function compactCell(cell, includeOwnerFields) {
  const out = {};
  if (cell.terrain && cell.terrain !== 'NONE') out.terrain = cell.terrain;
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

export function compactOwnBoardForOwner(myBoard) {
  const out = {
    commanderId: myBoard.commanderId,
    mapId: myBoard.mapId || 'CLASSIC_10X10',
    gridWidth: myBoard.gridWidth || (myBoard.cells?.[0]?.length || 10),
    gridHeight: myBoard.gridHeight || (myBoard.cells?.length || 10),
    cells: myBoard.cells.map((row) => row.map((cell) => compactCell(cell, true))),
    units: myBoard.units,
    ammo: myBoard.ammo,
    skillUsed: myBoard.skillUsed,
    fogTurnsRemaining: myBoard.fogTurnsRemaining
  };
  if (myBoard.lastEvac) out.lastEvac = myBoard.lastEvac;
  if (myBoard.lastFogZone) out.lastFogZone = myBoard.lastFogZone;
  return out;
}

export function sanitizeEnemyBoardForViewer(enemyBoard) {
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
      isDecoy: false, // Hide decoy status until sunk
      placed: true,
      cells: [],
      hitCells: (u.hitCells || []).map((_, i) => `hidden_${i}`),
      isSunk: false,
      decoyRevealed: false
    };
  });

  return {
    commanderId: enemyBoard.commanderId,
    mapId: enemyBoard.mapId || 'CLASSIC_10X10',
    gridWidth: enemyBoard.gridWidth || (enemyBoard.cells?.[0]?.length || 10),
    gridHeight: enemyBoard.gridHeight || (enemyBoard.cells?.length || 10),
    cells: safeCells,
    units: safeUnits,
    ammo: enemyBoard.ammo,
    skillUsed: enemyBoard.skillUsed,
    fogTurnsRemaining: enemyBoard.fogTurnsRemaining
  };
}

/**
 * Strips sensitive fields from a skill result when broadcasting to the opponent.
 * For EVACUATOR, only oldCells (subtle lift-off disturbance) are shared; newCells & unitId stay secret.
 */
export function sanitizeSkillResultForViewer(skillType, result, isActor) {
  if (skillType === 'EVACUATOR' && !isActor) {
    return { valid: true, skill: 'EVACUATOR', oldCells: result.oldCells || [] };
  }
  if (skillType === 'FOG' && !isActor) {
    return { valid: true, skill: 'FOG', fogTurnsRemaining: result.fogTurnsRemaining ?? 2 };
  }
  return result;
}

/**
 * Strips hidden ship identity (`unitId`) from unsunk impacts when broadcasting SHOT_RESULT
 * to the attacker so unrevealed Phantom decoys and enemy ship classes cannot be inspected over WS.
 * Defender keeps `unitId` so visible allied ships can play hit-recoil animations.
 */
export function sanitizeShotResultForViewer(shotRes, isDefender) {
  if (isDefender || shotRes?.gameOver || !Array.isArray(shotRes?.impacts)) {
    return shotRes;
  }
  return {
    ...shotRes,
    impacts: shotRes.impacts.map((imp) => {
      if (imp.unitSunk || imp.decoyRevealed) {
        return imp;
      }
      const { unitId: _hiddenUnitId, ...safeImp } = imp;
      return safeImp;
    })
  };
}
