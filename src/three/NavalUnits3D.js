import * as THREE from 'three';

/**
 * High-Detail Procedural 3D Naval Unit Factory for Another Battle (Three.js)
 * Includes National Faction Themes & Waving National Flags on Command Bridges:
 * - SPLITTER (Kael Vance)   : USA (US Navy Haze Gray, AEGIS bridge, Stars & Stripes Flag)
 * - PHANTOM (Vespera Noctis): France (Marine Nationale La Fayette Stealth, French Tricolore Flag)
 * - EVACUATOR (Akira Sato)  : Japan (JMSDF Kure Steel, Pagoda Mast, Rising Sun / Hinomaru Flag)
 * - SONAR (Lyra Chen)       : China (PLAN Type-055 Integrated Mast, Gold Trim, Five-Star Red Flag)
 * - FOG (Viktor Krane)      : Russia (Northern Fleet Kirov Brick-Red Deck, Russian Tricolor Flag)
 */

export const NATIONAL_THEMES = {
  SPLITTER: {
    countryCode: 'US',
    countryName: 'USA',
    hullColor: 0x1e293b,
    lowerHullColor: 0x45121b,
    deckColor: 0x263449,
    superColor: 0x334155,
    trimColor: 0x38bdf8,
    accentColor: 0x60a5fa,
    emblemColor: 0xffffff
  },
  PHANTOM: {
    countryCode: 'FR',
    countryName: 'France',
    hullColor: 0x19152c,
    lowerHullColor: 0x2a1245,
    deckColor: 0x221c3d,
    superColor: 0x2e2552,
    trimColor: 0xc084fc,
    accentColor: 0xe879f9,
    emblemColor: 0xef233c
  },
  EVACUATOR: {
    countryCode: 'JP',
    countryName: 'Japan',
    hullColor: 0x1a2632,
    lowerHullColor: 0x4c111b,
    deckColor: 0x3b2618,
    superColor: 0x2c3b4b,
    trimColor: 0xf43f5e,
    accentColor: 0xfda4af,
    emblemColor: 0xe63946
  },
  SONAR: {
    countryCode: 'CN',
    countryName: 'China',
    hullColor: 0x1c2836,
    lowerHullColor: 0x47151c,
    deckColor: 0x243447,
    superColor: 0x2f4259,
    trimColor: 0xfacc15,
    accentColor: 0xfde047,
    emblemColor: 0xef233c
  },
  FOG: {
    countryCode: 'RU',
    countryName: 'Russia',
    hullColor: 0x1b222c,
    lowerHullColor: 0x3f1319,
    deckColor: 0x4a201a,
    superColor: 0x2a3442,
    trimColor: 0xf97316,
    accentColor: 0xfdba74,
    emblemColor: 0xef233c
  }
};

const flagTextureCache = new Map();
const patternTextureCache = new Map();

function drawStarPolygon(ctx, cx, cy, spikes, outerR, innerR, fillStyle, strokeStyle = null) {
  let rot = (Math.PI / 2) * 3;
  const step = Math.PI / spikes;
  ctx.beginPath();
  ctx.moveTo(cx, cy - outerR);
  for (let i = 0; i < spikes; i++) {
    ctx.lineTo(cx + Math.cos(rot) * outerR, cy + Math.sin(rot) * outerR);
    rot += step;
    ctx.lineTo(cx + Math.cos(rot) * innerR, cy + Math.sin(rot) * innerR);
    rot += step;
  }
  ctx.closePath();
  ctx.fillStyle = fillStyle;
  ctx.fill();
  if (strokeStyle) {
    ctx.strokeStyle = strokeStyle;
    ctx.lineWidth = 2;
    ctx.stroke();
  }
}

/**
 * Generates a unique procedural Camouflage & National Ornament CanvasTexture for each Commander
 */
export function getNationalPatternTexture(commanderId = 'SPLITTER') {
  const theme = getNationalTheme(commanderId);
  const code = theme.countryCode;
  if (patternTextureCache.has(code)) {
    return patternTextureCache.get(code);
  }
  if (typeof document === 'undefined') return null;

  const canvas = document.createElement('canvas');
  canvas.width = 256;
  canvas.height = 128;
  const ctx = canvas.getContext('2d');

  if (code === 'US') {
    // USA: Dark Gunmetal + Angular Dazzle Camo Stripes + White Navy Star Roundel & Chevrons
    ctx.fillStyle = '#1b2638';
    ctx.fillRect(0, 0, 256, 128);
    ctx.fillStyle = '#283b57';
    for (let x = -40; x < 260; x += 48) {
      ctx.beginPath();
      ctx.moveTo(x, 0);
      ctx.lineTo(x + 22, 0);
      ctx.lineTo(x + 54, 128);
      ctx.lineTo(x + 32, 128);
      ctx.closePath();
      ctx.fill();
    }
    // Twin tactical chevrons
    ctx.strokeStyle = '#38bdf8';
    ctx.lineWidth = 4;
    for (const cx of [70, 190]) {
      ctx.beginPath();
      ctx.moveTo(cx - 18, 22);
      ctx.lineTo(cx + 14, 64);
      ctx.lineTo(cx - 18, 106);
      ctx.stroke();
    }
    // US Navy Star Roundel
    ctx.fillStyle = '#0f172a';
    ctx.beginPath();
    ctx.arc(128, 64, 26, 0, Math.PI * 2);
    ctx.fill();
    ctx.strokeStyle = '#38bdf8';
    ctx.lineWidth = 2.5;
    ctx.stroke();
    drawStarPolygon(ctx, 128, 64, 5, 20, 8.5, '#ffffff');
  } else if (code === 'FR') {
    // France: Obsidian Violet + Stealth Hexagonal Honeycomb Grid & Twin Diamond Fleur Chevrons
    ctx.fillStyle = '#161129';
    ctx.fillRect(0, 0, 256, 128);
    ctx.strokeStyle = 'rgba(192, 132, 252, 0.38)';
    ctx.lineWidth = 1.6;
    const r = 14;
    for (let y = 0; y < 140; y += 22) {
      for (let x = 0; x < 270; x += 26) {
        const ox = (Math.floor(y / 22) % 2) * 13;
        ctx.beginPath();
        for (let s = 0; s < 6; s++) {
          const a = (s * Math.PI) / 3;
          const px = x + ox + Math.cos(a) * r;
          const py = y + Math.sin(a) * r;
          if (s === 0) ctx.moveTo(px, py);
          else ctx.lineTo(px, py);
        }
        ctx.closePath();
        ctx.stroke();
      }
    }
    // Diamond stealth emblem
    for (const dx of [76, 128, 180]) {
      ctx.fillStyle = dx === 128 ? '#e879f9' : '#7e22ce';
      ctx.beginPath();
      ctx.moveTo(dx, 32);
      ctx.lineTo(dx + 22, 64);
      ctx.lineTo(dx, 96);
      ctx.lineTo(dx - 22, 64);
      ctx.closePath();
      ctx.fill();
      ctx.strokeStyle = '#f5d0fe';
      ctx.lineWidth = 2;
      ctx.stroke();
    }
  } else if (code === 'JP') {
    // Japan: Dark Charcoal & Teak Plank Lines + Bold Crimson Rising Sun Rays Pattern
    ctx.fillStyle = '#231c18';
    ctx.fillRect(0, 0, 256, 128);
    ctx.strokeStyle = 'rgba(255, 255, 255, 0.08)';
    ctx.lineWidth = 1;
    for (let y = 8; y < 128; y += 8) {
      ctx.beginPath();
      ctx.moveTo(0, y);
      ctx.lineTo(256, y);
      ctx.stroke();
    }
    // Rising Sun Rays from center
    ctx.save();
    ctx.strokeStyle = 'rgba(225, 29, 72, 0.65)';
    ctx.lineWidth = 7;
    for (let i = 0; i < 16; i++) {
      const a = (i * Math.PI) / 8;
      ctx.beginPath();
      ctx.moveTo(128, 64);
      ctx.lineTo(128 + Math.cos(a) * 140, 64 + Math.sin(a) * 140);
      ctx.stroke();
    }
    ctx.restore();
    ctx.fillStyle = '#e11d48';
    ctx.beginPath();
    ctx.arc(128, 64, 22, 0, Math.PI * 2);
    ctx.fill();
    ctx.strokeStyle = '#fde047';
    ctx.lineWidth = 2.5;
    ctx.stroke();
  } else if (code === 'CN') {
    // China: Dark Slate + Naval Digital Pixel Camo + Golden Imperial Fretwork Border & Gold Star
    ctx.fillStyle = '#18222f';
    ctx.fillRect(0, 0, 256, 128);
    const cell = 12;
    for (let y = 0; y < 128; y += cell) {
      for (let x = 0; x < 256; x += cell) {
        const hash = ((x * 17 + y * 31) % 7);
        if (hash === 0 || hash === 3) {
          ctx.fillStyle = hash === 0 ? '#24364d' : '#2e4763';
          ctx.fillRect(x, y, cell, cell);
        }
      }
    }
    // Golden decorative border & center star
    ctx.strokeStyle = '#facc15';
    ctx.lineWidth = 3;
    ctx.strokeRect(10, 10, 236, 108);
    ctx.strokeRect(16, 16, 224, 96);
    drawStarPolygon(ctx, 128, 64, 5, 22, 9, '#facc15', '#dc2626');
  } else if (code === 'RU') {
    // Russia: Dark Iron + Angular Arctic Splinter Camo + St. Andrew Cross (X) & Red Star
    ctx.fillStyle = '#1a2029';
    ctx.fillRect(0, 0, 256, 128);
    // Splinter polygons
    const polys = [
      [[0, 0], [70, 0], [45, 65], [0, 40]],
      [[85, 0], [160, 0], [130, 55], [75, 45]],
      [[175, 0], [256, 0], [256, 55], [190, 40]],
      [[20, 75], [95, 65], [115, 128], [0, 128]],
      [[145, 70], [235, 60], [256, 128], [135, 128]]
    ];
    polys.forEach((pts, idx) => {
      ctx.fillStyle = idx % 2 === 0 ? '#2a3444' : '#3b211e';
      ctx.beginPath();
      ctx.moveTo(pts[0][0], pts[0][1]);
      pts.slice(1).forEach(([px, py]) => ctx.lineTo(px, py));
      ctx.closePath();
      ctx.fill();
    });
    // Diagonal St. Andrew Cross stripes
    ctx.strokeStyle = 'rgba(249, 115, 22, 0.55)';
    ctx.lineWidth = 6;
    ctx.beginPath();
    ctx.moveTo(20, 14);
    ctx.lineTo(236, 114);
    ctx.moveTo(236, 14);
    ctx.lineTo(20, 114);
    ctx.stroke();
    // Iconic Russian Red Star with white & gold border
    drawStarPolygon(ctx, 128, 64, 5, 23, 9.5, '#dc2626', '#ffffff');
  }

  const tex = new THREE.CanvasTexture(canvas);
  tex.colorSpace = THREE.SRGBColorSpace;
  tex.wrapS = THREE.RepeatWrapping;
  tex.wrapT = THREE.RepeatWrapping;
  tex.needsUpdate = true;
  patternTextureCache.set(code, tex);
  return tex;
}

