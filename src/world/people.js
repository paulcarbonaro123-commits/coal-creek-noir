// Low-poly townspeople: the two arguing locals and the liquor store's steady trade.
import * as THREE from 'three';
import { PROPS } from '../../data/map.js';
import { ARGUMENT, GUNSHOT_REACTION, LOCALS } from '../../data/dialogue.js';
import { material, texture } from '../engine/textures.js';
import { boxGeometry } from './geometry.js';

const HEARING_DISTANCE = 11;
const SUBTITLE_DISTANCE = 9;

export function buildPerson({ coat, pants = 0x2b2d36, hat = 'knit', hatColor = 0x7a2f2a, skin = 0xffffff, build = 1 }) {
  const root = new THREE.Group();
  const flat = (color) => new THREE.MeshLambertMaterial({ color, flatShading: true });
  const coatMat = material('coat', { color: coat });
  const part = (geometry, mat, x, y, z, parent = root) => {
    const m = new THREE.Mesh(geometry, mat);
    m.position.set(x, y, z);
    parent.add(m);
    return m;
  };
  const limb = (x, y, size, mat, end) => {
    const pivot = new THREE.Group();
    pivot.position.set(x, y, 0);
    root.add(pivot);
    part(new THREE.BoxGeometry(...size), mat, 0, -size[1] / 2, 0, pivot);
    part(new THREE.BoxGeometry(...end.size), end.mat, 0, -size[1] - end.size[1] / 2 + 0.02, end.z, pivot);
    return pivot;
  };

  const boot = flat(0x18171a);
  const legs = [-1, 1].map((s) => limb(s * 0.11, 0.8, [0.16, 0.7, 0.18], flat(pants), { size: [0.17, 0.12, 0.3], mat: boot, z: 0.05 }));
  const torso = part(new THREE.CylinderGeometry(0.21 * build, 0.29 * build, 0.84, 7), coatMat, 0, 1.06, 0);
  torso.scale.z = 0.78;
  part(new THREE.CylinderGeometry(0.15, 0.18, 0.12, 7), coatMat, 0, 1.48, 0); // collar
  const arms = [-1, 1].map((s) => limb(s * 0.27 * build, 1.42, [0.13, 0.52, 0.15], coatMat, { size: [0.11, 0.12, 0.12], mat: flat(0x2a2522), z: 0 }));

  const head = new THREE.Group();
  head.position.set(0, 1.62, 0);
  root.add(head);
  const plain = flat(new THREE.Color(0xc6987c).multiply(new THREE.Color(skin)));
  const face = new THREE.MeshLambertMaterial({ map: texture('face'), color: skin, flatShading: true });
  part(boxGeometry(0.22, 0.27, 0.23, { fit: true }), [plain, plain, plain, plain, face, plain], 0, 0.02, 0, head);
  if (hat === 'knit') {
    part(new THREE.CylinderGeometry(0.1, 0.155, 0.16, 7), material('knit', { color: hatColor }), 0, 0.19, -0.01, head);
  } else if (hat === 'cap') {
    part(new THREE.CylinderGeometry(0.13, 0.15, 0.12, 7), flat(hatColor), 0, 0.19, -0.01, head);
    part(new THREE.BoxGeometry(0.2, 0.025, 0.14), flat(hatColor), 0, 0.15, 0.17, head);
  } else {
    part(new THREE.BoxGeometry(0.25, 0.2, 0.2), flat(hatColor), 0, 0.12, -0.05, head); // hood
  }

  const shadow = new THREE.Mesh(
    new THREE.PlaneGeometry(1, 1),
    new THREE.MeshBasicMaterial({ map: texture('blob'), color: 0x000000, transparent: true, opacity: 0.6, depthWrite: false }),
  );
  shadow.rotation.x = -Math.PI / 2;
  shadow.position.y = 0.035;
  root.add(shadow);

  return { root, legs, arms, torso, head, shadow, phase: 0 };
}

