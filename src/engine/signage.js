// Anything with lettering or a likeness: signs, posters, labels, live displays, faces.
// Drawn on a 2D canvas in the browser. In Node (tests) it falls back to a flat swatch.
import * as THREE from 'three';
import { fbm } from './surface.js';
import { hashString, rng } from './random.js';

const HEAVY = 'Impact, Haettenschweiler, "Arial Narrow Bold", "Franklin Gothic Bold", sans-serif';
const SERIF = 'Georgia, "Times New Roman", serif';
const TYPED = '"Courier New", Courier, monospace';

function canvas(w, h) {
  if (typeof document === 'undefined') return null;
  const c = document.createElement('canvas');
  c.width = w;
  c.height = h;
  return c;
}

function finish(t) {
  t.colorSpace = THREE.SRGBColorSpace;
  t.anisotropy = 4;
  return t;
}

const css = (c, a = 1) => (typeof c === 'string' ? c : `rgb(${c[0]} ${c[1]} ${c[2]} / ${a})`);

/** One line of lettering, squeezed to fit `width`. */
function letter(g, text, x, y, size, width, font, color, weight = '') {
  g.font = `${weight} ${size}px ${font}`;
  g.fillStyle = css(color);
  g.textAlign = 'center';
  g.textBaseline = 'middle';
  g.fillText(text, x, y, width);
}

/** Decades of weather over a finished drawing. */
function weather(g, w, h, seed, amount) {
  const image = g.getImageData(0, 0, w, h);
  const d = image.data;
  const broad = fbm(seed, 4, 4, 5);
  const fine = fbm(seed + 5, 24, 8, 3);
  const random = rng(seed);
  for (let y = 0; y < h; y++) {
    for (let x = 0; x < w; x++) {
      const k = ((((y * 256) / h) | 0) << 8) | (((x * 256) / w) | 0);
      const dirt = 1 - amount * (0.55 * Math.max(0, broad[k] - 0.4) + 0.35 * Math.max(0, fine[k] - 0.55)) - random() * 0.07 * amount;
      const chip = fine[k] * 0.6 + broad[k] * 0.4 > 1.02 - amount * 0.34 ? 0.45 : 1;
      const i = (y * w + x) * 4;
      for (let c = 0; c < 3; c++) d[i + c] *= dirt * chip;
    }
  }
  g.putImageData(image, 0, 0);
}

const cache = new Map();
/** Cached texture from `draw(ctx, w, h, random)`. */
export function artTexture(key, w, h, draw, { grime = 0.7, swatch = [128, 120, 104] } = {}) {
  if (!cache.has(key)) {
    const c = canvas(w, h);
    let t;
    if (c) {
      const g = c.getContext('2d', { willReadFrequently: true });
      draw(g, w, h, rng(hashString(key)));
      if (grime) weather(g, w, h, hashString(key), grime);
      t = new THREE.CanvasTexture(c);
    } else {
      t = new THREE.DataTexture(new Uint8Array([...swatch, 255]), 1, 1);
      t.needsUpdate = true;
    }
    cache.set(key, finish(t));
  }
  return cache.get(key);
}

const materials = new Map();
/** glow: unlit, always full strength. lit: 0..1, how much of the print shows in the dark. */
function artMaterial(key, texture, { glow = false, lit = 0, ...opts } = {}) {
  const id = key + glow + lit + JSON.stringify(opts);
  if (!materials.has(id)) {
    if (lit) Object.assign(opts, { emissive: 0xffffff, emissiveMap: texture, emissiveIntensity: lit });
    const m = glow ? new THREE.MeshBasicMaterial({ map: texture, ...opts }) : new THREE.MeshStandardMaterial({ map: texture, roughness: 0.7, ...opts });
    m.userData.shared = true;
    materials.set(id, m);
  }
  return materials.get(id);
}

const SIGN_COLORS = {
  cream: [[186, 170, 134], [96, 40, 30]],
  green: [[42, 74, 54], [212, 200, 158]],
  red: [[122, 34, 30], [226, 208, 166]],
  blue: [[40, 58, 92], [208, 204, 184]],
  marquee: [[214, 206, 184], [30, 27, 30]],
  steel: [[70, 74, 78], [214, 210, 196]],
  yellow: [[196, 152, 36], [26, 25, 24]],
  white: [[190, 188, 176], [128, 26, 24]],
};

/** Painted sign. `aspect` is width over height. */
export function signMaterial(lines, colorName, aspect = 4, { font = HEAVY, glow = false } = {}) {
  const key = `sign:${lines.join('|')}:${colorName}:${aspect}`;
  const h = 128;
  const w = Math.round(h * aspect);
  const [bg, fg] = SIGN_COLORS[colorName];
  const t = artTexture(key, w, h, (g) => {
    g.fillStyle = css(bg);
    g.fillRect(0, 0, w, h);
    g.strokeStyle = css(fg, 0.75);
    g.lineWidth = 3;
    g.strokeRect(6, 6, w - 12, h - 12);
    const step = (h - 20) / lines.length;
    lines.forEach((line, i) => letter(g, line, w / 2, 11 + step * (i + 0.55), step * 0.82, w * 0.88, font, fg));
  }, { swatch: bg });
  return artMaterial(key, t, { glow });
}

/** Neon tubing: a hot core inside a colored bloom, on transparent black. */
export function neonMaterial(text, color) {
  const w = 512;
  const h = 128;
  const t = artTexture(`neon:${text}`, w, h, (g) => {
    g.clearRect(0, 0, w, h);
    g.font = `bold 92px "Arial Rounded MT Bold", "Trebuchet MS", sans-serif`;
    g.textAlign = 'center';
    g.textBaseline = 'middle';
    g.lineJoin = 'round';
    for (const [width, blur, stroke] of [[9, 26, css(color, 0.55)], [6, 10, css(color)], [2.4, 3, css(color.map((v) => v * 0.4 + 153))]]) {
      g.lineWidth = width;
      g.shadowBlur = blur;
      g.shadowColor = css(color);
      g.strokeStyle = stroke;
      g.strokeText(text, w / 2, h / 2 + 4, w - 50);
    }
  }, { grime: 0, swatch: color });
  return new THREE.MeshBasicMaterial({ map: t, transparent: true, depthWrite: false, side: THREE.DoubleSide, blending: THREE.AdditiveBlending });
}