export function getNationalTheme(commanderId = 'SPLITTER') {
  return NATIONAL_THEMES[commanderId] || NATIONAL_THEMES.SPLITTER;
}

/**
 * Generates a crisp procedural CanvasTexture for each Commander's National Flag
 */
export function getNationalFlagTexture(commanderId = 'SPLITTER') {
  const theme = getNationalTheme(commanderId);
  const code = theme.countryCode;
  if (flagTextureCache.has(code)) {
    return flagTextureCache.get(code);
  }
  if (typeof document === 'undefined') return null;

  const canvas = document.createElement('canvas');
  canvas.width = 96;
  canvas.height = 60;
  const ctx = canvas.getContext('2d');

  if (code === 'US') {
    // USA: 13 red/white stripes + blue canton with stars
    for (let i = 0; i < 13; i++) {
      ctx.fillStyle = i % 2 === 0 ? '#d90429' : '#ffffff';
      ctx.fillRect(0, (i * 60) / 13, 96, Math.ceil(60 / 13));
    }
    ctx.fillStyle = '#002868';
    ctx.fillRect(0, 0, 44, 33);
    ctx.fillStyle = '#ffffff';
    for (let r = 0; r < 4; r++) {
      for (let c = 0; c < 5; c++) {
        ctx.beginPath();
        ctx.arc(6 + c * 8, 5 + r * 7.5, 1.8, 0, Math.PI * 2);
        ctx.fill();
      }
    }
  } else if (code === 'FR') {
    // France: Vertical Blue - White - Red
    ctx.fillStyle = '#002654';
    ctx.fillRect(0, 0, 32, 60);
    ctx.fillStyle = '#ffffff';
    ctx.fillRect(32, 0, 32, 60);
    ctx.fillStyle = '#ed2939';
    ctx.fillRect(64, 0, 32, 60);
  } else if (code === 'JP') {
    // Japan Naval / Hinomaru: White field with crimson sun & rays
    ctx.fillStyle = '#ffffff';
    ctx.fillRect(0, 0, 96, 60);
    ctx.strokeStyle = '#d90429';
    ctx.lineWidth = 3.5;
    const cx = 42;
    const cy = 30;
    for (let a = 0; a < 16; a++) {
      const rad = (a * Math.PI) / 8;
      ctx.beginPath();
      ctx.moveTo(cx, cy);
      ctx.lineTo(cx + Math.cos(rad) * 110, cy + Math.sin(rad) * 110);
      ctx.stroke();
    }
    ctx.fillStyle = '#d90429';
    ctx.beginPath();
    ctx.arc(cx, cy, 14, 0, Math.PI * 2);
    ctx.fill();
  } else if (code === 'CN') {
    // China: Red field with golden stars in canton
    ctx.fillStyle = '#de2910';
    ctx.fillRect(0, 0, 96, 60);
    ctx.fillStyle = '#ffde00';
    ctx.beginPath();
    ctx.arc(18, 18, 7.5, 0, Math.PI * 2);
    ctx.fill();
    const subStars = [
      [32, 7],
      [37, 14],
      [37, 23],
      [32, 30]
    ];
    for (const [sx, sy] of subStars) {
      ctx.beginPath();
      ctx.arc(sx, sy, 2.6, 0, Math.PI * 2);
      ctx.fill();
    }
  } else if (code === 'RU') {
    // Russia: Horizontal White - Blue - Red
    ctx.fillStyle = '#ffffff';
    ctx.fillRect(0, 0, 96, 20);
    ctx.fillStyle = '#0039a6';
    ctx.fillRect(0, 20, 96, 20);
    ctx.fillStyle = '#d52b1e';
    ctx.fillRect(0, 40, 96, 20);
  }

  // Crisp subtle border
  ctx.strokeStyle = 'rgba(255,255,255,0.45)';
  ctx.lineWidth = 2;
  ctx.strokeRect(1, 1, 94, 58);

  const tex = new THREE.CanvasTexture(canvas);
  tex.colorSpace = THREE.SRGBColorSpace;
  tex.needsUpdate = true;
  flagTextureCache.set(code, tex);
  return tex;
}

/**
 * Creates a 3D Flagpole + Waving National Flag mounted on the Command Bridge / Citadel
 */
function createNationalFlagMast(cellSize, commanderId, flagsList, scale = 1.0) {
  const group = new THREE.Group();
  const poleH = cellSize * 0.42 * scale;

  const poleMat = new THREE.MeshStandardMaterial({
    color: 0xe2e8f0,
    metalness: 0.85,
    roughness: 0.2
  });
  const pole = new THREE.Mesh(
    new THREE.CylinderGeometry(cellSize * 0.014 * scale, cellSize * 0.02 * scale, poleH, 6),
    poleMat
  );
  pole.position.y = poleH * 0.5;
  group.add(pole);

  // Golden finial ball at top of flagpole
  const ball = new THREE.Mesh(
    new THREE.SphereGeometry(cellSize * 0.028 * scale, 8, 8),
    new THREE.MeshBasicMaterial({ color: 0xffe66d })
  );
  ball.position.y = poleH;
  group.add(ball);

  // Pivot at top of pole so flag waves in the wind
  const flagPivot = new THREE.Group();
  flagPivot.position.set(0, poleH * 0.78, 0);

  const flagW = cellSize * 0.36 * scale;
  const flagH = cellSize * 0.22 * scale;
  const tex = getNationalFlagTexture(commanderId);
  const flagMat = new THREE.MeshBasicMaterial({
    map: tex || null,
    color: tex ? 0xffffff : getNationalTheme(commanderId).trimColor,
    side: THREE.DoubleSide
  });

  const flagGeo = new THREE.PlaneGeometry(flagW, flagH, 4, 1);
  // Shift geometry so left edge (x=0) attaches to the pole and trails toward -X (stern)
  flagGeo.translate(-flagW / 2, 0, 0);
  const flagMesh = new THREE.Mesh(flagGeo, flagMat);
  flagPivot.add(flagMesh);
  group.add(flagPivot);

  if (flagsList) {
    flagsList.push(flagPivot);
  }

  return group;
}

function createNavLights(length, width, height, isSunk = false) {
  const group = new THREE.Group();
  if (isSunk) return group;

  const portMat = new THREE.MeshBasicMaterial({ color: 0xff3b5c });
  const stbdMat = new THREE.MeshBasicMaterial({ color: 0x22c55e });
  const sternMat = new THREE.MeshBasicMaterial({ color: 0xfef08a });
  const lightGeo = new THREE.SphereGeometry(Math.max(0.028, width * 0.042), 8, 8);

  // Port (left, -z) Red Navigation Light
  const portLight = new THREE.Mesh(lightGeo, portMat);
  portLight.position.set(length * 0.16, height * 1.12, -width * 0.46);
  group.add(portLight);

  // Starboard (right, +z) Green Navigation Light
  const stbdLight = new THREE.Mesh(lightGeo, stbdMat);
  stbdLight.position.set(length * 0.16, height * 1.12, width * 0.46);
  group.add(stbdLight);

  // Stern White/Warm-Yellow Navigation Light
  const sternLight = new THREE.Mesh(lightGeo, sternMat);
  sternLight.position.set(-length * 0.46, height * 1.08, 0);
  group.add(sternLight);

  return group;
}

function createHelipadMarking(radius, yPos, xPos, zPos = 0, isSunk = false) {
  const pad = new THREE.Group();
  const ringMat = new THREE.MeshBasicMaterial({
    color: isSunk ? 0x7f1d1d : 0xf59e0b,
    transparent: true,
    opacity: isSunk ? 0.45 : 0.88,
    side: THREE.DoubleSide
  });
  const ring = new THREE.Mesh(new THREE.RingGeometry(radius * 0.78, radius, 20), ringMat);
  ring.rotation.x = -Math.PI / 2;
  pad.add(ring);

  const barMat = new THREE.MeshBasicMaterial({
    color: isSunk ? 0x991b1b : 0xfef3c7,
    transparent: true,
    opacity: isSunk ? 0.4 : 0.92
  });
  const barL = new THREE.Mesh(new THREE.BoxGeometry(radius * 0.85, 0.008, radius * 0.14), barMat);
  barL.position.z = -radius * 0.28;
  const barR = new THREE.Mesh(new THREE.BoxGeometry(radius * 0.85, 0.008, radius * 0.14), barMat);
  barR.position.z = radius * 0.28;
  const barMid = new THREE.Mesh(new THREE.BoxGeometry(radius * 0.14, 0.008, radius * 0.56), barMat);
  pad.add(barL, barR, barMid);

  pad.position.set(xPos, yPos, zPos);
  return pad;
}

