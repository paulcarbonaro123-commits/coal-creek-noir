// Everything on the block that moves, burns, thaws, opens or gets picked up.
import * as THREE from 'three';
import { PROPS, CASSETTES, HATCH } from '../../data/map.js';
import { material, texture } from '../engine/textures.js';
import { boxMesh } from './geometry.js';

const flat = (color) => new THREE.MeshLambertMaterial({ color, flatShading: true });

export function glowQuad(size, color, opacity) {
  const m = new THREE.Mesh(
    new THREE.PlaneGeometry(size, size),
    new THREE.MeshBasicMaterial({ map: texture('blob'), color, transparent: true, opacity, blending: THREE.AdditiveBlending, depthWrite: false, fog: false }),
  );
  return m;
}

export class Props {
  constructor(scene) {
    this.scene = scene;
    this.time = 0;
    this.lidAngle = 0.55;
    this.hatchOpen = 0;
    this.gateOpen = 0;
    this.trunkOpen = 0;
    this.leverAngle = 0;
    this.#barrel();
    this.#dumpster();
    this.#hatch();
    this.#salt();
    this.#breaker();
    this.#cellar();
    this.#cassettes();
  }

  #put(object, x, y, z, parent = this.scene) {
    object.position.set(x, y, z);
    parent.add(object);
    return object;
  }

  #barrel() {
    const { x, z } = PROPS.barrel;
    const drum = new THREE.Mesh(new THREE.CylinderGeometry(0.33, 0.31, 0.95, 8, 1, true), material('rust', { side: THREE.DoubleSide }));
    this.#put(drum, x, 0.475, z);
    for (const y of [0.32, 0.64]) this.#put(new THREE.Mesh(new THREE.CylinderGeometry(0.345, 0.345, 0.04, 8, 1, true), flat(0x5a3a28)), x, y, z);
    this.embers = this.#put(new THREE.Mesh(new THREE.CircleGeometry(0.31, 8), new THREE.MeshBasicMaterial({ color: 0xff7a22 })), x, 0.78, z);
    this.embers.rotation.x = -Math.PI / 2;
    this.fireFrames = [0, 1, 2, 3].map((i) => texture(`fire_${i}`));
    this.fireMaterial = new THREE.MeshBasicMaterial({ map: this.fireFrames[0], alphaTest: 0.5, side: THREE.DoubleSide, fog: false });
    for (const r of [0, Math.PI / 2]) {
      const flame = this.#put(new THREE.Mesh(new THREE.PlaneGeometry(0.62, 0.95), this.fireMaterial), x, 1.2, z);
      flame.rotation.y = r + 0.4;
    }
    this.fireLight = this.#put(new THREE.PointLight(0xff7b2a, 30, 15, 1.35), x + 0.1, 1.5, z);
    this.fireGlow = this.#put(glowQuad(3.4, 0xff6a1e, 0.4), x, 1.2, z);
  }

  #dumpster() {
    const d = PROPS.dumpster;
    const skin = material('dumpster');
    const cx = (d.x0 + d.x1) / 2;
    const cz = (d.z0 + d.z1) / 2;
    const w = d.x1 - d.x0;
    const len = d.z1 - d.z0;
    this.#put(boxMesh(skin, [0.06, 1.2, len], { fit: true }), d.x0 + 0.03, 0.72, cz);
    this.#put(boxMesh(skin, [0.06, 1.2, len], { fit: true }), d.x1 - 0.03, 0.72, cz);
    this.#put(boxMesh(skin, [w, 1.2, 0.06], { fit: true }), cx, 0.72, d.z0 + 0.03);
    this.#put(boxMesh(skin, [w, 1.2, 0.06], { fit: true }), cx, 0.72, d.z1 - 0.03);
    this.#put(boxMesh(material('rust'), [w, 0.1, len]), cx, 0.15, cz);
    for (const [x, z, s] of [[-1.4, -13, 0.34], [-0.5, -14.6, 0.3], [-1.5, -14.6, 0.26]]) {
      this.#put(new THREE.Mesh(new THREE.IcosahedronGeometry(s, 0), flat(0x1c1c22)), x, 0.38, z);
    }
    const lid = new THREE.MeshLambertMaterial({ color: 0x23272b, flatShading: true });
    const half = len / 2;
    const closed = this.#put(new THREE.Group(), d.x1, d.h + 0.02, d.z1 - half / 2);
    this.#put(new THREE.Mesh(new THREE.BoxGeometry(w + 0.04, 0.05, half - 0.03), lid), -w / 2, 0.02, 0, closed);
    this.#put(new THREE.Mesh(new THREE.BoxGeometry(w - 0.1, 0.07, half - 0.15), material('snow')), -w / 2, 0.07, 0, closed);
    this.lid = this.#put(new THREE.Group(), d.x1, d.h + 0.02, d.z0 + half / 2);
    this.#put(new THREE.Mesh(new THREE.BoxGeometry(w + 0.04, 0.05, half - 0.03), lid), -w / 2, 0.02, 0, this.lid);
    this.lid.rotation.z = -this.lidAngle;
  }

  #hatch() {
    const H = HATCH;
    const mid = (H.x0 + H.x1) / 2;
    const width = H.x1 - H.x0;
    const rust = material('rust');

    // Concrete cheeks on either side.
    const side = new THREE.Shape([new THREE.Vector2(0, 0), new THREE.Vector2(3.1, 0), new THREE.Vector2(3.1, 0.88), new THREE.Vector2(0, 0.2)]);
    for (const x of [H.x0 - 0.12, H.x1]) {
      const g = new THREE.ExtrudeGeometry(side, { depth: 0.12, bevelEnabled: false });
      const m = new THREE.Mesh(g, material('concrete'));
      m.rotation.y = -Math.PI / 2;
      this.#put(m, x + 0.12, 0, H.z0 - 0.1);
    }
    this.#put(boxMesh(material('concrete'), [width, 0.2, 0.12]), mid, 0.1, H.z0 - 0.06);
    const slope = this.#put(new THREE.Group(), mid, 0.24, H.z0 - 0.05);
    slope.rotation.x = -0.213;
    this.doors = [-1, 1].map((s) => {
      const pivot = this.#put(new THREE.Group(), (s * width) / 2, 0, 0, slope);
      this.#put(boxMesh(rust, [width / 2 - 0.02, 0.06, 3.08], { fit: true }), (-s * width) / 4, 0, 1.54, pivot);
      for (const z of [0.5, 2.5]) this.#put(boxMesh(material('metal'), [width / 2 - 0.1, 0.03, 0.1]), (-s * width) / 4, 0.045, z, pivot);
      return { pivot, s };
    });
    this.latch = this.#put(new THREE.Group(), 0, 0.08, 0.95, slope);
    this.#put(boxMesh(material('metal'), [0.62, 0.05, 0.09]), 0, 0, 0, this.latch);
    this.#put(boxMesh(material('metal'), [0.07, 0.1, 0.3]), 0.12, 0.04, 0.05, this.latch);
    this.ice = this.#put(new THREE.Group(), 0, 0.08, 0.95, slope);
    const ice = material('ice', { transparent: true, opacity: 0.82 });
    for (const [x, y, z, sx, sy, sz] of [[0, 0, 0, 0.46, 0.13, 0.24], [0.26, -0.02, 0.2, 0.2, 0.09, 0.2], [-0.3, -0.03, -0.12, 0.22, 0.08, 0.16], [0.05, -0.05, -0.5, 0.12, 0.05, 0.4]]) {
      const lump = this.#put(new THREE.Mesh(new THREE.IcosahedronGeometry(1, 0), ice), x, y, z, this.ice);
      lump.scale.set(sx, sy, sz);
    }
    this.saltGrains = this.#put(new THREE.Group(), 0, 0.12, 0.95, slope);
    for (let i = 0; i < 16; i++) {
      this.#put(new THREE.Mesh(new THREE.BoxGeometry(0.03, 0.03, 0.03), flat(0xf2f2ee)), Math.sin(i * 5.1) * 0.42, 0.05 + (i % 3) * 0.02, Math.cos(i * 3.7) * 0.26, this.saltGrains);
    }
    this.saltGrains.visible = false;
    this.heatTape = new THREE.MeshBasicMaterial({ color: 0x1a1414 });
    this.#put(new THREE.Mesh(new THREE.BoxGeometry(0.05, 0.03, 1.3), this.heatTape), -0.28, 0.05, 0.75, slope);
    this.#put(new THREE.Mesh(new THREE.BoxGeometry(0.6, 0.03, 0.05), this.heatTape), 0, 0.05, 1.38, slope);
  }

  #salt() {
    const s = PROPS.salt;
    this.saltBag = this.#put(new THREE.Group(), s.x, s.y, s.z);
    const bag = this.#put(boxMesh(material('sack'), [0.42, 0.56, 0.24], { fit: true }), 0, 0.28, 0, this.saltBag);
    bag.rotation.set(-0.16, 0.35, 0.09);
    // Dusted over, so it reads as part of the doorway.
    const cap = this.#put(new THREE.Mesh(new THREE.BoxGeometry(0.4, 0.05, 0.24), material('snow')), 0.02, 0.57, -0.03, this.saltBag);
    cap.rotation.copy(bag.rotation);
  }

  #breaker() {
    const b = PROPS.breaker;
    this.#put(boxMesh(material('breaker'), [0.62, 0.84, 0.26], { fit: true }), b.x, b.y, b.z);
    this.lever = this.#put(new THREE.Group(), b.x + 0.36, b.y, b.z);
    this.#put(new THREE.Mesh(new THREE.BoxGeometry(0.06, 0.34, 0.07), flat(0x7e2a24)), 0, 0.15, 0, this.lever);
    this.lamp = new THREE.MeshBasicMaterial({ color: 0x3a0d0a });
    this.#put(new THREE.Mesh(new THREE.BoxGeometry(0.07, 0.07, 0.05), this.lamp), b.x - 0.2, b.y + 0.48, b.z);

    const f = PROPS.flood;
    this.floodFace = new THREE.MeshBasicMaterial({ color: 0x20242a });
    const head = this.#put(new THREE.Mesh(new THREE.BoxGeometry(0.5, 0.34, 0.24), [flat(0x33363c), flat(0x33363c), flat(0x33363c), this.floodFace, flat(0x33363c), this.floodFace]), f.x, f.y, f.z - 0.2);
    head.rotation.x = 0.5;
    this.floodLight = this.#put(new THREE.PointLight(0xdfe9ff, 0, 24, 1.2), f.x, f.y - 0.4, f.z - 1.2);
    this.floodGlow = this.#put(glowQuad(2.6, 0xcfe0ff, 0), f.x, f.y, f.z - 0.4);
  }

  #cellar() {
    const c = PROPS.cellarBulb;
    this.#put(new THREE.Mesh(new THREE.BoxGeometry(0.02, 0.4, 0.02), flat(0x111111)), c.x, c.y + 0.26, c.z);
    this.#put(new THREE.Mesh(new THREE.OctahedronGeometry(0.07), new THREE.MeshBasicMaterial({ color: 0xffe2a4 })), c.x, c.y, c.z);
    this.cellarLight = this.#put(new THREE.PointLight(0xffc878, 9, 11, 1.3), c.x, c.y - 0.1, c.z);

    const t = PROPS.trunk;
    const shell = material('metal');
    this.#put(boxMesh(shell, [1.5, 0.48, 0.95], { fit: true }), t.x, t.y + 0.24, t.z);
    this.trunkLid = this.#put(new THREE.Group(), t.x, t.y + 0.49, t.z + 0.46);
    this.#put(boxMesh(material('walnut'), [1.54, 0.14, 0.97], { fit: true }), 0, 0.06, -0.47, this.trunkLid);
    for (const dx of [-0.5, 0.5]) this.#put(new THREE.Mesh(new THREE.BoxGeometry(0.1, 0.2, 0.04), flat(0xb09a55)), dx, 0, -0.97, this.trunkLid);
    const tag = this.#put(boxMesh(material('paper'), [0.3, 0.02, 0.2], { fit: true }), 0.1, 0.145, -0.5, this.trunkLid);
    tag.rotation.y = 0.3;

    const g = PROPS.cage;
    this.gate = this.#put(new THREE.Group(), g.gate1, -3, g.z0);
    const gw = g.gate1 - g.gate0;
    this.#put(boxMesh(material('bars', { cutout: true }), [gw, 2.7, 0.07], { scale: 1.35 }), -gw / 2, 1.35, 0, this.gate);
    this.padlock = this.#put(new THREE.Group(), g.gate0 + 0.08, -1.85, g.z0 - 0.12);
    this.#put(boxMesh(flat(0x8d7a3c), [0.2, 0.22, 0.09]), 0, 0, 0, this.padlock);
    this.#put(new THREE.Mesh(new THREE.TorusGeometry(0.075, 0.018, 4, 8, Math.PI), flat(0x9ba0a8)), 0, 0.11, 0, this.padlock);
    this.lockFall = 0;

    const e = PROPS.evidence;
    this.#put(boxMesh(material('crate'), [0.8, 0.8, 0.6], { fit: true }), e.x, e.y + 0.4, e.z);
    this.file = this.#put(new THREE.Group(), e.x, e.y + 0.83, e.z);
    this.#put(new THREE.Mesh(new THREE.BoxGeometry(0.42, 0.04, 0.32), flat(0xb08d55)), 0, 0, 0, this.file);
    this.#put(boxMesh(material('paper'), [0.36, 0.015, 0.28], { fit: true }), 0.03, 0.03, -0.02, this.file);
    this.file.rotation.y = 0.2;
  }

  #cassettes() {
    this.tapes = CASSETTES.map((c) => {
      const g = this.#put(new THREE.Group(), c.x, c.y, c.z);
      this.#put(new THREE.Mesh(new THREE.BoxGeometry(0.24, 0.07, 0.16), flat(0x2a2a30)), 0, 0.035, 0, g);
      this.#put(boxMesh(material('cassette'), [0.17, 0.02, 0.11], { fit: true }), -0.02, 0.08, 0, g);
      const reels = [-0.06, 0.02].map((dx) => this.#put(new THREE.Mesh(new THREE.BoxGeometry(0.035, 0.012, 0.012), flat(0xe8e4d8)), dx, 0.096, 0.01, g));
      const led = new THREE.MeshBasicMaterial({ color: 0xc22018 });
      this.#put(new THREE.Mesh(new THREE.BoxGeometry(0.014, 0.014, 0.014), led), 0.095, 0.075, 0.05, g);
      g.rotation.y = 0.7;
      return { id: c.id, group: g, reels, led, taken: false };
    });
  }

  takeTape(id) {
    const t = this.tapes.find((k) => k.id === id);
    t.taken = true;
    t.group.visible = false;
  }

  /** Flicker level of the fire, 0.7..1.2, shared by light and sound. */
  get flicker() {
    const t = this.time;
    return 0.95 + Math.sin(t * 11.3) * 0.09 + Math.sin(t * 23.7) * 0.07 + Math.sin(t * 5.1) * 0.08;
  }

  update(dt, { puzzle, camera, player }) {
    this.time += dt;
    const ease = (v, target, rate) => v + (target - v) * Math.min(1, dt * rate);

    const f = this.flicker;
    this.fireMaterial.map = this.fireFrames[Math.floor(this.time * 9) % 4];
    this.fireLight.intensity = 30 * f;
    this.fireLight.position.x = PROPS.barrel.x + 0.1 + Math.sin(this.time * 9) * 0.05;
    this.embers.material.color.setRGB(1, 0.42 * f, 0.1);
    this.fireGlow.quaternion.copy(camera.quaternion);
    this.fireGlow.material.opacity = 0.34 * f;

    // The lid props open around Howard's head and drops when he does.
    this.lidAngle = ease(this.lidAngle, player.inDumpster ? (player.crouched ? 0.24 : 1.25) : 0.55, 7);
    this.lid.rotation.z = -this.lidAngle;

    this.hatchOpen = ease(this.hatchOpen, puzzle.latch === 'open' ? 1 : 0, 2.2);
    for (const { pivot, s } of this.doors) pivot.rotation.z = -s * 2.55 * this.hatchOpen;
    this.latch.visible = this.hatchOpen < 0.02;
    const left = 1 - puzzle.thaw;
    this.ice.visible = puzzle.thaw < 1 && puzzle.latch !== 'open';
    this.ice.scale.set(0.45 + 0.55 * left, Math.max(0.05, left), 0.45 + 0.55 * left);
    this.saltGrains.visible = Boolean(puzzle.saltUsed) && this.ice.visible;
    this.saltBag.visible = !puzzle.hasSalt && !puzzle.saltUsed;

    const on = puzzle.breakerOn;
    this.leverAngle = ease(this.leverAngle, on ? 2.5 : 0, 14);
    this.lever.rotation.x = this.leverAngle;
    this.lamp.color.setHex(on ? 0x4dff6a : 0x3a0d0a);
    const strike = on ? (Math.sin(this.time * 60) > 0.96 ? 0.75 : 1) : 0;
    this.floodLight.intensity = 46 * strike;
    this.floodFace.color.setHex(on ? 0xf2f6ff : 0x20242a);
    this.floodGlow.material.opacity = 0.55 * strike;
    this.floodGlow.quaternion.copy(camera.quaternion);
    this.heatTape.color.setHex(on ? 0xb8401c : 0x1a1414);

    this.trunkOpen = ease(this.trunkOpen, puzzle.weaponVersion > 1 ? 1 : 0, 4);
    this.trunkLid.rotation.x = 1.75 * this.trunkOpen;
    const broken = puzzle.cage === 'broken';
    this.gateOpen = ease(this.gateOpen, broken ? 1 : 0, 2.4);
    this.gate.rotation.y = -1.75 * this.gateOpen;
    if (broken && this.lockFall < 1) {
      this.lockFall = Math.min(1, this.lockFall + dt * 2.4);
      this.padlock.position.y = -1.85 - 1.08 * this.lockFall ** 2;
      this.padlock.position.z = PROPS.cage.z0 - 0.12 - this.lockFall * 0.5;
      this.padlock.rotation.set(this.lockFall * 7, 0, this.lockFall * 4.5);
    }
    this.file.visible = !puzzle.hasFile;

    for (const t of this.tapes) {
      if (t.taken) continue;
      for (const r of t.reels) r.rotation.y += dt * 5;
      t.led.color.setHex(this.time % 1.4 < 0.7 ? 0xd2281c : 0x4a100c);
    }
    this.cellarLight.intensity = 9 * (Math.sin(this.time * 3.3) * Math.sin(this.time * 19) > 0.93 ? 0.55 : 1);
  }
}
