// 414 Mulberry Street, Christmas, as a camcorder saw it. Painted at 960 x 720 and seen at a third of that,
// which is about what a tape remembers. The still room is painted once; Evelyn and the candles move.
import { rng } from '../engine/random.js';

export const ROOM = { w: 960, h: 720 };
const HEAD = { x: 486, y: 262 };
const CANDLES = [[404, 404], [572, 404]];

const poly = (g, points, fill) => {
  g.fillStyle = fill;
  g.beginPath();
  points.forEach(([x, y], i) => (i ? g.lineTo(x, y) : g.moveTo(x, y)));
  g.closePath();
  g.fill();
};
const oval = (g, x, y, rx, ry, fill, turn = 0) => {
  g.fillStyle = fill;
  g.beginPath();
  g.ellipse(x, y, rx, ry, turn, 0, Math.PI * 2);
  g.fill();
};
const glow = (g, x, y, r, rgb, a) => {
  const k = g.createRadialGradient(x, y, 0, x, y, r);
  k.addColorStop(0, `rgb(${rgb} / ${a})`);
  k.addColorStop(1, `rgb(${rgb} / 0)`);
  g.fillStyle = k;
  g.fillRect(x - r, y - r, r * 2, r * 2);
};
const shade = (g, x0, y0, x1, y1, ...stops) => {
  const k = g.createLinearGradient(x0, y0, x1, y1);
  stops.forEach((c, i) => k.addColorStop(i / (stops.length - 1), c));
  return k;
};

function wallpaper(g, random) {
  g.fillStyle = '#8d5a3a';
  g.fillRect(0, 0, ROOM.w, 470);
  for (let x = 0; x < ROOM.w; x += 48) {
    g.fillStyle = 'rgb(168 112 70 / 0.55)';
    g.fillRect(x, 0, 22, 470);
    g.fillStyle = 'rgb(96 46 32 / 0.5)';
    g.fillRect(x + 23, 0, 2, 470);
  }
  for (let y = 12; y < 440; y += 46) {
    for (let x = 11; x < ROOM.w; x += 48) {
      const dx = (Math.round(y / 46) % 2) * 24;
      oval(g, x + dx, y, 7, 6, '#9c3f38');
      oval(g, x + dx - 1, y - 1, 3.4, 3, '#c0645a');
      oval(g, x + dx + 8, y + 7, 5, 2, '#4f5a34', 0.6);
      oval(g, x + dx - 8, y + 7, 5, 2, '#4f5a34', -0.6);
    }
  }
  // Damp, up in the corner. Every house on Mulberry has it.
  for (let i = 0; i < 9; i++) oval(g, 800 + random() * 180, random() * 70, 30 + random() * 50, 16 + random() * 24, 'rgb(60 36 20 / 0.12)');
  g.fillStyle = '#4a2a1a';
  g.fillRect(0, 392, ROOM.w, 78);
  for (let x = 0; x < ROOM.w; x += 96) {
    g.fillStyle = '#5c3622';
    g.fillRect(x + 8, 402, 80, 58);
  }
  g.fillStyle = '#6d432a';
  g.fillRect(0, 386, ROOM.w, 8);
  g.fillStyle = shade(g, 0, 470, 0, ROOM.h, '#38200f', '#1c100a');
  g.fillRect(0, 470, ROOM.w, ROOM.h - 470);
}