function createRadarDome(radius, isSunk = false) {
  const group = new THREE.Group();
  const baseMat = new THREE.MeshStandardMaterial({
    color: isSunk ? 0x3b1520 : 0x334155,
    metalness: 0.65,
    roughness: 0.35
  });
  const domeMat = new THREE.MeshStandardMaterial({
    color: isSunk ? 0x5c2434 : 0xe2e8f0,
    metalness: 0.18,
    roughness: 0.25
  });
  const pedestal = new THREE.Mesh(
    new THREE.CylinderGeometry(radius * 0.82, radius * 0.96, radius * 0.7, 10),
    baseMat
  );
  pedestal.position.y = radius * 0.35;
  const dome = new THREE.Mesh(new THREE.SphereGeometry(radius, 12, 10), domeMat);
  dome.position.y = radius * 0.95;
  group.add(pedestal, dome);
  return group;
}

function createHydroHullShape(length, width) {
  const halfL = length / 2;
  const halfW = width / 2;
  const shape = new THREE.Shape();

  shape.moveTo(halfL, 0);
  shape.quadraticCurveTo(halfL * 0.68, halfW * 0.92, halfL * 0.15, halfW);
  shape.lineTo(-halfL * 0.72, halfW);
  shape.quadraticCurveTo(-halfL * 0.96, halfW * 0.88, -halfL, halfW * 0.62);
  shape.lineTo(-halfL, -halfW * 0.62);
  shape.quadraticCurveTo(-halfL * 0.96, -halfW * 0.88, -halfL * 0.72, -halfW);
  shape.lineTo(halfL * 0.15, -halfW);
  shape.quadraticCurveTo(halfL * 0.68, -halfW * 0.92, halfL, 0);
  return shape;
}

function createShipHullAssembly(length, width, height, options = {}) {
  const {
    commanderId = 'SPLITTER',
    hullColor,
    lowerHullColor,
    deckColor,
    trimColor,
    isSunk = false,
    isPhantom = false,
    wakesList = null
  } = options;

  const theme = getNationalTheme(commanderId);
  const finalHull = hullColor ?? theme.hullColor;
  const finalLower = lowerHullColor ?? theme.lowerHullColor;
  const finalDeck = deckColor ?? theme.deckColor;
  const finalTrim = trimColor ?? theme.trimColor;

  const group = new THREE.Group();
  const shape = createHydroHullShape(length, width);

  // 1. Dark Shadow Cushion & Multi-Layer Modern CIC Foam Wake Outline
  if (!isSunk) {
    const foamShape = createHydroHullShape(length * 1.09, width * 1.2);
    const foamGeo = new THREE.ShapeGeometry(foamShape, 24);
    foamGeo.rotateX(-Math.PI / 2);
    const foamMat = new THREE.MeshBasicMaterial({
      color: 0x020814,
      transparent: true,
      opacity: 0.58,
      depthWrite: false
    });
    const foamMesh = new THREE.Mesh(foamGeo, foamMat);
    foamMesh.position.y = 0.008;
    group.add(foamMesh);

    const wakePts = shape.getPoints(32).map((p) => new THREE.Vector3(p.x * 1.06, 0.018, -p.y * 1.11));
    wakePts.push(wakePts[0].clone());
    const wakeGeo = new THREE.BufferGeometry().setFromPoints(wakePts);
    const wakeMat = new THREE.LineBasicMaterial({
      color: isPhantom ? 0xf0abfc : 0xbae6fd,
      transparent: true,
      opacity: 0.72
    });
    const innerWake = new THREE.Line(wakeGeo, wakeMat);
    group.add(innerWake);

    // Outer expanding wake pulse ring
    const outerWakePts = shape.getPoints(32).map((p) => new THREE.Vector3(p.x * 1.12, 0.014, -p.y * 1.2));
    outerWakePts.push(outerWakePts[0].clone());
    const outerWakeGeo = new THREE.BufferGeometry().setFromPoints(outerWakePts);
    const outerWakeMat = new THREE.LineBasicMaterial({
      color: isPhantom ? 0xc084fc : 0x38bdf8,
      transparent: true,
      opacity: 0.38
    });
    const outerWake = new THREE.Line(outerWakeGeo, outerWakeMat);
    group.add(outerWake);
    if (wakesList) wakesList.push(outerWake);
  }

  // 2. Lower Anti-Fouling Hull (Deep Oxide Red / Naval Primer)
  const lowerGeo = new THREE.ExtrudeGeometry(shape, {
    depth: height * 0.42,
    bevelEnabled: true,
    bevelThickness: height * 0.08,
    bevelSize: width * 0.03,
    bevelSegments: 2
  });
  lowerGeo.rotateX(-Math.PI / 2);
  const lowerMat = new THREE.MeshStandardMaterial({
    color: isSunk ? 0x3f1d28 : isPhantom ? 0x4c1d95 : finalLower,
    emissive: isSunk ? 0x2b0a0f : finalLower,
    emissiveIntensity: isSunk ? 0.35 : 0.14,
    metalness: 0.32,
    roughness: 0.52,
    transparent: isPhantom,
    opacity: isPhantom ? 0.85 : 1
  });
  group.add(new THREE.Mesh(lowerGeo, lowerMat));

  // 3. Upper Armored Steel Hull (High-Contrast PBR Naval Gunmetal)
  const patternTex = getNationalPatternTexture(commanderId);
  const upperGeo = new THREE.ExtrudeGeometry(shape, {
    depth: height * 0.62,
    bevelEnabled: true,
    bevelThickness: height * 0.1,
    bevelSize: width * 0.04,
    bevelSegments: 3
  });
  upperGeo.rotateX(-Math.PI / 2);
  const upperMat = new THREE.MeshStandardMaterial({
    color: isSunk ? 0x381620 : finalHull,
    emissive: isSunk ? 0x1a080d : finalHull,
    emissiveIntensity: 0.1,
    metalness: isSunk ? 0.25 : 0.58,
    roughness: isSunk ? 0.72 : 0.34,
    transparent: isPhantom,
    opacity: isPhantom ? 0.9 : 1
  });
  const upperMesh = new THREE.Mesh(upperGeo, upperMat);
  upperMesh.position.y = height * 0.38;
  upperMesh.castShadow = true;
  upperMesh.receiveShadow = true;
  group.add(upperMesh);

  // 4. PBR National Patterned Weather Deck (Lit Standard Material for realistic shadows)
  const deckOverlay = new THREE.Mesh(
    new THREE.BoxGeometry(length * 0.78, height * 0.04, width * 0.72),
    new THREE.MeshStandardMaterial({
      map: isSunk ? null : patternTex,
      color: isSunk ? 0x3d1320 : 0xe2e8f0,
      metalness: 0.24,
      roughness: 0.58
    })
  );
  deckOverlay.position.y = height * 1.03;
  deckOverlay.receiveShadow = true;
  group.add(deckOverlay);

  // 4b. Naval Port/Starboard/Stern Navigation Lights
  group.add(createNavLights(length, width, height, isSunk));

  // 4c. Sunk Battle-Damage Ember Glow
  if (isSunk) {
    const emberMat = new THREE.MeshBasicMaterial({
      color: 0xff5a1f,
      transparent: true,
      opacity: 0.85
    });
    const ember = new THREE.Mesh(
      new THREE.CylinderGeometry(width * 0.16, width * 0.24, height * 0.12, 10),
      emberMat
    );
    ember.position.set(length * 0.08, height * 1.06, 0);
    group.add(ember);
  }

  // 5. Distinct Faction-Specific 3D Architectural Equipment (Silhouette + Equipment Identity)
  if (!isSunk) {
    const markY = height * 1.06;
    const bowX = length * 0.34;
    const steelMat = new THREE.MeshStandardMaterial({
      color: theme.superColor,
      metalness: 0.62,
      roughness: 0.32
    });
    const darkMetalMat = new THREE.MeshStandardMaterial({
      color: 0x0f172a,
      metalness: 0.72,
      roughness: 0.28
    });
    const trimGlowMat = new THREE.MeshStandardMaterial({
      color: finalTrim,
      emissive: finalTrim,
      emissiveIntensity: 0.72,
      metalness: 0.3,
      roughness: 0.25
    });

    if (theme.countryCode === 'US') {
      // USA (AEGIS): Forward VLS Cell Grid + Angled Side Radar Sponsons + Dazzle Bow Stripes
      const vlsBay = new THREE.Mesh(
        new THREE.BoxGeometry(Math.min(length * 0.18, 0.55), height * 0.12, width * 0.44),
        darkMetalMat
      );
      vlsBay.position.set(length * 0.2, height * 1.07, 0);
      group.add(vlsBay);

      for (const side of [-1, 1]) {
        const sponson = new THREE.Mesh(
          new THREE.BoxGeometry(length * 0.26, height * 0.24, width * 0.12),
          steelMat
        );
        sponson.position.set(0, height * 0.86, side * width * 0.48);
        group.add(sponson);
      }
      for (const offset of [-0.05, 0.05]) {
        const stripe = new THREE.Mesh(
          new THREE.BoxGeometry(width * 0.08, 0.014, width * 0.52),
          new THREE.MeshBasicMaterial({ color: offset < 0 ? 0xf8fafc : 0x38bdf8 })
        );
        stripe.position.set(bowX + offset * length, markY, 0);
        stripe.rotation.y = 0.35;
        group.add(stripe);
      }
    } else if (theme.countryCode === 'FR') {
      // France (La Fayette / FDI Stealth): Inverted Wave-Piercing Bow Fin + Tumblehome Stealth Flank Shrouds
      const prowFin = new THREE.Mesh(
        new THREE.ConeGeometry(width * 0.18, length * 0.18, 4),
        steelMat
      );
      prowFin.rotation.z = -Math.PI / 2;
      prowFin.position.set(length * 0.48, height * 0.72, 0);
      group.add(prowFin);

      for (const side of [-1, 1]) {
        const shroud = new THREE.Mesh(
          new THREE.BoxGeometry(length * 0.56, height * 0.32, width * 0.1),
          steelMat
        );
        shroud.position.set(-length * 0.04, height * 0.88, side * width * 0.44);
        shroud.rotation.x = side * 0.28;
        group.add(shroud);

        const stealthStrip = new THREE.Mesh(
          new THREE.BoxGeometry(length * 0.46, height * 0.05, width * 0.04),
          trimGlowMat
        );
        stealthStrip.position.set(-length * 0.04, height * 0.96, side * width * 0.49);
        group.add(stealthStrip);
      }
    } else if (theme.countryCode === 'JP') {
      // Japan (JMSDF Pagoda): Bow Crimson Crest + Aft Torii Gantry Frame + Twin Side Torpedo Pods
      const sunDisc = new THREE.Mesh(
        new THREE.CircleGeometry(width * 0.19, 18),
        new THREE.MeshBasicMaterial({ color: 0xe11d48 })
      );
      sunDisc.rotation.x = -Math.PI / 2;
      sunDisc.position.set(bowX, markY, 0);
      group.add(sunDisc);

      // Aft Torii-inspired Naval Crane Gantry
      const toriiTop = new THREE.Mesh(
        new THREE.BoxGeometry(width * 0.08, height * 0.12, width * 0.86),
        new THREE.MeshStandardMaterial({ color: 0xe11d48, metalness: 0.4, roughness: 0.4 })
      );
      toriiTop.position.set(-length * 0.34, height * 1.56, 0);
      group.add(toriiTop);
      for (const side of [-1, 1]) {
        const pillar = new THREE.Mesh(
          new THREE.BoxGeometry(width * 0.06, height * 0.52, width * 0.07),
          steelMat
        );
        pillar.position.set(-length * 0.34, height * 1.28, side * width * 0.34);
        group.add(pillar);

        const torpPod = new THREE.Mesh(
          new THREE.CylinderGeometry(width * 0.05, width * 0.05, length * 0.14, 8),
          darkMetalMat
        );
        torpPod.rotation.z = Math.PI / 2;
        torpPod.position.set(length * 0.08, height * 1.08, side * width * 0.38);
        group.add(torpPod);
      }
    } else if (theme.countryCode === 'CN') {
      // China (PLAN Type-055): Prominent Bow Sonar Bulb Dome + Golden Octagonal Sensor Arrays + Twin Hangar Doors
      const sonarDome = new THREE.Mesh(
        new THREE.SphereGeometry(width * 0.18, 12, 10),
        new THREE.MeshStandardMaterial({ color: 0xfacc15, metalness: 0.55, roughness: 0.25 })
      );
      sonarDome.scale.set(1.3, 0.55, 1);
      sonarDome.position.set(bowX, markY + 0.01, 0);
      group.add(sonarDome);

      for (const side of [-1, 1]) {
        const sensorRail = new THREE.Mesh(
          new THREE.BoxGeometry(length * 0.32, height * 0.12, width * 0.08),
          trimGlowMat
        );
        sensorRail.position.set(length * 0.04, height * 1.05, side * width * 0.44);
        group.add(sensorRail);
      }
    } else if (theme.countryCode === 'RU') {
      // Russia (Kirov Heavy Cruiser): Reinforced Icebreaker Bow Bulwark + 2x3 Angled Granit Anti-Ship Missile Canisters
      const bowRam = new THREE.Mesh(
        new THREE.BoxGeometry(length * 0.12, height * 0.38, width * 0.36),
        darkMetalMat
      );
      bowRam.position.set(length * 0.42, height * 0.92, 0);
      bowRam.rotation.z = -0.22;
      group.add(bowRam);

      const tubeMat = new THREE.MeshStandardMaterial({
        color: 0xf97316,
        metalness: 0.55,
        roughness: 0.32
      });
      for (const side of [-1, 1]) {
        for (let k = 0; k < 3; k++) {
          const tube = new THREE.Mesh(
            new THREE.CylinderGeometry(width * 0.048, width * 0.052, length * 0.19, 8),
            k === 1 ? tubeMat : darkMetalMat
          );
          tube.rotation.z = Math.PI / 2 - 0.42;
          tube.position.set(length * (0.2 - k * 0.085), markY + 0.06, side * width * 0.36);
          group.add(tube);
        }
      }
    }
  }

  // 6. Glowing Neon Tactical Rim around Gunwale
  const rimPts = shape.getPoints(32).map((p) => new THREE.Vector3(p.x, height * 0.98, -p.y));
  rimPts.push(rimPts[0].clone());
  const rimGeo = new THREE.BufferGeometry().setFromPoints(rimPts);
  const rimMat = new THREE.LineBasicMaterial({
    color: finalTrim,
    transparent: true,
    opacity: isSunk ? 0.65 : 0.95
  });
  group.add(new THREE.Line(rimGeo, rimMat));

  return group;
}

