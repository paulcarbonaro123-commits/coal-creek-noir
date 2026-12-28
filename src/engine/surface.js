// Painterly surfaces. Recipes lay down color, height and roughness at 256x256, tiling. bake() then goes over them with a brush:
// grain is gathered into strokes, edges stay sharp, and the result comes up to 512 with a normal map. Pure: runs in Node.
import { hashString, rng } from './random.js';

export const TEX_SIZE = 256;
const S = TEX_SIZE;
const N = S * S;
const MASK = S - 1;

const sat = (v) => (v < 0 ? 0 : v > 1 ? 1 : v);
export const smooth = (a, b, x) => {
  const t = sat((x - a) / (b - a));
  return t * t * (3 - 2 * t);
};
const at = (x, y) => ((y & MASK) << 8) | (x & MASK);

/** Tiling value noise, `fx` by `fy` cells across the texture, 0..1. */
function lattice(random, fx, fy, out, gain) {
  const grid = new Float32Array(fx * fy);
  for (let i = 0; i < grid.length; i++) grid[i] = random();
  for (let y = 0; y < S; y++) {
    const v = (y * fy) / S;
    const y0 = v | 0;
    const ty = (v - y0) * (v - y0) * (3 - 2 * (v - y0));
    const r0 = y0 * fx;
    const r1 = ((y0 + 1) % fy) * fx;
    for (let x = 0; x < S; x++) {
      const u = (x * fx) / S;
      const x0 = u | 0;
      const f = u - x0;
      const tx = f * f * (3 - 2 * f);
      const x1 = (x0 + 1) % fx;
      const a = grid[r0 + x0] + (grid[r0 + x1] - grid[r0 + x0]) * tx;
      const b = grid[r1 + x0] + (grid[r1 + x1] - grid[r1 + x0]) * tx;
      out[y * S + x] += (a + (b - a) * ty) * gain;
    }
  }
}

/** Layered tiling noise stretched to the full 0..1 range. */
export function fbm(seed, fx, fy = fx, octaves = 4) {
  const random = rng(seed);
  const out = new Float32Array(N);
  let gain = 1;
  for (let o = 0; o < octaves && Math.max(fx, fy) <= S; o++) {
    lattice(random, fx, fy, out, gain);
    fx *= 2;
    fy *= 2;
    gain *= 0.5;
  }
  let lo = Infinity;
  let hi = -Infinity;
  for (const v of out) {
    if (v < lo) lo = v;
    if (v > hi) hi = v;
  }
  for (let i = 0; i < N; i++) out[i] = (out[i] - lo) / (hi - lo);
  return out;
}

/** Running totals over a tile with `pad` pixels wrapped round every side, for box averages at any size for the same price. */
function totals(read, pad) {
  const W = S + pad * 2 + 1;
  const sum = new Float64Array(W * W);
  for (let y = 1; y < W; y++) {
    let row = 0;
    for (let x = 1; x < W; x++) {
      row += read((((y - 1 - pad) & MASK) << 8) | ((x - 1 - pad) & MASK));
      sum[y * W + x] = sum[(y - 1) * W + x] + row;
    }
  }
  return (x0, y0, x1, y1) => sum[(y1 + pad + 1) * W + x1 + pad + 1] - sum[(y0 + pad) * W + x1 + pad + 1] - sum[(y1 + pad + 1) * W + x0 + pad] + sum[(y0 + pad) * W + x0 + pad];
}

/** Box blur. */
function soften(field, r) {
  const box = totals((i) => field[i], r);
  const n = (2 * r + 1) ** 2;
  const out = new Float32Array(N);
  for (let y = 0; y < S; y++) for (let x = 0; x < S; x++) out[y * S + x] = box(x - r, y - r, x + r, y + r) / n;
  return out;
}

/** Each pixel takes the average of the calmest quarter of its surroundings. Grain goes, edges stay: it reads as brushwork. */
function brushed(rgb, r) {
  const parts = [0, 1, 2].map((c) => totals((i) => rgb[i * 3 + c], r));
  const light = (i) => rgb[i * 3] * 0.3 + rgb[i * 3 + 1] * 0.59 + rgb[i * 3 + 2] * 0.11;
  const square = totals((i) => light(i) ** 2, r);
  const n = (r + 1) ** 2;
  const out = new Float32Array(N * 3);
  const mean = [0, 0, 0];
  for (let y = 0; y < S; y++) {
    for (let x = 0; x < S; x++) {
      let best = Infinity;
      for (let q = 0; q < 4; q++) {
        const x0 = q & 1 ? x : x - r;
        const y0 = q & 2 ? y : y - r;
        for (let c = 0; c < 3; c++) mean[c] = parts[c](x0, y0, x0 + r, y0 + r) / n;
        const spread = square(x0, y0, x0 + r, y0 + r) / n - (mean[0] * 0.3 + mean[1] * 0.59 + mean[2] * 0.11) ** 2;
        if (spread >= best) continue;
        best = spread;
        out.set(mean, (y * S + x) * 3);
      }
    }
  }
  return out;
}

/** Marks every surface shares: where the brush went, and how far the hand wandered. Made once. */
let hand = null;
const strokes = () => (hand ??= { along: fbm(4021, 7, 72, 3), across: fbm(4022, 72, 7, 3), turn: fbm(4023, 4, 4, 2), driftX: fbm(4024, 9, 9, 3), driftY: fbm(4025, 9, 9, 3) });

/** Tangent-space normals from relief. `k` is how steep a full step between neighbors is. */
export function normalsFrom(height, size, k) {
  const out = new Uint8Array(size * size * 4);
  const m = size - 1;
  for (let y = 0; y < size; y++) {
    const up = ((y + 1) & m) * size;
    const down = ((y - 1) & m) * size;
    for (let x = 0; x < size; x++) {
      const nx = (height[y * size + ((x - 1) & m)] - height[y * size + ((x + 1) & m)]) * 0.5 * k;
      const ny = (height[down + x] - height[up + x]) * 0.5 * k;
      const len = Math.sqrt(nx * nx + ny * ny + 1);
      const o = (y * size + x) * 4;
      out[o] = (nx / len) * 127.5 + 127.5;
      out[o + 1] = (ny / len) * 127.5 + 127.5;
      out[o + 2] = 127.5 / len + 127.5;
      out[o + 3] = 255;
    }
  }
  return out;
}

