// 64x64 pixel canvas and a 5x7 bitmap font. Pure: runs in Node.

export const TEX_SIZE = 64;

export function rng(seed) {
  let s = seed >>> 0 || 1;
  return () => {
    s = (s + 0x6d2b79f5) >>> 0;
    let t = Math.imul(s ^ (s >>> 15), 1 | s);
    t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t;
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
}

export function hashString(text) {
  let h = 2166136261;
  for (let i = 0; i < text.length; i++) h = Math.imul(h ^ text.charCodeAt(i), 16777619);
  return h >>> 0;
}

// Each glyph is seven 5-bit rows, as hex pairs.
const GLYPHS = {
  A: '0E11111F111111', B: '1E11111E11111E', C: '0E11101010110E', D: '1E11111111111E',
  E: '1F10101E10101F', F: '1F10101E101010', G: '0E11101711110F', H: '1111111F111111',
  I: '0E04040404040E', J: '0702020202120C', K: '11121418141211', L: '1010101010101F',
  M: '111B1515111111', N: '11191513111111', O: '0E11111111110E', P: '1E11111E101010',
  Q: '0E11111115120D', R: '1E11111E141211', S: '0F10100E01011E', T: '1F040404040404',
  U: '1111111111110E', V: '11111111110A04', W: '11111115151B11', X: '11110A040A1111',
  Y: '11110A04040404', Z: '1F01020408101F',
  0: '0E11131519110E', 1: '040C040404040E', 2: '0E11010608101F', 3: '1F02040201110E',
  4: '02060A121F0202', 5: '1F101E0101110E', 6: '0608101E11110E', 7: '1F010204080808',
  8: '0E11110E11110E', 9: '0E11110F01020C',
  '&': '0C12140815120D', "'": '04040800000000', '.': '00000000000C0C', '-': '0000001F000000',
  '!': '04040404040004', '?': '0E110102040004', $: '040F140E051E04', ' ': '00000000000000',
};

export function textWidth(text, scale = 1) {
  return text.length ? (text.length * 6 - 1) * scale : 0;
}

const clamp = (v) => (v < 0 ? 0 : v > 255 ? 255 : v);

export class Pixels {
  constructor(seed = 1) {
    this.w = TEX_SIZE;
    this.h = TEX_SIZE;
    this.data = new Uint8Array(TEX_SIZE * TEX_SIZE * 4);
    this.random = rng(seed);
  }

  set(x, y, [r, g, b], a = 255) {
    x |= 0;
    y |= 0;
    if (x < 0 || y < 0 || x >= this.w || y >= this.h) return;
    const i = (y * this.w + x) * 4;
    this.data[i] = clamp(r);
    this.data[i + 1] = clamp(g);
    this.data[i + 2] = clamp(b);
    this.data[i + 3] = a;
  }

  get(x, y) {
    const i = (((y + this.h) % this.h) * this.w + ((x + this.w) % this.w)) * 4;
    return [this.data[i], this.data[i + 1], this.data[i + 2]];
  }

  tint(x, y, amount) {
    const [r, g, b] = this.get(x, y);
    this.set((x + this.w) % this.w, (y + this.h) % this.h, [r + amount, g + amount, b + amount]);
  }

  fill(color, a = 255) {
    return this.rect(0, 0, this.w, this.h, color, a);
  }

  rect(x, y, w, h, color, a = 255) {
    for (let j = y; j < y + h; j++) for (let i = x; i < x + w; i++) this.set(i, j, color, a);
    return this;
  }

  /** Per-pixel grain. */
  noise(amount) {
    for (let y = 0; y < this.h; y++) for (let x = 0; x < this.w; x++) this.tint(x, y, (this.random() - 0.5) * amount);
    return this;
  }

  /** Tiling soft blotches. */
  blotches(count, radius, amount) {
    for (let n = 0; n < count; n++) {
      const cx = this.random() * this.w;
      const cy = this.random() * this.h;
      const r = radius * (0.5 + this.random());
      const k = amount * (this.random() < 0.5 ? -1 : 1);
      for (let y = Math.floor(cy - r); y <= cy + r; y++) {
        for (let x = Math.floor(cx - r); x <= cx + r; x++) {
          const d = Math.hypot(x - cx, y - cy) / r;
          if (d < 1) this.tint(x, y, k * (1 - d));
        }
      }
    }
    return this;
  }

  text(text, x, y, color, scale = 1) {
    let cx = x;
    for (const ch of text.toUpperCase()) {
      const glyph = GLYPHS[ch] || GLYPHS['?'];
      for (let row = 0; row < 7; row++) {
        const bits = parseInt(glyph.slice(row * 2, row * 2 + 2), 16);
        for (let col = 0; col < 5; col++) {
          if (bits & (16 >> col)) this.rect(cx + col * scale, y + row * scale, scale, scale, color);
        }
      }
      cx += 6 * scale;
    }
    return this;
  }

  centered(text, y, color, scale = 1) {
    return this.text(text, Math.round((this.w - textWidth(text, scale)) / 2), y, color, scale);
  }
}
