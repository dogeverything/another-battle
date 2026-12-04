import * as THREE from 'three';
import { createUnit3DFromBoardUnit } from './NavalUnits3D.js';
import {
  createAnimatedOceanMesh,
  sampleOceanHeight,
  sampleOceanTilt
} from './OceanSurface3D.js';

let sharedRenderer = null;
let sharedWaveTex = null;
let sharedEnvMap = null;

/**
 * Generates a lightweight procedural equirectangular PMREM environment map
 * so metallic PBR naval hulls reflect sky/horizon/sea highlights crisply.
 */
function getSharedEnvMap(renderer) {
  if (!renderer || typeof document === 'undefined') return null;
  if (sharedEnvMap) return sharedEnvMap;

  const canvas = document.createElement('canvas');
  canvas.width = 256;
  canvas.height = 128;
  const ctx = canvas.getContext('2d');

  const grad = ctx.createLinearGradient(0, 0, 0, 128);
  grad.addColorStop(0.0, '#1e3a5f'); // Upper twilight tactical sky
  grad.addColorStop(0.38, '#38bdf8'); // Cool horizon sky
  grad.addColorStop(0.5, '#cbd5e1'); // Bright crisp horizon band for metallic speculars
  grad.addColorStop(0.58, '#0f2942'); // Deep naval ocean reflection
  grad.addColorStop(1.0, '#040b16'); // Abyssal dark bounce
  ctx.fillStyle = grad;
  ctx.fillRect(0, 0, 256, 128);

  // Subtle studio overhead light strips for crisp gunmetal highlights
  ctx.fillStyle = 'rgba(255, 255, 255, 0.72)';
  ctx.fillRect(28, 18, 56, 12);
  ctx.fillRect(154, 24, 64, 10);
  ctx.fillStyle = 'rgba(245, 158, 11, 0.35)';
  ctx.fillRect(102, 46, 48, 8);

  const envTex = new THREE.CanvasTexture(canvas);
  envTex.mapping = THREE.EquirectangularReflectionMapping;
  envTex.colorSpace = THREE.SRGBColorSpace;

  const pmrem = new THREE.PMREMGenerator(renderer);
  pmrem.compileEquirectangularShader();
  sharedEnvMap = pmrem.fromEquirectangular(envTex).texture;
  envTex.dispose();
  pmrem.dispose();
  return sharedEnvMap;
}

function getSharedWaveTexture() {
  if (typeof document === 'undefined') return null;
  if (sharedWaveTex) return sharedWaveTex;

  const canvas = document.createElement('canvas');
  canvas.width = 256;
  canvas.height = 256;
  const ctx = canvas.getContext('2d');
  ctx.clearRect(0, 0, 256, 256);

  // Draw seamless sunlit morning wave crests & foam ripples
  ctx.strokeStyle = 'rgba(224, 242, 254, 0.75)';
  ctx.lineWidth = 2.5;
  for (let y = 16; y < 256; y += 32) {
    for (let x = 12; x < 256; x += 64) {
      const ox = ((y / 32) % 2) * 32;
      ctx.beginPath();
      ctx.moveTo(x + ox, y);
      ctx.quadraticCurveTo(x + ox + 16, y - 7, x + ox + 32, y);
      ctx.stroke();
    }
  }

  // Morning sunlight sparkle glints
  ctx.fillStyle = 'rgba(255, 255, 255, 0.85)';
  const glints = [
    [42, 48], [118, 28], [204, 62], [76, 114],
    [164, 138], [28, 192], [138, 212], [222, 184]
  ];
  for (const [gx, gy] of glints) {
    ctx.beginPath();
    ctx.arc(gx, gy, 2.2, 0, Math.PI * 2);
    ctx.fill();
  }

  sharedWaveTex = new THREE.CanvasTexture(canvas);
  sharedWaveTex.wrapS = THREE.RepeatWrapping;
  sharedWaveTex.wrapT = THREE.RepeatWrapping;
  sharedWaveTex.repeat.set(3, 3);
  sharedWaveTex.needsUpdate = true;
  return sharedWaveTex;
}

