// Level 3: the Mayor's Renewal Tow-Yard, the crusher barn, and "Big" Sal Vance.
import * as THREE from 'three';
import { JESS_COVER, MILES_ASIDES, MILES_BRIEFING, SAL_BARKS, SAL_CUTSCENE, TOW_ARGUMENT, TOW_GUNSHOT, VOICES } from '../data/dialogue.js';
import { STAGGER } from '../../data/gear.js';
import { NOTES } from '../data/notepad.js';
import { PALETTE } from '../../data/rituals.js';
import { BARN_STACKS, COUPE, CRIB, ESCROW, SAL_NAV, STACKS, YARD, YARD_BUS } from '../../data/towyard.js';
import { rng } from '../engine/random.js';
import { art, signMaterial } from '../engine/signage.js';
import { material, plain } from '../engine/textures.js';
import { Facade, gableRoof, handrail, ladder, powerLine } from '../world/architecture.js';
import { SalBody, SalBrain } from '../world/boss.js';
import { assembly, boxMesh } from '../world/geometry.js';
import { castMember, poseIdle, poseTalk } from '../world/humanoid.js';
import { NOISE } from '../world/noise.js';
import { Contact, Conversation } from '../world/people.js';
import { pickup, sedan, townBus } from '../world/vehicles.js';
import { callbacksFor } from '../data/talks.js';
import { YardPuzzle } from '../world/yardPuzzle.js';
import { box, ease, Level, rayBox } from './level.js';
import { desk, floodMast, tireStack, treeline } from './props.js';

const WRECKS = [0x6b2a24, 0x2f4458, 0x7a7466, 0x3d4a38, 0x23262b, 0x8a6a34];
const WORKLIGHTS = [[-7, -22.4], [5.6, -18.6], [6.8, -26.6], [-2.4, -28.2]];
const WORKLIGHT_DARK = 14;
const LIGHT_REACH = 8; // a bulb bursting within this many meters of Sal blinds him
const LOFT_START = { x: -13.8, y: YARD.loft, z: -21.9, yaw: -Math.PI / 2 };

export class TowYard extends Level {
  opening = 'yard_start';
  finishes = { garage_w: ['concrete_oily', 3], garage_e: ['concrete_oily', 3], garage_s: ['concrete_oily', 3], pit: ['concrete_oily', 2], barn: ['concrete_oily', 4] };

  constructor(game, def, gear) {
    super(game, def, gear);
    this.puzzle = new YardPuzzle();
    this.random = rng(77);
    this.world.setEnabled('lift_high', false);
  }

  get lead() {
    return this.puzzle.lead;
  }

  construct() {
    this.#road();
    this.#garage();
    this.#yard();
    this.#barn();
    this.#barnInside();
    this.#office();
    this.#evidence();
    this.#people();
    this.#sal();
    this.#interactables();
  }

  // ---------------------------------------------------------------- road ----

  #road() {
    const b = this.batch;
    const { random } = this;
    b.span(material('dirt'), [-36, 0, 26], [36, 2.2, 30], { scale: 4 });
    b.box(material('snow'), [0, 2.1, 33], [80, 0.4, 14], { scale: 3 });
    b.profile(material('snow'), [0, 0, 26], [[0.75, 0], [0.45, 0.5], [0.1, 1.1], [-0.35, 1.8], [-1, 2.25], [-2.4, 2.34], [-2.4, 0]], 72, { bevel: 0, rot: [0, Math.PI / 2, 0], scale: 3 });
    treeline(b, random, 26, -36, 36, 29, 38);
    treeline(b, random, 20, -40, 40, -50, -39);
    powerLine(b, [[-30, 27.2], [-10, 27.2], [10, 27.2], [29.6, 27.2]]);
    this.lampPost(-24, 26.4, [0, -1], { arm: 2.6, flicker: 0.8, intensity: 44 });
    this.lampPost(2, 26.4, [0, -1], { arm: 2.6 });

    // Main gate: chain, three locks, one sign.
    const { gate, chain } = { gate: 13.86, chain: material('metal') };
    b.box(material('rust'), [0, 1.55, 14], [0.09, 3.1, 0.09]);
    for (const [y, r] of [[1.1, 0.2], [1.3, -0.15], [1.5, 0.1]]) {
      b.cylinder(chain, [0, y, 14.09], 0.022, 0.022, 0.7, 8, { rot: [0, 0, Math.PI / 2 + r] });
      b.box(plain(0x9c8440, { metalness: 0.7, roughness: 0.35 }), [0.12, y - 0.1, 14.14], [0.11, 0.13, 0.05]);
    }
    b.box(art('impound'), [-2.1, 1.85, gate + 0.2], [2.2, 1.1, 0.03], { fit: true });
    b.box(signMaterial(["MAYOR'S RENEWAL", 'TOW-YARD'], 'blue', 4), [0, 3.75, 14], [6.6, 1.2, 0.1], { fit: true });
    for (const x of [-3.7, 3.7]) b.cylinder(material('rust'), [x, 2.3, 14], 0.06, 0.07, 4.6, 10);
    this.gateLight = this.env.add({ pos: [0, 4.9, 15.2], color: 0xffd9a0, intensity: 24, range: 12, stealth: 5, breakable: true, flicker: 0.3, restrike: 40, glow: 1 });
    b.box(material('metal'), [0, 4.9, 14.5], [0.06, 0.06, 1.1]);
    this.glowBox(this.gateLight, [0, 4.84, 15.1], [0.8, 0.06, 0.16], 0xffe9c0);

    pickup(b, { x: -0.95, z: 19.1, tow: true, color: 0x8a4a22 });
    pickup(b, { x: 15.65, z: 20.1, tow: true, yaw: Math.PI, color: 0x34506a });
    this.burnBarrel(YARD.drum.x, YARD.drum.z);

    // Soda machine: the brightest thing for a mile.
    const s = YARD.soda;
    b.box(material('painted_steel', { color: 0x7a1f1c }), [s.x, 0.925, s.z], [0.9, 1.85, 0.8], { scale: 1.2 });
    b.box(art('soda', { glow: true }), [s.x, 0.98, s.z + 0.405], [0.8, 1.6, 0.02], { fit: true });
    b.box(material('snow'), [s.x, 1.88, s.z], [0.88, 0.07, 0.76]);
    this.env.add({ pos: [s.x, 1.2, s.z + 0.9], color: 0xff6a58, intensity: 12, range: 8, stealth: 4, flicker: 0.25 });
    this.audio.loopAt('fluoro_hum', [s.x, 1, s.z + 0.4], { volume: 0.3, ref: 1, rolloff: 1.8 });

