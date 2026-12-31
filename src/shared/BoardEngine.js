import {
  GRID_SIZE,
  UNIT_TEMPLATES,
  TOTAL_BASE_CELLS,
  TERRAIN_NONE,
  TERRAIN_ICEBERG,
  DEFAULT_MAP_ID,
  getMapConfig
} from './constants.js';

/**
 * Creates a standardized unit state object from a template (or split-part spec)
 */
export function createUnitFromTemplate(tpl, overrides = {}) {
  const shape = (overrides.shape || tpl.shape || []).map((pt) => ({
    dx: pt.dx,
    dy: pt.dy
  }));
  return {
    id: overrides.id ?? tpl.id,
    type: overrides.type ?? tpl.type,
    name: overrides.name ?? tpl.name,
    shortName: overrides.shortName ?? tpl.shortName,
    size: overrides.size ?? tpl.size,
    rotatable: overrides.rotatable ?? tpl.rotatable,
    isDecoy: Boolean(overrides.isDecoy ?? tpl.isDecoy),
    isSplitPart: Boolean(overrides.isSplitPart ?? false),
    shape,
    color: overrides.color ?? tpl.color,
    placed: false,
    anchorX: -1,
    anchorY: -1,
    orientation: 'H', // 'H' or 'V'
    cells: [],        // [{x, y}]
    hitCells: [],     // ["x,y"]
    isSunk: false,
    decoyRevealed: false
  };
}

/**
 * Checks if a unit ID belongs to the Command Base (intact or split half)
 */
export function isCommandBaseId(unitId) {
  const id = String(unitId || '');
  return id === 'command_base' || id.startsWith('command_base_split_');
}

/**
 * Creates a fresh fleet of 6 base units (22 cells total)
 */
export function createInitialFleet() {
  return UNIT_TEMPLATES.map((tpl) => createUnitFromTemplate(tpl));
}

export function getGridWidth(board) {
  if (board && typeof board.gridWidth === 'number') return board.gridWidth;
  if (board && Array.isArray(board.cells) && Array.isArray(board.cells[0])) return board.cells[0].length;
  return GRID_SIZE;
}

export function getGridHeight(board) {
  if (board && typeof board.gridHeight === 'number') return board.gridHeight;
  if (board && Array.isArray(board.cells) && board.cells.length > 0) return board.cells.length;
  return GRID_SIZE;
}

export function isInBounds(x, y, board = null) {
  const w = board ? getGridWidth(board) : GRID_SIZE;
  const h = board ? getGridHeight(board) : GRID_SIZE;
  return x >= 0 && x < w && y >= 0 && y < h;
}

export function isTerrainBlocked(board, x, y) {
  if (!isInBounds(x, y, board)) return true;
  const cell = board.cells[y][x];
  return Boolean(cell && cell.terrain && cell.terrain !== TERRAIN_NONE);
}

function seededNext(state) {
  state[0] = (Math.imul(state[0] >>> 0, 1664525) + 1013904223) >>> 0;
  return state[0];
}

