// The revolver: model shared by the viewmodel and the evolution cutscene, plus the
// first-person view with sway, recoil and reload.
import * as THREE from 'three';
import { REVOLVER, RESERVE_ROUNDS } from '../../data/weapons.js';
import { glowMaterial, material, plain } from '../engine/textures.js';
import { boxGeometry } from '../world/geometry.js';

/** Muzzle points down -z. Roughly life-size, in meters. */
export function buildRevolver() {
  const root = new THREE.Group();
  const steel = material('gunmetal');
  const wood = material('walnut');
  const box = (parent, mat, [w, h, d], [x, y, z], rx = 0) => {
    const m = new THREE.Mesh(boxGeometry(w, h, d, { scale: 0.12 }), mat);
    m.position.set(x, y, z);
    m.rotation.x = rx;
    parent.add(m);
    return m;
  };
  const tube = (parent, mat, r0, r1, len, sides, [x, y, z]) => {
    const g = new THREE.CylinderGeometry(r0, r1, len, Math.max(18, sides * 3));
    g.rotateX(-Math.PI / 2);
    const m = new THREE.Mesh(g, mat);
    m.position.set(x, y, z);
    parent.add(m);
    return m;
  };

  const frame = new THREE.Group();
  box(frame, steel, [0.024, 0.014, 0.085], [0, 0.037, -0.018]); // top strap
  box(frame, steel, [0.026, 0.066, 0.02], [0, 0.008, -0.062]); // front of frame
  box(frame, steel, [0.026, 0.07, 0.03], [0, 0.004, 0.034]); // recoil shield
  box(frame, steel, [0.024, 0.014, 0.1], [0, -0.028, -0.018]); // lower frame
  box(frame, steel, [0.008, 0.006, 0.05], [0, -0.062, -0.012]); // trigger guard
  box(frame, steel, [0.008, 0.032, 0.006], [0, -0.047, -0.036]);
  box(frame, steel, [0.006, 0.026, 0.007], [0, -0.044, -0.008], 0.35); // trigger
  root.add(frame);

  const hammer = box(root, steel, [0.01, 0.03, 0.012], [0, 0.042, 0.05], 0.5);

  // The cylinder swings out on a crane at its lower left.
  const crane = new THREE.Group();
  crane.position.set(-0.012, -0.02, -0.016);
  const cylinder = new THREE.Group();
  cylinder.position.set(0.012, 0.025, 0);
  tube(cylinder, steel, 0.0262, 0.0262, 0.054, 8, [0, 0, 0]);
  tube(cylinder, steel, 0.0272, 0.0262, 0.008, 8, [0, 0, 0.022]);
  const flute = plain(0x0c0d10, { roughness: 0.5 });
  for (let i = 0; i < 6; i++) {
    const a = ((i + 0.5) / 6) * Math.PI * 2;
    tube(cylinder, flute, 0.0052, 0.0052, 0.034, 4, [Math.cos(a) * 0.0242, Math.sin(a) * 0.0242, -0.012]);
  }
  const brass = plain(0xb08a3a, { metalness: 0.7, roughness: 0.3 });
  const cartridges = [];
  for (let i = 0; i < 6; i++) {
    const a = (i / 6) * Math.PI * 2;
    cartridges.push(tube(cylinder, brass, 0.0068, 0.0068, 0.004, 6, [Math.cos(a) * 0.0165, Math.sin(a) * 0.0165, 0.0285]));
  }
  crane.add(cylinder);
  root.add(crane);

  // V1: stubby service barrel, slab grip.
  const barrelV1 = new THREE.Group();
  tube(barrelV1, steel, 0.0105, 0.0125, 0.075, 6, [0, 0.022, -0.108]);
  box(barrelV1, steel, [0.008, 0.012, 0.05], [0, 0.007, -0.096]);
  box(barrelV1, steel, [0.004, 0.012, 0.014], [0, 0.038, -0.136]);
  root.add(barrelV1);
  const gripV1 = new THREE.Group();
  box(gripV1, wood, [0.028, 0.086, 0.038], [0, -0.058, 0.055], -0.38);
  box(gripV1, wood, [0.03, 0.024, 0.044], [0, -0.096, 0.071], -0.38);
  root.add(gripV1);

  // V2: long octagonal .357 barrel with a full lug, vented rib, blaze sight and taped grip.
  const barrelV2 = new THREE.Group();
  tube(barrelV2, steel, 0.0165, 0.0175, 0.175, 8, [0, 0.02, -0.158]);
  box(barrelV2, steel, [0.017, 0.02, 0.168], [0, -0.004, -0.154]);
  tube(barrelV2, plain(0x08080a), 0.0085, 0.0085, 0.004, 8, [0, 0.02, -0.247]);
  root.add(barrelV2);
  const sightV2 = new THREE.Group();
  box(sightV2, steel, [0.011, 0.006, 0.172], [0, 0.048, -0.156]);
  for (let i = 0; i < 5; i++) box(sightV2, steel, [0.009, 0.012, 0.014], [0, 0.041, -0.086 - i * 0.036]);
  box(sightV2, plain(0xe0662a, { emissive: 0xe0662a, emissiveIntensity: 0.35 }), [0.006, 0.014, 0.018], [0, 0.057, -0.232]);
  box(sightV2, steel, [0.022, 0.011, 0.008], [0, 0.05, 0.018]);
  root.add(sightV2);
  const gripV2 = new THREE.Group();
  const tape = material('tape');
  box(gripV2, wood, [0.031, 0.1, 0.041], [0, -0.063, 0.057], -0.38);
  for (let i = 0; i < 5; i++) box(gripV2, tape, [0.036, 0.0135, 0.047], [0, -0.034 - i * 0.0165, 0.046 + i * 0.0067], -0.38 + (i % 2 ? 0.07 : -0.05));
  box(gripV2, steel, [0.034, 0.01, 0.05], [0, -0.112, 0.077], -0.38);
  root.add(gripV2);

  // V3: a gas-sealed sleeve on the cylinder, a ported shroud over the barrel, and a low sight on top of it.
  const cylinderV3 = new THREE.Group();
  const blued = plain(0x242a38, { metalness: 0.75, roughness: 0.32 });
  tube(cylinderV3, blued, 0.0292, 0.0292, 0.04, 10, [0, 0, -0.004]);
  for (const z of [-0.021, 0.013]) tube(cylinderV3, brass, 0.0301, 0.0301, 0.0036, 10, [0, 0, z]);
  for (let i = 0; i < 6; i++) {
    const a = (i / 6) * Math.PI * 2;
    tube(cylinderV3, plain(0x08080a), 0.0042, 0.0042, 0.0412, 5, [Math.cos(a) * 0.0278, Math.sin(a) * 0.0278, -0.004]);
  }
  cylinder.add(cylinderV3);
  const barrelV3 = new THREE.Group();
  tube(barrelV3, blued, 0.0232, 0.0232, 0.236, 9, [0, 0.02, -0.21]);
  tube(barrelV3, blued, 0.0205, 0.0232, 0.012, 9, [0, 0.02, -0.334]);
  tube(barrelV3, plain(0x08080a), 0.0085, 0.0085, 0.004, 8, [0, 0.02, -0.3405]);
  for (const z of [-0.1, -0.318]) tube(barrelV3, brass, 0.0241, 0.0241, 0.005, 9, [0, 0.02, z]);
  for (let i = 0; i < 5; i++) for (const s of [-1, 1]) box(barrelV3, plain(0x08080a), [0.002, 0.0055, 0.019], [s * 0.0226, 0.026, -0.132 - i * 0.037]);
  root.add(barrelV3);
  const sightV3 = new THREE.Group();
  box(sightV3, steel, [0.01, 0.007, 0.2], [0, 0.0455, -0.2]);
  box(sightV3, plain(0x7a5cff, { emissive: 0x7a5cff, emissiveIntensity: 0.6 }), [0.005, 0.011, 0.014], [0, 0.053, -0.292]);
  box(sightV3, steel, [0.022, 0.011, 0.008], [0, 0.05, 0.018]);
  root.add(sightV3);

  const model = { root, frame, hammer, crane, cylinder, cartridges, barrelV1, gripV1, barrelV2, sightV2, gripV2, cylinderV3, barrelV3, sightV3 };
  setRevolverVersion(model, 1);
  return model;
}

