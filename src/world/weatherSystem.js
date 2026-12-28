// The seasons. Weather is numbers sliding from one kind of day to the next, and is pure.
// SeasonDressing is what they do to a level: icicles, running eaves, slush, ruts, survey nails, and who sings on the wires.
import * as THREE from 'three';
import { SEASON_SPOTS, WEATHER } from '../../data/weather.js';
import { rng } from '../engine/random.js';
import { material, plain } from '../engine/textures.js';
import { StaticBatch } from './geometry.js';

const NUMBERS = ['fog', 'mix', 'ambient', 'grip', 'muffle', 'roar', 'reach', 'wet', 'rime', 'grime', 'melt', 'thaw', 'icicles', 'drip', 'knock', 'dawn', 'birds', 'wind'];
const FALLING = ['amount', 'fall', 'size', 'opacity'];
const reading = (w) => ({
  ...Object.fromEntries(NUMBERS.map((k) => [k, w[k]])), ...Object.fromEntries(FALLING.map((k) => [k, w.snow[k]])), tint: w.tint, gust: w.snow.wind,
});
const lerp = (a, b, k) => (Array.isArray(a) ? a.map((v, i) => lerp(v, b[i], k)) : a + (b - a) * k);

export class Weather {
  constructor(id = 'ch1_hard_freeze') {
    this.id = id;
    this.now = reading(WEATHER[id]);
    this.left = 0;
    this.drift = [0, 0, 0]; // how far everything in the air has traveled
  }

  /** Turn to another kind over `seconds`. */
  set(id, seconds = 0) {
    this.id = id;
    this.from = this.now;
    this.goal = reading(WEATHER[id]);
    this.over = seconds;
    this.left = seconds;
    if (seconds <= 0) this.now = this.goal;
  }

  update(dt) {
    if (this.left > 0) {
      this.left = Math.max(0, this.left - dt);
      const k = 1 - this.left / this.over;
      const eased = k * k * (3 - 2 * k);
      this.now = Object.fromEntries(Object.keys(this.from).map((key) => [key, lerp(this.from[key], this.goal[key], eased)]));
    }
    const [wx, wz] = this.gust;
    this.drift[0] += wx * dt;
    this.drift[1] += this.fall * dt;
    this.drift[2] += wz * dt;
  }

  get name() { return WEATHER[this.id].name; }
  get loop() { return WEATHER[this.id].loop; }
  get volume() { return WEATHER[this.id].volume; }
}
// weather.fog, weather.grip and the rest read whatever it is right now.
for (const key of [...NUMBERS, ...FALLING, 'tint', 'gust']) Object.defineProperty(Weather.prototype, key, { get() { return this.now[key]; } });

// ------------------------------------------------------------- what it changes ----

const DRIP_REACH = 4.5; // meters from a running eave
const DRIP_COVER = 0.3; // the most of a footstep it can hide

/** How much cover the nearest running eave gives at a spot: 1 right under it, 0 out of earshot. */
export function dripCover(eaves, { x, y, z }) {
  let best = 0;
  for (const [x0, z0, x1, z1, top] of eaves) {
    if (y > top) continue;
    const [dx, dz] = [x1 - x0, z1 - z0];
    const t = Math.min(1, Math.max(0, ((x - x0) * dx + (z - z0) * dz) / (dx * dx + dz * dz)));
    best = Math.max(best, 1 - Math.hypot(x0 + dx * t - x, z0 + dz * t - z) / DRIP_REACH);
  }
  return Math.max(0, best);
}

/** How far a footstep carries tonight. */
export function stepCarries(radius, weather, { indoors = 0, cover = 0 } = {}) {
  const outside = 1 - indoors;
  return radius * (1 - weather.muffle * outside) * (1 - DRIP_COVER * cover * weather.drip * outside);
}

/** How far a gunshot carries tonight, as a share of a still night's. */
export const shotCarries = (weather, indoors = 0) => 1 - weather.roar * (1 - indoors);

