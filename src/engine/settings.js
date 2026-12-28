// Player preferences. Pure: storage is passed in, so tests and private windows both work.
import { DEFAULT_GRAPHICS, GRAPHICS } from './quality.js';

export const SENSITIVITY = { min: 0.15, max: 2.5, step: 0.05, default: 1 };
export const RENDER_SCALES = { native: 'Native', soft: 'Performance (0.7x)', retro: 'Retro 1998 (0.5x)' };
export const STORAGE_KEY = 'coal-street.settings';
const DEFAULTS = { sensitivity: SENSITIVITY.default, invertY: false, graphics: DEFAULT_GRAPHICS, renderScale: 'native', volume: 0.8, debugGloves: false, grantMoves: false, voiceReadout: true, seenPrologue: false };

const within = (v, lo, hi, otherwise) => (v !== null && Number.isFinite(Number(v)) ? Math.min(hi, Math.max(lo, Number(v))) : otherwise);
const CHECK = {
  sensitivity: (v) => within(v, SENSITIVITY.min, SENSITIVITY.max, SENSITIVITY.default),
  invertY: (v) => v === true,
  graphics: (v) => (Object.hasOwn(GRAPHICS, v) ? v : DEFAULT_GRAPHICS),
  renderScale: (v) => (Object.hasOwn(RENDER_SCALES, v) ? v : DEFAULTS.renderScale),
  volume: (v) => within(v, 0, 1, DEFAULTS.volume),
  debugGloves: (v) => v === true,
  grantMoves: (v) => v === true,
  voiceReadout: (v) => v !== false,
  seenPrologue: (v) => v === true,
};

export class Settings {
  /** `guess` holds first-visit values, from what the machine looks like. Anything saved wins. */
  constructor(storage = null, guess = {}) {
    this.storage = storage;
    this.values = { ...DEFAULTS };
    for (const [key, value] of Object.entries(guess)) this.values[key] = CHECK[key](value);
    this.listeners = [];
    try {
      const saved = JSON.parse(storage?.getItem(STORAGE_KEY) ?? '{}');
      for (const key of Object.keys(DEFAULTS)) if (key in saved) this.values[key] = CHECK[key](saved[key]);
    } catch {
      // Blocked or corrupted storage: defaults will do.
    }
  }

  get(key) {
    return this.values[key];
  }

  set(key, value) {
    this.values[key] = CHECK[key](value);
    try {
      this.storage?.setItem(STORAGE_KEY, JSON.stringify(this.values));
    } catch {
      // Still applies for this visit.
    }
    for (const fn of this.listeners) fn(key, this.values[key]);
    return this.values[key];
  }

  /** Calls back now with every value, then again on each change. */
  subscribe(fn) {
    this.listeners.push(fn);
    for (const [key, value] of Object.entries(this.values)) fn(key, value);
  }
}

/** Canvas pixels per CSS pixel. Native follows the display, capped at 2. */
export function pixelRatio(renderScale, devicePixelRatio = 1) {
  if (renderScale === 'retro') return 0.5;
  const native = Math.min(2, Math.max(1, devicePixelRatio || 1));
  return renderScale === 'soft' ? native * 0.7 : native;
}