export class Surface {
  constructor(name) {
    this.seed = hashString(name);
    this.random = rng(this.seed);
    this.rgb = new Float32Array(N * 3);
    this.alpha = new Float32Array(N).fill(255);
    this.height = new Float32Array(N).fill(0.5);
    this.rough = new Float32Array(N).fill(0.85);
    this.brush = 2; // how wide a stroke gathers, 0 for print and wire
    this.weave = null; // (u, v) => -1..1, thread too fine to paint at 256
  }

  field(fx, fy, octaves) {
    this.seed = (this.seed + 7919) >>> 0;
    return fbm(this.seed, fx, fy, octaves);
  }

  fill([r, g, b], rough = 0.85, height = 0.5) {
    for (let i = 0; i < N; i++) {
      this.rgb[i * 3] = r;
      this.rgb[i * 3 + 1] = g;
      this.rgb[i * 3 + 2] = b;
    }
    this.rough.fill(rough);
    this.height.fill(height);
    return this;
  }

  mix(i, [r, g, b], t) {
    const c = this.rgb;
    i *= 3;
    c[i] += (r - c[i]) * t;
    c[i + 1] += (g - c[i + 1]) * t;
    c[i + 2] += (b - c[i + 2]) * t;
  }

  scale(i, k) {
    i *= 3;
    this.rgb[i] *= k;
    this.rgb[i + 1] *= k;
    this.rgb[i + 2] *= k;
  }

  /** Lighten and darken by a noise field. */
  tone(field, amount) {
    for (let i = 0; i < N; i++) this.scale(i, 1 + (field[i] - 0.5) * amount);
    return this;
  }

  relief(field, amount) {
    for (let i = 0; i < N; i++) this.height[i] += (field[i] - 0.5) * amount;
    return this;
  }

  grain(amount, relief = 0) {
    for (let i = 0; i < N; i++) {
      const v = this.random() - 0.5;
      this.scale(i, 1 + v * amount);
      this.height[i] += v * relief;
    }
    return this;
  }

  /** Where `field` rises from lo to hi, blend to a color, roughness and height offset. */
  stain(field, lo, hi, color, strength = 1, rough = null, lift = 0) {
    for (let i = 0; i < N; i++) {
      const t = smooth(lo, hi, field[i]) * strength;
      if (t <= 0) continue;
      this.mix(i, color, t);
      if (rough !== null) this.rough[i] += (rough - this.rough[i]) * t;
      this.height[i] += lift * t;
    }
    return this;
  }

  /** Runs of rust or soot that start at a point and fade downward. */
  drips(count, color, strength, length = 120) {
    for (let n = 0; n < count; n++) {
      let x = this.random() * S;
      const y0 = this.random() * S;
      const len = length * (0.4 + this.random());
      const w = 1 + this.random() * 4;
      for (let k = 0; k < len; k++) {
        x += (this.random() - 0.5) * 0.5;
        const t = (1 - k / len) * strength;
        for (let d = -w; d <= w; d++) this.mix(at(x + d, y0 + k), color, t * (1 - Math.abs(d) / (w + 1)));
      }
    }
    return this;
  }

  cracks(count, length, color, depth = 0.4) {
    for (let n = 0; n < count; n++) {
      let x = this.random() * S;
      let y = this.random() * S;
      let a = this.random() * 6.28;
      for (let k = 0; k < length; k++) {
        a += (this.random() - 0.5) * 0.7;
        x += Math.cos(a);
        y += Math.sin(a);
        const i = at(x, y);
        this.mix(i, color, 0.8);
        this.height[i] -= depth;
        this.mix(at(x + 1, y), color, 0.35);
      }
    }
    return this;
  }

  /** Rounded stones or flecks. */
  pebbles(count, rMin, rMax, colorOf, lift = 0.35) {
    for (let n = 0; n < count; n++) {
      const cx = this.random() * S;
      const cy = this.random() * S;
      const r = rMin + this.random() ** 2 * (rMax - rMin);
      const squash = 0.6 + this.random() * 0.5;
      const color = colorOf(this.random);
      for (let y = -Math.ceil(r); y <= r; y++) {
        for (let x = -Math.ceil(r); x <= r; x++) {
          const d = Math.hypot(x * squash, y) / r;
          if (d >= 1) continue;
          const i = at(cx + x, cy + y);
          const dome = Math.sqrt(1 - d * d);
          this.mix(i, color, Math.min(1, dome * 2));
          this.scale(i, 0.72 + dome * 0.32 - (y / r) * 0.08);
          this.height[i] = Math.max(this.height[i], 0.35 + dome * lift);
        }
      }
    }
    return this;
  }

  rect(x, y, w, h, { color = null, t = 1, rough = null, height = null, lift = 0, alpha = null } = {}) {
    for (let j = Math.round(y); j < y + h; j++) {
      for (let i = Math.round(x); i < x + w; i++) {
        const k = at(i, j);
        if (color) this.mix(k, color, t);
        if (rough !== null) this.rough[k] = rough;
        if (height !== null) this.height[k] = height;
        this.height[k] += lift;
        if (alpha !== null) this.alpha[k] = alpha;
      }
    }
    return this;
  }

  /** A raised (lift > 0) or sunk panel with lit and shadowed edges. */
  panel(x, y, w, h, lift, { color = null, rough = null, edge = 3 } = {}) {
    this.rect(x, y, w, h, { color, rough, lift });
    const up = lift > 0;
    for (let e = 0; e < edge; e++) {
      const k = 1 - e / edge;
      for (let i = 0; i < w; i++) {
        this.scale(at(x + i, y + e), up ? 1 + 0.3 * k : 1 - 0.45 * k);
        this.scale(at(x + i, y + h - 1 - e), up ? 1 - 0.45 * k : 1 + 0.22 * k);
      }
      for (let j = 0; j < h; j++) {
        this.scale(at(x + e, y + j), up ? 1 + 0.18 * k : 1 - 0.35 * k);
        this.scale(at(x + w - 1 - e, y + j), up ? 1 - 0.35 * k : 1 + 0.15 * k);
      }
    }
    return this;
  }

