// Every texture in the game: procedural, 64x64, nearest-filtered.
import * as THREE from 'three';
import { Pixels, TEX_SIZE, hashString } from './pixels.js';

function bricks(p, base, mortar) {
  p.fill(mortar);
  for (let row = 0; row < 8; row++) {
    const offset = row % 2 ? 8 : 0;
    for (let col = 0; col < 4; col++) {
      const shade = (p.random() - 0.5) * 34;
      const c = base.map((v) => v + shade);
      for (let y = 0; y < 7; y++) {
        for (let x = 0; x < 15; x++) p.set((col * 16 + offset + x) % 64, row * 8 + y, y === 0 ? c.map((v) => v + 10) : c);
      }
    }
  }
  p.noise(16).blotches(5, 12, 14);
}

function shelves(p) {
  p.fill([255, 214, 128]);
  const colors = [[70, 120, 52], [150, 74, 28], [186, 148, 62], [120, 40, 40], [214, 220, 222], [60, 90, 130]];
  for (let shelf = 0; shelf < 4; shelf++) {
    const floor = shelf * 16 + 14;
    p.rect(0, floor, 64, 2, [104, 66, 32]);
    for (let x = 1; x < 62; x += 5) {
      const c = colors[Math.floor(p.random() * colors.length)];
      const h = 7 + Math.floor(p.random() * 3);
      p.rect(x, floor - h, 4, h, c);
      p.rect(x + 1, floor - h - 3, 2, 3, c);
      p.rect(x, floor - 5, 4, 2, [240, 232, 208]);
      p.set(x, floor - h + 1, [255, 255, 240]);
    }
  }
}

function windowPane(p, glass, frame) {
  p.fill(frame);
  p.rect(4, 4, 26, 26, glass).rect(34, 4, 26, 26, glass).rect(4, 34, 26, 26, glass).rect(34, 34, 26, 26, glass);
}