function createDetailedTurret(scale = 1, barrelCount = 2, hullMat, accentMat, barrelMat) {
  const turret = new THREE.Group();

  const barbette = new THREE.Mesh(
    new THREE.CylinderGeometry(0.19 * scale, 0.23 * scale, 0.12 * scale, 12),
    hullMat
  );
  barbette.position.y = 0.06 * scale;
  turret.add(barbette);

  const house = new THREE.Mesh(
    new THREE.BoxGeometry(0.3 * scale, 0.12 * scale, 0.26 * scale),
    hullMat
  );
  house.position.set(-0.02 * scale, 0.14 * scale, 0);
  house.castShadow = true;
  turret.add(house);

  const rf = new THREE.Mesh(
    new THREE.BoxGeometry(0.1 * scale, 0.05 * scale, 0.34 * scale),
    accentMat
  );
  rf.position.set(-0.06 * scale, 0.16 * scale, 0);
  turret.add(rf);

  const barrelGeo = new THREE.CylinderGeometry(0.02 * scale, 0.026 * scale, 0.38 * scale, 8);
  barrelGeo.rotateZ(Math.PI / 2);
  const muzzleGeo = new THREE.CylinderGeometry(0.03 * scale, 0.03 * scale, 0.05 * scale, 8);
  muzzleGeo.rotateZ(Math.PI / 2);

  const spacing = barrelCount > 1 ? 0.068 * scale : 0;
  for (let i = 0; i < barrelCount; i++) {
    const oz = (i - (barrelCount - 1) / 2) * spacing;
    const barrel = new THREE.Mesh(barrelGeo, barrelMat || accentMat);
    barrel.position.set(0.24 * scale, 0.15 * scale, oz);
    barrel.rotation.z = 0.06;
    turret.add(barrel);

    const muzzle = new THREE.Mesh(muzzleGeo, accentMat);
    muzzle.position.set(0.42 * scale, 0.16 * scale, oz);
    turret.add(muzzle);
  }

  return turret;
}

/**
 * Builds the Command Bridge Tower with National Architectural Styling & Waving National Flag on top
 */