  /** Dirt settles in the low places. */
  settle(amount = 0.45) {
    for (let i = 0; i < N; i++) this.scale(i, 1 - amount * sat(0.5 - this.height[i]) * 2);
    return this;
  }

  /**
   * The finished surface, bottom row first: { size, color: RGBA bytes, height: 0..1 floats, rough: RGBA bytes at 256 }.
   * `size` is a power of two, 256 or more.
   */
  bake(size = S) {
    const paint = this.brush ? brushed(this.rgb, this.brush) : this.rgb;
    const relief = soften(this.height, 1);
    const around = soften(this.height, 5);
    const rough = soften(this.rough, 1);
    const { along, across, turn, driftX, driftY } = strokes();
    const wander = this.brush ? 2.6 : 0;
    const M = size * size;
    const color = new Uint8Array(M * 4);
    const height = new Float32Array(M);
    const step = S / size;
    for (let y = 0; y < size; y++) {
      for (let x = 0; x < size; x++) {
        const o = (size - 1 - y) * size + x;
        const near = at(x * step, y * step);
        const u = x * step + (driftX[near] - 0.5) * wander;
        const v = y * step + (driftY[near] - 0.5) * wander;
        const x0 = Math.floor(u);
        const y0 = Math.floor(v);
        const fx = u - x0;
        const fy = v - y0;
        const [a, b, c, d] = [at(x0, y0), at(x0 + 1, y0), at(x0, y0 + 1), at(x0 + 1, y0 + 1)];
        const [wa, wb, wc, wd] = [(1 - fx) * (1 - fy), fx * (1 - fy), (1 - fx) * fy, fx * fy];
        const blend = (f) => f[a] * wa + f[b] * wb + f[c] * wc + f[d] * wd;
        let h = blend(relief);
        // One pass of the brush one way, one the other, and light laid along whatever stands proud.
        const t = smooth(0.4, 0.6, turn[near]);
        const mark = this.brush ? blend(along) * (1 - t) + blend(across) * t - 0.5 : 0;
        const proud = h - blend(around);
        let tone = 1 + mark * 0.2 + Math.max(-0.22, Math.min(0.26, proud * 0.75));
        h += mark * 0.05;
        if (this.weave) {
          const thread = this.weave(x / size, y / size);
          tone *= 1 + thread * 0.07;
          h += thread * 0.05;
        }
        let r = (paint[a * 3] * wa + paint[b * 3] * wb + paint[c * 3] * wc + paint[d * 3] * wd) * tone;
        let g = (paint[a * 3 + 1] * wa + paint[b * 3 + 1] * wb + paint[c * 3 + 1] * wc + paint[d * 3 + 1] * wd) * tone;
        let e = (paint[a * 3 + 2] * wa + paint[b * 3 + 2] * wb + paint[c * 3 + 2] * wc + paint[d * 3 + 2] * wd) * tone;
        // A painter's color: a little cleaner than the real thing.
        const gray = r * 0.3 + g * 0.59 + e * 0.11;
        r = gray + (r - gray) * 1.14;
        g = gray + (g - gray) * 1.14;
        e = gray + (e - gray) * 1.14;
        color[o * 4] = r < 0 ? 0 : r > 255 ? 255 : r;
        color[o * 4 + 1] = g < 0 ? 0 : g > 255 ? 255 : g;
        color[o * 4 + 2] = e < 0 ? 0 : e > 255 ? 255 : e;
        color[o * 4 + 3] = blend(this.alpha);
        height[o] = sat(h);
      }
    }
    const bytes = new Uint8Array(N * 4);
    for (let y = 0; y < S; y++) {
      for (let x = 0; x < S; x++) {
        const q = sat(rough[y * S + x]) * 255;
        const o = ((S - 1 - y) * S + x) * 4;
        bytes[o] = q;
        bytes[o + 1] = q;
        bytes[o + 2] = q;
        bytes[o + 3] = 255;
      }
    }
    return { size, color, height, rough: bytes };
  }
}

// --------------------------------------------------------------- recipes ----

function bricks(s, base, mortar, { soot = 0.5, moss = 0.42 } = {}) {
  s.fill(mortar, 0.95, 0.2);
  const rows = 24;
  const cols = 8;
  const shades = Array.from({ length: rows * cols }, () => s.random());
  const wobble = s.field(16, 16, 3);
  const wear = s.field(32, 32, 3);
  for (let y = 0; y < S; y++) {
    for (let x = 0; x < S; x++) {
      const i = y * S + x;
      const w = (wobble[i] - 0.5) * 1.6;
      const v = ((y + w) * rows) / S;
      const row = ((Math.floor(v) % rows) + rows) % rows;
      const u = ((x + w) * cols) / S + (row % 2) * 0.5;
      const col = ((Math.floor(u) % cols) + cols) % cols;
      const fy = (v - Math.floor(v)) * 10.7;
      const fx = (u - Math.floor(u)) * 32;
      // Hand-made: the corners are gone, and the face swells a little in the middle.
      const edge = Math.min(fx - 0.7, 31.3 - fx, fy - 0.7, 10 - fy, (Math.min(fx, 32 - fx) + Math.min(fy, 10.7 - fy) - 3.2) * 0.8);
      const body = smooth(-0.3, 2.2, edge - (wear[i] > 0.72 ? 0.8 : 0));
      if (body <= 0) continue;
      const shade = shades[row * cols + col];
      const k = 0.68 + shade * 0.55;
      const burnt = shade > 0.86 ? 0.55 : 1;
      s.mix(i, [base[0] * k * burnt, base[1] * k * burnt, base[2] * k * burnt], body);
      s.height[i] = 0.2 + body * (0.6 + shade * 0.12);
      s.rough[i] = 0.95 - body * 0.14;
    }
  }
  s.grain(0.12, 0.04).tone(wear, 0.35);
  s.stain(s.field(3, 2, 5), 0.52, 0.95, [26, 24, 26], soot, 0.7);
  s.stain(s.field(5, 5, 4), 0.72, 1, [170, 164, 154], 0.35); // efflorescence
  s.drips(7, [24, 22, 24], 0.3, 170);
  s.stain(s.field(4, 5, 5), 0.6, 0.86, [74, 86, 48], moss, 0.98, 0.05);
}