/** Swing limbs for a walk of `moved` meters. */
export function walkCycle(person, moved, dt) {
  person.phase += moved * 4.1;
  const amount = moved > 0.0005 ? 0.55 : 0;
  person.swing = (person.swing ?? 0) + (amount - (person.swing ?? 0)) * Math.min(1, dt * 9);
  const a = Math.sin(person.phase) * person.swing;
  person.legs[0].rotation.x = a;
  person.legs[1].rotation.x = -a;
  person.arms[0].rotation.x = -a * 0.8;
  person.arms[1].rotation.x = a * 0.8;
}

export class Locals {
  constructor(scene) {
    const { x, y, z } = PROPS.locals;
    this.pos = [x, y + 1.6, z];
    this.people = {
      walt: buildPerson({ coat: 0x8a6d43, hat: 'cap', hatColor: 0x3f5a3c, build: 1.16 }),
      denny: buildPerson({ coat: 0x3f5570, hat: 'knit', hatColor: 0xa03a30, skin: 0xffeee0 }),
    };
    this.people.walt.root.position.set(x - 0.6, y, z);
    this.people.walt.root.rotation.y = Math.PI / 2 - 0.18;
    this.people.denny.root.position.set(x + 0.6, y, z);
    this.people.denny.root.rotation.y = -Math.PI / 2 + 0.18;
    for (const p of Object.values(this.people)) scene.add(p.root);
    this.index = -1;
    this.script = ARGUMENT;
    this.remaining = 0;
    this.gap = 0.6;
    this.syllable = 0;
    this.time = 0;
    this.speaker = null;
  }

  /** They notice gunfire. Briefly. */
  hearGunshot() {
    if (this.script === GUNSHOT_REACTION) return;
    this.resume = this.index;
    this.script = GUNSHOT_REACTION;
    this.index = -1;
    this.remaining = 0;
    this.gap = 1.1;
    this.speaker = null;
  }

  update(dt, { ear, audio, hud }) {
    this.time += dt;
    const distance = Math.hypot(ear[0] - this.pos[0], ear[1] - this.pos[1], ear[2] - this.pos[2]);
    if (distance < 26) this.#talk(dt, distance, audio, hud);
    for (const [id, p] of Object.entries(this.people)) {
      const talking = this.speaker === id;
      const t = this.time + (id === 'walt' ? 0 : 3);
      p.torso.rotation.z = Math.sin(t * 0.9) * 0.02;
      p.head.rotation.x = talking ? Math.sin(t * 9) * 0.07 : Math.sin(t * 0.7) * 0.03;
      p.head.rotation.y = Math.sin(t * 0.43) * 0.16;
      const lift = talking && id === 'denny' ? -0.55 - Math.sin(t * 4.2) * 0.4 : talking ? -0.25 - Math.sin(t * 3) * 0.2 : -0.12;
      p.arms[1].rotation.x += (lift - p.arms[1].rotation.x) * Math.min(1, dt * 7);
      p.arms[0].rotation.x = -0.1;
    }
  }

  #talk(dt, distance, audio, hud) {
    if (this.gap > 0) {
      this.gap -= dt;
      return;
    }
    this.remaining -= dt;
    if (this.remaining <= 0) {
      this.index += 1;
      if (this.index >= this.script.length) {
        if (this.script === GUNSHOT_REACTION) {
          this.script = ARGUMENT;
          this.index = this.resume;
          this.gap = 0.8;
          this.speaker = null;
          return;
        }
        this.index = 0;
      }
      const line = this.script[this.index];
      this.remaining = 1.5 + line.text.length * 0.052;
      this.talkFor = Math.min(this.remaining - 0.5, 0.35 + line.text.length * 0.045);
      this.speaker = line.who;
      this.announced = false;
      if (this.index === 0 && this.script === ARGUMENT) this.gap = 0.4;
    }
    const line = this.script[this.index];
    const who = LOCALS[line.who];
    if (!this.announced && distance < SUBTITLE_DISTANCE) {
      this.announced = true;
      hud.speak(who.name, line.text, who.color, this.remaining - 0.2);
    }
    this.talkFor -= dt;
    if (this.talkFor <= 0) {
      this.speaker = null;
      return;
    }
    this.speaker = line.who;
    this.syllable -= dt;
    if (this.syllable <= 0) {
      this.syllable = 0.12 + Math.random() * 0.1;
      if (distance < HEARING_DISTANCE * 1.6) audio.syllable(this.people[line.who].root.position.toArray().map((v, i) => (i === 1 ? v + 1.6 : v)), who.pitch);
    }
  }
}

