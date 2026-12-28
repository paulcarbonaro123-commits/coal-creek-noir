// Surfaces become color, normal and roughness maps on shared standard materials. Rim light and sprites live here too.
import * as THREE from 'three';
import { TEX_SIZE, SURFACE_NAMES, fbm, normalsFrom, paintSurface, smooth } from './surface.js';

export { SURFACE_NAMES, TEX_SIZE };

function dataTexture(data, size, format, colorSpace) {
  const t = new THREE.DataTexture(data, size, size, format);
  t.magFilter = THREE.LinearFilter;
  t.minFilter = THREE.LinearMipmapLinearFilter;
  t.generateMipmaps = true;
  t.anisotropy = 4;
  t.wrapS = THREE.RepeatWrapping;
  t.wrapT = THREE.RepeatWrapping;
  t.colorSpace = colorSpace;
  t.needsUpdate = true;
  return t;
}


const METALNESS = {
  metal: 0.45, gunmetal: 0.55, corrugated: 0.3, rust: 0.12, painted_steel: 0.25, car_paint: 0.25, treadplate: 0.4,
  steel_door: 0.25, grate: 0.3, chainlink: 0.35,
};
// Height of the relief, in meters.
const RELIEF = {
  brick_red: 0.032, brick_dark: 0.032, brick_tan: 0.032, gravel: 0.08, snow: 0.06, dirt: 0.06, corrugated: 0.08, shingle: 0.05,
  slush: 0.07, tire_rut: 0.08, clapboard: 0.05, asphalt: 0.035, tile_floor: 0.03, tile_wall: 0.03, coal: 0.08, parka: 0.05, stone: 0.05, sidewalk: 0.05,
};
const REPEAT = 2.2; // meters most surfaces repeat over, which is what turns relief into a slope

let finish = 512;
/** How fine surfaces are painted: 256 or 512. Whatever is painted already stays as it is. */
export function setSurfaceSize(size) {
  finish = size;
}

const surfaces = new Map();
/** { map, normalMap, roughnessMap } for a named surface. */
export function surfaceMaps(name) {
  if (!surfaces.has(name)) {
    const { size, color, height, rough } = paintSurface(name).bake(finish);
    surfaces.set(name, {
      map: dataTexture(color, size, THREE.RGBAFormat, THREE.SRGBColorSpace),
      normalMap: dataTexture(normalsFrom(height, size, ((RELIEF[name] ?? 0.03) * size) / REPEAT), size, THREE.RGBAFormat, THREE.NoColorSpace),
      roughnessMap: dataTexture(rough, TEX_SIZE, THREE.RGBAFormat, THREE.NoColorSpace),
    });
  }
  return surfaces.get(name);
}
const CUTOUT = new Set(['grate', 'chainlink']);

/** Broad tiling noise. Snow reads it as which bits go first (against alphaTest, so a thaw is one number and never a new shader), mist as where it lies. */
let melt = null;
export function noiseTexture() {
  if (melt) return melt;
  const n = fbm(1803, 5, 5, 4);
  const data = new Uint8Array(n.length * 4);
  n.forEach((v, i) => data.fill(20 + v * 235, i * 4, i * 4 + 4));
  melt = dataTexture(data, TEX_SIZE, THREE.RGBAFormat, THREE.NoColorSpace);
  return melt;
}

const materials = new Map();
const shared = (key, make) => {
  if (!materials.has(key)) {
    const m = make();
    m.userData.shared = true;
    materials.set(key, m);
  }
  return materials.get(key);
};

// ------------------------------------------------------------- rim light ----

/** One moon and one nearest lamp for everybody's edges. Environment keeps these up to date. */
export const RIM = {
  rimCool: { value: new THREE.Color(0x1c2a44) }, rimWarm: { value: new THREE.Color(0x000000) }, rimLamp: { value: new THREE.Vector3(0, 6, 0) },
};
const RIM_LIGHT = `
  {
    vec3 toEye = normalize( vViewPosition );
    float edge = pow( 1.0 - saturate( dot( normal, toEye ) ), 3.0 );
    vec3 toLamp = ( viewMatrix * vec4( rimLamp, 1.0 ) ).xyz + vViewPosition;
    float far = length( toLamp );
    float faces = saturate( dot( normal, toLamp / max( far, 0.01 ) ) * 0.75 + 0.25 );
    float sky = saturate( dot( normal, ( viewMatrix * vec4( 0.0, 1.0, 0.0, 0.0 ) ).xyz ) * 0.5 + 0.6 );
    outgoingLight += edge * rimStrength * ( rimCool * sky + rimWarm * faces / ( 1.0 + far * far * 0.035 ) );
  }
  #include <opaque_fragment>`;

/** Light that catches the edge of a shape against the dark. `extra` can change the shader further; `kind` names what it did. */
export function rimmed(m, strength = 1, { kind = '', extra = null } = {}) {
  m.onBeforeCompile = (shader) => {
    Object.assign(shader.uniforms, RIM, { rimStrength: { value: strength } });
    extra?.(shader);
    shader.fragmentShader = shader.fragmentShader
      .replace('#include <common>', '#include <common>\nuniform vec3 rimCool;\nuniform vec3 rimWarm;\nuniform vec3 rimLamp;\nuniform float rimStrength;')
      .replace('#include <opaque_fragment>', RIM_LIGHT);
  };
  m.customProgramCacheKey = () => `rim${kind}`;
  return m;
}

