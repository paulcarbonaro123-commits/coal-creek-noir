// Three people at the school who look guilty, and what each of them is really hiding.
// Look at the thing, talk to the person, read the paper: vault/05_Red_Herrings/Red_Herring_Web.md
import * as THREE from 'three';
import { ANNEX, FILM_CLUB, LOCKERS, WALT } from '../../data/depot.js';
import { HUTCH_ASIDES, HUTCH_DOOR, MERCER_CONFRONT, WALT_ASIDES, WALT_CONFRONT, WALT_GREETING } from '../../data/dialogue.js';
import { PALETTE } from '../../data/rituals.js';
import { art, Display, glowText, signMaterial } from '../engine/signage.js';
import { material, plain } from '../engine/textures.js';
import { assembly } from '../world/geometry.js';
import { NOISE } from '../world/noise.js';
import { Contact, Unseen } from '../world/people.js';
import { box, ease } from './level.js';

const F = ANNEX.floor;
const C = FILM_CLUB;
const HUTCH_AT = LOCKERS.z0 + LOCKERS.w * (LOCKERS.hutch + 0.5);
const GYM = [ANNEX.gym, 1.2, 4];
const WALT_EVIDENCE = ['walt_cot', 'walt_jars', 'walt_still'];

/** One felt feather, off a bird that was never real. */
function feather(b, [x, y, z], yaw, pitch = 0) {
  const g = new THREE.SphereGeometry(1, 8, 6);
  g.scale(0.075, 0.006, 0.02);
  g.rotateZ(pitch);
  g.rotateY(yaw);
  g.translate(x, y, z);
  b.add(g, plain(0xd8b02e, { roughness: 0.95 }));
}

/** The drum by the bus stop, with the thing Devin saw going into it. */
export function trashDrum(b, { x, z }, y) {
  const steel = material('painted_steel', { color: 0x40504a });
  b.cylinder(steel, [x, y + 0.43, z], 0.29, 0.28, 0.86, 22, { open: true });
  for (const h of [0.04, 0.3, 0.58, 0.85]) b.cylinder(material('rust'), [x, y + h, z], 0.302, 0.302, 0.035, 22, { open: true });
  b.cylinder(plain(0x121214, { roughness: 0.4 }), [x, y + 0.7, z], 0.275, 0.24, 0.1, 18);
  // Two tied bags, and most of a canary's wing pushed down between them.
  const lump = (mat, at, size, yaw) => {
    const g = new THREE.SphereGeometry(1, 12, 9);
    const p = g.attributes.position;
    for (let i = 0; i < p.count; i++) {
      const [vx, vy, vz] = [p.getX(i), p.getY(i), p.getZ(i)];
      const crease = 1 + 0.09 * Math.sin(vx * 7 + vz * 4) * Math.cos(vy * 6 - vz * 3);
      p.setXYZ(i, vx * crease, vy * crease, vz * crease);
    }
    g.computeVertexNormals();
    g.scale(...size);
    g.rotateY(yaw);
    g.translate(...at);
    b.add(g, mat);
  };
  const bag = plain(0x1b1d20, { roughness: 0.45 });
  lump(bag, [x - 0.1, y + 0.76, z + 0.07], [0.15, 0.1, 0.14], 0.6);
  lump(bag, [x + 0.1, y + 0.74, z + 0.1], [0.12, 0.09, 0.12], 2.2);
  lump(material('cloth', { color: 0xc29a26 }), [x + 0.05, y + 0.78, z - 0.09], [0.17, 0.08, 0.12], -0.4);
  const strewn = [[-0.03, -0.17, 0.3], [0.14, -0.12, 1.1], [0.07, -0.02, 2.7], [-0.12, -0.05, 0.9], [0.18, 0.02, 1.9], [-0.05, 0.12, 2.3]];
  for (const [i, [dx, dz, yaw]] of strewn.entries()) feather(b, [x + dx, y + 0.865 + (i % 2) * 0.012, z + dz], yaw, 0.12 * (i % 3));
  feather(b, [x + 0.42, y + 0.012, z + 0.24], 0.5);
  feather(b, [x + 0.3, y + 0.012, z + 0.44], 2.1);
}

export class RedHerrings {
  constructor(level) {
    this.level = level;
    this.key = false; // the darkroom's, out of the film can
    this.open = false;
    this.swing = 0;
    this.queue = [];
  }

  get board() {
    return this.level.game.board;
  }

  after(seconds, fn) {
    this.queue.push({ left: seconds, fn });
  }

  build() {
    this.#lockers();
    this.#avCloset();
    this.#darkroom();
    this.#boilerSide();
    this.#people();
  }

  // -------------------------------------------------------------- lobby ----