/** Someone is always on the way to, or from, the liquor store. */
export class Customer {
  constructor(scene, world) {
    this.world = world;
    this.person = buildPerson({ coat: 0x5c5148, pants: 0x3a3630, hat: 'hood', hatColor: 0x4a4440 });
    this.bag = new THREE.Mesh(new THREE.BoxGeometry(0.16, 0.3, 0.14), new THREE.MeshLambertMaterial({ color: 0xa07c4c, flatShading: true }));
    this.bag.position.set(0, -0.68, 0.08);
    this.person.arms[1].add(this.bag);
    scene.add(this.person.root);
    this.route = [[36, 6.2], [-4.4, 6.2], [-5, 7.75]];
    this.#restart();
    this.pos.x = 14; // already on the way when the game starts
  }

  #restart() {
    this.leg = 1;
    this.inbound = true;
    this.pos = { x: this.route[0][0], z: this.route[0][1] };
    this.wait = 0;
    this.person.root.visible = true;
    this.bag.visible = false;
  }

  /** Bounds for aim checks, or null while inside the store. */
  get bounds() {
    if (!this.person.root.visible) return null;
    const { x, y, z } = this.person.root.position;
    return { min: [x - 0.35, y, z - 0.35], max: [x + 0.35, y + 1.85, z + 0.35] };
  }

  update(dt, player, audio) {
    if (this.wait > 0) {
      this.wait -= dt;
      if (this.wait > 0) return;
      if (this.inbound) {
        this.inbound = false;
        this.leg = 1;
        this.pos = { x: -5, z: 7.75 };
        this.bag.visible = true;
        this.person.root.visible = true;
        audio.playAt('door_bell', [-5, 2.2, 7.6], { volume: 0.4, ref: 2.5 });
      } else if (Math.hypot(player.x - this.route[0][0], player.z - this.route[0][1]) > 24) this.#restart();
      else this.wait = 3;
      return;
    }
    const [tx, tz] = this.route[this.leg];
    const dx = tx - this.pos.x;
    const dz = tz - this.pos.z;
    const d = Math.hypot(dx, dz);
    const ahead = Math.hypot(player.x - (this.pos.x + (dx / (d || 1)) * 0.7), player.z - (this.pos.z + (dz / (d || 1)) * 0.7));
    const step = ahead < 0.75 ? 0 : Math.min(d, 1.15 * dt);
    if (d < 0.05) {
      if (this.inbound && this.leg < 2) this.leg = 2;
      else if (!this.inbound && this.leg > 0) this.leg = 0;
      if ((this.inbound && Math.hypot(this.pos.x + 5, this.pos.z - 7.75) < 0.1) || (!this.inbound && this.pos.x > 35.9)) {
        this.person.root.visible = false;
        this.wait = this.inbound ? 7 : 10;
        if (this.inbound) audio.playAt('door_bell', [-5, 2.2, 7.6], { volume: 0.4, ref: 2.5 });
      }
    } else {
      this.pos.x += (dx / d) * step;
      this.pos.z += (dz / d) * step;
      this.person.root.rotation.y = Math.atan2(dx, dz);
    }
    const y = this.world.support(this.pos.x, this.pos.z, 0.2)?.y ?? 0;
    this.person.root.position.set(this.pos.x, y, this.pos.z);
    walkCycle(this.person, step, dt);
  }
}