function createBridgeTower(
  cellSize,
  width,
  height,
  hullMat,
  windowMat,
  radarMat,
  spinners,
  commanderId = 'SPLITTER',
  flagsList = null,
  strobesList = null,
  isSunk = false
) {
  const tower = new THREE.Group();
  const theme = getNationalTheme(commanderId);

  // Lower superstructure tier
  const base = new THREE.Mesh(
    new THREE.BoxGeometry(cellSize * 0.85, height * 0.5, width * 0.62),
    hullMat
  );
  base.position.y = height * 0.25;
  base.castShadow = true;
  tower.add(base);

  // Nation-specific upper bridge silhouette
  if (theme.countryCode === 'US') {
    // USA: AEGIS Deckhouse with 4 Octagonal SPY-1 Phased-Array Radar Panels
    const aegisBlock = new THREE.Mesh(
      new THREE.BoxGeometry(cellSize * 0.56, height * 0.5, width * 0.52),
      hullMat
    );
    aegisBlock.position.set(cellSize * 0.06, height * 0.72, 0);
    aegisBlock.castShadow = true;
    tower.add(aegisBlock);

    const spyPanelGeo = new THREE.CylinderGeometry(width * 0.14, width * 0.14, 0.02, 8);
    for (const [px, pz, ry] of [
      [cellSize * 0.35, 0, Math.PI / 2],
      [cellSize * 0.06, width * 0.27, 0],
      [cellSize * 0.06, -width * 0.27, 0]
    ]) {
      const panel = new THREE.Mesh(spyPanelGeo, windowMat);
      panel.rotation.x = Math.PI / 2;
      panel.rotation.z = ry;
      panel.position.set(px, height * 0.72, pz);
      tower.add(panel);
    }
  } else if (theme.countryCode === 'FR') {
    // France: Enclosed Faceted Hexagonal Stealth Mast Spire (FDI / La Fayette)
    const stealthSpire = new THREE.Mesh(
      new THREE.CylinderGeometry(width * 0.11, width * 0.36, height * 0.92, 6),
      hullMat
    );
    stealthSpire.position.set(cellSize * 0.05, height * 0.88, 0);
    stealthSpire.castShadow = true;
    tower.add(stealthSpire);
  } else if (theme.countryCode === 'CN') {
    // China: Type-055 Clean Integrated Stealth Pyramid Mast with Golden Array Plates
    const stealthMast = new THREE.Mesh(
      new THREE.CylinderGeometry(width * 0.16, width * 0.38, height * 0.82, 4),
      hullMat
    );
    stealthMast.rotation.y = Math.PI / 4;
    stealthMast.position.set(cellSize * 0.04, height * 0.82, 0);
    stealthMast.castShadow = true;
    tower.add(stealthMast);

    const goldBand = new THREE.Mesh(
      new THREE.CylinderGeometry(width * 0.25, width * 0.31, height * 0.12, 4),
      radarMat
    );
    goldBand.rotation.y = Math.PI / 4;
    goldBand.position.set(cellSize * 0.04, height * 0.68, 0);
    tower.add(goldBand);
  } else if (theme.countryCode === 'JP') {
    // Japan: Multi-Tiered Pagoda Mast with Overhanging Observation Eaves
    const tierMid = new THREE.Mesh(
      new THREE.BoxGeometry(cellSize * 0.58, height * 0.32, width * 0.52),
      hullMat
    );
    tierMid.position.set(cellSize * 0.05, height * 0.62, 0);
    tower.add(tierMid);

    const eaveMid = new THREE.Mesh(
      new THREE.BoxGeometry(cellSize * 0.68, height * 0.05, width * 0.66),
      radarMat
    );
    eaveMid.position.set(cellSize * 0.05, height * 0.78, 0);
    tower.add(eaveMid);

    const tierTop = new THREE.Mesh(
      new THREE.BoxGeometry(cellSize * 0.38, height * 0.28, width * 0.38),
      hullMat
    );
    tierTop.position.set(cellSize * 0.05, height * 0.94, 0);
    tower.add(tierTop);

    const eaveTop = new THREE.Mesh(
      new THREE.BoxGeometry(cellSize * 0.48, height * 0.045, width * 0.48),
      radarMat
    );
    eaveTop.position.set(cellSize * 0.05, height * 1.08, 0);
    tower.add(eaveTop);
  } else {
    // Russia (Kirov Heavy Armored Bridge + Top-Pair Dish Pedestal)
    const upper = new THREE.Mesh(
      new THREE.BoxGeometry(cellSize * 0.58, height * 0.48, width * 0.52),
      hullMat
    );
    upper.position.set(cellSize * 0.06, height * 0.7, 0);
    upper.castShadow = true;
    tower.add(upper);

    const dishBase = new THREE.Mesh(
      new THREE.CylinderGeometry(width * 0.16, width * 0.24, height * 0.22, 8),
      hullMat
    );
    dishBase.position.set(cellSize * 0.06, height * 1.02, 0);
    tower.add(dishBase);
  }

  // Glowing tactical bridge windows
  const visor = new THREE.Mesh(
    new THREE.BoxGeometry(cellSize * 0.56, height * 0.11, width * 0.52),
    windowMat
  );
  visor.position.set(cellSize * 0.08, height * 0.74, 0);
  tower.add(visor);

  // Angled smokestack / exhaust funnel (Twin pipes for Russian FOG dreadnoughts)
  if (theme.countryCode === 'RU') {
    for (const oz of [-width * 0.14, width * 0.14]) {
      const funnel = new THREE.Mesh(
        new THREE.CylinderGeometry(cellSize * 0.08, cellSize * 0.11, height * 0.58, 8),
        hullMat
      );
      funnel.position.set(-cellSize * 0.24, height * 0.64, oz);
      funnel.rotation.z = 0.2;
      tower.add(funnel);
    }
  } else {
    const funnel = new THREE.Mesh(
      new THREE.CylinderGeometry(cellSize * 0.1, cellSize * 0.14, height * 0.55, 10),
      hullMat
    );
    funnel.position.set(-cellSize * 0.24, height * 0.62, 0);
    funnel.rotation.z = 0.18;
    tower.add(funnel);
  }

  // Main radar mast + spinning radar bar
  const mast = new THREE.Mesh(
    new THREE.CylinderGeometry(cellSize * 0.025, cellSize * 0.045, height * 0.55, 8),
    radarMat
  );
  mast.position.set(cellSize * 0.06, height * 1.12, 0);
  tower.add(mast);

  const radarBar = new THREE.Mesh(
    new THREE.BoxGeometry(cellSize * 0.06, cellSize * 0.07, width * 0.58),
    windowMat
  );
  radarBar.position.set(cellSize * 0.06, height * 1.36, 0);
  tower.add(radarBar);
  if (spinners) spinners.push(radarBar);

  // SATCOM Radar Dome on aft bridge roof
  const satcom = createRadarDome(Math.max(0.055, width * 0.14), isSunk);
  satcom.position.set(-cellSize * 0.12, height * 0.5, width * 0.16);
  tower.add(satcom);

  // Masthead Tactical Strobe Light
  if (!isSunk) {
    const strobe = new THREE.Mesh(
      new THREE.SphereGeometry(cellSize * 0.036, 8, 8),
      new THREE.MeshBasicMaterial({ color: 0xfef08a })
    );
    strobe.position.set(cellSize * 0.06, height * 1.44, 0);
    tower.add(strobe);
    if (strobesList) strobesList.push(strobe);
  }

  // National Flag mounted proudly atop the Command Bridge Mast!
  const flagMast = createNationalFlagMast(cellSize, commanderId, flagsList, 0.95);
  flagMast.position.set(-cellSize * 0.12, height * 0.88, 0);
  tower.add(flagMast);

  return tower;
}

/**
 * 1. Command Base (+ Cross Sea Fortress Citadel, 5 cells)
 */