/** Night outside, frost inside. It has grown over the sash bars, and frost on the outside could not do that. */
function frostedWindow(g, random) {
  const [x, y, w, h] = [128, 104, 206, 236];
  g.fillStyle = '#d3c3a2';
  g.fillRect(x - 14, y - 14, w + 28, h + 32);
  g.fillStyle = shade(g, 0, y, 0, y + h, '#0c1626', '#1b2a40');
  g.fillRect(x, y, w, h);
  g.fillStyle = '#d3c3a2';
  g.fillRect(x + w / 2 - 4, y, 8, h);
  g.fillRect(x, y + h / 2 - 4, w, 8);
  g.save();
  g.beginPath();
  g.rect(x - 5, y - 5, w + 10, h + 12);
  g.clip();
  for (const [cx, cy] of [[x, y + h], [x + w, y + h], [x, y], [x + w, y], [x + w / 2, y + h]]) glow(g, cx, cy, 104, '206 226 244', 0.62);
  g.lineCap = 'round';
  // Ferns, branching in from the corners and straight across the bars.
  const fern = (px, py, angle, len, width) => {
    if (len < 4) return;
    const [qx, qy] = [px + Math.cos(angle) * len, py + Math.sin(angle) * len];
    g.strokeStyle = `rgb(228 240 250 / ${0.3 + random() * 0.35})`;
    g.lineWidth = width;
    g.beginPath();
    g.moveTo(px, py);
    g.lineTo(qx, qy);
    g.stroke();
    fern(qx, qy, angle + (random() - 0.5) * 0.35, len * 0.82, width * 0.85);
    for (const s of [-1, 1]) if (random() < 0.8) fern(qx, qy, angle + s * (0.7 + random() * 0.3), len * 0.42, width * 0.6);
  };
  for (let i = 0; i < 15; i++) {
    const side = i % 4;
    const along = random();
    const from = [[x + along * w, y + h], [x, y + along * h], [x + w, y + along * h], [x + along * w, y]][side];
    fern(...from, [-Math.PI / 2, 0, Math.PI, Math.PI / 2][side] + (random() - 0.5) * 0.9, 13 + random() * 9, 2.4);
  }
  g.restore();
  g.fillStyle = '#e4d6b6';
  g.fillRect(x - 22, y + h + 6, w + 44, 13);
  // It has run down onto the sill, and frozen there too.
  for (let i = 0; i < 9; i++) oval(g, x + random() * w, y + h + 8, 10 + random() * 14, 3.4, 'rgb(226 238 248 / 0.75)');
  for (const s of [-1, 1]) {
    const cx = x + w / 2 + s * (w / 2 + 8);
    poly(g, [[cx - 30, y - 24], [cx + 30, y - 24], [cx + s * 26, y + h + 58], [cx + s * 2 - 16, y + h + 58]], '#7a2a26');
    for (let k = -2; k <= 2; k++) {
      g.fillStyle = k % 2 ? 'rgb(40 8 8 / 0.35)' : 'rgb(210 110 84 / 0.22)';
      g.fillRect(cx + k * 11 - 3, y - 22, 5, h + 76);
    }
  }
  g.fillStyle = '#7a2a26';
  g.fillRect(x - 50, y - 40, w + 100, 24);
}

function furniture(g, random) {
  // A clock over her shoulder. It agrees with the camera, and it always will.
  oval(g, 640, 150, 38, 38, '#3a2012');
  oval(g, 640, 150, 31, 31, '#e8dcbc');
  g.strokeStyle = '#1c120c';
  g.lineCap = 'round';
  for (const [turn, len, width] of [[((6 + 47 / 60) / 12) * Math.PI * 2, 15, 4], [(47 / 60) * Math.PI * 2, 24, 2.6]]) {
    g.lineWidth = width;
    g.beginPath();
    g.moveTo(640, 150);
    g.lineTo(640 + Math.sin(turn) * len, 150 - Math.cos(turn) * len);
    g.stroke();
  }
  // Four oval frames, and the light on the glass of every one.
  for (const [x, y] of [[404, 118], [404, 206], [716, 128], [716, 212]]) {
    oval(g, x, y, 24, 31, '#8b6426');
    oval(g, x, y, 19, 26, '#2b1d14');
    oval(g, x, y, 17, 24, shade(g, x - 17, y - 24, x + 17, y + 24, '#efe0b8', '#8f7a56', '#4c3a28'));
  }
  // The tree, trimmed by somebody who stopped at the height she could reach.
  poly(g, [[858, 432], [890, 432], [890, 476], [858, 476]], '#3a2413');
  for (let i = 0; i < 5; i++) {
    const y = 196 + i * 52;
    const half = 30 + i * 21;
    poly(g, [[874, y - 40], [874 + half, y + 40], [874 - half, y + 40]], i % 2 ? '#1c3320' : '#23402a');
    for (let k = 0; k < 9; k++) oval(g, 874 + (random() - 0.5) * half * 1.7, y + 32 + random() * 10, 9, 3, '#16291a', random() - 0.5);
  }
  for (let i = 0; i < 12; i++) oval(g, 874 + (random() - 0.5) * (50 + i * 11), 252 + i * 15, 6, 6, ['#a3281f', '#c89a34', '#8a96a4'][i % 3]);
}