function getSharedRenderer(width = 1280, height = 720) {
  if (typeof document === 'undefined') return null;
  if (!sharedRenderer) {
    sharedRenderer = new THREE.WebGLRenderer({
      alpha: true,
      antialias: true,
      powerPreference: 'high-performance'
    });
    sharedRenderer.setSize(width, height, false);
    sharedRenderer.shadowMap.enabled = true;
    sharedRenderer.shadowMap.type = THREE.PCFSoftShadowMap;
    sharedRenderer.toneMapping = THREE.ACESFilmicToneMapping;
    sharedRenderer.toneMappingExposure = 1.18;
  }
  return sharedRenderer;
}

/**
 * Renders a 3D Three.js Naval Board & Warships calibrated 1:1 to a Phaser `DUEL_FIELD` boardSpec.
 */
export class ThreeBoardStage {
  constructor(phaserScene, texKey, width = 1280, height = 720) {
    this.phaserScene = phaserScene;
    this.texKey = texKey;
    this.width = width;
    this.height = height;

    this.scene = new THREE.Scene();
    const renderer = getSharedRenderer(width, height);
    const envMap = getSharedEnvMap(renderer);
    if (envMap) {
      this.scene.environment = envMap;
    }
    this.camera = new THREE.PerspectiveCamera(35, width / height, 0.5, 200);

    // Modern Naval CIC 3-point lighting (Crisp cool key + deep ocean bounce + amber-steel rim)
    const hemi = new THREE.HemisphereLight(0xdbeafe, 0x0f2942, 1.35);
    this.scene.add(hemi);

    const sun = new THREE.DirectionalLight(0xf8fafc, 2.25);
    sun.position.set(9, 20, 14);
    sun.castShadow = true;
    sun.shadow.mapSize.set(1024, 1024);
    sun.shadow.camera.near = 2;
    sun.shadow.camera.far = 45;
    const d = 8;
    sun.shadow.camera.left = -d;
    sun.shadow.camera.right = d;
    sun.shadow.camera.top = d;
    sun.shadow.camera.bottom = -d;
    this.scene.add(sun);

    const rimLight = new THREE.DirectionalLight(0x38bdf8, 1.25);
    rimLight.position.set(-10, 10, -8);
    this.scene.add(rimLight);

    const warmFill = new THREE.DirectionalLight(0xf59e0b, 0.32);
    warmFill.position.set(-8, 6, 12);
    this.scene.add(warmFill);

    // Animated Morning Ocean Wave Surface on the 10x10 Board Plane
    this.waterGroup = new THREE.Group();
    this.scene.add(this.waterGroup);
    this.waveCrests = [];
    this._buildMorningWaterWaves();

    this.unitsGroup = new THREE.Group();
    this.scene.add(this.unitsGroup);
    this.sinkingTimestamps = new Map();

    // Create or reuse Phaser CanvasTexture to display the 3D render inside Phaser's layer stack
    if (phaserScene.textures.exists(texKey)) {
      phaserScene.textures.remove(texKey);
    }
    this.canvasTex = phaserScene.textures.createCanvas(texKey, width, height);
    this.ctx = this.canvasTex.getContext();
    this.imageObj = phaserScene.add.image(0, 0, texKey).setOrigin(0, 0);

    // Automatically animate bobbing, radar spin & turrets on Phaser scene update
    this._onUpdate = (time) => this.updateFrame(time);
    phaserScene.events.on('update', this._onUpdate);
    phaserScene.events.once('shutdown', () => this.destroy());
  }

  _buildMorningWaterWaves() {
    // Fluid GLSL 3D Vertex-Displaced Ocean Overlay (replaces rigid flat boxes)
    this.oceanMesh = createAnimatedOceanMesh({
      size: 9.94,
      segments: 48,
      overlayMode: true,
      showGrid: false,
      deepColor: 0x071a30,
      shallowColor: 0x0f3b61,
      foamColor: 0xe0f2fe,
      sunColor: 0xf8fafc
    });
    this.oceanMesh.position.y = 0.008;
    this.waterGroup.add(this.oceanMesh);
  }