export function createCommandBase3D(cellSize = 1, isSunk = false, commanderId = 'SPLITTER') {
  const root = new THREE.Group();
  root.userData = { unitType: 'command_base', spinners: [], turrets: [], flags: [], strobes: [], wakes: [] };

  const theme = getNationalTheme(commanderId);
  const baseMat = new THREE.MeshStandardMaterial({
    color: isSunk ? 0x4a2030 : theme.hullColor,
    emissive: isSunk ? 0x240b13 : theme.hullColor,
    emissiveIntensity: 0.14,
    metalness: isSunk ? 0.25 : 0.56,
    roughness: isSunk ? 0.7 : 0.34
  });
  const armorMat = new THREE.MeshStandardMaterial({
    color: isSunk ? 0x61263a : theme.superColor,
    emissive: isSunk ? 0x2d0e19 : theme.superColor,
    emissiveIntensity: 0.14,
    metalness: isSunk ? 0.25 : 0.52,
    roughness: isSunk ? 0.7 : 0.36
  });
  const patternTex = getNationalPatternTexture(commanderId);
  const deckPlateMat = new THREE.MeshStandardMaterial({
    map: isSunk ? null : patternTex,
    color: isSunk ? 0x521b2c : 0xe2e8f0,
    metalness: 0.25,
    roughness: 0.56
  });
  const coreMat = new THREE.MeshStandardMaterial({
    color: isSunk ? 0xff2a54 : 0xffe66d,
    emissive: isSunk ? 0xb91c1c : theme.trimColor,
    emissiveIntensity: 0.9,
    metalness: 0.25,
    roughness: 0.2
  });
  const cyanMat = new THREE.MeshStandardMaterial({
    color: theme.trimColor,
    emissive: isSunk ? 0xff2a54 : theme.trimColor,
    emissiveIntensity: 0.8
  });

  // Heavy Cross Pontoons (3x1 + 1x3)
  const armH = new THREE.Mesh(
    new THREE.BoxGeometry(cellSize * 2.88, cellSize * 0.3, cellSize * 0.88),
    baseMat
  );
  armH.position.y = cellSize * 0.15;
  armH.castShadow = true;
  armH.receiveShadow = true;
  root.add(armH);

  const armV = new THREE.Mesh(
    new THREE.BoxGeometry(cellSize * 0.88, cellSize * 0.3, cellSize * 2.88),
    baseMat
  );
  armV.position.y = cellSize * 0.15;
  armV.castShadow = true;
  armV.receiveShadow = true;
  root.add(armV);

  // Upper Cross Deck Plates (Matches Nation's Weather Deck Color)
  const deckH = new THREE.Mesh(
    new THREE.BoxGeometry(cellSize * 2.72, cellSize * 0.08, cellSize * 0.74),
    deckPlateMat
  );
  deckH.position.y = cellSize * 0.32;
  root.add(deckH);

  const deckV = new THREE.Mesh(
    new THREE.BoxGeometry(cellSize * 0.74, cellSize * 0.08, cellSize * 2.72),
    deckPlateMat
  );
  deckV.position.y = cellSize * 0.32;
  root.add(deckV);

  // Glowing Cross Perimeter Outline on Water
  if (!isSunk) {
    const crossOutlineH = new THREE.Mesh(
      new THREE.BoxGeometry(cellSize * 2.96, cellSize * 0.03, cellSize * 0.96),
      new THREE.MeshBasicMaterial({ color: theme.trimColor, transparent: true, opacity: 0.55 })
    );
    crossOutlineH.position.y = 0.02;
    root.add(crossOutlineH);

    const crossOutlineV = new THREE.Mesh(
      new THREE.BoxGeometry(cellSize * 0.96, cellSize * 0.03, cellSize * 2.96),
      new THREE.MeshBasicMaterial({ color: theme.trimColor, transparent: true, opacity: 0.55 })
    );
    crossOutlineV.position.y = 0.02;
    root.add(crossOutlineV);
  }

  // Multi-Tiered Central Octagonal Bastion
  const tier1 = new THREE.Mesh(
    new THREE.CylinderGeometry(cellSize * 0.56, cellSize * 0.66, cellSize * 0.34, 8),
    baseMat
  );
  tier1.position.y = cellSize * 0.46;
  tier1.castShadow = true;
  root.add(tier1);

  const tier2 = new THREE.Mesh(
    new THREE.CylinderGeometry(cellSize * 0.38, cellSize * 0.48, cellSize * 0.28, 8),
    armorMat
  );
  tier2.position.y = cellSize * 0.72;
  root.add(tier2);

  const glowBand = new THREE.Mesh(
    new THREE.CylinderGeometry(cellSize * 0.43, cellSize * 0.43, cellSize * 0.07, 16),
    cyanMat
  );
  glowBand.position.y = cellSize * 0.72;
  root.add(glowBand);

  // Floating Crystalline Reactor Core + Gyro Rings
  const core = new THREE.Mesh(new THREE.OctahedronGeometry(cellSize * 0.2, 1), coreMat);
  core.position.y = cellSize * 1.05;
  root.add(core);
  root.userData.spinners.push(core);

  const ring1 = new THREE.Mesh(
    new THREE.TorusGeometry(cellSize * 0.32, cellSize * 0.022, 8, 28),
    coreMat
  );
  ring1.position.y = cellSize * 1.05;
  ring1.rotation.x = Math.PI / 3;
  root.add(ring1);
  root.userData.spinners.push(ring1);

  // Large Waving National Flag on Top of Command Citadel!
  const citadelFlag = createNationalFlagMast(cellSize, commanderId, root.userData.flags, 1.35);
  citadelFlag.position.set(0, cellSize * 0.86, 0);
  root.add(citadelFlag);

  // 4 Heavy Twin-Barrel Defense Turrets on the 4 Arms
  const armConfigs = [
    [cellSize * 0.96, 0, 0],
    [-cellSize * 0.96, 0, Math.PI],
    [0, cellSize * 0.96, -Math.PI / 2],
    [0, -cellSize * 0.96, Math.PI / 2]
  ];
  for (const [ox, oz, rotY] of armConfigs) {
    const padRing = new THREE.Mesh(
      new THREE.RingGeometry(cellSize * 0.22, cellSize * 0.27, 16),
      cyanMat
    );
    padRing.rotation.x = -Math.PI / 2;
    padRing.position.set(ox, cellSize * 0.365, oz);
    root.add(padRing);

    const turret = createDetailedTurret(cellSize * 0.88, 2, baseMat, coreMat, cyanMat);
    turret.position.set(ox, cellSize * 0.36, oz);
    turret.rotation.y = rotY;
    root.add(turret);
    root.userData.turrets.push(turret);
  }

  // 4 Corner SATCOM Domes, Recessed VLS Missile Silos & Armored Seawall Bulkheads
  const darkMetalMat = new THREE.MeshStandardMaterial({
    color: isSunk ? 0x2a1019 : 0x0f172a,
    metalness: 0.72,
    roughness: 0.28
  });

  // 4 Armored Blast Bulkheads & Elevated Catwalks on the 4 Arms
  for (const [ox, oz, rotY] of armConfigs) {
    const bulkhead = new THREE.Mesh(
      new THREE.BoxGeometry(cellSize * 0.14, cellSize * 0.24, cellSize * 0.78),
      armorMat
    );
    bulkhead.position.set(ox * 1.44, cellSize * 0.32, oz * 1.44);
    bulkhead.rotation.y = rotY;
    root.add(bulkhead);

    const catwalk = new THREE.Mesh(
      new THREE.BoxGeometry(cellSize * 0.56, cellSize * 0.05, cellSize * 0.22),
      darkMetalMat
    );
    catwalk.position.set(ox * 0.62, cellSize * 0.42, oz * 0.62);
    catwalk.rotation.y = rotY;
    root.add(catwalk);
  }

  // 4 Inner-Corner VLS Missile Silo Clusters + SATCOM Domes
  const cornerOffsets = [
    [cellSize * 0.54, cellSize * 0.54],
    [-cellSize * 0.54, cellSize * 0.54],
    [cellSize * 0.54, -cellSize * 0.54],
    [-cellSize * 0.54, -cellSize * 0.54]
  ];
  for (const [cx, cz] of cornerOffsets) {
    const vlsPad = new THREE.Mesh(
      new THREE.BoxGeometry(cellSize * 0.32, cellSize * 0.16, cellSize * 0.32),
      darkMetalMat
    );
    vlsPad.position.set(cx, cellSize * 0.22, cz);
    root.add(vlsPad);

    const dome = createRadarDome(cellSize * 0.085, isSunk);
    dome.position.set(cx, cellSize * 0.3, cz);
    root.add(dome);
  }

  // Faction-Specific Central Citadel Architectural Crown
  if (!isSunk) {
    if (theme.countryCode === 'US') {
      // USA: 4 AEGIS SPY-1 Phased-Array Radar Panels on Citadel Walls
      const spyGeo = new THREE.CylinderGeometry(cellSize * 0.14, cellSize * 0.14, 0.03, 8);
      for (let i = 0; i < 4; i++) {
        const a = (i * Math.PI) / 2 + Math.PI / 4;
        const p = new THREE.Mesh(spyGeo, cyanMat);
        p.rotation.x = Math.PI / 2;
        p.rotation.z = -a + Math.PI / 2;
        p.position.set(Math.cos(a) * cellSize * 0.46, cellSize * 0.68, Math.sin(a) * cellSize * 0.46);
        root.add(p);
      }
    } else if (theme.countryCode === 'FR') {
      // France: 4 Angled Stealth Prism Fins surrounding the Central Core
      for (let i = 0; i < 4; i++) {
        const a = (i * Math.PI) / 2 + Math.PI / 4;
        const fin = new THREE.Mesh(
          new THREE.ConeGeometry(cellSize * 0.12, cellSize * 0.55, 4),
          armorMat
        );
        fin.position.set(Math.cos(a) * cellSize * 0.48, cellSize * 0.85, Math.sin(a) * cellSize * 0.48);
        fin.rotation.y = -a;
        root.add(fin);
      }
    } else if (theme.countryCode === 'JP') {
      // Japan: Tiered Pagoda Octagonal Eave Roof around Citadel
      const eave1 = new THREE.Mesh(
        new THREE.CylinderGeometry(cellSize * 0.52, cellSize * 0.72, cellSize * 0.08, 8),
        new THREE.MeshStandardMaterial({ color: 0xe11d48, metalness: 0.4, roughness: 0.38 })
      );
      eave1.position.y = cellSize * 0.64;
      root.add(eave1);

      const eave2 = new THREE.Mesh(
        new THREE.CylinderGeometry(cellSize * 0.34, cellSize * 0.5, cellSize * 0.07, 8),
        armorMat
      );
      eave2.position.y = cellSize * 0.86;
      root.add(eave2);
    } else if (theme.countryCode === 'CN') {
      // China: 4 Golden Sensor Pylons encircling the Reactor Core
      for (let i = 0; i < 4; i++) {
        const a = (i * Math.PI) / 2;
        const pylon = new THREE.Mesh(
          new THREE.BoxGeometry(cellSize * 0.07, cellSize * 0.42, cellSize * 0.07),
          coreMat
        );
        pylon.position.set(Math.cos(a) * cellSize * 0.44, cellSize * 0.92, Math.sin(a) * cellSize * 0.44);
        root.add(pylon);
      }
    } else if (theme.countryCode === 'RU') {
      // Russia: Heavy Armored Arctic Dome Ribs + Angled Defense Missile Pods
      for (let i = 0; i < 4; i++) {
        const a = (i * Math.PI) / 2 + Math.PI / 4;
        const pod = new THREE.Mesh(
          new THREE.CylinderGeometry(cellSize * 0.06, cellSize * 0.07, cellSize * 0.36, 8),
          new THREE.MeshStandardMaterial({ color: 0xf97316, metalness: 0.55, roughness: 0.35 })
        );
        pod.position.set(Math.cos(a) * cellSize * 0.5, cellSize * 0.72, Math.sin(a) * cellSize * 0.5);
        pod.rotation.z = 0.45 * Math.cos(a);
        pod.rotation.x = -0.45 * Math.sin(a);
        root.add(pod);
      }
    }
  }

  // Dedicated Helipad Deck on East Arm Extension
  root.add(createHelipadMarking(cellSize * 0.24, cellSize * 0.368, cellSize * 0.58, 0, isSunk));

  if (!isSunk) {
    const topStrobe = new THREE.Mesh(
      new THREE.SphereGeometry(cellSize * 0.045, 8, 8),
      new THREE.MeshBasicMaterial({ color: 0xfef08a })
    );
    topStrobe.position.set(0, cellSize * 1.32, 0);
    root.add(topStrobe);
    root.userData.strobes.push(topStrobe);
  }

  return root;
}
/**
 * 2. Aircraft Carrier (5 cells long)
 */