const PAINTERS = {
  asphalt(p) {
    p.fill([50, 53, 60]).noise(16).blotches(8, 12, 9);
    // Hairline cracks.
    let x = 10;
    for (let y = 0; y < 64; y++) {
      p.set(x, y, [30, 32, 37]);
      if (p.random() < 0.55) x = (x + (p.random() < 0.5 ? 1 : 63)) % 64;
    }
  },
  dirt(p) {
    p.fill([84, 66, 48]).noise(22).blotches(14, 9, 16);
    for (let i = 0; i < 26; i++) {
      const x = Math.floor(p.random() * 63);
      const y = Math.floor(p.random() * 63);
      p.rect(x, y, 2, 1, [122, 108, 90]);
      p.rect(x, y + 1, 2, 1, [52, 40, 30]);
    }
  },
  snow(p) {
    p.fill([206, 215, 228]).noise(12).blotches(12, 10, 9);
  },
  sidewalk(p) {
    p.fill([112, 112, 112]).noise(16).blotches(8, 10, 10);
    for (let i = 0; i < 64; i++) {
      p.set(i, 0, [66, 66, 68]);
      p.set(0, i, [66, 66, 68]);
      p.set(i, 1, [132, 132, 132]);
    }
  },
  concrete(p) {
    p.fill([98, 98, 96]).noise(14).blotches(12, 14, 13);
  },
  brick_red: (p) => bricks(p, [124, 62, 50], [74, 62, 58]),
  brick_dark: (p) => bricks(p, [82, 62, 58], [48, 44, 46]),
  stucco(p) {
    p.fill([138, 128, 110]).noise(20).blotches(14, 11, 12);
  },
  clapboard(p) {
    p.fill([122, 128, 118]);
    for (let y = 0; y < 64; y += 8) {
      p.rect(0, y, 64, 1, [58, 62, 58]);
      p.rect(0, y + 1, 64, 1, [148, 152, 142]);
    }
    p.noise(14).blotches(8, 9, 14);
    for (let i = 0; i < 12; i++) p.rect(Math.floor(p.random() * 60), Math.floor(p.random() * 60), 4, 2, [88, 80, 68]); // peeling paint
  },
  tar(p) {
    p.fill([34, 34, 38]).noise(10);
  },
  wood(p) {
    p.fill([126, 96, 62]);
    for (let y = 0; y < 64; y++) {
      const k = Math.sin(y * 0.9) * 8 + (p.random() - 0.5) * 16;
      for (let x = 0; x < 64; x++) p.tint(x, y, k);
    }
    for (let y = 0; y < 64; y += 16) p.rect(0, y, 64, 1, [58, 42, 26]);
    p.noise(10);
  },
  crate(p) {
    PAINTERS.wood(p);
    const dark = [74, 54, 34];
    p.rect(0, 0, 64, 6, dark).rect(0, 58, 64, 6, dark).rect(0, 0, 6, 64, dark).rect(58, 0, 6, 64, dark);
    for (let i = 6; i < 58; i++) p.rect(i, i, 5, 2, dark);
    p.noise(10);
  },
  glass_dark(p) {
    windowPane(p, [18, 22, 30], [52, 46, 42]);
    for (let i = 0; i < 9; i++) p.set(8 + i, 20 - i, [60, 72, 88]);
  },
  window_lit(p) {
    windowPane(p, [226, 168, 84], [40, 32, 28]);
    p.rect(4, 4, 56, 9, [168, 112, 52]);
    p.noise(10);
  },
  glass_soaped(p) {
    p.fill([92, 96, 98]);
    // Whitewash swirls left by whoever closed up.
    for (let i = 0; i < 60; i++) {
      const cx = p.random() * 64;
      const cy = p.random() * 64;
      for (let a = 0; a < 6; a += 0.25) p.set(cx + Math.cos(a) * 5, cy + Math.sin(a) * 4, [168, 172, 170]);
    }
    p.rect(14, 22, 36, 20, [206, 198, 170]);
    p.centered('FOR', 24, [120, 36, 30]).centered('LEASE', 33, [120, 36, 30]);
  },
  door(p) {
    p.fill([66, 50, 40]).noise(12);
    p.rect(10, 6, 44, 26, [24, 28, 34]).rect(10, 38, 44, 20, [52, 38, 30]);
    p.rect(50, 34, 4, 3, [170, 150, 90]);
  },
  liquor_door(p) {
    p.fill([96, 28, 26]);
    p.rect(8, 5, 48, 38, [255, 220, 140]);
    p.rect(14, 14, 36, 13, [250, 250, 236]).centered('OPEN', 17, [190, 26, 30]);
    p.rect(8, 48, 48, 10, [70, 20, 20]);
    p.rect(50, 44, 5, 3, [214, 200, 150]);
  },
  shelves,
  rust(p) {
    p.fill([98, 60, 40]).noise(26).blotches(16, 9, 24);
    for (let i = 0; i < 5; i++) {
      const x = Math.floor(p.random() * 64);
      for (let y = 0; y < 40; y++) p.tint(x, y, -18);
    }
  },
  metal(p) {
    p.fill([88, 92, 98]).noise(12).blotches(8, 10, 10);
    for (let i = 0; i < 64; i++) p.set(i, 0, [52, 54, 58]);
  },
  grate(p) {
    p.fill([0, 0, 0], 0);
    for (let i = 0; i < 64; i += 8) p.rect(i, 0, 3, 64, [92, 62, 46]).rect(0, i, 64, 2, [74, 50, 38]);
  },
  dumpster(p) {
    p.fill([44, 74, 56]).noise(14).blotches(10, 9, 14);
    for (let x = 6; x < 64; x += 14) p.rect(x, 0, 3, 64, [34, 58, 44]);
    p.rect(12, 24, 40, 15, [196, 190, 168]).centered('COUNTY', 28, [40, 60, 48]);
    for (let i = 0; i < 26; i++) p.rect(Math.floor(p.random() * 64), 54 + Math.floor(p.random() * 10), 3, 2, [104, 62, 40]);
  },
  chainlink(p) {
    p.fill([0, 0, 0], 0);
    for (let i = 0; i < 64; i++) {
      for (let k = 0; k < 64; k += 16) {
        p.set((i + k) % 64, i, [142, 146, 150]);
        p.set((k + 64 - i) % 64, i, [118, 122, 126]);
      }
    }
  },
  bars(p) {
    p.fill([0, 0, 0], 0);
    for (let x = 2; x < 64; x += 10) p.rect(x, 0, 3, 64, [92, 94, 98]).rect(x, 0, 1, 64, [130, 132, 136]);
    p.rect(0, 0, 64, 4, [80, 82, 86]).rect(0, 30, 64, 3, [80, 82, 86]).rect(0, 60, 64, 4, [80, 82, 86]);
  },
  ice(p) {
    p.fill([160, 200, 224]).noise(18).blotches(12, 9, 26);
    for (let i = 0; i < 14; i++) {
      let x = p.random() * 64;
      let y = p.random() * 64;
      for (let s = 0; s < 10; s++) {
        p.set(x, y, [236, 248, 255]);
        x += p.random() * 2 - 1;
        y += 1;
      }
    }
  },
  sack(p) {
    p.fill([172, 162, 140]).noise(16).blotches(10, 9, 16);
    p.rect(0, 0, 64, 5, [132, 118, 92]);
    for (let x = 2; x < 64; x += 6) p.rect(x, 2, 3, 1, [226, 220, 200]);
    p.rect(22, 26, 20, 12, [186, 178, 158]); // where a label used to be
  },
  paper(p) {
    p.fill([222, 214, 190]).noise(10);
    for (let y = 10; y < 58; y += 6) p.rect(8, y, 30 + Math.floor(p.random() * 18), 2, [96, 92, 88]);
  },
  poster(p) {
    p.fill([224, 218, 200]);
    p.rect(0, 0, 64, 13, [158, 30, 30]).centered('MISSING', 3, [244, 238, 224]);
    p.rect(17, 16, 30, 28, [150, 158, 164]);
    p.rect(22, 18, 20, 24, [64, 44, 34]); // hair
    p.rect(26, 22, 12, 15, [206, 166, 138]);
    p.rect(28, 28, 2, 2, [40, 32, 30]).rect(34, 28, 2, 2, [40, 32, 30]).rect(30, 33, 4, 1, [140, 80, 74]);
    p.rect(20, 40, 24, 4, [92, 104, 128]);
    p.centered('AGE 15', 47, [50, 46, 44]);
    p.centered('CALL HOME', 56, [50, 46, 44]);
    p.noise(10);
  },
  welcome(p) {
    p.fill([60, 92, 74]).noise(16).blotches(14, 10, 18);
    const c = [206, 200, 172];
    p.rect(2, 2, 60, 1, c).rect(2, 61, 60, 1, c);
    p.centered('WELCOME TO', 6, c).centered('MARROW', 17, c).centered('CREEK', 26, c);
    p.centered('A GOOD', 38, [176, 172, 148]).centered('TOWN', 47, [176, 172, 148]);
    p.text('ONCE', 36, 53, [178, 34, 36]);
  },
  mural(p) {
    PAINTERS.brick_red(p);
    const c = [186, 170, 140];
    p.centered('RAISE YOUR', 8, c).centered('FAMILY', 19, c).centered('IN MARROW', 32, c).centered('CREEK', 43, c);
    for (let i = 0; i < 700; i++) p.tint(Math.floor(p.random() * 64), Math.floor(p.random() * 64), -46);
  },
  coat(p) {
    p.fill([150, 150, 150]).noise(26);
    p.rect(31, 0, 2, 64, [90, 90, 90]);
    for (let y = 10; y < 60; y += 13) p.rect(35, y, 3, 3, [60, 60, 60]);
  },
  knit(p) {
    for (let y = 0; y < 64; y++) for (let x = 0; x < 64; x++) p.set(x, y, (x >> 2) % 2 ? [150, 150, 150] : [112, 112, 112]);
    p.noise(18);
  },
  face(p) {
    p.fill([198, 152, 124]).noise(10);
    p.rect(12, 24, 14, 3, [84, 62, 48]).rect(38, 24, 14, 3, [84, 62, 48]);
    p.rect(14, 29, 10, 6, [232, 226, 218]).rect(40, 29, 10, 6, [232, 226, 218]);
    p.rect(18, 30, 4, 5, [48, 44, 42]).rect(42, 30, 4, 5, [48, 44, 42]);
    p.rect(29, 32, 6, 12, [176, 126, 102]);
    p.rect(22, 49, 20, 3, [128, 72, 66]);
    p.rect(8, 52, 48, 12, [168, 130, 110]); // stubble
  },
  gunmetal(p) {
    p.fill([58, 62, 72]).noise(10);
    for (let y = 0; y < 64; y += 16) p.rect(0, y, 64, 2, [96, 102, 116]);
  },
  walnut(p) {
    p.fill([92, 54, 32]);
    for (let y = 0; y < 64; y++) for (let x = 0; x < 64; x++) p.tint(x, y, Math.sin((x + y * 0.4) * 0.7) * 11);
    p.noise(10);
  },
  tape(p) {
    p.fill([196, 188, 164]);
    for (let y = 0; y < 64; y += 9) p.rect(0, y, 64, 2, [122, 114, 96]);
    p.noise(16);
  },
  cassette(p) {
    p.fill([38, 38, 42]);
    p.rect(6, 6, 52, 26, [222, 210, 170]).rect(6, 26, 52, 4, [170, 40, 36]);
    p.rect(14, 38, 12, 12, [214, 214, 208]).rect(38, 38, 12, 12, [214, 214, 208]);
    p.rect(18, 42, 4, 4, [38, 38, 42]).rect(42, 42, 4, 4, [38, 38, 42]);
    p.centered('MAYOR', 11, [50, 46, 44]);
  },
  road_closed(p) {
    p.fill([206, 200, 186]);
    for (let y = 0; y < 64; y++) for (let x = 0; x < 64; x++) if (((x + y) >> 3) % 2) p.set(x, y, [186, 74, 30]);
    p.rect(4, 20, 56, 24, [222, 216, 200]).centered('ROAD', 23, [30, 30, 32]).centered('CLOSED', 33, [30, 30, 32]);
    p.noise(18);
  },
  breaker(p) {
    p.fill([108, 112, 108]).noise(14).blotches(8, 8, 18);
    p.rect(8, 6, 48, 14, [204, 176, 60]).centered('DANGER', 9, [30, 28, 26]);
    p.rect(12, 26, 40, 32, [46, 48, 50]);
    for (let y = 29; y < 56; y += 7) p.rect(16, y, 12, 4, [20, 20, 22]).rect(36, y, 12, 4, [20, 20, 22]);
  },
  /** Soft pixel blob for shadows and painted light pools. White, alpha falls off in steps. */
  blob(p) {
    for (let y = 0; y < 64; y++) {
      for (let x = 0; x < 64; x++) {
        const d = Math.hypot(x - 31.5, y - 31.5) / 32;
        const a = Math.max(0, Math.round((1 - d) * 7) / 7);
        p.set(x, y, [255, 255, 255], Math.round(a * a * 255));
      }
    }
  },
};

