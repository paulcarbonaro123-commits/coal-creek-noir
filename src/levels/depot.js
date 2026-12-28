// Level 2: Coal Creek Bus Depot & Railyard.
import * as THREE from 'three';
import { CONDUIT, DEPOT, FLEET_ROUTE } from '../../data/depot.js';
import { BUS_ARGUMENT, JESS_ASIDES, JESS_BRIEFING, PLATFORM_GUNSHOT } from '../../data/dialogue.js';
import { NOTES } from '../../data/notepad.js';
import { PALETTE } from '../../data/rituals.js';
import { rng } from '../engine/random.js';
import { art, Display, glowText, signMaterial } from '../engine/signage.js';
import { material, plain } from '../engine/textures.js';
import { bars, Facade, handrail, powerLine } from '../world/architecture.js';
import { DepotPuzzle } from '../world/depotPuzzle.js';
import { assembly } from '../world/geometry.js';
import { NOISE } from '../world/noise.js';
import { Contact, Conversation } from '../world/people.js';
import { boxcar, coach, sedan, track, van } from '../world/vehicles.js';
import { box, ease, Level } from './level.js';
import { desk, floodMast, luggage, pew, tireStack, trashBag, treeline, wallPhone } from './props.js';

const F = DEPOT.floor;
const KEYS = ['1', '2', '3', '4', '5', '6', '7', '8', '9', 'C', '0', '#'];
const PAD = { w: 0.36, h: 0.52, x: 3.975 };
const keyAt = (i) => ({ y: DEPOT.keypad.y + 0.085 - Math.floor(i / 3) * 0.1, z: DEPOT.keypad.z + ((i % 3) - 1) * 0.105 });

export class Depot extends Level {
  opening = 'depot_start';
  finishes = { shed_floor: ['concrete_oily', 3] };

  constructor(game, def, gear) {
    super(game, def, gear);
    this.puzzle = new DepotPuzzle({ lamp: gear.lamp });
    this.random = rng(4417);
    this.horn = 24;
    this.squeak = 0;
    this.pull = 0;
    this.keyLit = 0;
    this.smoke = 0;
  }

  get lead() {
    return this.puzzle.lead;
  }

  construct() {
    this.#terminal();
    this.#hall();
    this.#office();
    this.#gateAndKeypad();
    this.#platform();
    this.#forecourt();
    this.#railyard();
    this.#shed();
    this.#cart();
    this.#people();
    this.#interactables();
  }

  // ------------------------------------------------------------ building ----

  #terminal() {
    const b = this.batch;
    const { random } = this;
    const H = DEPOT.height;
    const top = H + 0.3;
    const brick = material('brick_tan');
    const f = new Facade(b, { axis: 'x', plane: 8, out: 1 });
    f.plinth(-14, -1.6, 0.6);
    f.plinth(1.6, 14, 0.6);
    f.cornice(-14, 14, top + 0.5, { mat: brick });
    b.span(brick, [-14, H, -8], [14, top + 0.45, -7.7], { scale: 2.4 });
    b.span(brick, [-14, H, 7.7], [14, top + 0.45, 8], { scale: 2.4 });
    for (const x of [-14, 13.7]) b.span(brick, [x, H, -8], [x + 0.3, top + 0.45, 8], { scale: 2.4 });
    b.span(material('tar'), [-13.7, top, -7.7], [13.7, top + 0.08, 7.7]);
    b.span(material('snow'), [-13.4, top + 0.08, -7.4], [13.4, top + 0.16, 7.4], { scale: 3 });
    f.pilasters([-13.7, -9.6, -5.4, -1.9, 1.9, 5.4, 9.6, 13.7], 0.6, H - 0.4, brick, 0.42);
    const frosted = material('glass_frosted', { emissive: 0xff9a3c, emissiveIntensity: 0.62 });
    for (const x of [-11.65, -7.5, -3.65, 3.65, 7.5, 11.65]) f.window(x, 2.3, 2.3, 2, { cols: 3, rows: 2, glass: frosted, boarded: Math.abs(x) > 11 ? 3 : 0, random, lintel: false });
    f.drainpipe(13.1, F, 4.4);
    // Front canopy and the sign that will not quite die.
    f.box(material('painted_steel', { color: PALETTE.verdigris, emissive: PALETTE.verdigris, emissiveIntensity: 0.16 }), 0, 3.15, 1.1, [8, 0.22, 2.2]);
    f.box(material('snow'), 0, 3.3, 1.1, [7.8, 0.1, 2.05]);
    for (const x of [-3.6, 3.6]) f.box(material('rust'), x, 3.9, 1, [0.04, 0.04, 2.3], { tilt: 0.65 });
    this.sign = this.env.add({ pos: [0, 4.4, 9.3], color: 0xa9e8d2, intensity: 26, range: 14, stealth: 5, flicker: 0.6, breakable: true, glow: 0 });
    const mat = signMaterial(['COAL CREEK BUS DEPOT'], 'blue', 9, { glow: true }).clone();
    this.sign.faces.push({ material: mat, on: new THREE.Color(1.25, 1.3, 1.35), off: new THREE.Color(0.16, 0.17, 0.2) });
    this.put(new THREE.Mesh(new THREE.PlaneGeometry(8.6, 0.95), mat), 0, 4.32, 8.42);
    f.box(plain(0x16181c), 0, 4.32, 0.2, [8.9, 1.2, 0.38]);
    this.audio.loopAt('fluoro_hum', [0, 4.3, 8.8], { volume: 0.34, ref: 1.8, rolloff: 1.6 });

    // Doors: one leaf shoved open and left that way.
    const metal = material('metal');
    const leaf = (k) => {
      for (const x of [0.04, 1.32]) k.box(metal, [x, 1.2, 0], [0.09, 2.4, 0.06]);
      for (const y of [0.1, 1.05, 2.36]) k.box(metal, [0.68, y, 0], [1.3, 0.12, 0.06]);
      k.box(material('glass_dark'), [0.68, 1.7, 0], [1.22, 1.2, 0.02], { fit: true });
      k.box(material('painted_steel', { color: 0x41525a }), [0.68, 0.56, 0], [1.22, 0.9, 0.03]);
    };
    b.at([1.5, F, 7.85], Math.PI, leaf);
    b.at([-1.46, F, 7.7], Math.PI * 0.44, leaf);

