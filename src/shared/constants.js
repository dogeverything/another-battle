/**
 * Core Game Constants for Another Battle
 * Shared between WebSocket Online PvP Server and Unit Tests
 */

export const GRID_SIZE = 10;
export const TOTAL_BASE_CELLS = 22;
export const TRAP_MAX_COUNT = 6;

/**
 * 6 Base Units totaling 22 cells per side:
 * - 1 Command Base (cross '+', 5 cells)
 * - 1 Aircraft Carrier (5 cells)
 * - 1 Battleship (4 cells)
 * - 2 Cruisers (3 cells x 2 = 6 cells)
 * - 1 Scout Ship (2 cells)
 */
export const UNIT_TEMPLATES = [
  {
    id: 'command_base',
    type: 'base',
    name: 'Căn Cứ Chỉ Huy',
    shortName: 'Căn Cứ (+)',
    size: 5,
    rotatable: false,
    shape: [
      { dx: 0, dy: 0 },
      { dx: -1, dy: 0 },
      { dx: 1, dy: 0 },
      { dx: 0, dy: -1 },
      { dx: 0, dy: 1 }
    ],
    color: 0x00f5d4
  },
  {
    id: 'carrier',
    type: 'ship',
    name: 'Tàu Sân Bay',
    shortName: 'Tàu Sân Bay',
    size: 5,
    rotatable: true,
    shape: [
      { dx: 0, dy: 0 },
      { dx: 1, dy: 0 },
      { dx: 2, dy: 0 },
      { dx: 3, dy: 0 },
      { dx: 4, dy: 0 }
    ],
    color: 0x00bbf9
  },
  {
    id: 'battleship',
    type: 'ship',
    name: 'Thiết Giáp Hạm',
    shortName: 'Thiết Giáp',
    size: 4,
    rotatable: true,
    shape: [
      { dx: 0, dy: 0 },
      { dx: 1, dy: 0 },
      { dx: 2, dy: 0 },
      { dx: 3, dy: 0 }
    ],
    color: 0x4ea8de
  },
  {
    id: 'cruiser_1',
    type: 'ship',
    name: 'Tàu Tuần Dương Alpha',
    shortName: 'Tuần Dương α',
    size: 3,
    rotatable: true,
    shape: [
      { dx: 0, dy: 0 },
      { dx: 1, dy: 0 },
      { dx: 2, dy: 0 }
    ],
    color: 0x48bfe3
  },
  {
    id: 'cruiser_2',
    type: 'ship',
    name: 'Tàu Tuần Dương Bravo',
    shortName: 'Tuần Dương β',
    size: 3,
    rotatable: true,
    shape: [
      { dx: 0, dy: 0 },
      { dx: 1, dy: 0 },
      { dx: 2, dy: 0 }
    ],
    color: 0x56cfe1
  },
  {
    id: 'scout',
    type: 'ship',
    name: 'Tàu Do Thám',
    shortName: 'Tàu Do Thám',
    size: 2,
    rotatable: true,
    shape: [
      { dx: 0, dy: 0 },
      { dx: 1, dy: 0 }
    ],
    color: 0x64dfdf
  }
];

export const PHANTOM_SHIP_TEMPLATE = {
  id: 'phantom_decoy',
  type: 'decoy',
  name: 'Thuyền Ma (Mồi Nhử)',
  shortName: 'Thuyền Ma',
  size: 3,
  rotatable: true,
  isDecoy: true,
  shape: [
    { dx: 0, dy: 0 },
    { dx: 1, dy: 0 },
    { dx: 2, dy: 0 }
  ],
  color: 0xc77dff
};

export const COMMANDERS = {
  SPLITTER: {
    id: 'SPLITTER',
    name: 'Kael Vance',
    skillName: 'Phân Tách',
    phase: 'DEPLOY'
  },
  PHANTOM: {
    id: 'PHANTOM',
    name: 'Vespera Noctis',
    skillName: 'Thuyền Ma',
    phase: 'DEPLOY'
  },
  TRAPPER: {
    id: 'TRAPPER',
    name: 'Trần Đại Nghĩa',
    skillName: 'Bẫy Cảm Biến',
    phase: 'DEPLOY'
  },
  EVACUATOR: {
    id: 'EVACUATOR',
    name: 'Akira Sato',
    skillName: 'Di Tản',
    phase: 'BATTLE'
  },
  SONAR: {
    id: 'SONAR',
    name: 'Tử Phi Linh',
    skillName: 'Quét Sonar',
    phase: 'BATTLE'
  },
  FOG: {
    id: 'FOG',
    name: 'Viktor Krane',
    skillName: 'Sương Mù',
    phase: 'BATTLE'
  }
};