    // The junction box, on a post of its own, feeding everything on this side.
    const j = YARD.junction;
    b.cylinder(material('wood_dark'), [j.x, 2.2, j.z - 0.22], 0.1, 0.12, 4.4, 10);
    b.box(material('metal'), [j.x, j.y, j.z], [0.56, 0.74, 0.24]);
    b.box(plain(0xc59c2c), [j.x, j.y + 0.14, j.z + 0.125], [0.26, 0.2, 0.01]);
    b.cable(plain(0x0d0d10), [[j.x, 4.2, j.z - 0.22], [26, 4.05, 14.45], [18.6, 4.4, 14.42], [16.7, 4.45, 14.42]], 0.03, 0.12);
    this.junction = this.env.add({ id: 'junction', pos: [j.x, j.y - 0.1, j.z + 0.3], color: 0xffa040, intensity: 5, range: 5, stealth: 0, breakable: true, feeds: 'flood', glow: 0.7, flicker: 0.9 });
    this.glowBox(this.junction, [j.x + 0.16, j.y - 0.22, j.z + 0.128], [0.06, 0.06, 0.02], 0xff8a30, 0x140a06);
    this.junctionHum = this.audio.loopAt('mains_hum', [j.x, j.y, j.z], { volume: 0.6, ref: 1.6, rolloff: 1.6 });
  }

  // -------------------------------------------------------------- garage ----

  #garage() {
    const b = this.batch;
    const { random } = this;
    const steel = material('metal');
    const red = material('brick_red');
    const f = new Facade(b, { axis: 'x', plane: 14.3, out: 1 });
    f.plinth(12, 14.9, 0.6);
    f.plinth(18.5, 26, 0.6);
    f.cornice(12, 26, 4.7, { mat: red });
    f.band(12, 26, 4.78, 0.1, 0.46, material('painted_steel', { color: PALETTE.verdigris }));
    b.span(red, [12, 4.2, 14], [26, 4.7, 14.3], { scale: 2 });
    b.span(red, [12, 4.2, 3], [26, 4.6, 3.3], { scale: 2 });
    for (const x of [12, 25.7]) b.span(red, [x, 4.2, 3.3], [x + 0.3, 4.6, 14], { scale: 2 });
    b.span(material('snow'), [12.4, 4.2, 3.4], [25.6, 4.32, 13.9], { scale: 3 });
    f.window(23.4, 2.3, 2, 1.5, { cols: 3, glass: material('glass_frosted', { emissive: 0xffb45e, emissiveIntensity: 0.3 }), random });
    f.sign(signMaterial(['SERVICE'], 'cream', 5), 16.7, 3.45, 3, 0.55);
    f.drainpipe(25.4, 0, 4);
    // Roller door, stuck two-thirds up since the spring let go.
    for (const x of [14.94, 18.46]) b.box(steel, [x, 1.45, 14.15], [0.12, 2.9, 0.4]);
    b.cylinder(material('corrugated'), [16.7, 2.86, 13.86], 0.26, 0.26, 3.3, 16, { rot: [0, 0, Math.PI / 2] });
    const n = new Facade(b, { axis: 'x', plane: 3, out: -1 });
    n.plinth(12, 26, 0.5);
    n.acUnit(24, 2.6);
    n.vent(14, 3);
    for (const [plane, out] of [[12, -1], [26, 1]]) {
      const s = new Facade(b, { axis: 'z', plane, out });
      s.plinth(3, 14.3, 0.5);
      s.window(8.6, 2.4, 1.9, 1.3, { cols: 3, boarded: out < 0 ? 3 : 0, random });
    }

    // Floodlight over the door. It drinks from the box by the road.
    const L = YARD.floodlight;
    b.box(steel, [L.x, L.y + 0.16, 14.6], [0.08, 0.08, 0.7]);
    b.box(steel, [L.x, L.y + 0.1, L.z], [0.66, 0.36, 0.26], { rot: [0.5, 0, 0] });
    this.floodlight = this.env.add({ id: 'floodlight', pos: [L.x, L.y - 0.1, L.z + 0.4], color: 0xf0f3ff, intensity: 46, range: 20, decay: 1.25, stealth: 10, breakable: true, circuit: 'flood', restrike: 30, glow: 2.4 });
    this.glowBox(this.floodlight, [L.x, L.y - 0.05, L.z + 0.12], [0.56, 0.24, 0.05], 0xffffff);
    this.env.cone(this.floodlight, { radius: 3.4, height: 4, opacity: 0.16 });
    this.tubeLight(16.2, 3.8, 8.6, 'z', { zone: 'garage', circuit: 'flood', intensity: 17, range: 12, flicker: 0.4 });
    this.bulb(24.4, 2.9, 5, { zone: 'garage', intensity: 9, range: 10, wire: 1, stealth: 3 });
    this.bulb(21.6, -0.35, 4.4, { zone: 'garage', intensity: 4, range: 7, wire: 0, stealth: 0, color: 0xff9a50 });

    // Lift: two posts, four arms, one sedan nobody came back for.
    const hazard = material('hazard');
    for (const x of [19.2, 22.2]) {
      b.box(material('painted_steel', { color: 0x2f5a78 }), [x, 1.95, 9.75], [0.28, 3.86, 0.28]);
      b.box(hazard, [x, 0.5, 9.75], [0.3, 0.7, 0.3], { scale: 0.8 });
    }
    this.lift = this.put(assembly((k) => {
      for (const x of [-1, 1]) for (const z of [-0.9, 0.9]) k.box(hazard, [x * 1.05, 0.24, z], [0.8, 0.09, 0.16], { rot: [0, x * z * 0.3, 0], scale: 0.7 });
      sedan(k, { x: 0, y: 0, z: 0, yaw: Math.PI / 2, color: 0x5a2f38, snow: false });
    }), YARD.lift.x, 0.02, 9.75);
    const w = YARD.liftSwitch;
    b.box(plain(0x23262a, { roughness: 0.5 }), [w.x, w.y, w.z], [0.3, 0.46, 0.12]);
    b.box(hazard, [w.x, w.y + 0.3, w.z], [0.34, 0.1, 0.05], { scale: 0.5 });
    b.cylinder(steel, [w.x, 2.9, w.z - 0.02], 0.025, 0.025, 2.6, 8);
    this.liftButton = this.put(assembly((k) => k.cylinder(plain(0x2f8a3e, { roughness: 0.4 }), [0, 0, 0], 0.055, 0.055, 0.05, 18, { rot: [Math.PI / 2, 0, 0] })), w.x, w.y + 0.08, w.z + 0.08);
    b.cylinder(plain(0xa83226, { roughness: 0.4 }), [w.x, w.y - 0.1, w.z + 0.075], 0.04, 0.04, 0.04, 18, { rot: [Math.PI / 2, 0, 0] });

    // The rest of a working garage.
    tireStack(b, 13.35, 0.02, 12.9, 4);
    tireStack(b, 14, 0.02, 12.6, 2);
    for (let i = 0; i < 5; i++) b.box(plain(0x111113), [13.01, 0.24 + i * 0.22, 5.2], [0.02, 0.02, 1.5]);
    b.box(plain(0x9a6b3c, { roughness: 1 }), [24.4, 1.95, 3.33], [2.3, 1.1, 0.05]);
    for (let i = 0; i < 12; i++) b.box(steel, [23.4 + (i % 6) * 0.38, 2.2 - Math.floor(i / 6) * 0.5, 3.38], [0.05, 0.22 + random() * 0.18, 0.02]);
    b.box(material('paper'), [22.9, 2, 3.34], [0.4, 0.56, 0.01], { fit: true });
    b.box(material('metal'), [23.7, 1.06, 3.8], [0.2, 0.22, 0.3]);
    for (const [x, z, c] of [[25, 12.8, 0x34506a], [25.2, 12.1, 0x6a3428]]) b.cylinder(material('painted_steel', { color: c }), [x, 0.46, z], 0.29, 0.29, 0.88, 18);
    // Rungs of light under the plates, so the drain reads as a way through.
    b.box(material('concrete'), [20.7, 0.06, -0.3], [2.6, 0.14, 0.2]);
  }

  // ---------------------------------------------------------------- yard ----

  #wreck(x, z, axis, n, y = 0) {
    const { random } = this;
    for (let i = 0; i < n; i++) {
      const yaw = (axis === 'z' ? Math.PI / 2 : 0) + (random() < 0.5 ? Math.PI : 0) + (random() - 0.5) * 0.06;
      sedan(this.batch, { x: x + (random() - 0.5) * 0.1, y: y + i * 0.98, z: z + (random() - 0.5) * 0.08, yaw, color: WRECKS[Math.floor(random() * WRECKS.length)], wreck: true, wheels: false, snow: i === n - 1 && y === 0 });
    }
  }

  #yard() {
    const b = this.batch;
    const { random } = this;
    for (const s of STACKS) this.#wreck(...s);
    this.masts = [floodMast(this, -16, -7, [0, 1]), floodMast(this, 9.4, -12.4, [0, 1])];
    // Miles's pen: bicycles nobody claimed, under a caged bulb.
    for (let i = 0; i < 4; i++) {
      const x = -19.4 + i * 0.5;
      for (const z of [10.8, 11.75]) b.add(new THREE.TorusGeometry(0.3, 0.022, 8, 22).rotateY(Math.PI / 2 + 0.1 * i).translate(x, 0.33, z), plain(0x18181b));
      const paint = plain([0x8a2c3c, 0x2f5a78, 0xc9a23a, 0x4a6a48][i], { roughness: 0.5 });
      b.box(paint, [x, 0.56, 11.25], [0.03, 0.03, 0.72], { rot: [0.35, 0.1 * i, 0] });
      b.box(paint, [x, 0.62, 11.05], [0.03, 0.5, 0.03], { rot: [0.25, 0, 0] });
      b.box(plain(0x111113), [x, 0.9, 11], [0.09, 0.05, 0.22]);
      b.box(paint, [x, 0.95, 11.72], [0.42, 0.03, 0.03]);
    }
    b.cylinder(material('rust'), [-15.4, 1.6, 13.7], 0.04, 0.04, 3.2, 8);
    this.bulb(-15.8, 2.9, 13.4, { intensity: 14, range: 9, wire: 0, stealth: 2.5, color: 0xffc27a, breakable: false });
    // Loose bumpers, hubcaps, glass.
    for (let i = 0; i < 26; i++) {
      const x = -32 + random() * 62;
      const z = -12 + random() * 24;
      if (z > 1 && x > 10 && x < 27) continue;
      if (random() < 0.5) b.cylinder(material('metal'), [x, 0.03, z], 0.17, 0.19, 0.05, 16, { rot: [random() * 0.3, 0, 0] });
      else b.box(material('rust'), [x, 0.05, z], [1.1 + random() * 0.5, 0.07, 0.13], { rot: [0, random() * 3, 0] });
    }
    tireStack(b, 17.6, 0, 1.6, 5);
    tireStack(b, 16.9, 0, 1.9, 3);
    b.box(material('concrete'), [20.7, 0.02, -3.12], [2.8, 0.12, 0.2]);
  }

  // ---------------------------------------------------------------- barn ----

  #barn() {
    const b = this.batch;
    const { random } = this;
    const B = YARD.barn;
    const steel = material('metal');
    const wall = material('corrugated', { color: 0x74706a });
    gableRoof(b, { x0: B.x0, x1: B.x1, z0: B.z0, z1: B.z1, y: B.h, rise: B.rise, axis: 'z', wall, roof: material('corrugated', { color: 0x4f7a6c }), over: 0.5 });
    const s = new Facade(b, { axis: 'x', plane: B.z1, out: 1 });
    const w = new Facade(b, { axis: 'z', plane: B.x0, out: -1 });
    const e = new Facade(b, { axis: 'z', plane: B.x1, out: 1 });
    s.plinth(-15, -3.7, 0.7);
    s.plinth(3.7, 15, 0.7);
    w.plinth(B.z0, B.z1, 0.7);
    e.plinth(B.z0, B.z1, 0.7);
    for (const f of [w, e]) {
      f.pilasters([-35.6, -30, -26.6, -18.6, -14.3], 0, B.h, steel, 0.24);
      f.band(B.z0, B.z1, B.h - 0.1, 0.24, 0.16, steel);
    }
    s.pilasters([-14.8, -9.4, -3.8, 3.8, 9.4, 14.8], 0, B.h, steel, 0.24);
    s.band(-15, 15, B.h - 0.05, 0.22, 0.16, steel);
    const lit = material('glass_frosted', { emissive: PALETTE.amber, emissiveIntensity: 0.95 });
    for (const x of [-11.6, -6.6, 6.6, 11.6]) s.window(x, 6.3, 3, 1.1, { cols: 4, rows: 1, glass: lit, lintel: false, random });
    for (const z of [-33, -28.3, -16.4]) w.window(z, 6.6, 2.4, 1, { cols: 3, rows: 1, glass: lit, lintel: false, random });
    s.sign(signMaterial(['CRUSHER BARN'], 'yellow', 6), 0, 7, 5.6, 0.9);
    for (const x of [-10, 10]) s.drainpipe(x + 4.4, 0, B.h - 0.4);
    // Hoist landing on the east wall: the rail, its braces, and a beam with nothing on it.
    const J = YARD.hoist;
    handrail(b, J.x1 - 0.03, J.z0, J.x1 - 0.03, J.z1, J.y);
    handrail(b, J.x0, J.z0 + 0.03, J.x1, J.z0 + 0.03, J.y);
    for (const z of [J.z0 + 0.3, J.z1 - 0.3]) b.box(steel, [15.75, J.y - 0.75, z], [0.08, 1.9, 0.08], { rot: [0, 0, -0.85] });
    b.box(material('rust'), [15.9, 7.5, -22.9], [1.8, 0.2, 0.14]);
    b.cylinder(steel, [16.5, 7.1, -22.9], 0.014, 0.014, 0.7, 8);
    b.add(new THREE.TorusGeometry(0.08, 0.018, 8, 16, Math.PI * 1.5).translate(16.5, 6.7, -22.9), steel);
    b.box(material('snow'), [16.1, J.y + 0.02, -21], [0.6, 0.05, 1.1]);
    // The doors: braced, and a chain through the handles on the wrong side.
    for (const k of [-1, 1]) {
      const at = k * 1.75;
      b.box(material('corrugated', { color: 0x6a3a2c }), [at, 2.5, B.z1 - 0.15], [3.46, 5, 0.12], { scale: 2 });
      for (const y of [0.3, 2.5, 4.7]) s.box(steel, at, y, 0.02, [3.4, 0.16, 0.08]);
      s.box(steel, at, 1.4, 0.03, [3.9, 0.14, 0.06], { lean: k * 0.56 });
      s.box(steel, at, 3.6, 0.03, [3.9, 0.14, 0.06], { lean: -k * 0.56 });
      b.box(steel, [k * 0.16, 1.2, B.z1 + 0.06], [0.05, 0.5, 0.1]);
      b.box(steel, [k * 0.16, 1.2, B.z1 - 0.3], [0.05, 0.5, 0.1]);
    }
    b.box(steel, [0, 5.1, B.z1 + 0.1], [8, 0.16, 0.22]);
    for (const y of [1.08, 1.24, 1.36]) b.cylinder(steel, [0, y, B.z1 - 0.38], 0.028, 0.028, 0.5, 8, { rot: [0, 0, Math.PI / 2 + (y - 1.2)] });

    // Loft door, its landing, and the ladder somebody was careful to haul up.
    const L = YARD.loftDoor;
    for (const z of [L.z0 - 0.05, L.z1 + 0.05]) b.box(steel, [B.x0 + 0.15, (YARD.loft + L.y1) / 2, z], [0.4, L.y1 - YARD.loft, 0.1]);
    b.box(steel, [B.x0 + 0.15, L.y1 + 0.05, (L.z0 + L.z1) / 2], [0.4, 0.1, 1.6]);
    this.bulb(B.x0 - 0.35, 7.25, -21.9, { intensity: 16, range: 10, wire: 0.1, stealth: 3, breakable: false });
    b.box(steel, [B.x0 - 0.2, 7.4, -21.9], [0.5, 0.06, 0.06]);
    handrail(b, -16.47, -23.5, -16.47, -20.5, YARD.loft);
    handrail(b, -16.47, -20.53, -15.1, -20.53, YARD.loft);
    for (const z of [-23.3, -20.7]) b.box(steel, [-15.75, YARD.loft - 0.75, z], [0.08, 1.9, 0.08], { rot: [0, 0, 0.85] });
    const H = YARD.ladder;
    this.ladder = this.put(assembly((k) => ladder(k, { x: 0, z: 0, y0: 0, y1: H.y1, n: H.n })), H.x - 0.12, H.raised, H.z);
    b.cylinder(steel, [-15.2, 8.05, H.z + 0.65], 0.16, 0.16, 0.08, 18, { rot: [0, 0, Math.PI / 2] });
    this.counterweight = this.put(boxMesh(material('rust'), [0.3, 0.6, 0.34]), -15.25, 2.7, H.z + 0.95);
    this.weightChain = this.put(boxMesh(steel, [0.03, 1, 0.03]), -15.25, 5.5, H.z + 0.82);
    const K = YARD.ladderLock;
    b.box(steel, [B.x0 - 0.1, K.y, K.z], [0.2, 0.1, 0.1]);
    this.padlock = this.put(assembly((k) => {
      k.box(plain(0x9c5a30, { metalness: 0.5, roughness: 0.6 }), [0, -0.08, 0], [0.1, 0.24, 0.2]);
      k.add(new THREE.TorusGeometry(0.075, 0.018, 10, 20, Math.PI).rotateY(Math.PI / 2).translate(0, 0.04, 0), plain(0xa8adb5, { metalness: 0.8, roughness: 0.25 }));
    }), K.x, K.y, K.z);
    this.lockFall = 0;
    this.drop = 0;
  }

  #barnInside() {
    const b = this.batch;
    const B = YARD.barn;
    const steel = material('metal');
    const hazard = material('hazard');
    BARN_STACKS.forEach((s) => this.#wreck(...s, 0.02));
    // Trusses, and a crane rail with a magnet nobody switched off.
    for (const z of [-35, -30.6, -25, -19.4, -14.8]) {
      b.box(steel, [0, 7.9, z], [29.4, 0.22, 0.18]);
      for (const k of [-1, 1]) {
        b.box(steel, [k * 14.55, 4, z], [0.2, 7.9, 0.24]);
        b.box(steel, [k * 7.3, 9.36, z], [14.9, 0.16, 0.16], { rot: [0, 0, -k * 0.197] });
        for (const x of [3.6, 8.4]) b.box(steel, [k * x, 8.75 - x * 0.07, z], [0.1, 1.9 - x * 0.12, 0.1], { rot: [0, 0, k * 0.45] });
      }
      b.box(steel, [0, 9.4, z], [0.12, 2.9, 0.12]);
    }
    b.box(hazard, [0, 7.6, -31.5], [28.6, 0.36, 0.3], { scale: 1 });
    b.box(steel, [-2, 7.3, -31.5], [1, 0.4, 0.8]);
    b.cylinder(steel, [-2, 6.2, -31.5], 0.02, 0.02, 1.9, 8);
    b.cylinder(material('rust'), [-2, 5.15, -31.5], 0.8, 0.86, 0.28, 26);

    // The crusher.
    const C = YARD.crusher;
    const [cx, cz] = [(C.x0 + C.x1) / 2, (C.z0 + C.z1) / 2];
    const [cw, cd] = [C.x1 - C.x0, C.z1 - C.z0];
    const press = material('painted_steel', { color: 0x9a6a1c });
    b.box(press, [cx, 0.3, cz], [cw, 0.6, cd], { scale: 1.6 });
    b.box(press, [cx, C.h - 0.2, cz], [cw, 0.4, cd], { scale: 1.6 });
    for (const x of [C.x0 + 0.18, C.x1 - 0.18]) for (const z of [C.z0 + 0.18, C.z1 - 0.18]) b.box(press, [x, C.h / 2, z], [0.36, C.h, 0.36], { scale: 1.6 });
    b.box(material('rust'), [cx, C.h / 2, C.z0 + 0.1], [cw, C.h, 0.1]);
    for (const z of [C.z0, C.z1]) b.box(hazard, [cx, 0.5, z], [cw, 0.22, 0.03], { scale: 1 });
    b.box(material('car_paint', { color: 0x5a2f38 }), [cx - 0.1, 0.82, cz], [4.2, 0.4, 1.8], { rot: [0, 0.03, 0.02], scale: 0.8 });
    b.box(material('car_paint', { color: 0x2f4458 }), [cx + 0.1, 1.12, cz], [4, 0.24, 1.7], { rot: [0.03, -0.05, -0.02], scale: 0.8 });
    this.ram = this.put(assembly((k) => {
      k.box(steel, [0, 0, 0], [cw - 0.8, 0.34, cd - 0.5]);
      for (const x of [-1.6, 1.6]) k.cylinder(plain(0xb8bcc2, { metalness: 0.85, roughness: 0.2 }), [x, 0.75, 0], 0.13, 0.13, 1.4, 16);
    }), cx, 2.4, cz);
    this.crusherSound = this.audio.loopAt('crusher_loop', [cx, 1.6, cz], { volume: 0.55, ref: 3, rolloff: 1.5 });

    // Catwalk rails and legs.
    handrail(b, -12.7, -33.73, 6.7, -33.73, YARD.loft);
    handrail(b, -12.73, -33.7, -12.73, B.z1 - 0.3, YARD.loft);
    b.box(material('rust'), [9.7, 3.1, -33.96], [7.6, 0.05, 0.05], { rot: [0, 0, -0.62] });
    for (let i = 0; i < 6; i++) b.cylinder(material('rust'), [7.2 + i * 1.1, 4.7 - i * 0.79, -33.96], 0.022, 0.022, 1.1, 8);
    ladder(b, this.def.ladders[1]);
    for (const c of this.def.colliders.filter((k) => k.kind === 'post')) b.span(steel, c.min, c.max);

    // Four lights over the floor. Sal needs them. Howard doesn't.
    this.worklights = WORKLIGHTS.map(([x, z], i) => {
      b.box(plain(0x111114), [x, 7.2, z], [0.02, 1.3, 0.02]);
      b.cylinder(material('painted_steel', { color: 0x3a4a3e, side: THREE.DoubleSide }), [x, 6.45, z], 0.09, 0.42, 0.28, 20, { open: true });
      const f = this.env.add({ id: `worklight_${i}`, pos: [x, 6.2, z], color: 0xffd092, intensity: 44, range: 17, decay: 1.25, stealth: 7.5, breakable: true, zone: 'barn', restrike: WORKLIGHT_DARK, glow: 1.6 });
      this.glowBox(f, [x, 6.36, z], [0.22, 0.12, 0.22], 0xfff2d2, 0x1c1a16);
      this.env.cone(f, { radius: 3.2, height: 6, opacity: 0.16 });
      return f;
    });
    this.bulb(-13.8, 6.9, -31, { zone: 'barn', intensity: 5, range: 8, wire: 0.6, stealth: 2, color: 0xff9a50, breakable: false });
    for (let i = 0; i < 3; i++) b.cylinder(material('painted_steel', { color: [0x7a2a22, 0x34506a, 0x4a5a3a][i] }), [12.6 + (i % 2) * 0.6, 0.46, -21.5 - i * 0.4], 0.28, 0.28, 0.88, 18);
  }

  #office() {
    const b = this.batch;
    const { random } = this;
    const O = YARD.office;
    const D = YARD.officeDoor;
    const w = new Facade(b, { axis: 'z', plane: O.x0, out: -1 });
    w.window(-18.7, 1.7, 1.2, 1.1, { cols: 2, rows: 1, glass: material('glass_frosted', { emissive: 0xffb45e, emissiveIntensity: 0.4 }), lintel: false, snow: false });
    w.sign(signMaterial(['S. VANCE', 'YARD MANAGER'], 'steel', 2.4), -15.4, 1.75, 1, 0.42, 0.06);
    for (const z of [D.z0 - 0.04, D.z1 + 0.04]) b.box(material('wood_dark'), [O.x0 + 0.075, 1.1, z], [0.24, 2.2, 0.1]);
    this.officeDoor = this.put(assembly((k) => {
      k.box(material('door'), [0, 1.1, (D.z1 - D.z0) / 2], [0.06, 2.18, D.z1 - D.z0 - 0.02], { fit: true });
      for (const x of [-0.06, 0.06]) k.add(new THREE.SphereGeometry(0.04, 12, 10).translate(x, 1.02, D.z1 - D.z0 - 0.14), plain(0xa08a50, { metalness: 0.7, roughness: 0.3 }));
    }), O.x0 + 0.075, 0.02, D.z0);
    this.officeSwing = 0;
    const d = this.def.colliders.find((c) => c.id === 'office_desk');
    desk(b, d.min, d.max, random);
    const n = new Facade(b, { axis: 'x', plane: O.z0 + 0.15, out: 1 });
    n.box(plain(0x6a4a2a), 12.2, 1.8, 0.03, [0.5, 0.4, 0.03]); // the commendation
    n.box(material('paper'), 12.2, 1.8, 0.05, [0.4, 0.3, 0.01], { fit: true });
    n.box(art('renewal'), 13.6, 1.75, 0.03, [0.9, 0.56, 0.02], { fit: true });
    this.bulb(12.2, 2.6, -17, { zone: 'barn', intensity: 9, range: 7, wire: 0.35, stealth: 2, breakable: false });

    // The safe is a shell, so there is something to look into.
    const S = YARD.safe;
    const iron = material('painted_steel', { color: 0x2f3a34 });
    const [x0, x1, z0, z1, h] = [S.x - 0.45, S.x + 0.55, S.z - 0.5, S.z + 0.5, 1.15];
    b.span(iron, [x0, S.y, z0], [x1, S.y + 0.14, z1]);
    b.span(iron, [x0, h - 0.12, z0], [x1, h, z1]);
    b.span(iron, [x0, S.y, z0], [x1, h, z0 + 0.12]);
    b.span(iron, [x0, S.y, z1 - 0.12], [x1, h, z1]);
    b.span(plain(0x0c0c0d), [x1 - 0.2, S.y, z0], [x1, h, z1]);
    b.span(material('metal'), [x0 + 0.06, 0.58, z0], [x1, 0.61, z1]);
    b.box(material('paper'), [x0 + 0.3, 0.617, S.z - 0.12], [0.22, 0.006, 0.3], { fit: true, rot: [0, 0.2, 0] });
    b.add(new THREE.TorusGeometry(0.055, 0.006, 8, 26).rotateX(Math.PI / 2).translate(x0 + 0.24, 0.62, S.z + 0.2), plain(0xd8dce2, { metalness: 0.85, roughness: 0.2 }));
    for (let i = 0; i < 3; i++) b.box(plain([0xd8dce2, 0xc9a24a, 0xd8dce2][i], { metalness: 0.8, roughness: 0.25 }), [x0 + 0.17, 0.622, S.z + 0.17 + i * 0.03], [0.024, 0.006, 0.014]);
    this.safeDoor = this.put(assembly((k) => {
      k.box(iron, [0, 0, -0.5], [0.1, h - S.y, 1]);
      k.cylinder(plain(0xb8bcc2, { metalness: 0.8, roughness: 0.25 }), [-0.07, 0.12, -0.62], 0.09, 0.1, 0.05, 24, { rot: [0, 0, Math.PI / 2] });
      for (let i = 0; i < 3; i++) k.box(plain(0xb8bcc2, { metalness: 0.8, roughness: 0.25 }), [-0.08, -0.14, -0.62], [0.03, 0.3, 0.03], { rot: [i * 1.047, 0, 0] });
    }), x0 - 0.05, (S.y + h) / 2, z1);
    this.safeSwing = 0;
  }

  // -------------------------------------------------------------- people ----

  /** What the yard is for: the bus, the boxes, and the marks a better-dressed detective left in the snow. */
  #evidence() {
    const b = this.batch;
    townBus(b, { x: YARD_BUS.x, z: YARD_BUS.z, yaw: YARD_BUS.yaw, dead: true });
    // The hoist chain is already round her.
    for (const z of [-21.4, -23]) b.cable(material('metal'), [[16.3, 5.2, z], [17.6, 3.6, z], [18.5, 3.06, z]], 0.03, 0.1);
    const [cx, cy, cz] = YARD_BUS.camera;
    b.box(plain(0x1a1a1e), [cx + 0.75, cy + 0.5, cz + 0.3], [0.1, 0.09, 0.14]);
    this.recLight = this.env.add({ pos: [cx + 0.82, cy + 0.5, cz + 0.36], color: PALETTE.crimson, intensity: 1.4, range: 2.4, stealth: 0, glow: 0.16, flicker: 0.6 });

    const E = ESCROW;
    const pallet = material('wood');
    b.span(pallet, [E.x0, 0, E.z0], [E.x1, 0.12, E.z1], { scale: 1 });
    const card = material('paper', { color: 0xa8875a });
    for (const [x, z, h, yaw] of [[-9.9, 12.2, 0.42, 0.06], [-9.15, 12.25, 0.42, -0.05], [-8.4, 12.2, 0.5, 0.03]]) {
      b.box(card, [x, 0.12 + h / 2, z], [0.66, h, 0.72], { rot: [0, yaw, 0], scale: 0.8 });
      b.box(signMaterial(['FIRST ANTHRACITE', 'ESCROW'], 'cream', 2.4), [x, 0.12 + h * 0.55, z + 0.366], [0.46, 0.19, 0.008], { fit: true, rot: [0, yaw, 0] });
    }
    for (const [x, z, a] of [[-9.95, 12.18, 0.3], [-9.2, 12.3, -0.4], [-9.0, 12.02, 1.1]]) b.box(art('foreclosure'), [x, 0.552, z], [0.22, 0.3, 0.008], { fit: true, rot: [-Math.PI / 2, 0, a] });
    // A lantern Novak pushed under the wire so somebody would look.
    const lantern = this.env.add({ pos: [-8, 0.95, 12.95], color: PALETTE.amber, intensity: 7, range: 7, stealth: 1.5, glow: 0.45, flicker: 0.2 });
    b.cylinder(material('rust'), [-8, 0.72, 12.95], 0.09, 0.1, 0.05, 14);
    this.glowBox(lantern, [-8, 0.84, 12.95], [0.1, 0.18, 0.1], 0xffc070, 0x2a1a0c);
    b.cylinder(material('rust'), [-8, 0.96, 12.95], 0.05, 0.09, 0.06, 14);
    b.box(material('crate'), [-8, 0.35, 12.95], [0.34, 0.7, 0.3], { scale: 1 });

    // Two narrow wheel tracks, in and out, and the patch the engine kept warm.
    const wet = plain(0x120e0b, { roughness: 0.45 });
    for (const s of [-0.62, 0.62]) for (let i = 0; i < 9; i++) b.box(wet, [COUPE.x - 2.2 - i * 0.85, 0.012, COUPE.z + s - (i * i) * 0.035], [0.88, 0.012, 0.15], { rot: [0, -Math.atan((0.07 * i) / 0.85), 0] });
    for (const [dx, r] of [[0.2, 0.62], [1, 0.5]]) b.cylinder(wet, [COUPE.x + dx, 0.011, COUPE.z], r, r, 0.01, 28);
    b.cylinder(plain(0xe6dcc0, { roughness: 0.5 }), [COUPE.x - 0.2, 0.022, COUPE.z - 1.1], 0.018, 0.018, 0.01, 14);

    const K = CRIB;
    b.box(signMaterial(['TOOL CRIB', 'KEEP OUT'], 'yellow', 2.4), [(K.door[0] + K.door[1]) / 2, 2.3, K.z1 + 0.02], [0.9, 0.3, 0.02], { fit: true });
    b.box(material('snow'), [(K.x0 + K.x1) / 2, K.h + 0.15, (K.z0 + K.z1) / 2], [K.x1 - K.x0, 0.1, K.z1 - K.z0]);
    for (let i = 0; i < 6; i++) b.box(material('metal'), [31 + i * 0.42, 1.55, K.z0 + 0.15], [0.05, 0.34 + (i % 3) * 0.08, 0.03], { rot: [0, 0, 0.1 * ((i % 2) - 0.5)] });
    this.bulb(32.2, 2.05, -12, { zone: 'crib', intensity: 9, range: 6, wire: 0.4, stealth: 2, flicker: 0.15 });
  }

  /** O'Connell, on the phone, once Novak has said his piece. */
  #cover(dt) {
    const { phone } = this.game;
    if (!this.miles.briefed || this.miles.busy || this.covered || phone.state !== 'idle' || this.puzzle.boss !== 'waiting') return;
    this.coverIn = (this.coverIn ?? 5) - dt;
    if (this.coverIn > 0) return;
    this.covered = true;
    phone.ring(JESS_COVER, {
      ring: () => this.game.emitNoise(NOISE.phone, this.player.eyePosition()),
      missed: () => this.say('phone_busy'),
      cut: () => this.say('phone_busy'),
    }, "Jess O'Connell");
  }

  onBreak(id) {
    if (id === 'yard_shed') this.say('yard_shed_open');
  }

  #people() {
    const { miles: m, drivers: d } = YARD;
    this.miles = new Contact(this.scene, {
      person: { ...m, pose: 'clutch', base: { lean: 0.12 } }, who: 'miles', briefing: MILES_BRIEFING,
      asides: [...callbacksFor('towyard', 'miles', (flag) => this.game.kept(flag)), ...MILES_ASIDES],
      onBriefed: () => {
        this.puzzle.briefed = true;
        this.game.refreshNotepad();
      },
    });
    this.drivers = new Conversation(this.scene, {
      people: { dale: { x: d.x - 0.8, y: d.y, z: d.z, yaw: 0.7, pose: 'warm' }, ronnie: { x: d.x + 0.75, y: d.y, z: d.z, yaw: -0.7 } }, loop: TOW_ARGUMENT, reaction: TOW_GUNSHOT,
    });
    this.talkers.push(this.miles, this.drivers);
  }

  #sal() {
    const { audio } = this;
    this.sal = new SalBrain(this.world, SAL_NAV, YARD.salStart, {
      bark: (kind) => this.#salBark(kind),
      telegraph: () => audio.playAt('barrels_close', this.salBody.muzzle(), { volume: 1, ref: 4, reverb: 0.5 }),
      reload: () => audio.playAt('barrels_break', this.salBody.muzzle(), { volume: 0.9, ref: 3.5, reverb: 0.5 }),
      step: (surface, p) => audio.playAt(`step_${surface}_${Math.floor(Math.random() * 4)}`, [p.x, p.y + 0.1, p.z], { volume: 0.9, rate: 0.8, ref: 3, reverb: 0.4 }),
      blast: ({ damage, clear }) => {
        const muzzle = this.salBody.muzzle();
        audio.playAt('shot_shotgun', muzzle, { volume: 1.2, ref: 7, reverb: 0.8 });
        this.env.flash(muzzle, 0xffb860, 130);
        this.puff(muzzle, { color: 0xb8b0a2, size: 1.3, life: 0.9, rise: 0.4, opacity: 0.5 });
        if (clear && damage < 20) audio.play('bullet_by', { volume: 0.4 });
        this.game.hurt(damage);
      },
      down: () => this.handle(this.puzzle.defeatBoss()),
    });
    this.salBody = new SalBody(this.scene, this.sal);
    // Howard, seen from outside, for the length of one conversation.
    this.howard = castMember('howard');
    this.howard.root.visible = false;
    this.scene.add(this.howard.root);
  }

  #salBark(kind) {
    const lines = SAL_BARKS[kind];
    const { x, y, z } = this.sal.pos;
    this.speakAt([x, y + 1.75, z], VOICES.sal.name, lines[Math.floor(Math.random() * lines.length)], VOICES.sal.color, VOICES.sal.pitch);
  }

  #cutscene() {
    const { x: sx, z: sz } = YARD.salStart;
    const { x, y, z } = this.player.pos;
    const h = this.howard.root;
    h.position.set(x, y, z);
    h.rotation.y = Math.atan2(sx - x, sz - z);
    h.visible = true;
    this.sal.yaw = Math.atan2(x - sx, z - sz);
    const eye = [x, y + 1.6, z];
    const toSal = Math.atan2(x - sx, z - sz);
    const [dx, dz] = [Math.sin(toSal), Math.cos(toSal)];
    this.game.playScene({
      lines: SAL_CUTSCENE,
      shots: {
        sal: { from: [sx + dx * 1.55 + dz * 0.6, 1.28, sz + dz * 1.55 - dx * 0.6], to: [sx, 1.62, sz], drift: [-dx * 0.05, 0.02, -dz * 0.05] },
        howard: { from: [x - dx * 2.3 - dz * 0.7, y + 1.25, z - dz * 2.3 + dx * 0.7], to: [x, y + 1.5, z], drift: [dx * 0.04, 0, dz * 0.04] },
      },
      mouths: { sal: () => [sx, 1.75, sz], howard: () => eye },
      onLine: (who) => {
        this.salBody.talking = who === 'sal';
        this.howardTalking = who === 'howard';
      },
    }, () => {
      this.howard.root.visible = false;
      this.player.yaw = Math.atan2(-(sx - x), -(sz - z));
      this.handle(this.puzzle.beginFight());
    });
  }

  // --------------------------------------------------------------- hands ----

  #interactables() {
    const { puzzle: p, walking } = this;
    const add = (id, area, use, extra = {}) => this.items.push({ id, kind: 'use', ...area, enabled: walking, use, ...extra });
    const look = (id, area, key, extra) => add(id, area, () => this.say(key), extra);
    const Y = YARD;
    add('miles', box(Y.miles.x, 1.2, Y.miles.z, 0.7, 1.4, 0.7), () => this.miles.talk(), { enabled: () => walking() && !this.miles.busy, reach: 2.8 });
    const { door, camera } = YARD_BUS;
    look('yard_bus', box(YARD_BUS.x, 1.3, YARD_BUS.z + 1, 2.44, 1.8, 7.4), 'yard_bus', { through: ['bus17'] });
    add('dashcam', box(door.x - 0.1, 1.5, door.z - 0.4, 0.5, 1.7, 2), () => {
      if (!this.sawCamera) {
        this.sawCamera = true;
        this.say('dashcam');
        return;
      }
      this.hasDashcam = true;
      this.recLight.power = 0;
      this.audio.play('pickup', { volume: 0.5 });
      this.audio.playAt('tape_click', camera, { volume: 0.4 });
      // He told Luther he would. It is by the door, where Luther said.
      this.say(this.game.kept('luther_hook') ? 'dashcam_hook' : 'dashcam_done');
      this.game.refreshNotepad();
    }, { through: ['bus17'], enabled: () => walking() && !this.hasDashcam });
    look('escrow', { min: [ESCROW.x0, 0.1, ESCROW.z0], max: [ESCROW.x1 - 0.95, 0.75, ESCROW.z1] }, 'escrow', { through: ['escrow'] });
    add('coupe_tracks', box(COUPE.x, 0.1, COUPE.z - 0.4, 2.2, 0.3, 2), () => {
      this.say('coupe_tracks');
      this.game.clue('harlan_coupe');
    }, { reach: 2.6 });
    look('yard_shed', box((CRIB.door[0] + CRIB.door[1]) / 2, 1.1, CRIB.z1, 1.1, 2, 0.3), 'yard_shed', { through: ['yard_shed'], enabled: () => walking() && this.breakables.has('yard_shed') });
    look('junction', box(Y.junction.x, Y.junction.y, Y.junction.z, 0.6, 0.8, 0.3), 'junction', { reach: 2.6, enabled: () => walking() && p.junction === 'live' });
    look('gate', { min: [-1, 0.8, 13.9], max: [1, 1.8, 14.2] }, 'gate_yard');
    look('sign', box(-2.1, 1.85, 14.06, 2.2, 1.1, 0.1), 'sign_impound', { reach: 2.6 });
    look('soda', box(Y.soda.x, 1, Y.soda.z + 0.4, 0.86, 1.6, 0.1), 'soda');
    look('workbench', { min: [22.7, 1.3, 3.3], max: [25.5, 2.5, 3.42] }, 'workbench', { reach: 2.6 });
    add('lift_switch', box(Y.liftSwitch.x, Y.liftSwitch.y, Y.liftSwitch.z + 0.04, 0.36, 0.5, 0.2), () => this.handle(p.useLift()));
    look('lift_car', { min: [19.6, 0.1, Y.lift.z0], max: [21.8, 1.4, Y.lift.z1] }, 'lift_low', { through: ['lift_low'], reach: 1.7, enabled: () => walking() && p.lift === 0 && !p.lifting });
    look('barn_doors', { min: [-2.4, 0.4, -14.1], max: [2.4, 2.6, -13.9] }, 'barn_doors', { through: ['barn_doors'] });
    look('ladder', box(-15.2, 2.9, -23.9, 0.4, 2.2, 1.4), 'ladder_high', { reach: 3, enabled: () => walking() && p.ladder === 'raised' });
    add('office_door', { min: [Y.office.x0, 0.1, Y.officeDoor.z0], max: [Y.office.x0 + 0.15, 2.1, Y.officeDoor.z1] }, () => this.#tryOffice(), { through: ['office_door'], enabled: () => walking() && !this.officeOpen });
    add('safe', { min: [Y.safe.x - 0.56, 0.1, Y.safe.z - 0.5], max: [Y.safe.x - 0.4, 1.15, Y.safe.z + 0.5] }, () => this.handle(p.openSafe()), { through: ['safe'], enabled: () => walking() && p.safe === 'locked' });
  }

  #tryOffice() {
    const at = [YARD.office.x0, 1.1, -17];
    if (this.puzzle.boss !== 'down') {
      this.audio.playAt('latch_rattle', at, { volume: 0.5 });
      this.say('office_locked');
      return;
    }
    this.officeOpen = true;
    this.world.setEnabled('office_door', false);
    this.audio.playAt('gate_unlock', at, { volume: 0.4, rate: 1.4 });
    this.say('office_open');
  }

  onEvent(e) {
    const { audio, game } = this;
    const Y = YARD;
    const j = [Y.junction.x, Y.junction.y, Y.junction.z];
    switch (e) {
      case 'junction_out': {
        audio.playAt('bulb_pop', j, { volume: 1, ref: 4, rate: 0.6 });
        this.junctionHum.stop();
        // The man in the garage hates that box. It goes quiet and out he comes to kick it.
        const guard = this.guards.find((g) => g.brain.config.id === 'garage').brain;
        guard.hearNoise({ radius: 160, pos: [j[0], 1.4, j[2] + 1], linger: 16 });
        break;
      }
      case 'lift_start':
        this.liftSound = audio.loopAt('lift_loop', [Y.lift.x, 1.4, 9.7], { volume: 0.8, ref: 2, rolloff: 1.5 });
        game.emitNoise(NOISE.lift, [Y.lift.x, 1, 9.7]);
        break;
      case 'lift_up':
        this.liftSound.stop();
        audio.playAt('breaker_clunk', [Y.lift.x, 1.9, 9.7], { volume: 0.5 });
        this.world.setEnabled('lift_low', false);
        this.world.setEnabled('lift_high', true);
        break;
      case 'ladder_down':
        audio.playAt('lock_break', [Y.ladderLock.x, Y.ladderLock.y, Y.ladderLock.z], { volume: 1, reverb: 0.5 });
        audio.playAt('ladder_drop', [Y.ladder.x, 1, Y.ladder.z], { volume: 1, ref: 4, reverb: 0.5 });
        this.player.ladders.find((l) => l.id === 'counterweight').enabled = true;
        game.emitNoise(NOISE.ladder_drop, [Y.ladder.x, 1, Y.ladder.z]);
        break;
      case 'boss_cutscene':
        this.checkpoint = LOFT_START;
        this.#cutscene();
        break;
      case 'boss_fight':
        for (const f of this.worklights) f.blown = 0;
        this.sal.reset();
        this.sal.begin();
        this.music?.stop(0.1);
        this.music = audio.play('fight_loop', { volume: 0.34, loop: true });
        break;
      case 'sal_down':
        this.music?.stop(1.6);
        this.crusherSound.stop();
        this.checkpoint = { x: 8, y: 0.02, z: -17, yaw: -Math.PI / 2 };
        break;
      case 'safe':
        audio.playAt('safe_open', [Y.safe.x, 0.7, Y.safe.z], { volume: 1 });
        this.closing = 4.4;
        break;
      default:
    }
  }

  onShot(eye, dir, reach) {
    const K = YARD.ladderLock;
    const lock = box(K.x, K.y - 0.04, K.z, 0.3, 0.42, 0.36);
    if (this.puzzle.ladder !== 'raised' || rayBox(eye, dir, lock.min, lock.max) > reach) return false;
    this.puff([K.x - 0.1, K.y, K.z], { name: 'spark', color: 0xffc070, size: 0.6, life: 0.2, rise: 0, opacity: 1 });
    this.handle(this.puzzle.shootLadderLock(this.game.slot === 3 ? 2 : this.game.gun.version));
    return true;
  }

  onPulse(dark, eye, dir) {
    if (dark.includes(this.junction)) this.handle(this.puzzle.blowJunction());
    if (this.puzzle.boss !== 'fight') return;
    const { pos } = this.sal;
    if (dark.some((f) => this.worklights.includes(f) && Math.hypot(f.pos[0] - pos.x, f.pos[2] - pos.z) < LIGHT_REACH)) {
      this.sal.stun();
      return;
    }
    // Straight in the face still counts, just not for long.
    const d = this.sal.eye.map((v, i) => v - eye[i]);
    const len = Math.hypot(...d);
    if (len < 12 && (d[0] * dir[0] + d[1] * dir[1] + d[2] * dir[2]) / len > 0.8 && this.world.lineOfSight(eye, this.sal.eye)) this.sal.stun(1.5);
  }

  onRespawn() {
    this.handle(this.puzzle.retryFight());
  }

  targets() {
    const list = super.targets();
    if (this.puzzle.boss === 'fight') list.push({
        bounds: this.sal.bounds, headBounds: this.sal.headBounds, hit: (damage) => this.sal.takeHit(damage), stagger: () => this.sal.stun(STAGGER.sal, { quiet: true }),
        // Two hundred and sixty pounds. He does not go anywhere, but he does stop.
        shove: () => this.sal.stun(1.2, { quiet: true }),
        disarm: () => this.sal.stun(0.8, { quiet: true }),
      });
    return list;
  }

  /** Once it is just the two of them, nobody outside wants to know. */
  hearNoise(noise) {
    return this.puzzle.boss === 'waiting' ? super.hearNoise(noise) : 0;
  }

  notes() {
    const p = this.puzzle;
    return { carrying: [...(p.safe === 'open' ? ['a charm bracelet', 'a letter'] : ['a fleet manifest']), ...(this.hasDashcam ? ["Bus 17's camera tape", ...(this.game.kept('luther_hook') ? ["Luther's brass hook"] : [])] : [])], slip: p.briefed ? NOTES.towyard : NOTES.cipher };
  }

  // --------------------------------------------------------------- frame ----

  simulate(dt, light) {
    const { puzzle: p, player } = this;
    const { x, y, z } = player.pos;
    this.#cover(dt);
    const events = p.update(dt);
    if (events.length) this.handle(events);
    if (!p.inYard && x > 19.6 && x < 21.8 && y < -0.9 && z < 6.4) this.handle(p.enterYard());
    if (!this.surfaced && p.boss === 'waiting' && p.inYard && z < -3.2 && y > -0.2) {
      this.surfaced = true;
      this.checkpoint = { x: 20.7, y: 0, z: -4.2, yaw: 0.9 };
    }
    if (p.boss === 'waiting') {
      const B = YARD.barnTrigger;
      if (!this.lofted && y > 4 && x < -15) {
        this.lofted = true;
        this.say('loft');
      }
      if (x > B.x0 + 0.5 && x < B.x1 && z > B.z0 && z < B.z1) {
        this.handle(p.enterBarn());
        return;
      }
    }
    if (p.boss === 'fight') this.sal.update(dt, { pos: player.pos, head: player.eyePosition(), light });
    else super.simulate(dt, light);
    if (this.closing > 0) {
      this.closing -= dt;
      if (this.closing <= 0) this.game.endChapter();
    }
  }

  update(dt) {
    super.update(dt);
    const { puzzle: p, audio } = this;
    this.salBody.update(dt, this.game.camera);
    this.cloves = (this.cloves ?? 0) - dt;
    if (this.cloves <= 0 && Math.hypot(this.player.pos.x - COUPE.x, this.player.pos.z - COUPE.z) < 14) {
      this.cloves = 1.1;
      this.puff([COUPE.x + Math.random() * 1.4, 1.1, COUPE.z + Math.random()], { color: 0xc9a08c, size: 1.1, life: 2.8, rise: 0.2, opacity: 0.15 });
    }
    if (this.howard.root.visible) {
      poseIdle(this.howard, dt);
      poseTalk(this.howard, this.howardTalking, 'small', dt);
    }
    const k = p.lift * p.lift * (3 - 2 * p.lift);
    this.lift.position.y = 0.02 + YARD.lift.up * k + (p.lifting ? Math.sin(this.time * 50) * 0.003 : 0);

    // Lock falls, chain runs, ladder comes down like a verdict.
    if (p.ladder === 'lowered') {
      this.lockFall = Math.min(1, this.lockFall + dt * 1.6);
      this.padlock.position.y = Math.max(0.1, YARD.ladderLock.y - 5 * this.lockFall ** 2);
      this.padlock.rotation.x = this.lockFall * 6;
      this.drop = Math.min(1, this.drop + dt * 2.2);
    }
    const fall = this.drop ** 2;
    this.ladder.position.y = YARD.ladder.raised * (1 - fall);
    this.counterweight.position.y = 2.7 + 3.4 * fall;
    this.weightChain.scale.y = 5 - 3.4 * fall;
    this.weightChain.position.y = this.counterweight.position.y + 0.3 + this.weightChain.scale.y / 2;

    const cycle = p.boss === 'down' ? 1 : (Math.sin(this.time * 0.7) + 1) / 2;
    this.ram.position.y = ease(this.ram.position.y, 1.44 + 0.96 * cycle, dt, 3);
    this.officeSwing = ease(this.officeSwing, this.officeOpen ? 1 : 0, dt, 4);
    this.officeDoor.rotation.y = 1.8 * this.officeSwing;
    this.safeSwing = ease(this.safeSwing, p.safe === 'open' ? 1 : 0, dt, 2);
    this.safeDoor.rotation.y = 1.9 * this.safeSwing;

    // A worklight coming back on is the sound of running out of time.
    const lit = this.worklights.filter((f) => f.blown <= 0).length;
    if (lit > (this.litBefore ?? lit) && p.boss === 'fight') {
      audio.playAt('relight', [0, 6, -24], { volume: 0.6, ref: 5 });
      if (lit === this.worklights.length && this.sal.state !== 'blind') this.#salBark('relight');
    }
    this.litBefore = lit;
  }
}
