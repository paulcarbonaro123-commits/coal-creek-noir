// Found footage on a tube television: a 4:3 camcorder picture, worn tape and all. One player, any tape in src/data/vhsTapes.js.
// footageAt() is pure: what the tape shows at a given second. VhsPlayer owns the picture, the sound and the way out.
import { VOICES } from '../data/dialogue.js';
import { SKIP_PROMPT } from '../../data/weapons.js';
import { rng } from '../engine/random.js';
import { paintEvelyn, paintLights, paintRoom, paintTable, paintWarmth, ROOM } from './diningRoom.js';

/** What tape can hold, and what the tube makes of it. */
export const TAPE = { w: 320, h: 240 };
export const TUBE = { w: 640, h: 480 };
const FRAME = 1 / 30;
const NOISE_FRAMES = 4;

const ease = (k) => k * k * (3 - 2 * k);
export const captionSeconds = (text) => 1.8 + text.length * 0.062;

/** Everything about second `time`: where the camera is, who is talking, how bad the tracking is. */
export function footageAt(footage, time) {
  const next = footage.shots.findIndex((s) => s.at > time);
  const b = footage.shots.at(next === -1 ? -1 : next);
  const a = next > 0 ? footage.shots[next - 1] : b;
  const k = b.at > a.at ? ease((time - a.at) / (b.at - a.at)) : 1;
  // A hand is never quite still. This one is steadier than it should be.
  const sway = [Math.sin(time * 0.9) * 5 + Math.sin(time * 2.1) * 1.6, Math.sin(time * 0.7 + 1) * 4 + Math.cos(time * 1.7) * 1.4, 0];
  const view = a.view.map((v, i) => v + (b.view[i] - v) * k + sway[i]);
  const width = Math.min(ROOM.w, view[2]);
  const height = (width * TAPE.h) / TAPE.w;
  const line = footage.lines.findLast((l) => l.at <= time);
  const glitch = footage.glitches.find((g) => time >= g.at && time < g.at + g.for);
  return {
    view: [Math.min(ROOM.w - width, Math.max(0, view[0])), Math.min(ROOM.h - height, Math.max(0, view[1])), width, height],
    line: line && time < line.at + captionSeconds(line.text) ? line : null,
    glitch: glitch ? glitch.strength * Math.sin(((time - glitch.at) / glitch.for) * Math.PI) ** 0.5 : 0,
    pulled: time >= footage.chair,
    empty: time >= footage.empty[0] && time < footage.empty[1],
    over: time >= footage.seconds,
  };
}

/** The counter on the machine. It runs. The date in the picture does not. */
export const counter = (time) => `SP 0:${String(Math.floor(time / 60)).padStart(2, '0')}:${String(Math.floor(time % 60)).padStart(2, '0')}`;

export class VhsPlayer {
  constructor(doc, audio) {
    this.doc = doc;
    this.audio = audio;
    this.root = doc.getElementById('vhs');
    this.canvas = doc.getElementById('vhs-screen');
    this.caption = doc.getElementById('vhs-caption');
    this.skip = doc.getElementById('skip');
    this.g = this.canvas.getContext?.('2d') ?? null;
    this.running = false;
    this.random = rng(25);
  }

  start(footage, onDone = () => {}) {
    if (this.running) this.close();
    Object.assign(this, { footage, onDone, running: true, time: 0, spoken: 0, sounded: 0, drawn: -1, murmur: 0, state: footageAt(footage, 0) });
    this.#paint();
    this.canvas.setAttribute('aria-label', `${footage.label} ${footage.osd}`);
    this.caption.textContent = '';
    this.root.classList.add('on');
    this.skip.textContent = SKIP_PROMPT;
    this.skip.classList.add('on');
    this.audio.play('vcr_load', { volume: 0.55 });
    this.hum = this.audio.play('vcr_hum', { volume: 0.2, loop: true });
    this.#draw();
  }

  /** The end of the tape, or the end of somebody's patience. Leaves nothing playing. */
  close() {
    if (!this.running) return;
    this.running = false;
    this.hum?.stop(0.1);
    this.hum = null;
    this.audio.voice?.stop();
    this.audio.play('vcr_eject', { volume: 0.45 });
    this.root.classList.remove('on');
    this.skip.classList.remove('on');
    this.caption.textContent = '';
    this.onDone();
  }