/** What a boot sounds like on this ground in this season. */
export function stepSound(surface, weather) {
  if (surface === 'fresh_snow') return weather.grime > 0.5 || weather.melt > 0.5 ? 'slush' : weather.wet < 0.2 && weather.knock > 0.9 ? 'dry_snow' : surface;
  return surface === 'dirt' && weather.thaw > 0.5 ? 'mud' : surface;
}

const GROUND = ['asphalt', 'sidewalk', 'dirt', 'gravel'];
const WHITE = new THREE.Color(0xffffff);
const DIRTY = new THREE.Color(0x8f8a80);
const BLOWN = new THREE.Color(1.7, 2.1, 2.7); // over 1: it lifts dark ground toward snow

/** Shared surfaces, turned with the season: snow grays and goes patchy, ground darkens and shines. */
export function weatherSurfaces({ wet, rime, grime, melt, thaw }) {
  const snow = material('snow');
  snow.color.copy(WHITE).lerp(DIRTY, grime);
  snow.alphaTest = 0.02 + melt * 0.86;
  for (const name of GROUND) {
    const m = material(name);
    m.roughness = 1 - 0.62 * wet;
    m.color.setScalar(1 - 0.24 * wet);
    if (rime) m.color.lerp(BLOWN, rime * 0.8);
    if (name === 'dirt') m.color.multiply(new THREE.Color(1, 1 - 0.1 * thaw, 1 - 0.2 * thaw));
  }
}

// ----------------------------------------------------------------- birds ----

const SONGS = { cardinal: 'bird_cardinal', chickadee: 'bird_chickadee', robin: 'bird_robin' };
const KINDS = Object.keys(SONGS);
const FEATHERS = {
  cardinal: { back: 0x9a1c1c, breast: 0xc22a22, head: 0xb42420, beak: 0xe0803a, crest: true },
  chickadee: { back: 0x6d7076, breast: 0xd9d2c0, head: 0x17181a, beak: 0x17181a, crest: false },
  robin: { back: 0x4b463f, breast: 0xb5552a, head: 0x26241f, beak: 0xd8a440, crest: false },
};

/** A songbird, facing +z, feet at the origin. */
export function songbird(kind) {
  const c = FEATHERS[kind];
  const b = new StaticBatch();
  const ball = (color, [x, y, z], [w, h, d], tilt = 0) => b.add(new THREE.SphereGeometry(1, 12, 9).scale(w, h, d).rotateX(tilt).translate(x, y, z), plain(color, { roughness: 0.85 }));
  ball(c.back, [0, 0.075, -0.008], [0.036, 0.042, 0.06], -0.55);
  ball(c.breast, [0, 0.072, 0.014], [0.033, 0.04, 0.042], -0.4);
  for (const s of [-1, 1]) ball(c.back, [s * 0.033, 0.075, -0.018], [0.01, 0.026, 0.05], -0.6);
  ball(c.head, [0, 0.132, 0.034], [0.026, 0.026, 0.027]);
  if (c.crest) b.add(new THREE.ConeGeometry(0.016, 0.05, 8).rotateX(-0.6).translate(0, 0.164, 0.018), plain(c.head, { roughness: 0.85 }));
  b.add(new THREE.ConeGeometry(0.009, 0.026, 8).rotateX(Math.PI / 2).translate(0, 0.128, 0.068), plain(c.beak));
  b.box(plain(c.back, { roughness: 0.85 }), [0, 0.03, -0.085], [0.026, 0.008, 0.085], { rot: [-0.75, 0, 0] });
  for (const s of [-1, 1]) {
    b.add(new THREE.SphereGeometry(0.004, 6, 5).translate(s * 0.022, 0.138, 0.046), plain(0x050505, { roughness: 0.2 }));
    b.cylinder(plain(0x3a2c22), [s * 0.012, 0.018, 0.004], 0.003, 0.003, 0.036, 5);
  }
  const root = new THREE.Group();
  b.build(root);
  return root;
}