  /**
   * Calibrates the Three.js PerspectiveCamera so the 10x10 plane (x: -5..5, z: -5..5, y=0)
   * projects pixel-for-pixel onto `spec` ({ centerX, topY, bottomY, topWidth, bottomWidth }).
   */
  calibrateToSpec(spec) {
    this.spec = spec;
    const k = spec.topWidth / spec.bottomWidth;
    const pitch = 0.68; // ~39 degrees camera tilt
    const cosP = Math.cos(pitch);
    const sinP = Math.sin(pitch);

    // Exact camera distance along optical axis so Z_near / Z_far === k
    const dist = ((1 + k) / (2 * (1 - k))) * 10 * cosP;
    this.camera.position.set(0, dist * sinP, dist * cosP);
    this.camera.lookAt(0, 0, 0);
    this.camera.updateMatrixWorld(true);

    // Base perspective matrix
    this.camera.fov = 35;
    this.camera.aspect = this.width / this.height;
    this.camera.updateProjectionMatrix();
    const baseProj = this.camera.projectionMatrix.clone();
    const viewMat = this.camera.matrixWorldInverse;

    const projectRaw = (wx, wy, wz) => {
      const v = new THREE.Vector4(wx, wy, wz, 1).applyMatrix4(viewMat).applyMatrix4(baseProj);
      return { x: v.x / v.w, y: v.y / v.w };
    };

    const nearRight = projectRaw(5, 0, 5);
    const farTop = projectRaw(0, 0, -5);
    const nearBot = projectRaw(0, 0, 5);

    // Desired NDC coordinates on the 1280x720 canvas
    const toNdcX = (px) => (px / this.width) * 2 - 1;
    const toNdcY = (py) => 1 - (py / this.height) * 2;

    const targetCenterNdcX = toNdcX(spec.centerX);
    const targetHalfNearW = (spec.bottomWidth / this.width);
    const scaleX = targetHalfNearW / nearRight.x;
    const offsetX = targetCenterNdcX;

    const targetTopNdcY = toNdcY(spec.topY);
    const targetBotNdcY = toNdcY(spec.bottomY);
    const scaleY = (targetTopNdcY - targetBotNdcY) / (farTop.y - nearBot.y);
    const offsetY = targetBotNdcY - nearBot.y * scaleY;

    const adjustMat = new THREE.Matrix4().set(
      scaleX, 0, 0, offsetX,
      0, scaleY, 0, offsetY,
      0, 0, 1, 0,
      0, 0, 0, 1
    );

    this.camera.projectionMatrix.copy(adjustMat).multiply(baseProj);
    this.camera.projectionMatrixInverse.copy(this.camera.projectionMatrix).invert();
  }

  /**
   * Rebuilds the 3D naval unit meshes for the current board state
   */
  syncUnits(units, spec, options = {}) {
    if (!spec) return;
    this.calibrateToSpec(spec);
    this.waterGroup.visible = true;

    const { onlySunk = false, selectedUnitId = null, commanderId = 'SPLITTER' } = options;
    this.unitsGroup.clear();

    for (const unit of units || []) {
      if (!unit.placed || !unit.cells || unit.cells.length === 0) continue;
      if (onlySunk && !unit.isSunk) continue;

      let minX = Infinity;
      let minY = Infinity;
      let maxX = -Infinity;
      let maxY = -Infinity;
      for (const pt of unit.cells) {
        if (pt.x < minX) minX = pt.x;
        if (pt.y < minY) minY = pt.y;
        if (pt.x > maxX) maxX = pt.x;
        if (pt.y > maxY) maxY = pt.y;
      }

      const spanW = maxX - minX + 1;
      const spanH = maxY - minY + 1;
      const gxMid = minX + spanW / 2;
      const gyMid = minY + spanH / 2;

      const mesh3D = createUnit3DFromBoardUnit(unit, 1.0, commanderId);
      mesh3D.position.set(gxMid - 5, unit.isSunk ? -0.04 : 0.02, gyMid - 5);

      const isCommandBase = unit.id === 'command_base';
      const isVertical = !isCommandBase && (unit.orientation === 'V' || spanH > spanW);
      if (isVertical) {
        mesh3D.rotation.y = -Math.PI / 2;
      }

      if (!unit.isSunk && unit.id === selectedUnitId) {
        // Golden selection ring under selected ship in DeployScene
        const ringGeo = new THREE.RingGeometry(
          Math.max(spanW, spanH) * 0.46,
          Math.max(spanW, spanH) * 0.52,
          28
        );
        ringGeo.rotateX(-Math.PI / 2);
        const ringMat = new THREE.MeshBasicMaterial({
          color: 0xffe66d,
          side: THREE.DoubleSide,
          transparent: true,
          opacity: 0.85
        });
        const ring = new THREE.Mesh(ringGeo, ringMat);
        ring.position.y = 0.02;
        mesh3D.add(ring);
      }

      mesh3D.userData.unitId = unit.id;
      mesh3D.userData.isSunk = Boolean(unit.isSunk);
      mesh3D.userData.seed = gxMid * 1.7 + gyMid * 2.3;
      this.unitsGroup.add(mesh3D);
    }

    this.renderNow(typeof performance !== 'undefined' ? performance.now() : 0);
  }