  /** Six lockers from the old gym. One has been hit in the same place for four years. */
  #lockers() {
    const { level } = this;
    const b = level.batch;
    const { x0, x1, z0, z1, w, h, hutch } = LOCKERS;
    const skin = material('painted_steel', { color: 0x86b5a0 });
    const dark = plain(0x0d100f, { roughness: 0.9 });
    const steel = material('metal');
    const cell = [z0 + w * hutch, z0 + w * (hutch + 1)];
    for (const [a, c] of [[z0, cell[0]], [cell[1], z1]]) b.span(skin, [x0, F, a], [x1 - 0.02, F + h, c], { scale: 1.4 });
    b.span(dark, [x0, F, cell[0]], [x0 + 0.03, F + h, cell[1]]);
    for (const [y0, y1] of [[0, 0.1], [h - 0.05, h], [h - 0.42, h - 0.39]]) b.span(skin, [x0, F + y0, cell[0]], [x1 - 0.02, F + y1, cell[1]]);
    b.span(material('snow', { color: 0x9a968c }), [x0, F + h, z0], [x1 - 0.02, F + h + 0.02, z1], { scale: 2 }); // dust, by the look of it
    const door = (d, y, z, dent) => {
      d.box(skin, [0.012, h / 2, z], [0.024, h - 0.07, w - 0.02], { scale: 1.4 });
      for (let i = 0; i < 4; i++) for (const v of [h - 0.22, 0.28]) d.box(dark, [0.026, v - i * 0.035, z], [0.006, 0.012, w * 0.5]);
      d.box(steel, [0.036, h * 0.52, z + w * 0.34], [0.03, 0.1, 0.035]);
      if (!dent) return;
      for (const [r, x, c] of [[0.115, 0.018, 0x2f5145], [0.07, 0.021, 0x24403a], [0.03, 0.024, 0x8a8f8c]]) d.cylinder(plain(c, { metalness: 0.4, roughness: 0.6 }), [x + 0.004, h * 0.72, z - 0.02], r, r, 0.008, 18, { rot: [0, 0, Math.PI / 2] });
    };
    for (let i = 0; i < 6; i++) if (i !== hutch) b.at([x1 - 0.02, F, z0 + w * (i + 0.5)], 0, (d) => door(d, 0, 0, false));
    // His. It does not close any more.
    this.locker = level.put(assembly((d) => {
      door(d, 0, w / 2, true);
      d.box(art('locker_notes'), [-0.004, h * 0.68, w / 2], [0.006, 0.4, 0.27], { fit: true });
    }), x1 - 0.02, F, cell[0]);
    this.locker.rotation.y = 1.95;
    b.box(material('cloth', { color: 0x1f4a3a }), [x0 + 0.17, F + 1.05, HUTCH_AT], [0.2, 0.75, 0.22]); // jersey
    b.box(signMaterial(['44'], 'cream', 1), [x0 + 0.275, F + 1.15, HUTCH_AT], [0.01, 0.2, 0.18], { fit: true });
    for (let i = 0; i < 12; i++) feather(b, [x0 + 0.12 + (i % 4) * 0.06, F + 0.12 + (i % 3) * 0.02, HUTCH_AT + ((i * 5) % 7 - 3) * 0.035], i * 1.7, (i % 3) * 0.3);
    for (const [fx, fz, yaw] of [[x1 + 0.12, HUTCH_AT + 0.1, 0.4], [x1 + 0.3, HUTCH_AT + 0.32, 1.9], [x1 + 0.22, HUTCH_AT - 0.2, 2.8]]) feather(b, [fx, F + 0.01, fz], yaw);
  }

  // ---------------------------------------------------------- film club ----

  /** The AV closet: a cart, a set nobody signed out, and forty years of reels. */
  #avCloset() {
    const { level } = this;
    const b = level.batch;
    const wood = material('wood_dark');
    const steel = material('metal');
    const [d0, d1] = C.door;
    for (const x of [d0, d1]) b.box(wood, [x, F + 1.13, 4.15], [0.08, 2.3, 0.38]);
    b.box(wood, [(d0 + d1) / 2, 2.4, 4.15], [d1 - d0 + 0.08, 0.08, 0.38]);
    b.box(signMaterial(['A.V. CLOSET', 'FILM CLUB, THURSDAYS'], 'green', 3.4), [(d0 + d1) / 2, 2.64, 3.98], [1.15, 0.33, 0.03], { fit: true });
    level.put(assembly((d) => {
      d.box(material('wood'), [0, 1.1, 0.52], [0.045, 2.18, 1.04], { scale: 1.2 });
      d.box(material('glass_frosted'), [0, 1.6, 0.52], [0.055, 0.6, 0.5], { fit: true });
      d.cylinder(plain(0xb08a3a, { metalness: 0.75, roughness: 0.3 }), [-0.05, 1.02, 0.94], 0.03, 0.03, 0.05, 12, { rot: [0, 0, Math.PI / 2] });
    }), d1 + 0.05, F, 4.32).rotation.y = -0.06;

    // The cart. Every school had this one, and every class cheered when it came in.
    const { x, z, w, d, h } = C.cart;
    const frame = material('painted_steel', { color: 0x30343a });
    for (const sx of [-1, 1]) {
      for (const sz of [-1, 1]) {
        const at = [x + sx * (w / 2 - 0.03), z + sz * (d / 2 - 0.03)];
        b.box(frame, [at[0], F + 0.56, at[1]], [0.035, h - 0.1, 0.035]);
        b.cylinder(plain(0x141416), [at[0], F + 0.05, at[1]], 0.05, 0.05, 0.03, 14, { rot: [Math.PI / 2, 0, 0] });
      }
    }
    for (const y of [0.16, 0.62, h]) b.box(frame, [x, F + y, z], [w, 0.035, d]);
    // The set: a tube has a back on it.
    const top = F + h + 0.02;
    const shell = plain(0x23211f, { roughness: 0.55 });
    b.box(shell, [x, top + 0.29, z - 0.14], [0.72, 0.56, 0.26]);
    b.box(shell, [x, top + 0.29, z + 0.1], [0.54, 0.42, 0.26]);
    b.box(plain(0x0b0b0c, { roughness: 0.3 }), [x - 0.06, top + 0.31, z - 0.275], [0.53, 0.43, 0.012]);
    for (const k of [0, 1, 2]) b.cylinder(steel, [x + 0.29, top + 0.44 - k * 0.09, z - 0.28], 0.022, 0.022, 0.02, 14, { rot: [Math.PI / 2, 0, 0] });
    for (const s of [-1, 1]) b.cylinder(steel, [x + s * 0.12, top + 0.78, z], 0.004, 0.006, 0.5, 6, { rot: [0, 0, s * -0.5] });
    this.screen = new Display(320, 240);
    level.put(new THREE.Mesh(new THREE.PlaneGeometry(0.48, 0.36), this.screen.material), x - 0.06, top + 0.31, z - 0.283).rotation.y = Math.PI;
    b.box(plain(0x18181a, { roughness: 0.4 }), [x, F + 0.7, z - 0.04], [0.44, 0.12, 0.36]);
    b.box(plain(0x2c2c30), [x - 0.07, F + 0.72, z - 0.226], [0.2, 0.035, 0.01]);
    b.box(plain(0x6fe0c0, { emissive: 0x3f9a86, emissiveIntensity: 1.4 }), [x + 0.13, F + 0.7, z - 0.226], [0.08, 0.022, 0.01]);
    // The sleeve it came in, green ink, leaning on the machine.
    b.box(plain(0xd9d2bd, { roughness: 0.9 }), [x + 0.33, F + 0.74, z - 0.12], [0.12, 0.2, 0.03], { rot: [-0.12, 0.2, 0] });
    b.box(art('vhs_label'), [x + 0.33, F + 0.76, z - 0.139], [0.11, 0.07, 0.004], { fit: true, rot: [-0.12, 0.2, 0] });
    b.cable(plain(0x101012), [[x + 0.3, F + 0.6, z + d / 2], [x + 0.6, F + 0.2, 7.36], [x + 0.75, F + 0.32, 7.38]], 0.012, 0.05);
    for (let i = 0; i < 5; i++) b.box(plain([0x1c1b20, 0x26241f, 0x1b2226][i % 3]), [x - 0.28 + i * 0.045, F + 0.28, z], [0.035, 0.2, 0.12]);
    this.glow = level.env.add({ pos: [x, 1.45, z - 0.75], color: PALETTE.verdigris, intensity: 7, range: 5, stealth: 1, zone: 'filmclub', flicker: 0.12 });
    level.audio.loopAt('fluoro_hum', [x, 1.5, z], { volume: 0.12, ref: 1, rolloff: 2 });

    // Shelves: cans, reels, and a projector with a lens cap on.
    const S = C.shelf;
    const tin = plain(0x8d9092, { metalness: 0.65, roughness: 0.35 });
    b.span(wood, [S.x1 - 0.03, F, S.z0], [S.x1, F + 1.9, S.z1], { scale: 1.2 });
    for (const sz of [S.z0, S.z1 - 0.03]) b.span(wood, [S.x0, F, sz], [S.x1, F + 1.9, sz + 0.03], { scale: 1.2 });
    for (const y of [0.1, 0.6, 1.06, 1.5, 1.87]) b.span(wood, [S.x0, F + y, S.z0], [S.x1, F + y + 0.03, S.z1], { scale: 1.2 });
    const mid = (S.x0 + S.x1) / 2;
    for (let i = 0; i < 4; i++) b.cylinder(tin, [mid, F + 0.65 + i * 0.035, S.z0 + 0.24], 0.17, 0.17, 0.03, 24);
    for (let i = 0; i < 7; i++) b.cylinder(tin, [mid, F + 1.71, S.z0 + 0.1 + i * 0.045], 0.15, 0.15, 0.03, 24, { rot: [Math.PI / 2, 0, 0] });
    b.box(plain(0x4a4c46, { roughness: 0.5 }), [mid, F + 0.78, S.z1 - 0.35], [0.24, 0.28, 0.36]);
    b.cylinder(plain(0x141416), [mid - 0.17, F + 0.8, S.z1 - 0.35], 0.04, 0.04, 0.12, 16, { rot: [0, 0, Math.PI / 2] });
    for (const s of [-1, 1]) b.cylinder(tin, [mid, F + 1.02, S.z1 - 0.35 + s * 0.11], 0.1, 0.1, 0.02, 20, { rot: [0, 0, Math.PI / 2] });
    b.box(material('crate'), [mid, F + 0.29, (S.z0 + S.z1) / 2], [0.32, 0.3, 0.6], { fit: true });
    // Reel 2, on edge, so the label faces out.
    b.cylinder(tin, [S.x0 + 0.1, F + 1.27, C.can.z], 0.17, 0.17, 0.045, 28, { rot: [0, 0, Math.PI / 2 + 0.12] });
    b.box(art('film_can'), [S.x0 + 0.072, F + 1.27, C.can.z], [0.006, 0.17, 0.25], { fit: true, rot: [0, 0, 0.12] });
    level.bulb(21.5, 2.85, 5.4, { zone: 'filmclub', intensity: 13, range: 7, wire: 0.45, stealth: 3, flicker: 0.15 });
  }

  /** Red light, a line of wet paper, and a wall that looks like a confession. */
  #darkroom() {
    const { level } = this;
    const b = level.batch;
    const steel = material('metal');
    const { room: R, wall } = C;
    const mid = (wall.z0 + wall.z1) / 2;
    for (const z of [wall.z0, wall.z1]) b.box(material('wood_dark'), [wall.x, F + 1.08, z], [0.24, 2.2, 0.07]);
    b.box(material('wood_dark'), [wall.x, 2.33, mid], [0.24, 0.08, wall.z1 - wall.z0 + 0.1]);
    this.door = level.put(assembly((d) => {
      d.box(material('painted_steel', { color: 0x57221e }), [0, 1.06, 0.49], [0.05, 2.12, 0.98], { scale: 1.4 });
      d.box(signMaterial(['DARKROOM', 'KNOCK FIRST'], 'red', 2), [0.03, 1.55, 0.49], [0.008, 0.26, 0.52], { fit: true });
      d.box(steel, [0.035, 1.02, 0.88], [0.03, 0.2, 0.07]);
      d.cylinder(plain(0xb08a3a, { metalness: 0.75, roughness: 0.3 }), [0.06, 1.0, 0.88], 0.028, 0.028, 0.05, 12, { rot: [0, 0, Math.PI / 2] });
    }), wall.x, F, wall.z0 + 0.01);
    // Working light, over the door outside, and the safelight within.
    const lamp = level.env.add({ pos: [18.75, 2.5, 5.8], color: PALETTE.crimson, intensity: 8, range: 7, stealth: 3, zone: 'filmclub', glow: 0.7 });
    level.glowBox(lamp, [18.75, 2.72, 5.8], [0.22, 0.12, 0.22], 0xff3a2c, 0x2a0806);
    b.box(plain(0x18181a), [18.75, 3.1, 5.8], [0.02, 0.64, 0.02]);
    const sign = level.env.add({ pos: [wall.x + 0.4, 2.5, mid], color: PALETTE.crimson, intensity: 3.5, range: 3.4, stealth: 0, zone: 'filmclub', glow: 0.4 });
    level.glowBox(sign, [wall.x + 0.14, 2.5, mid], [0.06, 0.12, 0.2], 0xff3a2c, 0x2a0806);

    // Counter: enlarger, three trays, tongs, a clock with a red second hand.
    const top = F + 0.92;
    const E = C.enlarger;
    b.box(material('wood'), [E.x, top + 0.02, E.z], [0.46, 0.035, 0.42]);
    b.cylinder(steel, [E.x, top + 0.48, E.z - 0.17], 0.02, 0.02, 0.92, 12);
    b.box(plain(0x202226, { roughness: 0.5 }), [E.x, top + 0.72, E.z - 0.02], [0.17, 0.26, 0.2]);
    b.cylinder(plain(0x101012), [E.x, top + 0.54, E.z], 0.05, 0.075, 0.12, 18);
    b.box(art('office_print'), [E.x, top + 0.043, E.z + 0.02], [0.32, 0.006, 0.26], { fit: true });
    for (let i = 0; i < 3; i++) {
      const tx = R.x0 + 1.18 + i * 0.44;
      b.box(plain([0xc8c4b4, 0x9a2f28, 0xc8c4b4][i], { roughness: 0.5 }), [tx, top + 0.03, 4.6], [0.38, 0.06, 0.44]);
      b.box(plain(0x1a1210, { roughness: 0.08, metalness: 0.2 }), [tx, top + 0.055, 4.6], [0.34, 0.014, 0.4]);
      b.box(steel, [tx + 0.1, top + 0.09, 4.74], [0.02, 0.012, 0.24], { rot: [0.12, 0.5, 0] });
    }
    for (let i = 0; i < 5; i++) b.cylinder(plain([0x4a2c14, 0x2a3a30, 0x5a5a52][i % 3], { roughness: 0.3 }), [R.x0 + 0.24 + i * 0.13, F + 1.72, 4.38], 0.05, 0.05, 0.24, 14);
    b.box(material('wood_dark'), [R.x0 + 0.55, F + 1.58, 4.4], [1, 0.03, 0.2]);

    // Three pictures on the line. Nobody else in the building has them up.
    const L = C.line;
    b.cable(plain(0xc9c2ae), [[R.x0 + 0.02, L.y + 0.02, L.z], [R.x1 - 0.02, L.y + 0.02, L.z]], 0.006, 0.05);
    ['photo_hannah', 'photo_nora', 'photo_tessa'].forEach((name, i) => {
      const x = L.x - 0.6 + i * 0.6;
      b.box(art(name), [x, L.y - 0.25, L.z], [0.34, 0.45, 0.006], { fit: true, rot: [0.04, (i - 1) * 0.08, 0] });
      for (const s of [-1, 1]) b.box(material('wood'), [x + s * 0.12, L.y - 0.01, L.z], [0.018, 0.075, 0.024]);
    });
    b.box(art('tunnel_prints'), [R.x0 + 0.012, 1.62, C.prints.z], [0.012, 0.96, 1.28], { fit: true });
    b.box(art('darkroom_calendar'), [R.x0 + 0.012, 1.62, C.calendar.z], [0.012, 0.5, 0.4], { fit: true });
    b.box(material('wood'), [R.x1 - 0.55, F + 0.62, 6.8], [0.36, 0.04, 0.36]);
    for (const sx of [-1, 1]) for (const sz of [-1, 1]) b.box(steel, [R.x1 - 0.55 + sx * 0.14, F + 0.31, 6.8 + sz * 0.14], [0.025, 0.62, 0.025]);
    // A long lens in an open case.
    b.box(plain(0x2a2420), [R.x1 - 0.55, F + 0.69, 6.8], [0.32, 0.09, 0.24]);
    b.cylinder(plain(0x111113, { roughness: 0.3 }), [R.x1 - 0.55, F + 0.76, 6.8], 0.045, 0.055, 0.28, 18, { rot: [0, 0, Math.PI / 2] });
  }

  // -------------------------------------------------------- boiler room ----

  /** A bed, a shelf of jars, and something under a sheet. */
  #boilerSide() {
    const { level } = this;
    const b = level.batch;
    const steel = material('metal');
    const wood = material('wood_dark');
    const { cot: K, jars: J, still: S, chart } = WALT;
    // Army cot, made the army way.
    for (const x of [K.x0 + 0.05, K.x1 - 0.05]) for (const z of [K.z0 + 0.1, K.z1 - 0.1]) b.box(steel, [x, F + 0.17, z], [0.035, 0.34, 0.035]);
    b.span(steel, [K.x0, F + 0.32, K.z0], [K.x1, F + 0.36, K.z1]);
    b.span(material('sack'), [K.x0 + 0.02, F + 0.36, K.z0 + 0.02], [K.x1 - 0.02, F + 0.48, K.z1 - 0.02], { scale: 1 });
    b.span(material('cloth', { color: 0x4a5a4a }), [K.x0, F + 0.4, K.z0 + 0.5], [K.x1, F + 0.505, K.z1], { scale: 1 });
    b.span(material('cloth', { color: 0xc8c0ac }), [K.x0, F + 0.42, K.z0 + 0.42], [K.x1, F + 0.515, K.z0 + 0.58], { scale: 1 });
    b.box(material('cloth', { color: 0xd2cab6 }), [(K.x0 + K.x1) / 2, F + 0.53, K.z0 + 0.23], [0.52, 0.12, 0.3]);
    for (const s of [-1, 1]) {
      b.profile(material('leather', { color: 0x3a2a1c }), [K.x0 - 0.06, F, K.z1 - 0.3 + s * 0.08], [[-0.13, 0], [0.15, 0], [0.16, 0.06], [0.02, 0.11], [0, 0.22], [-0.12, 0.22]], 0.09, { bevel: 0.012, rot: [0, Math.PI, 0] });
    }
    b.box(material('crate'), [K.x1 - 0.18, F + 0.24, K.z1 + 0.26], [0.34, 0.46, 0.38], { fit: true });
    b.cylinder(steel, [K.x1 - 0.14, F + 0.66, K.z1 + 0.3], 0.05, 0.065, 0.36, 14);
    b.cylinder(plain(0x2f5a48, { roughness: 0.4, side: THREE.DoubleSide }), [K.x1 - 0.14, F + 0.9, K.z1 + 0.3], 0.05, 0.13, 0.13, 20, { open: true });
    b.box(plain(0x6d2a24), [K.x1 - 0.24, F + 0.485, K.z1 + 0.18], [0.13, 0.03, 0.18], { rot: [0, 0.4, 0] });
    const lamp = level.env.add({ pos: [K.x1 - 0.3, F + 0.95, K.z1 + 0.2], color: PALETTE.amber, intensity: 6, range: 4.5, stealth: 1, zone: 'annex', glow: 0.35 });
    level.glowBox(lamp, [K.x1 - 0.14, F + 0.85, K.z1 + 0.3], [0.05, 0.05, 0.05], 0xffc070, 0x2a2014);

    // Mason jars: forty years of what fell out of coats.
    b.span(wood, [J.x1 - 0.03, F, J.z0], [J.x1, F + 1.9, J.z1], { scale: 1.2 });
    for (const z of [J.z0, J.z1 - 0.03]) b.span(wood, [J.x0, F, z], [J.x1, F + 1.9, z + 0.03], { scale: 1.2 });
    const shelves = [0.12, 0.56, 0.98, 1.4];
    for (const y of [...shelves, 1.87]) b.span(wood, [J.x0, F + y, J.z0], [J.x1, F + y + 0.025, J.z1], { scale: 1.2 });
    const glass = plain(0xbcd6cc, { transparent: true, opacity: 0.3, roughness: 0.12, metalness: 0.1, depthWrite: false });
    const odds = [0xb3483c, 0xc9a13a, 0x4a7a8a, 0xd8d0bc, 0x6a4a7a, 0x3f6b5c];
    const jx = (J.x0 + J.x1) / 2 - 0.02;
    shelves.forEach((y, row) => {
      const n = 8;
      for (let i = 0; i < n; i++) {
        const z = J.z0 + 0.12 + (i * (J.z1 - J.z0 - 0.24)) / (n - 1);
        const fresh = row === 2 && i > 4; // the last three
        const base = F + y + 0.025;
        b.cylinder(glass, [jx, base + 0.11, z], 0.066, 0.07, 0.2, 16);
        b.cylinder(plain(fresh ? 0xd8dadc : 0x8a7048, { metalness: 0.7, roughness: fresh ? 0.2 : 0.6 }), [jx, base + 0.225, z], 0.062, 0.062, 0.03, 16);
        b.box(plain(fresh ? 0xefe8d2 : 0xb3a47e), [jx - 0.07, base + 0.1, z], [0.004, 0.055, 0.07]);
        if (fresh) b.box([material('metal'), material('wood'), plain(0x8f1f1c)][i - 5], [jx, base + 0.09, z], [[0.03, 0.12, 0.03], [0.015, 0.17, 0.03], [0.05, 0.02, 0.07]][i - 5], { rot: [0.15, 0, 0.12] });
        else for (let k = 0; k < 4; k++) b.box(plain(odds[(i + k * 2 + row) % 6]), [jx + ((k * 7 + i) % 3 - 1) * 0.02, base + 0.03 + k * 0.028, z + ((k * 5 + i) % 3 - 1) * 0.018], [0.045, 0.02, 0.028], { rot: [k * 0.5, k + i, 0.3] });
      }
    });

    // The sheet, and what it does not quite cover.
    const copper = plain(0xb0683a, { metalness: 0.75, roughness: 0.35 });
    const sheet = material('cloth', { color: 0xbab29c });
    const sx = (S.x0 + S.x1) / 2;
    const sz = (S.z0 + S.z1) / 2;
    b.box(material('crate'), [sx, F + 0.16, sz], [0.62, 0.3, 0.7], { fit: true });
    const drape = new THREE.CylinderGeometry(0.2, 0.42, 0.86, 26, 5);
    const p = drape.attributes.position;
    for (let i = 0; i < p.count; i++) {
      const [x, y, z] = [p.getX(i), p.getY(i), p.getZ(i)];
      const a = Math.atan2(z, x);
      const low = (0.43 - y) / 0.86;
      const k = 1 + 0.11 * low * Math.sin(a * 7) + 0.05 * low * Math.sin(a * 11 + 1);
      p.setXYZ(i, x * k, y + 0.03 * low * Math.sin(a * 5), z * k);
    }
    drape.computeVertexNormals();
    b.add(drape.translate(sx, F + 0.74, sz), sheet);
    b.add(new THREE.SphereGeometry(0.21, 20, 12).scale(1, 0.55, 1).translate(sx, F + 1.16, sz), sheet);
    const coil = [];
    for (let i = 0; i <= 44; i++) coil.push(new THREE.Vector3(sx - 0.33 + Math.cos(i * 0.62) * 0.085, F + 0.36 + i * 0.0125, sz + 0.34 + Math.sin(i * 0.62) * 0.085));
    b.add(new THREE.TubeGeometry(new THREE.CatmullRomCurve3(coil), 150, 0.013, 8), copper);
    b.cable(copper, [[sx - 0.33, F + 0.92, sz + 0.34], [sx - 0.05, F + 1.12, sz + 0.2]], 0.014, 0);
    for (const run of [[[sx, F + 1.2, sz], [sx, 2.52, sz]], [[sx, 2.5, sz - 0.02], [sx, 2.5, ANNEX.riserZ]], [[sx + 0.02, 2.5, ANNEX.riserZ], [29.55, 2.5, ANNEX.riserZ]]]) b.cable(copper, run, 0.018, 0);
    b.cylinder(glass, [sx - 0.33, F + 0.12, sz + 0.34], 0.07, 0.075, 0.22, 16);

    // The chart. Same notch, every night.
    b.box(wood, [chart[0], chart[1], chart[2] + 0.012], [0.62, 0.46, 0.016]);
    b.box(art('pressure_chart'), [chart[0], chart[1], chart[2]], [0.56, 0.4, 0.008], { fit: true });
  }

  #people() {
    const { level } = this;
    const { person } = WALT;
    this.walt = new Contact(level.scene, {
      person: { ...person, y: F, pose: 'idle', base: { hunch: 0.35 } }, who: 'kowalczyk', briefing: WALT_GREETING, asides: WALT_GREETING.map((l) => l.text),
    });
    this.hutch = new Unseen(level.scene, {
      at: [GYM[0], F, 4.6], who: 'hutch', script: HUTCH_DOOR, asides: HUTCH_ASIDES,
      onDone: () => {
        this.slip.visible = true;
        level.audio.playAt('paper_flip', [C.slip.x, 0.2, C.slip.z], { volume: 0.6 });
        level.game.clue('hutch_talk');
        level.game.clue('mercer_hutch');
      },
    });
    level.talkers.push(this.walt, this.hutch);
    this.slip = level.put(assembly((d) => {
      d.box(art('hospital_slip'), [0, 0.006, 0], [0.2, 0.004, 0.27], { fit: true });
      d.cylinder(plain(0xb8661c, { transparent: true, opacity: 0.8, roughness: 0.25 }), [0.03, 0.035, 0.03], 0.026, 0.026, 0.085, 14, { rot: [0, 0.5, Math.PI / 2] });
      d.cylinder(plain(0xe6e2d6), [0.075, 0.035, 0.005], 0.029, 0.029, 0.022, 14, { rot: [0, 0.5, Math.PI / 2] });
    }), C.slip.x, F, C.slip.z);
    this.slip.rotation.y = 0.35;
    this.slip.visible = false;
  }

  // -------------------------------------------------------------- hands ----

  /** `add` and `look` are the level's own ways of making a prop answer to E. */
  interactables(add, look) {
    const { level } = this;
    const { game, audio, walking } = level;
    const clue = (id, key) => () => {
      level.say(key);
      game.clue(id);
    };
    // Lockers, and the doors at the end of the lobby.
    const L = LOCKERS;
    add('hutch_locker', box(L.x1, 1.15, HUTCH_AT, 0.3, 1.9, L.w), () => {
      level.say(this.board.has('hutch_locker') ? 'hutch_locker_again' : 'hutch_locker');
      if (!game.clue('hutch_locker')) return;
      this.after(5.5, () => {
        audio.playAt('latch_rattle', GYM, { volume: 0.55, rate: 0.8, reverb: 0.7 });
        level.say('gym_noise');
      });
    }, { through: ['gym_lockers'] });
    look('lockers', { min: [L.x0, F, L.z0], max: [L.x1 + 0.03, F + L.h, L.z1] }, 'lockers', { through: ['gym_lockers'] });
    look('gym_door', box(ANNEX.gym, 1.25, 3.95, 1.6, 2, 0.16), 'gym_door', { enabled: () => walking() && !this.board.has('hutch_locker') });
    add('gym_voice', box(ANNEX.gym, 1.25, 3.95, 1.6, 2, 0.16), () => this.hutch.talk(), { enabled: () => walking() && this.board.has('hutch_locker') && !this.hutch.busy });
    add('hutch_slip', box(C.slip.x, F + 0.05, C.slip.z, 0.36, 0.16, 0.4), () => {
      level.say('hutch_slip');
      if (game.clue('hutch_slip')) audio.play('paper_flip', { volume: 0.5 });
      this.after(5, () => level.say('hutch_bottle'));
    }, { enabled: () => walking() && this.slip.visible, reach: 2.4 });

    // Film Club.
    const T = C.cart;
    add('vhs', box(T.x, F + T.h + 0.3, T.z - 0.1, 0.76, 0.62, 0.5), () => game.playFootage('v01'), { through: ['av_cart'] });
    look('vhs_label', box(T.x, F + 0.62, T.z - 0.1, T.w, 0.9, T.d), 'vhs_tape', { through: ['av_cart'] });
    add('film_can', box(C.shelf.x0 + 0.08, F + 1.27, C.can.z, 0.24, 0.38, 0.4), () => {
      level.say(this.key ? 'film_can_done' : 'film_can');
      if (this.key) return;
      this.key = true;
      audio.play('pickup', { volume: 0.4, rate: 1.25 });
      game.refreshNotepad();
    }, { through: ['film_shelf'] });
    add('darkroom_door', box(C.wall.x + 0.05, 1.25, (C.wall.z0 + C.wall.z1) / 2, 0.2, 2.1, 0.96), () => this.#darkroomDoor(), { through: ['darkroom_door'], enabled: () => walking() && !this.open });
    add('school_pictures', box(C.line.x, C.line.y - 0.24, C.line.z, 1.7, 0.6, 0.14), clue('mercer_photos', 'school_pictures'), { reach: 2.4 });
    add('tunnel_prints', { min: [C.room.x0, 1.1, C.prints.z - 0.65], max: [C.room.x0 + 0.08, 2.12, C.calendar.z + 0.22] }, clue('mercer_tunnel', 'tunnel_prints'), { reach: 2.4 });
    add('enlarger', box(C.enlarger.x, F + 1.2, C.enlarger.z, 0.5, 0.62, 0.46), () => {
      const cleared = this.board.has('mercer_talk');
      level.say(cleared ? 'enlarger_after' : 'enlarger_before');
      if (cleared) game.clue('mercer_print');
    }, { through: ['dark_counter'], reach: 2.3 });

    // Boiler room.
    const W = WALT;
    const low = (r, h) => ({ min: [r.x0, F, r.z0], max: [r.x1, F + h, r.z1] });
    add('walt_cot', low(W.cot, 0.7), clue('walt_cot', 'walt_cot'), { through: ['walt_cot'], reach: 2.4 });
    add('walt_jars', low(W.jars, 1.9), clue('walt_jars', 'walt_jars'), { through: ['walt_jars'], reach: 2.3 });
    add('walt_still', low(W.still, 1.3), clue('walt_still', 'walt_still'), { through: ['walt_still'], reach: 2.3 });
    add('walt_log', box(...W.chart, 0.62, 0.46, 0.1), () => {
      const cleared = this.board.has('walt_talk');
      level.say(cleared ? 'walt_log' : 'walt_log_before');
      if (cleared) game.clue('walt_log');
    }, { reach: 2.5 });
    add('kowalczyk', box(W.person.x, 1.25, W.person.z, 0.65, 1.6, 0.65), () => this.#askWalt(), { through: ['kowalczyk'], enabled: () => walking() && !this.walt.busy });
  }

  #darkroomDoor() {
    const { level } = this;
    const at = [C.wall.x, 1.1, C.wall.z1 - 0.15];
    if (!this.key) {
      level.say('darkroom_locked');
      level.audio.playAt('latch_rattle', at, { volume: 0.4, rate: 1.3 });
      level.game.emitNoise(NOISE.latch_rattle * 0.4, at);
      return;
    }
    this.open = true;
    level.world.setEnabled('darkroom_door', false);
    level.audio.playAt('hatch_creak', at, { volume: 0.35, rate: 1.6, reverb: 0.3 });
    level.say('darkroom_open');
    level.game.refreshNotepad();
  }

  /** Mercer has one conversation until Howard has seen his walls, and then he has another. */
  askMercer() {
    const { mercer, game } = this.level;
    if (mercer.briefed && !this.board.has('mercer_talk') && this.board.has('mercer_photos', 'mercer_tunnel')) mercer.confront(MERCER_CONFRONT, () => game.clue('mercer_talk'));
    else mercer.talk();
  }

  #askWalt() {
    const { walt, level } = this;
    if (this.board.has('walt_talk') || !this.board.has(...WALT_EVIDENCE)) {
      walt.talk();
      return;
    }
    walt.confront(WALT_CONFRONT, () => {
      walt.asides = WALT_ASIDES;
      walt.aside = 0;
      level.game.clue('walt_talk');
    });
  }

  // -------------------------------------------------------------- frame ----

  notes() {
    return this.key && !this.open ? ['a key out of a film can'] : [];
  }

  update(dt) {
    for (const q of this.queue) q.left -= dt;
    const due = this.queue.filter((q) => q.left <= 0);
    if (due.length) {
      this.queue = this.queue.filter((q) => q.left > 0);
      for (const q of due) q.fn();
    }
    this.swing = ease(this.swing, this.open ? 1 : 0, dt, 2.6);
    this.door.rotation.y = -1.75 * this.swing;
    this.#drawScreen();
  }

  /** The set is on, and has been for a while: the machine is waiting at the head of a tape. */
  #drawScreen() {
    const { time } = this.level;
    const on = Math.floor(time * 1.2) % 2;
    this.screen.draw(`${on}${Math.floor(time * 6) % 5}`, (g, w, h) => {
      g.fillStyle = '#173f63';
      g.fillRect(0, 0, w, h);
      g.fillStyle = 'rgb(255 255 255 / 0.07)';
      g.fillRect(0, (Math.floor(time * 6) % 5) * 52, w, 14);
      if (on) glowText(g, 'STOP \u25a0', 24, 42, 30, '#dff2ec');
      glowText(g, 'DEC 25', 24, h - 40, 26, '#dff2ec');
      g.shadowBlur = 0;
      g.fillStyle = 'rgb(0 0 0 / 0.22)';
      for (let y = 0; y < h; y += 4) g.fillRect(0, y, w, 2);
    });
  }
}