function chair(g, x, y, scale, lean, wood = '#4b2a17') {
  g.save();
  g.translate(x, y);
  g.rotate(lean);
  g.scale(scale, scale);
  g.fillStyle = wood;
  for (const s of [-1, 1]) g.fillRect(s * 38 - 6, -128, 12, 210);
  for (const by of [-118, -80, -42]) g.fillRect(-38, by, 76, 13);
  oval(g, 0, -124, 46, 13, wood);
  g.fillStyle = 'rgb(222 160 90 / 0.22)';
  for (const s of [-1, 1]) g.fillRect(s * 38 - 5, -126, 3, 200);
  g.restore();
}

function setting(g, x, y, s) {
  oval(g, x, y + 3 * s, 62 * s, 25 * s, 'rgb(60 30 16 / 0.3)');
  oval(g, x, y, 60 * s, 23 * s, '#efe6d2');
  oval(g, x, y, 57 * s, 21 * s, '#b0403a');
  oval(g, x, y, 53 * s, 19 * s, '#f6efde');
  oval(g, x, y + 1.5 * s, 35 * s, 12 * s, '#e2d7bf');
  g.fillStyle = '#c9ccd0';
  for (const dx of [-76, 74, 84]) g.fillRect(x + dx * s, y - 17 * s, 4 * s, 36 * s);
  poly(g, [[x - 13 * s, y + 5 * s], [x, y - 12 * s], [x + 13 * s, y + 5 * s]], '#a22d28');
  // A glass, full to the line.
  const [gx, gy] = [x + 68 * s, y - 32 * s];
  g.fillStyle = 'rgb(226 232 236 / 0.4)';
  g.fillRect(gx - 9 * s, gy - 26 * s, 18 * s, 30 * s);
  g.fillStyle = 'rgb(120 20 30 / 0.85)';
  g.fillRect(gx - 8 * s, gy - 12 * s, 16 * s, 15 * s);
  g.fillStyle = 'rgb(236 240 244 / 0.7)';
  g.fillRect(gx - 7 * s, gy - 25 * s, 2 * s, 24 * s);
}

function roast(g) {
  const [x, y] = [486, 512];
  oval(g, x, y + 14, 132, 38, 'rgb(60 30 16 / 0.35)');
  oval(g, x, y + 8, 128, 35, '#c4c7c8');
  oval(g, x, y + 5, 116, 29, '#eceae2');
  for (let i = 0; i < 16; i++) {
    const a = (i / 16) * Math.PI * 2;
    oval(g, x + Math.cos(a) * 98, y + 7 + Math.sin(a) * 23, 14, 7, i % 3 ? '#3f5a2a' : '#5f7a38', a);
  }
  oval(g, x, y - 20, 84, 41, '#5c2410');
  oval(g, x - 4, y - 27, 77, 34, '#8c3c17');
  oval(g, x - 12, y - 36, 57, 20, '#b85a20');
  g.strokeStyle = 'rgb(70 22 8 / 0.65)';
  g.lineWidth = 2.6;
  for (let i = -4; i <= 4; i++) {
    for (const s of [-1, 1]) {
      g.beginPath();
      g.moveTo(x + i * 18 - s * 15, y - 54 + Math.abs(i) * 4);
      g.lineTo(x + i * 18 + s * 15, y - 8 - Math.abs(i) * 3);
      g.stroke();
    }
  }
  // Glaze, still wet. It has been sitting there a long time to still be wet.
  oval(g, x - 28, y - 44, 25, 6, 'rgb(255 214 150 / 0.75)', -0.14);
  oval(g, x + 25, y - 40, 11, 4, 'rgb(255 214 150 / 0.5)', 0.2);
}