export function setRevolverVersion(model, version) {
  const v2 = version >= 2;
  const v3 = version >= 3;
  model.barrelV1.visible = !v2;
  model.gripV1.visible = !v2;
  model.barrelV2.visible = v2;
  model.sightV2.visible = v2 && !v3;
  model.gripV2.visible = v2;
  model.cylinderV3.visible = v3;
  model.barrelV3.visible = v3;
  model.sightV3.visible = v3;
}

/** How the evolution cutscene takes V1 apart and puts V2 together. */
export function revolverStages(m) {
  return {
    root: m.root, offset: [0, 0.02, 0.05], zoom: 1, spinner: m.cylinder,
    out: [[m.barrelV1, 'barrel', [0, 0, -0.35]], [m.gripV1, 'grip', [0, -0.35, 0]]],
    in: [[m.barrelV2, 'barrel', [0, 0, -0.7]], [m.sightV2, 'sight', [0, 0.5, 0]], [m.gripV2, 'grip', [0, -0.5, 0.2]]],
  };
}

/** V2 -> V3: the sight comes off, the sleeve goes on, the shroud slides down the barrel. */
export function subsonicStages(m) {
  setRevolverVersion(m, 2);
  return {
    root: m.root, offset: [0, 0.02, 0.1], zoom: 0.88, spinner: m.cylinder,
    out: [[m.sightV2, 'barrel', [0, 0.5, 0]]],
    in: [[m.cylinderV3, 'barrel', [0, 0, -0.6]], [m.barrelV3, 'sight', [0, 0, -0.8]], [m.sightV3, 'grip', [0, 0.5, 0]]],
  };
}

