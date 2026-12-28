// The "Coachman": two short barrels under a long coat. Weapon slot 3, drawn in the revolver's scene.
import * as THREE from 'three';
import { COACHMAN } from '../../data/weapons.js';
import { glowMaterial, material, plain } from '../engine/textures.js';
import { boxGeometry } from '../world/geometry.js';

/** Muzzles point down -z. The barrels hinge on `hinge`, just ahead of the guard. */
export function buildCoachman() {
  const root = new THREE.Group();
  const steel = material('gunmetal');
  const wood = material('walnut');
  const put = (parent, geometry, mat, pos, rot = [0, 0, 0], scale = [1, 1, 1]) => {
    const m = new THREE.Mesh(geometry, mat);
    m.position.set(...pos);
    m.rotation.set(...rot);
    m.scale.set(...scale);
    parent.add(m);
    return m;
  };
  const tube = (parent, mat, r0, r1, len, pos, open = false) => put(parent, new THREE.CylinderGeometry(r0, r1, len, 20, 1, open).rotateX(-Math.PI / 2), mat, pos);
  const slab = (parent, mat, size, pos, rx = 0) => put(parent, boxGeometry(...size, { scale: 0.12 }), mat, pos, [rx, 0, 0]);

  // Receiver, tang and guard.
  slab(root, steel, [0.052, 0.052, 0.085], [0, 0, 0.02]);
  put(root, new THREE.SphereGeometry(0.026, 16, 12), steel, [0, 0.004, 0.062], [0, 0, 0], [1, 0.95, 0.9]);
  slab(root, steel, [0.012, 0.006, 0.075], [0, -0.056, 0.02]);
  slab(root, steel, [0.012, 0.03, 0.006], [0, -0.041, -0.016], 0.2);
  for (const z of [0.01, 0.03]) slab(root, steel, [0.006, 0.024, 0.006], [0, -0.037, z], 0.4);

  const hinge = new THREE.Group();
  hinge.position.set(0, -0.012, -0.024);
  root.add(hinge);
  const barrels = new THREE.Group();
  hinge.add(barrels);
  const bore = plain(0x050506, { roughness: 1 });
  const brass = plain(0xb08a3a, { metalness: 0.7, roughness: 0.3 });
  const red = plain(0x7d1f1a, { roughness: 0.6 });
  const shells = [];
  for (const x of [-0.0145, 0.0145]) {
    tube(barrels, steel, 0.0145, 0.0155, 0.25, [x, 0.02, -0.122]);
    tube(barrels, bore, 0.0112, 0.0112, 0.004, [x, 0.02, -0.2475]);
    tube(barrels, steel, 0.0158, 0.0158, 0.008, [x, 0.02, -0.243]);
    const shell = new THREE.Group();
    tube(shell, brass, 0.0125, 0.0125, 0.008, [x, 0.02, 0.006]);
    tube(shell, red, 0.0112, 0.0112, 0.03, [x, 0.02, -0.012]);
    barrels.add(shell);
    shells.push(shell);
  }
  slab(barrels, steel, [0.008, 0.006, 0.22], [0, 0.0345, -0.122]); // rib
  put(barrels, new THREE.SphereGeometry(0.0032, 10, 8), brass, [0, 0.039, -0.236]);
  const foreend = new THREE.Group();
  hinge.add(foreend);
  put(foreend, new THREE.CapsuleGeometry(0.02, 0.085, 6, 16), wood, [0, 0.002, -0.095], [Math.PI / 2, 0, 0], [1.15, 1, 0.75]);

  const hammers = new THREE.Group();
  root.add(hammers);
  for (const x of [-0.0145, 0.0145]) {
    slab(hammers, steel, [0.007, 0.03, 0.009], [x, 0.038, 0.034], 0.55);
    slab(hammers, steel, [0.009, 0.006, 0.016], [x, 0.053, 0.046], 0.3);
  }
  // Sawn-off pistol grip, wrapped in tape where the saw was.
  const grip = new THREE.Group();
  root.add(grip);
  put(grip, new THREE.CapsuleGeometry(0.0205, 0.1, 6, 16), wood, [0, -0.042, 0.112], [-0.85, 0, 0], [0.88, 1, 1.12]);
  put(grip, new THREE.CylinderGeometry(0.0225, 0.0225, 0.032, 16), plain(0x1a1a1c, { roughness: 0.9 }), [0, -0.077, 0.152], [-0.85, 0, 0], [0.92, 1, 1.12]);
  return { root, hinge, barrels, foreend, hammers, grip, shells };
}

export function coachmanStages({ root, barrels, hammers, grip }) {
  return { root, offset: [0, 0.01, 0.06], zoom: 0.95, spinner: null, out: [], in: [[barrels, 'barrel', [0, 0, -0.8]], [hammers, 'sight', [0, 0.6, 0]], [grip, 'grip', [0, -0.4, 0.5]]] };
}

// Break, both shells out, two in, shut. Fractions of the reload.
const STEPS = [[0.04, 'coachman_break'], [0.2, 'shell_drop'], [0.44, 'shell_load'], [0.6, 'shell_load'], [0.84, 'barrels_close']];
const ease = (v, t, r, dt) => v + (t - v) * Math.min(1, dt * r);

export class Coachman {
  /** `scene` is the revolver's view model scene, which already has its lights. */
  constructor(audio, scene) {
    this.audio = audio;
    this.spec = COACHMAN;
    this.rounds = COACHMAN.rounds;
    this.reserve = 6;
    this.model = buildCoachman();
    this.hand = new THREE.Group();
    this.hand.add(this.model.root);
    this.#arms();
    this.muzzle = new THREE.Mesh(new THREE.PlaneGeometry(0.42, 0.42), glowMaterial(0xffc074, 1, 'spark'));
    this.muzzle.position.set(0, 0.012, -0.36);
    this.hand.add(this.muzzle);
    this.hand.visible = false;
    scene.add(this.hand);
    this.reset();
  }