function planks(s, count, base, { gap = 2, stain = 0.4 } = {}) {
  s.fill(base, 0.8);
  const grain = s.field(3, 64, 3);
  const fine = s.field(4, 128, 2);
  const w = S / count;
  for (let p = 0; p < count; p++) {
    const k = 0.78 + s.random() * 0.42;
    const shift = Math.floor(s.random() * S);
    for (let y = Math.floor(p * w); y < (p + 1) * w; y++) {
      for (let x = 0; x < S; x++) {
        const i = at(x, y);
        const g = grain[at(x + shift, y + shift)];
        s.scale(i, k * (0.72 + g * 0.42 + fine[at(x + shift, y)] * 0.16));
        const e = Math.min(y - p * w, (p + 1) * w - y);
        s.height[i] = 0.45 + g * 0.25;
        if (e < gap) {
          s.scale(i, 0.35);
          s.height[i] = 0.05;
        }
      }
    }
  }
  s.stain(s.field(4, 3, 4), 0.55, 0.95, [38, 30, 24], stain, 0.6);
}

function cloth(s, base, weave = 2, relief = 0.25) {
  s.fill(base, 0.95);
  const folds = s.field(5, 3, 3);
  for (let y = 0; y < S; y++) {
    for (let x = 0; x < S; x++) {
      const i = y * S + x;
      const t = ((x >> (weave - 1)) + (y >> (weave - 1))) % 2;
      s.scale(i, 0.94 + t * 0.1);
      s.height[i] = 0.4 + t * relief;
    }
  }
  s.tone(folds, 0.4).relief(folds, 0.35);
  s.weave = twill(weave > 1 ? 40 : 64);
}

/** Herringbone, `n` ribs across. */
const twill = (n) => (u, v) => {
  const rib = Math.floor(u * (n / 5)) % 2 ? 1 : -1;
  return Math.sin((u * rib + v) * n * Math.PI * 2);
};

