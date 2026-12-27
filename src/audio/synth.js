// All sound, synthesized to mono Float32Arrays at 22 kHz. Pure: runs in Node.
import { rng } from '../engine/pixels.js';

export const SAMPLE_RATE = 22050;
const TAU = Math.PI * 2;

function render(seconds, fn) {
  const out = new Float32Array(Math.floor(seconds * SAMPLE_RATE));
  for (let i = 0; i < out.length; i++) out[i] = fn(i / SAMPLE_RATE, i);
  return out;
}

function normalize(buf, peak = 0.9) {
  let max = 0;
  for (const v of buf) max = Math.max(max, Math.abs(v));
  if (max > 0) for (let i = 0; i < buf.length; i++) buf[i] *= peak / max;
  return buf;
}

function add(target, source, at = 0, gain = 1) {
  const start = Math.floor(at * SAMPLE_RATE);
  for (let i = 0; i < source.length && start + i < target.length; i++) target[start + i] += source[i] * gain;
  return target;
}

/** Two-pole resonant filter. type: 'low' | 'high' | 'band'. */
function filter(buf, type, freq, q = 0.8) {
  const w = (TAU * Math.min(freq, SAMPLE_RATE * 0.45)) / SAMPLE_RATE;
  const cos = Math.cos(w);
  const alpha = Math.sin(w) / (2 * q);
  let b0;
  let b1;
  let b2;
  if (type === 'low') [b0, b1, b2] = [(1 - cos) / 2, 1 - cos, (1 - cos) / 2];
  else if (type === 'high') [b0, b1, b2] = [(1 + cos) / 2, -(1 + cos), (1 + cos) / 2];
  else [b0, b1, b2] = [alpha, 0, -alpha];
  const a0 = 1 + alpha;
  let x1 = 0;
  let x2 = 0;
  let y1 = 0;
  let y2 = 0;
  const out = new Float32Array(buf.length);
  for (let i = 0; i < buf.length; i++) {
    const x = buf[i];
    const y = (b0 * x + b1 * x1 + b2 * x2 + 2 * cos * y1 - (1 - alpha) * y2) / a0;
    x2 = x1;
    x1 = x;
    y2 = y1;
    y1 = y;
    out[i] = y;
  }
  return out;
}

const noise = (seconds, seed) => {
  const r = rng(seed);
  return render(seconds, () => r() * 2 - 1);
};
const shape = (buf, env) => {
  for (let i = 0; i < buf.length; i++) buf[i] *= env(i / SAMPLE_RATE);
  return buf;
};
const decay = (rate, attack = 0.002) => (t) => Math.min(1, t / attack) * Math.exp(-t * rate);

/** Cross-fade the tail into the head so a loop has no click. */
function loopable(buf, seconds = 0.25) {
  const n = Math.floor(seconds * SAMPLE_RATE);
  const out = buf.slice(0, buf.length - n);
  for (let i = 0; i < n; i++) out[i] = buf[i] * (i / n) + buf[buf.length - n + i] * (1 - i / n);
  return out;
}

/** Struck metal: inharmonic partials. */
function clang(seconds, base, seed, rate) {
  const r = rng(seed);
  const partials = [1, 1.51, 2.32, 2.93, 4.18, 5.43].map((m) => ({ f: base * m * (0.98 + r() * 0.04), a: 1 / m, d: rate * (0.6 + m * 0.4), p: r() * TAU }));
  return render(seconds, (t) => partials.reduce((s, p) => s + Math.sin(TAU * p.f * t + p.p) * p.a * Math.exp(-t * p.d), 0));
}