function lines(g, list, x, y, step, size, width, font, color) {
  list.forEach((l, i) => letter(g, l, x, y + i * step, size, width, font, color));
}

function portrait(g, x, y, w, h) {
  // A school picture, photocopied until nobody is in it.
  g.fillStyle = '#8f979c';
  g.fillRect(x, y, w, h);
  g.save();
  g.beginPath();
  g.rect(x, y, w, h);
  g.clip();
  g.fillStyle = '#39302c';
  g.beginPath();
  g.ellipse(x + w / 2, y + h * 0.46, w * 0.27, h * 0.36, 0, 0, 7);
  g.fill();
  g.fillStyle = '#5d6a78';
  g.beginPath();
  g.ellipse(x + w / 2, y + h * 1.08, w * 0.46, h * 0.36, 0, 0, 7);
  g.fill();
  g.fillStyle = '#b9a698';
  g.beginPath();
  g.ellipse(x + w / 2, y + h * 0.47, w * 0.18, h * 0.25, 0, 0, 7);
  g.fill();
  g.fillRect(x + w * 0.43, y + h * 0.66, w * 0.14, h * 0.14);
  g.fillStyle = 'rgb(60 50 46 / 0.55)';
  for (const s of [-1, 1]) g.fillRect(x + w / 2 + s * w * 0.075 - w * 0.03, y + h * 0.44, w * 0.06, h * 0.03);
  g.fillRect(x + w * 0.45, y + h * 0.6, w * 0.1, h * 0.018);
  g.restore();
}

/** On the drying line: a school picture, a first name, and a date in red pencil. */
function schoolPicture(g, w, h, name, date) {
  g.fillStyle = '#e9e5d8';
  g.fillRect(0, 0, w, h);
  portrait(g, 10, 10, w - 20, 138);
  letter(g, name, w / 2, 164, 19, w - 20, TYPED, '#2a2624', 'bold');
  letter(g, date, w / 2, 190, 27, w - 20, '"Segoe Print", "Comic Sans MS", cursive', '#b3201c');
}

/** A flame safety lamp in a 256 square, standing up. Hook, bonnet, gauze, glass, base. */
function minersLamp(g, color) {
  g.fillStyle = color;
  g.strokeStyle = color;
  g.lineCap = 'butt';
  g.lineWidth = 9;
  g.beginPath();
  g.arc(128, 34, 16, 0, 7);
  g.stroke();
  g.fillRect(100, 52, 56, 12);
  g.fillRect(88, 66, 80, 10);
  for (let x = 96; x <= 160; x += 13) g.fillRect(x - 2.5, 78, 5, 56);
  for (const y of [90, 106, 122]) g.fillRect(94, y, 68, 5);
  g.fillRect(86, 134, 84, 11);
  for (const x of [90, 158]) g.fillRect(x, 146, 8, 48);
  g.beginPath(); // the flame
  g.moveTo(128, 148);
  g.quadraticCurveTo(146, 176, 128, 190);
  g.quadraticCurveTo(110, 176, 128, 148);
  g.fill();
  g.fillRect(84, 194, 88, 12);
  g.fillRect(92, 208, 72, 26);
}

/** The same lamp, hung the wrong way up. */
function invertedLamp(g, color) {
  g.save();
  g.translate(256, 256);
  g.rotate(Math.PI);
  minersLamp(g, color);
  g.restore();
}

