// Hands and boots. The timing is pure, so the tests can run it; the leg and the fists are drawn over the
// world in the same scene as the gun.
import * as THREE from 'three';
import { MELEE } from '../../data/weapons.js';
import { material, plain } from '../engine/textures.js';
import { boxGeometry } from '../world/geometry.js';

/** One kick or one hook at a time: wind-up, a single instant when it lands, follow-through, then a breath. */
export class MeleeClock {
  constructor() {
    this.kind = null;
    this.time = 0;
    this.rest = 0;
  }

  get busy() {
    return this.kind !== null;
  }

  /** 0..1 through the move, or 0 when nothing is happening. */
  get progress() {
    return this.kind ? this.time / MELEE[this.kind].length : 0;
  }

  start(kind) {
    if (this.kind || this.rest > 0) return false;
    this.kind = kind;
    this.time = 0;
    return true;
  }

  cancel() {
    this.kind = null;
    this.rest = 0;
  }

  /** Returns the kind of move on the frame it connects, and null on every other frame. */
  update(dt) {
    this.rest = Math.max(0, this.rest - dt);
    if (!this.kind) return null;
    const { kind } = this;
    const m = MELEE[kind];
    const before = this.time;
    this.time += dt;
    if (this.time >= m.length) {
      this.kind = null;
      this.rest = m.cooldown - m.length;
    }
    return before < m.strike && this.time >= m.strike ? kind : null;
  }
}

/** Who is close enough and in front: the nearest target inside `reach` and `width` of where Howard faces. */
export function inReach({ reach, width }, pos, dir, targets) {
  const flat = Math.hypot(dir[0], dir[2]) || 1;
  const [fx, fz] = [dir[0] / flat, dir[2] / flat];
  let best = null;
  for (const t of targets) {
    const x = (t.bounds.min[0] + t.bounds.max[0]) / 2 - pos.x;
    const z = (t.bounds.min[2] + t.bounds.max[2]) / 2 - pos.z;
    const ahead = x * fx + z * fz;
    const aside = Math.abs(x * fz - z * fx);
    if (ahead <= 0 || ahead > reach || aside > width || Math.abs(t.bounds.min[1] - pos.y) > 1.2) continue;
    if (!best || ahead < best.ahead) best = { target: t, ahead, push: { x: fx, z: fz } };
  }
  return best;
}

function maker(root) {
  return (geometry, mat, pos, rot = [0, 0, 0], scale = [1, 1, 1], parent = root) => {
    const m = new THREE.Mesh(geometry, mat);
    m.position.set(...pos);
    m.rotation.set(...rot);
    m.scale.set(...scale);
    parent.add(m);
    return m;
  };
}

/** Howard's right boot and trouser leg. The sole faces -z and the knee is behind it. */
export function buildBoot() {
  const root = new THREE.Group();
  const put = maker(root);
  const hide = material('leather', { color: 0x4a3324 });
  const rubber = plain(0x15130f, { roughness: 0.95 });
  const cloth = material('cloth', { color: 0x3a3a40 });
  const plate = material('gunmetal');
  // Foot, stood on its heel so the sole is what the other man sees.
  put(new THREE.CapsuleGeometry(0.048, 0.15, 8, 18), hide, [0, 0.055, 0], [0, 0, 0], [1, 1, 0.82]);
  put(new THREE.SphereGeometry(0.052, 18, 14), hide, [0, -0.045, 0.022], [0, 0, 0], [0.95, 0.9, 1.05]);
  put(new THREE.CylinderGeometry(0.05, 0.062, 0.2, 18), hide, [0, -0.035, 0.12], [Math.PI / 2 - 0.12, 0, 0]);
  const sole = put(boxGeometry(0.088, 0.25, 0.016, { scale: 0.1 }), rubber, [0, 0.03, -0.044]);
  for (let i = 0; i < 7; i++) put(boxGeometry(0.08, 0.011, 0.01, { scale: 0.1 }), rubber, [0, -0.062 + i * 0.032, -0.055]);
  // Trouser leg, gathered over the boot top.
  put(new THREE.CylinderGeometry(0.076, 0.094, 0.42, 20), cloth, [0, -0.065, 0.4], [Math.PI / 2 - 0.1, 0, 0]);
  put(new THREE.TorusGeometry(0.07, 0.014, 8, 20), cloth, [0, -0.043, 0.2], [-0.1, 0, 0]);
  // What makes it a breaching boot: a steel toe, a heel plate and laces that mean it.
  const toe = new THREE.Group();
  const heel = new THREE.Group();
  const laces = new THREE.Group();
  root.add(toe, heel, laces);
  put(new THREE.SphereGeometry(0.052, 18, 12, 0, Math.PI * 2, 0, Math.PI / 2), plate, [0, 0.118, 0], [0, 0, 0], [1, 0.95, 0.88], toe);
  put(boxGeometry(0.078, 0.062, 0.014, { scale: 0.1 }), plate, [0, -0.068, -0.06], [0, 0, 0], [1, 1, 1], heel);
  for (let i = 0; i < 4; i++) put(new THREE.CapsuleGeometry(0.0042, 0.06, 3, 8), plain(0xb39a6a), [0, 0.05 - i * 0.026, 0.045 + i * 0.006], [0, 0, Math.PI / 2 + (i % 2 ? 0.3 : -0.3)], [1, 1, 1], laces);
  return { root, sole, toe, heel, laces };
}

export function bootStages({ root, toe, heel, laces }) {
  const body = new THREE.Group();
  body.add(root);
  root.rotation.set(-Math.PI / 2, 0, 0); // standing up, toe forward, for the turntable
  return { root: body, offset: [0, -0.04, 0], zoom: 0.95, spinner: null, out: [], in: [[toe, 'barrel', [0, 0.6, 0]], [heel, 'sight', [0, -0.2, -0.6]], [laces, 'grip', [0, 0.1, 0.6]]] };
}