export function generateIcebergCoords(width, height, totalCells, mapSeed = 0, sideIndex = 0) {
  if (totalCells <= 0 || width <= 0 || height <= 0) return [];
  const state = [(((mapSeed ^ Math.imul(sideIndex, 2654435761)) + 1337) >>> 0)];
  const occupied = new Set();
  const result = [];

  // Partition totalCells == 8 into 2..5 distinct iceberg blocks
  let clusterSizes = [];
  if (totalCells === 8) {
    const presets = [
      [4, 4],
      [4, 2, 2],
      [3, 3, 2],
      [4, 3, 1],
      [3, 2, 2, 1],
      [2, 2, 2, 2],
      [4, 2, 1, 1],
      [3, 3, 1, 1],
      [3, 2, 1, 1, 1],
      [2, 2, 2, 1, 1]
    ];
    clusterSizes = presets[seededNext(state) % presets.length];
  } else {
    let rem = totalCells;
    while (rem > 0) {
      const sz = Math.min(rem, rem >= 3 ? 3 : rem);
      clusterSizes.push(sz);
      rem -= sz;
    }
  }

  const dirs = [
    { dx: 1, dy: 0 },
    { dx: -1, dy: 0 },
    { dx: 0, dy: 1 },
    { dx: 0, dy: -1 }
  ];

  for (const targetSz of clusterSizes) {
    const cluster = [];
    const clusterSet = new Set();
    let seedPt = null;

    for (let attempt = 0; attempt < 120; attempt++) {
      const rx = seededNext(state) % width;
      const ry = seededNext(state) % height;
      const key = `${rx},${ry}`;
      if (occupied.has(key)) continue;
      let touchesOther = false;
      for (let dy = -1; dy <= 1 && !touchesOther; dy++) {
        for (let dx = -1; dx <= 1; dx++) {
          if (occupied.has(`${rx + dx},${ry + dy}`)) {
            touchesOther = true;
            break;
          }
        }
      }
      if (!touchesOther) {
        seedPt = { x: rx, y: ry };
        break;
      }
    }

    if (!seedPt) {
      for (let attempt = 0; attempt < 120; attempt++) {
        const rx = seededNext(state) % width;
        const ry = seededNext(state) % height;
        const key = `${rx},${ry}`;
        if (occupied.has(key)) continue;
        let orthoTouch = false;
        for (const d of dirs) {
          if (occupied.has(`${rx + d.dx},${ry + d.dy}`)) {
            orthoTouch = true;
            break;
          }
        }
        if (!orthoTouch) {
          seedPt = { x: rx, y: ry };
          break;
        }
      }
    }

    if (seedPt) {
      cluster.push(seedPt);
      const skey = `${seedPt.x},${seedPt.y}`;
      clusterSet.add(skey);
      occupied.add(skey);
    }

    let growGuard = 0;
    while (cluster.length < targetSz && growGuard < 80 && cluster.length > 0) {
      growGuard++;
      const basePt = cluster[seededNext(state) % cluster.length];
      const d = dirs[seededNext(state) % dirs.length];
      const nx = basePt.x + d.dx;
      const ny = basePt.y + d.dy;
      if (nx < 0 || nx >= width || ny < 0 || ny >= height) continue;
      const nkey = `${nx},${ny}`;
      if (occupied.has(nkey)) continue;
      let mergesOther = false;
      for (const nd of dirs) {
        const ok = `${nx + nd.dx},${ny + nd.dy}`;
        if (occupied.has(ok) && !clusterSet.has(ok)) {
          mergesOther = true;
          break;
        }
      }
      if (mergesOther) continue;
      cluster.push({ x: nx, y: ny });
      clusterSet.add(nkey);
      occupied.add(nkey);
    }

    for (const pt of cluster) {
      result.push({ x: pt.x, y: pt.y });
    }
  }

  for (let y = 0; y < height && result.length < totalCells; y++) {
    for (let x = 0; x < width && result.length < totalCells; x++) {
      const key = `${x},${y}`;
      if (!occupied.has(key)) {
        occupied.add(key);
        result.push({ x, y });
      }
    }
  }

  return result;
}

/**
 * Creates a player board state for the given map & seed
 */
export function createPlayerBoard(commanderId = 'SPLITTER', mapId = DEFAULT_MAP_ID, mapSeed = 0, sideIndex = 0) {
  const mcfg = getMapConfig(mapId);
  const width = mcfg.gridWidth || GRID_SIZE;
  const height = mcfg.gridHeight || GRID_SIZE;
  const cells = [];
  for (let y = 0; y < height; y++) {
    const row = [];
    for (let x = 0; x < width; x++) {
      row.push({
        x,
        y,
        terrain: TERRAIN_NONE,
        unitId: null,
        isShot: false,
        isHit: false,
        hiddenHit: false,
        sonarDetected: false,
        sonarScanned: false,
        trapArmed: false,
        trapTriggered: false
      });
    }
    cells.push(row);
  }

  if ((mcfg.icebergCells || 0) > 0) {
    const iceCoords = generateIcebergCoords(width, height, mcfg.icebergCells, mapSeed, sideIndex);
    for (const pt of iceCoords) {
      cells[pt.y][pt.x].terrain = TERRAIN_ICEBERG;
    }
  }

  return {
    commanderId,
    mapId: mcfg.id,
    gridWidth: width,
    gridHeight: height,
    cells,
    units: createInitialFleet(),
    ammo: {
      STANDARD: Infinity,
      CLUSTER: 1,
      RICOCHET: 1,
      FLARE: 1
    },
    skillUsed: false,
    fogTurnsRemaining: 0,
    plannedTraps: []
  };
}

/**
 * Computes the absolute grid coordinates occupied by a unit at (anchorX, anchorY) with orientation
 */
export function getUnitCells(unit, anchorX, anchorY, orientation = 'H') {
  const useOrientation = unit.rotatable ? orientation : 'H';
  return unit.shape.map(({ dx, dy }) => {
    if (useOrientation === 'V') {
      return { x: anchorX - dy, y: anchorY + dx };
    }
    return { x: anchorX + dx, y: anchorY + dy };
  });
}

/**
 * Validates whether a unit can be placed at (anchorX, anchorY) with orientation
 */