export function createCarrier3D(cellSize = 1, isSunk = false, commanderId = 'SPLITTER') {
  const root = new THREE.Group();
  root.userData = { unitType: 'carrier', spinners: [], turrets: [], flags: [], strobes: [], wakes: [] };

  const theme = getNationalTheme(commanderId);
  const length = cellSize * 4.86;
  const width = cellSize * 0.92;
  const hullMat = new THREE.MeshStandardMaterial({
    color: isSunk ? 0x4a2030 : theme.superColor,
    emissive: isSunk ? 0x240b13 : theme.superColor,
    emissiveIntensity: 0.14,
    metalness: isSunk ? 0.25 : 0.56,
    roughness: isSunk ? 0.7 : 0.34
  });
  const patternTex = getNationalPatternTexture(commanderId);
  const deckMat = new THREE.MeshStandardMaterial({
    map: isSunk ? null : patternTex,
    color: isSunk ? 0x451828 : 0xe2e8f0,
    metalness: 0.26,
    roughness: 0.54
  });
  const neonMat = new THREE.MeshStandardMaterial({
    color: theme.trimColor,
    emissive: isSunk ? 0xff2a54 : theme.trimColor,
    emissiveIntensity: 0.8
  });
  const yellowMat = new THREE.MeshStandardMaterial({
    color: 0xffe66d,
    emissive: 0xf59e0b,
    emissiveIntensity: 0.65
  });

  root.add(
    createShipHullAssembly(length, width * 0.88, cellSize * 0.32, {
      commanderId,
      trimColor: isSunk ? 0xffbe0b : theme.trimColor,
      isSunk,
      wakesList: root.userData.wakes
    })
  );

  // Overhanging Angled Flight Deck
  const deckShape = new THREE.Shape();
  const hl = length * 0.49;
  const hw = width * 0.56;
  deckShape.moveTo(hl, -hw * 0.75);
  deckShape.lineTo(hl, hw * 0.75);
  deckShape.lineTo(hl * 0.4, hw * 1.05);
  deckShape.lineTo(-hl * 0.92, hw * 1.02);
  deckShape.lineTo(-hl, hw * 0.72);
  deckShape.lineTo(-hl, -hw * 0.88);
  deckShape.lineTo(-hl * 0.3, -hw * 1.12);
  deckShape.lineTo(hl * 0.55, -hw * 0.92);
  deckShape.closePath();

  const deckGeo = new THREE.ExtrudeGeometry(deckShape, {
    depth: cellSize * 0.06,
    bevelEnabled: true,
    bevelThickness: cellSize * 0.015,
    bevelSize: cellSize * 0.015,
    bevelSegments: 1
  });
  deckGeo.rotateX(-Math.PI / 2);
  const deckMesh = new THREE.Mesh(deckGeo, deckMat);
  deckMesh.position.y = cellSize * 0.33;
  deckMesh.castShadow = true;
  deckMesh.receiveShadow = true;
  root.add(deckMesh);

  // Glowing Catapult Tracks & Runway Centerline
  const runway = new THREE.Mesh(
    new THREE.BoxGeometry(length * 0.88, cellSize * 0.012, cellSize * 0.038),
    neonMat
  );
  runway.position.set(0, cellSize * 0.4, -width * 0.08);
  runway.rotation.y = 0.045;
  root.add(runway);

  const catTrack = new THREE.Mesh(
    new THREE.BoxGeometry(length * 0.42, cellSize * 0.012, cellSize * 0.025),
    yellowMat
  );
  catTrack.position.set(length * 0.22, cellSize * 0.4, width * 0.14);
  root.add(catTrack);

  // Faction-Specific Bow Launch System: Ski-Jump Ramp (RU/CN/FR) vs Twin Catapults + Jet Blast Deflectors (US/JP)
  const darkMetalMat = new THREE.MeshStandardMaterial({
    color: isSunk ? 0x2b1019 : 0x0f172a,
    metalness: 0.72,
    roughness: 0.3
  });
  if (theme.countryCode === 'RU' || theme.countryCode === 'CN' || theme.countryCode === 'FR') {
    const skiJump = new THREE.Mesh(
      new THREE.BoxGeometry(length * 0.16, cellSize * 0.08, width * 0.68),
      hullMat
    );
    skiJump.position.set(length * 0.42, cellSize * 0.43, 0);
    skiJump.rotation.z = 0.24;
    skiJump.castShadow = true;
    root.add(skiJump);
  } else {
    // Twin raised Jet Blast Deflectors (JBDs) behind bow catapults
    for (const jz of [-width * 0.14, width * 0.14]) {
      const jbd = new THREE.Mesh(
        new THREE.BoxGeometry(cellSize * 0.14, cellSize * 0.09, width * 0.22),
        darkMetalMat
      );
      jbd.position.set(length * 0.08, cellSize * 0.43, jz);
      jbd.rotation.z = -0.35;
      root.add(jbd);
    }
  }

  // 3 Transverse Arresting Wires across Aft Landing Strip
  for (let wIdx = 0; wIdx < 3; wIdx++) {
    const wire = new THREE.Mesh(
      new THREE.BoxGeometry(cellSize * 0.02, cellSize * 0.01, width * 0.68),
      darkMetalMat
    );
    wire.position.set(-length * (0.28 + wIdx * 0.065), cellSize * 0.402, -width * 0.12);
    root.add(wire);
  }

  // 2 Cantilevered Side Aircraft Elevators + Corner CIWS Defense Sponsons
  for (const [ex, ez] of [
    [cellSize * 0.85, width * 0.62],
    [-cellSize * 1.45, width * 0.56]
  ]) {
    const elevator = new THREE.Mesh(
      new THREE.BoxGeometry(cellSize * 0.58, cellSize * 0.04, cellSize * 0.24),
      hullMat
    );
    elevator.position.set(ex, cellSize * 0.37, ez);
    root.add(elevator);
  }
  const bowCiws = createRadarDome(cellSize * 0.06, isSunk);
  bowCiws.position.set(length * 0.38, cellSize * 0.36, -width * 0.48);
  root.add(bowCiws);

  // Command Island Tower on Starboard Side with National Flag
  const island = createBridgeTower(
    cellSize * 1.05,
    width * 0.42,
    cellSize * 0.48,
    hullMat,
    neonMat,
    yellowMat,
    root.userData.spinners,
    commanderId,
    root.userData.flags,
    root.userData.strobes,
    isSunk
  );
  island.position.set(-cellSize * 0.55, cellSize * 0.39, width * 0.36);
  root.add(island);

  // Flight Deck Landing Pad & Edge Approach Lights
  if (!isSunk) {
    const edgeLightGeo = new THREE.BoxGeometry(cellSize * 0.08, cellSize * 0.015, cellSize * 0.025);
    const edgeLightMat = new THREE.MeshBasicMaterial({ color: 0xf59e0b });
    for (let i = -3; i <= 3; i++) {
      const marker = new THREE.Mesh(edgeLightGeo, edgeLightMat);
      marker.position.set(i * cellSize * 0.58, cellSize * 0.402, -width * 0.46);
      root.add(marker);
    }
  }

  // 4 Detailed Twin-Tail Stealth Fighter Jets + 1 AWACS Early-Warning Radar Plane
  const jetPositions = [
    [cellSize * 1.35, -width * 0.1, 0],
    [cellSize * 0.45, width * 0.14, 0.05],
    [-cellSize * 0.45, -width * 0.22, 0.22],
    [-cellSize * 1.15, -width * 0.16, 0.18]
  ];
  const jetMat = new THREE.MeshStandardMaterial({
    color: isSunk ? 0x591c2f : theme.accentColor,
    metalness: 0.72,
    roughness: 0.24
  });
  const canopyMat = new THREE.MeshBasicMaterial({ color: isSunk ? 0x7f1d1d : 0x38bdf8 });

  for (const [jx, jz, jRot] of jetPositions) {
    const jetGroup = new THREE.Group();
    const fuselage = new THREE.Mesh(
      new THREE.ConeGeometry(cellSize * 0.068, cellSize * 0.38, 4),
      jetMat
    );
    fuselage.rotation.z = -Math.PI / 2;
    jetGroup.add(fuselage);

    const wings = new THREE.Mesh(
      new THREE.BoxGeometry(cellSize * 0.16, cellSize * 0.015, cellSize * 0.32),
      neonMat
    );
    wings.position.x = -cellSize * 0.04;
    jetGroup.add(wings);

    const canopy = new THREE.Mesh(
      new THREE.BoxGeometry(cellSize * 0.1, cellSize * 0.035, cellSize * 0.045),
      canopyMat
    );
    canopy.position.set(cellSize * 0.06, cellSize * 0.035, 0);
    jetGroup.add(canopy);

    // Twin angled vertical tail stabilizers
    for (const tz of [-0.048, 0.048]) {
      const tail = new THREE.Mesh(
        new THREE.BoxGeometry(cellSize * 0.075, cellSize * 0.075, cellSize * 0.015),
        jetMat
      );
      tail.position.set(-cellSize * 0.14, cellSize * 0.04, cellSize * tz);
      tail.rotation.x = tz > 0 ? -0.3 : 0.3;
      jetGroup.add(tail);
    }

    jetGroup.position.set(jx, cellSize * 0.43, jz);
    jetGroup.rotation.y = jRot;
    root.add(jetGroup);
  }

  // 1 AWACS Early-Warning Radar Aircraft (with circular Rotodome) on Aft Deck
  const awacs = new THREE.Group();
  const awacsBody = new THREE.Mesh(
    new THREE.CylinderGeometry(cellSize * 0.042, cellSize * 0.042, cellSize * 0.34, 8),
    jetMat
  );
  awacsBody.rotation.z = Math.PI / 2;
  awacs.add(awacsBody);
  const awacsWing = new THREE.Mesh(
    new THREE.BoxGeometry(cellSize * 0.09, cellSize * 0.016, cellSize * 0.42),
    jetMat
  );
  awacs.add(awacsWing);
  const rotodome = new THREE.Mesh(
    new THREE.CylinderGeometry(cellSize * 0.11, cellSize * 0.11, cellSize * 0.025, 16),
    yellowMat
  );
  rotodome.position.set(-cellSize * 0.02, cellSize * 0.08, 0);
  awacs.add(rotodome);
  root.userData.spinners.push(rotodome);
  awacs.position.set(-cellSize * 1.78, cellSize * 0.44, width * 0.12);
  awacs.rotation.y = -0.25;
  root.add(awacs);

  return root;
}

/**
 * 3. Battleship (4 cells long)
 */
