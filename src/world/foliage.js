// Winter sedge, weeds in the cracks, and hemlock branches. Instanced, and moved by the wind in the vertex shader.
// Only for looking at: none of it has a collider, and nobody sees or hears any worse for it.
import * as THREE from 'three';
import { FOLIAGE } from '../../data/foliage.js';
import { rng } from '../engine/random.js';

/** Shared by every leaf: seconds, which way it blows and how hard, and where Howard is wading. */
const WIND = { windTime: { value: 0 }, wind: { value: new THREE.Vector3(0.5, 0, 0.2) }, walker: { value: new THREE.Vector4(0, -99, 0, 0) } };

const SWAY = `
  vec4 mvPosition = vec4( transformed, 1.0 );
  #ifdef USE_INSTANCING
  mvPosition = instanceMatrix * mvPosition;
  #endif
  {
    float loose = sway * length( instanceMatrix[1].xyz );
    float gust = sin( windTime * 1.7 + mvPosition.x * 0.55 + mvPosition.z * 0.4 ) * 0.6 + sin( windTime * 4.3 + mvPosition.x * 1.9 - mvPosition.z * 1.3 ) * 0.25 + 0.45;
    mvPosition.xz += wind.xz * gust * loose;
    mvPosition.y -= length( wind.xz ) * abs( gust ) * loose * 0.22;
    vec3 off = mvPosition.xyz - walker.xyz;
    float near = 1.0 - smoothstep( 0.25, 1.15, length( off.xz ) );
    near *= 1.0 - smoothstep( 1.0, 2.0, abs( off.y ) );
    mvPosition.xz += normalize( off.xz + vec2( 0.001 ) ) * near * loose * ( 0.55 + walker.w * 0.12 );
    mvPosition.y -= near * loose * 0.4;
  }
  mvPosition = modelViewMatrix * mvPosition;
  gl_Position = projectionMatrix * mvPosition;`;

function leafMaterial(opts = {}) {
  const m = new THREE.MeshStandardMaterial({ vertexColors: true, roughness: 0.9, side: THREE.DoubleSide, ...opts });
  m.onBeforeCompile = (shader) => {
    Object.assign(shader.uniforms, WIND);
    shader.vertexShader = shader.vertexShader
      .replace('#include <common>', '#include <common>\nattribute float sway;\nuniform float windTime;\nuniform vec3 wind;\nuniform vec4 walker;')
      .replace('#include <project_vertex>', SWAY);
    // A blade is lit the same from both sides, or half of every clump goes black.
    shader.fragmentShader = shader.fragmentShader.replace('#include <normal_fragment_begin>', 'float faceDirection = 1.0;\nvec3 normal = normalize( vNormal );\nvec3 nonPerturbedNormal = normal;');
  };
  m.customProgramCacheKey = () => 'leaf';
  return m;
}

function leafGeometry(build) {
  const pos = [];
  const nor = [];
  const col = [];
  const sway = [];
  const point = (p, n, c, s) => {
    pos.push(...p);
    nor.push(...n);
    col.push(...c);
    sway.push(s);
  };
  build((...corners) => corners.forEach((c) => point(...c)));
  const g = new THREE.BufferGeometry();
  g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3));
  g.setAttribute('normal', new THREE.Float32BufferAttribute(nor, 3));
  g.setAttribute('color', new THREE.Float32BufferAttribute(col, 3));
  g.setAttribute('sway', new THREE.Float32BufferAttribute(sway, 1));
  return g;
}
const shade = (hex, k) => new THREE.Color(hex).multiplyScalar(k).toArray();

/** A clump one meter tall: `blades` curved strips leaning out from the middle. */
function clump({ blades, spread, width, lean, root, tip, seed }) {
  const r = rng(seed);
  return leafGeometry((tri) => {
    for (let i = 0; i < blades; i++) {
      const a = (i / blades) * Math.PI * 2 + r() * 0.8;
      const [dx, dz] = [Math.cos(a), Math.sin(a)];
      const base = [dx * spread * r(), 0, dz * spread * r()];
      const tall = 0.55 + r() * 0.45;
      const out = lean * (0.5 + r());
      const w = width * (0.7 + r() * 0.6);
      const at = (t, side) => {
        const taper = (1 - t) * (0.55 + t * 0.9) * w * side;
        const reach = out * t * t;
        const p = [base[0] + dx * reach - dz * taper, tall * (t - 0.2 * out * t * t), base[2] + dz * reach + dx * taper];
        const color = shade(root, 1).map((v, k) => v + (shade(tip, 1)[k] - v) * t);
        return [p, [dx * 0.35, 0.93, dz * 0.35], color, t * t * tall];
      };
      const [a0, b0, a1, b1, end] = [at(0, -1), at(0, 1), at(0.5, -1), at(0.5, 1), at(1, 0)];
      tri(a0, b0, a1, a1, b0, b1, a1, b1, end);
    }
  });
}

/** One hemlock bough along +z from the origin, one meter long, drooping, with fingers down both sides. */
function bough() {
  return leafGeometry((tri) => {
    const at = (x, z, lift = 0) => {
      const t = Math.min(1, Math.hypot(x, z));
      const color = shade(0x16261f, 1).map((v, k) => v + (shade(0x4d6a50, 1)[k] - v) * t);
      return [[x, lift - 0.34 * z * z - Math.abs(x) * 0.22, z], [x * 0.5, 0.85, z * 0.3], color, t * t * 0.32];
    };
    const n = 6;
    for (let i = 0; i < n; i++) {
      const z = 0.08 + (i / n) * 0.8;
      const long = 0.4 * (1 - (i / n) * 0.82);
      for (const s of [-1, 1]) {
        tri(at(0, z - 0.05), at(s * long, z + long * 0.55), at(0, z + 0.13));
        tri(at(s * long * 0.45, z + long * 0.22), at(s * long * 0.7, z + long * 0.85), at(s * long * 0.2, z + 0.16));
      }
    }
    tri(at(-0.07, 0.82), at(0, 1.02), at(0.07, 0.82));
  });
}