// ------------------------------------------------------------- footsteps ----
const FOOTSTEPS = {
  // Crisp wet slap: bright click, short splash, low body.
  asphalt(seed) {
    const out = new Float32Array(Math.floor(0.24 * SAMPLE_RATE));
    add(out, shape(filter(noise(0.05, seed), 'high', 2600), decay(95)), 0, 1);
    add(out, shape(filter(noise(0.2, seed + 1), 'band', 3400 + (seed % 5) * 260, 1.6), decay(26, 0.006)), 0.018, 1.5);
    add(out, render(0.1, (t) => Math.sin(TAU * (150 - t * 500) * t) * Math.exp(-t * 48)), 0, 0.7);
    return out;
  },
  // Gritty scrape: heel, then grains dragged under the sole.
  dirt(seed) {
    const r = rng(seed + 9);
    const out = new Float32Array(Math.floor(0.3 * SAMPLE_RATE));
    add(out, shape(filter(noise(0.09, seed), 'low', 420), decay(38)), 0, 2.4);
    const scrape = filter(noise(0.26, seed + 2), 'band', 1250, 0.9);
    let g = 0;
    for (let i = 0; i < scrape.length; i++) {
      if (r() < 0.035) g = 0.35 + r() * 0.65;
      g *= 0.985;
      const t = i / SAMPLE_RATE;
      scrape[i] *= g * Math.sin(Math.min(1, t / 0.24) * Math.PI);
    }
    return add(out, scrape, 0.03, 2.6);
  },
  // Dry crunch: many tiny snaps, compressing as weight lands.
  fresh_snow(seed) {
    const r = rng(seed + 21);
    const out = new Float32Array(Math.floor(0.34 * SAMPLE_RATE));
    for (let i = 0; i < 46; i++) {
      const at = 0.28 * r() ** 0.8;
      const snap = shape(filter(noise(0.018, seed * 50 + i), 'band', 1700 + r() * 2300, 2.2), decay(210, 0.001));
      add(out, snap, at, (0.5 + r()) * Math.sin(Math.min(1, at / 0.29) * Math.PI * 0.9 + 0.25));
    }
    return add(out, shape(filter(noise(0.22, seed + 3), 'low', 650), decay(16, 0.02)), 0, 0.35);
  },
  concrete(seed) {
    const out = new Float32Array(Math.floor(0.16 * SAMPLE_RATE));
    add(out, shape(filter(noise(0.05, seed), 'band', 1700, 1.2), decay(75)), 0, 2);
    return add(out, render(0.1, (t) => Math.sin(TAU * 120 * t) * Math.exp(-t * 50)), 0, 0.7);
  },
  metal(seed) {
    const out = clang(0.4, 210 + (seed % 4) * 22, seed, 13);
    return add(out, shape(filter(noise(0.05, seed), 'high', 1800), decay(80)), 0, 1);
  },
};
export const FOOTSTEP_VARIANTS = 4;

function chime(notes, step, length, seed) {
  const out = new Float32Array(Math.floor((notes.length * step + length) * SAMPLE_RATE));
  notes.forEach((midi, i) => {
    const f = 440 * 2 ** ((midi - 69) / 12);
    const note = render(length, (t) => {
      const vib = Math.sin(TAU * 5 * t) * 0.003 * f;
      const saw = ((f * t + vib * t) % 1) * 2 - 1;
      return (Math.sin(TAU * f * t) + 0.35 * Math.sin(TAU * f * 2.01 * t) + saw * 0.22) * Math.exp(-t * 3.2) * Math.min(1, t / 0.008);
    });
    add(out, note, i * step, 0.8);
  });
  return filter(out, 'low', 5200 + seed, 0.7);
}

