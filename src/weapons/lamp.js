// The other hand. V1 is a police pocket lamp. V2 is what a railroad ballast does to one:
// it reads hidden ink, and it can put a room's lights out from fifteen meters.
import * as THREE from 'three';
import { LAMP, PULSE } from '../../data/weapons.js';
import { glowMaterial, material, plain } from '../engine/textures.js';

/** Lens points down -z. */
export function buildLamp() {
  const root = new THREE.Group();
  const steel = material('gunmetal');
  const group = () => {
    const g = new THREE.Group();
    root.add(g);
    return g;
  };
  const tube = (parent, mat, r0, r1, len, z, { x = 0, y = 0, sides = 20 } = {}) => {
    const g = new THREE.CylinderGeometry(r0, r1, len, sides);
    g.rotateX(-Math.PI / 2);
    const m = new THREE.Mesh(g, mat);
    m.position.set(x, y, z);
    parent.add(m);
    return m;
  };
  const ring = (parent, mat, r, thick, z) => {
    const m = new THREE.Mesh(new THREE.TorusGeometry(r, thick, 8, 24), mat);
    m.position.z = z;
    parent.add(m);
    return m;
  };

  const body = group();
  tube(body, steel, 0.0125, 0.0125, 0.105, 0.02);
  for (let i = 0; i < 6; i++) ring(body, steel, 0.0128, 0.0011, -0.012 + i * 0.011);
  tube(body, plain(0x8a6f38, { metalness: 0.6, roughness: 0.35 }), 0.0135, 0.0135, 0.008, 0.076);

  // V1: a plain bell and a clip.
  const headV1 = group();
  tube(headV1, steel, 0.0205, 0.0135, 0.034, -0.048);
  const lensV1 = tube(headV1, new THREE.MeshBasicMaterial({ color: 0xffe9c0 }), 0.0175, 0.0175, 0.002, -0.0655);
  const clipV1 = group();
  const clip = new THREE.Mesh(new THREE.BoxGeometry(0.006, 0.002, 0.06), steel);
  clip.position.set(0, 0.0145, 0.03);
  clipV1.add(clip);

  // V2: finned reflector, copper windings, and the ballast strapped underneath.
  const headV2 = group();
  tube(headV2, steel, 0.036, 0.017, 0.05, -0.062, { sides: 28 });
  for (let i = 0; i < 4; i++) ring(headV2, steel, 0.0335 - i * 0.0042, 0.0022, -0.078 + i * 0.012);
  ring(headV2, plain(0xb5651d, { metalness: 0.7, roughness: 0.3 }), 0.0365, 0.0026, -0.087);
  const lensV2 = tube(headV2, new THREE.MeshBasicMaterial({ color: 0xcbd4ff }), 0.0325, 0.0325, 0.002, -0.0868, { sides: 28 });
  const coilV2 = group();
  const copper = plain(0xc06a2a, { metalness: 0.75, roughness: 0.28 });
  for (let i = 0; i < 9; i++) ring(coilV2, copper, 0.0175, 0.0022, -0.03 + i * 0.0048);
  const packV2 = group();
  const pack = new THREE.Mesh(new THREE.BoxGeometry(0.034, 0.03, 0.074), material('painted_steel', { color: 0x4a5a48 }));
  pack.position.set(0, -0.032, 0.022);
  packV2.add(pack);
  tube(packV2, plain(0x20304a, { metalness: 0.3, roughness: 0.4 }), 0.0085, 0.0085, 0.05, 0.02, { x: 0.0235, y: -0.018 });
  for (const z of [0, 0.046]) {
    const band = new THREE.Mesh(new THREE.BoxGeometry(0.037, 0.052, 0.008), material('tape'));
    band.position.set(0, -0.018, z);
    packV2.add(band);
  }
  const wire = new THREE.Mesh(new THREE.TubeGeometry(new THREE.CatmullRomCurve3([[0.012, -0.03, -0.014], [0.03, -0.02, -0.03], [0.026, 0.006, -0.046]].map((p) => new THREE.Vector3(...p))), 12, 0.0018, 6), plain(0xa32820));
  packV2.add(wire);

  const model = { root, body, headV1, clipV1, headV2, coilV2, packV2, lenses: [lensV1, lensV2] };
  setLampVersion(model, 1);
  return model;
}

export function setLampVersion(model, version) {
  const v2 = version >= 2;
  model.headV1.visible = !v2;
  model.clipV1.visible = !v2;
  model.headV2.visible = v2;
  model.coilV2.visible = v2;
  model.packV2.visible = v2;
}

/** How the evolution cutscene takes V1 apart and puts V2 together. */
export function lampStages(m) {
  return {
    root: m.root, offset: [0, 0.01, 0.01], zoom: 1.75, spinner: null,
    out: [[m.headV1, 'barrel', [0, 0, -0.35]], [m.clipV1, 'sight', [0, 0.35, 0]]],
    in: [[m.headV2, 'barrel', [0, 0, -0.6]], [m.coilV2, 'sight', [0, 0.4, -0.2]], [m.packV2, 'grip', [0, -0.4, 0.1]]],
  };
}

export class Lamp {
  /** `view` is the scene that holds Howard's hands. */
  constructor(audio, view) {
    this.audio = audio;
    this.version = 0; // 0: he does not have one yet
    this.on = false;
    this.cooldown = 0;
    this.raise = 0;
    this.iris = 1;
    this.kick = 0;
    this.model = buildLamp();
    this.hand = new THREE.Group();
    this.hand.visible = false;
    this.hand.add(this.model.root);
    this.#arm();
    view.add(this.hand);
    this.glow = new THREE.Mesh(new THREE.PlaneGeometry(0.22, 0.22), glowMaterial(0xcbd4ff, 0));
    this.glow.position.z = -0.1;
    this.hand.add(this.glow);
  }

