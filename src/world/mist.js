// Ground mist: sheets lying low on the street, and pieces of fog that drift through it. Howard leaves a hole in both, and it closes behind him.
// MistField is where the pieces are, and is pure. GroundMist draws them.
import * as THREE from 'three';
import { undoToneMap } from '../engine/quality.js';
import { rng } from '../engine/random.js';
import { noiseTexture, spriteTexture } from '../engine/textures.js';

const RADIUS = 15; // meters around Howard that the pieces live in
const PUSH = 3; // how near he gets before one gives way
const TRAIL = 6; // places he has just been, still open
const CLOSES = 2.6; // seconds a hole takes to fill
const clamp = (v, a, b) => Math.max(a, Math.min(b, v));

/** Wisps in the air around a walker. They wrap round him, so there are always the same few, wherever he goes. */
export class MistField {
  constructor(count, seed = 77) {
    const r = rng(seed);
    this.wisps = Array.from({ length: count }, () => {
      const a = r() * Math.PI * 2;
      const d = Math.sqrt(r()) * RADIUS;
      return { x: Math.cos(a) * d, z: Math.sin(a) * d, y: 0.25 + r() * 0.75, size: 1.8 + r() * 2.4, vx: 0, vz: 0, turn: r() * 6.28, spin: (r() - 0.5) * 0.12, phase: r() * 6.28, alpha: 0 };
    });
    this.trail = Array.from({ length: TRAIL }, () => ({ x: 0, z: 0, open: 0 }));
    this.next = 0;
    this.time = 0;
  }

  /** walker: { x, z, speed }. wind: [x, z] in meters a second. */
  update(dt, walker, wind = [0, 0]) {
    this.time += dt;
    const reach = PUSH + Math.min(1.4, walker.speed * 0.25);
    for (const w of this.wisps) {
      const breeze = 0.16;
      const wantX = wind[0] * breeze + Math.sin(this.time * 0.23 + w.phase) * 0.14;
      const wantZ = wind[1] * breeze + Math.cos(this.time * 0.19 + w.phase * 1.7) * 0.14;
      w.vx += (wantX - w.vx) * Math.min(1, dt * 0.9);
      w.vz += (wantZ - w.vz) * Math.min(1, dt * 0.9);
      const dx = w.x - walker.x;
      const dz = w.z - walker.z;
      const d = Math.hypot(dx, dz) || 0.001;
      if (d < reach) {
        // Out of his way, and round behind him. The faster he goes the harder it turns.
        const k = (1 - d / reach) * dt * (1.4 + walker.speed * 1.7);
        const side = Math.sin(w.phase) > 0 ? 1 : -1;
        w.vx += (dx / d) * k - (dz / d) * k * 0.7 * side;
        w.vz += (dz / d) * k + (dx / d) * k * 0.7 * side;
        w.spin += side * k * 0.12;
      }
      w.spin *= 1 - Math.min(1, dt * 0.35);
      w.x += w.vx * dt;
      w.z += w.vz * dt;
      w.turn += w.spin * dt * 6;
      // Off one edge, back in at the other.
      const away = Math.hypot(w.x - walker.x, w.z - walker.z);
      if (away > RADIUS) {
        const back = Math.min(2, (2 * RADIUS * 0.98) / away);
        w.x += (walker.x - w.x) * back;
        w.z += (walker.z - w.z) * back;
      }
      const now = Math.hypot(w.x - walker.x, w.z - walker.z);
      w.alpha = clamp((now - 1.1) / 2.2, 0, 1) * clamp((RADIUS - now) / 4, 0, 1);
    }
    for (const t of this.trail) t.open = Math.max(0, t.open - dt / CLOSES);
    const last = this.trail[(this.next + TRAIL - 1) % TRAIL];
    if (Math.hypot(walker.x - last.x, walker.z - last.z) > 0.7) {
      Object.assign(this.trail[this.next], { x: walker.x, z: walker.z, open: clamp(0.45 + walker.speed * 0.14, 0, 1) });
      this.next = (this.next + 1) % TRAIL;
    }
  }
}

const LAMPS = 7;
const LIT = `
  uniform vec3 lampAt[${LAMPS}]; uniform vec3 lampColor[${LAMPS}]; uniform vec3 haze;
  vec3 lit(vec3 p) {
    vec3 sum = haze;
    for (int i = 0; i < ${LAMPS}; i++) {
      vec3 d = lampAt[i] - p;
      sum += lampColor[i] / (1.0 + dot(d, d) * 0.22);
    }
    return sum;
  }`;