const RELOAD_STEPS = [
  [0, 'cylinder_open'], [0.18, 'shell_drop'], [0.4, 'round_in'], [0.5, 'round_in'], [0.6, 'round_in'], [0.7, 'round_in'], [0.88, 'cylinder_close'],
];

export class Revolver {
  constructor(audio) {
    this.audio = audio;
    this.version = 1;
    this.rounds = 6;
    this.reserve = RESERVE_ROUNDS;
    this.cooldown = 0;
    this.reload = -1; // 0..1 while reloading
    this.reloadStep = 0;
    this.lowered = 1;
    this.recoil = 0;
    this.recoilVel = 0;
    this.flash = 0;
    this.spin = 0;
    this.sway = { x: 0, y: 0 };
    this.bob = { x: 0, y: 0 };
    this.time = 0;

    this.scene = new THREE.Scene();
    this.camera = new THREE.PerspectiveCamera(50, 1, 0.01, 5);
    this.hemi = new THREE.HemisphereLight(0xffffff, 0x222222, 2);
    this.key = new THREE.DirectionalLight(0xffc890, 1.5);
    this.key.position.set(-0.6, 1, 0.6);
    this.scene.add(this.hemi, this.key);

    this.hand = new THREE.Group();
    this.scene.add(this.hand);
    this.model = buildRevolver();
    this.hand.add(this.model.root);
    this.#buildArm();

    this.muzzle = new THREE.Mesh(
      new THREE.PlaneGeometry(0.2, 0.2),
      glowMaterial(0xffb868, 1, 'spark'),
    );
    this.muzzle.visible = false;
    this.hand.add(this.muzzle);
  }

