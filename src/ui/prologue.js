// The opening scene: cuts and slow camera moves over the level itself, Howard's voice over the top, and the cast by his car.
// It cannot be skipped the first time. After that Space or Enter ends it like any other cutscene.
import { VOICES } from '../data/dialogue.js';
import { SKIP_PROMPT } from '../../data/weapons.js';
import { poseClutch, poseIdle, poseLean, poseLook, poseShield, poseTalk } from '../world/humanoid.js';

export const lineSeconds = (text) => 1.6 + text.length * 0.056;
const FADE = 0.9;
const HEAD = 1.6;

export class PrologueScene {
  constructor(doc, { hud, audio }) {
    this.bars = doc.getElementById('letterbox');
    this.skip = doc.getElementById('skip');
    this.hud = hud;
    this.audio = audio;
    this.running = false;
  }

  /**
   * lines: [{ shot, who, over, text }], `over` for Howard's voice over the picture.
   * shots, places: PROLOGUE_SHOTS and PROLOGUE_CAST. cast: { who: rig }. card: [small, big, under].
   */
  start({ lines, shots, places, cast, card }, onDone, { skippable = false } = {}) {
    Object.assign(this, { lines, shots, places, cast, onDone, skippable });
    this.running = true;
    this.index = -1;
    this.left = 0;
    this.closing = 0;
    this.shot = null;
    // A shot lasts as long as the lines that name it, one after another.
    this.runs = [];
    lines.forEach((line, i) => {
      const last = this.runs.at(-1);
      if (last && lines[i - 1].shot === line.shot) last.seconds += lineSeconds(line.text);
      else this.runs.push({ from: i, shot: line.shot, seconds: lineSeconds(line.text) });
    });
    this.bars.classList.add('on');
    this.skip.textContent = SKIP_PROMPT;
    this.skip.classList.toggle('on', skippable);
    this.hud.fadeLevel = 1;
    this.hud.fade(0);
    if (card) this.hud.card(...card, 7);
    this.#next();
  }

  get speaking() {
    const line = this.lines[this.index];
    return line && !line.over && this.talk > 0 ? line.who : null;
  }

  #next() {
    this.index += 1;
    if (this.index >= this.lines.length) {
      this.closing = FADE;
      this.hud.fade(1);
      return;
    }
    const line = this.lines[this.index];
    const run = this.runs.findLast((r) => r.from <= this.index);
    if (run.from === this.index) {
      this.shot = this.shots[line.shot];
      this.run = run;
      this.shotTime = 0;
      this.#place(this.shot.cast);
    }
    this.left = lineSeconds(line.text);
    this.talk = line.over ? 0 : line.text.length * 0.045;
    this.syllable = 0;
    const voice = VOICES[line.who];
    if (line.over) this.hud.think(line.text, this.left - 0.15);
    else this.hud.speak(voice.name, line.text, voice.color, this.left - 0.15);
  }

  /** Stand everybody where this shot wants them. */
  #place(group) {
    if (group === this.group) return;
    this.group = group;
    for (const [who, rig] of Object.entries(this.cast)) {
      const at = this.places[group]?.[who];
      rig.root.visible = Boolean(at);
      if (!at) continue;
      rig.root.position.set(at.x, at.y, at.z);
      rig.root.rotation.y = at.yaw;
      rig.pose = at.pose;
      rig.drape.last = null; // put there, not walked there
    }
  }

  /** Space or Enter, once it has been seen. */
  skipNow() {
    if (this.running && this.skippable) this.finish();
  }

  finish() {
    if (!this.running) return;
    this.running = false;
    this.group = null;
    for (const rig of Object.values(this.cast)) rig.root.visible = false;
    this.bars.classList.remove('on');
    this.skip.classList.remove('on');
    this.hud.hush();
    this.onDone?.();
  }

  update(dt) {
    if (!this.running) return;
    this.#act(dt);
    if (this.closing > 0) {
      this.closing -= dt;
      if (this.closing <= 0) this.finish();
      return;
    }
    this.shotTime += dt;
    this.left -= dt;
    this.talk -= dt;
    this.syllable -= dt;
    const line = this.lines[this.index];
    if (this.speaking && this.syllable <= 0) {
      this.syllable = 0.12 + Math.random() * 0.1;
      const { x, y, z } = this.cast[line.who].root.position;
      this.audio.syllable([x, y + HEAD, z], VOICES[line.who].pitch);
    }
    if (this.left <= 0 && !(this.left > -5 && this.audio.voice?.saying(line.text))) this.#next();
  }

  /** Breathing, leaning, talking with their hands, and looking at whoever has the floor. */
  #act(dt) {
    const speaker = this.speaking;
    const head = (who) => {
      const { x, y, z } = this.cast[who].root.position;
      return [x, y + HEAD, z];
    };
    for (const [who, rig] of Object.entries(this.cast)) {
      if (!rig.root.visible) continue;
      poseIdle(rig, dt);
      if (rig.pose === 'lean') poseLean(rig);
      else if (rig.pose === 'clutch') poseClutch(rig);
      else if (rig.pose === 'shield') poseShield(rig);
      poseTalk(rig, speaker === who, VOICES[who].gesture, dt);
      const other = speaker && speaker !== who && this.cast[speaker]?.root.visible ? speaker : who === 'howard' ? null : 'howard';
      poseLook(rig, other && this.cast[other].root.visible ? head(other) : null, 0.85, dt);
    }
  }

  placeCamera(camera) {
    const { from, to = from, look, lookTo = look, fov = 74 } = this.shot;
    const t = Math.min(1, this.shotTime / this.run.seconds);
    const k = t * t * (3 - 2 * t);
    const mix = (a, b) => a.map((v, i) => v + (b[i] - v) * k);
    camera.position.set(...mix(from, to));
    camera.lookAt(...mix(look, lookTo));
    if (camera.fov !== fov) {
      camera.fov = fov;
      camera.updateProjectionMatrix();
    }
  }
}