const KINDS = {
  sedge: { geometry: () => clump({ blades: 13, spread: 0.13, width: 0.034, lean: 0.6, root: 0x5a4c30, tip: 0xe2c887, seed: 31 }), height: [0.38, 0.46], spin: true },
  weeds: { geometry: () => clump({ blades: 9, spread: 0.07, width: 0.06, lean: 0.85, root: 0x3f4426, tip: 0xa8a65e, seed: 32 }), height: [0.14, 0.24], spin: true },
};
const SUMMER = new THREE.Color(0.72, 1.15, 0.52);
const FROST = new THREE.Color(1.12, 1.2, 1.32);
const PLAIN = new THREE.Color(1, 1, 1);

export class Foliage {
  constructor(level) {
    this.level = level;
    this.root = new THREE.Group();
    level.scene.add(this.root);
    this.beds = [];
    const random = rng(907);
    const floor = (x, z) => level.world.ground.find((g) => x >= g.x0 && x <= g.x1 && z >= g.z0 && z <= g.z1)?.y ?? 0;
    const spots = FOLIAGE[level.def.id] ?? {};
    for (const [name, kind] of Object.entries(KINDS)) {
      const places = [];
      for (const [x0, z0, x1, z1, count] of spots[name] ?? []) {
        for (let i = 0; i < count; i++) {
          const x = x0 + random() * (x1 - x0);
          const z = z0 + random() * (z1 - z0);
          const tall = kind.height[0] + random() ** 1.6 * kind.height[1];
          places.push({ at: [x, floor(x, z) - 0.01, z], turn: [(random() - 0.5) * 0.2, random() * 6.28, (random() - 0.5) * 0.2], size: [tall * (0.8 + random() * 0.7), tall, tall * (0.8 + random() * 0.7)], tone: 0.7 + random() * 0.5 });
        }
      }
      this.#bed(name, kind.geometry(), places, random);
    }
    this.#branches(random);
  }

  /** Boughs in rings up every hemlock the level planted. */
  #branches(random) {
    const places = [];
    for (const { x, z, h } of this.level.batch.trees ?? []) {
      const rings = Math.round(5 + h * 0.6);
      for (let r = 0; r < rings; r++) {
        const t = r / rings;
        const y = 1 + (h * 0.98 - 1) * t;
        const reach = h * 0.3 * (1 - t) ** 0.85 + 0.25;
        const n = Math.max(4, Math.round(9 - t * 5));
        for (let i = 0; i < n; i++) {
          const a = (i / n) * 6.283 + r * 1.3 + (random() - 0.5) * 0.4;
          const long = reach * (0.82 + random() * 0.36);
          places.push({ at: [x, y + (random() - 0.5) * 0.2, z], turn: [-0.1 + (random() - 0.5) * 0.2, a, 0], size: [long * 1.15, long, long], tone: 0.72 + random() * 0.55 });
        }
      }
    }
    this.#bed('boughs', bough(), places, random);
  }

  #bed(name, geometry, places, random) {
    if (!places.length) return;
    // In no order, so drawing fewer thins a bed out evenly.
    for (let i = places.length - 1; i > 0; i--) {
      const j = Math.floor(random() * (i + 1));
      [places[i], places[j]] = [places[j], places[i]];
    }
    const mesh = new THREE.InstancedMesh(geometry, leafMaterial(), places.length);
    const m = new THREE.Matrix4();
    const q = new THREE.Quaternion();
    const e = new THREE.Euler(0, 0, 0, 'YXZ');
    const color = new THREE.Color();
    places.forEach(({ at, turn, size, tone }, i) => {
      mesh.setMatrixAt(i, m.compose(new THREE.Vector3(...at), q.setFromEuler(e.set(...turn)), new THREE.Vector3(...size)));
      mesh.setColorAt(i, color.setRGB(tone, tone * (0.94 + random() * 0.1), tone * 0.96));
    });
    mesh.frustumCulled = false;
    mesh.receiveShadow = true;
    mesh.name = name;
    this.root.add(mesh);
    this.beds.push({ name, mesh, total: places.length });
  }

  /** `share` of every bed, 0..1. Trees keep more than grass does, or they would only be poles. */
  setGraphics({ foliage }) {
    for (const { name, mesh, total } of this.beds) mesh.count = Math.round(total * (name === 'boughs' ? 0.45 + 0.55 * foliage : foliage));
  }

  get count() {
    return this.beds.reduce((n, { mesh }) => n + mesh.count, 0);
  }

  update(dt) {
    const { env, player } = this.level;
    const { weather } = env;
    const [wx, wz] = weather.gust;
    const blow = Math.hypot(wx, wz);
    // Past a certain wind, grass is already lying down.
    const k = blow ? (0.12 + 0.5 * (1 - Math.exp(-blow * 0.28))) / blow : 0;
    WIND.windTime.value += dt * (0.7 + Math.min(1.6, blow * 0.22));
    WIND.wind.value.set(wx * k, 0, wz * k);
    WIND.walker.value.set(player.pos.x, player.pos.y, player.pos.z, player.speed ?? 0);
    for (const { mesh } of this.beds) mesh.material.color.copy(PLAIN).lerp(FROST, Math.min(1, weather.rime * 1.2)).lerp(SUMMER, weather.dawn);
  }
}