export function createBattleship3D(cellSize = 1, isSunk = false, commanderId = 'SPLITTER') {
  const root = new THREE.Group();
  root.userData = { unitType: 'battleship', spinners: [], turrets: [], flags: [], strobes: [], wakes: [] };

  const theme = getNationalTheme(commanderId);
  const length = cellSize * 3.86;
  const width = cellSize * 0.86;
  const hullMat = new THREE.MeshStandardMaterial({
    color: isSunk ? 0x4a2030 : theme.superColor,
    emissive: isSunk ? 0x240b13 : theme.superColor,
    emissiveIntensity: 0.14,
    metalness: isSunk ? 0.25 : 0.58,
    roughness: isSunk ? 0.7 : 0.32
  });
  const accentMat = new THREE.MeshStandardMaterial({
    color: theme.trimColor,
    emissive: isSunk ? 0xff2a54 : theme.trimColor,
    emissiveIntensity: 0.75
  });
  const barrelMat = new THREE.MeshStandardMaterial({
    color: theme.accentColor,
    metalness: 0.85,
    roughness: 0.2
  });

  root.add(
    createShipHullAssembly(length, width, cellSize * 0.32, {
      commanderId,
      trimColor: isSunk ? 0xffbe0b : theme.trimColor,
      isSunk,
      wakesList: root.userData.wakes
    })
  );

  // Armored Superstructure Citadel + Bridge Tower with National Flag
  const deckhouse = new THREE.Mesh(
    new THREE.BoxGeometry(cellSize * 1.45, cellSize * 0.16, width * 0.66),
    hullMat
  );
  deckhouse.position.set(-cellSize * 0.08, cellSize * 0.4, 0);
  root.add(deckhouse);

  const bridge = createBridgeTower(
    cellSize * 0.95,
    width * 0.85,
    cellSize * 0.48,
    hullMat,
    accentMat,
    barrelMat,
    root.userData.spinners,
    commanderId,
    root.userData.flags,
    root.userData.strobes,
    isSunk
  );
  bridge.position.set(-cellSize * 0.05, cellSize * 0.46, 0);
  root.add(bridge);

  // Stern Helipad & Midships CIWS Domes
  root.add(createHelipadMarking(width * 0.24, cellSize * 0.345, -length * 0.42, 0, isSunk));
  for (const side of [-1, 1]) {
    const ciws = createRadarDome(cellSize * 0.065, isSunk);
    ciws.position.set(-cellSize * 0.48, cellSize * 0.48, side * width * 0.26);
    root.add(ciws);
  }

  // 3 Heavy Triple-Barrel Main Battery Turrets
  const mainTurrets = [
    [cellSize * 1.22, cellSize * 0.33, 0],
    [cellSize * 0.68, cellSize * 0.46, 0],
    [-cellSize * 1.18, cellSize * 0.33, Math.PI]
  ];
  for (const [tx, ty, rot] of mainTurrets) {
    const t = createDetailedTurret(cellSize * 1.02, 3, hullMat, accentMat, barrelMat);
    t.position.set(tx, ty, 0);
    t.rotation.y = rot;
    root.add(t);
    root.userData.turrets.push(t);
  }

  return root;
}

/**
 * 4. Cruiser / Phantom Stealth Ship / Dynamic Split Ship (size 1..3)
 */
export function createCruiser3D(
  cellSize = 1,
  isSunk = false,
  isPhantom = false,
  customCells = 3,
  commanderId = 'SPLITTER'
) {
  const root = new THREE.Group();
  root.userData = { unitType: isPhantom ? 'phantom' : 'cruiser', spinners: [], turrets: [], flags: [], strobes: [], wakes: [] };

  const theme = getNationalTheme(commanderId);
  const length = cellSize * (customCells - 0.14);
  const width = cellSize * 0.78;
  const primaryCol = isSunk ? 0x4a2030 : isPhantom ? 0xa78bfa : theme.superColor;
  const trimCol = isSunk ? 0xffbe0b : isPhantom ? 0xf0abfc : theme.trimColor;

  const hullMat = new THREE.MeshStandardMaterial({
    color: primaryCol,
    emissive: primaryCol,
    emissiveIntensity: 0.14,
    metalness: isSunk ? 0.25 : 0.56,
    roughness: isSunk ? 0.7 : 0.34,
    transparent: isPhantom,
    opacity: isPhantom ? 0.9 : 1.0
  });
  const accentMat = new THREE.MeshStandardMaterial({
    color: trimCol,
    emissive: trimCol,
    emissiveIntensity: isPhantom ? 0.95 : 0.7
  });

  root.add(
    createShipHullAssembly(length, width, cellSize * 0.28, {
      commanderId,
      trimColor: trimCol,
      isSunk,
      isPhantom,
      wakesList: root.userData.wakes
    })
  );

  const bridge = createBridgeTower(
    cellSize * 0.8,
    width * 0.78,
    cellSize * 0.38,
    hullMat,
    accentMat,
    accentMat,
    root.userData.spinners,
    commanderId,
    root.userData.flags,
    root.userData.strobes,
    isSunk
  );
  bridge.position.set(-cellSize * 0.08, cellSize * 0.29, 0);
  root.add(bridge);

  const frontTurret = createDetailedTurret(cellSize * 0.86, 2, hullMat, accentMat, accentMat);
  frontTurret.position.set(length * 0.28, cellSize * 0.29, 0);
  root.add(frontTurret);
  root.userData.turrets.push(frontTurret);

  const vls = new THREE.Mesh(
    new THREE.BoxGeometry(cellSize * 0.42, cellSize * 0.06, width * 0.48),
    hullMat
  );
  vls.position.set(-length * 0.22, cellSize * 0.31, 0);
  root.add(vls);

  if (customCells >= 3) {
    root.add(createHelipadMarking(width * 0.22, cellSize * 0.305, -length * 0.36, 0, isSunk));
  }

  return root;
}

/**
 * 5. Scout Corvette (2 cells or 1 cell split boat)
 */
export function createScout3D(
  cellSize = 1,
  isSunk = false,
  customCells = 2,
  commanderId = 'SPLITTER'
) {
  const root = new THREE.Group();
  root.userData = { unitType: 'scout', spinners: [], turrets: [], flags: [], strobes: [], wakes: [] };

  const theme = getNationalTheme(commanderId);
  const length = cellSize * Math.max(0.86, customCells - 0.14);
  const width = cellSize * 0.68;
  const hullMat = new THREE.MeshStandardMaterial({
    color: isSunk ? 0x4a2030 : theme.superColor,
    emissive: isSunk ? 0x240b13 : theme.superColor,
    emissiveIntensity: 0.14,
    metalness: isSunk ? 0.25 : 0.56,
    roughness: isSunk ? 0.7 : 0.34
  });
  const accentMat = new THREE.MeshStandardMaterial({
    color: theme.trimColor,
    emissive: isSunk ? 0xff2a54 : theme.trimColor,
    emissiveIntensity: 0.75
  });

  root.add(
    createShipHullAssembly(length, width, cellSize * 0.24, {
      commanderId,
      trimColor: isSunk ? 0xffbe0b : theme.trimColor,
      isSunk,
      wakesList: root.userData.wakes
    })
  );

  const cabin = new THREE.Mesh(
    new THREE.BoxGeometry(length * 0.36, cellSize * 0.2, width * 0.54),
    hullMat
  );
  cabin.position.set(-length * 0.06, cellSize * 0.34, 0);
  root.add(cabin);

  const visor = new THREE.Mesh(
    new THREE.BoxGeometry(length * 0.38, cellSize * 0.06, width * 0.56),
    accentMat
  );
  visor.position.set(-length * 0.04, cellSize * 0.39, 0);
  root.add(visor);

  const radarDome = createRadarDome(cellSize * 0.055, isSunk);
  radarDome.position.set(-length * 0.16, cellSize * 0.44, 0);
  root.add(radarDome);

  if (!isSunk) {
    const strobe = new THREE.Mesh(
      new THREE.SphereGeometry(cellSize * 0.032, 8, 8),
      new THREE.MeshBasicMaterial({ color: 0xfef08a })
    );
    strobe.position.set(-length * 0.02, cellSize * 0.52, 0);
    root.add(strobe);
    root.userData.strobes.push(strobe);
  }

  // National Flag on Scout Bridge Roof
  const flagMast = createNationalFlagMast(cellSize, commanderId, root.userData.flags, 0.82);
  flagMast.position.set(-length * 0.12, cellSize * 0.44, 0);
  root.add(flagMast);

  const gun = createDetailedTurret(cellSize * 0.72, 1, hullMat, accentMat, accentMat);
  gun.position.set(length * 0.25, cellSize * 0.25, 0);
  root.add(gun);
  root.userData.turrets.push(gun);

  return root;
}

export function createUnit3DByType(
  type,
  cellSize = 1,
  isSunk = false,
  customSize = null,
  commanderId = 'SPLITTER'
) {
  switch (type) {
    case 'command_base':
      return createCommandBase3D(cellSize, isSunk, commanderId);
    case 'carrier':
      return createCarrier3D(cellSize, isSunk, commanderId);
    case 'battleship':
      return createBattleship3D(cellSize, isSunk, commanderId);
    case 'cruiser':
      return createCruiser3D(cellSize, isSunk, false, customSize || 3, commanderId);
    case 'phantom':
      return createCruiser3D(cellSize, isSunk, true, customSize || 3, commanderId);
    case 'scout':
    default:
      return createScout3D(cellSize, isSunk, customSize || 2, commanderId);
  }
}

export function createUnit3DFromBoardUnit(unit, cellSize = 1, commanderId = 'SPLITTER') {
  const isSunk = Boolean(unit.isSunk);
  if (unit.isDecoy || unit.id === 'phantom_ship') {
    return createCruiser3D(cellSize, isSunk, true, unit.size || 3, commanderId);
  }
  if (unit.id === 'command_base') {
    return createCommandBase3D(cellSize, isSunk, commanderId);
  }
  if (unit.id.startsWith('carrier') && unit.size === 5) {
    return createCarrier3D(cellSize, isSunk, commanderId);
  }
  if (unit.id.startsWith('battleship') && unit.size === 4) {
    return createBattleship3D(cellSize, isSunk, commanderId);
  }
  if (unit.size >= 5) return createCarrier3D(cellSize, isSunk, commanderId);
  if (unit.size === 4) return createBattleship3D(cellSize, isSunk, commanderId);
  if (unit.size === 3) return createCruiser3D(cellSize, isSunk, false, 3, commanderId);
  return createScout3D(cellSize, isSunk, unit.size || 2, commanderId);
}