const MONO = '"Courier New", monospace';
const ART = {
  poster: [256, 320, (g, w, h) => {
    g.fillStyle = '#d8d1bd';
    g.fillRect(0, 0, w, h);
    g.fillStyle = '#8f1f1c';
    g.fillRect(0, 0, w, 62);
    letter(g, 'MISSING', w / 2, 33, 54, w - 24, HEAVY, '#efe6d2');
    portrait(g, 66, 76, 124, 142);
    letter(g, 'HANNAH K., AGE 15', w / 2, 243, 28, w - 16, HEAVY, '#2a2624');
    letter(g, 'LAST SEEN ON COAL STREET', w / 2, 272, 15, w - 20, SERIF, '#3a3532');
    letter(g, 'PLEASE CALL HOME', w / 2, 297, 19, w - 20, SERIF, '#8f1f1c', 'bold');
  }],
  // Gable's window: show globes, green glass, everything in a row but one.
  apothecary: [512, 256, (g, w, h) => {
    const back = g.createLinearGradient(0, 0, 0, h);
    back.addColorStop(0, '#9fd8a8');
    back.addColorStop(1, '#2f6a4c');
    g.fillStyle = back;
    g.fillRect(0, 0, w, h);
    for (let s = 0; s < 3; s++) {
      const y = 78 + s * 74;
      g.fillStyle = 'rgb(20 34 26 / 0.85)';
      g.fillRect(0, y, w, 8);
      for (let i = 0; i < 17; i++) {
        if (s === 1 && i === 11) continue;
        const x = 10 + i * 29.5;
        const tall = 30 + ((i * 7 + s * 5) % 4) * 7;
        g.fillStyle = ['#5b3a1c', '#2b4d3a', '#7a5a2a', '#3a3f52'][(i + s) % 4];
        g.fillRect(x, y - tall, 19, tall);
        g.fillStyle = '#d8cfae';
        g.fillRect(x + 2, y - tall * 0.62, 15, tall * 0.34);
      }
    }
    for (const [x, c] of [[70, '#d23a2c'], [w - 70, '#35b56a']]) {
      const glow = g.createRadialGradient(x - 8, 118, 4, x, 126, 46);
      glow.addColorStop(0, '#fff6da');
      glow.addColorStop(0.35, c);
      glow.addColorStop(1, 'rgb(0 0 0 / 0)');
      g.fillStyle = glow;
      g.beginPath();
      g.arc(x, 126, 46, 0, Math.PI * 2);
      g.fill();
    }
  }],
  cross_card: [256, 144, (g, w, h) => {
    g.fillStyle = '#e9dfc4';
    g.fillRect(0, 0, w, h);
    g.strokeStyle = '#7a2434';
    g.lineWidth = 2;
    g.strokeRect(9, 9, w - 18, h - 18);
    letter(g, 'CROSS & ASSOCIATES', w / 2, 58, 24, w - 40, SERIF, '#5a1826', 'bold');
    letter(g, 'Private Inquiries', w / 2, 86, 16, w - 40, SERIF, '#3a322a', 'italic');
    letter(g, 'After you, Howard.', w / 2, 118, 15, w - 40, SERIF, '#26314a', 'italic');
  }],
  seat_ledger: [256, 320, (g, w, h) => {
    g.fillStyle = '#ddd5ba';
    g.fillRect(0, 0, w, h);
    letter(g, 'REFILLS', w / 2, 24, 20, w - 20, MONO, '#2a2624', 'bold');
    for (let i = 0; i < 13; i++) {
      const seat = String(100 + ((i * 37) % 90));
      letter(g, `SEAT ${seat}   KH-6   PD`, w / 2, 54 + i * 20, 14, w - 30, MONO, i % 5 === 2 ? '#8f1f1c' : '#2a2624');
    }
  }],
  canary_seal: [512, 512, (g, w, h) => {
    g.fillStyle = '#1f3a2c';
    g.fillRect(0, 0, w, h);
    g.fillStyle = '#d8a92e';
    g.beginPath();
    g.arc(w / 2, h / 2, 220, 0, Math.PI * 2);
    g.fill();
    g.fillStyle = '#1f3a2c';
    g.beginPath();
    g.arc(w / 2, h / 2, 196, 0, Math.PI * 2);
    g.fill();
    // The bird: round body, boxing stance, bad temper.
    g.fillStyle = '#e8bf3c';
    g.beginPath();
    g.ellipse(256, 268, 84, 96, 0, 0, Math.PI * 2);
    g.fill();
    g.beginPath();
    g.arc(272, 168, 56, 0, Math.PI * 2);
    g.fill();
    g.fillStyle = '#c4722a';
    g.beginPath();
    g.moveTo(322, 158);
    g.lineTo(368, 176);
    g.lineTo(320, 190);
    g.fill();
    g.fillStyle = '#8f1f1c';
    for (const [x, y] of [[352, 262], [330, 318]]) {
      g.beginPath();
      g.arc(x, y, 30, 0, Math.PI * 2);
      g.fill();
    }
    g.fillStyle = '#14100c';
    g.beginPath();
    g.arc(290, 156, 9, 0, Math.PI * 2);
    g.fill();
    g.lineWidth = 7;
    g.strokeStyle = '#14100c';
    g.beginPath();
    g.moveTo(270, 134);
    g.lineTo(306, 146);
    g.stroke();
    letter(g, 'FIGHTING CANARIES', w / 2, 410, 40, 320, HEAVY, '#e9dfc4');
    letter(g, '1928', w / 2, 86, 38, 200, HEAVY, '#e9dfc4');
  }],
  pony_mural: [512, 256, (g, w, h) => {
    const sky = g.createLinearGradient(0, 0, 0, h);
    sky.addColorStop(0, '#d9b25c');
    sky.addColorStop(1, '#5c7a4a');
    g.fillStyle = sky;
    g.fillRect(0, 0, w, h);
    g.fillStyle = '#2a211a';
    g.fillRect(0, 0, 130, h);
    g.fillStyle = '#6a4a30';
    g.fillRect(228, 104, 120, 52);
    for (const x of [234, 262, 312, 336]) g.fillRect(x, 150, 11, 54);
    g.beginPath();
    g.moveTo(336, 118);
    g.lineTo(392, 58);
    g.lineTo(424, 84);
    g.lineTo(352, 140);
    g.fill();
    letter(g, 'ONE WEEK A YEAR', 320, 232, 24, 340, HEAVY, '#efe6d2');
  }],
  roster: [256, 320, (g, w, h) => {
    g.fillStyle = '#e2dbc4';
    g.fillRect(0, 0, w, h);
    letter(g, 'KEYSTONE HORIZON', w / 2, 24, 20, w - 20, SERIF, '#1f4a3a', 'bold');
    letter(g, 'Testing day. Section 6: tones', w / 2, 44, 12, w - 20, SERIF, '#3a3532', 'italic');
    const rows = ['ALDER J.  31', 'BOYLE T.  28', 'DELGADO N.  58', 'EVANS P.  33', 'HALE R.  WITHDRAWN', 'KOWALSKI H.  60', 'LUTZ M.  29', 'MORROW D.  30', 'PRITCHARD T.  57', 'QUINN S.  34', 'REESE A.  27'];
    rows.forEach((r, i) => {
      letter(g, r, w / 2, 72 + i * 22, 15, w - 30, MONO, '#2a2624');
      if ([2, 5, 8].includes(i)) {
        g.fillStyle = '#4a4a4e';
        g.fillRect(38, 81 + i * 22, w - 76, 2);
      }
    });
  }],
  tone_page: [256, 320, (g, w, h) => {
    g.fillStyle = '#e6e0cc';
    g.fillRect(0, 0, w, h);
    letter(g, 'SECTION 6', w / 2, 26, 22, w - 20, SERIF, '#1f4a3a', 'bold');
    letter(g, 'Mark which tone is falling.', w / 2, 50, 14, w - 20, SERIF, '#3a3532', 'italic');
    g.lineWidth = 1.5;
    for (let i = 0; i < 12; i++) {
      for (const [k, x] of [[0, 90], [1, 160]]) {
        const y = 78 + i * 19;
        g.strokeStyle = '#3a3532';
        g.beginPath();
        g.arc(x, y, 6, 0, Math.PI * 2);
        g.stroke();
        if ((i * 5 + 1) % 3 % 2 === k) {
          g.fillStyle = '#2a2a30';
          g.fill();
        }
      }
    }
    letter(g, '60 / 60', w - 48, 304, 20, 80, SERIF, '#8f1f1c', 'bold');
  }],
  boiler_note: [256, 192, (g, w, h) => {
    g.fillStyle = '#cdbf94';
    g.fillRect(0, 0, w, h);
    ['She plinks,', 'she plinks,', 'she hisses.', 'Answer her in order.', "It's just manners.", 'WALT'].forEach((t, i) => letter(g, t, w / 2, 28 + i * 28, 19, w - 30, '"Segoe Print", "Comic Sans MS", cursive', '#26314a'));
  }],
  // What is pinned up, pushed under doors and kept in the wrong places. Dossiers: vault/05_Red_Herrings
  photo_hannah: [160, 212, (g, w, h) => schoolPicture(g, w, h, 'HANNAH', 'SEPT 18')],
  photo_nora: [160, 212, (g, w, h) => schoolPicture(g, w, h, 'NORA', 'OCT 18')],
  photo_tessa: [160, 212, (g, w, h) => schoolPicture(g, w, h, 'TESSA', 'NOV 7')],
  tunnel_prints: [512, 384, (g, w, h, random) => {
    g.fillStyle = '#b3a88e';
    g.fillRect(0, 0, w, h);
    for (let i = 0; i < 11; i++) {
      const [pw, ph] = [112, 108];
      g.save();
      g.translate(14 + (i % 4) * 123 + pw / 2, 14 + Math.floor(i / 4) * 121 + ph / 2);
      g.rotate((random() - 0.5) * 0.09);
      g.fillStyle = '#e8e4d8';
      g.fillRect(-pw / 2, -ph / 2, pw, ph);
      g.beginPath();
      g.rect(-pw / 2 + 6, -ph / 2 + 6, pw - 12, ph - 22);
      g.clip();
      g.fillStyle = '#1b1b1c';
      g.fillRect(-pw / 2, -ph / 2, pw, ph);
      if (i % 4 === 2) {
        // The office, from across the yard. One window lit, one man in it.
        g.fillStyle = '#d9d5c6';
        g.fillRect(-22, -32, 46, 36);
        g.fillStyle = '#2a2a2b';
        g.fillRect(-1, -32, 3, 36);
        g.beginPath();
        g.arc(10, -14, 6, 0, 7);
        g.fill();
        g.fillRect(1, -8, 18, 12);
      } else {
        const lit = g.createRadialGradient(0, 8, 2, 0, 0, 46);
        lit.addColorStop(0, '#c9c5b8');
        lit.addColorStop(1, '#2b2b2c');
        g.fillStyle = lit;
        g.beginPath();
        g.arc(0, -4, 34, Math.PI, 0);
        g.lineTo(34, 60);
        g.lineTo(-34, 60);
        g.fill();
        // A man's back, a coat, an armful of folders. Further in every night.
        const s = 1 - (i % 5) * 0.12;
        const x = ((i * 7) % 5 - 2) * 4;
        g.fillStyle = '#131314';
        g.beginPath();
        g.arc(x, -10 * s, 6 * s, 0, 7);
        g.fill();
        g.fillRect(x - 9 * s, -5 * s, 18 * s, 34 * s);
        g.fillStyle = '#e8e4d8';
        g.fillRect(x + 6 * s, 2 * s, 9 * s, 12 * s);
      }
      g.restore();
      letter(g, '1:' + String(3 + ((i * 11) % 14)).padStart(2, '0') + ' AM', 14 + (i % 4) * 123 + pw / 2, 14 + Math.floor(i / 4) * 121 + ph - 7, 12, 70, TYPED, '#9a2a22', 'bold');
    }
  }],
  darkroom_calendar: [256, 320, (g, w, h) => {
    g.fillStyle = '#dcd5bf';
    g.fillRect(0, 0, w, h);
    g.fillStyle = '#2f4a40';
    g.fillRect(0, 0, w, 66);
    letter(g, 'OCTOBER', w / 2, 36, 40, w - 30, HEAVY, '#e6dfc8');
    const ringed = [1, 4, 8, 9, 15, 16, 22, 23, 25, 29, 30];
    // October 2025 starts on a Wednesday.
    for (let d = 1; d <= 31; d++) {
      const x = 28 + ((d + 2) % 7) * 33;
      const y = 94 + Math.floor((d + 2) / 7) * 46;
      letter(g, String(d), x, y, 20, 30, SERIF, '#2a2624');
      if (!ringed.includes(d)) continue;
      g.strokeStyle = '#b02a22';
      g.lineWidth = 3;
      g.beginPath();
      g.ellipse(x, y, 15, 13, d, 0, 6.6);
      g.stroke();
    }
  }],
  office_print: [320, 256, (g, w, h) => {
    g.fillStyle = '#e4e0d4';
    g.fillRect(0, 0, w, h);
    g.fillStyle = '#1d1d1e';
    g.fillRect(12, 12, w - 24, h - 24);
    g.fillStyle = '#cfcbbc';
    g.fillRect(52, 34, 216, 166);
    g.fillStyle = '#8f8b7e';
    g.fillRect(52, 150, 216, 50);
    g.fillStyle = '#232324';
    g.beginPath();
    g.ellipse(132, 78, 21, 26, 0, 0, 7);
    g.fill();
    g.beginPath();
    g.moveTo(84, 156);
    g.quadraticCurveTo(92, 104, 132, 102);
    g.quadraticCurveTo(176, 106, 190, 154);
    g.fill();
    g.lineWidth = 4;
    g.strokeStyle = '#232324';
    g.beginPath();
    g.moveTo(186, 158);
    g.lineTo(204, 134);
    g.stroke();
    g.save();
    g.translate(214, 168);
    g.rotate(-0.08);
    g.fillStyle = '#f2efe4';
    g.fillRect(-46, -15, 96, 32);
    letter(g, 'RENEWAL', 2, -5, 12, 88, TYPED, '#2a2a2b', 'bold');
    letter(g, 'CHARTER', 2, 8, 12, 88, TYPED, '#2a2a2b', 'bold');
    g.restore();
    g.fillStyle = '#1d1d1e';
    g.fillRect(156, 34, 7, 166);
    g.fillRect(52, 104, 216, 5);
  }],
  locker_notes: [160, 236, (g, w, h) => {
    g.fillStyle = '#3f6b5c';
    g.fillRect(0, 0, w, h);
    [[80, 62, -0.06, ['PAY', 'FRIDAY.']], [78, 168, 0.05, ['I KNOW', 'WHERE YOUR', 'BUS STOPS.']]].forEach(([x, y, turn, text]) => {
      g.save();
      g.translate(x, y);
      g.rotate(turn);
      g.fillStyle = '#e2dcc6';
      g.fillRect(-68, -48, 136, 96);
      lines(g, text, 0, -14 * (text.length - 1), 29, 27, 124, '"Segoe Print", "Comic Sans MS", cursive', '#26262c');
      g.restore();
    });
  }],
  hospital_slip: [192, 256, (g, w, h) => {
    g.fillStyle = '#e8e6de';
    g.fillRect(0, 0, w, h);
    g.fillStyle = '#2b4a6a';
    g.fillRect(0, 0, w, 40);
    letter(g, 'COUNTY GENERAL', w / 2, 21, 21, w - 16, HEAVY, '#e8e6de');
    lines(g, ['HUTCHINS, T.', 'IN    6:10 PM', 'OUT   9:40 PM', '1 FINGER, SET', 'HOME WITH: SELF'], w / 2, 74, 32, 17, w - 20, TYPED, '#26262c');
  }],
  // One line, a week long, with a bite out of it at the same minute every night.
  pressure_chart: [448, 320, (g, w, h) => {
    g.fillStyle = '#e4dec6';
    g.fillRect(0, 0, w, h);
    letter(g, 'STEAM LINE B, LB.', 118, 22, 18, 210, TYPED, '#2a2624', 'bold');
    g.strokeStyle = 'rgb(70 110 96 / 0.4)';
    g.lineWidth = 1;
    g.beginPath();
    for (let x = 34; x < w - 8; x += 10) g.moveTo(x, 40) || g.lineTo(x, 232);
    for (let y = 40; y <= 232; y += 12) g.moveTo(34, y) || g.lineTo(w - 10, y);
    g.stroke();
    letter(g, '60', 18, 78, 18, 30, TYPED, '#2a2624', 'bold');
    letter(g, '41', 18, 172, 18, 30, TYPED, '#9a201a', 'bold');
    g.strokeStyle = '#22355a';
    g.lineWidth = 3;
    g.beginPath();
    g.moveTo(34, 78);
    for (let d = 0; d < 7; d++) {
      const x = 34 + d * 57;
      g.lineTo(x + 34, 77 + (d % 2) * 3);
      g.lineTo(x + 36, 172);
      g.lineTo(x + 44, 170);
      g.lineTo(x + 47, 79);
    }
    g.stroke();
    for (let d = 0; d < 7; d++) letter(g, '9:00', 74 + d * 57, 190, 14, 50, TYPED, '#9a201a', 'bold');
    // Pencil: he followed it.
    g.strokeStyle = '#55555a';
    g.lineWidth = 2;
    g.beginPath();
    g.moveTo(40, 262);
    g.lineTo(140, 258);
    g.lineTo(196, 288);
    g.lineTo(300, 290);
    g.stroke();
    g.strokeRect(302, 270, 132, 36);
    letter(g, "TOW-YARD BAYS", 368, 289, 16, 122, '"Segoe Print", "Comic Sans MS", cursive', '#3a3a40');
    letter(g, '11 min.', 84, 244, 16, 90, '"Segoe Print", "Comic Sans MS", cursive', '#3a3a40');
  }],
  vhs_label: [256, 160, (g, w, h) => {
    g.fillStyle = '#ece6d2';
    g.fillRect(0, 0, w, h);
    g.fillStyle = '#3f9a86';
    g.fillRect(0, 0, w, 22);
    letter(g, 'DEC 25', w / 2, 68, 48, w - 30, '"Segoe Print", "Comic Sans MS", cursive', '#1f6a42');
    letter(g, 'MULBERRY ST.', w / 2, 120, 34, w - 24, '"Segoe Print", "Comic Sans MS", cursive', '#1f6a42');
  }],
  film_can: [192, 128, (g, w, h) => {
    g.fillStyle = '#e2d8ba';
    g.fillRect(0, 0, w, h);
    lines(g, ['THE THIRD', 'MAN'], w / 2, 34, 34, 34, w - 20, TYPED, '#26221c', 'bold');
    letter(g, 'REEL 2', w / 2, 106, 24, w - 40, TYPED, '#9a2a22', 'bold');
  }],
  foreclosure: [256, 320, (g, w, h) => {
    g.fillStyle = '#e4dcc4';
    g.fillRect(0, 0, w, h);
    letter(g, 'FIRST ANTHRACITE', w / 2, 30, 22, w - 24, SERIF, '#26314a', 'bold');
    letter(g, 'SAVINGS AND TRUST', w / 2, 52, 14, w - 24, SERIF, '#26314a');
    letter(g, 'NOTICE: THIRTY DAYS', w / 2, 92, 19, w - 24, HEAVY, '#2a2624');
    g.fillStyle = 'rgb(42 38 36 / 0.55)';
    for (let i = 0; i < 9; i++) g.fillRect(28, 118 + i * 14, (w - 56) * (0.7 + ((i * 7) % 4) * 0.1), 4);
    g.save();
    g.translate(w / 2, 214);
    g.rotate(-0.25);
    letter(g, 'WITHDRAWN', 0, 0, 40, 230, HEAVY, '#8f1f1c');
    g.restore();
    letter(g, 'V. Hale', w * 0.7, 292, 22, 120, SERIF, '#26314a', 'italic');
  }],
  welcome: [512, 512, (g, w, h) => {
    g.fillStyle = '#33523f';
    g.fillRect(0, 0, w, h);
    g.strokeStyle = '#cbbf94';
    g.lineWidth = 8;
    g.strokeRect(20, 20, w - 40, h - 40);
    letter(g, 'Welcome to', w / 2, 96, 46, w - 80, SERIF, '#cbbf94', 'italic');
    letter(g, 'MARROW CREEK', w / 2, 180, 92, w - 80, HEAVY, '#ded2a8');
    letter(g, 'A GOOD PLACE TO', w / 2, 282, 40, w - 80, SERIF, '#cbbf94');
    letter(g, 'RAISE A FAMILY', w / 2, 334, 40, w - 80, SERIF, '#cbbf94');
    g.save();
    g.translate(w * 0.64, 420);
    g.rotate(-0.12);
    letter(g, 'ONCE', 0, 0, 96, 300, '"Segoe Print", "Comic Sans MS", cursive', '#a32622', 'bold');
    g.restore();
  }],
  for_lease: [256, 128, (g, w, h) => {
    g.fillStyle = '#c9bd96';
    g.fillRect(0, 0, w, h);
    letter(g, 'FOR LEASE', w / 2, 52, 60, w - 20, HEAVY, '#7c221c');
    letter(g, 'Valley Realty, no phone', w / 2, 104, 20, w - 20, SERIF, '#3a322a');
  }],
  liquor_door: [256, 440, (g, w, h) => {
    g.fillStyle = '#54201c';
    g.fillRect(0, 0, w, h);
    const pane = g.createRadialGradient(w / 2, 150, 20, w / 2, 160, 220);
    pane.addColorStop(0, '#ffe3a0');
    pane.addColorStop(1, '#a86f34');
    g.fillStyle = pane;
    g.fillRect(28, 26, w - 56, 270);
    g.fillStyle = '#efe8d6';
    g.fillRect(58, 74, w - 116, 74);
    letter(g, 'OPEN', w / 2, 113, 62, w - 126, HEAVY, '#b3231f');
    g.fillStyle = 'rgb(30 16 14 / 0.55)';
    g.fillRect(28, 330, w - 56, 78);
    g.fillStyle = '#c9b27a';
    g.fillRect(212, 306, 26, 12);
  }],
  county: [256, 96, (g, w, h) => {
    g.fillStyle = '#b8b094';
    g.fillRect(0, 0, w, h);
    letter(g, 'COUNTY WASTE', w / 2, 36, 40, w - 16, HEAVY, '#2c4636');
    letter(g, 'NO HOT ASHES', w / 2, 74, 22, w - 16, HEAVY, '#7c2a20');
  }],
  road_closed: [512, 160, (g, w, h) => {
    g.fillStyle = '#cfc8b6';
    g.fillRect(0, 0, w, h);
    g.fillStyle = '#b7501f';
    for (let x = -h; x < w; x += 80) {
      g.beginPath();
      g.moveTo(x, h);
      g.lineTo(x + h, 0);
      g.lineTo(x + h + 40, 0);
      g.lineTo(x + 40, h);
      g.fill();
    }
    g.fillStyle = '#d8d2c0';
    g.fillRect(70, 34, w - 140, 92);
    letter(g, 'ROAD CLOSED', w / 2, 83, 76, w - 160, HEAVY, '#1d1c1c');
  }],
  breaker: [256, 340, (g, w, h) => {
    g.fillStyle = '#676c68';
    g.fillRect(0, 0, w, h);
    g.fillStyle = '#c59c2c';
    g.fillRect(24, 22, w - 48, 58);
    letter(g, 'DANGER', w / 2, 53, 50, w - 64, HEAVY, '#1d1b18');
    g.fillStyle = '#2c2e30';
    g.fillRect(36, 104, w - 72, 206);
    for (let i = 0; i < 6; i++) {
      for (const x of [54, 142]) {
        g.fillStyle = '#121314';
        g.fillRect(x, 118 + i * 31, 60, 21);
        g.fillStyle = '#55585a';
        g.fillRect(x + (i % 3 === 1 ? 34 : 6), 122 + i * 31, 20, 13);
      }
    }
  }],
  cassette: [256, 164, (g, w, h) => {
    g.fillStyle = '#242428';
    g.fillRect(0, 0, w, h);
    g.fillStyle = '#d8c998';
    g.fillRect(20, 18, w - 40, 74);
    g.fillStyle = '#9c2a22';
    g.fillRect(20, 78, w - 40, 10);
    letter(g, "MAYOR'S LEDGER", w / 2, 50, 30, w - 60, TYPED, '#2c2824', 'bold');
    for (const x of [80, 176]) {
      g.fillStyle = '#cfcfc8';
      g.beginPath();
      g.arc(x, 126, 22, 0, 7);
      g.fill();
      g.fillStyle = '#242428';
      g.beginPath();
      g.arc(x, 126, 8, 0, 7);
      g.fill();
    }
  }],
  shelves: [512, 384, (g, w, h, random) => {
    g.fillStyle = '#c98f45';
    g.fillRect(0, 0, w, h);
    const colors = ['#3f6b30', '#7f3d18', '#b08a3a', '#6d2424', '#c8ccca', '#33507a', '#2c4a2a'];
    for (let shelf = 0; shelf < 4; shelf++) {
      const floor = shelf * 96 + 88;
      const glow = g.createLinearGradient(0, floor - 88, 0, floor);
      glow.addColorStop(0, '#ffe2a0');
      glow.addColorStop(1, '#8c5a28');
      g.fillStyle = glow;
      g.fillRect(0, floor - 88, w, 88);
      for (let x = 6; x < w - 14; x += 15 + random() * 5) {
        const bh = 40 + random() * 22;
        g.fillStyle = colors[Math.floor(random() * colors.length)];
        g.beginPath();
        g.roundRect(x, floor - bh, 13, bh, [5, 5, 1, 1]);
        g.fill();
        g.fillRect(x + 4, floor - bh - 14, 5, 16);
        g.fillStyle = 'rgb(236 226 196 / 0.9)';
        g.fillRect(x + 1, floor - bh * 0.6, 11, bh * 0.34);
        g.fillStyle = 'rgb(255 255 255 / 0.45)';
        g.fillRect(x + 2, floor - bh + 5, 2, bh * 0.7);
      }
      g.fillStyle = '#4c3018';
      g.fillRect(0, floor, w, 8);
    }
  }],
  bus_map: [384, 256, (g, w, h) => {
    g.fillStyle = '#c4c0a6';
    g.fillRect(0, 0, w, h);
    letter(g, 'COAL CREEK LINES', w / 2, 24, 28, w - 20, HEAVY, '#28405a');
    const stops = [[40, 200], [110, 160], [180, 172], [240, 110], [330, 70]];
    g.strokeStyle = '#a3302a';
    g.lineWidth = 6;
    g.beginPath();
    stops.forEach(([x, y], i) => (i ? g.lineTo(x, y) : g.moveTo(x, y)));
    g.stroke();
    ['MARROW CREEK', 'ALTOONA', 'JOHNSTOWN', 'GREENSBURG', 'PITTSBURGH'].forEach((name, i) => letter(g, name, stops[i][0] + 14, stops[i][1] + 18, 13, 90, SERIF, '#2a2826', 'bold'));
    g.save();
    g.translate(250, 200);
    g.rotate(-0.16);
    letter(g, 'SERVICE SUSPENDED', 0, 0, 28, 230, HEAVY, '#8f1f1c');
    g.restore();
  }],
  renewal: [512, 320, (g, w, h) => {
    g.fillStyle = '#26415c';
    g.fillRect(0, 0, w, h);
    g.fillStyle = '#c99a3a';
    g.fillRect(0, 214, w, 12);
    letter(g, "THE MAYOR'S", w / 2, 52, 44, w - 40, SERIF, '#d9cfae', 'italic');
    letter(g, 'TRANSIT RENEWAL', w / 2, 122, 84, w - 40, HEAVY, '#e6dcba');
    letter(g, 'A NEW ROUTE FOR EVERY FAMILY', w / 2, 184, 27, w - 40, SERIF, '#d9cfae');
    letter(g, 'COMPLETION: SPRING', w / 2, 266, 40, w - 40, HEAVY, '#c99a3a');
  }],
  charter: [512, 256, (g, w, h, random) => {
    g.fillStyle = '#3d7466';
    g.fillRect(0, 0, w, h);
    g.fillStyle = '#e0d3a8';
    g.fillRect(0, 176, w, 6);
    letter(g, 'APPALACHIAN', w / 2, 40, 34, w - 60, SERIF, '#e0d3a8', 'italic');
    letter(g, 'RENEWAL CHARTER', w / 2, 104, 86, w - 40, HEAVY, '#f0e4bc');
    letter(g, 'A LIGHT LEFT ON FOR EVERY FAMILY', w / 2, 155, 22, w - 40, SERIF, '#e0d3a8');
    letter(g, 'HON. ELIAS VANCE, MAYOR', w / 2, 212, 34, w - 60, HEAVY, '#e6a63c');
    letter(g, 'CHARTER 4417', w / 2, 241, 14, w - 60, SERIF, '#e0d3a8');
    // Rust from every bolt, running down.
    for (let i = 0; i < 46; i++) {
      const x = random() * w;
      const y = random() < 0.6 ? 0 : random() * h;
      const len = 30 + random() * 150;
      const run = g.createLinearGradient(0, y, 0, y + len);
      run.addColorStop(0, `rgb(112 52 24 / ${0.35 + random() * 0.5})`);
      run.addColorStop(1, 'rgb(112 52 24 / 0)');
      g.fillStyle = run;
      g.fillRect(x, y, 2 + random() * 9, len);
    }
  }],
  stained: [512, 256, (g, w, h, random) => {
    // Barroom glass: amber, with a miner's lamp in the middle the right way up.
    const amber = ['#ffb648', '#f79a2c', '#ffc968', '#e88420', '#ffd98c'];
    const [cols, rows] = [16, 6];
    for (let j = 0; j < rows; j++) {
      for (let i = 0; i < cols; i++) {
        const edge = j === 0 || j === rows - 1;
        g.fillStyle = edge ? (i % 2 ? '#8e1f22' : '#3f8572') : amber[Math.floor(random() * amber.length)];
        g.fillRect((i * w) / cols, (j * h) / rows, w / cols + 1, h / rows + 1);
      }
    }
    g.strokeStyle = '#1b1510';
    g.lineWidth = 4;
    for (let i = 0; i <= cols; i++) {
      for (const s of [-1, 1]) {
        g.beginPath();
        g.moveTo((i * w) / cols, h / rows);
        g.lineTo(((i + s * 2) * w) / cols, h - h / rows);
        g.stroke();
      }
    }
    for (const y of [2, h / rows, h - h / rows, h - 2]) g.fillRect(0, y - 2, w, 4);
    g.fillStyle = '#1b1510';
    for (const y of [0, h / rows - 2, h - h / rows - 2, h - 5]) g.fillRect(0, y, w, 5);
    for (const x of [w * 0.25, w * 0.75]) {
      g.fillStyle = '#ffe9b0';
      g.beginPath();
      g.ellipse(x, h / 2, 42, 62, 0, 0, 7);
      g.fill();
      g.stroke();
      g.save();
      g.translate(x - 48, h / 2 - 48);
      g.scale(0.375, 0.375);
      minersLamp(g, '#5a2412');
      g.restore();
    }
    const glow = g.createRadialGradient(w / 2, h * 0.6, 20, w / 2, h * 0.6, w * 0.6);
    glow.addColorStop(0, 'rgb(255 220 150 / 0.25)');
    glow.addColorStop(1, 'rgb(40 14 4 / 0.55)');
    g.fillStyle = glow;
    g.fillRect(0, 0, w, h);
  }],
  impound: [512, 256, (g, w, h) => {
    g.fillStyle = '#b8a94a';
    g.fillRect(0, 0, w, h);
    letter(g, 'CITY RENEWAL TOW & IMPOUND', w / 2, 58, 50, w - 30, HEAVY, '#1e1d1a');
    letter(g, 'RELEASE FEE $300 CASH', w / 2, 126, 40, w - 30, HEAVY, '#7c211b');
    letter(g, 'WE ARE NOT RESPONSIBLE FOR ANYTHING', w / 2, 190, 26, w - 30, SERIF, '#1e1d1a', 'bold');
    letter(g, 'THE MANAGEMENT', w / 2, 226, 18, w - 30, SERIF, '#1e1d1a');
  }],
  soda: [256, 480, (g, w, h) => {
    const bg = g.createLinearGradient(0, 0, 0, h);
    bg.addColorStop(0, '#c9382c');
    bg.addColorStop(1, '#7c1d1a');
    g.fillStyle = bg;
    g.fillRect(0, 0, w, h);
    g.save();
    g.translate(w * 0.42, 190);
    g.rotate(-Math.PI / 2);
    letter(g, 'Zip-Cola', 0, 0, 104, 330, '"Brush Script MT", "Segoe Script", cursive', '#fff2d8', 'bold');
    g.restore();
    for (let i = 0; i < 6; i++) {
      g.fillStyle = i === 3 ? '#38302c' : '#efe6d0';
      g.fillRect(190, 60 + i * 42, 44, 28);
    }
    g.fillStyle = '#181414';
    g.fillRect(34, 390, 150, 58);
    letter(g, 'EXACT CHANGE', 112, 372, 18, 150, HEAVY, '#f1d27a');
  }],
  manifest: [256, 330, (g, w, h) => {
    g.fillStyle = '#d2c8a6';
    g.fillRect(0, 0, w, h);
    letter(g, 'FLEET MANIFEST', w / 2, 30, 30, w - 30, TYPED, '#2a2724', 'bold');
    ['CHARTER 4417', 'UNIT 6   02:10  1 PKG', 'UNIT 9   02:35  2 PKG', 'UNIT 6   03:15  1 PKG', 'DELIVER: TOW-YARD', 'NO SIGNATURE REQ.'].forEach((l, i) => letter(g, l, w / 2, 84 + i * 34, 19, w - 30, TYPED, '#3a3430'));
    g.fillStyle = 'rgb(140 30 26 / 0.7)';
    g.save();
    g.translate(180, 296);
    g.rotate(-0.2);
    letter(g, 'PAID', 0, 0, 40, 100, HEAVY, 'rgb(140 30 26 / 0.7)');
    g.restore();
  }],
};