/** A gloved fist and a coat sleeve. Knuckles face -z. `open` leaves the fingers curled to catch a collar. */
export function buildFist(side = 1, open = false) {
  const root = new THREE.Group();
  const put = maker(root);
  const hide = material('leather', { color: 0x8a6248 });
  const cloth = material('cloth', { color: 0x6d5d42 });
  put(new THREE.SphereGeometry(0.045, 18, 14), hide, [0, 0, 0.03], [0, 0, 0], [0.92, 0.8, 1.05]);
  for (let i = 0; i < 4; i++) {
    const x = (i - 1.5) * 0.021;
    if (open) {
      put(new THREE.CapsuleGeometry(0.0105, 0.034, 4, 10), hide, [x, 0.008, -0.028], [Math.PI / 2 - 0.25, 0, 0]);
      put(new THREE.CapsuleGeometry(0.0098, 0.026, 4, 10), hide, [x, -0.012, -0.058], [0.35, 0, 0]);
    } else {
      put(new THREE.CapsuleGeometry(0.0118, 0.022, 4, 10), hide, [x, 0.012, -0.014], [Math.PI / 2, 0, 0]);
      put(new THREE.CapsuleGeometry(0.0112, 0.02, 4, 10), hide, [x, -0.012, -0.03], [0.1, 0, 0]);
    }
  }
  put(new THREE.CapsuleGeometry(0.0118, 0.034, 4, 10), hide, [-side * 0.036, -0.022, -0.004], [Math.PI / 2 - 0.3, 0, -side * 0.75]);
  const cuff = new THREE.Group();
  root.add(cuff);
  put(new THREE.CylinderGeometry(0.05, 0.046, 0.05, 18), cloth, [0, -0.012, 0.1], [Math.PI / 2 - 0.12, 0, 0], [1, 1, 1], cuff);
  put(new THREE.CylinderGeometry(0.047, 0.066, 0.34, 18), cloth, [0, -0.036, 0.28], [Math.PI / 2 - 0.12, 0, 0]);
  const wrap = new THREE.Group();
  root.add(wrap);
  for (let i = 0; i < 3; i++) put(new THREE.TorusGeometry(0.041, 0.0055, 6, 18), plain(0xc9bfa6), [0, 0, 0.012 + i * 0.014], [0, 0, 0], [0.98, 0.84, 1], wrap);
  return { root, cuff, wrap };
}

export function hookStages() {
  const root = new THREE.Group();
  const fist = buildFist(1);
  const hand = buildFist(-1, true);
  fist.root.position.set(0.075, 0.015, -0.05);
  hand.root.position.set(-0.075, -0.01, 0);
  hand.root.rotation.set(0.1, -0.25, 0.7);
  root.add(fist.root, hand.root);
  return { root, offset: [0, 0, -0.06], zoom: 0.62, spinner: null, out: [], in: [[fist.wrap, 'barrel', [0, 0, -0.6]], [hand.wrap, 'sight', [0, 0, -0.6]], [fist.cuff, 'grip', [0.4, -0.2, 0.3]]] };
}

const smooth = (a, b, v) => {
  const k = Math.max(0, Math.min(1, (v - a) / (b - a)));
  return k * k * (3 - 2 * k);
};

/** The leg and both arms, in front of the camera only while they are doing something. */
export class MoveView {
  constructor(scene) {
    this.boot = buildBoot();
    this.fist = buildFist(1);
    this.hook = buildFist(-1, true);
    this.parts = [this.boot.root, this.fist.root, this.hook.root];
    for (const p of this.parts) {
      p.visible = false;
      scene.add(p);
    }
  }

  /** clock: MeleeClock. */
  update({ kind, time }) {
    this.boot.root.visible = kind === 'kick';
    this.fist.root.visible = kind === 'hook';
    this.hook.root.visible = kind === 'hook';
    if (kind === 'kick') {
      const { strike, length } = MELEE.kick;
      // Up fast, flat out at the strike, held a beat, and down.
      const out = smooth(0, strike, time) * (1 - smooth(strike + 0.13, length, time));
      const shake = time > strike ? Math.sin((time - strike) * 90) * 0.012 * Math.exp(-(time - strike) * 16) : 0;
      this.boot.root.position.set(0.07 - out * 0.05, -0.52 + out * 0.43 + shake, -0.3 - out * 0.42);
      this.boot.root.rotation.set(-0.85 + out * 0.95, 0.1 * (1 - out), 0.16 - out * 0.1);
    } else if (kind === 'hook') {
      const { strike, length } = MELEE.hook;
      // Left hand takes the collar, right hand arrives, then the left turns the wrist over.
      const grab = smooth(0, strike * 0.8, time) * (1 - smooth(length * 0.72, length, time));
      const punch = smooth(strike * 0.35, strike, time) * (1 - smooth(strike + 0.1, strike + 0.3, time));
      const twist = smooth(strike + 0.1, strike + 0.34, time);
      this.hook.root.position.set(-0.2 + grab * 0.1 - twist * 0.05, -0.36 + grab * 0.27 - twist * 0.1, -0.2 - grab * 0.3);
      this.hook.root.rotation.set(0.1, -0.35 * grab, -0.4 + twist * 1.9);
      this.fist.root.position.set(0.24 - punch * 0.19, -0.33 + punch * 0.25, -0.16 - punch * 0.4);
      this.fist.root.rotation.set(0.12, 0.55 * punch, -0.5 + punch * 0.4);
    }
  }
}