export const RECIPES = {
  asphalt(s) {
    s.fill([58, 59, 63], 0.82);
    s.pebbles(2600, 0.7, 2, (r) => { const k = 48 + r() * 36; return [k, k, k * 1.05]; }, 0.22);
    s.tone(s.field(6, 6, 4), 0.4).grain(0.24, 0.12);
    s.cracks(3, 200, [24, 24, 27], 0.4);
    s.stain(s.field(2, 3, 3), 0.62, 0.8, [34, 34, 38], 0.6, 0.6); // old tar patch
    // Standing melt: dark, flat and mirror-smooth.
    s.stain(s.field(3, 3, 4), 0.55, 0.7, [22, 23, 28], 0.78, 0.09, -0.32);
  },
  dirt(s) {
    s.fill([74, 58, 44], 0.92);
    s.tone(s.field(5, 5, 5), 0.7).relief(s.field(8, 8, 4), 0.6).grain(0.26, 0.18);
    s.pebbles(420, 1, 4.2, (r) => { const k = 58 + r() * 38; return [k, k * 0.9, k * 0.78]; });
    s.stain(s.field(3, 4, 4), 0.62, 0.8, [34, 28, 24], 0.75, 0.22, -0.3); // slush ruts
    s.stain(s.field(6, 6, 4), 0.78, 0.95, [176, 182, 190], 0.7, 0.7, 0.1); // frost
  },
  gravel(s) {
    s.fill([44, 42, 41], 0.95, 0.12);
    s.pebbles(1900, 3, 9, (r) => { const k = 62 + r() * 72; return [k, k * 0.97, k * (0.88 + r() * 0.1)]; }, 0.6);
    s.tone(s.field(4, 4, 4), 0.5).grain(0.16, 0.06).settle(0.7);
    s.stain(s.field(4, 4, 3), 0.7, 0.95, [40, 30, 24], 0.5, 0.45);
  },
  snow(s) {
    s.fill([196, 206, 222], 0.72);
    const drift = s.field(4, 4, 5);
    s.tone(drift, 0.24).relief(drift, 0.9).relief(s.field(32, 32, 3), 0.35).grain(0.08, 0.16);
    s.stain(s.field(5, 5, 4), 0.74, 1, [120, 120, 126], 0.4); // road grit
  },
  sidewalk(s) {
    s.fill([58, 57, 58], 0.9, 0.08);
    const flags = [[0, 0, 128, 90], [128, 0, 128, 90], [-40, 90, 104, 82], [64, 90, 152, 82], [0, 172, 146, 84], [146, 172, 110, 84]];
    const wobble = s.field(10, 10, 3);
    const face = s.field(6, 6, 4);
    for (const [x, y, w, h] of flags) {
      const k = 0.84 + s.random() * 0.3;
      const base = [118 * k, 116 * k, 112 * (k + (s.random() - 0.5) * 0.08)];
      for (let j = 0; j < h; j++) {
        for (let i = 0; i < w; i++) {
          const o = at(x + i, y + j);
          const n = (wobble[o] - 0.5) * 5;
          const edge = Math.min(i, w - i, j, h - j, (Math.min(i, w - i) + Math.min(j, h - j) - 7) * 0.75) - 2.2 + n;
          const body = smooth(0, 5, edge);
          s.mix(o, base.map((v) => v * (0.82 + face[o] * 0.36)), body);
          s.height[o] = 0.08 + body * (0.62 + face[o] * 0.16);
        }
      }
    }
    s.grain(0.08, 0.04).cracks(2, 80, [52, 51, 51], 0.25);
    s.stain(s.field(5, 5, 4), 0.62, 0.86, [72, 84, 50], 0.4, 0.98); // moss in the joints and out over them
    s.stain(s.field(3, 3, 4), 0.58, 0.78, [54, 56, 62], 0.7, 0.16, -0.06);
    s.stain(s.field(7, 7, 4), 0.74, 0.95, [180, 180, 178], 0.4); // road salt
  },
  stone(s) {
    s.fill([134, 129, 117], 0.88);
    s.tone(s.field(3, 4, 4), 0.5).tone(s.field(14, 14, 3), 0.26).relief(s.field(9, 9, 4), 0.55).grain(0.06);
    s.stain(s.field(5, 5, 4), 0.6, 0.9, [92, 92, 90], 0.55, 0.7, -0.05);
    s.stain(s.field(4, 4, 5), 0.66, 0.9, [82, 94, 56], 0.5, 0.98, 0.05); // moss
    s.stain(s.field(6, 6, 4), 0.76, 0.95, [172, 166, 150], 0.5); // where hands and weather have been at it
    s.cracks(2, 90, [64, 60, 54], 0.25);
  },
  concrete(s) {
    s.fill([110, 109, 104], 0.9);
    s.tone(s.field(4, 4, 5), 0.42).relief(s.field(12, 12, 4), 0.25).grain(0.14, 0.12);
    s.pebbles(120, 0.8, 2.4, () => [54, 53, 52], -0.25);
    s.cracks(4, 170, [42, 41, 41], 0.4);
    s.rect(0, 0, S, 3, { color: [56, 55, 54], t: 0.7, height: 0.2 });
    s.drips(10, [52, 46, 40], 0.4, 180);
    s.stain(s.field(3, 2, 4), 0.62, 0.92, [58, 54, 50], 0.5, 0.55);
  },
  concrete_oily(s) {
    RECIPES.concrete(s);
    s.stain(s.field(4, 4, 4), 0.52, 0.74, [26, 23, 22], 0.8, 0.12, -0.12);
    s.stain(s.field(9, 9, 3), 0.7, 0.95, [92, 54, 30], 0.4);
  },
  brick_red: (s) => bricks(s, [142, 70, 54], [92, 84, 78]),
  brick_dark: (s) => bricks(s, [96, 68, 60], [60, 56, 54], { soot: 0.65 }),
  brick_tan: (s) => bricks(s, [156, 132, 98], [104, 98, 88], { soot: 0.45 }),
  stucco(s) {
    s.fill([150, 138, 116], 0.94);
    s.relief(s.field(48, 48, 3), 0.6).tone(s.field(5, 4, 5), 0.34).grain(0.12, 0.12);
    s.cracks(4, 150, [66, 58, 50], 0.4);
    s.stain(s.field(4, 3, 4), 0.74, 0.86, [104, 76, 62], 0.6, 0.9, -0.3); // fallen patches show brick
    s.drips(12, [50, 44, 40], 0.36, 200);
  },
  clapboard(s) {
    s.fill([140, 146, 132], 0.82);
    const grain = s.field(3, 48, 4);
    const paint = s.field(5, 20, 4);
    const boards = Array.from({ length: 8 }, () => 0.86 + s.random() * 0.26);
    for (let y = 0; y < S; y++) {
      const f = (y % 32) / 32;
      for (let x = 0; x < S; x++) {
        const i = y * S + x;
        // Each board leans out over the one below, and its bottom edge is worn round.
        s.height[i] = 0.2 + f * 0.62 - smooth(0.9, 1, f) * 0.3 + (grain[i] - 0.5) * 0.16;
        s.scale(i, boards[y >> 5] * (f < 0.1 ? 0.34 + f * 4 : 0.9 + f * 0.16) * (0.88 + grain[i] * 0.24));
      }
    }
    s.stain(paint, 0.56, 0.68, [116, 98, 76], 0.92, 0.96, -0.1); // bare wood
    s.stain(grain, 0.66, 0.9, [70, 58, 46], 0.4, 0.95, -0.08);
    s.tone(s.field(4, 4, 4), 0.26).drips(8, [58, 52, 44], 0.35, 120);
    s.stain(s.field(4, 4, 5), 0.68, 0.9, [84, 94, 60], 0.36, 0.98);
  },
  tar(s) {
    s.fill([40, 40, 44], 0.7).tone(s.field(6, 6, 4), 0.5).grain(0.3, 0.3);
  },
  shingle(s) {
    s.fill([66, 62, 62], 0.95);
    for (let y = 0; y < S; y++) {
      for (let x = 0; x < S; x++) {
        const row = y >> 5;
        const u = (x + (row % 2) * 16) % 32;
        const f = (y % 32) / 32;
        const i = y * S + x;
        s.height[i] = 0.2 + f * 0.6;
        const cell = Math.sin(row * 12.9 + ((x + (row % 2) * 16) >> 5) * 78.2) * 0.5 + 0.5;
        s.scale(i, (u < 2 || f < 0.06 ? 0.4 : 0.8 + cell * 0.4));
      }
    }
    s.grain(0.3, 0.2).tone(s.field(5, 5, 4), 0.4);
  },
  wood: (s) => planks(s, 5, [136, 104, 70]),
  wood_dark: (s) => planks(s, 6, [84, 60, 42], { stain: 0.55 }),
  crate(s) {
    planks(s, 5, [142, 112, 74]);
    const dark = [92, 68, 44];
    for (const r of [[0, 0, S, 28], [0, 228, S, 28], [0, 0, 28, S], [228, 0, 28, S]]) s.panel(...r, 0.3, { color: null });
    for (const r of [[0, 0, S, 28], [0, 228, S, 28]]) s.rect(...r, { color: dark, t: 0.35 });
    for (const [x, y] of [[12, 12], [242, 12], [12, 242], [242, 242]]) s.rect(x, y, 4, 4, { color: [40, 38, 38], rough: 0.4 });
  },
  door(s) {
    s.fill([70, 50, 38], 0.55);
    s.tone(s.field(32, 2, 4), 0.4).grain(0.1);
    s.panel(38, 28, 180, 96, -0.25, { color: [20, 24, 30], rough: 0.12 });
    s.panel(38, 146, 84, 86, -0.18);
    s.panel(134, 146, 84, 86, -0.18);
    s.panel(222, 128, 14, 22, 0.35, { color: [176, 150, 84], rough: 0.25 });
    s.stain(s.field(5, 5, 4), 0.66, 0.9, [118, 104, 86], 0.4, 0.9);
  },
  steel_door(s) {
    s.fill([78, 84, 82], 0.5);
    s.tone(s.field(5, 5, 4), 0.3).grain(0.08);
    s.panel(16, 14, 224, 228, 0.12);
    s.panel(196, 118, 24, 44, 0.3, { color: [150, 150, 146], rough: 0.25 });
    s.stain(s.field(5, 3, 5), 0.6, 0.8, [104, 58, 34], 0.85, 0.95, -0.1);
    s.drips(12, [96, 54, 32], 0.6, 110);
  },
  glass_dark(s) {
    s.fill([20, 26, 34], 0.08).tone(s.field(3, 3, 4), 0.6);
    s.stain(s.field(6, 6, 5), 0.6, 0.95, [92, 100, 108], 0.42, 0.7); // frost and grime
    s.stain(s.field(24, 3, 3), 0.75, 1, [70, 72, 76], 0.3, 0.6);
  },
  glass_frosted(s) {
    s.fill([255, 206, 130], 0.6);
    // Somebody's lamp, low and to one side, and the curtains either side of it.
    const folds = s.field(26, 2, 2);
    for (let y = 0; y < S; y++) {
      for (let x = 0; x < S; x++) {
        const i = y * S + x;
        const lamp = Math.exp(-(((x - 150) / 78) ** 2) - ((y - 158) / 92) ** 2);
        const curtain = smooth(66, 30, Math.min(x, S - x) + Math.sin(y * 0.028) * 9);
        s.scale(i, 0.4 + 0.72 * lamp);
        s.mix(i, [166 * (0.5 + folds[i] * 0.7), 88 * (0.5 + folds[i] * 0.7), 48 * (0.5 + folds[i] * 0.7)], curtain * 0.82);
      }
    }
    s.stain(s.field(6, 6, 5), 0.62, 0.95, [150, 116, 78], 0.4, 0.8);
  },
  /** A shop window somebody soaped over from the inside on the last day: big overlapping circles of the rag, thickest at their rims. */
  glass_soaped(s) {
    s.fill([70, 82, 90], 0.3).tone(s.field(3, 3, 3), 0.5);
    const streak = s.field(10, 10, 3);
    const film = new Float32Array(N).fill(0.16);
    for (let n = 0; n < 26; n++) {
      const [cx, cy, r] = [s.random() * S, s.random() * S, 20 + s.random() * 30];
      for (let y = -r | 0; y <= r; y++) {
        for (let x = -r | 0; x <= r; x++) {
          const d = Math.hypot(x, y) / r;
          if (d > 1) continue;
          const i = at(cx + x, cy + y);
          film[i] += (0.13 + 0.24 * smooth(0.7, 0.92, d) * smooth(1, 0.95, d)) * (0.6 + streak[i] * 0.8);
        }
      }
    }
    for (let i = 0; i < N; i++) {
      const k = Math.min(0.86, film[i]);
      s.mix(i, [206, 210, 206], k);
      s.rough[i] = 0.25 + k * 0.6;
      s.height[i] = 0.4 + k * 0.12;
    }
  },
  rust(s) {
    s.fill([112, 66, 42], 0.92);
    s.tone(s.field(5, 5, 5), 0.85).relief(s.field(20, 20, 4), 0.6).grain(0.3, 0.25);
    s.stain(s.field(6, 6, 4), 0.62, 0.8, [60, 36, 28], 0.8, 0.95, -0.15);
    s.stain(s.field(4, 4, 4), 0.72, 0.84, [96, 104, 108], 0.8, 0.42, 0.15); // surviving paint
    s.drips(14, [58, 32, 22], 0.5, 160);
  },
  metal(s) {
    s.fill([98, 102, 108], 0.42);
    s.tone(s.field(4, 4, 5), 0.34).grain(0.08, 0.05);
    s.stain(s.field(5, 5, 5), 0.64, 0.78, [104, 62, 40], 0.8, 0.92, -0.1);
    s.stain(s.field(3, 6, 4), 0.62, 0.9, [36, 34, 34], 0.55, 0.2); // oil film
    s.drips(8, [70, 46, 34], 0.45, 130);
  },
  corrugated(s) {
    s.fill([118, 122, 124], 0.48);
    const rust = s.field(5, 3, 5);
    for (let y = 0; y < S; y++) {
      for (let x = 0; x < S; x++) {
        const i = y * S + x;
        const w = Math.sin((x / 16) * Math.PI * 2);
        s.height[i] = 0.5 + w * 0.48;
        s.scale(i, 0.84 + w * 0.2);
      }
    }
    s.stain(rust, 0.5, 0.74, [118, 64, 36], 0.88, 0.95);
    s.stain(s.field(6, 5, 4), 0.72, 0.9, [66, 36, 26], 0.8, 0.95);
    s.drips(18, [84, 46, 28], 0.55, 200).grain(0.1);
    s.rect(0, 0, S, 3, { color: [40, 34, 32], t: 0.8 });
    for (let x = 4; x < S; x += 32) for (const y of [10, 138]) s.rect(x, y, 4, 4, { color: [66, 52, 44], lift: 0.2 });
  },
  painted_steel(s) {
    s.fill([150, 150, 150], 0.4);
    s.tone(s.field(5, 5, 4), 0.24).grain(0.06, 0.04);
    s.stain(s.field(6, 6, 5), 0.68, 0.78, [100, 58, 36], 0.9, 0.95, -0.14);
    s.drips(8, [84, 50, 34], 0.4, 100);
  },
  car_paint(s) {
    s.fill([176, 176, 176], 0.3);
    s.tone(s.field(3, 3, 5), 0.3).grain(0.05);
    s.stain(s.field(4, 3, 4), 0.66, 0.8, [98, 56, 36], 0.85, 0.95, -0.08);
    s.stain(s.field(3, 2, 4), 0.55, 0.95, [120, 114, 106], 0.4, 0.75); // salt spray
  },
  treadplate(s) {
    s.fill([92, 94, 98], 0.45, 0.35);
    for (let gy = 0; gy < 16; gy++) {
      for (let gx = 0; gx < 16; gx++) {
        const flip = (gx + gy) % 2;
        for (let k = -6; k <= 6; k++) {
          for (let w = -1; w <= 1; w++) {
            const x = gx * 16 + 8 + (flip ? k : w);
            const y = gy * 16 + 8 + (flip ? w : k);
            s.height[at(x, y)] = 0.85;
            s.scale(at(x, y), 1.25);
          }
        }
      }
    }
    s.stain(s.field(5, 5, 4), 0.58, 0.8, [92, 56, 38], 0.75, 0.95).grain(0.14);
  },
  grate(s) {
    s.fill([84, 74, 68], 0.7, 0.6);
    s.alpha.fill(0);
    for (let k = 0; k < S; k += 32) {
      s.rect(k, 0, 8, S, { alpha: 255 });
      s.rect(0, k, S, 5, { alpha: 255 });
    }
    s.tone(s.field(6, 6, 4), 0.6).stain(s.field(5, 5, 4), 0.5, 0.75, [104, 60, 38], 0.7);
  },
  chainlink(s) {
    s.brush = 0;
    s.fill([150, 154, 158], 0.5, 0.6);
    s.alpha.fill(0);
    for (let y = 0; y < S; y++) {
      for (let k = 0; k < S; k += 32) {
        for (let w = 0; w < 4; w++) {
          for (const x of [y + k + w, k - y + w]) {
            const i = at(x, y);
            s.alpha[i] = w === 0 || w === 3 ? 150 : 255;
            s.scale(i, w === 1 ? 1.15 : 0.8);
          }
        }
      }
    }
    s.stain(s.field(5, 5, 4), 0.55, 0.8, [112, 74, 52], 0.7);
  },
  tile_floor(s) {
    s.fill([64, 62, 60], 0.9, 0.2);
    for (let ty = 0; ty < 4; ty++) {
      for (let tx = 0; tx < 4; tx++) {
        const k = 0.86 + s.random() * 0.22;
        const c = (tx + ty) % 2 ? [168, 160, 142] : [92, 40, 36];
        s.rect(tx * 64 + 2, ty * 64 + 2, 60, 60, { color: c.map((v) => v * k), rough: 0.22 + s.random() * 0.14, height: 0.55 + s.random() * 0.05 });
      }
    }
    s.tone(s.field(5, 5, 5), 0.3);
    s.stain(s.field(4, 4, 5), 0.5, 0.86, [46, 40, 35], 0.62, 0.8);
    s.cracks(4, 130, [32, 28, 26], 0.4).grain(0.08);
    s.stain(s.field(3, 3, 3), 0.7, 0.82, [30, 28, 28], 0.45, 0.06); // tracked-in melt
  },
  tile_wall(s) {
    s.fill([86, 84, 76], 0.9, 0.15);
    for (let ty = 0; ty < 16; ty++) {
      const off = ty % 2 ? 16 : 0;
      for (let tx = 0; tx < 8; tx++) {
        const k = 0.88 + s.random() * 0.2;
        const band = ty === 8 ? [58, 88, 92] : [176, 172, 152];
        s.rect(tx * 32 + off + 1, ty * 16 + 1, 30, 14, { color: band.map((v) => v * k), rough: 0.18, height: 0.6 });
      }
    }
    s.stain(s.field(5, 4, 5), 0.52, 0.92, [84, 70, 50], 0.55, 0.7).drips(12, [74, 56, 38], 0.4, 170).grain(0.07);
  },
  plaster(s) {
    s.fill([142, 140, 120], 0.92);
    s.tone(s.field(4, 4, 5), 0.3).relief(s.field(16, 16, 4), 0.2).grain(0.08, 0.05);
    s.stain(s.field(5, 4, 5), 0.7, 0.76, [112, 104, 96], 0.9, 0.95, -0.25);
    s.stain(s.field(3, 2, 4), 0.62, 0.9, [96, 76, 48], 0.5); // water stains
    s.cracks(3, 170, [62, 56, 48], 0.3);
  },
  ceiling_tile(s) {
    s.fill([150, 146, 132], 0.95);
    s.pebbles(900, 0.7, 1.6, () => [84, 80, 72], -0.2);
    for (const k of [0, 128]) {
      s.rect(k, 0, 5, S, { color: [104, 102, 96], rough: 0.5, height: 0.8 });
      s.rect(0, k, S, 5, { color: [104, 102, 96], rough: 0.5, height: 0.8 });
    }
    s.stain(s.field(4, 4, 4), 0.62, 0.8, [104, 76, 44], 0.6);
  },
  vinyl(s) {
    s.fill([134, 58, 42], 0.35);
    s.relief(s.field(40, 40, 3), 0.2).tone(s.field(5, 5, 4), 0.3);
    s.cracks(6, 90, [180, 168, 140], 0.2);
  },
  hazard(s) {
    for (let y = 0; y < S; y++) for (let x = 0; x < S; x++) s.mix(y * S + x, ((x + y) >> 5) % 2 ? [196, 152, 34] : [30, 29, 28], 1);
    s.rough.fill(0.55);
    s.stain(s.field(6, 6, 5), 0.6, 0.75, [92, 58, 38], 0.85, 0.95).grain(0.14);
  },
  coal(s) {
    s.fill([18, 18, 21], 0.7, 0.1);
    s.pebbles(900, 4, 14, (r) => { const k = 22 + r() * 26; return [k, k, k * 1.1]; }, 0.7);
  },
  needles(s) {
    s.fill([30, 42, 36], 1).tone(s.field(12, 24, 4), 1).relief(s.field(24, 32, 3), 1);
    s.stain(s.field(6, 6, 4), 0.62, 0.8, [186, 196, 208], 0.75);
  },
  ice(s) {
    s.fill([156, 192, 214], 0.08);
    s.tone(s.field(5, 5, 4), 0.35).cracks(12, 90, [232, 244, 252], 0.2).relief(s.field(10, 10, 3), 0.5);
  },
  sack(s) {
    cloth(s, [170, 158, 132], 2, 0.35);
    s.rect(76, 96, 104, 62, { color: [186, 176, 152], t: 0.6 }); // where a label used to be
    s.stain(s.field(5, 5, 4), 0.6, 0.9, [92, 80, 64], 0.6);
  },
  paper(s) {
    s.brush = 0;
    s.fill([214, 204, 178], 0.95).tone(s.field(4, 4, 4), 0.16).grain(0.05);
    for (let y = 34; y < 230; y += 13) s.rect(26, y, 110 + s.random() * 94, 3, { color: [70, 66, 64], t: 0.75 });
  },
  gunmetal(s) {
    s.fill([62, 66, 74], 0.3);
    s.tone(s.field(3, 40, 3), 0.18).grain(0.06, 0.04);
    s.stain(s.field(6, 6, 5), 0.7, 0.95, [128, 132, 138], 0.6, 0.2); // holster wear
  },
  walnut(s) {
    planks(s, 1, [106, 62, 38], { gap: 0, stain: 0.2 });
    s.rough.fill(0.45);
  },
  tape(s) {
    cloth(s, [186, 176, 150], 2, 0.4);
    for (let y = 0; y < S; y += 36) s.rect(0, y, S, 5, { color: [96, 88, 74], t: 0.6, lift: -0.25 });
  },
  cloth: (s) => cloth(s, [170, 170, 170]),
  denim: (s) => cloth(s, [120, 130, 150], 1, 0.3),
  parka(s) {
    s.fill([168, 168, 168], 0.6);
    for (let y = 0; y < S; y++) {
      const f = (y % 64) / 64;
      const puff = Math.sin(f * Math.PI);
      for (let x = 0; x < S; x++) {
        const i = y * S + x;
        s.height[i] = 0.15 + puff * 0.75;
        s.scale(i, 0.45 + puff * 0.6);
      }
    }
    s.relief(s.field(14, 10, 3), 0.35).tone(s.field(14, 10, 3), 0.25);
  },
  flannel(s) {
    s.fill([170, 170, 170], 0.95);
    for (let y = 0; y < S; y++) {
      for (let x = 0; x < S; x++) {
        const a = (x >> 5) % 2;
        const b = (y >> 5) % 2;
        s.scale(y * S + x, (a && b ? 0.3 : a || b ? 0.62 : 1) * ((x % 32 < 3 || y % 32 < 3) ? 1.3 : 1));
      }
    }
    s.grain(0.16, 0.2);
  },
  leather(s) {
    s.fill([120, 120, 120], 0.5).relief(s.field(48, 48, 3), 0.5).tone(s.field(6, 6, 4), 0.4);
    s.cracks(10, 60, [70, 70, 70], 0.2);
  },
  knit(s) {
    s.fill([170, 170, 170], 1);
    for (let y = 0; y < S; y++) {
      for (let x = 0; x < S; x++) {
        const rib = Math.sin((x / 16) * Math.PI * 2);
        const loop = Math.sin(((y + Math.abs(rib) * 6) / 10) * Math.PI * 2);
        const i = y * S + x;
        s.height[i] = 0.5 + rib * 0.3 + loop * 0.15;
        s.scale(i, 0.78 + rib * 0.2 + loop * 0.08);
      }
    }
  },
  skin(s) {
    s.fill([196, 148, 122], 0.62).tone(s.field(8, 8, 4), 0.14).relief(s.field(60, 60, 2), 0.2);
  },
  /** What a plow leaves in March: gray, granular, wet, with the road in it. */
  slush(s) {
    s.fill([128, 124, 117], 0.5).tone(s.field(6, 6, 5), 0.5).relief(s.field(14, 14, 4), 0.5);
    s.pebbles(900, 0.6, 1.8, (r) => { const k = 34 + r() * 60; return [k, k * 0.95, k * 0.88]; }, 0.2);
    s.stain(s.field(4, 4, 5), 0.5, 0.85, [66, 60, 52], 0.75, 0.3); // sand and exhaust
    s.stain(s.field(7, 7, 4), 0.72, 0.95, [188, 190, 192], 0.6, 0.22); // where it is still snow
    s.grain(0.22, 0.12);
  },
  /** One tire, pressed into mud: chevrons down the middle, a lip either side, standing water in the low places. */
  tire_rut(s) {
    s.fill([58, 45, 34], 0.6, 0.5).tone(s.field(8, 8, 4), 0.35);
    const wander = s.field(3, 12, 3);
    for (let y = 0; y < S; y++) {
      for (let x = 0; x < S; x++) {
        const i = y * S + x;
        const u = Math.abs(x / S - 0.5) * 2 + (wander[i] - 0.5) * 0.16;
        const tread = ((y + Math.abs(x - 128) * 0.55) % 32) < 17;
        const inside = smooth(0.8, 0.68, u);
        s.height[i] = 0.5 + 0.34 * smooth(0.66, 0.8, u) * smooth(1, 0.84, u) - inside * (tread ? 0.42 : 0.2);
        s.scale(i, 1 - inside * (tread ? 0.42 : 0.12));
        s.alpha[i] = 235 * smooth(1, 0.84, u);
      }
    }
    s.stain(s.field(2, 5, 3), 0.62, 0.8, [40, 38, 38], 0.6, 0.12, -0.1).grain(0.16, 0.08);
  },
  hair(s) {
    // Locks, not strands.
    s.fill([150, 150, 150], 0.5).tone(s.field(20, 2, 3), 1).relief(s.field(20, 2, 3), 0.9);
  },
};

export const SURFACE_NAMES = Object.keys(RECIPES);

export function paintSurface(name) {
  if (!RECIPES[name]) throw new Error(`Unknown surface: ${name}`);
  const s = new Surface(name);
  RECIPES[name](s);
  return s;
}
