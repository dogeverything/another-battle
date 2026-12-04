import * as THREE from 'three';

/**
 * Shared CPU-side wave height sampler matching the GLSL ocean vertex shader,
 * so 3D warships pitch, roll, and heave naturally in sync with the rolling ocean surface.
 */
export function sampleOceanHeight(x, z, timeSec) {
  const w1 = Math.sin(x * 1.15 + z * 0.65 + timeSec * 1.85) * 0.032;
  const w2 = Math.cos(x * 0.72 - z * 1.35 + timeSec * 1.45) * 0.024;
  const w3 = Math.sin((x + z) * 1.9 - timeSec * 2.35) * 0.012;
  return w1 + w2 + w3;
}

export function sampleOceanTilt(x, z, timeSec) {
  const eps = 0.25;
  const hL = sampleOceanHeight(x - eps, z, timeSec);
  const hR = sampleOceanHeight(x + eps, z, timeSec);
  const hD = sampleOceanHeight(x, z - eps, timeSec);
  const hU = sampleOceanHeight(x, z + eps, timeSec);
  return {
    rollZ: (hL - hR) / (2 * eps) * 0.48,
    pitchX: (hU - hD) / (2 * eps) * 0.48
  };
}

const OCEAN_VERTEX_SHADER = /* glsl */ `
  uniform float uTime;
  varying vec2 vUv;
  varying vec3 vWorldPos;
  varying vec3 vNormal;
  varying float vElevation;

  float waveHeight(vec2 p, float t) {
    float w1 = sin(p.x * 1.15 + p.y * 0.65 + t * 1.85) * 0.032;
    float w2 = cos(p.x * 0.72 - p.y * 1.35 + t * 1.45) * 0.024;
    float w3 = sin((p.x + p.y) * 1.9 - t * 2.35) * 0.012;
    float w4 = cos(p.x * 2.8 - p.y * 2.4 + t * 3.1) * 0.006;
    return w1 + w2 + w3 + w4;
  }

  void main() {
    vUv = uv;
    vec3 pos = position;
    vec4 worldBase = modelMatrix * vec4(pos, 1.0);
    float h = waveHeight(worldBase.xz, uTime);
    pos.y += h;

    // Finite-difference normal for smooth dynamic specular shimmer
    float e = 0.08;
    float hX = waveHeight(worldBase.xz + vec2(e, 0.0), uTime);
    float hZ = waveHeight(worldBase.xz + vec2(0.0, e), uTime);
    vec3 n = normalize(vec3(h - hX, e, h - hZ));

    vElevation = h;
    vNormal = normalize(mat3(modelMatrix) * n);
    vec4 worldPos = modelMatrix * vec4(pos, 1.0);
    vWorldPos = worldPos.xyz;
    gl_Position = projectionMatrix * viewMatrix * worldPos;
  }
`;