/** Material for a named piece of art. */
export function art(name, opts = {}) {
  const [w, h, draw] = ART[name];
  return artMaterial(`art:${name}`, artTexture(`art:${name}`, w, h, draw), opts);
}

/** Ghost sign over brick: lettering only, on transparency. */
export function muralMaterial() {
  const t = artTexture('mural', 512, 512, (g, w, h) => {
    g.clearRect(0, 0, w, h);
    lines(g, ['RAISE YOUR', 'FAMILY IN'], w / 2, 90, 92, 88, w - 40, HEAVY, 'rgb(206 190 154 / 0.62)');
    lines(g, ['MARROW', 'CREEK'], w / 2, 290, 116, 122, w - 40, HEAVY, 'rgb(206 190 154 / 0.62)');
  }, { grime: 1 });
  return artMaterial('mural', t, { transparent: true, depthWrite: false, polygonOffset: true, polygonOffsetFactor: -2 });
}

/** Spray paint through a cut card: an upside-down lamp, with the overspray that gives it away. */
export function stencilMaterial() {
  const t = artTexture('stencil', 256, 256, (g, w, h, random) => {
    g.clearRect(0, 0, w, h);
    const haze = g.createRadialGradient(128, 128, 30, 128, 128, 126);
    haze.addColorStop(0, 'rgb(222 208 170 / 0.2)');
    haze.addColorStop(1, 'rgb(222 208 170 / 0)');
    g.fillStyle = haze;
    g.fillRect(0, 0, w, h);
    invertedLamp(g, '#e2d5ae');
    g.fillStyle = 'rgb(226 213 174 / 0.6)';
    for (let i = 0; i < 9; i++) g.fillRect(90 + random() * 76, 190 + random() * 20, 2.5, 14 + random() * 34);
  }, { grime: 0.9, swatch: [226, 213, 174] });
  return artMaterial('stencil', t, { transparent: true, depthWrite: false, polygonOffset: true, polygonOffsetFactor: -2 });
}