const FINISH = `
  #include <tonemapping_fragment>
  #include <colorspace_fragment>`;

export class GroundMist {
  constructor(level) {
    this.level = level;
    this.field = new MistField(0);
    this.strength = 0;
    this.uniforms = {
      time: { value: 0 }, amount: { value: 0 }, haze: { value: new THREE.Color() }, tNoise: { value: noiseTexture() }, tPuff: { value: spriteTexture('smoke') },
      lampAt: { value: Array.from({ length: LAMPS }, () => new THREE.Vector3(0, -99, 0)) }, lampColor: { value: Array.from({ length: LAMPS }, () => new THREE.Color(0)) },
      walker: { value: new THREE.Vector3() }, swirl: { value: 0 }, trail: { value: Array.from({ length: TRAIL }, () => new THREE.Vector3()) }, drift: { value: new THREE.Vector2() },
    };
    this.root = new THREE.Group();
    this.root.visible = false;
    level.scene.add(this.root);
    this.sheets = [];
    this.setGraphics({ layers: 0, wisps: 0 });
  }

  setGraphics({ layers, wisps }) {
    for (const m of [...this.sheets, this.pieces].filter(Boolean)) {
      this.root.remove(m);
      m.geometry.dispose();
      m.material.dispose();
    }
    this.sheets = Array.from({ length: layers }, (_, i) => this.#sheet(i, layers));
    this.field = new MistField(wisps);
    this.pieces = wisps ? this.#pieces(wisps) : null;
  }

  /** A square of low fog that goes where he goes. The pattern stays with the street. */
  #sheet(i, of) {
    const g = new THREE.PlaneGeometry(46, 46, 22, 22).rotateX(-Math.PI / 2);
    const mesh = new THREE.Mesh(g, new THREE.ShaderMaterial({
      uniforms: { ...this.uniforms, layer: { value: i }, share: { value: 1 / Math.sqrt(of) } },
      vertexShader: `varying vec3 vP; varying vec3 vLit; ${LIT}
        void main() { vec4 p = modelMatrix * vec4(position, 1.0); vP = p.xyz; vLit = lit(p.xyz); gl_Position = projectionMatrix * viewMatrix * p; }`,
      fragmentShader: `varying vec3 vP; varying vec3 vLit;
        uniform sampler2D tNoise; uniform float time; uniform float amount; uniform float layer; uniform float share; uniform float swirl;
        uniform vec3 walker; uniform vec2 drift; uniform vec3 trail[${TRAIL}];
        void main() {
          vec2 off = vP.xz - walker.xz;
          float d = length(off);
          // Turned round him as he goes by.
          float a = swirl * exp(-d * d * 0.16) * 1.3;
          vec2 p = walker.xz + mat2(cos(a), -sin(a), sin(a), cos(a)) * off - drift * (0.8 + layer * 0.25);
          float n = texture2D(tNoise, p * 0.052 + layer * 0.37).r * 0.62 + texture2D(tNoise, p * 0.13 + vec2(time * 0.008, -time * 0.006) + layer * 0.19).r * 0.38;
          float body = smoothstep(0.3 + layer * 0.05, 0.82, n);
          float hole = 1.0 - exp(-d * d / 1.7);
          for (int i = 0; i < ${TRAIL}; i++) { vec2 t = vP.xz - trail[i].xy; hole *= 1.0 - trail[i].z * exp(-dot(t, t) / 1.1); }
          float alpha = amount * share * body * hole * smoothstep(23.0, 11.0, d) * smoothstep(1.8, 7.5, d) * (1.0 - layer * 0.22);
          if (alpha < 0.004) discard;
          gl_FragColor = vec4(vLit, min(0.75, alpha)); ${FINISH}
        }`,
      transparent: true, depthWrite: false, side: THREE.DoubleSide,
    }));
    mesh.position.y = 0.17 + i * 0.27;
    mesh.frustumCulled = false;
    mesh.renderOrder = 2 + i;
    this.root.add(mesh);
    return mesh;
  }