for (let frame = 0; frame < 4; frame++) {
  PAINTERS[`fire_${frame}`] = (p) => {
    p.fill([0, 0, 0], 0);
    for (let x = 6; x < 58; x++) {
      const mid = 1 - Math.abs(x - 32) / 27;
      const h = mid * (34 + 16 * Math.sin(x * 0.42 + frame * 1.7) + 9 * Math.sin(x * 1.3 - frame * 2.3));
      for (let y = 0; y < h; y++) {
        const k = y / h;
        const c = k < 0.3 ? [255, 236, 150] : k < 0.62 ? [255, 160, 44] : [214, 74, 18];
        if (k < 0.8 || p.random() < 0.6) p.set(x, 63 - y, c);
      }
    }
  };
}

export const TEXTURE_NAMES = Object.keys(PAINTERS);

/** Raw 64x64 RGBA pixels, row 0 at the top. */
export function paint(name) {
  const p = new Pixels(hashString(name));
  if (!PAINTERS[name]) throw new Error(`Unknown texture: ${name}`);
  PAINTERS[name](p);
  return p;
}

const SIGN_COLORS = {
  cream: { bg: [190, 176, 142], fg: [92, 44, 34] },
  green: { bg: [48, 78, 58], fg: [200, 190, 150] },
  red: { bg: [122, 38, 34], fg: [214, 198, 160] },
  blue: { bg: [46, 62, 92], fg: [196, 192, 172] },
  marquee: { bg: [208, 202, 184], fg: [36, 32, 34] },
};