  #arm() {
    const glove = material('leather', { color: 0x8a6248 });
    const sleeve = material('cloth', { color: 0x6d5d42 });
    const limb = (mat, r0, r1, len, pos, rot) => {
      const m = new THREE.Mesh(new THREE.CylinderGeometry(r0, r1, len, 16), mat);
      m.position.set(...pos);
      m.rotation.set(...rot);
      this.hand.add(m);
    };
    const palm = new THREE.Mesh(new THREE.SphereGeometry(0.034, 16, 12), glove);
    palm.scale.set(0.72, 1.05, 1.15);
    palm.position.set(-0.012, -0.036, 0.05);
    this.hand.add(palm);
    for (let i = 0; i < 4; i++) {
      const f = new THREE.Mesh(new THREE.CapsuleGeometry(0.0082, 0.03, 4, 10), glove);
      f.position.set(0.016, -0.006 - Math.abs(i - 1.5) * 0.002, 0.022 + i * 0.0172);
      f.rotation.set(0, 0, 0.5);
      this.hand.add(f);
    }
    const thumb = new THREE.Mesh(new THREE.CapsuleGeometry(0.0092, 0.036, 4, 10), glove);
    thumb.position.set(-0.012, 0.012, 0.03);
    thumb.rotation.set(Math.PI / 2, 0, 0.2);
    this.hand.add(thumb);
    limb(sleeve, 0.04, 0.05, 0.3, [-0.045, -0.1, 0.22], [1.15, 0, -0.18]);
    limb(sleeve, 0.045, 0.043, 0.035, [-0.018, -0.055, 0.1], [1.15, 0, -0.18]);
  }

  get spec() {
    return LAMP[Math.max(1, this.version)];
  }

  setVersion(version) {
    this.version = version;
    this.on = version > 0 && this.on;
    this.cooldown = 0;
    setLampVersion(this.model, version);
  }

  toggle() {
    if (this.version === 0) return;
    this.on = !this.on;
    this.audio.play('lamp_click', { volume: 0.4 });
  }

  get ready() {
    return this.version >= 2 && this.cooldown <= 0;
  }

  /** True if the flash went off. */
  pulse() {
    if (!this.ready) return false;
    this.cooldown = PULSE.cooldown;
    this.kick = 1;
    this.audio.play('arc_pulse', { volume: 0.75, reverb: 0.6 });
    return true;
  }

  /** `sway`, `bob` and `lower` come from the gun hand so both arms move together. */
  update(dt, { sway, bob, lower }) {
    this.cooldown = Math.max(0, this.cooldown - dt);
    this.kick = Math.max(0, this.kick - dt * 3.4);
    const up = this.version > 0 && !lower && (this.on || this.kick > 0 || this.cooldown > 0) ? 1 : 0;
    this.raise += (up - this.raise) * Math.min(1, dt * 9);
    this.hand.visible = this.raise > 0.02;
    this.hand.position.set(-0.155 - sway.x - bob.x, -0.115 + sway.y - bob.y - (1 - this.raise) * 0.24, -0.44 + this.kick * 0.05);
    this.hand.rotation.set(-(1 - this.raise) * 0.6 + this.kick * 0.2, -0.12 - sway.x * 1.4, sway.x);
    const charge = this.version >= 2 ? 1 - this.cooldown / PULSE.cooldown : 1;
    const level = this.on ? 0.35 + 0.65 * charge : 0.1;
    this.model.lenses.forEach((l) => l.material.color.setHex(this.spec.color).multiplyScalar(level + this.kick * 2));
    this.glow.material.opacity = Math.min(1, (this.on ? 0.25 : 0) + this.kick);
  }

  /** Drive the environment's lamp spot from Howard's eyes. */
  light(spot, eye, dir, wall = Infinity) {
    const { color, intensity, angle, range } = this.spec;
    // Eyes adjust: a beam on a near wall does not bleach it.
    this.iris += (Math.max(0.08, Math.min(1, (wall / 8) ** 1.25)) - this.iris) * 0.2;
    spot.color.setHex(color);
    spot.angle = angle;
    spot.distance = range * 1.4;
    spot.intensity = this.on ? this.iris * intensity * (this.version >= 2 ? 1 - 0.7 * (this.cooldown / PULSE.cooldown) : 1) : 0;
    spot.position.set(eye[0] - 0.12, eye[1] - 0.1, eye[2]);
    spot.target.position.set(eye[0] + dir[0] * 6, eye[1] + dir[1] * 6, eye[2] + dir[2] * 6);
  }

  /** How strongly the beam brings out ink at `pos` with normal `n`: 0..1. */
  reveals(eye, dir, pos, n) {
    if (!this.on || !this.spec.reveals) return 0;
    const d = pos.map((v, i) => v - eye[i]);
    const len = Math.hypot(...d);
    if (len > 13) return 0;
    const facing = -(d[0] * n[0] + d[1] * n[1] + d[2] * n[2]) / len;
    if (facing < 0.05) return 0;
    const off = Math.acos(Math.min(1, (d[0] * dir[0] + d[1] * dir[1] + d[2] * dir[2]) / len));
    return Math.max(0, Math.min(1, (this.spec.angle * 1.25 - off) / 0.2)) * Math.min(1, (13 - len) / 4) * Math.min(1, facing * 3);
  }
}