/** Violet ink that only the V2 lamp can see. Opacity is driven by the lamp. */
export function cipherTexture(kind) {
  return artTexture(`uv:${kind}`, 256, 256, (g, w, h) => {
    g.clearRect(0, 0, w, h);
    const ink = '#efe2ff';
    g.strokeStyle = ink;
    g.fillStyle = ink;
    g.shadowColor = '#8f3dff';
    g.shadowBlur = 20;
    g.lineWidth = 13;
    g.lineCap = 'round';
    if (kind === 'lamp') {
      invertedLamp(g, ink);
      invertedLamp(g, ink); // twice: the second pass builds up the glow
    } else if (kind === 'arrow') {
      g.beginPath();
      g.moveTo(28, 134);
      g.bezierCurveTo(80, 118, 140, 142, 218, 126);
      g.moveTo(168, 74);
      g.lineTo(222, 126);
      g.lineTo(172, 184);
      g.stroke();
    } else if (kind === 'mark') {
      g.beginPath();
      g.arc(128, 128, 74, 0, 7);
      g.moveTo(128, 20);
      g.lineTo(128, 236);
      g.moveTo(20, 128);
      g.lineTo(236, 128);
      g.stroke();
    } else lines(g, kind.split('|'), w / 2, 128 - (kind.split('|').length - 1) * 26, 52, 46, w - 24, '"Segoe Print", "Comic Sans MS", cursive', ink);
  }, { grime: 0, swatch: [226, 206, 255] });
}

