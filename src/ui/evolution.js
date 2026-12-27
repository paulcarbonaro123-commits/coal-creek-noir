// V1 -> V2 evolution cutscene: a 1998 wireframe inspection chamber.
import * as THREE from 'three';
import { EVOLUTION_TIMELINE as T, EVOLUTION_CARD } from '../../data/weapons.js';
import { buildRevolver } from '../weapons/revolver.js';

const GREEN = 0x3dffa0;
const clamp01 = (v) => Math.max(0, Math.min(1, v));
/** Ease-out with a snap of overshoot. */
const snap = (t) => 1 + 2.7 * (t - 1) ** 3 + 1.7 * (t - 1) ** 2;

/** Which phase of the sequence `time` falls in. Pure. */
export function evolutionPhase(time) {
  let phase = null;
  for (const [name, at] of Object.entries(T)) if (time >= at) phase = name;
  return phase;
}

export class EvolutionSequence {
  constructor(audio, card) {
    this.audio = audio;
    this.card = card;
    this.running = false;
    this.scene = new THREE.Scene();
    this.scene.background = new THREE.Color(0x020504);
    this.scene.fog = new THREE.Fog(0x020504, 1.2, 4.2);
    this.camera = new THREE.PerspectiveCamera(42, 1, 0.01, 10);
    this.scene.add(new THREE.HemisphereLight(0xcfe8ff, 0x20302a, 2.6));
    const key = new THREE.DirectionalLight(0xffb060, 3);
    key.position.set(1, 1.4, 1);
    this.scene.add(key);
    this.#buildChamber();
    this.#buildSubject();
  }

  #buildChamber() {
    const verts = [];
    const S = 1.6;
    const line = (...v) => verts.push(...v);
    for (let i = -8; i <= 8; i++) {
      const k = (i / 8) * S;
      for (const y of [-0.8, 0.8]) line(k, y, -S, k, y, S, -S, y, k, S, y, k);
      line(k, -0.8, -S, k, 0.8, -S);
      line(-S, -0.8, k, -S, 0.8, k, S, -0.8, k, S, 0.8, k);
    }
    for (let i = -4; i <= 4; i++) {
      const y = i * 0.2;
      line(-S, y, -S, S, y, -S, -S, y, -S, -S, y, S, S, y, -S, S, y, S);
    }
    const g = new THREE.BufferGeometry();
    g.setAttribute('position', new THREE.Float32BufferAttribute(verts, 3));
    this.gridMaterial = new THREE.LineBasicMaterial({ color: 0x17724a, transparent: true });
    this.chamber = new THREE.LineSegments(g, this.gridMaterial);
    this.scene.add(this.chamber);