  triggerSinkingAnimation(unitIds = []) {
    const now = typeof performance !== 'undefined' ? performance.now() : Date.now();
    for (const id of unitIds) {
      if (id) this.sinkingTimestamps.set(id, now);
    }
  }

  updateFrame(time = 0) {
    if (!this.spec || !this.waterGroup.visible) return;
    this.renderNow(time);
  }

  renderNow(time = 0) {
    const renderer = getSharedRenderer(this.width, this.height);
    if (!renderer || !this.ctx) return;

    const sec = time * 0.001;

    // Update Fluid GLSL 3D Ocean Shader
    if (this.oceanMesh && this.oceanMesh.material && this.oceanMesh.material.uniforms) {
      this.oceanMesh.material.uniforms.uTime.value = sec;
    }

    for (const u of this.unitsGroup.children) {
      const seed = u.userData.seed || 0;
      if (!u.userData.isSunk) {
        const waveY = sampleOceanHeight(u.position.x, u.position.z, sec);
        const { rollZ, pitchX } = sampleOceanTilt(u.position.x, u.position.z, sec);
        u.position.y = 0.025 + waveY;
        u.rotation.z = rollZ;
        u.rotation.x = pitchX;
      } else {
        const sinkStart = this.sinkingTimestamps?.get(u.userData.unitId);
        if (sinkStart) {
          const nowMs = typeof performance !== 'undefined' ? performance.now() : time;
          const elapsed = Math.max(0, (nowMs - sinkStart) / 1350);
          const p = Math.min(1, elapsed);
          // Ease-in-out dramatic hull list + plunge into the ocean
          const ease = p * p * (3 - 2 * p);
          u.position.y = 0.04 - ease * 0.17;
          u.rotation.z = ease * 0.26 + Math.sin(sec * 3.5 + seed) * (1 - p) * 0.06;
          u.rotation.x = ease * 0.16;
        } else {
          u.position.y = -0.13;
          u.rotation.z = 0.22;
          u.rotation.x = 0.12;
        }
      }
      for (const s of u.userData.spinners || []) {
        s.rotation.y += 0.04;
      }
      for (let i = 0; i < (u.userData.turrets || []).length; i++) {
        const t = u.userData.turrets[i];
        t.rotation.y += Math.sin(sec * 1.3 + seed + i) * 0.003;
      }
      for (let fi = 0; fi < (u.userData.flags || []).length; fi++) {
        const flagPivot = u.userData.flags[fi];
        flagPivot.rotation.y = Math.sin(sec * 5.5 + seed + fi) * 0.24;
      }
      for (let si = 0; si < (u.userData.strobes || []).length; si++) {
        const strobe = u.userData.strobes[si];
        const blink = Math.sin(sec * 4.5 + seed + si) > 0.45;
        strobe.visible = blink;
      }
      for (let wi = 0; wi < (u.userData.wakes || []).length; wi++) {
        const wake = u.userData.wakes[wi];
        const pulse = 1 + Math.sin(sec * 2.4 + seed + wi) * 0.035;
        wake.scale.set(pulse, 1, pulse);
        if (wake.material) {
          wake.material.opacity = 0.24 + (Math.sin(sec * 2.4 + seed + wi) * 0.5 + 0.5) * 0.28;
        }
      }
    }

    renderer.render(this.scene, this.camera);
    this.ctx.clearRect(0, 0, this.width, this.height);
    this.ctx.drawImage(renderer.domElement, 0, 0);
    this.canvasTex.refresh();
  }

  clear() {
    this.unitsGroup.clear();
    this.waterGroup.visible = false;
    if (this.ctx) {
      this.ctx.clearRect(0, 0, this.width, this.height);
      this.canvasTex.refresh();
    }
  }

  destroy() {
    if (this.phaserScene) {
      this.phaserScene.events.off('update', this._onUpdate);
    }
    this.unitsGroup.clear();
  }
}
