// What every level shares: ground, solids, fires, lamps, tapes, pickups, hidden ink, guards and talkers.
// A level subclass adds its own look in construct() and its own puzzle on top.
import * as THREE from 'three';
import { BARKS, HOWARD, VOICES } from '../data/dialogue.js';
import { TALKS } from '../data/talks.js';
import { STAGGER } from '../../data/gear.js';
import { PALETTE, RITUALS } from '../../data/rituals.js';
import { CollisionWorld, rayBox } from '../engine/collision.js';
import { CLIMB, pipePoint } from '../engine/pipes.js';
import { art, cipherTexture } from '../engine/signage.js';
import { FIRE_FRAMES, glowMaterial, material, plain, spriteTexture } from '../engine/textures.js';
import { buildSolids } from '../world/architecture.js';
import { Environment, lightAt } from '../world/environment.js';
import { Foliage } from '../world/foliage.js';
import { boxGeometry, boxMesh, castShadows, StaticBatch, assembly } from '../world/geometry.js';
import { GuardBody, GuardBrain } from '../world/guard.js';
import { GroundMist } from '../world/mist.js';
import { NOISE } from '../world/noise.js';
import { playerVisibility } from '../world/perception.js';
import { billboard, ribbon, saltLine, stencil, tagBoard } from '../world/symbols.js';
import { sedan } from '../world/vehicles.js';
import { Talk } from '../world/talk.js';
import { SeasonDressing, stepSound } from '../world/weatherSystem.js';
import { buildClimbingHand } from '../weapons/gloves.js';

export const box = (x, y, z, w, h, d) => ({ min: [x - w / 2, y - h / 2, z - d / 2], max: [x + w / 2, y + h / 2, z + d / 2] });
export const ease = (v, target, dt, rate) => v + (target - v) * Math.min(1, dt * rate);

const GROUND = {
  asphalt: ['asphalt', 4], dirt: ['dirt', 4], gravel: ['gravel', 3], concrete: ['sidewalk', 2.6], tile: ['tile_floor', 2.4],
};
const TAPE_HUM_RADIUS = 5;
const WHISTLE_EVERY = 260; // seconds between blasts, after the first
const WHISTLE_REMARK = 4.5;
const HAIL = 6.5; // meters at which somebody with something to say calls out
const QUIET = { speak() {} }; // what bystanders get to say during a scene: nothing

export class Level {
  constructor(game, def, gear) {
    this.game = game;
    this.def = def;
    this.gear = gear;
    this.scene = new THREE.Scene();
    this.world = new CollisionWorld(def.colliders, def.ground, def.snow);
    this.env = new Environment(this.scene, { interiors: def.interiors, fogScale: def.fogScale, weather: def.weather });
    this.batch = new StaticBatch();
    this.time = 0;
    this.items = [];
    this.fires = [];
    this.tapes = [];
    this.pickups = [];
    this.ciphers = [];
    this.guards = [];
    this.talkers = [];
    this.puffs = [];
    this.tracers = [];
    this.pools = [];
    this.debris = [];
    this.leaks = [];
    this.breakables = new Map(); // collider id -> the thing Howard can put a boot through
    this.rituals = RITUALS[def.id];
    this.whistle = this.rituals.whistle;
    this.whistled = 0; // counts up from the first blast until Howard says something
    this.checkpoint = def.respawn;
  }

  build() {
    this.#ground();
    buildSolids(this.batch, this.def.colliders);
    for (const p of this.def.pipes) this.#standpipe(p);
    this.#howardsCar(this.def.car);
    for (const c of this.def.colliders) if (c.breakable) this.#breakable(c);
    this.construct();
    this.#rituals();
    // Somebody's lamp, falling out of the window onto the weather.
    for (const { pos, n, w, h, boarded } of this.batch.lit ?? []) this.env.shaft(pos, n, { w, h, reach: 1.6 + h * 0.8, opacity: boarded ? 0.1 : 0.2 });
    this.batch.build(this.scene);
    this.seasons = new SeasonDressing(this);
    this.hands = [-1, 1].map((s) => this.put(buildClimbingHand(s), 0, 0, 0));
    // A tape he already has is not here twice.
    for (const c of this.def.cassettes) if (!this.game.tapes.has(c.id)) this.#tape(c);
    for (const p of this.def.pickups) this.#pickup(p);
    for (const c of this.def.ciphers) this.#cipher(c);
    for (const g of this.def.guards) this.#guard(g);
    // Guards rank last so barrels exist for them to warm their hands at.
    castShadows(this.scene);
    this.foliage = new Foliage(this);
    this.mist = new GroundMist(this);
  }

  /** `preset` from GRAPHICS in src/engine/quality.js. `post`: frames go through the HDR chain. */
  setGraphics(preset, post) {
    this.env.setGraphics(preset, post);
    this.foliage.setGraphics(preset);
    this.mist.setGraphics(preset);
    // The painted blob under a pair of boots carries less once there is a real shadow as well.
    this.scene.traverse((o) => { if (o.userData.blob) o.material.opacity = o.userData.blob * (preset.shadow ? 0.62 : 1); });
  }

  construct() {}

  get audio() {
    return this.game.audio;
  }

  get hud() {
    return this.game.hud;
  }

  get player() {
    return this.game.player;
  }

  /** Only when Howard has both feet on the ground. */
  walking = () => this.game.player.mode === 'walk';

  put(object, x, y, z, parent = this.scene) {
    object.position.set(x, y, z);
    parent.add(object);
    return object;
  }

  // ------------------------------------------------------------ breakables ----

  /** The pipe under the town: plink, plink, hiss, from three places in turn. Returns the leak, to hush or follow. */
  leak(spots, { volume = 1, every = 5.2 } = {}) {
    const leak = { spots, volume, every, wait: 1 + Math.random() * 3, step: 0, quiet: false, onStep() {} };
    this.leaks.push(leak);
    return leak;
  }