/**
 * Sign lettering in the top `rows` pixels of a 64x64 texture, up to 10 characters a line.
 * One line fills a 4:1 band, two lines a 2:1 band.
 */
export function paintSign(lines, colorName) {
  const { bg, fg } = SIGN_COLORS[colorName];
  const p = new Pixels(hashString(lines.join('|')));
  p.fill(bg);
  const rows = lines.length * 16;
  lines.forEach((line, i) => p.centered(line, i * 16 + (lines.length === 1 ? 5 : i === 0 ? 6 : 3), fg));
  p.rect(0, 0, 64, 1, fg).rect(0, rows - 1, 64, 1, fg);
  // Decades of weather.
  for (let i = 0; i < 260 * lines.length; i++) {
    const x = Math.floor(p.random() * 64);
    const y = Math.floor(p.random() * rows);
    p.set(x, y, bg.map((v) => v * (0.72 + p.random() * 0.35)));
  }
  p.noise(16);
  return { pixels: p, rows };
}

/** Neon tubing on transparent black: bright core with a darker halo. */
export function paintNeon(text, color) {
  const p = new Pixels(3);
  p.fill([0, 0, 0], 0);
  const halo = color.map((v) => v * 0.42);
  const core = color.map((v) => v * 0.78 + 56);
  const x = Math.round((64 - (text.length * 6 - 1)) / 2);
  for (const [dx, dy] of [[-1, 0], [1, 0], [0, -1], [0, 1]]) p.text(text, x + dx, 4 + dy, halo);
  p.text(text, x, 4, core);
  return { pixels: p, rows: 16 };
}