const RECIPES = {
  fire_loop() {
    const r = rng(77);
    const out = filter(noise(6.25, 70), 'band', 480, 0.5);
    for (let i = 0; i < out.length; i++) out[i] *= 0.5 + 0.2 * Math.sin(i / 3100) + 0.15 * Math.sin(i / 730);
    for (let i = 0; i < 120; i++) {
      add(out, shape(filter(noise(0.03, 900 + i), 'band', 1200 + r() * 3600, 3), decay(170, 0.0005)), r() * 6.15, 0.8 + r() * 2.6);
    }
    return loopable(out);
  },
  fire_rumble() {
    const out = filter(filter(noise(4.25, 71), 'low', 110, 0.9), 'low', 160);
    for (let i = 0; i < out.length; i++) out[i] *= 0.75 + 0.25 * Math.sin(i / 5200);
    return loopable(out);
  },
  tape_whir() {
    // Two reels slightly out of step, plus hiss and a tick each turn.
    const hiss = filter(noise(4, 72), 'band', 4300, 0.8);
    return render(4, (t, i) => {
      const wobble = 1 + 0.02 * Math.sin(TAU * 1.5 * t);
      const whir = Math.sin(TAU * 310 * t + 3 * Math.sin(TAU * 1.5 * t)) * 0.35 + Math.sin(TAU * 465 * t) * 0.14;
      const tick = Math.exp(-((t * 3) % 1) * 60) * 0.5;
      return whir * wobble + hiss[i] * 0.5 + tick * Math.sin(TAU * 1900 * t);
    });
  },
  mains_hum: () => render(2, (t) => Math.sin(TAU * 60 * t) + 0.7 * Math.sin(TAU * 120 * t) + 0.32 * Math.sin(TAU * 240 * t) + 0.16 * Math.sin(TAU * 420 * t)),
  neon_buzz: () => render(2, (t) => {
    const gate = Math.sin(TAU * 60 * t) > 0.82 ? 1 : 0.25;
    return (((120 * t) % 1) * 2 - 1) * 0.5 * gate + Math.sin(TAU * 2400 * t) * 0.05 * gate;
  }),
  wind_loop() {
    const out = filter(noise(9, 73), 'low', 380, 0.7);
    for (let i = 0; i < out.length; i++) out[i] *= 0.55 + 0.45 * Math.sin((i / out.length) * TAU * 2 - 1);
    return loopable(out, 1);
  },
  shot_38() {
    const out = new Float32Array(Math.floor(0.9 * SAMPLE_RATE));
    add(out, shape(noise(0.3, 1), decay(28, 0.0005)), 0, 1.4);
    add(out, shape(filter(noise(0.9, 2), 'low', 900), decay(6, 0.001)), 0, 1.7);
    return add(out, render(0.25, (t) => Math.sin(TAU * (130 - 260 * t) * t) * Math.exp(-t * 18)), 0, 1.2);
  },
  shot_357() {
    const out = new Float32Array(Math.floor(1.5 * SAMPLE_RATE));
    add(out, shape(noise(0.4, 3), decay(18, 0.0004)), 0, 1.6);
    add(out, shape(filter(noise(1.5, 4), 'low', 620), decay(3.6, 0.001)), 0, 2.6);
    return add(out, render(0.5, (t) => Math.sin(TAU * (92 - 90 * t) * t) * Math.exp(-t * 9)), 0, 2);
  },
  dry_fire: () => shape(filter(noise(0.05, 5), 'band', 2900, 3), decay(120)),
  cylinder_open: () => add(shape(filter(noise(0.3, 6), 'band', 2200, 2), decay(50)), clang(0.2, 900, 6, 40), 0.03, 0.25),
  shell_drop() {
    const out = new Float32Array(Math.floor(0.7 * SAMPLE_RATE));
    [0, 0.09, 0.15, 0.24, 0.31, 0.42].forEach((at, i) => add(out, clang(0.2, 2300 + i * 170, 30 + i, 34), at, 0.6));
    return out;
  },
  round_in: () => add(shape(filter(noise(0.08, 7), 'band', 1500, 2), decay(80)), clang(0.06, 1500, 7, 80), 0, 0.3),
  cylinder_close: () => add(shape(filter(noise(0.22, 8), 'band', 1300, 1.5), decay(48)), clang(0.22, 620, 8, 34), 0, 0.5),
  ricochet: () => add(clang(0.8, 780, 9, 9), render(0.6, (t) => Math.sin(TAU * (2600 - 1900 * t) * t) * Math.exp(-t * 7)), 0.02, 0.6),
  impact: () => shape(filter(noise(0.16, 10), 'low', 1500), decay(36)),
  lock_break() {
    const out = clang(1.2, 520, 11, 6);
    add(out, shape(noise(0.12, 12), decay(40)), 0, 2);
    return add(out, clang(0.5, 1100, 13, 18), 0.32, 0.9);
  },
  latch_rattle() {
    const out = new Float32Array(Math.floor(0.95 * SAMPLE_RATE));
    [0, 0.13, 0.24, 0.41].forEach((at, i) => add(out, clang(0.5, 240 + i * 14, 14 + i, 13), at, 1 - i * 0.12));
    return out;
  },
  breaker_clunk() {
    const out = clang(1.3, 96, 18, 6);
    add(out, shape(noise(0.08, 19), decay(60)), 0, 3);
    return add(out, render(1.2, (t) => (((120 * t) % 1) * 2 - 1) * Math.exp(-t * 3) * 0.7), 0.05, 1);
  },
  hatch_creak: () => filter(render(1.7, (t) => {
    const f = 92 + 60 * Math.sin(t * 2.4) + 24 * Math.sin(t * 11);
    return (((f * t) % 1) * 2 - 1) * Math.sin((t / 1.7) * Math.PI) * (0.5 + 0.5 * Math.sin(TAU * 17 * t));
  }), 'band', 760, 1.4),
  salt_pour() {
    const r = rng(20);
    const out = filter(noise(1.7, 20), 'high', 3300);
    for (let i = 0; i < out.length; i++) out[i] *= Math.sin((i / out.length) * Math.PI) * (r() < 0.3 ? 1 : 0.3);
    return out;
  },
  ice_crack() {
    const r = rng(22);
    const out = new Float32Array(Math.floor(0.6 * SAMPLE_RATE));
    for (let i = 0; i < 9; i++) add(out, shape(filter(noise(0.05, 40 + i), 'band', 2400 + r() * 2600, 6), decay(90, 0.0005)), r() * 0.45, 0.6 + r());
    return add(out, render(0.4, (t) => Math.sin(TAU * (1700 - 2100 * t) * t) * Math.exp(-t * 15)), 0.02, 0.35);
  },
  dumpster_clang: () => add(clang(1, 118, 23, 7), shape(filter(noise(0.2, 24), 'low', 700), decay(20)), 0, 1.3),
  cloth: () => shape(filter(noise(0.32, 25), 'band', 900, 0.6), (t) => Math.sin(Math.min(1, t / 0.32) * Math.PI)),
  paper_flip: () => shape(filter(noise(0.22, 26), 'high', 2400), (t) => Math.sin(Math.min(1, t / 0.22) * Math.PI) ** 2),
  pickup: () => add(shape(filter(noise(0.14, 27), 'band', 1100, 1), decay(32)), clang(0.12, 700, 27, 40), 0.01, 0.15),
  tape_click: () => add(shape(filter(noise(0.25, 28), 'band', 2000, 2), decay(70)), shape(filter(noise(0.06, 29), 'band', 1300, 2), decay(80)), 0.11, 1),
  door_bell: () => add(clang(1.4, 1480, 31, 3.4), clang(1.1, 1760, 32, 3.8), 0.16, 0.8),
  land: () => shape(filter(noise(0.22, 33), 'low', 300), decay(20)),
  caught: () => filter(render(1.8, (t) => [55, 58.3, 82.4].reduce((s, f) => s + ((f * t) % 1) * 2 - 1, 0) * Math.exp(-t * 1.6)), 'low', 640),
  alert_sting: () => filter(render(1.1, (t) => [110, 116.5, 155.6].reduce((s, f) => s + ((f * t) % 1) * 2 - 1, 0) * Math.exp(-t * 3.2)), 'low', 1300),
  // Rising synth-noir figure (E minor, add 9) under the spin.
  evolve_rise() {
    const out = chime([52, 55, 59, 64, 66, 67, 71, 76, 78, 79, 83, 88], 0.44, 1.5, 0);
    const pad = filter(render(6.6, (t) => [82.4, 123.5, 164.8, 185].reduce((s, f) => s + ((f * t * (1 + 0.002 * Math.sin(t))) % 1) * 2 - 1, 0) * Math.min(1, t / 5)), 'low', 900);
    return add(out, pad, 0, 0.16);
  },
  evolve_snap: () => add(clang(0.5, 700, 34, 14), shape(noise(0.05, 35), decay(80)), 0, 1.4),
  evolve_flash() {
    const out = new Float32Array(Math.floor(3 * SAMPLE_RATE));
    [52, 59, 64, 67, 71, 78].forEach((m) => add(out, chime([m], 0, 2.9, 0), 0, 0.5));
    return add(out, shape(filter(noise(1.2, 36), 'high', 2200), decay(5)), 0, 0.5);
  },
};