const OCEAN_FRAGMENT_SHADER = /* glsl */ `
  uniform float uTime;
  uniform vec3 uDeepColor;
  uniform vec3 uShallowColor;
  uniform vec3 uFoamColor;
  uniform vec3 uSunDir;
  uniform vec3 uSunColor;
  uniform float uOpacity;
  uniform float uShowGrid;

  varying vec2 vUv;
  varying vec3 vWorldPos;
  varying vec3 vNormal;
  varying float vElevation;

  // Lightweight procedural value noise for organic foam wisps & ripples
  float hash(vec2 p) {
    return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453123);
  }

  float noise(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    float a = hash(i);
    float b = hash(i + vec2(1.0, 0.0));
    float c = hash(i + vec2(0.0, 1.0));
    float d = hash(i + vec2(1.0, 1.0));
    return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
  }

  void main() {
    vec3 N = normalize(vNormal);
    vec3 V = normalize(cameraPosition - vWorldPos);
    vec3 L = normalize(uSunDir);

    // Subtle high-frequency micro-ripple normal perturbation
    vec2 rUv1 = vWorldPos.xz * 2.1 + vec2(uTime * 0.28, uTime * 0.16);
    vec2 rUv2 = vWorldPos.xz * 3.4 - vec2(uTime * 0.22, -uTime * 0.25);
    float n1 = noise(rUv1);
    float n2 = noise(rUv2);
    float ripple = (n1 + n2) * 0.5;
    N = normalize(N + vec3((n1 - 0.5) * 0.16, 0.0, (n2 - 0.5) * 0.16));

    // Base water depth color modulated by wave crest elevation
    float crestFactor = smoothstep(-0.045, 0.055, vElevation);
    vec3 waterCol = mix(uDeepColor, uShallowColor, crestFactor * 0.85 + ripple * 0.15);

    // Fresnel sky reflection at grazing camera angles
    float fresnel = pow(1.0 - max(dot(N, V), 0.0), 3.2);
    waterCol = mix(waterCol, uShallowColor * 1.45 + vec3(0.08, 0.18, 0.26), fresnel * 0.45);

    // Crisp sunlight specular glints on rolling wave slopes
    vec3 H = normalize(L + V);
    float spec = pow(max(dot(N, H), 0.0), 72.0);
    float broadSpec = pow(max(dot(N, H), 0.0), 16.0);
    waterCol += uSunColor * (spec * 0.85 + broadSpec * 0.14);

    // Organic foamy whitecaps on highest crests
    float foamMask = smoothstep(0.032, 0.068, vElevation + (ripple - 0.5) * 0.025);
    waterCol = mix(waterCol, uFoamColor, foamMask * 0.55);

    // Optional subtle 10x10 tactical grid & checkerboard modulation (for 3D preview & CIC table)
    if (uShowGrid > 0.5) {
      vec2 gridCoord = vUv * 10.0;
      vec2 cellId = floor(gridCoord);
      float checker = mod(cellId.x + cellId.y, 2.0);
      waterCol *= mix(0.92, 1.06, checker);

      vec2 f = fract(gridCoord);
      float lineX = smoothstep(0.028, 0.0, f.x) + smoothstep(0.972, 1.0, f.x);
      float lineY = smoothstep(0.028, 0.0, f.y) + smoothstep(0.972, 1.0, f.y);
      float gridLine = clamp(lineX + lineY, 0.0, 1.0);
      waterCol = mix(waterCol, vec3(0.18, 0.83, 0.75), gridLine * 0.28);
    }

    float finalAlpha = uOpacity;
    if (uOpacity < 0.99) {
      // In overlay mode (Phaser + Three.js), highlight crests, glints & foam while keeping grid crisp underneath
      finalAlpha = clamp(uOpacity + foamMask * 0.35 + spec * 0.45 + fresnel * 0.18, 0.0, 0.82);
    }

    gl_FragColor = vec4(waterCol, finalAlpha);
  }
`;

/**
 * Creates a subdivided 3D animated GLSL Ocean Mesh (10x10 units).
 * @param {object} options
 * @param {boolean} options.overlayMode - true for translucent overlay in ThreeBoardStage; false for opaque sea slab in preview-3d.html
 * @param {boolean} options.showGrid - blends crisp 10x10 tactical grid lines into the water shader
 */
export function createAnimatedOceanMesh(options = {}) {
  const {
    size = 9.96,
    segments = 52,
    overlayMode = false,
    showGrid = false,
    deepColor = 0x071a30,
    shallowColor = 0x0f3b61,
    foamColor = 0xdbeafe,
    sunColor = 0xf8fafc
  } = options;

  const geo = new THREE.PlaneGeometry(size, size, segments, segments);
  geo.rotateX(-Math.PI / 2);

  const mat = new THREE.ShaderMaterial({
    vertexShader: OCEAN_VERTEX_SHADER,
    fragmentShader: OCEAN_FRAGMENT_SHADER,
    uniforms: {
      uTime: { value: 0 },
      uDeepColor: { value: new THREE.Color(deepColor) },
      uShallowColor: { value: new THREE.Color(shallowColor) },
      uFoamColor: { value: new THREE.Color(foamColor) },
      uSunDir: { value: new THREE.Vector3(0.55, 0.85, 0.45).normalize() },
      uSunColor: { value: new THREE.Color(sunColor) },
      uOpacity: { value: overlayMode ? 0.22 : 1.0 },
      uShowGrid: { value: showGrid ? 1.0 : 0.0 }
    },
    transparent: overlayMode,
    depthWrite: !overlayMode
  });

  const mesh = new THREE.Mesh(geo, mat);
  mesh.receiveShadow = !overlayMode;
  return mesh;
}