  #buildArm() {
    const glove = material('leather', { color: 0x8a6248 }); // December, and no trigger-finger prints
    const sleeve = material('cloth', { color: 0x6d5d42 });
    const put = (geometry, mat, pos, rot = [0, 0, 0], scale = [1, 1, 1]) => {
      const m = new THREE.Mesh(geometry, mat);
      m.position.set(...pos);
      m.rotation.set(...rot);
      m.scale.set(...scale);
      this.hand.add(m);
    };
    const finger = (len, pos, rot) => put(new THREE.CapsuleGeometry(0.0088, len, 4, 10), glove, pos, rot);
    // Back of the hand, three fingers round the grip, one along the guard, thumb over the top.
    put(new THREE.SphereGeometry(0.036, 18, 14), glove, [0.006, -0.062, 0.082], [-0.38, 0, 0], [0.78, 1.15, 0.92]);
    for (let i = 0; i < 3; i++) finger(0.034, [-0.004, -0.05 - i * 0.0195, 0.035 + i * 0.0075], [0.2, 0.1, Math.PI / 2 - 0.12]);
    finger(0.036, [0.019, -0.034, 0.004], [Math.PI / 2 - 0.1, 0, 0.12]);
    finger(0.034, [-0.02, -0.022, 0.05], [Math.PI / 2 - 0.25, 0, -0.2]);
    put(new THREE.CylinderGeometry(0.044, 0.056, 0.32, 18), sleeve, [0.024, -0.145, 0.27], [1.1, 0, 0.08]);
    put(new THREE.CylinderGeometry(0.05, 0.047, 0.04, 18), sleeve, [0.012, -0.092, 0.142], [1.1, 0, 0.08]);
  }

  get spec() {
    return REVOLVER[this.version];
  }

  get reloading() {
    return this.reload >= 0;
  }

  setVersion(version) {
    this.version = version;
    setRevolverVersion(this.model, version);
    this.rounds = this.spec.rounds;
    this.reload = -1;
    this.model.crane.rotation.z = 0;
  }

  /** Returns 'shot', 'empty' or null. */
  tryFire() {
    if (this.cooldown > 0 || this.reloading || this.lowered > 0.35) return null;
    if (this.rounds === 0) {
      this.cooldown = 0.3;
      this.audio.play('dry_fire', { volume: 0.5 });
      return 'empty';
    }
    this.rounds -= 1;
    this.cooldown = this.spec.fireDelay;
    this.recoilVel += this.spec.recoil * 95;
    this.flash = 0.055;
    this.spin += Math.PI / 3;
    this.audio.play(this.spec.sound, { volume: 0.8, rate: 0.97 + Math.random() * 0.06, reverb: 0.7 });
    return 'shot';
  }

  startReload() {
    if (this.reloading || this.rounds === this.spec.rounds || this.reserve === 0) return;
    this.reload = 0;
    this.reloadStep = 0;
  }

  update(dt, { input, player, lower, light }) {
    this.cooldown = Math.max(0, this.cooldown - dt);
    const ease = (v, t, r) => v + (t - v) * Math.min(1, dt * r);
    this.lowered = ease(this.lowered, lower ? 1 : 0, 9);

    // Critically-damped-ish recoil spring.
    this.recoilVel += (-this.recoil * 260 - this.recoilVel * 22) * dt;
    this.recoil += this.recoilVel * dt;

    let tilt = 0;
    if (this.reloading) {
      this.reload += dt / this.spec.reloadTime;
      while (this.reloadStep < RELOAD_STEPS.length && this.reload >= RELOAD_STEPS[this.reloadStep][0]) {
        this.audio.play(RELOAD_STEPS[this.reloadStep][1], { volume: 0.42, rate: 0.96 + Math.random() * 0.08 });
        this.reloadStep += 1;
      }
      const open = Math.min(1, this.reload / 0.12, Math.max(0, (0.96 - this.reload) / 0.08));
      tilt = Math.min(1, this.reload / 0.15, Math.max(0, (1 - this.reload) / 0.1));
      this.model.crane.rotation.z = 1.55 * open;
      const loaded = this.reload < 0.2 ? 6 : Math.floor((this.reload - 0.34) / 0.07);
      this.model.cartridges.forEach((c, i) => (c.visible = i < loaded));
      if (this.reload >= 1) {
        this.reload = -1;
        const take = Math.min(this.spec.rounds - this.rounds, this.reserve);
        this.rounds += take;
        this.reserve -= take;
        this.model.crane.rotation.z = 0;
        this.model.cartridges.forEach((c) => (c.visible = true));
      }
    }
    this.model.cylinder.rotation.z = ease(this.model.cylinder.rotation.z, this.spin, 24);
    this.model.hammer.rotation.x = 0.5 - Math.min(0.7, this.cooldown * 1.6);

    // Sway lags the view; bob follows the stride.
    this.sway.x = ease(this.sway.x, Math.max(-0.04, Math.min(0.04, input.dx * 0.0011)), 10);
    this.sway.y = ease(this.sway.y, Math.max(-0.03, Math.min(0.03, input.dy * 0.0011)), 10);
    const stride = player.bob * Math.PI * 2;
    const move = Math.min(1, player.speed / 4) * (player.grounded ? 1 : 0.2);
    this.time += dt;
    const breathe = Math.sin(this.time * 1.1) * 0.0022;
    this.bob.x = Math.cos(stride) * 0.009 * move;
    this.bob.y = Math.abs(Math.sin(stride)) * 0.009 * move;
    this.hand.position.set(
      0.135 - this.sway.x + this.bob.x - tilt * 0.04,
      -0.118 + this.sway.y - this.bob.y + breathe - this.lowered * 0.26 + this.recoil * 0.03 + tilt * 0.02,
      -0.46 + this.recoil * 0.12,
    );
    this.hand.rotation.set(this.recoil * 0.55 - this.lowered * 0.7 + tilt * 0.45, 0.1 - this.sway.x * 1.6, tilt * 0.35 - this.sway.x);
    this.hand.visible = this.lowered < 0.98;

    this.flash = Math.max(0, this.flash - dt);
    this.muzzle.visible = this.flash > 0;
    this.muzzle.position.set(0, 0.022, [0, -0.17, -0.27, -0.36][this.version]);
    this.muzzle.rotation.z = this.rounds * 1.3;
    this.muzzle.scale.setScalar([0, 1, 1.7, 0.45][this.version]);

    this.hemi.color.copy(light.color);
    this.hemi.intensity = light.intensity;
    this.key.intensity = light.warm + (this.flash > 0 ? 6 : 0);
  }

  /** Draws both hands. */
  render(renderer, aspect) {
    if (this.camera.aspect !== aspect) {
      this.camera.aspect = aspect;
      this.camera.updateProjectionMatrix();
    }
    renderer.render(this.scene, this.camera); // Graphics keeps it in front of the world
  }
}