// Muffled vowels for the locals: a glottal buzz through two formants, words lost to scarves.
const VOWELS = [[620, 1150], [420, 1750], [340, 820], [540, 1500], [460, 1000]];
export const MURMUR_VARIANTS = VOWELS.length;
function murmur(index) {
  const [f1, f2] = VOWELS[index];
  const dur = 0.17;
  const buzz = render(dur, (t) => ((110 * t * (1 + 0.05 * Math.sin(t * 34))) % 1) * 2 - 1);
  const out = filter(buzz, 'band', f1, 4);
  add(out, filter(buzz, 'band', f2, 6), 0, 0.5);
  return filter(shape(out, (t) => Math.sin((t / dur) * Math.PI) ** 0.7), 'low', 1300);
}

export const LOOPS = new Set(['fire_loop', 'fire_rumble', 'tape_whir', 'mains_hum', 'neon_buzz', 'wind_loop']);

export function soundNames() {
  const names = Object.keys(RECIPES);
  for (const s of Object.keys(FOOTSTEPS)) for (let i = 0; i < FOOTSTEP_VARIANTS; i++) names.push(`step_${s}_${i}`);
  for (let i = 0; i < MURMUR_VARIANTS; i++) names.push(`murmur_${i}`);
  return names;
}

export function synthesize(name) {
  if (RECIPES[name]) return normalize(Float32Array.from(RECIPES[name]()));
  const step = name.match(/^step_(.+)_(\d)$/);
  if (step) return normalize(FOOTSTEPS[step[1]](Number(step[2]) * 7 + 101));
  const m = name.match(/^murmur_(\d)$/);
  if (m) return normalize(murmur(Number(m[1])));
  throw new Error(`Unknown sound: ${name}`);
}

/** Impulse response for the brick-canyon reverb. */
export function impulse(seconds, seed = 50) {
  const buf = filter(noise(seconds, seed), 'low', 3600);
  return shape(buf, (t) => Math.exp((-t * 5) / seconds));
}

/** Linear resample. ConvolverNode insists on the context's own rate. */
export function resample(buf, toRate, fromRate = SAMPLE_RATE) {
  const out = new Float32Array(Math.floor((buf.length * toRate) / fromRate));
  for (let i = 0; i < out.length; i++) {
    const p = (i * fromRate) / toRate;
    const k = Math.floor(p);
    out[i] = buf[k] + ((buf[k + 1] ?? 0) - buf[k]) * (p - k);
  }
  return out;
}

/** Rough brightness in Hz, from zero crossings. Used by tests to prove surfaces sound different. */
export function brightness(buf) {
  let crossings = 0;
  for (let i = 1; i < buf.length; i++) if (buf[i - 1] < 0 !== buf[i] < 0) crossings++;
  return (crossings * SAMPLE_RATE) / (2 * buf.length);
}