/** Everything that holds still. `pulled`: the chair on the right is out from the table. */
export function paintRoom(g, pulled) {
  const random = rng(1225);
  wallpaper(g, random);
  frostedWindow(g, random);
  furniture(g, random);
  chair(g, HEAD.x, 384, 1.12, 0, '#3f2212');
  chair(g, 196, 486, 1.1, -0.05);
  if (pulled) chair(g, 868, 548, 1.18, 0.17);
  else chair(g, 776, 486, 1.1, 0.05);
}

/** In front of her: the table, and what is on it. */
export function paintTable(g) {
  poly(g, [[300, 418], [672, 418], [866, 654], [106, 654]], shade(g, 0, 418, 0, 654, '#cbb28a', '#f0e2c2'));
  poly(g, [[106, 654], [866, 654], [850, 720], [122, 720]], '#b89c74');
  for (let i = 0; i < 24; i++) poly(g, [[106 + i * 31.7, 654], [121 + i * 31.7, 654], [119 + i * 31, 720], [110 + i * 31, 720]], 'rgb(120 84 50 / 0.3)');
  poly(g, [[456, 418], [516, 418], [562, 654], [410, 654]], '#8e2a26');
  poly(g, [[462, 418], [466, 418], [424, 654], [418, 654]], '#d0a03c');
  poly(g, [[506, 418], [510, 418], [554, 654], [548, 654]], '#d0a03c');
  setting(g, 486, 444, 0.62);
  setting(g, 262, 540, 0.9);
  setting(g, 710, 540, 0.9);
  roast(g);
  setting(g, 486, 624, 1.12);
  for (const [x, y] of CANDLES) {
    oval(g, x, y + 58, 20, 7, '#a77a2c');
    g.fillStyle = shade(g, x - 7, 0, x + 7, 0, '#e9dcc0', '#fff6e0', '#bfa980');
    g.fillRect(x - 6, y, 12, 58);
  }
}

/**
 * Mrs. Douglas, delighted. Her breath does not show, in a room with frost on the inside of the glass, and the
 * candles sit in her lenses where her eyes ought to be.
 * `t` seconds, `talk` 0..1, `turn` -1..1 toward whoever she thinks is there.
 */