export function canPlaceUnit(board, unit, anchorX, anchorY, orientation = 'H', options = {}) {
  const { ignoreUnitId = unit.id, forbidShotCells = false } = options;
  const targetCells = getUnitCells(unit, anchorX, anchorY, orientation);

  for (const { x, y } of targetCells) {
    if (!isInBounds(x, y, board)) {
      return false;
    }
    if (isTerrainBlocked(board, x, y)) {
      return false;
    }
    const cell = board.cells[y][x];
    if (cell.unitId && cell.unitId !== ignoreUnitId) {
      return false;
    }
    if (forbidShotCells && cell.isShot) {
      return false;
    }
  }
  return true;
}

/**
 * Removes a unit from the board grid (keeps it in board.units as unplaced)
 */
export function removeUnitFromGrid(board, unitId) {
  const unit = board.units.find((u) => u.id === unitId);
  if (!unit) return false;

  const h = getGridHeight(board);
  const w = getGridWidth(board);
  for (let y = 0; y < h; y++) {
    for (let x = 0; x < w; x++) {
      if (board.cells[y][x].unitId === unitId) {
        board.cells[y][x].unitId = null;
      }
    }
  }

  unit.placed = false;
  unit.anchorX = -1;
  unit.anchorY = -1;
  unit.cells = [];
  return true;
}

/**
 * Places a unit on the board at (anchorX, anchorY) with orientation
 */
export function placeUnitOnGrid(board, unitId, anchorX, anchorY, orientation = 'H', options = {}) {
  const unit = board.units.find((u) => u.id === unitId);
  if (!unit) return false;

  if (!canPlaceUnit(board, unit, anchorX, anchorY, orientation, { ...options, ignoreUnitId: unitId })) {
    return false;
  }

  removeUnitFromGrid(board, unitId);

  const occupied = getUnitCells(unit, anchorX, anchorY, orientation);
  for (const { x, y } of occupied) {
    board.cells[y][x].unitId = unit.id;
  }

  unit.placed = true;
  unit.anchorX = anchorX;
  unit.anchorY = anchorY;
  unit.orientation = unit.rotatable ? orientation : 'H';
  unit.cells = occupied;
  return true;
}

/**
 * Clears all placed units on the board
 */
export function clearAllPlacements(board) {
  for (const unit of board.units) {
    removeUnitFromGrid(board, unit.id);
  }
}

/**
 * Automatically places all unplaced (or all) units randomly on the 10x10 board
 */
export function autoPlaceFleet(board, resetExisting = true, rng = Math.random) {
  if (resetExisting) {
    clearAllPlacements(board);
  }

  // Sort larger / non-rotatable shapes first for guaranteed placement
  const unitsToPlace = [...board.units]
    .filter((u) => !u.placed)
    .sort((a, b) => b.size - a.size);

  const h = getGridHeight(board);
  const w = getGridWidth(board);
  for (const unit of unitsToPlace) {
    let placed = false;
    const candidates = [];
    const orientations = unit.rotatable ? ['H', 'V'] : ['H'];

    for (const ori of orientations) {
      for (let y = 0; y < h; y++) {
        for (let x = 0; x < w; x++) {
          if (canPlaceUnit(board, unit, x, y, ori)) {
            candidates.push({ x, y, ori });
          }
        }
      }
    }

    if (candidates.length > 0) {
      const choice = candidates[Math.floor(rng() * candidates.length)];
      placeUnitOnGrid(board, unit.id, choice.x, choice.y, choice.ori);
      placed = true;
    }

    if (!placed) {
      return false;
    }
  }

  return areAllUnitsPlaced(board);
}

/**
 * Returns true if every unit in board.units is placed and total real cells == 22
 */
export function areAllUnitsPlaced(board) {
  if (!board.units || board.units.length === 0) return false;
  let realCellsCount = 0;
  for (const u of board.units) {
    if (!u.placed || u.cells.length !== u.size) return false;
    if (!u.isDecoy) {
      realCellsCount += u.size;
    }
  }
  return realCellsCount === TOTAL_BASE_CELLS;
}

/**
 * Calculates remaining intact cells of real units (excluding Phantom decoy)
 */
export function getRemainingRealCells(board) {
  let totalReal = 0;
  let totalHits = 0;
  for (const unit of board.units) {
    if (!unit.isDecoy) {
      totalReal += unit.size;
      totalHits += unit.hitCells.length;
    }
  }
  return Math.max(0, totalReal - totalHits);
}

/**
 * Checks if all real units on a board have been destroyed
 */
export function isFleetDefeated(board) {
  return getRemainingRealCells(board) === 0;
}