  update(dt) {
    if (!this.running) return;
    const { footage } = this;
    this.time += dt;
    this.state = footageAt(footage, this.time);
    while (this.sounded < footage.sounds.length && footage.sounds[this.sounded].at <= this.time) {
      const { name, volume, rate = 1 } = footage.sounds[this.sounded++];
      this.audio.play(name, { volume, rate, reverb: 0.12 });
    }
    while (this.spoken < footage.lines.length && footage.lines[this.spoken].at <= this.time) {
      const { text } = footage.lines[this.spoken++];
      this.audio.voice?.say(text, { speaker: footage.speaker, volume: footage.volume });
    }
    this.#mutter(dt);
    const said = this.state.line?.text ?? '';
    if (this.caption.textContent !== said) this.caption.textContent = said;
    if (this.state.over) this.close();
    else if (this.time - this.drawn >= FRAME) this.#draw();
  }

  /** With no voice to read her lines, she is a murmur through a small speaker. */
  #mutter(dt) {
    const { line } = this.state;
    if (!line || this.audio.voice?.speaking || this.time > line.at + line.text.length * 0.055) return;
    this.murmur -= dt;
    if (this.murmur > 0) return;
    this.murmur = 0.17;
    this.audio.play(`murmur_${Math.floor(Math.random() * 5)}`, { volume: 0.1, rate: (VOICES[this.footage.speaker].pitch / 110) * (0.95 + Math.random() * 0.12) });
  }

  // -------------------------------------------------------------- picture ----

  #sheet(w, h, paint) {
    const c = this.doc.createElement('canvas');
    c.width = w;
    c.height = h;
    paint(c.getContext('2d'));
    return c;
  }

  /** Once per player: the room both ways, the table, the snow on the tape and the tube's own lines. */
  #paint() {
    if (!this.g || this.sheets) return;
    const { random } = this;
    const speckle = () => this.#sheet(TAPE.w, TAPE.h, (g) => {
      const image = g.createImageData(TAPE.w, TAPE.h);
      for (let y = 0; y < TAPE.h; y++) {
        for (let x = 0; x < TAPE.w; x++) {
          const i = (y * TAPE.w + x) * 4;
          // Tape noise runs along the line, not in dots.
          const v = x % 3 ? image.data[i - 4] : random() * 255;
          image.data.set([v, v, v, 255], i);
        }
      }
      g.putImageData(image, 0, 0);
    });
    this.sheets = {
      rooms: [false, true].map((pulled) => this.#sheet(ROOM.w, ROOM.h, (g) => paintRoom(g, pulled))),
      table: this.#sheet(ROOM.w, ROOM.h, paintTable),
      warmth: this.#sheet(ROOM.w, ROOM.h, paintWarmth),
      noise: Array.from({ length: NOISE_FRAMES }, speckle),
      tube: this.#sheet(TUBE.w, TUBE.h, (g) => {
        g.fillStyle = 'rgb(0 0 0 / 0.26)';
        for (let y = 0; y < TUBE.h; y += 3) g.fillRect(0, y, TUBE.w, 1);
        const edge = g.createRadialGradient(TUBE.w / 2, TUBE.h / 2, TUBE.h * 0.34, TUBE.w / 2, TUBE.h / 2, TUBE.w * 0.64);
        edge.addColorStop(0, 'rgb(0 0 0 / 0)');
        edge.addColorStop(1, 'rgb(0 0 0 / 0.72)');
        g.fillStyle = edge;
        g.fillRect(0, 0, TUBE.w, TUBE.h);
      }),
    };
    this.tape = this.#sheet(TAPE.w, TAPE.h, () => {});
  }

  /** The scene, at tape resolution. */
  #film() {
    const g = this.tape.getContext('2d');
    const { sheets, state, time } = this;
    const [x, y, w] = state.view;
    const k = TAPE.w / w;
    g.setTransform(k, 0, 0, k, -x * k, -y * k);
    g.drawImage(sheets.rooms[state.pulled ? 1 : 0], 0, 0);
    if (!state.empty) {
      const talking = state.line && time < state.line.at + state.line.text.length * 0.06;
      const talk = talking ? Math.max(0, Math.sin(time * 17) * 0.6 + Math.sin(time * 9.1) * 0.5) : 0;
      // After the first bad patch she talks to the chair that moved.
      paintEvelyn(g, time, { talk, turn: Math.sin(time * 0.31) * 0.5 + (state.pulled ? 0.6 : 0) });
    }
    g.drawImage(sheets.table, 0, 0);
    paintLights(g, time);
    g.drawImage(sheets.warmth, 0, 0);
    g.setTransform(1, 0, 0, 1, 0, 0);
    // A cheap lens on a dark evening, copied twice: less colour, and blacks that never get there.
    for (const [mode, fill] of [['saturation', 'rgb(128 128 128 / 0.28)'], ['multiply', '#c0b096'], ['lighter', 'rgb(7 8 6)']]) {
      g.globalCompositeOperation = mode;
      g.fillStyle = fill;
      g.fillRect(0, 0, TAPE.w, TAPE.h);
    }
    g.globalCompositeOperation = 'source-over';
  }

  #draw() {
    const { g, time, state, random } = this;
    this.drawn = time;
    if (!g) return;
    this.#film();
    const { glitch } = state;
    const [w, h] = [TUBE.w, TUBE.h];
    g.fillStyle = '#050403';
    g.fillRect(0, 0, w, h);

    // The picture goes down in strips, each a little out of step: that is what tracking error is.
    const strip = 4;
    const tear = ((time * 0.13) % 1.2) * TAPE.h; // one slow band, always climbing
    const hop = glitch > 0.6 && random() < 0.3 ? random() * 26 : 0;
    for (let y = 0; y < TAPE.h; y += strip) {
      const band = Math.max(0, 1 - Math.abs(TAPE.h - tear - y) / 13);
      const foot = Math.max(0, (y - TAPE.h + 13) / 13); // the heads change over at the bottom of the frame
      let dx = Math.sin(y * 0.21 + time * 8) * 0.5 + (random() - 0.5) * 0.7;
      dx += band * (4 + random() * 5) + foot * (14 + random() * 12);
      dx += glitch * (Math.sin(y * 0.045 + time * 21) * 20 + (random() - 0.5) * 30);
      const sy = (y + hop) % TAPE.h;
      g.drawImage(this.tape, 0, sy, TAPE.w, strip, dx * 2, y * 2, w, strip * 2 + 1);
    }
    // Colour lands late and to the right of where it belongs.
    g.globalCompositeOperation = 'lighter';
    g.globalAlpha = 0.17;
    g.drawImage(this.tape, 7 + glitch * 14, 0, w, h);
    g.globalCompositeOperation = 'source-over';

    const { noise, tube } = this.sheets;
    const grain = noise[Math.floor(random() * NOISE_FRAMES)];
    g.globalAlpha = 0.07 + glitch * 0.34;
    g.drawImage(grain, 0, 0, w, h);
    g.globalAlpha = 0.6;
    g.drawImage(grain, 0, 0, TAPE.w, 7, 0, h - 13, w, 13);
    g.globalAlpha = 0.18 + glitch * 0.3;
    g.drawImage(grain, 0, 40, TAPE.w, 9, 0, h - tear * 2 - 10, w, 20);
    g.fillStyle = '#e8ecf0';
    for (let i = 0; i < 3 + glitch * 34; i++) {
      g.globalAlpha = 0.35 + random() * 0.5;
      g.fillRect(random() * w, Math.floor(random() * TAPE.h) * 2, 12 + random() * 60, 2);
    }
    g.globalAlpha = 1;
    this.#lettering(g, glitch);
    g.drawImage(tube, 0, 0);
  }

  #lettering(g, glitch) {
    const jump = glitch ? (this.random() - 0.5) * glitch * 12 : 0;
    g.font = '700 25px "Courier New", monospace';
    g.textBaseline = 'alphabetic';
    const write = (text, x, y, align) => {
      g.textAlign = align;
      g.fillStyle = 'rgb(0 0 0 / 0.75)';
      g.fillText(text, x + 2 + jump, y + 2);
      g.fillStyle = '#eef2ea';
      g.fillText(text, x + jump, y);
    };
    write('PLAY \u25ba', 40, 52, 'left');
    write(counter(this.time), TUBE.w - 40, 52, 'right');
    write(this.footage.osd, 40, TUBE.h - 40, 'left');
  }
}