  #drip(dt) {
    for (const k of this.leaks) {
      if (k.quiet) continue;
      k.wait -= dt;
      if (k.wait > 0) continue;
      const at = k.spots[k.step];
      const last = k.step === k.spots.length - 1;
      this.audio.playAt(last ? 'pipe_hiss' : 'pipe_plink', at, { volume: (last ? 0.5 : 0.7) * k.volume, rate: last ? 1 : 1 - k.step * 0.16, ref: 1.6, rolloff: 1.5 });
      if (Math.hypot(...at.map((v, i) => v - this.game.camera.position.toArray()[i])) < 14) {
        this.puff(at, last ? { color: 0xd6dde2, size: 1.1, life: 1.3, rise: 0.5, opacity: 0.4 } : { color: 0xa8c4cc, size: 0.32, life: 0.4, rise: -0.6, opacity: 0.6 });
      }
      k.onStep(k.step);
      k.step = last ? 0 : k.step + 1;
      k.wait = last ? k.every : 0.85;
    }
  }

  /** A nailed-up door or a wall of crates. Drawn in loose pieces, so it can come apart into them. */
  #breakable(c) {
    const size = c.max.map((v, i) => v - c.min[i]);
    const mid = c.max.map((v, i) => (v + c.min[i]) / 2);
    const along = size[0] > size[2] ? 0 : 2; // the axis its width runs on
    const root = this.put(new THREE.Group(), mid[0], c.min[1], mid[2]);
    const pieces = [];
    const piece = (mat, w, h, d, a, y, out = 0, tilt = 0) => {
      const geometry = along === 0 ? boxGeometry(w, h, d, { scale: 1 }) : boxGeometry(d, h, w, { scale: 1 });
      const m = new THREE.Mesh(geometry, mat);
      m.position.set(along === 0 ? a : out, y, along === 0 ? out : a);
      m.rotation[along === 0 ? 'z' : 'x'] = tilt;
      m.userData = { stands: h > d * 3 && h > 0.5, rest: h > d * 3 && h > 0.5 ? d / 2 : h / 2 };
      root.add(m);
      pieces.push(m);
    };
    const [width, high, deep] = [size[along], size[1], size[along === 0 ? 2 : 0]];
    if (c.breakable === 'crates') {
      const cols = Math.max(1, Math.round(width / 0.85));
      const rows = Math.max(1, Math.round(high / 0.8));
      for (let i = 0; i < cols; i++) {
        for (let j = 0; j < rows; j++) {
          const shift = ((i * 7 + j * 5) % 3 - 1) * 0.03;
          piece(material('crate'), width / cols - 0.03, high / rows - 0.02, deep - 0.06 - Math.abs(shift), (i + 0.5) * (width / cols) - width / 2, (j + 0.5) * (high / rows), shift);
        }
      }
    } else {
      const planks = Math.max(3, Math.round(width / 0.2));
      for (let i = 0; i < planks; i++) piece(material('wood_dark'), width / planks - 0.012, high - 0.03, deep * 0.45, (i + 0.5) * (width / planks) - width / 2, high / 2);
      for (const s of [-1, 1]) for (const [y, tilt] of [[high * 0.24, 0.05], [high * 0.55, -0.09], [high * 0.8, 0.04]]) piece(material('crate'), width + 0.12, 0.13, 0.03, 0, y, s * (deep * 0.24 + 0.014), tilt * s);
    }
    this.breakables.set(c.id, { collider: c, root, pieces });
  }

  /** Put a boot, or a barrel, through it. `dir` is which way the pieces go. False if there is nothing to break. */
  breakOpen(id, dir) {
    const b = this.breakables.get(id);
    if (!b) return false;
    this.breakables.delete(id);
    this.world.setEnabled(id, false);
    const { min, max } = b.collider;
    const mid = min.map((v, i) => (v + max[i]) / 2);
    b.pieces.forEach((mesh, i) => {
      const r = (k) => ((Math.sin(i * 12.9898 + k * 78.233) * 43758.5453) % 1 + 1) % 1;
      const speed = 2.2 + r(1) * 3.4;
      this.debris.push({
        mesh, floor: mesh.userData.rest + 0.01 + (i % 3) * 0.012, still: false,
        v: [dir[0] * speed + (r(2) - 0.5) * 1.6, 1 + r(3) * 2.6, dir[2] * speed + (r(4) - 0.5) * 1.6],
        w: [(r(5) - 0.5) * 9, (r(6) - 0.5) * 5, (r(7) - 0.5) * 9],
      });
    });
    for (let i = 0; i < 5; i++) this.puff([mid[0] + (i - 2) * 0.22, min[1] + 0.4 + i * 0.3, mid[2]], { color: 0x9a8468, size: 1.2, life: 0.8, rise: 0.4, opacity: 0.55 });
    this.audio.playAt('wood_break', mid, { volume: 1, ref: 4, reverb: 0.5 });
    this.game.emitNoise(NOISE.boot_door, mid);
    this.onBreak(id);
    return true;
  }

  onBreak() {}

  /** He has just watched this tape for the first time. */
  onFootage() {}

  /** Planks and crates find the floor and stay there. */
  #settle(dt) {
    for (const d of this.debris) {
      if (d.still) continue;
      d.v[1] -= 9.8 * dt;
      const { position: p, rotation: r } = d.mesh;
      p.set(p.x + d.v[0] * dt, p.y + d.v[1] * dt, p.z + d.v[2] * dt);
      r.set(r.x + d.w[0] * dt, r.y + d.w[1] * dt, r.z + d.w[2] * dt);
      if (p.y > d.floor || d.v[1] > 0) continue;
      p.y = d.floor;
      d.v[1] *= -0.25;
      for (const k of [0, 2]) d.v[k] *= 0.45;
      d.w = d.w.map((v) => v * 0.4);
      if (Math.abs(d.v[1]) > 0.5) continue;
      d.still = true;
      // Flat, whichever way it was heading.
      r.x = Math.round(r.x / Math.PI) * Math.PI + (d.mesh.userData.stands ? Math.PI / 2 : 0);
      r.z = Math.round(r.z / Math.PI) * Math.PI;
    }
  }

  // -------------------------------------------------------------- pieces ----

  #ground() {
    const b = this.batch;
    for (const g of this.def.ground) {
      const [name, scale] = this.finishes?.[g.id] ?? GROUND[g.surface];
      b.span(material(name), [g.x0, g.y - 0.4, g.z0], [g.x1, g.y, g.z1], { scale, bevel: 0 });
    }
    for (const s of this.def.snow) b.drift(material('snow'), s.center, s.points, s.y, 0.07, 3);
  }

  /** What the town ties up and the other side paints: see data/rituals.js. */
  #rituals() {
    const { batch: b, rituals: r } = this;
    for (const k of r.ribbons) ribbon(b, k);
    for (const k of r.salt) saltLine(b, k);
    for (const k of r.stencils) stencil(b, k);
    for (const k of r.billboards) billboard(b, k);
    for (const k of r.boards) {
      tagBoard(b, k);
      this.bulb(...k.bulb, { zone: k.zone ?? null, intensity: 7, range: 7, wire: 0.25, stealth: 2, color: 0xffb35c, flicker: 0.2 });
    }
    for (const { at: [x, z], size, color, opacity, y } of r.pools) {
      const far = (f) => Math.hypot(f.pos[0] - x, f.pos[2] - z);
      const lamp = this.env.fixtures.filter((f) => far(f) < 6 && f.pos[1] < 6).sort((p, q) => far(p) - far(q))[0];
      this.pool(x, z, size, PALETTE[color], opacity, { y, lamp });
    }
  }

  /** Light lying on wet ground. It dims with its lamp and thins out in the fog. */
  pool(x, z, [w, d], color, opacity, { y = 0.03, lamp = null } = {}) {
    const mesh = this.put(new THREE.Mesh(new THREE.PlaneGeometry(w, d), glowMaterial(color, opacity)), x, y, z);
    mesh.rotation.x = -Math.PI / 2;
    this.pools.push({ mesh, opacity, lamp });
    return mesh;
  }

  /** A small lit surface that follows a fixture's level. */
  glowBox(fixture, pos, size, on, off = 0x15161a) {
    const mat = new THREE.MeshBasicMaterial({ color: on });
    const mesh = this.put(new THREE.Mesh(new THREE.BoxGeometry(...size), mat), ...pos);
    fixture.faces.push({ material: mat, on: new THREE.Color(on), off: new THREE.Color(off) });
    return mesh;
  }

  /** Steel pole with an arm over the road. dir is [x, z]. */
  lampPost(x, z, dir, { h = 6, arm = 1.6, color = 0xff9f45, intensity = 62, range = 19, flicker = 0, y = 0, sky = 'streetlight', circuit = null, restrike = 40 } = {}) {
    const b = this.batch;
    const pole = material('metal');
    const [dx, dz] = dir;
    b.cylinder(pole, [x, y + h / 2, z], 0.055, 0.1, h, 12);
    b.cylinder(material('concrete'), [x, y + 0.12, z], 0.17, 0.2, 0.24, 12);
    b.box(pole, [x + (dx * arm) / 2, y + h - 0.05, z + (dz * arm) / 2], dx ? [arm + 0.1, 0.07, 0.07] : [0.07, 0.07, arm + 0.1]);
    b.box(pole, [x + dx * arm, y + h - 0.05, z + dz * arm], dx ? [0.7, 0.14, 0.3] : [0.3, 0.14, 0.7]);
    b.box(material('snow'), [x + dx * arm, y + h + 0.05, z + dz * arm], dx ? [0.62, 0.07, 0.26] : [0.26, 0.07, 0.62]);
    const f = this.env.add({ pos: [x + dx * arm, y + h - 0.45, z + dz * arm], color, intensity, range, decay: 1.35, stealth: 6.5, breakable: true, flicker, sky, circuit, restrike, glow: 1.5, overhead: true });
    this.glowBox(f, [x + dx * arm, y + h - 0.14, z + dz * arm], dx ? [0.54, 0.05, 0.22] : [0.22, 0.05, 0.54], 0xffb35c, 0x2a1d10);
    this.env.cone(f, { radius: 2.8, height: h - 0.5, opacity: 0.15 });
    this.pool(x + dx * arm * 1.3, z + dz * arm * 1.3, [6, 6], PALETTE.amber, 0.13, { lamp: f });
    return f;
  }

  /** Fluorescent tube in a tin housing. axis: 'x' | 'z'. */
  tubeLight(x, y, z, axis, { len = 1.3, color = 0xd8e8dc, intensity = 22, range = 11, chain = 0, ...opts } = {}) {
    const size = (w, h, d) => (axis === 'x' ? [w, h, d] : [d, h, w]);
    this.batch.box(material('painted_steel', { color: 0x9a9c94 }), [x, y + 0.06, z], size(len + 0.1, 0.07, 0.24));
    if (chain) for (const s of [-1, 1]) this.batch.box(plain(0x2a2a2c), axis === 'x' ? [x + s * len * 0.4, y + 0.1 + chain / 2, z] : [x, y + 0.1 + chain / 2, z + s * len * 0.4], [0.012, chain, 0.012]);
    const f = this.env.add({ pos: [x, y - 0.14, z], color, intensity, range, decay: 1.3, stealth: 5.5, breakable: true, glow: 1, overhead: true, ...opts });
    this.glowBox(f, [x, y + 0.005, z], size(len, 0.045, 0.1), 0xf2fbf4, 0x3a3d3c);
    return f;
  }

  /** Bare bulb on a wire. */
  bulb(x, y, z, { color = 0xffc878, intensity = 12, range = 10, wire = 0.5, ...opts } = {}) {
    if (wire) this.batch.box(plain(0x111114), [x, y + wire / 2 + 0.05, z], [0.014, wire, 0.014]);
    const f = this.env.add({ pos: [x, y, z], color, intensity, range, breakable: true, glow: 0.7, stealth: 4, overhead: true, ...opts });
    const mat = new THREE.MeshBasicMaterial({ color: 0xffe9bd });
    this.put(new THREE.Mesh(new THREE.SphereGeometry(0.05, 12, 10), mat), x, y, z);
    f.faces.push({ material: mat, on: new THREE.Color(0xffe9bd), off: new THREE.Color(0x2a2622) });
    return f;
  }

  /** Oil drum with a fire in it. */
  burnBarrel(x, z, { intensity = 32, volume = 1 } = {}) {
    const y = this.world.ground.find((g) => x >= g.x0 && x <= g.x1 && z >= g.z0 && z <= g.z1)?.y ?? 0;
    const b = this.batch;
    b.cylinder(material('rust', { side: THREE.DoubleSide }), [x, y + 0.475, z], 0.32, 0.31, 0.95, 20, { open: true });
    for (const h of [0.03, 0.32, 0.63, 0.94]) b.cylinder(plain(0x4a2e20, { roughness: 0.9 }), [x, y + h, z], 0.335, 0.335, 0.035, 20, { open: true });
    const embers = this.put(new THREE.Mesh(new THREE.CircleGeometry(0.31, 20), new THREE.MeshBasicMaterial({ color: 0xff7a22 })), x, y + 0.78, z);
    embers.rotation.x = -Math.PI / 2;
    const flameMat = new THREE.MeshBasicMaterial({ map: spriteTexture('fire_0'), transparent: true, depthWrite: false, side: THREE.DoubleSide, fog: false, blending: THREE.AdditiveBlending });
    for (const r of [0, 1.05, 2.1]) {
      const flame = this.put(new THREE.Mesh(new THREE.PlaneGeometry(0.72, 1.05), flameMat), x, y + 1.24, z);
      flame.rotation.y = r + 0.4;
    }
    const fixture = this.env.add({ pos: [x + 0.05, y + 1.5, z], color: 0xff7b2a, intensity, range: 15, decay: 1.35, stealth: 7, glow: 3.2 });
    const at = [x, y + 1.1, z];
    const sound = this.audio.loopAt('fire_loop', at, { volume: volume * 1.4, ref: 1.6, rolloff: 1.5 });
    this.audio.loopAt('fire_rumble', at, { volume: volume * 0.8, ref: 1.2, rolloff: 1.7 });
    this.fires.push({ x, z, fixture, flameMat, embers, sound, volume });
  }

  /** Four-inch iron, strapped to the wall well enough to hold a man. */
  #standpipe({ path, n }) {
    const b = this.batch;
    const iron = material('rust', { color: 0xa9a49a });
    const worn = material('metal');
    const joint = (p, r = 0.098) => b.add(new THREE.SphereGeometry(r, 14, 10).translate(...p), iron);
    for (let i = 1; i < path.length; i++) {
      const [p, q] = [path[i - 1], path[i]];
      const d = q.map((v, k) => v - p[k]);
      const len = Math.hypot(...d);
      const rot = [Math.atan2(d[2], d[1]), 0, -Math.atan2(d[0], d[1])];
      const mid = p.map((v, k) => v + d[k] / 2);
      b.cylinder(iron, mid, 0.075, 0.075, len, 14, { rot });
      if (i > 1) joint(p);
      for (let s = 0.45; s < len; s += 1.15) {
        const at = p.map((v, k) => v + (d[k] * s) / len);
        b.cylinder(iron, at, 0.094, 0.094, 0.11, 14, { rot });
        // Strap back to the wall, two bolts.
        b.box(worn, [at[0] - n[0] * 0.07, at[1], at[2] - n[1] * 0.07], n[0] ? [0.13, 0.06, 0.3] : [0.3, 0.06, 0.13]);
        for (const k of [-0.115, 0.115]) b.box(worn, [at[0] + n[0] * 0.002 + Math.abs(n[1]) * k, at[1], at[2] + n[1] * 0.002 + Math.abs(n[0]) * k], [0.035, 0.035, 0.035]);
      }
    }
    // A shoe at the foot, a gooseneck back over the wall at the head.
    const foot = path[0];
    joint([foot[0], foot[1] + 0.12, foot[2]], 0.11);
    b.box(iron, [foot[0] + n[0] * 0.13, foot[1] + 0.09, foot[2] + n[1] * 0.13], n[0] ? [0.26, 0.14, 0.15] : [0.15, 0.14, 0.26]);
    const head = path.at(-1);
    joint(head);
    b.cylinder(iron, [head[0] - n[0] * 0.24, head[1], head[2] - n[1] * 0.24], 0.075, 0.075, 0.48, 14, { rot: n[0] ? [0, 0, Math.PI / 2] : [Math.PI / 2, 0, 0] });
  }

  /** Howard's sedan, and the trunk that takes tapes seriously. */
  #howardsCar({ x, y, z, yaw }) {
    sedan(this.batch, { x, y, z, yaw, color: 0x20242e, snow: false });
    this.batch.at([x, y, z], yaw, (b) => {
      b.box(plain(0x070709), [-1.79, 0.952, 0], [0.7, 0.012, 1.3]);
      const olive = material('painted_steel', { color: 0x4a5240 });
      b.box(olive, [-1.8, 0.965, 0.1], [0.4, 0.05, 0.62]);
      for (const dz of [-0.09, 0.1, 0.29]) b.box(plain(0xb08a3a, { metalness: 0.7, roughness: 0.3 }), [-1.94, 0.992, dz], [0.05, 0.01, 0.1]);
      b.box(material('cloth', { color: 0x5a1c1c }), [-1.7, 0.963, -0.42], [0.42, 0.03, 0.34]);
    });
    const body = this.put(new THREE.Group(), x, y, z);
    body.rotation.y = yaw;
    this.carLid = this.put(assembly((b) => {
      const paint = material('car_paint', { color: 0x20242e });
      b.box(paint, [-0.39, 0.03, 0], [0.8, 0.045, 1.6]);
      b.box(plain(0x101014), [-0.39, 0.004, 0], [0.74, 0.012, 1.5]);
      b.box(material('metal'), [-0.795, 0.02, 0], [0.02, 0.05, 0.3]);
    }), -1.4, 0.965, 0, body);
    this.carOpen = 0;
    this.carTimer = 0;
    // Parking lights. He never remembers.
    const back = -Math.cos(yaw);
    const red = this.env.add({ pos: [x + back * 2.7, 0.7, z], color: PALETTE.crimson, intensity: 7, range: 6, stealth: 1 });
    for (const s of [-1, 1]) this.glowBox(red, [x + back * 2.262, 0.68, z + s * 0.62], [0.05, 0.13, 0.33], 0xff3528, 0x3a0a08);
    this.pool(x + back * 3.6, z, [4.4, 3.6], PALETTE.crimson, 0.24, { lamp: red });
    const tail = x - Math.cos(yaw) * 1.85;
    this.items.push({
      id: 'howard_trunk', kind: 'use', ...box(tail, 0.92, z + Math.sin(yaw) * 1.85, 1.05, 0.7, 1.6), through: ['howard_car'], reach: 2.4,
      enabled: this.walking, use: () => this.game.openTrunk(),
    });
  }

  openCar(seconds = 5) {
    const { x, z } = this.def.car;
    if (this.carTimer <= 0) this.audio.playAt('trunk_open', [x, 1, z], { volume: 0.7 });
    this.carTimer = seconds;
  }

  #tape(c) {
    const g = this.put(assembly((b) => {
      b.box(plain(0x24252a, { roughness: 0.5 }), [0, 0.035, 0], [0.24, 0.07, 0.16]);
      b.box(plain(0x0c0d10), [0, 0.0705, 0.055], [0.2, 0.012, 0.03]);
      b.box(art('cassette'), [-0.02, 0.078, -0.01], [0.17, 0.016, 0.108], { fit: true });
    }), c.x, c.y, c.z);
    g.rotation.y = 0.7;
    const reels = [-0.062, 0.022].map((dx) => this.put(new THREE.Mesh(new THREE.BoxGeometry(0.03, 0.008, 0.008), plain(0xe8e4d8)), dx, 0.089, 0.015, g));
    const led = new THREE.MeshBasicMaterial({ color: 0xc22018 });
    this.put(new THREE.Mesh(new THREE.BoxGeometry(0.012, 0.012, 0.012), led), 0.095, 0.078, 0.055, g);
    const tape = { id: c.id, group: g, reels, led, taken: false };
    tape.sound = this.audio.loopAt('tape_whir', [c.x, c.y + 0.1, c.z], { volume: 0.32, ref: 0.5, maxDistance: TAPE_HUM_RADIUS, occlude: false });
    this.tapes.push(tape);
    this.items.push({
      id: c.id, kind: 'use', ...box(c.x, c.y + 0.08, c.z, 0.38, 0.28, 0.34), through: c.through ?? [],
      enabled: () => !tape.taken && (c.hidden ? this.player.hiding : this.walking()),
      use: () => {
        tape.taken = true;
        g.visible = false;
        tape.sound.stop();
        this.game.addTape(c.id);
      },
    });
  }

  #pickup(p) {
    const model = this.put(assembly((b) => {
      if (p.kind === 'ammo') {
        b.box(material('paper', { color: 0xb0502c }), [0, 0.045, 0], [0.13, 0.09, 0.09], { fit: true });
        b.box(plain(0xd8c8a0), [0, 0.05, 0.0455], [0.1, 0.04, 0.002]);
        for (let i = 0; i < 3; i++) b.cylinder(plain(0xb08a3a, { metalness: 0.7, roughness: 0.3 }), [0.1 + i * 0.018, 0.012, 0.03 - i * 0.03], 0.0055, 0.0055, 0.034, 8, { rot: [Math.PI / 2, i, 0] });
      } else {
        b.cylinder(plain(0xe2dccb, { roughness: 0.8 }), [0, 0.06, 0], 0.042, 0.032, 0.12, 18);
        b.cylinder(plain(0x4a2c1c), [0, 0.066, 0], 0.0425, 0.038, 0.05, 18);
        b.cylinder(plain(0x2a2624), [0, 0.125, 0], 0.043, 0.044, 0.014, 18);
      }
    }), p.x, p.y, p.z);
    model.rotation.y = p.x * 3;
    const pickup = { ...p, model, taken: false };
    this.pickups.push(pickup);
    this.items.push({
      id: p.id, kind: 'use', ...box(p.x, p.y + 0.08, p.z, 0.34, 0.26, 0.3),
      enabled: () => !pickup.taken && this.walking(),
      use: () => {
        if (!this.game.collect(p.kind)) return;
        pickup.taken = true;
        model.visible = false;
      },
    });
  }

  #cipher(c) {
    const mat = new THREE.MeshBasicMaterial({ map: cipherTexture(c.kind), transparent: true, opacity: 0, depthWrite: false, fog: false, toneMapped: false, polygonOffset: true, polygonOffsetFactor: -4 });
    const mesh = this.put(new THREE.Mesh(new THREE.PlaneGeometry(c.size, c.size), mat), ...c.pos.map((v, i) => v + c.n[i] * 0.012));
    mesh.lookAt(...mesh.position.toArray().map((v, i) => v + c.n[i]));
    mesh.rotateZ(c.turn ?? 0);
    mesh.visible = false;
    this.ciphers.push({ ...c, mesh, seen: 0 });
  }

  #guard(config) {
    const voice = { lookout: ['LOOKOUT', 118], transit: ['TRANSIT LOOKOUT', 104], yardguard: ['YARD GUARD', 96] }[config.rig];
    const brain = new GuardBrain(this.world, this.def.nav, config, {
      bark: (kind) => this.#bark(brain, voice, kind),
      caught: () => this.game.knockOut('caught'),
      slam: (p, push) => {
        const at = [p.x + push.x * 0.4, p.y + 1, p.z + push.z * 0.4];
        const wall = this.world.raycast([p.x, p.y + 0.8, p.z], [push.x, 0, push.z], 1.2)?.collider;
        const metal = wall?.surface?.startsWith('metal');
        this.audio.playAt(metal ? 'dumpster_clang' : 'body_hit', at, { volume: 1, ref: 3, reverb: 0.4 });
        this.puff(at, { color: 0x9a948a, size: 0.8, life: 0.5 });
        this.game.emitNoise(NOISE.slam, at);
      },
      alert: () => this.audio.play('alert_sting', { volume: 0.4, reverb: 0.4 }),
      step: (surface, p) => this.audio.playAt(`step_${stepSound(surface, this.env.weather)}_${Math.floor(Math.random() * 4)}`, [p.x, p.y + 0.1, p.z], { volume: 0.5, ref: 1.6, rolloff: 1.5 }),
      shoot: ({ hit, damage }) => {
        const { x, y, z } = brain.pos;
        const muzzle = [x + Math.sin(brain.yaw) * 0.7, y + 1.42, z + Math.cos(brain.yaw) * 0.7];
        // From across the yard in a blizzard, a shot is a cough.
        const far = Math.min(1, Math.hypot(x - this.player.pos.x, z - this.player.pos.z) / 18);
        this.audio.playAt('shot_guard', muzzle, { volume: 1 - (1 - this.env.shotCarries) * far, ref: 5, reverb: 0.6 });
        this.env.flash(muzzle, 0xffc070, 45);
        if (hit) this.game.hurt(damage);
        else this.audio.play('bullet_by', { volume: 0.3, rate: 0.9 + Math.random() * 0.3 });
      },
    });
    const body = new GuardBody(this.scene, brain, { fires: this.fires });
    this.guards.push({ brain, body });
  }

  #bark(brain, [name, pitch], kind) {
    const lines = BARKS[brain.config.rig][kind];
    const text = lines[Math.floor(Math.random() * lines.length)];
    const { x, y, z } = brain.pos;
    if (Math.hypot(x - this.player.pos.x, z - this.player.pos.z) > 20) return;
    this.speakAt([x, y + 1.6, z], name, text, '#c9a08f', pitch);
  }

  /** A bark: a subtitle and a few muffled syllables from a point in the world. */
  speakAt(pos, name, text, color, pitch) {
    this.hud.speak(name, text, color, 1.4 + text.length * 0.05);
    this.bark = { pos, pitch, left: Math.min(5, Math.ceil(text.length / 5)), wait: 0 };
  }

  // ------------------------------------------------------------- talking ----

  /** A conversation from TALKS, wired to what the game remembers. */
  talkWith(name) {
    const { game } = this;
    return new Talk(TALKS[name], { kept: (flag) => game.kept(flag), on: { keep: (flag) => game.keep(flag), clue: (id) => game.clue(id), give: (what) => game.give(what) } });
  }

  /**
   * Howard speaks to somebody. `face` is where their head is. `contact` is their Contact, for hands that move and
   * asides once the talk is over. Without one it is a voice behind a door, and `asides` are what it says afterward.
   */
  converse(name, talk, face, { contact = null, asides = [] } = {}) {
    const { who } = TALKS[name];
    const { name: label, color, pitch } = VOICES[who];
    if (talk.done) {
      if (contact) contact.talk();
      else if (asides.length) this.speakAt(face, label, asides[(talk.aside = (talk.aside ?? -1) + 1) % asides.length], color, pitch);
      return;
    }
    this.game.talkTo(talk, {
      face,
      onLine: (speaker) => { if (contact) contact.speaker = speaker === who ? who : null; },
      onEnd: ({ left, parting }) => { if (left && parting) this.speakAt(face, label, parting, color, pitch); },
    });
  }

  /** Once, when he first comes near: they say something, so that he knows they would talk. */
  hail(name, talk, face) {
    const { hail, who } = TALKS[name];
    if (talk.hailed || !hail || talk.phase !== 'idle') return;
    const { x, z } = this.player.pos;
    if (Math.hypot(face[0] - x, face[2] - z) > HAIL) return;
    talk.hailed = true;
    const { name: label, color, pitch } = VOICES[who];
    this.speakAt(face, label, hail, color, pitch);
  }

  // -------------------------------------------------------------- events ----

  say(key) {
    if (HOWARD[key]) this.hud.think(HOWARD[key]);
  }

  /** Default handling of a puzzle event: Howard has a line for most of them. */
  handle(events) {
    for (const e of events) {
      this.say(e);
      this.onEvent(e);
    }
    this.game.refreshNotepad();
  }

  onEvent() {}

  /** Bullets reaching `reach` meters. Return true if something special stopped one. */
  onShot() {
    return false;
  }

  /** The arc flash went off. `dark` lists the fixtures it killed. */
  onPulse() {}

  onRespawn() {}

  /** Things Howard is allowed to shoot: { bounds, headBounds, hit(damage, from) }. */
  targets() {
    return this.guards.filter((g) => g.brain.state !== 'down').map(({ brain }) => ({
      bounds: brain.bounds, headBounds: brain.headBounds, hit: (damage, from) => brain.takeHit(damage, from), stagger: () => brain.dazzle(STAGGER.guard, { quiet: true }),
      shove: (dir, speed, seconds) => brain.shove(dir, speed, seconds),
      disarm: (dir, speed, seconds) => brain.disarm(dir, speed, seconds),
    }));
  }

  /** Is the muzzle on someone who has done nothing wrong? */
  aimingAtCivilian(eye, dir) {
    return this.world.raycast(eye, dir, 40)?.collider.kind === 'npc';
  }

  hearNoise(noise) {
    let loudest = 0;
    for (const g of this.guards) loudest = Math.max(loudest, g.brain.hearNoise(noise));
    return loudest;
  }

  hearGunshot(pos) {
    for (const t of this.talkers) if (t.distance(pos) < 45 * this.env.shotCarries) t.hearGunshot();
    this.seasons.startle();
  }

  /** How lit Howard is, 0..1. */
  lightOn(pos) {
    const indoors = this.env.isIndoors(pos.x, pos.y + 1, pos.z);
    const day = indoors ? 0.1 : [0.6, 0.12, 1][['dusk', 'night', 'morning'].indexOf(this.game.daynight.phase)];
    const { dawn, reach } = this.env.weather;
    return Math.min(1, Math.max(day, indoors ? 0 : dawn, lightAt(this.env.fixtures, pos.x, pos.y, pos.z, reach)) + (this.game.lamp.on ? 0.3 : 0));
  }

  // --------------------------------------------------------------- frame ----

  /** The nine o'clock whistle. On time in one level out of three. */
  #whistle(dt) {
    this.whistle -= dt;
    if (this.whistle <= 0) {
      this.whistle = WHISTLE_EVERY;
      this.audio.play('curfew_whistle', { volume: 0.3, reverb: 1 });
      if (!this.whistled) this.whistled = dt;
    }
    if (this.whistled > 0 && this.whistled < WHISTLE_REMARK) {
      this.whistled += dt;
      if (this.whistled >= WHISTLE_REMARK) this.say(`whistle_${this.def.id}`);
    }
  }

  /** Rules and AI. Only while the player is in control. */
  simulate(dt, light) {
    this.#whistle(dt);
    const p = this.player;
    const overhead = p.pos.y > 2.5 && !this.env.isIndoors(p.pos.x, p.pos.y + 1, p.pos.z) ? 0.35 : 1; // people rarely look up
    const head = [p.pos.x, p.pos.y + p.eye, p.pos.z];
    for (const { brain, body } of this.guards) {
      const dx = p.pos.x - brain.pos.x;
      const dz = p.pos.z - brain.pos.z;
      const off = Math.atan2(dx, dz) - brain.yaw;
      const inBeam = body.torchOn && Math.hypot(dx, dz) < 12 && Math.abs(Math.atan2(Math.sin(off), Math.cos(off))) < 0.4;
      const lit = inBeam ? Math.max(light, 0.8) : light;
      brain.update(dt, {
        pos: p.pos, head, hiding: p.hiding, speed: p.speed, crouched: p.crouched, light: lit,
        visibility: overhead * playerVisibility({ crouched: p.crouched, light: lit, hiding: p.hiding }),
      });
    }
  }

  /** The sound of it, crossfaded when it turns, and mostly on the far side of a wall when he is indoors. */
  #weather() {
    if (!this.audio.ready) return;
    const { weather } = this.env;
    if (this.weatherLoop !== weather.loop) {
      this.weatherSound?.stop(1.5);
      this.weatherLoop = weather.loop;
      this.weatherSound = this.audio.play(weather.loop, { volume: 0.01, loop: true });
    }
    this.weatherSound.setVolume(weather.volume * (1 - 0.8 * this.env.indoors));
  }

  /** How well his shoes hold: worse on hard ground in a freeze, fine indoors and in snow. */
  grip() {
    const { surface } = this.player;
    return this.env.indoors > 0.5 || surface === 'fresh_snow' || this.player.mode !== 'walk' ? 1 : this.env.weather.grip;
  }

  /** Everything that moves whether or not Howard does. */
  update(dt) {
    this.time += dt;
    const { camera, sky } = this.game;
    this.env.update(dt, sky, camera);
    this.seasons.update(dt);
    this.foliage.update(dt);
    this.mist.update(dt);
    this.#weather();
    this.#animate(dt, camera);

    const eye = camera.position.toArray();
    // While a scene has the screen, the street keeps moving and keeps its mouth shut.
    const staged = this.game.mode === 'prologue' || this.game.mode === 'talk';
    for (const t of this.talkers) t.update(dt, { ear: eye, audio: this.audio, hud: staged ? QUIET : this.hud, near: this.game.mode === 'play' });
    for (const g of this.guards) g.body.update(dt, sky.cone, [this.player.pos.x, this.player.pos.y + this.player.eye, this.player.pos.z]);
    // The two flashlights nearest the camera get real light.
    const near = [...this.guards].sort((a, b) => Math.hypot(a.brain.pos.x - eye[0], a.brain.pos.z - eye[2]) - Math.hypot(b.brain.pos.x - eye[0], b.brain.pos.z - eye[2]));
    for (const i of [0, 1]) {
      if (near[i]) near[i].body.light(this.env.spots[i + 1], sky.cone);
      else this.env.spots[i + 1].intensity = 0;
    }
    if (this.bark?.left > 0) {
      this.bark.wait -= dt;
      if (this.bark.wait <= 0) {
        this.bark.wait = 0.15;
        this.bark.left -= 1;
        this.audio.syllable(this.bark.pos, this.bark.pitch);
      }
    }
  }

  #animate(dt, camera) {
    this.#settle(dt);
    this.#drip(dt);
    const t = this.time;
    for (const f of this.fires) {
      const k = 0.95 + Math.sin(t * 11.3 + f.x) * 0.09 + Math.sin(t * 23.7) * 0.07 + Math.sin(t * 5.1 + f.x) * 0.08;
      f.fixture.power = k;
      f.flameMat.map = spriteTexture(`fire_${Math.floor(t * 13 + Math.abs(f.x)) % FIRE_FRAMES}`);
      f.embers.material.color.setRGB(1, 0.42 * k, 0.1);
      f.sound.setVolume(f.volume * (1.4 + 0.7 * (k - 0.95)));
    }
    for (const p of this.tapes) {
      if (p.taken) continue;
      for (const r of p.reels) r.rotation.y += dt * 5;
      p.led.color.setHex(t % 1.4 < 0.7 ? 0xd2281c : 0x4a100c);
    }
    this.carTimer = Math.max(0, this.carTimer - dt);
    this.carOpen = ease(this.carOpen, this.carTimer > 0 ? 1 : 0, dt, 5);
    this.carLid.rotation.z = -1.15 * this.carOpen;
    this.#climbing();
    this.tracers = this.tracers.filter((t) => {
      t.life -= dt;
      t.mesh.material.opacity = Math.max(0, t.life / 0.16);
      if (t.life <= 0) {
        this.scene.remove(t.mesh);
        t.mesh.geometry.dispose();
        t.mesh.material.dispose();
      }
      return t.life > 0;
    });
    const { lamp } = this.game;
    const eye = camera.position.toArray();
    for (const { mesh, opacity, lamp: source } of this.pools) {
      const d = Math.hypot(mesh.position.x - eye[0], mesh.position.y - eye[1], mesh.position.z - eye[2]);
      mesh.scale.setScalar(source && !source.zone ? this.env.weather.reach : 1);
      const k = opacity * (source?.level ?? 1) * Math.exp(-((d * this.scene.fog.density) ** 2));
      mesh.material.opacity = k;
      mesh.visible = k > 0.004;
    }
    const dir = this.player.forward();
    for (const c of this.ciphers) {
      const k = this.game.mode === 'play' ? lamp.reveals(eye, dir, c.pos, c.n) : 0;
      c.seen = ease(c.seen, k, dt, 7);
      c.mesh.visible = c.seen > 0.01;
      c.mesh.material.opacity = c.seen * (0.85 + 0.15 * Math.sin(t * 17));
    }
    for (let i = this.puffs.length - 1; i >= 0; i--) {
      const p = this.puffs[i];
      p.age += dt / p.life;
      if (p.age >= 1) {
        this.scene.remove(p.mesh);
        p.mesh.geometry.dispose();
        p.mesh.material.dispose();
        this.puffs.splice(i, 1);
        continue;
      }
      p.mesh.quaternion.copy(camera.quaternion);
      p.mesh.scale.setScalar(p.size * (0.4 + p.age));
      p.mesh.position.y += dt * p.rise;
      p.mesh.material.opacity = p.opacity * (1 - p.age);
    }
  }

  /** Two gloves on the pipe, one moving while the other holds. */
  #climbing() {
    const { player } = this;
    const climb = player.mode === 'pipe' ? player.climb : null;
    this.hands.forEach((hand, i) => {
      hand.visible = Boolean(climb);
      if (!climb) return;
      const k = (climb.s / CLIMB.reach + i) / 2;
      const f = Math.max(0, (k - Math.floor(k) - 0.5) * 2);
      const s = (Math.floor(k) + f * f * (3 - 2 * f)) * 2 * CLIMB.reach - i * CLIMB.reach + 1.62;
      const { n } = climb.pipe;
      hand.position.set(...pipePoint(climb.pipe, Math.min(climb.length - 0.05, s)));
      hand.rotation.y = Math.atan2(n[0], n[1]);
    });
  }

  /** A streak of light from the muzzle to wherever it went. */
  tracer(from, to, color = 0xffc65c) {
    const d = to.map((v, i) => v - from[i]);
    const mesh = this.put(new THREE.Mesh(new THREE.BoxGeometry(0.016, 0.016, Math.hypot(...d)), new THREE.MeshBasicMaterial({ color, transparent: true, depthWrite: false, fog: false, blending: THREE.AdditiveBlending })), ...from.map((v, i) => v + d[i] / 2));
    mesh.lookAt(...to);
    this.tracers.push({ mesh, life: 0.16 });
  }

  /** Short-lived sprite: bullet dust, sparks off a dead bulb, breath of smoke. */
  puff(pos, { name = 'smoke', color = 0xb8b4aa, size = 0.5, life = 0.6, rise = 0.3, opacity = 0.6 } = {}) {
    if (this.puffs.length > 40) return;
    const mesh = this.put(new THREE.Mesh(new THREE.PlaneGeometry(1, 1), glowMaterial(color, opacity, name)), ...pos);
    this.puffs.push({ mesh, age: 0, size, life, rise, opacity });
  }

  /** Extra pocket contents and the slip in the notepad. */
  notes() {
    return { carrying: [], slip: null };
  }

  dispose() {
    this.scene.traverse((o) => {
      o.geometry?.dispose();
      for (const m of [o.material].flat()) if (m && !m.userData.shared) m.dispose();
    });
  }
}

export { boxMesh, rayBox, VOICES };