    const n = new Facade(b, { axis: 'x', plane: -8, out: -1 });
    n.plinth(-14, -8.6, 0.6);
    n.plinth(-6.4, 14, 0.6);
    for (const x of [-11.4, -4.4, 8, 11.8]) n.window(x, 2.2, 1.7, 1.6, { cols: 2, rows: 2, glass: frosted, boarded: x === -11.4 ? 3 : 0, random, lintel: false, snow: false });
    n.box(art('renewal'), -1.6, 2.35, 0.06, [2.3, 1.42, 0.03], { fit: true });
    for (const s of [-1, 1]) n.box(metal, -7.5 + s * 1.05, 1.4, 0.08, [0.12, 2.55, 0.2]);
    n.box(metal, -7.5, 2.66, 0.08, [2.2, 0.14, 0.2]);
    for (const [axisPlane, out] of [[-14, -1], [14, 1]]) {
      const s = new Facade(b, { axis: 'z', plane: axisPlane, out });
      s.plinth(-8, 8, 0.6);
      s.cornice(-8, 8, top + 0.5, { mat: brick });
      for (const z of [-4.6, 0, 4.6]) s.window(z, 2.3, 1.9, 1.8, { cols: 3, glass: frosted, boarded: z === 0 ? 3 : 0, random });
      s.drainpipe(7.4, 0, 4.4);
      s.acUnit(-2.4, 3.6);
      s.vent(2.4, 3.5);
    }
  }

  #hall() {
    const b = this.batch;
    const { random } = this;
    for (const c of this.def.colliders) {
      if (c.kind === 'column') {
        const [x, z] = [(c.min[0] + c.max[0]) / 2, (c.min[2] + c.max[2]) / 2];
        b.cylinder(material('tile_wall'), [x, F + 1.1, z], 0.25, 0.25, 2.2, 16, { scale: 1.6 });
        b.cylinder(material('plaster'), [x, 3.4, z], 0.22, 0.22, 2.4, 16);
        for (const [y, r] of [[F + 0.08, 0.31], [2.28, 0.29], [4.5, 0.32]]) b.cylinder(material('concrete'), [x, y, z], r, r, 0.14, 16);
      } else if (c.kind === 'bench') pew(b, c.min, c.max);
      else if (c.kind === 'luggage') luggage(b, c.min, c.max, random);
      else if (c.kind === 'desk') desk(b, c.min, c.max, random);
    }
    // Wainscot trim, so the walls have an edge to them.
    const west = new Facade(b, { axis: 'z', plane: -13.7, out: 1 });
    const south = new Facade(b, { axis: 'x', plane: 7.7, out: -1 });
    const north = new Facade(b, { axis: 'x', plane: -7.7, out: 1 });
    const east = new Facade(b, { axis: 'z', plane: 4, out: -1 });
    const green = material('painted_steel', { color: 0x34564a });
    const frosted = material('glass_frosted', { emissive: 0x9fb4a8, emissiveIntensity: 0.14 });
    for (const [f, runs] of [[west, [[-7.7, 7.7]]], [south, [[-13.7, -1.5], [1.5, 4]]], [north, [[-13.7, -8.5], [-6.5, 4]]], [east, [[-7.7, -5.3], [-3.5, 2.1], [4.5, 7.7]]]]) {
      for (const [a0, a1] of runs) {
        f.band(a0, a1, F + 0.1, 0.2, 0.05, green);
        f.band(a0, a1, 1.45, 0.08, 0.04, green);
        f.band(a0, a1, 4.45, 0.24, 0.1, material('plaster'));
      }
    }
    for (const x of [-11.65, -7.5, -3.65]) south.window(x, 2.3, 2.3, 2, { cols: 3, rows: 2, glass: frosted, lintel: false, snow: false });
    for (const z of [-4.6, 0, 4.6]) if (z !== 4.6) west.window(z + 0.6, 2.7, 1.9, 1.5, { cols: 3, glass: frosted, lintel: false, snow: false });
    north.box(art('bus_map'), -2.6, 2.3, 0.03, [2.4, 1.6, 0.03], { fit: true });
    for (const y of [1.46, 3.14]) north.box(material('wood_dark'), -2.6, y, 0.05, [2.5, 0.08, 0.08]);
    north.box(art('poster'), 0.2, 2.1, 0.02, [0.5, 0.64, 0.01], { fit: true });
    north.box(art('poster'), 0.85, 2.05, 0.02, [0.5, 0.64, 0.01], { fit: true, lean: 0.05 });
    north.box(art('poster'), 1.5, 2.12, 0.02, [0.5, 0.64, 0.01], { fit: true, lean: -0.04 });
    wallPhone(north, 2.7, 1.6);
    // Clock that stopped when the money did.
    const [cx, cy, cz] = east.point(-1.4, 3.5, 0.06);
    b.cylinder(plain(0x1b1b1d), [cx, cy, cz], 0.42, 0.42, 0.1, 28, { rot: [0, 0, Math.PI / 2] });
    b.cylinder(plain(0xd8d2be), [cx - 0.055, cy, cz], 0.37, 0.37, 0.01, 28, { rot: [0, 0, Math.PI / 2] });
    east.box(plain(0x111111), -1.4, 3.6, 0.125, [0.025, 0.22, 0.01], { lean: 0.35 });
    east.box(plain(0x111111), -1.33, 3.44, 0.125, [0.02, 0.28, 0.01], { lean: 1.15 });

    // Newsstand, vending machine.
    const steel = material('painted_steel', { color: 0x3b4d44 });
    b.box(steel, [-13.4, 2.9, 4.7], [0.7, 0.4, 3.6]);
    for (let i = 0; i < 6; i++) b.box(material('metal'), [-13.55, 1.9 + i * 0.14, 4.7], [0.05, 0.1, 3.3], { rot: [0, 0, 0.4] });
    b.box(signMaterial(['NEWS  CANDY  TOKENS'], 'cream', 8), [-13.03, 2.9, 4.7], [0.02, 0.36, 3], { fit: true });
    for (let i = 0; i < 4; i++) b.box(material('paper'), [-12.8, F + 1.07 + i * 0.012, 3.5 + i * 0.01], [0.3, 0.012, 0.42], { fit: true, rot: [0, i * 0.2, 0] });
    b.box(steel, [-13.32, F + 0.95, -3.85], [0.74, 1.9, 1.08], { scale: 1.2 });
    b.box(plain(0x0b0d10, { roughness: 0.15 }), [-12.94, F + 1.15, -3.95], [0.02, 1.2, 0.72]);
    for (let i = 0; i < 5; i++) for (let k = 0; k < 4; k++) if ((i * 3 + k) % 4 === 0) b.box(plain([0xb03a2a, 0xc9a23a, 0x3a6a9a][(i + k) % 3]), [-12.96, F + 0.66 + i * 0.23, -4.2 + k * 0.17], [0.03, 0.12, 0.09]);
    trashBag(b, -12.9, F, -6.9, 0.32);
    trashBag(b, 3.2, F, 7.1, 0.28);
    for (let i = 0; i < 22; i++) b.box(material('paper'), [-12 + random() * 15, F + 0.006, -7 + random() * 14], [0.16, 0.004, 0.21], { fit: true, rot: [0, random() * 3, 0] });

    // On battery until the generator is up; tubes after.
    const zone = 'terminal';
    for (const [x, z] of [[-10.6, 1.4], [-0.6, -5.8]]) this.bulb(x, 4.1, z, { zone, intensity: 13, range: 12, color: 0xffb060, wire: 0.4, stealth: 4.5, flicker: 0.25 });
    this.exitSign(-7.5, 3, -7.66, 1);
    this.exitSign(0, 3, 7.66, -1);
    this.tubes = [];
    for (const [x, z] of [[-9, -0.6], [-3.4, -0.6], [-9, 5.4], [0.8, 3], [0.8, -4]]) this.tubes.push(this.tubeLight(x, 4.35, z, 'x', { zone, intensity: 24, range: 11, power: 0, chain: 0.15, flicker: x === -9 && z > 0 ? 1 : 0.1 }));
  }

  exitSign(x, y, z, out) {
    this.batch.box(plain(0x18181a), [x, y, z], [0.62, 0.28, 0.1]);
    this.batch.box(signMaterial(['EXIT'], 'red', 2.2, { glow: true }), [x, y, z + out * 0.052], [0.54, 0.22, 0.01], { fit: true });
    this.env.add({ pos: [x, y - 0.2, z + out * 0.5], color: 0xff3a28, intensity: 4, range: 6, stealth: 0, zone: 'terminal' });
  }

  #office() {
    const b = this.batch;
    const zone = 'terminal';
    const { random } = this;
    this.bulb(7.6, 3.4, 4.2, { zone, intensity: 12, range: 11, color: 0xffc070, wire: 1.1, stealth: 4 });
    this.tubes.push(this.tubeLight(8.8, 4.35, -4, 'x', { zone, power: 0, chain: 0.15 }), this.tubeLight(9, 4.35, 4.6, 'x', { zone, power: 0, chain: 0.15 }));
    // Lockers with doors, vents and somebody's name on tape.
    const L = this.def.colliders.find((c) => c.id === 'lockers');
    const steel = material('painted_steel', { color: 0x4d6470 });
    for (let i = 0; i < 4; i++) {
      const z = L.min[2] + 0.25 + i * 0.5;
      if (i !== 2) b.box(steel, [L.min[0] - 0.012, F + 1, z], [0.02, 1.84, 0.46], { scale: 1.2 });
      for (let k = 0; k < 4; k++) if (i !== 2) b.box(plain(0x16181a), [L.min[0] - 0.026, F + 1.62 + k * 0.05, z], [0.01, 0.018, 0.26]);
      b.box(material('metal'), [L.min[0] - 0.035, F + 1.02, z + 0.17], [0.03, 0.12, 0.03]);
    }
    b.box(plain(0x0a0a0c), [L.min[0] - 0.004, F + 1, L.min[2] + 1.25], [0.01, 1.8, 0.44]);
    this.lockerDoor = this.put(assembly((k) => {
      k.box(steel, [0, 0, -0.23], [0.02, 1.84, 0.46], { scale: 1.2 });
      for (let i = 0; i < 4; i++) k.box(plain(0x16181a), [-0.014, 0.62 + i * 0.05, -0.23], [0.01, 0.018, 0.26]);
      k.box(material('metal'), [-0.024, 0.02, -0.4], [0.03, 0.12, 0.03]);
      k.box(material('paper'), [-0.014, 0.45, -0.23], [0.004, 0.06, 0.2], { fit: true });
    }), L.min[0] - 0.012, F + 1, L.min[2] + 1.48);
    this.lockerOpen = 0;

    // Bench: the ballast, a vise, and enough wire to be dangerous.
    const { bench } = DEPOT;
    this.ballast = this.put(assembly((k) => {
      k.box(material('painted_steel', { color: 0x3f4a3c }), [0, 0.13, 0], [0.42, 0.26, 0.28], { scale: 0.8 });
      for (let i = 0; i < 7; i++) k.box(material('metal'), [-0.18 + i * 0.06, 0.28, 0], [0.02, 0.08, 0.24]);
      for (const x of [-0.1, 0.1]) {
        k.cylinder(plain(0xd8d2c0, { roughness: 0.3 }), [x, 0.17, -0.17], 0.026, 0.036, 0.08, 14, { rot: [Math.PI / 2, 0, 0] });
        k.cylinder(plain(0xb5762a, { metalness: 0.7, roughness: 0.3 }), [x, 0.17, -0.23], 0.012, 0.012, 0.05, 10, { rot: [Math.PI / 2, 0, 0] });
      }
      k.box(art('breaker'), [0, 0.08, -0.142], [0.12, 0.14, 0.004], { fit: true });
    }), bench.x + 0.2, bench.y, bench.z + 0.16);
    b.box(material('metal'), [bench.x - 0.7, bench.y + 0.1, bench.z], [0.16, 0.2, 0.26]);
    b.cylinder(material('metal'), [bench.x - 0.7, bench.y + 0.13, bench.z - 0.2], 0.014, 0.014, 0.26, 10, { rot: [Math.PI / 2, 0, 0] });
    for (const [x, c] of [[-0.25, 0xa32820], [-0.32, 0x20242a], [0.62, 0xc0a030]]) b.add(new THREE.TorusGeometry(0.075, 0.014, 8, 20).rotateX(Math.PI / 2).translate(bench.x + x, bench.y + 0.015, bench.z - 0.04), plain(c));
    this.spark = this.env.add({ pos: [bench.x + 0.2, bench.y + 0.3, bench.z - 0.1], color: 0x9fb4ff, intensity: 5, range: 4, zone, stealth: 0, flicker: 1, power: 0.6 });

    // Corkboard full of route cards, and an adding machine.
    const back = new Facade(b, { axis: 'x', plane: 7.7, out: -1 });
    back.box(plain(0x8a6238, { roughness: 1 }), 7.9, 1.9, 0.03, [2.4, 1.3, 0.05]);
    for (let i = 0; i < 20; i++) back.box(material('paper'), 6.95 + (i % 7) * 0.31, 1.45 + Math.floor(i / 7) * 0.42 + random() * 0.06, 0.06, [0.24, 0.3, 0.004], { fit: true, lean: (random() - 0.5) * 0.2 });
    for (const x of [-0.9, 0.9]) back.box(material('wood_dark'), 7.9 + x * 1.34, 1.9, 0.05, [0.07, 1.4, 0.07]);
    b.box(plain(0x2c3030, { roughness: 0.5 }), [7.3, F + 0.88, 5.7], [0.26, 0.14, 0.32]);
    b.cylinder(plain(0xd8d2c0), [7.3, F + 0.98, 5.86], 0.035, 0.035, 0.22, 12, { rot: [0, 0, Math.PI / 2] });
    // Chair pushed back in a hurry.
    b.at([8, F, 6.95], 0.5, (k) => {
      k.box(material('vinyl', { color: 0x5a2a24 }), [0, 0.46, 0], [0.46, 0.09, 0.44]);
      k.box(material('vinyl', { color: 0x5a2a24 }), [0, 0.86, 0.2], [0.44, 0.46, 0.07]);
      k.cylinder(material('metal'), [0, 0.24, 0], 0.03, 0.03, 0.4, 10);
      for (let i = 0; i < 5; i++) k.box(material('metal'), [Math.sin(i * 1.257) * 0.14, 0.06, Math.cos(i * 1.257) * 0.14], [0.05, 0.05, 0.28], { rot: [0, i * 1.257, 0] });
    });
  }

  #gateAndKeypad() {
    const { gate: g, release: r } = DEPOT;
    const w = g.z1 - g.z0;
    this.gate = this.put(assembly((k) => {
      bars(k, [-0.03, 0, -w], [0.03, g.h, 0]);
      k.box(material('metal'), [0, g.h / 2, -w + 0.05], [0.1, g.h, 0.1]);
      k.box(material('painted_steel', { color: 0x8a2c24 }), [0, 1.3, -w + 0.12], [0.12, 0.3, 0.2]);
    }), g.x, F, g.z1);
    this.gateSwing = 0;
    const magnet = this.batch;
    magnet.box(material('metal'), [g.x, F + g.h + 0.04, g.z0 + 0.25], [0.2, 0.16, 0.5]);
    this.magnetLamp = new THREE.MeshBasicMaterial({ color: 0x2a0b08 });
    this.put(new THREE.Mesh(new THREE.SphereGeometry(0.03, 12, 8), this.magnetLamp), 3.97, F + g.h + 0.2, g.z0 + 0.1);

    this.pad = new Display(216, 312);
    magnet.box(material('metal'), [PAD.x + 0.02, DEPOT.keypad.y, DEPOT.keypad.z], [0.06, PAD.h + 0.06, PAD.w + 0.06]);
    const face = this.put(new THREE.Mesh(new THREE.PlaneGeometry(PAD.w, PAD.h), this.pad.material), PAD.x - 0.014, DEPOT.keypad.y, DEPOT.keypad.z);
    face.rotation.y = -Math.PI / 2;

    // Push bar on the dispatcher's side.
    magnet.box(plain(0x1c1d20), [r.x - 0.1, r.y, r.z], [0.05, 0.26, 0.2]);
    magnet.cylinder(plain(0x2f8a3e, { roughness: 0.4 }), [r.x - 0.06, r.y, r.z], 0.055, 0.055, 0.05, 18, { rot: [0, 0, Math.PI / 2] });
    magnet.box(signMaterial(['PUSH TO', 'EXIT'], 'white', 1.6), [4.312, r.y + 0.26, r.z], [0.012, 0.14, 0.24], { fit: true });
  }

  #drawPad() {
    const p = this.puzzle;
    const lit = p.power;
    const shown = p.gate === 'open' ? 'OPEN' : p.entry.padEnd(4, '-');
    this.pad.draw(`${lit}${shown}${this.keyLit > 0 ? this.lastKey : ''}${this.padError > 0}`, (g, w) => {
      g.fillStyle = '#23262a';
      g.fillRect(0, 0, w, 312);
      g.fillStyle = lit ? '#081208' : '#0a0b0c';
      g.fillRect(12, 10, w - 24, 56);
      if (lit) glowText(g, this.padError > 0 ? 'ERR' : shown, w / 2, 40, 40, this.padError > 0 ? '#ff5a3c' : '#7dff8a', { align: 'center' });
      g.shadowBlur = 0;
      KEYS.forEach((k, i) => {
        const x = w / 2 + ((i % 3) - 1) * 63;
        const y = 105 + Math.floor(i / 3) * 60;
        const on = this.keyLit > 0 && this.lastKey === k;
        g.fillStyle = on ? '#e8e0c4' : lit ? '#8d8a7c' : '#4c4d4a';
        g.fillRect(x - 26, y - 24, 52, 48);
        g.fillStyle = on ? '#fff7dc' : lit ? '#b5b09c' : '#5c5d59';
        g.fillRect(x - 23, y - 22, 46, 40);
        g.fillStyle = '#1a1a1a';
        g.font = 'bold 30px Arial, sans-serif';
        g.textAlign = 'center';
        g.textBaseline = 'middle';
        g.fillText(k, x, y);
      });
    });
  }

  #platform() {
    const b = this.batch;
    const steel = material('painted_steel', { color: PALETTE.verdigris });
    b.span(steel, [-20, 3.6, -13.4], [20, 3.72, -8.02], { scale: 2 });
    b.span(material('snow'), [-19.8, 3.72, -13.2], [19.8, 3.84, -8.1], { scale: 3 });
    b.span(steel, [-20.05, 3.42, -13.5], [20.05, 3.8, -13.38]);
    for (const c of this.def.colliders.filter((k) => k.kind === 'canopy_post')) {
      const x = (c.min[0] + c.max[0]) / 2;
      b.cylinder(steel, [x, 1.9, -12.6], 0.07, 0.09, 3.5, 12);
      b.cylinder(steel, [x, F + 0.12, -12.6], 0.14, 0.17, 0.24, 12);
      for (const s of [-1, 1]) b.box(steel, [x + s * 0.32, 3.24, -12.6], [0.8, 0.07, 0.06], { rot: [0, 0, s * 0.75] });
      b.box(steel, [x, 3.5, -10.6], [0.1, 0.14, 4.6]);
    }
    b.span(material('hazard'), [-20, F - 0.01, -12.98], [20, F + 0.012, -12.7], { scale: 0.8 });
    b.span(material('concrete'), [-20, -0.1, -13.06], [20, F + 0.004, -12.98]);
    // The Mayor's own circuit: these never went off. They all drink from one box.
    this.canopyLights = [-15, -3, 6, 15].map((x) => this.tubeLight(x, 3.4, -10.6, 'x', { circuit: 'platform', intensity: 24, range: 12, stealth: 5, flicker: x === 6 ? 0.8 : 0 }));
    for (const x of [-15, 6]) this.audio.loopAt('fluoro_hum', [x, 3.3, -10.6], { volume: 0.26, ref: 1.4, rolloff: 1.7 });
    const j = DEPOT.junction;
    b.box(material('metal'), [j.x, j.y, j.z], [0.4, 0.55, 0.2], { scale: 1 });
    b.box(plain(0xc59c2c), [j.x, j.y + 0.1, j.z + 0.105], [0.2, 0.17, 0.01]);
    b.cylinder(material('metal'), [j.x, 2.95, j.z], 0.02, 0.02, 1.2, 8);
    this.env.add({ id: 'platform_box', pos: [j.x, j.y, j.z + 0.35], color: 0xffa040, intensity: 1.5, range: 3, stealth: 0, breakable: true, feeds: 'platform', glow: 0.3 });

    // Departure board.
    const d = DEPOT.board;
    b.box(plain(0x17191d, { roughness: 0.5 }), [d.x, d.y, d.z - 0.06], [d.w + 0.24, d.h + 0.24, 0.22]);
    for (const s of [-1, 1]) b.box(steel, [d.x + s * 1.4, 3.45, d.z - 0.1], [0.06, 0.3, 0.06]);
    this.board = new Display(680, 210);
    const face = this.put(new THREE.Mesh(new THREE.PlaneGeometry(d.w, d.h), this.board.material), d.x, d.y, d.z - 0.175);
    face.rotation.y = Math.PI;
    this.boardLight = this.env.add({ pos: [d.x, d.y - 0.3, d.z - 1.2], color: 0xffa23a, intensity: 9, range: 7, stealth: 3, power: 0.1 });
    this.audio.loopAt('mains_hum', [d.x, d.y, d.z - 0.2], { volume: 0.2, ref: 0.9, rolloff: 1.8 });

    // Yellow conduit, board to shed, with a clamp every so often.
    const yellow = plain(0xd0a018, { roughness: 0.55 });
    b.cable(yellow, CONDUIT, 0.055, 0);
    for (let i = 0; i < 8; i++) b.box(material('metal'), [4.8 + i * 1.25, 3.1, -8.07], [0.05, 0.16, 0.12]);
    b.box(yellow, [4.15, 3.05, -8.14], [0.2, 0.2, 0.16]);
    luggage(b, [16.6, F, -9.2], [18.2, F + 0.7, -8.4], this.random);
  }

  #forecourt() {
    const b = this.batch;
    const { random } = this;
    sedan(b, { ...DEPOT.sedan, color: 0x2f3a45, lit: true });
    this.env.add({ pos: [DEPOT.sedan.x, 1.15, DEPOT.sedan.z], color: 0xffd9a0, intensity: 7, range: 6, stealth: 1.5, glow: 0.5 });
    this.env.add({ pos: [DEPOT.sedan.x - 2.8, 0.7, DEPOT.sedan.z], color: PALETTE.crimson, intensity: 9, range: 7, stealth: 1 });
    van(b, { x: 11, z: 16.1 });
    van(b, { x: 19, z: 16.5, yaw: Math.PI });
    coach(b, { x: -27.7, z: -3.5, yaw: Math.PI / 2 });
    for (const [x, z] of [[-22, 23], [-2, 23], [18, 23]]) this.lampPost(x, z, [0, -1], { flicker: x === -2 ? 1 : 0 });
    this.lampPost(-31, -11, [1, 0], { intensity: 46 });
    for (let x = -28; x <= 28; x += 3.4) b.box(plain(0x8d8a7c, { roughness: 0.95 }), [x, 0.004, 13.4], [0.1, 0.008, 4]);
    b.span(material('concrete'), [-16, -0.1, 9.94], [16, F + 0.012, 10.08]);
    powerLine(b, [[-34, 25.4], [-12, 25.4], [10, 25.4], [33, 25.4]]);
    treeline(b, random, 16, -34, 36, 28, 37);
    b.box(material('snow'), [0, -0.25, 32], [84, 0.4, 15]);
    // Warehouse that closes the west side.
    const w = new Facade(b, { axis: 'z', plane: -32, out: 1 });
    w.plinth(-36, 24, 0.7);
    w.cornice(-36, 24, 7, { dentils: true, mat: material('brick_red') });
    for (let z = -32; z < 23; z += 6) w.window(z, 3.6, 2.4, 2, { cols: 4, rows: 3, boarded: random() < 0.3 ? 3 : 0, random, lit: random() < 0.1 });
    for (const z of [-18, 6]) w.drainpipe(z - 3, 0, 6.2);
    // The fire escape nobody ever escaped by.
    const E = DEPOT.balcony;
    handrail(b, E.x1 - 0.03, E.z0, E.x1 - 0.03, E.z1, E.y);
    handrail(b, E.x0, E.z1 - 0.03, E.x1, E.z1 - 0.03, E.y);
    for (const z of [E.z0 + 0.3, (E.z0 + E.z1) / 2, E.z1 - 0.3]) b.box(material('rust'), [-31.3, E.y - 0.6, z], [1.7, 0.07, 0.07], { rot: [0, 0, 0.75] });
    b.box(material('snow'), [-30.9, E.y + 0.02, 10], [0.5, 0.05, 1.6]);
    trashBag(b, -30.8, 0, 14, 0.4);
    trashBag(b, -30.4, 0, 14.8, 0.34);
    tireStack(b, 24.4, 0, 6.6, 3);
    tireStack(b, 25.2, 0, 7, 2);
    // Service yard: pallets, a dead bus shelter bench.
    for (let i = 0; i < 4; i++) b.box(material('wood'), [27.4, 0.08 + i * 0.15, 2.6], [1.2, 0.12, 1.1], { rot: [0, i * 0.06, 0] });
    // Road out.
    this.lampPost(33.5, -5.6, [0, -1], { flicker: 1, intensity: 40 });
    b.box(signMaterial(['CITY SERVICE ROAD', 'AUTHORIZED ONLY'], 'yellow', 2.4), [31.88, 1.9, -9], [0.02, 0.5, 1.2], { fit: true });
    b.box(material('metal'), [31.9, 1.1, -9], [0.12, 0.3, 0.3]);
    treeline(b, random, 12, 46, 58, -26, 8);
  }

  #railyard() {
    const b = this.batch;
    const { random } = this;
    for (const [z, x1] of [[-17, 32], [-22, 32], [-30, 13]]) track(b, z, -32, x1);
    boxcar(b, { x: -14, z: -22, color: 0x3f7566 });
    boxcar(b, { x: DEPOT.boxcar.x, z: DEPOT.boxcar.z, color: 0x6a3428, open: 1 });
    boxcar(b, { x: -22, z: -30, color: 0x4a8272 });
    boxcar(b, { x: -8, z: -30, color: 0x57503a });
    for (const c of this.def.colliders) {
      if (c.kind === 'ties') {
        for (let y = 0; y < c.max[1] - 0.05; y += 0.19) for (let k = 0; k < 5; k++) b.box(material('wood_dark'), [(c.min[0] + c.max[0]) / 2 + (random() - 0.5) * 0.1, y + 0.095, c.min[2] + 0.15 + (k * (c.max[2] - c.min[2] - 0.3)) / 4], [c.max[0] - c.min[0], 0.18, 0.24]);
        b.box(material('snow'), [(c.min[0] + c.max[0]) / 2, c.max[1], (c.min[2] + c.max[2]) / 2], [c.max[0] - c.min[0] - 0.2, 0.07, c.max[2] - c.min[2] - 0.2]);
      } else if (c.kind === 'cabinet') {
        b.span(material('painted_steel', { color: 0x7d8480 }), c.min, c.max, { scale: 1.4 });
        b.box(material('snow'), [18.9, 1.94, -15.6], [1, 0.08, 0.8]);
        b.box(plain(0x202226), [18.9, 1, -16.01], [0.02, 1.7, 0.02]);
      }
    }
    this.masts = [floodMast(this, 19, -14.2, [0, -1]), floodMast(this, -6.6, -25.6, [0, 1])];
    this.burnBarrel(DEPOT.barrel.x, DEPOT.barrel.z);
    // Signal mast, red over red.
    b.cylinder(material('metal'), [-25.4, 2.4, -19.6], 0.06, 0.08, 4.8, 12);
    b.box(plain(0x101012), [-25.4, 4.4, -19.6], [0.1, 1, 0.4]);
    const red = this.env.add({ pos: [-25.1, 4.6, -19.6], color: 0xff2414, intensity: 7, range: 9, stealth: 0, glow: 1.2 });
    this.glowBox(red, [-25.34, 4.62, -19.6], [0.03, 0.17, 0.17], 0xff3a22, 0x2a0806);
    // Freight in the open car. One of these is not ribbon.
    const X = DEPOT.boxcar;
    this.bulb(X.x - 3.6, 3.3, X.z, { zone: 'boxcar', intensity: 5, range: 6, wire: 0.3, stealth: 3, flicker: 0.6 });
    b.box(material('crate'), [-4.9, X.floor + 0.35, -22.9], [0.7, 0.7, 0.7], { fit: true, rot: [0, 0.2, 0] });
    b.box(material('crate'), [2.7, X.floor + 0.3, -21.4], [0.6, 0.6, 0.6], { fit: true, rot: [0, -0.3, 0] });
    this.manifest = this.put(assembly((k) => {
      k.box(plain(0x6a4a2a, { roughness: 0.8 }), [0, 0, 0], [0.27, 0.014, 0.36]);
      k.box(art('manifest'), [0, 0.01, 0.01], [0.23, 0.004, 0.3], { fit: true });
      k.box(material('metal'), [0, 0.02, -0.15], [0.12, 0.02, 0.04]);
    }), DEPOT.manifest.x, X.floor + 0.765, DEPOT.manifest.z);
    this.manifest.rotation.y = 0.2;
    b.box(material('concrete'), [0, 3.06, -36.4], [68, 0.16, 1.1], { scale: 2 });
    b.box(material('snow'), [0, 3.17, -36.4], [68, 0.09, 0.9], { scale: 3 });
    treeline(b, random, 26, -36, 36, -46, -38);
  }

  #shed() {
    const b = this.batch;
    const S = DEPOT.shed;
    const steel = material('metal');
    b.box(material('corrugated', { color: 0x6a6660 }), [23, S.h + 0.12, -29], [6.7, 0.1, 6.7], { rot: [0, 0, 0.05], scale: 1.6 });
    b.box(material('snow'), [23, S.h + 0.22, -29], [6.3, 0.09, 6.3], { rot: [0, 0, 0.05], scale: 3 });
    for (const z of [-29.7, -28.2]) b.box(material('wood_dark'), [S.x0 + 0.05, 1.12, z], [0.24, 2.2, 0.12]);
    b.box(material('wood_dark'), [S.x0 + 0.05, 2.24, -28.95], [0.24, 0.12, 1.7]);
    b.box(signMaterial(['DANGER', 'GENERATOR'], 'yellow', 1.8), [S.x0 - 0.02, 1.7, -27.4], [0.02, 0.5, 0.9], { fit: true });
    this.bulb(22.4, 2.3, -28.2, { zone: 'shed', intensity: 8, range: 8, wire: 0.35, stealth: 4 });

    // The generator: block, radiator, exhaust, control box.
    const green = material('painted_steel', { color: 0x4c5f45 });
    b.box(material('concrete'), [23.4, 0.1, -29.7], [2.6, 0.2, 1.5]);
    b.box(green, [23.3, 0.72, -29.7], [1.7, 0.86, 0.84], { scale: 1.4 });
    b.box(steel, [24.36, 0.74, -29.7], [0.26, 1, 1]);
    for (let i = 0; i < 9; i++) b.box(plain(0x101114), [24.5, 0.34 + i * 0.1, -29.7], [0.02, 0.05, 0.86]);
    for (let i = 0; i < 4; i++) b.cylinder(steel, [22.75 + i * 0.36, 1.2, -29.7], 0.1, 0.12, 0.18, 12);
    b.cylinder(material('rust'), [22.6, 1.9, -30.1], 0.055, 0.055, 1.9, 12);
    this.flywheel = this.put(assembly((k) => {
      k.cylinder(steel, [0, 0, 0], 0.34, 0.34, 0.09, 24, { rot: [0, 0, Math.PI / 2] });
      for (let i = 0; i < 6; i++) k.box(plain(0x15161a), [-0.05, Math.sin(i * 1.047) * 0.2, Math.cos(i * 1.047) * 0.2], [0.02, 0.09, 0.09]);
    }), 22.32, 0.74, -29.7);
    const s = DEPOT.starter;
    b.box(plain(0x24272a, { roughness: 0.5 }), [s.x, s.y, s.z - 0.12], [0.44, 0.4, 0.16]);
    this.starterButton = this.put(assembly((k) => k.cylinder(plain(0xb02a1e, { roughness: 0.35 }), [0, 0, 0], 0.05, 0.05, 0.05, 18, { rot: [Math.PI / 2, 0, 0] })), s.x - 0.08, s.y, s.z - 0.02);
    this.gauge = this.put(new THREE.Mesh(new THREE.BoxGeometry(0.008, 0.07, 0.004), plain(0xd0301e)), s.x + 0.1, s.y + 0.02, s.z - 0.03);
    b.cylinder(plain(0xd8d2be), [s.x + 0.1, s.y, s.z - 0.038], 0.06, 0.06, 0.01, 20, { rot: [Math.PI / 2, 0, 0] });

    // Fuel: tank on legs, pipe, and a wheel painted red a long time ago.
    b.cylinder(material('rust'), [25.2, 0.95, -27.35], 0.48, 0.48, 1.8, 20, { rot: [Math.PI / 2, 0, 0] });
    for (const z of [-28, -26.7]) b.box(steel, [25.2, 0.28, z], [0.8, 0.56, 0.08]);
    b.cable(steel, [[24.7, 0.8, -27.35], [24.4, 0.8, -27.35], [24.4, 0.3, -27.6], [23.9, 0.3, -29.2]], 0.03, 0);
    const v = DEPOT.valve;
    this.valve = this.put(assembly((k) => {
      k.add(new THREE.TorusGeometry(0.13, 0.018, 10, 26).rotateY(Math.PI / 2), plain(0xa83226, { roughness: 0.5 }));
      for (let i = 0; i < 3; i++) k.box(plain(0xa83226, { roughness: 0.5 }), [0, 0, 0], [0.02, 0.24, 0.022], { rot: [(i * Math.PI) / 3, 0, 0] });
      k.cylinder(steel, [0.06, 0, 0], 0.02, 0.02, 0.12, 10, { rot: [0, 0, Math.PI / 2] });
    }), v.x - 0.3, v.y, v.z);
    this.valveTurn = 0;
    b.box(material('wood'), [21, 1.2, -31.6], [1.5, 0.06, 0.4]);
    for (let i = 0; i < 4; i++) b.cylinder(plain([0x7a2a22, 0x4a5a3a, 0x8a7a3a, 0x33506a][i], { roughness: 0.5 }), [20.5 + i * 0.32, 1.36, -31.65], 0.1, 0.1, 0.26, 14);
  }

  #cart() {
    const c = DEPOT.cart;
    const steel = material('painted_steel', { color: 0x7a6a34 });
    this.cart = this.put(assembly((b) => {
      b.box(material('wood'), [0, c.h - 0.04, 0], [c.w, 0.07, c.d]);
      for (const z of [-1, 1]) b.box(steel, [0, c.h - 0.1, (z * c.d) / 2], [c.w + 0.04, 0.1, 0.05]);
      for (const x of [-1, 1]) {
        b.box(steel, [(x * c.w) / 2, c.h - 0.1, 0], [0.05, 0.1, c.d]);
        for (const z of [-1, 1]) {
          b.box(steel, [x * (c.w / 2 - 0.16), 0.42, z * (c.d / 2 - 0.08)], [0.06, 0.5, 0.06]);
          b.cylinder(plain(0x16161a), [x * (c.w / 2 - 0.16), 0.16, z * (c.d / 2 - 0.08)], 0.16, 0.16, 0.06, 20, { rot: [Math.PI / 2, 0, 0] });
          b.cylinder(material('metal'), [x * (c.w / 2 - 0.16), 0.16, z * (c.d / 2 - 0.08)], 0.06, 0.06, 0.08, 12, { rot: [Math.PI / 2, 0, 0] });
        }
      }
      // A rail at the back end, low enough to step over.
      for (const z of [-1, 1]) b.cylinder(material('metal'), [-c.w / 2 + 0.03, c.h + 0.2, z * (c.d / 2 - 0.04)], 0.018, 0.018, 0.44, 10);
      b.cylinder(material('metal'), [-c.w / 2 + 0.03, c.h + 0.42, 0], 0.02, 0.02, c.d - 0.06, 10, { rot: [Math.PI / 2, 0, 0] });
    }), c.x, F, c.z);
    // The transom: frame and a pane tipped inward on its chain.
    const T = DEPOT.transom;
    const b = this.batch;
    const mid = (T.z0 + T.z1) / 2;
    for (const y of [T.y0 - 0.03, T.y1 + 0.03]) b.box(material('wood_dark'), [4.15, y, mid], [0.38, 0.08, T.z1 - T.z0 + 0.14]);
    for (const z of [T.z0 - 0.03, T.z1 + 0.03]) b.box(material('wood_dark'), [4.15, (T.y0 + T.y1) / 2, z], [0.38, T.y1 - T.y0, 0.08]);
    b.box(material('glass_frosted'), [4.72, T.y1 + 0.02, mid], [0.9, 0.03, T.z1 - T.z0 - 0.1], { fit: true, rot: [0, 0, -0.22] });
  }

  #people() {
    const { jess: j, locals: l } = DEPOT;
    this.jess = new Contact(this.scene, {
      person: { ...j, pose: 'clutch', base: { lean: -0.06, hips: 0.05 } }, who: 'jess', briefing: JESS_BRIEFING, asides: JESS_ASIDES,
      onBriefed: () => {
        this.puzzle.briefed = true;
        this.game.refreshNotepad();
      },
    });
    this.locals = new Conversation(this.scene, {
      people: { earl: { x: l.x - 0.7, y: l.y, z: l.z, yaw: 2.2 }, gus: { x: l.x + 0.7, y: l.y, z: l.z, yaw: -2.2 } }, loop: BUS_ARGUMENT, reaction: PLATFORM_GUNSHOT,
    });
    this.talkers.push(this.jess, this.locals);
  }

  // --------------------------------------------------------------- hands ----

  #interactables() {
    const { puzzle: p, walking } = this;
    const add = (id, area, use, extra = {}) => this.items.push({ id, kind: 'use', ...area, enabled: walking, use, ...extra });
    const look = (id, area, key, extra) => add(id, area, () => this.say(typeof key === 'function' ? key() : key), extra);
    const D = DEPOT;
    add('jess', box(D.jess.x, 1.2, D.jess.z, 0.6, 1.3, 0.6), () => this.jess.talk(), { enabled: () => walking() && !this.jess.busy });
    KEYS.forEach((k, i) => {
      const { y, z } = keyAt(i);
      add(`key_${k}`, box(PAD.x, y, z, 0.06, 0.096, 0.1), () => this.#key(k));
    });
    add('gate', { min: [4.05, F, D.gate.z0], max: [4.25, F + 2.2, D.gate.z1] }, () => this.handle(p.examineGate()), { enabled: () => walking() && p.gate === 'locked', through: ['evidence_gate'] });
    add('release', box(D.release.x - 0.06, D.release.y, D.release.z, 0.16, 0.3, 0.26), () => this.handle(p.releaseGate()), { enabled: () => walking() && p.gate === 'locked' });
    add('valve', box(D.valve.x - 0.28, D.valve.y, D.valve.z, 0.2, 0.36, 0.36), () => this.handle(p.openValve()));
    add('starter', box(D.starter.x, D.starter.y, D.starter.z, 0.46, 0.42, 0.24), () => this.handle(p.pressStarter()), { through: ['generator'] });
    const cart = this.world.get('cart');
    this.items.push({
      id: 'cart', kind: 'use', min: cart.min, max: cart.max, through: ['cart'], enabled: walking,
      use: () => {
        this.pull = 0.55;
        if (!this.cartSeen) this.say('cart');
        this.cartSeen = true;
      },
    });
    look('transom', { min: [3.9, D.transom.y0, D.transom.z0], max: [4.1, D.transom.y1, D.transom.z1] }, 'transom_high', { reach: 3.2, enabled: () => walking() && !p.inside && this.player.pos.y < 0.5 });
    const lock = this.def.colliders.find((c) => c.id === 'lockers');
    add('locker', { min: [lock.min[0] - 0.08, F, lock.min[2] + 1], max: [lock.min[0] + 0.1, F + 1.9, lock.min[2] + 1.5] }, () => this.handle(p.openLocker()), { through: ['lockers'] });
    add('bench', box(D.bench.x + 0.2, D.bench.y + 0.14, D.bench.z + 0.1, 0.6, 0.4, 0.5), () => this.handle(p.useBallast()), { through: ['ballast_bench'], enabled: () => walking() && !this.wiring });
    add('manifest', box(D.manifest.x, D.manifest.y + 0.72, D.manifest.z, 0.9, 0.3, 0.8), () => this.handle(p.takeManifest()), { through: ['manifest_crate'], enabled: () => walking() && !p.hasManifest });
    look('decoy_a', { min: [-6.6, 1.23, -23.1], max: [-5.7, 2.03, -22.2] }, 'decoy', { through: ['decoy_crate_a'] });
    look('decoy_b', { min: [-5.2, 1.23, -21.8], max: [-4.5, 1.93, -21.1] }, 'decoy', { through: ['decoy_crate_b'] });
    add('road', { min: [31.7, 0.2, D.exit.z0], max: [32, 2.4, D.exit.z1] }, () => this.handle(p.useRoad()), { through: ['road_gate'], reach: 2.4 });
    look('board', box(D.board.x, D.board.y, D.board.z - 0.2, D.board.w, D.board.h, 0.2), () => (p.power ? 'board_lit' : 'board_dead'), { reach: 4 });
    look('vending', { min: [-13.7, F, -4.4], max: [-12.88, F + 1.9, -3.3] }, 'vending', { through: ['vending'] });
    look('bus_map', box(-2.6, 2.3, -7.6, 2.4, 1.6, 0.2), 'bus_map', { reach: 2.8 });
    look('phone', box(2.7, 1.6, -7.6, 0.34, 0.42, 0.24), 'phone_dead');
    look('posters', box(0.85, 2.05, -7.66, 1.9, 0.7, 0.1), 'poster', { reach: 2.4 });
    look('van_a', { min: [8.4, 0.3, 15.1], max: [13.6, 2.1, 17.1] }, 'vans', { through: ['van_a'], reach: 1.7 });
    look('van_b', { min: [16.4, 0.3, 15.5], max: [21.6, 2.1, 17.5] }, 'vans', { through: ['van_b'], reach: 1.7 });
  }

  #key(k) {
    this.lastKey = k;
    this.keyLit = 0.16;
    this.handle(this.puzzle.pressKey(k === '#' ? 'C' : k));
  }

  onEvent(e) {
    const { audio, game, puzzle } = this;
    const D = DEPOT;
    const pad = [PAD.x - 0.05, D.keypad.y, D.keypad.z];
    const engine = [D.generator.x, 1, D.generator.z];
    switch (e) {
      case 'key':
        audio.playAt('key_beep', pad, { volume: 0.4 });
        break;
      case 'keypad_dead':
        audio.playAt('key_dead', pad, { volume: 0.7 });
        break;
      case 'keypad_wrong':
        this.padError = 0.9;
        audio.playAt('key_error', pad, { volume: 0.5 });
        break;
      case 'keypad_open':
      case 'gate_release':
        audio.playAt('gate_unlock', [4.1, 2, 3.4], { volume: 0.9, reverb: 0.7 });
        this.world.setEnabled('evidence_gate', false);
        break;
      case 'gate_dead':
      case 'gate_shut':
        audio.playAt('latch_rattle', [4.1, 1.3, 3.6], { volume: 0.5, reverb: 0.6 });
        game.emitNoise(NOISE.latch_rattle * 0.5, [3.9, 1.3, 3.6]);
        break;
      case 'valve_open':
        audio.playAt('valve_squeak', [D.valve.x, D.valve.y, D.valve.z], { volume: 0.7 });
        break;
      case 'starter_dry':
        audio.playAt('starter_cough', engine, { volume: 0.9 });
        game.emitNoise(16, engine);
        break;
      case 'generator_on':
        audio.playAt('generator_start', engine, { volume: 1 });
        this.engineSound = audio.loopAt('generator_loop', engine, { volume: 0, ref: 3.4, rolloff: 1.3 });
        this.warmup = 0;
        for (const [x, z] of [[-6, -0.6], [0.8, 0]]) audio.loopAt('fluoro_hum', [x, 4.3, z], { volume: 0.26, ref: 1.6, rolloff: 1.6 });
        audio.playAt('board_flap', [D.board.x, D.board.y, D.board.z], { volume: 0.9, reverb: 0.5 });
        // It is the exhaust, above the roof, that wakes the yard.
        game.emitNoise(NOISE.generator_start, [22.6, 3.4, -30.1], 9);
        break;
      case 'locker_lamp':
        audio.play('pickup', { volume: 0.6 });
        audio.playAt('hatch_creak', [12.6, 1.2, 6], { volume: 0.2, rate: 1.9 });
        game.lamp.setVersion(Math.max(1, game.lamp.version));
        game.lamp.on = true;
        this.checkpoint = { x: 8.4, y: F, z: 3, yaw: Math.PI / 2 };
        break;
      case 'bench':
        audio.play('cylinder_open', { volume: 0.5, rate: 0.7 });
        this.wiring = true;
        game.evolve('lamp', () => {
          this.wiring = false;
          this.handle(puzzle.evolve());
          this.say('lamp_after');
        }, 1.9);
        break;
      case 'manifest':
        audio.play('paper_flip', { volume: 0.6 });
        break;
      case 'manifest_hidden':
        break;
      case 'level_exit':
        audio.playAt('latch_rattle', [32, 1.2, -9], { volume: 0.7 });
        game.leaveLevel();
        break;
      default:
    }
  }

  notes() {
    const p = this.puzzle;
    const carrying = [];
    if (p.hasManifest) carrying.push('a fleet manifest');
    return { carrying, slip: p.hasManifest ? NOTES.cipher : p.briefed ? NOTES.depot : null };
  }

  // --------------------------------------------------------------- frame ----

  simulate(dt, light) {
    const { puzzle: p, player, game } = this;
    this.#moveCart(dt);
    if (!p.inside && player.pos.x > 4.45 && player.pos.x < 13.7 && Math.abs(player.pos.z) < 7.7) {
      this.handle(p.enterRoom(player.pos.z < 0));
      this.checkpoint = { x: 7.4, y: F, z: 3, yaw: Math.PI / 2 };
    }
    // Aim at the pad and the number row works too.
    if (game.target?.id.startsWith('key_')) {
      for (let i = 0; i <= 9; i++) if (game.input.hit(`Digit${i}`, `Numpad${i}`)) this.#key(String(i));
    }
    super.simulate(dt, light);
  }

  #moveCart(dt) {
    const { player, world } = this;
    const cart = world.get('cart');
    let moved = 0;
    const roll = (dx, dz) => {
      // Each axis on its own, so it slides along walls the way Howard does.
      for (const [x, z] of [[dx, 0], [0, dz]]) if ((x || z) && world.shift('cart', x, z)) moved += Math.hypot(x, z);
    };
    if (player.touched?.collider.id === 'cart' && player.grounded) {
      const push = 1.3;
      roll(player.touched.x * push * dt, player.touched.z * push * dt);
      // Lean into it: keep pace with the cart instead of bumping along behind.
      if (moved) Object.assign(player.vel, { x: player.touched.x * push, z: player.touched.z * push });
    } else if (this.pull > 0) {
      const dx = player.pos.x - (cart.min[0] + cart.max[0]) / 2;
      const dz = player.pos.z - (cart.min[2] + cart.max[2]) / 2;
      const gap = Math.max(Math.abs(dx) - DEPOT.cart.w / 2, Math.abs(dz) - DEPOT.cart.d / 2);
      if (gap > 0.42) roll((Math.abs(dx) > 0.8 ? Math.sign(dx) : 0) * dt, (Math.abs(dz) > 0.5 ? Math.sign(dz) : 0) * dt);
    }
    this.pull = Math.max(0, this.pull - dt);
    if (!moved) return;
    this.squeak += moved;
    this.cart.position.set((cart.min[0] + cart.max[0]) / 2, F, (cart.min[2] + cart.max[2]) / 2);
    if (this.squeak < 0.55) return;
    this.squeak = 0;
    const at = [this.cart.position.x, 0.3, this.cart.position.z];
    this.audio.playAt('cart_squeak', at, { volume: 0.45, rate: 0.85 + Math.random() * 0.3, reverb: 0.5 });
    this.game.emitNoise(NOISE.cart_squeak, at);
  }

  update(dt) {
    super.update(dt);
    const { puzzle: p, audio } = this;
    const t = this.time;
    this.keyLit = Math.max(0, this.keyLit - dt);
    this.padError = Math.max(0, (this.padError ?? 0) - dt);
    this.#drawPad();
    this.#drawBoard();

    const open = p.gate === 'open';
    this.magnetLamp.color.setHex(open ? 0x49ff66 : p.power ? 0xff3a22 : 0x2a0b08);
    this.gateSwing = ease(this.gateSwing, open ? 1 : 0, dt, 2.6);
    this.gate.rotation.y = 1.7 * this.gateSwing;
    this.lockerOpen = ease(this.lockerOpen, p.lamp > 0 ? 1 : 0, dt, 5);
    this.lockerDoor.rotation.y = -1.9 * this.lockerOpen;
    this.valveTurn = ease(this.valveTurn, p.fuel ? 1 : 0, dt, 2.2);
    this.valve.rotation.x = this.valveTurn * 7;
    this.manifest.visible = !p.hasManifest;
    this.ballast.visible = p.lamp < 2;
    this.spark.power = p.lamp < 2 ? 0.6 : 0;

    this.warmup = p.power ? Math.min(1, (this.warmup ?? 0) + dt * 0.5) : 0;
    if (p.power) {
      this.engineSound?.setVolume(1.1 * this.warmup);
      this.flywheel.rotation.x += dt * 22 * this.warmup;
      this.smoke -= dt;
      if (this.smoke <= 0) {
        this.smoke = 0.35;
        this.puff([22.6, 3.1, -30.1], { color: 0x55524e, size: 1.6, life: 2.2, rise: 0.9, opacity: 0.3 });
      }
    }
    this.gauge.rotation.z = 0.9 - 1.8 * this.warmup + Math.sin(t * 40) * 0.04 * this.warmup;
    this.tubes.forEach((f, i) => {
      f.power = this.warmup > 0.3 + i * 0.08 ? 1 : 0;
    });

    // Somewhere down the valley, something is still running on time.
    this.horn -= dt;
    if (this.horn <= 0) {
      this.horn = 55 + Math.random() * 60;
      audio.play('train_horn', { volume: 0.14, reverb: 1, rate: 0.94 + Math.random() * 0.08 });
    }
  }

  #drawBoard() {
    const { power } = this.puzzle;
    const flash = !power && Math.sin(this.time * 1.9) * Math.sin(this.time * 0.73) > 0.72;
    this.boardLight.power = power ? 1 : flash ? 0.45 : 0.08;
    const key = power ? 'on' : flash ? `f${Math.floor(this.time * 9) % 5}` : 'off';
    this.board.draw(key, (g, w) => {
      const amber = '#ffab3d';
      const dim = '#5c3a14';
      if (power) {
        [['11:40  PITTSBURGH', 'CANCELLED'], ['09:15  ALTOONA', 'CANCELLED'], ['07:05  JOHNSTOWN', 'CANCELLED']].forEach(([a, c], i) => {
          glowText(g, a, 22, 32 + i * 44, 30, dim);
          glowText(g, c, w - 22, 32 + i * 44, 30, dim, { align: 'right' });
        });
        glowText(g, `CHARTER ${FLEET_ROUTE}`, 22, 174, 48, amber);
        glowText(g, 'BOARDING', w - 22, 174, 34, amber, { align: 'right' });
      } else if (flash) {
        const junk = ['CH RT R', '::  ---', 'C  R ER', '-- : --', 'CHA   R'][Math.floor(this.time * 9) % 5];
        glowText(g, junk, 22, 174, 48, dim);
      }
    });
  }
}