export function paintEvelyn(g, t, { talk = 0, turn = 0 } = {}) {
  const x = HEAD.x + Math.sin(t * 0.7) * 2.2 + turn * 5;
  const y = HEAD.y + Math.sin(t * 0.43) * 1.2;
  const line = (width, color, ...pts) => {
    g.strokeStyle = color;
    g.lineWidth = width;
    g.beginPath();
    g.moveTo(...pts[0]);
    if (pts.length === 3) g.quadraticCurveTo(...pts[1], ...pts[2]);
    else g.lineTo(...pts[1]);
    g.stroke();
  };
  // Cardigan: narrow shoulders, sleeves, and the folds an old wool one keeps.
  g.fillStyle = shade(g, 396, 0, 576, 0, '#1c2f24', '#3c5a42', '#1a2b20');
  g.beginPath();
  g.moveTo(x - 20, y + 60);
  g.bezierCurveTo(x - 62, y + 70, x - 78, y + 82, x - 82, y + 124);
  g.lineTo(x - 90, 432);
  g.lineTo(x + 90, 432);
  g.lineTo(x + 82, y + 124);
  g.bezierCurveTo(x + 78, y + 82, x + 62, y + 70, x + 20, y + 60);
  g.closePath();
  g.fill();
  for (const s of [-1, 1]) {
    line(5, 'rgb(8 16 12 / 0.5)', [x + s * 56, 432], [x + s * 60, y + 126], [x + s * 50, y + 96]);
    for (const k of [0, 1, 2]) line(2.4, 'rgb(120 150 122 / 0.22)', [x + s * (66 + k * 6), y + 104 + k * 12], [x + s * (74 + k * 3), y + 130 + k * 8], [x + s * (68 + k * 5), 428]);
    line(4, '#22382b', [x + s * 21, y + 62], [x + s * 18, y + 110], [x + s * 13, 430]);
  }
  poly(g, [[x - 20, y + 58], [x + 20, y + 58], [x + 11, 430], [x - 11, 430]], '#cfc2a4');
  // Neck, in the shadow of her own chin.
  g.fillStyle = shade(g, 0, y + 34, 0, y + 68, '#5c3a28', '#a87a5c');
  g.fillRect(x - 13, y + 32, 26, 36);
  for (const s of [-1, 1]) line(2, 'rgb(70 40 26 / 0.7)', [x + s * 8, y + 40], [x + s * 4, y + 66]);
  for (let i = -5; i <= 5; i++) oval(g, x + i * 5.2, y + 72 - i * i * 0.45, 3, 3, '#e6decb');
  for (let i = 0; i < 3; i++) oval(g, x, y + 100 + i * 20, 2.4, 2.4, '#8e7c56');
  // Hands folded on the cloth, until one of them straightens a fork.
  const reach = Math.max(0, Math.sin(t * 0.52)) ** 6;
  oval(g, 464 - reach * 26, 424 + reach * 8, 19, 8, '#b98a6a', 0.16);
  oval(g, 507, 425, 19, 8, '#a97a5b', -0.16);
  for (let i = 0; i < 4; i++) line(1.6, 'rgb(80 46 30 / 0.6)', [452 + i * 6 - reach * 26, 420 + reach * 8], [450 + i * 6 - reach * 26, 430 + reach * 8]);

  // Hair, set on Thursday. The bulb is right over her, so the top of it burns out and the sides go dark.
  oval(g, x, y - 10, 43, 47, '#55504a');
  for (let i = 0; i < 13; i++) {
    const at = Math.PI * 0.94 + (i / 12) * Math.PI * 1.12;
    const lit = Math.max(0, -Math.sin(at));
    const v = Math.round(92 + lit * 122);
    oval(g, x + Math.cos(at) * 38, y - 8 + Math.sin(at) * 40, 10, 9.4, `rgb(${v} ${v - 5} ${v - 14})`);
    oval(g, x + Math.cos(at) * 27, y - 12 + Math.sin(at) * 28, 9, 8, `rgb(${v - 24} ${v - 30} ${v - 38})`);
  }
  // A thin face, lit from above: brow, bridge and cheekbones, and hollows under all of them.
  const hx = x + turn * 2;
  const f = x + turn * 7;
  g.save();
  g.beginPath();
  g.moveTo(hx - 29, y - 14);
  g.bezierCurveTo(hx - 27, y - 38, hx + 27, y - 38, hx + 29, y - 14);
  g.bezierCurveTo(hx + 31, y + 14, hx + 20, y + 32, hx + 9, y + 43);
  g.quadraticCurveTo(hx, y + 49, hx - 9, y + 43);
  g.bezierCurveTo(hx - 20, y + 32, hx - 31, y + 14, hx - 29, y - 14);
  g.clip();
  g.fillStyle = shade(g, 0, y - 36, 0, y + 48, '#e2bb98', '#c4967a', '#8d6249');
  g.fillRect(hx - 34, y - 40, 68, 92);
  for (const s of [-1, 1]) {
    oval(g, hx + s * 31, y + 6, 11, 40, 'rgb(58 32 22 / 0.5)');
    oval(g, f + s * 12.5, y - 2, 11.5, 9, 'rgb(46 24 18 / 0.72)'); // sockets
    oval(g, f + s * 18, y + 13, 8, 4, 'rgb(232 180 150 / 0.4)', -s * 0.3); // cheekbone
    oval(g, f + s * 17, y + 25, 7, 11, 'rgb(64 34 24 / 0.42)', s * 0.35); // and what is under it
  }
  for (const k of [0, 1, 2]) line(1.3, 'rgb(96 58 40 / 0.55)', [f - 17, y - 20 - k * 5], [f, y - 23 - k * 5], [f + 17, y - 20 - k * 5]);
  g.restore();

  const shut = Math.sin(t * 0.37) > 0.992; // she blinks when she remembers to
  for (const s of [-1, 1]) {
    const ex = f + s * 12.5;
    oval(g, ex, y - 1, 4.8, shut ? 0.8 : 2.9, '#c9bfae');
    if (!shut) oval(g, ex + turn * 1.2, y - 1, 2.3, 2.6, '#11161a');
    line(2.4, 'rgb(150 142 132 / 0.9)', [ex - 8, y - 11], [ex, y - 15], [ex + 8, y - 11.5]);
    // Lenses. Turn the wrong way and there is only candle in them.
    const flare = Math.min(1, Math.max(0, 0.42 + 0.5 * Math.sin(t * 0.61 + s * 0.35) + turn * s * 0.25));
    g.fillStyle = `rgb(255 226 170 / ${(flare * 0.82).toFixed(3)})`;
    g.beginPath();
    g.ellipse(ex, y - 0.5, 9.6, 7.8, 0, 0, Math.PI * 2);
    g.fill();
    g.strokeStyle = '#3d2a16';
    g.lineWidth = 1.7;
    g.stroke();
  }
  line(1.6, '#3d2a16', [f - 3.4, y - 2], [f, y - 4.4], [f + 3.4, y - 2]);
  line(3.2, 'rgb(236 194 164 / 0.55)', [f - 0.5, y - 6], [f, y + 10]);
  line(2.2, 'rgb(66 34 24 / 0.75)', [f - 5, y + 13.5], [f, y + 16.5], [f + 5, y + 13.5]);
  // The smile does not go away between sentences. It has worn two lines where it goes.
  const open = 0.8 + talk * 4.6;
  for (const s of [-1, 1]) line(1.8, 'rgb(74 40 28 / 0.75)', [f + s * 7, y + 13], [f + s * 17, y + 19], [f + s * 15.5, y + 31]);
  g.fillStyle = '#200c0a';
  g.beginPath();
  g.moveTo(f - 12.5, y + 23);
  g.quadraticCurveTo(f, y + 29.5, f + 12.5, y + 23);
  g.quadraticCurveTo(f, y + 31 + open * 1.9, f - 12.5, y + 23);
  g.fill();
  line(1.8, '#d8cdb6', [f - 9, y + 26], [f, y + 30], [f + 9, y + 26]); // teeth, all her own
  line(2, '#7d3430', [f - 13, y + 22.6], [f, y + 28.8], [f + 13, y + 22.6]);
}