    // One ring marks the turntable, the other scans up and down the part.
    this.rings = [0.25, 0.21].map((r, i) => {
      const ring = new THREE.Mesh(new THREE.TorusGeometry(r, 0.0012, 3, 16), new THREE.MeshBasicMaterial({ color: GREEN, wireframe: true, transparent: true }));
      this.scene.add(ring);
      return ring;
    });
  }

  #buildSubject() {
    this.model = buildRevolver();
    this.pivot = new THREE.Group();
    this.model.root.position.set(0, 0.02, 0.05);
    this.pivot.add(this.model.root);
    this.scene.add(this.pivot);
    // Give every part its own fading solid and a wireframe twin.
    this.solids = [];
    this.wires = [];
    const meshes = [];
    this.model.root.traverse((o) => o.isMesh && meshes.push(o));
    for (const m of meshes) {
      m.material = m.material.clone();
      m.material.transparent = true;
      m.material.fog = false;
      this.solids.push(m.material);
      const wire = new THREE.LineSegments(new THREE.EdgesGeometry(m.geometry, 12), new THREE.LineBasicMaterial({ color: GREEN, transparent: true, fog: false }));
      m.add(wire);
      this.wires.push(wire.material);
    }
  }

  start(onDone) {
    this.running = true;
    this.time = 0;
    this.angle = 0.9;
    this.onDone = onDone;
    this.fired = new Set();
    this.audio.play('evolve_rise', { volume: 0.55, reverb: 0.6 });
    this.card.heading.textContent = EVOLUTION_CARD.heading;
    this.card.detail.textContent = EVOLUTION_CARD.detail;
    this.card.root.classList.add('on');
    this.card.root.classList.remove('titled');
    this.card.flash.style.opacity = 0;
    this.#pose();
  }

  /** The card is up: any key may dismiss it. */
  get skippable() {
    return this.running && this.time > T.title + 0.8;
  }

  finish() {
    if (!this.running) return;
    this.running = false;
    this.card.root.classList.remove('on', 'titled');
    this.onDone?.();
  }

  #once(name, fn) {
    if (this.time >= T[name] && !this.fired.has(name)) {
      this.fired.add(name);
      fn();
    }
  }

  update(dt) {
    if (!this.running) return;
    this.time += dt;
    const click = () => this.audio.play('evolve_snap', { volume: 0.6, reverb: 0.5 });
    // Parts land a beat after they start flying in.
    for (const part of ['barrel', 'sight', 'grip']) {
      if (this.time >= T[part] + 0.42 && !this.fired.has(part)) {
        this.fired.add(part);
        this.kick = 1;
        click();
      }
    }
    this.#once('flash', () => this.audio.play('evolve_flash', { volume: 0.7, reverb: 0.8 }));
    this.#once('title', () => this.card.root.classList.add('titled'));

    // Slow, then a frantic spin, then settle into profile.
    const t = this.time;
    if (t < T.flash) {
      const rate = 1.4 + 11 * clamp01((t - T.wireframe) / (T.flash - T.wireframe)) ** 1.6;
      this.angle += rate * dt;
    } else {
      const profile = Math.ceil((this.angle - Math.PI / 2) / (Math.PI * 2)) * Math.PI * 2 + Math.PI / 2;
      this.settle ??= profile;
      this.angle += (this.settle + Math.sin((t - T.flash) * 0.9) * 0.22 - this.angle) * Math.min(1, dt * 4);
    }
    if (t < T.flash) this.settle = null;
    this.kick = Math.max(0, (this.kick ?? 0) - dt * 4);
    this.#pose();
    if (t >= T.done) this.finish();
  }

  #pose() {
    const t = this.time;
    const m = this.model;
    const wire = t < T.flash ? clamp01((t - T.wireframe) / 0.7) : 1 - clamp01((t - T.flash) / 0.5);
    for (const s of this.solids) s.opacity = 1 - 0.94 * wire;
    for (const w of this.wires) {
      w.opacity = 0.12 + 0.88 * wire;
      w.color.setHex(t < T.flash ? GREEN : 0xffc070);
    }

    const fly = (part, at, from) => {
      const k = clamp01((t - at) / 0.42);
      part.visible = t >= at;
      part.position.set(...from.map((v) => v * (1 - snap(k))));
    };
    m.barrelV1.visible = t < T.barrel + 0.3;
    m.gripV1.visible = t < T.grip + 0.3;
    m.barrelV1.position.z = -0.35 * clamp01((t - T.barrel) / 0.3) ** 2;
    m.gripV1.position.y = -0.35 * clamp01((t - T.grip) / 0.3) ** 2;
    fly(m.barrelV2, T.barrel, [0, 0, -0.7]);
    fly(m.sightV2, T.sight, [0, 0.5, 0]);
    fly(m.gripV2, T.grip, [0, -0.5, 0.2]);
    m.cylinder.rotation.z = t * 3;

    this.pivot.rotation.set(0.16 * Math.sin(t * 0.8), this.angle, 0.1);
    this.pivot.scale.setScalar(1 + 0.12 * (this.kick ?? 0));
    const near = clamp01(t / 2);
    this.camera.position.set(0, 0.07, 0.82 - 0.22 * near * near * (3 - 2 * near));
    this.camera.lookAt(0, -0.005, 0);
    this.gridMaterial.opacity = clamp01(t / 0.8);
    this.chamber.rotation.y = -t * 0.12;
    this.rings.forEach((r, i) => {
      r.rotation.set(Math.PI / 2, 0, t * (i ? -0.7 : 0.9));
      r.position.y = i ? Math.sin(t * 1.9) * 0.13 : -0.17;
      r.material.opacity = 0.55 * clamp01((t - 0.6) / 0.8);
    });
    this.card.root.style.setProperty('--dim', String(1 - clamp01(t / 0.7)));
    const flash = t >= T.flash ? Math.exp(-(t - T.flash) * 3.4) : 0;
    this.card.flash.style.opacity = flash.toFixed(3);
  }

  render(renderer, aspect) {
    if (this.camera.aspect !== aspect) {
      this.camera.aspect = aspect;
      // Keep the whole gun in frame on narrow windows.
      this.camera.fov = aspect < 1.2 ? 60 : 42;
      this.camera.updateProjectionMatrix();
    }
    renderer.render(this.scene, this.camera);
  }
}