  #pieces(count) {
    const quad = new THREE.PlaneGeometry(1, 1);
    const g = new THREE.InstancedBufferGeometry();
    g.index = quad.index;
    g.setAttribute('position', quad.attributes.position);
    g.setAttribute('uv', quad.attributes.uv);
    this.spots = new THREE.InstancedBufferAttribute(new Float32Array(count * 4), 4).setUsage(THREE.DynamicDrawUsage);
    this.looks = new THREE.InstancedBufferAttribute(new Float32Array(count * 2), 2).setUsage(THREE.DynamicDrawUsage);
    g.setAttribute('spot', this.spots); // x, y, z, size
    g.setAttribute('look', this.looks); // turn, alpha
    g.instanceCount = count;
    const mesh = new THREE.Mesh(g, new THREE.ShaderMaterial({
      uniforms: this.uniforms,
      vertexShader: `attribute vec4 spot; attribute vec2 look; varying vec2 vUv; varying float vA; varying vec3 vLit; ${LIT}
        void main() {
          vUv = uv; vA = look.y; vLit = lit(spot.xyz);
          vec2 p = mat2(cos(look.x), -sin(look.x), sin(look.x), cos(look.x)) * position.xy * vec2(1.0, 0.62) * spot.w;
          vec4 at = viewMatrix * vec4(spot.xyz, 1.0);
          at.xy += p;
          // Thin out against the lens instead of slapping into it.
          vA *= smoothstep(0.8, 3.2, -at.z);
          gl_Position = projectionMatrix * at;
        }`,
      fragmentShader: `uniform sampler2D tPuff; uniform float amount; varying vec2 vUv; varying float vA; varying vec3 vLit;
        void main() { float a = texture2D(tPuff, vUv).a * vA * amount * 0.85; if (a < 0.004) discard; gl_FragColor = vec4(vLit * 1.1, a); ${FINISH} }`,
      transparent: true, depthWrite: false,
    }));
    mesh.frustumCulled = false;
    mesh.renderOrder = 6;
    this.root.add(mesh);
    return mesh;
  }

  update(dt) {
    const { env, player } = this.level;
    const { weather } = env;
    // Thickest on a freezing night, gone indoors and on a clear morning. Nothing lies on the ground in a gale.
    const gale = Math.min(1, Math.hypot(...weather.gust) / 9);
    this.strength = (0.7 + 0.72 * weather.mix) * (1 - gale * 0.55) * (1 - weather.dawn) * (1 - env.indoors);
    this.root.visible = this.strength > 0.01 && (this.sheets.length > 0 || Boolean(this.pieces));
    const walker = { x: player.pos.x, z: player.pos.z, speed: player.speed ?? 0 };
    this.field.update(dt, walker, weather.gust);
    if (!this.root.visible) return;

    const u = this.uniforms;
    u.time.value += dt;
    u.amount.value = this.strength;
    u.haze.value.setRGB(...undoToneMap(env.scene.fog.color.toArray().map((v) => v * 1.25 + 0.004)));
    env.slots.forEach(({ light }, i) => {
      if (i >= LAMPS) return;
      const on = light.intensity + (env.keys.find((k) => k.fixture && k.fixture === env.slots[i].fixture)?.light.intensity ?? 0);
      u.lampAt.value[i].copy(light.position);
      u.lampColor.value[i].copy(light.color).multiplyScalar(on * 0.0085);
    });
    u.walker.value.set(walker.x, 0, walker.z);
    u.swirl.value += (Math.min(1.4, walker.speed * 0.28) - u.swirl.value) * Math.min(1, dt * 1.6);
    u.drift.value.x += (weather.gust[0] * 0.12 + 0.05) * dt;
    u.drift.value.y += weather.gust[1] * 0.12 * dt;
    this.field.trail.forEach((t, i) => u.trail.value[i].set(t.x, t.z, t.open));
    // It lies on the street, not on whatever roof he has climbed.
    for (const m of this.sheets) {
      m.position.x = walker.x;
      m.position.z = walker.z;
    }
    if (!this.pieces) return;
    this.field.wisps.forEach((w, i) => {
      this.spots.setXYZW(i, w.x, w.y + w.size * 0.16, w.z, w.size);
      this.looks.setXY(i, w.turn, w.alpha);
    });
    this.spots.needsUpdate = true;
    this.looks.needsUpdate = true;
  }
}