/** Shared painted material. opts: color, roughness, metalness, side, transparent, opacity, and rim (0..1.5) for edge light. */
export function material(name, { rim = 0, ...opts } = {}) {
  return shared(name + rim + JSON.stringify(opts), () => {
    const m = new THREE.MeshStandardMaterial({
      ...surfaceMaps(name), roughness: 1, metalness: METALNESS[name] ?? 0, ...opts,
    });
    if (rim) rimmed(m, rim);
    if (opts.emissive && name.startsWith('glass')) m.emissiveMap = m.map; // the lamp and the curtains, not a flat panel
    if (name === 'snow') Object.assign(m, { alphaMap: noiseTexture(), alphaTest: 0.02 });
    if (CUTOUT.has(name)) Object.assign(m, { transparent: true, depthWrite: name !== 'chainlink', alphaTest: name === 'grate' ? 0.35 : 0.04, side: THREE.DoubleSide });
    return m;
  });
}

/** Shared untextured material for small parts. */
export function plain(color, { rim = 0, ...opts } = {}) {
  return shared(`plain${color}${rim}${JSON.stringify(opts)}`, () => {
    const m = new THREE.MeshStandardMaterial({ color, roughness: 0.75, metalness: 0.05, ...opts });
    return rim ? rimmed(m, rim) : m;
  });
}

// --------------------------------------------------------------- sprites ----

const SPRITE = 128;
function sprite(paint) {
  const data = new Uint8Array(SPRITE * SPRITE * 4);
  for (let y = 0; y < SPRITE; y++) {
    for (let x = 0; x < SPRITE; x++) {
      const [r, g, b, a] = paint((x + 0.5) / SPRITE, (y + 0.5) / SPRITE);
      data.set([r, g, b, Math.max(0, Math.min(1, a)) * 255], (y * SPRITE + x) * 4);
    }
  }
  const t = dataTexture(data, SPRITE, THREE.RGBAFormat, THREE.SRGBColorSpace);
  t.wrapS = THREE.ClampToEdgeWrapping;
  t.wrapT = THREE.ClampToEdgeWrapping;
  return t;
}

const SPRITES = {
  /** Soft round falloff, for contact shadows and light pools. */
  blob: () => sprite((u, v) => [255, 255, 255, Math.max(0, 1 - Math.hypot(u - 0.5, v - 0.5) * 2) ** 2]),
  spark: () => sprite((u, v) => {
    const x = Math.abs(u - 0.5) * 2;
    const y = Math.abs(v - 0.5) * 2;
    const star = Math.max(0, 1 - x * 7 - y * 0.9) + Math.max(0, 1 - y * 7 - x * 0.9);
    return [255, 255, 255, star + Math.max(0, 1 - Math.hypot(x, y) * 1.4) ** 2];
  }),
  /** Sleet: a thin bright scratch, leaning with the wind. */
  needle: () => sprite((u, v) => {
    const across = Math.abs((u - 0.5) - (v - 0.5) * 0.45);
    const along = Math.max(0, 1 - Math.abs(v - 0.5) * 2);
    return [255, 255, 255, Math.max(0, 1 - across * 34) * along ** 0.7];
  }),
  smoke: () => {
    const n = fbm(88, 5, 5, 4);
    return sprite((u, v) => [200, 205, 212, Math.max(0, 1 - Math.hypot(u - 0.5, v - 0.5) * 2) ** 1.4 * smooth(0.25, 0.8, n[((v * 255) | 0) * 256 + ((u * 255) | 0)])]);
  },
};
export const FIRE_FRAMES = 8;
for (let f = 0; f < FIRE_FRAMES; f++) {
  SPRITES[`fire_${f}`] = () => {
    const n = fbm(321, 6, 4, 4);
    return sprite((u, v) => {
      // Noise scrolls upward and eats the flame from the edges in.
      const row = (((v - f / FIRE_FRAMES) * 255) | 0) & 255;
      const k = n[row * 256 + (((u * 200) | 0) & 255)];
      const lean = Math.sin(v * 5 + f * 0.785) * 0.06 * v;
      const x = Math.abs(u - 0.5 - lean) * 2;
      const body = (1 - v) * 1.25 - x * (0.9 + v * 1.1) + (k - 0.5) * (0.4 + v * 0.9);
      const a = smooth(0, 0.42, body);
      const hot = smooth(0.25, 0.95, body);
      return [255, 86 + 150 * hot, 16 + 130 * hot * hot, a * 0.95];
    });
  };
}

const spriteCache = new Map();
export function spriteTexture(name) {
  if (!spriteCache.has(name)) spriteCache.set(name, SPRITES[name]());
  return spriteCache.get(name);
}

/** Additive camera-facing glow, or any flat additive sprite. Not shared: callers animate it. */
export function glowMaterial(color, opacity = 1, name = 'blob') {
  return evenGlow(new THREE.MeshBasicMaterial({
    map: spriteTexture(name), color, transparent: true, opacity, blending: THREE.AdditiveBlending, depthWrite: false, fog: false,
  }));
}

/**
 * Glows are tuned for adding onto finished pixels. In the HDR chain they are added to raw light instead, where the same number
 * is far brighter, so there they are bent back to look the same.
 */
export function evenGlow(m) {
  m.onBeforeCompile = (shader) => {
    shader.fragmentShader = shader.fragmentShader.replace('#include <tonemapping_fragment>', '#include <tonemapping_fragment>\n#ifndef TONE_MAPPING\ngl_FragColor.a = pow( gl_FragColor.a, 1.55 );\n#endif');
  };
  m.customProgramCacheKey = () => 'glow';
  return m;
}