// -------------------------------------------------------------- dressing ----

const DROPS = 14;
const FLOWN = 25; // seconds before a scared bird comes back

export class SeasonDressing {
  constructor(level) {
    this.level = level;
    this.spots = SEASON_SPOTS[level.def.id];
    this.random = rng(181);
    this.root = new THREE.Group();
    level.scene.add(this.root);
    this.#icicles();
    this.#mud();
    this.#birds();
    this.drops = Array.from({ length: DROPS }, () => {
      const mesh = new THREE.Mesh(new THREE.BoxGeometry(0.012, 0.085, 0.012), new THREE.MeshBasicMaterial({ color: 0xb9cad6, transparent: true, opacity: 0.6 }));
      mesh.visible = false;
      this.root.add(mesh);
      return { mesh, v: 0, floor: 0 };
    });
    this.dripIn = 0;
    this.knockIn = 3;
  }

  #icicles() {
    this.teeth = [];
    for (const [x0, z0, x1, z1, y] of this.spots.eaves) {
      const n = Math.round(Math.hypot(x1 - x0, z1 - z0) / 0.24);
      for (let i = 0; i < n; i++) {
        const t = (i + 0.5 + (this.random() - 0.5) * 0.7) / n;
        const length = 0.09 + this.random() ** 3 * 0.5;
        this.teeth.push({ x: x0 + (x1 - x0) * t, y, z: z0 + (z1 - z0) * t, length, r: 0.011 + length * 0.045 });
      }
    }
    const tooth = new THREE.ConeGeometry(1, 1, 7).rotateX(Math.PI).translate(0, -0.5, 0);
    this.ice = new THREE.InstancedMesh(tooth, plain(0xc4d8e6, { roughness: 0.12, metalness: 0.1, transparent: true, opacity: 0.62 }), this.teeth.length);
    this.ice.frustumCulled = false;
    this.root.add(this.ice);
    this.grown = -1;
  }

  #freeze(k) {
    if (Math.abs(k - this.grown) < 0.01) return;
    this.grown = k;
    const m = new THREE.Matrix4();
    this.teeth.forEach(({ x, y, z, length, r }, i) => {
      // They go short ones first.
      const left = Math.max(0, length * k - (1 - k) * 0.05);
      const wide = left > 0 ? r * (0.45 + 0.55 * k) : 0;
      this.ice.setMatrixAt(i, m.makeScale(wide, left, wide).setPosition(x, y, z));
    });
    this.ice.instanceMatrix.needsUpdate = true;
  }

  /** Under the snow all along: slushbanks, tire ruts, and brass nails with a number stamped in each. */
  #mud() {
    const { level, spots } = this;
    const floor = (x, z) => level.world.ground.find((g) => x >= g.x0 && x <= g.x1 && z >= g.z0 && z <= g.z1)?.y ?? 0;
    const slush = new StaticBatch();
    for (const { center, points, y } of level.def.snow) {
      const reach = (k) => Math.max(...points.map((p) => Math.abs(p[k] - center[k])));
      const along = reach(0) > reach(1) ? 0 : 1;
      // The plow left a ridge down the long side of every drift.
      const bank = [center[0], center[1]];
      bank[1 - along] += reach(1 - along) * 0.42;
      const outline = points.map((p) => p.map((v, k) => bank[k] + (v - center[k]) * (k === along ? 0.9 : 0.34)));
      slush.drift(material('slush'), bank, outline, y, 0.2, 1.6);
    }
    this.banks = new THREE.Group();
    slush.build(this.banks);

    const under = new StaticBatch();
    const track = material('tire_rut', { transparent: true, depthWrite: false, polygonOffset: true, polygonOffsetFactor: -2 });
    for (const [x0, z0, x1, z1] of spots.ruts) {
      const [dx, dz] = [x1 - x0, z1 - z0];
      const len = Math.hypot(dx, dz);
      const steps = Math.ceil(len / 1.5);
      const [nx, nz] = [-dz / len, dx / len];
      for (const side of [-0.74, 0.74]) {
        const edge = (i, w) => {
          const t = i / steps;
          const wander = side + Math.sin(i * 0.55) * 0.09 + w * 0.15;
          const [x, z] = [x0 + dx * t + nx * wander, z0 + dz * t + nz * wander];
          return [x, floor(x, z) + 0.014, z];
        };
        const verts = [];
        const uv = [];
        for (let i = 0; i < steps; i++) {
          const [a, b, c, d] = [edge(i, -1), edge(i, 1), edge(i + 1, -1), edge(i + 1, 1)];
          verts.push(...a, ...b, ...c, ...b, ...d, ...c);
          uv.push(0, i * 1.5, 1, i * 1.5, 0, i * 1.5 + 1.5, 1, i * 1.5, 1, i * 1.5 + 1.5, 0, i * 1.5 + 1.5);
        }
        const g = new THREE.BufferGeometry();
        g.setAttribute('position', new THREE.Float32BufferAttribute(verts, 3));
        g.setAttribute('uv', new THREE.Float32BufferAttribute(uv, 2));
        g.setAttribute('normal', new THREE.Float32BufferAttribute(verts.map((_, i) => (i % 3 === 1 ? 1 : 0)), 3));
        under.add(g, track);
      }
    }
    const brass = plain(0xd8a848, { metalness: 0.55, roughness: 0.28 });
    for (const [x, z] of spots.nails) {
      const y = floor(x, z);
      under.cylinder(brass, [x, y + 0.012, z], 0.034, 0.038, 0.024, 16);
      under.cylinder(plain(0x4a3818, { metalness: 0.4 }), [x, y + 0.025, z], 0.011, 0.011, 0.003, 10);
      // A lath and a strip of flagging, so the next man finds it.
      under.box(material('wood'), [x + 0.14, y + 0.2, z], [0.035, 0.42, 0.012], { rot: [0, 0.4, 0.1] });
      under.box(material('cloth', { color: 0xb8742a }), [x + 0.19, y + 0.31, z + 0.01], [0.15, 0.03, 0.006], { rot: [0, 0.4, -0.7] });
    }
    this.under = new THREE.Group();
    under.build(this.under);
    this.track = track;
    this.root.add(this.banks, this.under);
  }

  #birds() {
    // Two or three to a span, never evenly.
    const spans = (this.level.batch.wires ?? []).filter(({ from, to }) => Math.hypot(to[0] - from[0], to[2] - from[2]) > 8);
    const perches = spans.flatMap(({ at }, i) => (i % 3 === 0 ? [0.36, 0.405, 0.68] : i % 3 === 1 ? [0.55] : []).map((t) => at(t)));
    this.birds = perches.slice(0, 14).map((p, i) => {
      const kind = KINDS[[0, 1, 2, 0, 2, 1][i % 6]];
      const mesh = songbird(kind);
      mesh.scale.setScalar(1.7); // a real one is a dot at that height
      mesh.position.set(...p);
      this.root.add(mesh);
      return { kind, mesh, home: p, wait: 0.6 + this.random() * 6, yaw: this.random() * 6.28, turn: 0, away: 0, singing: 0 };
    });
  }

  /** A shot. Everything on the wire leaves. */
  startle() {
    for (const b of this.birds) if (!b.away) b.away = 0.001;
  }

  /** How much of a footstep the running eaves would cover here. */
  cover(pos) {
    return dripCover(this.spots.eaves, pos);
  }

  update(dt) {
    const { weather } = this.level.env;
    weatherSurfaces(weather);
    this.#freeze(weather.icicles);
    this.banks.visible = weather.grime > 0.35;
    this.banks.position.y = -0.2 * (1 - weather.grime);
    this.under.visible = weather.thaw > 0.05;
    this.track.opacity = weather.thaw;
    this.#eaves(dt, weather);
    this.#boilers(dt, weather);
    this.#sing(dt, weather);
  }

  #eaves(dt, { drip }) {
    const { level, random } = this;
    const { audio } = level;
    for (const d of this.drops) {
      if (!d.mesh.visible) continue;
      d.v += 9.8 * dt;
      d.mesh.position.y -= d.v * dt;
      if (d.mesh.position.y > d.floor) continue;
      d.mesh.visible = false;
      audio.playAt(random() < 0.4 ? 'tin_drip' : 'eave_drip', [d.mesh.position.x, d.floor + 0.05, d.mesh.position.z], { volume: 0.5, rate: 0.8 + random() * 0.5, ref: 1.6, rolloff: 1.5, reverb: 0.3 });
    }
    if (drip < 0.02) return;
    this.dripIn -= dt;
    if (this.dripIn > 0) return;
    this.dripIn = (0.09 + random() * 0.2) / drip;
    const ear = level.player.pos;
    const near = this.teeth.filter((k) => Math.hypot(k.x - ear.x, k.z - ear.z) < 13);
    const free = this.drops.find((d) => !d.mesh.visible);
    if (!near.length || !free) return;
    const from = near[Math.floor(random() * near.length)];
    free.v = 0;
    free.floor = level.world.support(from.x, from.z, from.y)?.y ?? 0;
    free.mesh.position.set(from.x, from.y - from.length * this.grown, from.z);
    free.mesh.visible = true;
  }

  /** High pressure, cold iron: a hammer in the pipes, and a breath of steam out of whatever leaks. */
  #boilers(dt, { knock }) {
    if (knock < 0.02) return;
    this.knockIn -= dt;
    if (this.knockIn > 0) return;
    const { level, random, spots } = this;
    this.knockIn = (5 + random() * 7) / knock;
    const at = spots.boilers[Math.floor(random() * spots.boilers.length)];
    level.audio.playAt('steam_knock', at, { volume: 0.75, rate: 0.9 + random() * 0.2, ref: 2.4, rolloff: 1.2, reverb: 0.5 });
    if (Math.hypot(...at.map((v, i) => v - level.game.camera.position.toArray()[i])) < 16) level.puff(at, { color: 0xd6dde2, size: 1.5, life: 1.8, rise: 0.7, opacity: 0.4 });
  }

  #sing(dt, { birds }) {
    for (const b of this.birds) {
      b.mesh.visible = birds > 0.5 && b.away < 3;
      if (birds <= 0.5) {
        b.away = 0;
        continue;
      }
      if (b.away) {
        b.away += dt;
        const t = Math.min(3, b.away);
        b.mesh.position.set(b.home[0] + Math.sin(b.yaw) * t * 6, b.home[1] + t * 3.2 + Math.abs(Math.sin(t * 24)) * 0.12, b.home[2] + Math.cos(b.yaw) * t * 6);
        if (b.away > FLOWN) {
          b.away = 0;
          b.mesh.position.set(...b.home);
        }
        continue;
      }
      b.singing = Math.max(0, b.singing - dt);
      b.turn -= dt;
      if (b.turn <= 0) {
        b.turn = 0.7 + this.random() * 2.6;
        b.yaw += (this.random() - 0.5) * 1.6;
      }
      const { rotation } = b.mesh;
      rotation.y += (b.yaw - rotation.y) * Math.min(1, dt * 14);
      rotation.x = b.singing ? -0.28 + Math.sin(this.level.time * 30) * 0.03 : Math.sin(this.level.time * 2 + b.home[0]) * 0.04;
      b.wait -= dt;
      if (b.wait > 0) continue;
      b.wait = 3.5 + this.random() * 9;
      b.singing = 1.6;
      this.level.audio.playAt(SONGS[b.kind], [b.home[0], b.home[1] + 0.15, b.home[2]], { volume: 0.75, rate: 0.94 + this.random() * 0.12, ref: 5, rolloff: 0.9, reverb: 0.2 });
    }
  }
}