  #arms() {
    const glove = material('leather', { color: 0x8a6248 });
    const sleeve = material('cloth', { color: 0x6d5d42 });
    const put = (geometry, mat, pos, rot = [0, 0, 0], scale = [1, 1, 1], parent = this.hand) => {
      const m = new THREE.Mesh(geometry, mat);
      m.position.set(...pos);
      m.rotation.set(...rot);
      m.scale.set(...scale);
      parent.add(m);
    };
    // Right hand on the grip.
    put(new THREE.SphereGeometry(0.036, 18, 14), glove, [0.008, -0.05, 0.12], [-0.5, 0, 0], [0.8, 1.15, 0.95]);
    for (let i = 0; i < 3; i++) put(new THREE.CapsuleGeometry(0.0088, 0.034, 4, 10), glove, [-0.004, -0.045 - i * 0.018, 0.08 + i * 0.012], [0.2, 0.1, Math.PI / 2 - 0.12]);
    put(new THREE.CylinderGeometry(0.044, 0.058, 0.32, 18), sleeve, [0.03, -0.145, 0.31], [1.1, 0, 0.1]);
    // Left hand under the fore-end. It lets go to load.
    this.left = new THREE.Group();
    this.hand.add(this.left);
    put(new THREE.SphereGeometry(0.034, 18, 14), glove, [-0.012, -0.034, -0.12], [0, 0, 0.3], [1, 0.8, 1.2], this.left);
    for (let i = 0; i < 4; i++) put(new THREE.CapsuleGeometry(0.0086, 0.026, 4, 10), glove, [0.026, -0.008, -0.152 + i * 0.02], [0, 0, 0.25], [1, 1, 1], this.left);
    put(new THREE.CylinderGeometry(0.042, 0.058, 0.36, 18), sleeve, [-0.1, -0.13, 0.02], [0.95, 0.35, -0.55], [1, 1, 1], this.left);
  }

  /** Loaded and shut, as it comes out of the trunk. */
  reset() {
    this.rounds = this.spec.rounds;
    Object.assign(this, { cooldown: 0, reload: -1, step: 0, lowered: 1, recoil: 0, recoilVel: 0, flash: 0, time: 0 });
  }

  get reloading() {
    return this.reload >= 0;
  }

  /** Returns 'shot', 'empty' or null, like the revolver. */
  tryFire() {
    if (this.cooldown > 0 || this.reloading || this.lowered > 0.35) return null;
    if (this.rounds === 0) {
      this.cooldown = 0.3;
      this.audio.play('dry_fire', { volume: 0.55, rate: 0.8 });
      return 'empty';
    }
    this.rounds -= 1;
    this.cooldown = this.spec.fireDelay;
    this.recoilVel += this.spec.recoil * 95;
    this.flash = 0.07;
    this.audio.play(this.spec.sound, { volume: 0.95, rate: 0.97 + Math.random() * 0.06, reverb: 0.9 });
    return 'shot';
  }

  startReload() {
    if (this.reloading || this.rounds === this.spec.rounds || this.reserve === 0) return;
    this.reload = 0;
    this.step = 0;
  }

  /** gun: the revolver, whose sway and bob both weapons share. */
  update(dt, { gun, lower }) {
    this.time += dt;
    this.cooldown = Math.max(0, this.cooldown - dt);
    this.lowered = ease(this.lowered, lower ? 1 : 0, 9, dt);
    this.recoilVel += (-this.recoil * 200 - this.recoilVel * 18) * dt;
    this.recoil += this.recoilVel * dt;
    let open = 0;
    if (this.reloading) {
      this.reload += dt / this.spec.reloadTime;
      while (this.step < STEPS.length && this.reload >= STEPS[this.step][0]) {
        this.audio.play(STEPS[this.step][1], { volume: 0.5, rate: 0.96 + Math.random() * 0.08 });
        this.step += 1;
      }
      open = Math.max(0, Math.min(1, this.reload / 0.12, (0.92 - this.reload) / 0.1));
      this.model.shells.forEach((s, i) => (s.visible = this.reload > 0.44 + i * 0.16 && i < this.rounds + this.reserve));
      if (this.reload >= 1) {
        this.reload = -1;
        const take = Math.min(this.spec.rounds - this.rounds, this.reserve);
        this.rounds += take;
        this.reserve -= take;
      }
    }
    this.model.hinge.rotation.x = -0.62 * open;
    this.left.position.set(-0.03 * open, -0.12 * open, 0.12 * open);
    const breathe = Math.sin(this.time * 1.1) * 0.0022;
    this.hand.position.set(
      0.115 - gun.sway.x + gun.bob.x,
      -0.13 + gun.sway.y - gun.bob.y + breathe - this.lowered * 0.34 + this.recoil * 0.035 + open * 0.02,
      -0.42 + this.recoil * 0.16,
    );
    this.hand.rotation.set(this.recoil * 0.6 - this.lowered * 0.75 + open * 0.4, 0.09 - gun.sway.x * 1.6, open * 0.22 - gun.sway.x);
    this.hand.visible = this.lowered < 0.98;
    this.flash = Math.max(0, this.flash - dt);
    this.muzzle.visible = this.flash > 0;
    this.muzzle.rotation.z = this.time * 9;
  }
}
