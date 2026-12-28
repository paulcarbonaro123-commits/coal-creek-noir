// All sound, synthesized to mono Float32Arrays at 22 kHz. Pure: runs in Node.
import { rng } from '../engine/random.js';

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
  // Hard heel in a big empty room: a tick, a knock and the room answering.
  tile(seed) {
    const out = new Float32Array(Math.floor(0.5 * SAMPLE_RATE));
    const knock = (at, gain) => {
      add(out, shape(filter(noise(0.04, seed), 'band', 2500, 1.8), decay(110)), at, 1.8 * gain);
      add(out, render(0.08, (t) => Math.sin(TAU * (330 + seed) * t) * Math.exp(-t * 62)), at, 0.8 * gain);
    };
    knock(0, 1);
    knock(0.045, 0.3);
    knock(0.13, 0.26);
    knock(0.24, 0.13);
    return out;
  },
  // Loose stones turning over each other.
  gravel(seed) {
    const r = rng(seed + 31);
    const out = new Float32Array(Math.floor(0.32 * SAMPLE_RATE));
    for (let i = 0; i < 24; i++) add(out, shape(filter(noise(0.025, seed * 60 + i), 'band', 900 + r() * 2400, 3), decay(130, 0.0008)), 0.24 * r() ** 1.3, 0.6 + r());
    return add(out, shape(filter(noise(0.12, seed + 4), 'low', 380), decay(30)), 0, 1.5);
  },
  // Open steel grate: a dull ring with a rattle under it.
  metal_grating(seed) {
    const out = clang(0.6, 128 + (seed % 5) * 17, seed + 3, 9);
    add(out, clang(0.3, 610 + (seed % 3) * 50, seed + 8, 26), 0.02, 0.4);
    return add(out, clang(0.2, 890, seed + 9, 30), 0.09, 0.22);
  },
  // The same boots in other weather. Which one plays is up to stepSound() in weatherSystem.js.
  dry_snow(seed) {
    const r = rng(seed);
    const out = shape(filter(noise(0.28, seed), 'low', 420), decay(22, 0.006));
    for (let i = 0; i < 34; i++) add(out, shape(filter(noise(0.02, seed * 41 + i), 'band', 2300 + r() * 3000, 2.4), decay(190, 0.0005)), 0.008 + r() ** 1.3 * 0.2, 0.7 + r() * 1.5);
    return out;
  },
  slush(seed) {
    const r = rng(seed);
    const out = shape(filter(noise(0.34, seed), 'band', 620, 0.8), (t) => Math.sin(Math.min(1, t / 0.3) * Math.PI) ** 1.4 * Math.exp(-t * 4));
    add(out, shape(filter(noise(0.2, seed + 1), 'high', 2600), decay(24, 0.012)), 0.03, 0.5);
    for (let i = 0; i < 6; i++) {
      const f = 420 + r() * 900;
      add(out, render(0.05, (t) => Math.sin(TAU * (f + 6000 * t) * t) * Math.exp(-t * 80)), 0.06 + r() * 0.2, 0.3 + r() * 0.4);
    }
    return out;
  },
  mud(seed) {
    const out = shape(filter(noise(0.3, seed), 'low', 340), decay(16, 0.012));
    const pull = 210 + (seed % 5) * 22;
    return add(out, render(0.09, (t) => Math.sin(TAU * (pull + 2600 * t) * t) * Math.sin((t / 0.09) * Math.PI)), 0.17, 0.5);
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

/** A whistled note that slides: `pitch(t)` in Hz. */
function whistle(seconds, pitch, tremble = 0) {
  let phase = 0;
  return render(seconds, (t) => {
    phase += (TAU * pitch(t / seconds)) / SAMPLE_RATE;
    return (Math.sin(phase) + 0.12 * Math.sin(phase * 2)) * Math.sin((t / seconds) * Math.PI) ** 0.6 * (1 - tremble * (0.5 + 0.5 * Math.sin(TAU * 95 * t)));
  });
}
/** Notes in a row: [start, seconds, from Hz, to Hz, loudness, tremble]. */
function song(length, notes) {
  const out = new Float32Array(Math.floor(length * SAMPLE_RATE));
  for (const [when, seconds, a, b, gain = 1, tremble = 0] of notes) add(out, whistle(seconds, (k) => a + (b - a) * k ** 0.7, tremble), when, gain);
  return out;
}

const saw = (f, t) => ((f * t) % 1) * 2 - 1;

const RECIPES = {
  // ----------------------------------------------------------- depot ----
  fluoro_hum: () => render(2, (t) => (Math.sin(TAU * 120 * t) + 0.5 * Math.sin(TAU * 240 * t) + 0.22 * saw(120, t)) * (0.82 + 0.18 * Math.sin(TAU * 3 * t)) + Math.sin(TAU * 3600 * t) * 0.03),
  train_horn() {
    // Five-chime horn, two blasts, from a long way down the valley.
    const blast = (len) => render(len, (t) => [311, 370, 415, 466, 622].reduce((s, f, i) => s + saw(f * (1 - 0.012 * Math.max(0, t - len + 0.5)), t) / (1 + i * 0.3), 0) * Math.min(1, t / 0.18) * Math.min(1, (len - t) / 0.45));
    const out = new Float32Array(Math.floor(6 * SAMPLE_RATE));
    add(out, blast(1.7), 0, 1);
    add(out, blast(2.6), 2.3, 1);
    return filter(filter(out, 'low', 850), 'low', 1100);
  },
  generator_loop() {
    const chug = render(3.25, (t) => saw(37, t) * (0.6 + 0.4 * Math.sin(TAU * 18.5 * t)) + 0.5 * Math.sin(TAU * 74 * t) + 0.25 * saw(148, t));
    add(chug, filter(noise(3.25, 81), 'band', 700, 0.6), 0, 0.5);
    return loopable(filter(chug, 'low', 900));
  },
  generator_start() {
    const out = new Float32Array(Math.floor(2.6 * SAMPLE_RATE));
    for (let i = 0; i < 6; i++) add(out, shape(filter(render(0.2, (t) => saw(60 + i * 9, t)), 'low', 700), decay(12, 0.02)), i * 0.21, 0.8);
    return add(out, filter(render(1.3, (t) => saw(24 + 20 * Math.min(1, t), t) * Math.min(1, t * 3)), 'low', 800), 1.3, 1.3);
  },
  starter_cough() {
    const out = new Float32Array(Math.floor(1.5 * SAMPLE_RATE));
    for (let i = 0; i < 5; i++) add(out, shape(filter(render(0.2, (t) => saw(58 - i * 5, t)), 'low', 600), decay(13, 0.02)), i * 0.22 + i * i * 0.012, 1 - i * 0.16);
    return out;
  },
  valve_squeak: () => filter(render(0.9, (t) => saw(620 + 160 * Math.sin(t * 9), t) * Math.sin((t / 0.9) * Math.PI) * (0.5 + 0.5 * Math.sin(TAU * 9 * t))), 'band', 1500, 2),
  key_beep: () => render(0.11, (t) => (Math.sin(TAU * 1240 * t) + 0.3 * Math.sin(TAU * 2480 * t)) * Math.min(1, t / 0.004) * Math.min(1, (0.11 - t) / 0.02)),
  key_dead: () => shape(filter(noise(0.05, 82), 'band', 1300, 2), decay(110)),
  key_error: () => render(0.5, (t) => saw(148, t) * (t < 0.2 || (t > 0.27 && t < 0.48) ? 1 : 0)),
  gate_unlock() {
    const out = clang(1.1, 150, 83, 8);
    add(out, render(0.3, (t) => saw(60, t) * Math.exp(-t * 9)), 0, 1);
    return add(out, shape(noise(0.06, 84), decay(70)), 0, 2.4);
  },
  cart_squeak: () => filter(render(0.42, (t) => saw(980 + 240 * Math.sin(t * 15), t) * Math.sin((t / 0.42) * Math.PI)), 'band', 2300, 5),
  board_flap() {
    const out = new Float32Array(Math.floor(1.1 * SAMPLE_RATE));
    for (let i = 0; i < 20; i++) add(out, shape(filter(noise(0.02, 200 + i), 'band', 2100 + (i % 4) * 260, 3), decay(190, 0.0006)), i * 0.047, 1 - i * 0.03);
    return out;
  },
  // ------------------------------------------------------------ arc lamp ----
  lamp_click: () => shape(filter(noise(0.05, 85), 'band', 2600, 3), decay(150)),
  arc_pulse() {
    const out = new Float32Array(Math.floor(1.3 * SAMPLE_RATE));
    add(out, render(0.12, (t) => Math.sin(TAU * (400 + 26000 * t * t * 3) * t) * (t / 0.12)), 0, 0.5);
    add(out, shape(noise(0.5, 86), decay(13, 0.0005)), 0.11, 1.5);
    add(out, render(1, (t) => saw(90 - 50 * t, t) * Math.exp(-t * 5)), 0.11, 1.3);
    return add(out, shape(filter(noise(0.9, 87), 'high', 4200), decay(6)), 0.13, 0.6);
  },
  bulb_pop() {
    const r = rng(88);
    const out = new Float32Array(Math.floor(0.9 * SAMPLE_RATE));
    add(out, shape(noise(0.05, 88), decay(80, 0.0004)), 0, 2);
    for (let i = 0; i < 14; i++) add(out, clang(0.12, 2600 + r() * 2600, 300 + i, 42), 0.05 + r() * 0.6, 0.22 + r() * 0.25);
    return out;
  },
  relight: () => render(0.7, (t) => (saw(120, t) * 0.7 + Math.sin(TAU * 240 * t)) * (Math.sin(TAU * 13 * t) > 0 ? 1 : 0.1) * Math.exp(-t * 2)),
  // -------------------------------------------------------------- combat ----
  shot_guard() {
    const out = new Float32Array(Math.floor(0.7 * SAMPLE_RATE));
    add(out, shape(noise(0.2, 89), decay(34, 0.0005)), 0, 1.5);
    return add(out, shape(filter(noise(0.7, 90), 'low', 1200), decay(8, 0.001)), 0, 1.4);
  },
  shot_shotgun() {
    const out = new Float32Array(Math.floor(2 * SAMPLE_RATE));
    for (const at of [0, 0.028]) {
      add(out, shape(noise(0.5, 91 + at * 100), decay(12, 0.0004)), at, 1.6);
      add(out, shape(filter(noise(1.9, 92), 'low', 420), decay(3, 0.001)), at, 3);
    }
    return add(out, render(0.7, (t) => Math.sin(TAU * (74 - 60 * t) * t) * Math.exp(-t * 7)), 0, 2.4);
  },
  // Two barrels that were longer once: a crack, a slab of low end and the street handing it back.
  coachman_shot() {
    const out = new Float32Array(Math.floor(2.2 * SAMPLE_RATE));
    add(out, shape(noise(0.35, 401), decay(17, 0.0003)), 0, 2);
    add(out, shape(filter(noise(2.1, 402), 'low', 330), decay(2.7, 0.001)), 0, 3.6);
    add(out, render(0.8, (t) => Math.sin(TAU * (62 - 34 * t) * t) * Math.exp(-t * 6)), 0, 3);
    return add(out, shape(filter(noise(1.2, 403), 'band', 900, 0.8), decay(4, 0.02)), 0.11, 0.9);
  },
  coachman_break: () => add(shape(filter(noise(0.4, 404), 'band', 1200, 2), decay(42)), clang(0.4, 390, 404, 17), 0.04, 0.7),
  shell_drop() {
    const out = new Float32Array(Math.floor(0.8 * SAMPLE_RATE));
    for (const [at, g] of [[0.02, 1], [0.09, 0.8], [0.2, 0.5], [0.27, 0.4], [0.36, 0.2]]) add(out, clang(0.2, 1250 + at * 900, 405 + at * 100, 30), at, g);
    return out;
  },
  shell_load: () => add(shape(filter(noise(0.16, 406), 'band', 700, 1.6), decay(40, 0.01)), clang(0.12, 820, 406, 45), 0.08, 0.6),
  // -------------------------------------------------- boots and knuckles ----
  boot_swing: () => shape(filter(noise(0.3, 410), 'band', 480, 0.9), (t) => Math.sin(Math.min(1, t / 0.26) * Math.PI) ** 2),
  boot_kick() {
    const out = new Float32Array(Math.floor(0.7 * SAMPLE_RATE));
    add(out, render(0.6, (t) => Math.sin(TAU * (84 - 90 * t) * t) * Math.exp(-t * 11)), 0, 3);
    add(out, shape(filter(noise(0.3, 411), 'low', 700), decay(26, 0.0008)), 0, 2.4);
    return add(out, shape(filter(noise(0.05, 412), 'band', 2200, 1.4), decay(90)), 0, 0.7);
  },
  wood_break() {
    const r = rng(413);
    const out = new Float32Array(Math.floor(1.3 * SAMPLE_RATE));
    add(out, render(0.4, (t) => Math.sin(TAU * (96 - 110 * t) * t) * Math.exp(-t * 12)), 0, 2.4);
    for (let i = 0; i < 22; i++) {
      const at = i < 7 ? r() * 0.05 : 0.05 + r() * 0.75;
      add(out, shape(filter(noise(0.09, 414 + i), 'band', 500 + r() * 1900, 5), decay(46, 0.0006)), at, (i < 7 ? 3 : 1.3) * (0.5 + r()));
    }
    return out;
  },
  punch: () => add(add(shape(filter(noise(0.14, 440), 'low', 1300), decay(36, 0.0008)), render(0.14, (t) => Math.sin(TAU * (150 - 420 * t) * t) * Math.exp(-t * 24)), 0, 1.6), shape(filter(noise(0.03, 441), 'high', 1900), decay(130)), 0, 0.35),
  disarm_clatter() {
    const out = new Float32Array(Math.floor(0.9 * SAMPLE_RATE));
    add(out, shape(filter(noise(0.16, 442), 'band', 900, 1.2), decay(22, 0.02)), 0, 0.8);
    for (const [at, g] of [[0.24, 1], [0.33, 0.6], [0.45, 0.35], [0.52, 0.2]]) add(out, clang(0.24, 520 + at * 260, 443 + at * 10, 22), at, g);
    return out;
  },
  // --------------------------------------------------------------- phone ----
  phone_ring() {
    const out = new Float32Array(Math.floor(1.5 * SAMPLE_RATE));
    for (const at of [0, 0.42]) add(out, render(0.34, (t) => (Math.sin(TAU * 1180 * t) + 0.6 * Math.sin(TAU * 1480 * t)) * (Math.sin(TAU * 22 * t) > 0 ? 1 : 0.15) * Math.min(1, t / 0.01) * Math.min(1, (0.34 - t) / 0.02)), at, 0.6);
    return filter(out, 'band', 1700, 0.7);
  },
  phone_click: () => add(shape(filter(noise(0.06, 450), 'band', 2400, 2.5), decay(120)), shape(filter(noise(0.04, 451), 'band', 1500, 2.5), decay(130)), 0.05, 0.7),
  // -------------------------------------------------------------- the pipe ----
  pipe_plink: () => add(clang(1.3, 1320, 460, 5.5), render(0.12, (t) => Math.sin(TAU * (900 + 2600 * t) * t) * Math.exp(-t * 34)), 0, 0.8),
  pipe_hiss: () => shape(filter(noise(1.5, 461), 'high', 3100), (t) => Math.min(1, t / 0.05) * Math.exp(-t * 2.4)),
  wrench_tap: () => add(clang(1.1, 610, 462, 7), shape(filter(noise(0.05, 463), 'band', 2600, 1.5), decay(100)), 0, 1),
  steam_burst: () => shape(filter(noise(1.9, 464), 'band', 2600, 0.5), (t) => Math.min(1, t / 0.02) * Math.exp(-t * 1.6)),
  panel_release: () => add(add(shape(filter(noise(1.2, 465), 'low', 500), decay(4, 0.05)), clang(1, 170, 465, 6), 0.05, 1.2), clang(0.7, 240, 466, 9), 0.7, 0.9),
  steam_loop: () => loopable(shape(filter(noise(2.4, 467), 'band', 3300, 0.6), (t) => 0.75 + 0.25 * Math.sin(TAU * 1.25 * t))),
  // ------------------------------------------------------------- weather ----
  fog_loop: () => loopable(filter(noise(4.2, 470), 'low', 210)),
  sleet_loop() {
    const r = rng(471);
    const out = filter(noise(3.2, 472), 'high', 2600);
    for (let i = 0; i < out.length; i++) out[i] *= 0.4;
    for (let i = 0; i < 260; i++) add(out, shape(filter(noise(0.012, 480 + i), 'band', 3000 + r() * 4200, 4), decay(420, 0.0004)), r() * 3.15, 0.8 + r() * 2);
    return loopable(out);
  },
  thaw_loop() {
    const r = rng(473);
    const out = filter(noise(3.6, 474), 'band', 2300, 0.4);
    for (let i = 0; i < out.length; i++) out[i] *= 0.35;
    for (let i = 0; i < 40; i++) {
      const f = 700 + r() * 1500;
      add(out, render(0.05, (t) => Math.sin(TAU * (f + 9000 * t) * t) * Math.exp(-t * 70)), r() * 3.5, 0.3 + r() * 0.7);
    }
    return loopable(out);
  },
  whiteout_loop: () => loopable(shape(add(filter(noise(5.2, 475), 'band', 420, 1.1), filter(noise(5.2, 476), 'band', 900, 3), 0, 0.7), (t) => 0.6 + 0.4 * Math.sin((TAU * t) / 4.95))),
  slush_loop() {
    // A gutter running, and a town's worth of roofs letting go.
    const r = rng(480);
    const out = shape(filter(noise(4.2, 481), 'band', 1500, 0.5), (t) => 0.3 + 0.08 * Math.sin((TAU * t) / 1.97));
    for (let i = 0; i < 90; i++) {
      const f = 380 + r() * 1100;
      add(out, render(0.07, (t) => Math.sin(TAU * (f + 3800 * t) * t) * Math.exp(-t * 52)), r() * 4.05, 0.12 + r() * 0.4);
    }
    return loopable(out);
  },
  spring_loop() {
    const r = rng(482);
    const out = shape(filter(noise(5.2, 483), 'low', 620), (t) => 0.5 + 0.3 * Math.sin((TAU * t) / 4.95));
    for (let i = 0; i < 46; i++) {
      const f = 700 + r() * 1300;
      add(out, render(0.06, (t) => Math.sin(TAU * (f + 5200 * t) * t) * Math.exp(-t * 60)), r() * 5, 0.05 + r() * 0.14);
    }
    return loopable(out);
  },
  eave_drip: () => add(render(0.14, (t) => Math.sin(TAU * (880 + 6200 * t) * t) * Math.exp(-t * 46)), shape(filter(noise(0.05, 484), 'high', 3000), decay(110)), 0, 0.35),
  tin_drip: () => add(clang(0.35, 940, 485, 22), render(0.05, (t) => Math.sin(TAU * (1500 + 4000 * t) * t) * Math.exp(-t * 90)), 0, 0.8),
  // Water hammer: somebody down there with a sledge, and then the pipe thinking about it.
  steam_knock() {
    const out = new Float32Array(Math.floor(2.2 * SAMPLE_RATE));
    for (const [when, gain, base] of [[0, 1, 132], [0.21, 0.75, 128], [0.39, 0.9, 136], [0.86, 0.5, 126]]) {
      add(out, clang(0.8, base, 486, 11), when, gain);
      add(out, render(0.16, (t) => Math.sin(TAU * (92 - 180 * t) * t) * Math.exp(-t * 24)), when, 1.6 * gain);
    }
    return add(out, shape(filter(noise(1.1, 487), 'high', 2700), (t) => Math.min(1, t / 0.08) * Math.exp(-t * 3)), 1, 0.35);
  },
  // Cheer, cheer, cheer, then birdie-birdie-birdie.
  bird_cardinal: () => song(2.3, [...[0, 0.36, 0.72].map((s) => [s, 0.3, 4300, 2150]), ...[1.14, 1.3, 1.46, 1.62, 1.78, 1.94].map((s, i) => [s, 0.12, 2300, 3500, 0.85 - i * 0.06])]),
  // Fee-bee, and its own name.
  bird_chickadee: () => song(1.9, [[0, 0.36, 3950, 3900], [0.43, 0.42, 3420, 3380], ...[1.1, 1.29, 1.48, 1.67].map((s) => [s, 0.15, 3700, 3500, 0.55, 0.9])]),
  bird_robin: () => song(2.2, [[0, 0.14, 2300, 2900], [0.16, 0.16, 3000, 2400], [0.35, 0.15, 2500, 3100], [0.72, 0.15, 2750, 2200], [0.9, 0.13, 2300, 2950], [1.06, 0.18, 3200, 2500], [1.5, 0.14, 2200, 2800], [1.67, 0.15, 2900, 3300], [1.85, 0.2, 2700, 2150]]),
  barrels_break: () => add(shape(filter(noise(0.4, 93), 'band', 1500, 2), decay(45)), clang(0.4, 480, 93, 18), 0.05, 0.6),
  barrels_close: () => add(shape(filter(noise(0.3, 94), 'band', 1100, 1.6), decay(38)), clang(0.35, 360, 94, 20), 0, 0.8),
  body_hit: () => add(shape(filter(noise(0.18, 95), 'low', 900), decay(30)), render(0.16, (t) => Math.sin(TAU * (130 - 300 * t) * t) * Math.exp(-t * 22)), 0, 1.4),
  bullet_by: () => shape(filter(noise(0.24, 96), 'band', 3400, 1.4), (t) => Math.sin(Math.min(1, t / 0.24) * Math.PI) ** 3),
  hurt() {
    const out = render(0.5, (t) => Math.sin(TAU * (88 - 70 * t) * t) * Math.exp(-t * 8));
    return add(out, shape(filter(noise(0.2, 97), 'low', 700), decay(24)), 0, 1.2);
  },
  sip: () => shape(filter(noise(0.5, 98), 'band', 1500, 1.2), (t) => Math.sin(Math.min(1, t / 0.5) * Math.PI) ** 2 * (0.6 + 0.4 * Math.sin(t * 60))),
  // ------------------------------------------------------------ tow-yard ----
  lift_loop: () => loopable(filter(add(render(2.25, (t) => saw(96, t) * 0.6 + saw(143, t) * 0.35), noise(2.25, 99), 0, 0.5), 'low', 1300)),
  ladder_drop() {
    const out = new Float32Array(Math.floor(2 * SAMPLE_RATE));
    for (let i = 0; i < 13; i++) add(out, clang(0.25, 420 + (i % 3) * 60, 400 + i, 24), 0.05 + i * 0.075, 0.5);
    return add(out, clang(0.95, 104, 120, 5), 1.02, 2);
  },
  crusher_loop: () => loopable(filter(add(render(4.25, (t) => saw(29, t) * (0.7 + 0.3 * Math.sin(TAU * 0.5 * t)) + 0.4 * Math.sin(TAU * 58 * t)), noise(4.25, 121), 0, 0.22), 'low', 420)),
  fight_loop() {
    // Low strings on one ugly interval, a heartbeat under them.
    const out = filter(render(8.25, (t) => [41.2, 43.7, 82.4].reduce((s, f) => s + saw(f * (1 + 0.002 * Math.sin(t * 2)), t), 0) * (0.65 + 0.35 * Math.sin(TAU * 0.25 * t))), 'low', 420);
    for (let i = 0; i < 16; i++) for (const [d, g] of [[0, 1], [0.17, 0.7]]) add(out, render(0.22, (t) => Math.sin(TAU * (62 - 90 * t) * t) * Math.exp(-t * 20)), i * 0.5 + d, 2.4 * g);
    return loopable(out);
  },
  safe_open() {
    const out = new Float32Array(Math.floor(1.7 * SAMPLE_RATE));
    for (let i = 0; i < 5; i++) add(out, shape(filter(noise(0.03, 130 + i), 'band', 3000, 4), decay(150)), i * 0.12, 0.7);
    add(out, clang(0.8, 88, 131, 8), 0.7, 1.6);
    return add(out, filter(render(0.7, (t) => saw(70 + 30 * Math.sin(t * 5), t) * Math.sin((t / 0.7) * Math.PI)), 'band', 500, 1.5), 0.95, 0.7);
  },
  collector_chord() {
    const out = new Float32Array(Math.floor(6 * SAMPLE_RATE));
    [40, 47, 51, 54, 59].forEach((m, i) => add(out, chime([m], 0, 5, 0), i * 0.09, 0.6));
    return out;
  },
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
  // ------------------------------------------- 90 kilos arriving, by surface ----
  land_asphalt() {
    const out = new Float32Array(Math.floor(0.42 * SAMPLE_RATE));
    add(out, render(0.24, (t) => Math.sin(TAU * (96 - 150 * t) * t) * Math.exp(-t * 19)), 0, 1.8);
    add(out, shape(filter(noise(0.08, 140), 'band', 1500, 0.8), decay(60)), 0, 1.6);
    return add(out, shape(filter(noise(0.36, 141), 'band', 3300, 1.4), decay(15, 0.01)), 0.03, 0.9);
  },
  land_dirt() {
    const out = new Float32Array(Math.floor(0.45 * SAMPLE_RATE));
    add(out, shape(filter(noise(0.26, 142), 'low', 240, 1.1), decay(17)), 0, 4);
    return add(out, FOOTSTEPS.dirt(143), 0.07, 0.35);
  },
  land_fresh_snow() {
    const out = new Float32Array(Math.floor(0.6 * SAMPLE_RATE));
    add(out, shape(filter(noise(0.3, 144), 'low', 480), decay(13, 0.012)), 0, 2.2);
    add(out, FOOTSTEPS.fresh_snow(145), 0, 0.8);
    return add(out, FOOTSTEPS.fresh_snow(146), 0.09, 0.45);
  },
  land_metal() {
    const out = clang(1.1, 92, 147, 6);
    add(out, clang(0.5, 430, 148, 17), 0.015, 0.4);
    return add(out, shape(filter(noise(0.14, 149), 'low', 500), decay(28)), 0, 1.6);
  },
  // --------------------------------------------------------- tapes and trunk ----
  // Case snaps shut on a cassette: slide, two-part latch, a little spring.
  cassette_latch() {
    const out = new Float32Array(Math.floor(0.62 * SAMPLE_RATE));
    add(out, shape(filter(noise(0.16, 160), 'band', 2600, 1.4), (t) => Math.sin(Math.min(1, t / 0.16) * Math.PI)), 0, 0.5);
    add(out, shape(filter(noise(0.05, 161), 'band', 1500, 2), decay(95, 0.0006)), 0.16, 3);
    add(out, shape(filter(noise(0.06, 162), 'band', 2400, 2.5), decay(110, 0.0006)), 0.235, 3.4);
    return add(out, clang(0.3, 1250, 163, 26), 0.235, 0.35);
  },
  tape_play() {
    const out = new Float32Array(Math.floor(0.8 * SAMPLE_RATE));
    add(out, shape(filter(noise(0.08, 164), 'band', 900, 1.6), decay(60, 0.001)), 0, 3);
    add(out, shape(filter(noise(0.04, 165), 'band', 2700, 2.4), decay(130, 0.0006)), 0.07, 2);
    // Motor coming up to speed.
    return add(out, render(0.7, (t) => Math.sin(TAU * 310 * Math.min(t, 0.3 + t * 0.6) * Math.min(1, t * 3)) * 0.2 * Math.sin(Math.min(1, t / 0.7) * Math.PI)), 0.1, 1);
  },
  tape_stop: () => add(shape(filter(noise(0.16, 166), 'band', 1100, 1.6), decay(52, 0.001)), shape(filter(noise(0.04, 167), 'band', 3000, 2.4), decay(130, 0.0006)), 0.035, 1.6),
  tape_hiss() {
    const hiss = add(filter(noise(4.25, 168), 'band', 5200, 0.7), filter(noise(4.25, 169), 'low', 160), 0, 0.5);
    const r = rng(170);
    for (let i = 0; i < 14; i++) add(hiss, shape(filter(noise(0.02, 171 + i), 'band', 2200, 2), decay(210, 0.0005)), r() * 4.1, 0.9);
    for (let i = 0; i < hiss.length; i++) hiss[i] *= 0.9 + 0.1 * Math.sin((TAU * 1.9 * i) / SAMPLE_RATE);
    return loopable(hiss);
  },
  // ------------------------------------------------- found footage, and the board ----
  // A cassette the size of a paperback going down into a machine that has to think about it.
  vcr_load() {
    const out = new Float32Array(Math.floor(1.5 * SAMPLE_RATE));
    add(out, shape(filter(noise(0.1, 301), 'low', 800), decay(40)), 0, 2.4);
    add(out, filter(render(0.7, (t) => saw(88 + 30 * t, t) * Math.sin((t / 0.7) * Math.PI) * (0.6 + 0.4 * Math.sin(TAU * 23 * t))), 'band', 620, 1.4), 0.12, 0.7);
    add(out, clang(0.25, 260, 302, 30), 0.8, 0.7);
    return add(out, shape(filter(noise(0.2, 303), 'low', 420), decay(24)), 0.8, 2.6);
  },
  vcr_eject() {
    const out = new Float32Array(Math.floor(0.9 * SAMPLE_RATE));
    add(out, clang(0.2, 310, 304, 36), 0, 0.8);
    add(out, filter(render(0.5, (t) => saw(120 - 40 * t, t) * Math.sin((t / 0.5) * Math.PI)), 'band', 700, 1.4), 0.08, 0.6);
    return add(out, shape(filter(noise(0.12, 305), 'low', 900), decay(36)), 0.6, 2.2);
  },
  // Head drum, line whistle, and the room tone of a house with nobody talking in it.
  vcr_hum() {
    const hiss = filter(noise(4.25, 306), 'band', 3600, 0.5);
    const room = filter(noise(4.25, 307), 'low', 210);
    return loopable(render(4.25, (t, i) => 0.3 * hiss[i] * (0.85 + 0.15 * Math.sin(TAU * 0.47 * t)) + 0.9 * room[i]
      + 0.16 * Math.sin(TAU * 60 * t) + 0.07 * Math.sin(TAU * 180 * t) + 0.035 * Math.sin(TAU * 1798 * t)));
  },
  tape_tear() {
    const crackle = filter(noise(1.3, 308), 'band', 2300, 0.6);
    const low = filter(noise(1.3, 309), 'low', 300);
    return render(1.3, (t, i) => (crackle[i] * (0.5 + 0.5 * Math.sign(Math.sin(TAU * (31 + 17 * Math.sin(t * 9)) * t))) + low[i] * 0.8) * Math.sin(Math.min(1, t / 1.3) * Math.PI) ** 0.6);
  },
  // Silver on china. Once would be setting a place. This is somebody making it straight.
  cutlery() {
    const out = new Float32Array(Math.floor(0.9 * SAMPLE_RATE));
    [[0, 2350, 1], [0.09, 3120, 0.5], [0.31, 2680, 0.7]].forEach(([at, f, gain], i) => add(out, clang(0.5, f, 310 + i, 13), at, gain));
    return add(out, shape(filter(noise(0.05, 314), 'high', 3000), decay(90)), 0, 0.5);
  },
  glass_touch: () => add(render(1.8, (t) => (Math.sin(TAU * 1864 * t) + 0.42 * Math.sin(TAU * 4310 * t) * Math.exp(-t * 5) + 0.3 * Math.sin(TAU * 1869 * t)) * Math.min(1, t / 0.002) * Math.exp(-t * 2.8)), shape(filter(noise(0.02, 315), 'high', 4000), decay(200)), 0, 0.5),
  chair_scrape() {
    const wood = filter(noise(0.9, 316), 'band', 340, 2.4);
    return render(0.9, (t, i) => wood[i] * Math.sin((t / 0.9) * Math.PI) ** 0.7 * (0.55 + 0.45 * Math.sign(Math.sin(TAU * (26 + 14 * t) * t))));
  },
  pencil() {
    const lead = filter(noise(0.62, 317), 'band', 4200, 1.1);
    return render(0.62, (t, i) => lead[i] * Math.max(0, Math.sin(TAU * 5.4 * t + 0.6)) ** 0.6 * (1 - t / 0.7));
  },
  // A rubber stamp, and a desk that knows what it means.
  stamp() {
    const out = new Float32Array(Math.floor(0.4 * SAMPLE_RATE));
    add(out, shape(filter(noise(0.3, 318), 'low', 240), decay(26)), 0, 4);
    add(out, render(0.16, (t) => Math.sin(TAU * (120 - 260 * t) * t) * Math.exp(-t * 34)), 0, 1.4);
    return add(out, shape(filter(noise(0.05, 319), 'band', 1700, 0.9), decay(80)), 0.13, 0.5); // coming unstuck
  },
  trunk_open() {
    const out = new Float32Array(Math.floor(1.2 * SAMPLE_RATE));
    add(out, clang(0.4, 330, 185, 22), 0, 0.8);
    add(out, shape(filter(noise(0.12, 186), 'low', 900), decay(34)), 0, 2);
    return add(out, filter(render(0.9, (t) => saw(150 + 90 * t + 12 * Math.sin(t * 30), t) * Math.sin((t / 0.9) * Math.PI) * (0.5 + 0.5 * Math.sin(TAU * 14 * t))), 'band', 900, 2), 0.14, 0.5);
  },
  // Silver doing the job it was blessed for.
  medal_ting: () => add(clang(1.6, 1720, 187, 3), shape(filter(noise(0.1, 188), 'low', 1200), decay(50)), 0, 1.6),
  // A door shut in another room, and the action working.
  shot_subsonic() {
    const out = new Float32Array(Math.floor(0.55 * SAMPLE_RATE));
    add(out, shape(filter(noise(0.4, 189), 'low', 520), decay(17, 0.002)), 0, 2.6);
    add(out, render(0.2, (t) => Math.sin(TAU * (104 - 190 * t) * t) * Math.exp(-t * 24)), 0, 1.5);
    add(out, shape(filter(noise(0.3, 190), 'high', 3800), decay(15, 0.004)), 0.006, 0.35);
    return add(out, clang(0.2, 1150, 191, 42), 0.05, 0.3);
  },
  // Steam, three pipes, a quarter mile of valley. It starts flat and climbs.
  curfew_whistle() {
    const len = 7.5;
    const swell = (t) => Math.min(1, t / 1.6) ** 1.5 * Math.min(1, (len - t) / 2.4) ** 1.3;
    const pipes = render(len, (t) => {
      const bend = 1 - 0.09 * Math.exp(-t * 1.5) - 0.05 * Math.max(0, t - len + 2.2);
      return [233, 294, 349].reduce((s, f, i) => {
        const p = TAU * f * bend * t + 0.5 * Math.sin(TAU * 4.6 * t + i);
        return s + Math.sin(p) + 0.32 * Math.sin(2 * p) + 0.12 * Math.sin(3 * p);
      }, 0) * swell(t);
    });
    const steam = filter(noise(len, 192), 'band', 1300, 0.7);
    for (let i = 0; i < steam.length; i++) steam[i] *= swell(i / SAMPLE_RATE);
    add(pipes, steam, 0, 1.1);
    // Off the far side of the valley and back.
    const out = new Float32Array(Math.floor((len + 1.5) * SAMPLE_RATE));
    add(out, pipes, 0, 1);
    add(out, filter(pipes, 'low', 420), 0.9, 0.45);
    return filter(out, 'low', 1100);
  },
  // -------------------------------------------------------------- drainpipe ----
  pipe_grab: () => add(clang(0.7, 196, 150, 10), shape(filter(noise(0.16, 151), 'band', 1100, 0.8), decay(26, 0.004)), 0, 2),
  // Old iron giving a little under a hand, then the leather biting.
  pipe_creak() {
    const out = filter(render(0.62, (t) => {
      const f = 118 + 46 * Math.sin(t * 7) + 14 * Math.sin(t * 41);
      return saw(f, t) * Math.sin((t / 0.62) * Math.PI) ** 1.5 * (0.45 + 0.55 * Math.sin(TAU * 21 * t));
    }), 'band', 640, 1.8);
    return add(out, clang(0.5, 262, 152, 14), 0.02, 0.22);
  },
  leather_grip: () => filter(render(0.24, (t) => (Math.sin(TAU * 240 * t) > 0.5 ? 1 : 0.35) * (saw(310 + 500 * t, t) * 0.4 + Math.sin(t * 91000) * 0.5) * Math.sin((t / 0.24) * Math.PI) ** 1.4), 'band', 1250, 1.1),
  pipe_slip: () => shape(filter(add(noise(0.9, 153), render(0.9, (t) => saw(520 - 180 * t, t)), 0, 0.3), 'band', 1500, 1), (t) => Math.min(1, t / 0.08) * Math.min(1, (0.9 - t) / 0.4)),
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

export const LOOPS = new Set(['fire_loop', 'fire_rumble', 'tape_whir', 'mains_hum', 'neon_buzz', 'wind_loop', 'fluoro_hum', 'generator_loop', 'lift_loop', 'crusher_loop', 'fight_loop', 'tape_hiss', 'vcr_hum', 'steam_loop', 'fog_loop', 'sleet_loop', 'thaw_loop', 'whiteout_loop', 'slush_loop', 'spring_loop']);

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