/** A screen the game redraws while it runs. */
export class Display {
  constructor(w, h) {
    this.w = w;
    this.h = h;
    this.canvas = canvas(w, h);
    this.g = this.canvas?.getContext('2d') ?? null;
    this.texture = finish(this.canvas ? new THREE.CanvasTexture(this.canvas) : new THREE.DataTexture(new Uint8Array([10, 10, 10, 255]), 1, 1));
    this.texture.needsUpdate = true;
    this.material = new THREE.MeshBasicMaterial({ map: this.texture });
    this.key = null;
  }

  /** Redraws only when `key` changes. */
  draw(key, paint) {
    if (key === this.key) return;
    this.key = key;
    if (!this.g) return;
    this.g.shadowBlur = 0;
    this.g.fillStyle = '#07080a';
    this.g.fillRect(0, 0, this.w, this.h);
    paint(this.g, this.w, this.h);
    this.texture.needsUpdate = true;
  }
}

/** Glowing dot-matrix style text for displays. */
export function glowText(g, text, x, y, size, color, { align = 'left', width } = {}) {
  g.font = `bold ${size}px ${TYPED}`;
  g.textAlign = align;
  g.textBaseline = 'middle';
  g.shadowColor = color;
  g.shadowBlur = size * 0.35;
  g.fillStyle = color;
  g.fillText(text, x, y, width);
}
