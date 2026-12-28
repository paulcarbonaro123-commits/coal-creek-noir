// Gear cutscene: a wireframe inspection chamber. Space or Enter skips it at any time.
import * as THREE from 'three';
import { EVOLUTION_CARDS, EVOLUTION_TIMELINE as T, SKIP_PROMPT } from '../../data/weapons.js';
import { buildLamp, lampStages } from '../weapons/lamp.js';
import { buildCoachman, coachmanStages } from '../weapons/coachman.js';
import { bootStages, buildBoot, hookStages } from '../weapons/moves.js';
import { buildGloves, gloveStages } from '../weapons/gloves.js';
import { buildRevolver, revolverStages, subsonicStages } from '../weapons/revolver.js';

const GREEN = 0x3dffa0;
const SUBJECTS = {
  revolver: () => revolverStages(buildRevolver()), lamp: () => lampStages(buildLamp()),
  revolver3: () => subsonicStages(buildRevolver()), gloves: () => gloveStages(buildGloves()),
  kick: () => bootStages(buildBoot()), hook: () => hookStages(), coachman: () => coachmanStages(buildCoachman()),
};
export const SKIP_KEYS = ['Space', 'Enter'];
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
    this.subjects = {};
    this.sounds = [];
    this.#buildChamber();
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

  /** Build a tool the first time it evolves. */
  #subject(kind) {
    if (this.subjects[kind]) return this.subjects[kind];
    const stages = SUBJECTS[kind]();
    const pivot = new THREE.Group();
    stages.root.position.set(...stages.offset);
    pivot.add(stages.root);
    this.scene.add(pivot);
    // Give every part its own fading solid and a wireframe twin.
    const solids = [];
    const wires = [];
    const meshes = [];
    stages.root.traverse((o) => o.isMesh && meshes.push(o));
    for (const m of meshes) {
      m.material = m.material.clone();
      m.material.transparent = true;
      m.material.fog = false;
      solids.push(m.material);
      const wire = new THREE.LineSegments(new THREE.EdgesGeometry(m.geometry, 12), new THREE.LineBasicMaterial({ color: GREEN, transparent: true, fog: false }));
      m.add(wire);
      wires.push(wire.material);
    }
    this.subjects[kind] = { stages, pivot, solids, wires };
    return this.subjects[kind];
  }

  #play(name, opts) {
    this.sounds.push(this.audio.play(name, opts));
  }

  start(kind, onDone) {
    this.running = true;
    this.kind = kind;
    this.subject = this.#subject(kind);
    for (const [k, s] of Object.entries(this.subjects)) s.pivot.visible = k === kind;
    this.time = 0;
    this.angle = 0.9;
    this.onDone = onDone;
    this.fired = new Set();
    this.#play('evolve_rise', { volume: 0.55, reverb: 0.6 });
    this.card.heading.textContent = EVOLUTION_CARDS[kind].heading;
    this.card.detail.textContent = EVOLUTION_CARDS[kind].detail;
    if (this.card.skip) this.card.skip.textContent = SKIP_PROMPT;
    this.card.root.classList.add('on');
    this.card.root.classList.remove('titled');
    this.card.flash.style.opacity = 0;
    this.#pose();
  }

  /** Ends the sequence, by itself or because the player skipped it. The upgrade is applied either way. */
  finish() {
    if (!this.running) return;
    this.running = false;
    for (const s of this.sounds) s?.stop?.(0.12);
    this.sounds.length = 0;
    this.card.flash.style.opacity = 0;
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
    const click = () => this.#play('evolve_snap', { volume: 0.6, reverb: 0.5 });
    // Parts land a beat after they start flying in.
    for (const part of ['barrel', 'sight', 'grip']) {
      if (this.time >= T[part] + 0.42 && !this.fired.has(part)) {
        this.fired.add(part);
        this.kick = 1;
        click();
      }
    }
    this.#once('flash', () => this.#play('evolve_flash', { volume: 0.7, reverb: 0.8 }));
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
    const { stages, pivot, solids, wires } = this.subject;
    const wire = t < T.flash ? clamp01((t - T.wireframe) / 0.7) : 1 - clamp01((t - T.flash) / 0.5);
    for (const s of solids) s.opacity = 1 - 0.94 * wire;
    for (const w of wires) {
      w.opacity = 0.12 + 0.88 * wire;
      w.color.setHex(t < T.flash ? GREEN : 0xffc070);
    }

    const fly = (part, at, from) => {
      const k = clamp01((t - at) / 0.42);
      part.visible = t >= at;
      part.position.set(...from.map((v) => v * (1 - snap(k))));
    };
    for (const [part, beat, away] of stages.out) {
      const k = clamp01((t - T[beat]) / 0.3) ** 2;
      part.visible = t < T[beat] + 0.3;
      part.position.set(...away.map((v) => v * k));
    }
    for (const [part, beat, from] of stages.in) fly(part, T[beat], from);
    if (stages.spinner) stages.spinner.rotation.z = t * 3;

    pivot.rotation.set(0.16 * Math.sin(t * 0.8), this.angle, 0.1);
    pivot.scale.setScalar(stages.zoom * (1 + 0.12 * (this.kick ?? 0)));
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
