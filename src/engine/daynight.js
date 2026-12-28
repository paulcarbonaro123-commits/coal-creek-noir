// Day/night curves. Pure: colors are [r, g, b] in 0..1 sRGB.

export const PHASES = ['dusk', 'night', 'morning'];

const hex = (h) => [((h >> 16) & 255) / 255, ((h >> 8) & 255) / 255, (h & 255) / 255];

export const KEYFRAMES = {
  dusk: {
    fog: hex(0x4a3b4a), fogDensity: 0.024,
    ambient: hex(0x8a7a98), ground: hex(0x3a3038), ambientIntensity: 1.5,
    sun: hex(0xff9a62), sunIntensity: 0.9, sunDir: [-0.85, 0.32, 0.25],
    streetlight: 0.55, neon: 0.75, cone: 0.35, snowfall: 0.35,
  },
  night: {
    fog: hex(0x161c28), fogDensity: 0.031,
    ambient: hex(0x64789f), ground: hex(0x2a2a34), ambientIntensity: 1.25,
    sun: hex(0x8fa8d8), sunIntensity: 0.28, sunDir: [0.35, 0.8, 0.3],
    streetlight: 1, neon: 1, cone: 1, snowfall: 0.8,
  },
  morning: {
    fog: hex(0x9a9fa4), fogDensity: 0.047,
    ambient: hex(0xc4cad0), ground: hex(0x75777a), ambientIntensity: 2.3,
    sun: hex(0xd6dadd), sunIntensity: 0.55, sunDir: [0.6, 0.55, -0.4],
    streetlight: 0, neon: 0.3, cone: 0, snowfall: 1,
  },
};

/** The first clear morning. Not an hour the clock comes to: the season has to bring it. */
export const SPRING = {
  fog: hex(0xc9a468), fogDensity: 0.006,
  ambient: hex(0xb4c4dc), ground: hex(0x86704c), ambientIntensity: 1,
  sun: hex(0xffd288), sunIntensity: 2.6, sunDir: [-0.72, 0.46, 0.34],
  streetlight: 0, neon: 0.15, cone: 0, snowfall: 0,
};

const mix = (a, b, t) => (Array.isArray(a) ? a.map((v, i) => v + (b[i] - v) * t) : a + (b - a) * t);

/** `t` runs 0 (dusk) -> 1 (night) -> 2 (morning) -> 3 (dusk again). */
export function sampleSky(t) {
  const n = PHASES.length;
  const wrapped = ((t % n) + n) % n;
  const i = Math.floor(wrapped);
  const f = wrapped - i;
  const eased = f * f * (3 - 2 * f);
  const a = KEYFRAMES[PHASES[i]];
  const b = KEYFRAMES[PHASES[(i + 1) % n]];
  const out = {};
  for (const key of Object.keys(a)) out[key] = mix(a[key], b[key], eased);
  return out;
}

/** Any sky, leaning toward another. */
export const blendSky = (a, b, k) => (k <= 0 ? a : Object.fromEntries(Object.keys(a).map((key) => [key, mix(a[key], b[key], k)])));

export class DayNight {
  constructor(phase = 'night', secondsPerPhase = 6) {
    this.time = PHASES.indexOf(phase);
    this.target = this.time;
    this.speed = 1 / secondsPerPhase;
  }

  /** Time-lapse to the next phase. Pressing again mid-way queues another one. */
  advance() {
    this.target = Math.floor(this.target) + 1;
    return PHASES[this.target % PHASES.length];
  }

  get moving() {
    return this.time < this.target;
  }

  get phase() {
    return PHASES[Math.round(this.time) % PHASES.length];
  }

  update(dt) {
    if (this.moving) this.time = Math.min(this.target, this.time + dt * this.speed);
    return sampleSky(this.time);
  }
}