export function toTexture(pixels) {
  // DataTexture rows start at the bottom; painters start at the top.
  const flipped = new Uint8Array(pixels.data.length);
  const stride = TEX_SIZE * 4;
  for (let y = 0; y < TEX_SIZE; y++) {
    flipped.set(pixels.data.subarray(y * stride, (y + 1) * stride), (TEX_SIZE - 1 - y) * stride);
  }
  const t = new THREE.DataTexture(flipped, TEX_SIZE, TEX_SIZE, THREE.RGBAFormat);
  t.magFilter = THREE.NearestFilter;
  t.minFilter = THREE.NearestFilter;
  t.generateMipmaps = false;
  t.wrapS = THREE.RepeatWrapping;
  t.wrapT = THREE.RepeatWrapping;
  t.colorSpace = THREE.SRGBColorSpace;
  t.needsUpdate = true;
  return t;
}

const cache = new Map();
export function texture(name) {
  if (!cache.has(name)) cache.set(name, toTexture(paint(name)));
  return cache.get(name);
}

const materials = new Map();
/** Shared flat-shaded material for a named texture. */
export function material(name, opts = {}) {
  const key = name + JSON.stringify(opts);
  if (!materials.has(key)) {
    const { wet, cutout, glow, ...rest } = opts;
    const params = { map: texture(name), ...rest };
    if (cutout) Object.assign(params, { alphaTest: 0.5, side: THREE.DoubleSide });
    let m;
    if (glow) m = new THREE.MeshBasicMaterial(params);
    else if (wet) m = new THREE.MeshPhongMaterial({ ...params, specular: 0x6a6f7a, shininess: 46, flatShading: true });
    else m = new THREE.MeshLambertMaterial({ ...params, flatShading: true });
    materials.set(key, m);
  }
  return materials.get(key);
}