/** Two candles and a string of tree lights. Nothing in the room leans the way the flames do. */
export function paintLights(g, t) {
  CANDLES.forEach(([x, y], i) => {
    const lean = Math.sin(t * 5.3 + i * 2) * 2 + Math.sin(t * 1.1 + i) * 3;
    const tall = 23 + Math.sin(t * 11 + i * 4) * 2.4;
    glow(g, x, y - 10, 96, '255 170 74', 0.3 + 0.05 * Math.sin(t * 9 + i));
    for (const [k, fill] of [[1.35, '#ffb347'], [0.8, '#fff3cf']]) {
      g.fillStyle = fill;
      g.beginPath();
      g.moveTo(x - 4.4 * k, y - 1);
      g.quadraticCurveTo(x - 7 * k + lean * 0.4, y - 12 * k, x + lean * k, y - tall * k);
      g.quadraticCurveTo(x + 7 * k + lean * 0.4, y - 12 * k, x + 4.4 * k, y - 1);
      g.fill();
    }
  });
  for (let i = 0; i < 16; i++) {
    const y = 214 + i * 13.5;
    const x = 874 + Math.sin(i * 2.4) * (12 + i * 5.2);
    const on = Math.sin(t * 1.6 + i * 1.7) > -0.4;
    if (on) glow(g, x, y, 17, ['255 96 70', '255 196 90', '110 200 140', '130 170 255'][i % 4], 0.85);
  }
}

/** One bulb over the table, and the room falling off into brown around it. */
export function paintWarmth(g) {
  glow(g, 486, 330, 560, '255 176 84', 0.2);
  const dark = g.createRadialGradient(486, 390, 210, 486, 390, 640);
  dark.addColorStop(0, 'rgb(18 8 4 / 0)');
  dark.addColorStop(1, 'rgb(12 5 3 / 0.8)');
  g.fillStyle = dark;
  g.fillRect(0, 0, ROOM.w, ROOM.h);
}
