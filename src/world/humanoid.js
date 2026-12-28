// Articulated people. createHumanoidCharacter() builds a jointed rig with real proportions;
// the pose functions below move it: breathing, walking, watching, arguing, aiming, falling.
import * as THREE from 'three';
import { material, plain, rimmed, spriteTexture } from '../engine/textures.js';
import { artTexture } from '../engine/signage.js';
import { boxGeometry, StaticBatch } from './geometry.js';

// Joint heights in meters for a 1.78 m adult.
export const JOINTS = {
  hip: 0.93, knee: 0.44, thigh: 0.45, calf: 0.4, shoulder: 0.45, upperArm: 0.29, forearm: 0.26, neck: 0.53, spine: 0.96,
};
const TAU = Math.PI * 2;
const clamp = (v, a, b) => Math.max(a, Math.min(b, v));

/** 512x512 painted face, front projection, drawn on a 128 grid. The sculpted head has the bones: this has the color, the eyes and the years. */
function faceTexture({ skin, brow, stubble = 0, age = 0.4, eyes = '#4a4038', lips = 0.35, scar = false }) {
  const rgb = (c, k = 1, a = 1) => `rgb(${c.map((v) => Math.min(255, v * k) | 0).join(' ')} / ${a})`;
  const key = `face2:${skin}:${brow}:${stubble}:${age}:${eyes}:${lips}:${scar}`;
  return artTexture(key, 512, 512, (g, w, h, random) => {
    g.scale(4, 4);
    g.fillStyle = rgb(skin);
    g.fillRect(0, 0, 128, 128);
    const shade = (x, y, rx, ry, color, a, turn = 0) => {
      g.save();
      g.translate(x, y);
      g.rotate(turn);
      g.scale(1, ry / rx);
      const r = g.createRadialGradient(0, 0, 0, 0, 0, rx);
      r.addColorStop(0, color.replace(' / 1)', ` / ${a})`));
      r.addColorStop(0.55, color.replace(' / 1)', ` / ${a * 0.5})`));
      r.addColorStop(1, color.replace(' / 1)', ' / 0)'));
      g.fillStyle = r;
      g.fillRect(-rx, -rx, rx * 2, rx * 2);
      g.restore();
    };
    const cool = rgb(skin.map((v, i) => v * [0.42, 0.36, 0.42][i]));
    const warm = rgb([Math.min(255, skin[0] * 1.02), skin[1] * 0.62, skin[2] * 0.56]);
    const light = rgb(skin.map((v, i) => Math.min(255, v * [1.2, 1.22, 1.2][i] + 14)));
    // Broad planes first, the way a painter blocks a head in.
    for (const s of [-1, 1]) {
      shade(64 + s * 50, 50, 20, 40, cool, 0.34);
      shade(64 + s * 35, 88, 15, 20, cool, 0.12 + age * 0.26);
      shade(64 + s * 27, 71, 14, 9, warm, 0.34);
      shade(64 + s * 28, 65, 10, 5, light, 0.3, s * -0.35);
      shade(64 + s * 18, 51, 13, 8, cool, 0.32);
      shade(64 + s * 9, 72, 5, 8, warm, 0.22);
    }
    shade(64, 26, 30, 13, light, 0.34);
    shade(64, 66, 3.6, 17, light, 0.4);
    shade(64, 74, 6, 5, warm, 0.3);
    shade(64, 81, 11, 4, cool, 0.42);
    shade(64, 101, 15, 4.5, cool, 0.36);
    shade(64, 110, 13, 8, light, 0.2);

    // Beard shadow is a color on the skin before it is any one hair.
    if (stubble) {
      const beard = rgb(brow.map((v, i) => v * 0.6 + skin[i] * 0.2));
      for (const s of [-1, 1]) shade(64 + s * 27, 98, 19, 21, beard, stubble * 0.42);
      shade(64, 112, 26, 15, beard, stubble * 0.42);
      shade(64, 85, 17, 4.5, beard, stubble * 0.36);
      g.fillStyle = rgb(brow, 0.7, 0.3);
      for (let i = 0; i < stubble * 1500; i++) {
        const x = 24 + random() * 80;
        const y = 80 + random() * 44;
        if (y < 100 && Math.abs(x - 64) < 23 && !(y < 89 && Math.abs(x - 64) < 17)) continue;
        g.fillRect(x, y, 0.4, 0.9);
      }
    }

    for (const s of [-1, 1]) {
      const x = 64 + s * 18;
      const y = 54;
      // Almond, a little lower on the inside.
      const almond = (grow = 0) => {
        g.beginPath();
        g.moveTo(x - s * (8.2 + grow), y + 1.1);
        g.bezierCurveTo(x - s * 4, y - 4.6 - grow, x + s * 4.4, y - 5 - grow, x + s * (8.6 + grow), y - 0.4);
        g.bezierCurveTo(x + s * 4.6, y + 3.6 + grow, x - s * 3.8, y + 3.9 + grow, x - s * (8.2 + grow), y + 1.1);
        g.closePath();
      };
      almond(1.1);
      g.fillStyle = rgb(skin.map((v, i) => v * [0.5, 0.4, 0.42][i]), 1, 0.55);
      g.fill();
      g.save();
      almond();
      g.clip();
      const white = g.createLinearGradient(0, y - 5, 0, y + 4);
      white.addColorStop(0, '#8d8a88');
      white.addColorStop(0.45, '#ded8cd');
      white.addColorStop(1, '#cfc6ba');
      g.fillStyle = white;
      g.fillRect(x - 10, y - 7, 20, 14);
      const iris = g.createRadialGradient(x, y + 0.9, 0.6, x, y - 0.3, 3.9);
      iris.addColorStop(0, eyes);
      iris.addColorStop(0.55, eyes);
      iris.addColorStop(1, '#120e0d');
      g.fillStyle = iris;
      g.beginPath();
      g.arc(x, y - 0.3, 3.9, 0, 7);
      g.fill();
      // Light gathers low in an iris, across from where it came in.
      g.fillStyle = 'rgb(255 236 200 / 0.28)';
      g.beginPath();
      g.arc(x, y + 0.5, 2.7, 0.35, Math.PI - 0.35);
      g.fill();
      g.fillStyle = '#070606';
      g.beginPath();
      g.arc(x, y - 0.3, 1.7, 0, 7);
      g.fill();
      g.fillStyle = 'rgb(255 255 255 / 0.95)';
      g.beginPath();
      g.arc(x - 1.5, y - 2, 0.95, 0, 7);
      g.fill();
      g.fillStyle = 'rgb(255 255 255 / 0.4)';
      g.beginPath();
      g.arc(x + 1.5, y + 1.2, 0.5, 0, 7);
      g.fill();
      g.restore();
      // Upper lid: one heavy line, thick in the middle. Lower: hardly there.
      g.strokeStyle = 'rgb(26 14 13 / 0.95)';
      g.lineCap = 'round';
      g.lineWidth = 1.5;
      g.beginPath();
      g.moveTo(x - s * 8.2, y + 1);
      g.bezierCurveTo(x - s * 4, y - 4.7, x + s * 4.4, y - 5.1, x + s * 9.2, y - 0.8);
      g.stroke();
      g.lineWidth = 0.55;
      g.strokeStyle = rgb(skin, 0.42, 0.8);
      g.beginPath();
      g.moveTo(x - s * 7, y + 2);
      g.bezierCurveTo(x - s * 3, y + 4.3, x + s * 4, y + 4, x + s * 8, y + 0.4);
      g.stroke();
      g.strokeStyle = rgb(skin, 0.5, 0.5 + age * 0.3); // the fold above, the bag below
      g.lineWidth = 0.8;
      g.beginPath();
      g.moveTo(x - s * 7, y - 3.4);
      g.bezierCurveTo(x - s * 3, y - 7.4, x + s * 5, y - 7.6, x + s * 9.6, y - 3);
      g.stroke();
      if (age > 0.3) {
        g.strokeStyle = rgb(skin, 0.52, (age - 0.2) * 0.6);
        g.beginPath();
        g.moveTo(x - s * 6, y + 6);
        g.quadraticCurveTo(x + s * 1, y + 9.2, x + s * 8, y + 5);
        g.stroke();
      }
      // A brow is a shape with a few hairs, not a few hairs.
      g.fillStyle = rgb(brow, 0.78, 0.92);
      g.beginPath();
      g.moveTo(64 + s * 7.5, 46.6);
      g.quadraticCurveTo(64 + s * 18, 39.6, 64 + s * 30, 45.2);
      g.quadraticCurveTo(64 + s * 19, 43.2, 64 + s * 8, 50);
      g.closePath();
      g.fill();
      g.strokeStyle = rgb(brow, 0.6, 0.7);
      g.lineWidth = 0.5;
      for (let i = 0; i < 16; i++) {
        const t = i / 15;
        const bx = 64 + s * (8 + t * 20);
        const by = 47.6 - Math.sin(t * 2.4) * 4.6;
        g.beginPath();
        g.moveTo(bx, by + 1.6);
        g.lineTo(bx + s * (1.6 + t * 2), by - 1.7 + t * 1.4);
        g.stroke();
      }
      g.fillStyle = 'rgb(40 18 16 / 0.7)';
      g.beginPath();
      g.ellipse(64 + s * 4.7, 78.4, 2.2, 1.1, s * 0.3, 0, 7);
      g.fill();
    }
    // Mouth: the upper lip in shadow, the lower one catching the light.
    const lip = (k, a) => rgb([skin[0] * 0.78 * k, skin[1] * 0.46 * k, skin[2] * 0.48 * k], 1, a);
    g.fillStyle = lip(0.86, 0.5 + lips * 0.6);
    g.beginPath();
    g.moveTo(50, 92.6);
    g.quadraticCurveTo(58, 87.6, 64, 89.6);
    g.quadraticCurveTo(70, 87.6, 78, 92.6);
    g.quadraticCurveTo(64, 94.4, 50, 92.6);
    g.fill();
    g.fillStyle = lip(1.18, 0.42 + lips * 0.6);
    g.beginPath();
    g.moveTo(51.5, 93);
    g.quadraticCurveTo(64, 101, 76.5, 93);
    g.quadraticCurveTo(64, 94.6, 51.5, 93);
    g.fill();
    shade(64, 96.6, 6, 1.6, light, 0.4);
    g.strokeStyle = 'rgb(44 18 17 / 0.88)';
    g.lineWidth = 0.95;
    g.beginPath();
    g.moveTo(49.4, 92.4);
    g.bezierCurveTo(56, 94.4, 60, 92.6, 64, 93.6);
    g.bezierCurveTo(68, 92.6, 72, 94.4, 78.6, 92.4);
    g.stroke();
    if (age > 0.5) {
      g.strokeStyle = rgb(skin, 0.5, 0.25 + (age - 0.5) * 0.6);
      g.lineWidth = 0.9;
      for (const s of [-1, 1]) {
        g.beginPath();
        g.moveTo(64 + s * 10.5, 78);
        g.quadraticCurveTo(64 + s * 19, 85, 64 + s * 18.5, 97);
        g.stroke();
        for (const k of [-2.4, 0, 2.4]) {
          g.beginPath();
          g.moveTo(64 + s * 29, 53 + k * 0.6);
          g.lineTo(64 + s * 33.5, 52.4 + k * 1.5);
          g.stroke();
        }
      }
      for (const y of [28, 33.4]) {
        g.beginPath();
        g.moveTo(46, y);
        g.bezierCurveTo(54, y - 2.6, 72, y + 0.6, 83, y - 1);
        g.stroke();
      }
    }
    if (scar) {
      g.strokeStyle = 'rgb(226 164 146 / 0.9)';
      g.lineWidth = 1.5;
      g.beginPath();
      g.moveTo(88, 34);
      g.quadraticCurveTo(80, 52, 82, 60);
      g.lineTo(84.5, 82);
      g.stroke();
    }
  }, { grime: 0, swatch: skin });
}

const bump = (v, at, wide) => Math.exp(-(((v - at) / wide) ** 2));

/**
 * The surface of a head: cranium, brow, sockets, cheekbones, nose, lips, jaw and chin, pulled out of a single skin.
 * `turn` runs round from the nose, `tilt` down from the crown. Returns [x, y, z] in meters, and where on the painted face it lands.
 */
function headPoint(turn, tilt, { jaw = 1, width = 1, age = 0.4 }) {
  let x = Math.sin(turn) * Math.sin(tilt);
  const y = Math.cos(tilt);
  let z = Math.cos(turn) * Math.sin(tilt);
  const front = Math.max(0, z);
  const low = Math.max(0, -y - 0.12);
  x *= 1 - (low * low * 0.5) / Math.sqrt(jaw);
  z *= 1 - low * 0.12;
  if (z < 0) z *= 1 - low * 0.45;
  x *= 1 + bump(y, -0.12, 0.26) * front * 0.06;
  if (z > 0.55) z = 0.55 + (z - 0.55) * 0.55;
  const side = Math.abs(x);
  // Painted from the front, before anything is pulled forward, so features land where the bones are.
  const flat = [z > -0.05 ? clamp(0.5 + x * 0.47, 0.02, 0.98) : 0.03, clamp(0.5 + y * 0.49, 0.01, 0.99)];
  if (front > 0) {
    const on = Math.min(1, front * 1.6);
    z += on * 0.08 * bump(y, 0.265, 0.075) * (bump(side, 0.26, 0.2) + 0.35 * bump(x, 0, 0.12)); // brow, one over each eye
    z -= on * 0.12 * bump(y, 0.135, 0.095) * bump(side, 0.3, 0.15); // sockets
    z += on * 0.05 * bump(y, 0.15, 0.05) * bump(side, 0.3, 0.1); // and the eye in it
    z += on * 0.075 * bump(y, -0.08, 0.1) * bump(side, 0.44, 0.13); // cheekbone
    z -= on * (0.03 + age * 0.05) * bump(y, -0.34, 0.14) * bump(side, 0.46, 0.13); // hollow under it
    // Nose: a ridge that grows down to a tip, then turns under.
    const down = y > -0.17 ? Math.max(0, (0.2 - y) / 0.37) : Math.max(0, 1 - (-0.17 - y) / 0.085);
    z += on * (0.06 + 0.2 * down ** 1.25) * (down > 0 ? 1 : 0) * bump(x, 0, 0.055 + 0.06 * down);
    z += on * 0.08 * bump(y, -0.2, 0.045) * bump(side, 0.13, 0.052); // wings
    // Mouth: two lips and the line between them.
    const across = bump(x, 0, 0.21);
    z += on * across * (0.05 * bump(y, -0.4, 0.035) + 0.062 * bump(y, -0.5, 0.04) - 0.03 * bump(y, -0.45, 0.018) - 0.045 * bump(y, -0.585, 0.045));
    z += on * 0.2 * jaw * bump(y, -0.78, 0.2) * bump(x, 0, 0.34); // chin
  }
  x += Math.sign(x) * 0.045 * jaw * bump(y, -0.5, 0.14) * bump(z, 0.12, 0.32); // the corner of the jaw
  return [x * 0.082 * width, y * 0.122, z * 0.098, flat];
}

/** Columns crowd toward the face, where the shape is, and there is no seam to see. */
function headGeometry(shape) {
  const cols = 52;
  const rows = 40;
  const pos = [];
  const uv = [];
  const index = [];
  for (let r = 0; r <= rows; r++) {
    const v = r / rows;
    const tilt = Math.PI * (v + 0.045 * Math.sin(v * Math.PI * 2)); // more rows between brow and chin than over the crown
    for (let c = 0; c <= cols; c++) {
      const a = (c / cols - 0.5) * Math.PI * 2;
      const [x, y, z, flat] = headPoint(a - 0.52 * Math.sin(a), tilt, shape);
      pos.push(x, y, z);
      uv.push(...flat);
    }
  }
  const row = cols + 1;
  for (let r = 0; r < rows; r++) for (let c = 0; c < cols; c++) index.push(r * row + c, (r + 1) * row + c, r * row + c + 1, r * row + c + 1, (r + 1) * row + c, (r + 1) * row + c + 1);
  return sealed(pos, uv, index, row, rows + 1);
}

/**
 * Whiskers grown off the face they are on. `edges(turn)` gives the heights they start and stop at (1 crown, -1 chin);
 * `thick` is how far they stand off it.
 */
function whiskers(shape, reach, thick, edges) {
  const cols = 38;
  const rows = 10;
  const pos = [];
  const uv = [];
  const index = [];
  for (let r = 0; r <= rows; r++) {
    const t = r / rows;
    for (let c = 0; c <= cols; c++) {
      const turn = (c / cols - 0.5) * 2 * reach;
      const [top, bottom] = edges(turn);
      const [x, y, z] = headPoint(turn, Math.acos(clamp(top + (bottom - top) * t, -0.999, 0.999)), shape);
      // Out in the middle and back into the skin at every edge.
      const body = Math.sin(Math.min(1, t * 1.15) * Math.PI * 0.87 + 0.1) ** 0.6 * Math.sin((c / cols) * Math.PI) ** 0.45;
      const lock = 0.8 + 0.3 * Math.abs(Math.sin(turn * 9 + t * 2.5));
      const out = 0.985 + ((thick * body * lock) / 0.09);
      pos.push(x * out, y * (1 + (y < -0.06 ? (out - 1) * 1.1 : 0)), z * out);
      uv.push((c / cols) * 3, t);
    }
  }
  const row = cols + 1;
  for (let r = 0; r < rows; r++) for (let c = 0; c < cols; c++) index.push(r * row + c, (r + 1) * row + c, r * row + c + 1, r * row + c + 1, (r + 1) * row + c, (r + 1) * row + c + 1);
  return sealed(pos, uv, index, row, rows + 1, false);
}

/** Indexed grid with smooth normals, and the first and last columns sharing theirs so the join does not show. */
function sealed(pos, uv, index, row, rows, closed = true) {
  const g = new THREE.BufferGeometry();
  g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3));
  g.setAttribute('uv', new THREE.Float32BufferAttribute(uv, 2));
  g.setIndex(index);
  g.computeVertexNormals();
  if (!closed) return g;
  const n = g.attributes.normal;
  const v = new THREE.Vector3();
  const u = new THREE.Vector3();
  for (let r = 0; r < rows; r++) {
    const [a, b] = [r * row, r * row + row - 1];
    v.fromBufferAttribute(n, a).add(u.fromBufferAttribute(n, b)).normalize();
    for (const i of [a, b]) n.setXYZ(i, v.x, v.y, v.z);
  }
  return g;
}

/** Tapered, rounded limb hanging down from its joint. */
function limbGeometry(rTop, rBottom, length, { flat = 1, sides = 20 } = {}) {
  const points = [];
  for (let i = 0; i <= 4; i++) {
    const a = (i / 4) * (Math.PI / 2);
    points.push(new THREE.Vector2(Math.cos(a) * rTop, Math.sin(a) * rTop * 0.8));
  }
  points.reverse();
  // A little muscle a third of the way down.
  for (const [t, k] of [[0.1, 1.03], [0.18, 1.05], [0.28, 1.065], [0.38, 1.06], [0.5, 1.03], [0.64, 1], [0.8, 0.985], [0.92, 1], [1, 1]]) points.push(new THREE.Vector2((rTop + (rBottom - rTop) * t) * k, -length * t));
  points.push(new THREE.Vector2(rBottom * 0.7, -length - rBottom * 0.5), new THREE.Vector2(0.001, -length - rBottom * 0.7));
  const g = new THREE.LatheGeometry(points.reverse(), sides);
  g.scale(1, 1, flat);
  return g;
}

/** A smooth curve through rings of numbers, `n` steps between each pair. */
function smoothRings(rings, n) {
  const full = rings.map(([y, w, d, oz = 0]) => [y, w, d, oz]);
  if (full.length < 3 || n < 2) return full;
  const out = [];
  for (let i = 0; i < full.length - 1; i++) {
    const [p0, p1, p2, p3] = [full[Math.max(0, i - 1)], full[i], full[i + 1], full[Math.min(full.length - 1, i + 2)]];
    for (let k = 0; k < n; k++) {
      const t = k / n;
      out.push(p1.map((_, c) => 0.5 * (2 * p1[c] + (p2[c] - p0[c]) * t + (2 * p0[c] - 5 * p1[c] + 4 * p2[c] - p3[c]) * t * t + (3 * p1[c] - p0[c] - 3 * p2[c] + p3[c]) * t * t * t)));
    }
  }
  out.push(full.at(-1));
  return out;
}

/**
 * Elliptical tube through [y, halfWidth, halfDepth, zOffset] rings. `open` leaves a gap at the front.
 * `folds`: [how many, how deep at the last ring], for cloth that hangs.
 */
function shellGeometry(rings, { open = 0, sides = 36, uvScale = 0.5, folds = null, steps = 3 } = {}) {
  const pos = [];
  const uv = [];
  const index = [];
  const span = TAU - open;
  const smooth = smoothRings(rings, steps);
  smooth.forEach(([y, w, d, oz], r) => {
    const t = r / (smooth.length - 1);
    for (let i = 0; i <= sides; i++) {
      const a = open / 2 + (span * i) / sides;
      const k = folds ? 1 + folds[1] * t * t * (Math.sin(a * folds[0]) * 0.7 + Math.sin(a * folds[0] * 0.5 + 1.3) * 0.5) : 1;
      pos.push(Math.sin(a) * w * k, y, Math.cos(a) * d * k + oz);
      uv.push((i / sides) * (1 / uvScale), y / uvScale);
    }
  });
  const row = sides + 1;
  const rising = smooth[1][0] > smooth[0][0];
  for (let r = 0; r < smooth.length - 1; r++) {
    for (let i = 0; i < sides; i++) {
      const a = r * row + i;
      if (rising) index.push(a, a + 1, a + row, a + 1, a + row + 1, a + row);
      else index.push(a, a + row, a + 1, a + 1, a + row, a + row + 1);
    }
  }
  return sealed(pos, uv, index, row, smooth.length, open === 0);
}

/**
 * A lapel lying on the coat it belongs to: it starts at the opening, folds back over the chest, and is notched where it meets the collar.
 * `body` is the coat's own rings, so it follows them.
 */
function lapelGeometry(body, open, side) {
  const rows = 22;
  const cols = 6;
  const at = (y) => {
    const i = Math.max(1, body.findIndex((r) => r[0] >= y));
    const [a, b] = [body[i - 1], body[i]];
    const t = clamp((y - a[0]) / (b[0] - a[0]), 0, 1);
    return [a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t];
  };
  const pos = [];
  const uv = [];
  const index = [];
  for (let r = 0; r <= rows; r++) {
    const y = 0.05 + (r / rows) * 0.415;
    const notch = y > 0.345 && y < 0.375 ? 0.45 : 1;
    const wide = (y < 0.35 ? 0.012 + 0.092 * ((y - 0.05) / 0.3) ** 0.85 : 0.078 - (y - 0.35) * 0.28) * notch;
    const [w, d] = at(y);
    for (let c = 0; c <= cols; c++) {
      const u = c / cols;
      const a = open / 2 - 0.06 + (u * wide) / ((w + d) / 2);
      // Rolled at the fold, flat across, and touching the cloth again at its edge.
      const lift = 0.004 + 0.013 * Math.sin(Math.min(1, u * 1.1 + 0.12) * Math.PI) ** 0.6;
      pos.push(side * Math.sin(a) * (w + lift), y, Math.cos(a) * (d + lift));
      uv.push((u * wide) / 0.5, y / 0.5);
    }
  }
  const row = cols + 1;
  for (let r = 0; r < rows; r++) {
    for (let c = 0; c < cols; c++) {
      const i = r * row + c;
      if (side > 0) index.push(i, i + 1, i + row, i + 1, i + row + 1, i + row);
      else index.push(i, i + row, i + 1, i + 1, i + row, i + row + 1);
    }
  }
  return sealed(pos, uv, index, row, rows + 1, false);
}

/**
 * Hair as one sculpted shape: a skullcap with a real hairline, combed into locks. `fall` is how far down it comes, in radians from
 * the crown, at [forehead, ears, nape].
 */
function hairGeometry([brow, ear, nape], { lift = 0.05, locks = 11, sweep = 0.5 } = {}) {
  const cols = 52;
  const rows = 13;
  const pos = [];
  const uv = [];
  const index = [];
  for (let r = 0; r <= rows; r++) {
    const t = r / rows;
    for (let c = 0; c <= cols; c++) {
      const a = (c / cols - 0.5) * TAU;
      const back = (1 - Math.cos(a)) / 2; // 0 at the forehead, 1 at the nape
      const edge = back < 0.5 ? brow + (ear - brow) * Math.min(1, (back / 0.42) ** 2.2) : ear + (nape - ear) * ((back - 0.5) * 2);
      const tilt = t * (edge + 0.045 * Math.sin(a * 7 + 1));
      const comb = a + sweep * t * (1 - back) * 0.6;
      const lock = Math.abs(Math.sin(comb * locks * 0.5 + Math.sin(tilt * 3) * 0.6)) ** 0.7;
      // Fullest above the brow, tucked in under itself at the edge.
      const out = 1 + lift * (0.55 + 0.45 * Math.sin(Math.min(1, t * 1.25) * Math.PI)) + 0.042 * lock * Math.min(1, t * 3) - 0.09 * Math.max(0, t - 0.9) * 10 * (1 - 0.4 * lock);
      pos.push(Math.sin(a) * Math.sin(tilt) * 0.0855 * out, Math.cos(tilt) * 0.126 * out, Math.cos(a) * Math.sin(tilt) * 0.1 * out - 0.004);
      uv.push((c / cols) * 3, t);
    }
  }
  const row = cols + 1;
  for (let r = 0; r < rows; r++) for (let c = 0; c < cols; c++) index.push(r * row + c, (r + 1) * row + c, r * row + c + 1, r * row + c + 1, (r + 1) * row + c, (r + 1) * row + c + 1);
  return sealed(pos, uv, index, row, rows + 1);
}

/**
 * Cloth that hangs from the top of its own shape and lags behind whoever is wearing it. `drape` is this one person's:
 * x and z are how far the lowest edge has been left behind, y is how much it is fluttering, w is a clock.
 */
function drapeMaterial(base, drape, top, length) {
  const m = base.clone();
  m.userData = {};
  return rimmed(m, 1, {
    kind: 'drape',
    extra: (shader) => {
      Object.assign(shader.uniforms, { drape, hang: { value: new THREE.Vector2(top, length) } });
      shader.vertexShader = shader.vertexShader
        .replace('#include <common>', '#include <common>\nuniform vec4 drape;\nuniform vec2 hang;')
        .replace('#include <begin_vertex>', `#include <begin_vertex>
          {
            float down = clamp( ( hang.x - position.y ) / hang.y, 0.0, 1.2 );
            float loose = down * down;
            float ripple = sin( atan( position.x, position.z ) * 4.0 + drape.w * 5.0 - down * 3.0 );
            transformed.xz += drape.xz * loose + normalize( position.xz + vec2( 0.0001 ) ) * ripple * drape.y * loose;
            transformed.y += length( drape.xz ) * loose * 0.35;
          }`);
    },
  });
}

const OUTFITS = {
  trench: { fabric: 'cloth', sleeve: 1, hem: -0.5, open: 0.75, collar: 'lapel', puff: 1 },
  parka: { fabric: 'parka', sleeve: 1.24, hem: -0.2, open: 0, collar: 'hood', puff: 1.2 },
  hoodie: { fabric: 'cloth', sleeve: 1.08, hem: -0.08, open: 0, collar: 'hood', puff: 1.05 },
  flannel: { fabric: 'flannel', sleeve: 1.02, hem: -0.13, open: 0.55, collar: 'shirt', puff: 1.02 },
  workcoat: { fabric: 'cloth', sleeve: 1.1, hem: -0.22, open: 0.3, collar: 'shirt', puff: 1.1 },
};

/**
 * Builds a jointed character. Every option has a default.
 * outfit: trench | parka | hoodie | flannel | workcoat. hat: none | beanie | cap | hood.
 * extras: any of glasses, holster, bettingSlip, clipboard, pistol, shotgun, flashlight, bag.
 */
export function createHumanoidCharacter(options = {}) {
  const o = {
    outfit: 'parka', coat: 0x4a5148, shirt: 0x5a5650, pants: 0x2c2f38, pantsFabric: 'denim', boots: 0x1d1a19, gloves: 0x26211e,
    skin: [196, 148, 122], scarf: null, brow: [58, 42, 34], hairColor: 0x3a2a22, hair: 'short', hat: 'none', hatColor: 0x6e2c28, beard: 0,
    stubble: 0.3, age: 0.4, build: 1, height: 1, jaw: 1, scar: false, eyes: '#4a4038', extras: [], ...options,
  };
  const fit = OUTFITS[o.outfit];
  const has = (name) => o.extras.includes(name);
  const cloth = material(fit.fabric, { color: o.coat, side: THREE.DoubleSide, rim: 1 });
  const drape = { value: new THREE.Vector4() };
  const shirt = material('cloth', { color: o.shirt, rim: 0.6 });
  const denim = material(o.pantsFabric, { color: o.pants, rim: 0.8 });
  const boot = material('leather', { color: o.boots, rim: 0.8 });
  const glove = material('leather', { color: o.gloves, rim: 0.9 });
  const skin = material('skin', { rim: 0.8, color: new THREE.Color(...o.skin.map((v, i) => Math.min(1, v / [196, 148, 122][i]))).getHex() });
  const B = o.build;

  // Each joint is a group; the solid parts on it are merged per material.
  const joints = [];
  const joint = (parent, x, y, z = 0) => {
    const g = new THREE.Group();
    g.position.set(x, y, z);
    parent.add(g);
    g.userData.batch = new StaticBatch();
    joints.push(g);
    return g;
  };
  const put = (g, mat, geometry, x = 0, y = 0, z = 0, rot = null) => {
    if (rot) geometry.applyMatrix4(new THREE.Matrix4().makeRotationFromEuler(new THREE.Euler(...rot)));
    geometry.translate(x, y, z);
    g.userData.batch.add(geometry, mat);
  };

  const root = new THREE.Group();
  root.scale.setScalar(o.height);
  const hips = joint(root, 0, JOINTS.hip);

  // Pelvis, belt.
  put(hips, denim, shellGeometry([[-0.13, 0.115 * B, 0.09], [-0.06, 0.165 * B, 0.115 * B], [0.05, 0.16 * B, 0.115 * B], [0.1, 0.145 * B, 0.105 * B]]));
  put(hips, plain(0x17130f, { roughness: 0.5 }), shellGeometry([[0.045, 0.166 * B, 0.121 * B], [0.085, 0.158 * B, 0.116 * B]]));

  // Legs: hip -> thigh -> knee -> calf -> ankle -> boot.
  const legs = [-1, 1].map((s) => {
    const hip = joint(hips, s * 0.092 * B, -0.03);
    put(hip, denim, limbGeometry(0.088 * B, 0.06, JOINTS.thigh));
    const knee = joint(hip, 0, -JOINTS.thigh);
    put(knee, denim, limbGeometry(0.064, 0.056, JOINTS.calf - 0.08));
    put(knee, boot, shellGeometry([[-0.085, 0.06, 0.06], [0, 0.063, 0.065], [0.06, 0.067, 0.069], [0.085, 0.07, 0.072], [0.092, 0.064, 0.066]], { sides: 22 }), 0, -JOINTS.calf + 0.03, 0);
    const ankle = joint(knee, 0, -JOINTS.calf + 0.01);
    const sole = new THREE.CapsuleGeometry(0.052, 0.15, 8, 18);
    sole.rotateX(Math.PI / 2);
    sole.scale(0.92, 0.82, 1);
    put(ankle, boot, sole, 0, -0.02, 0.055);
    put(ankle, plain(0x0c0b0b, { roughness: 0.95 }), boxGeometry(0.1, 0.022, 0.27, { bevel: 0.006 }), 0, -0.05, 0.05);
    put(ankle, boot, new THREE.SphereGeometry(0.056, 18, 14), 0, -0.004, -0.015);
    return { hip, knee, ankle };
  });

  // Spine and chest. The shirt sits under whatever coat hangs open over it.
  const chest = joint(hips, 0, 0.06);
  put(chest, shirt, shellGeometry([[-0.02, 0.145 * B, 0.1 * B], [0.12, 0.148 * B, 0.103 * B], [0.28, 0.172 * B, 0.115 * B], [0.4, 0.172 * B, 0.105 * B], [0.47, 0.1, 0.075], [0.5, 0.055, 0.05]]));
  const P = fit.puff;
  const body = [
    [0.0, 0.168 * B * P, 0.128 * B * P], [0.12, 0.166 * B * P, 0.127 * B * P], [0.26, 0.186 * B * P, 0.138 * B * P], [0.37, 0.196 * B * P, 0.13 * B * P],
    [0.425, 0.19 * B, 0.114 * B], [0.462, 0.148 * B, 0.1 * B], [0.492, 0.1, 0.086], [0.515, 0.076, 0.073],
  ];
  put(chest, cloth, shellGeometry(body, { open: fit.open }));
  // Rounded shoulders carry the coat past the ribcage.
  for (const s of [-1, 1]) {
    // Low and set in, so the line from neck to sleeve is one slope.
    const cap = new THREE.SphereGeometry(0.07 * (1 + (fit.sleeve - 1) * 0.6), 28, 20);
    cap.scale(1.12, 1, 1.02);
    put(chest, cloth, cap, s * 0.166 * B, 0.386, 0, [0, 0, s * -0.32]);
  }

  // Skirt of the coat. It hangs from the hips and swings on its own joint.
  const hem = joint(hips, 0, 0.1);
  const drop = fit.hem;
  const flare = o.outfit === 'trench' ? 0.075 : 0.012;
  const hanging = drapeMaterial(cloth, drape, 0.02, 0.12 - drop);
  put(hem, hanging, shellGeometry([
    [0.06, 0.17 * B * P, 0.13 * B * P], [-0.06, 0.182 * B * P, 0.142 * B * P], [drop * 0.55 - 0.1, (0.19 + flare * 0.6) * B * P, (0.15 + flare * 0.6) * B * P], [drop - 0.1, (0.19 + flare) * B * P, (0.152 + flare) * B * P, -0.01],
  ], { open: fit.open * 1.25, folds: o.outfit === 'trench' ? [9, 0.075] : [7, 0.03], sides: 48, steps: 5 }));
  if (o.outfit === 'trench') {
    put(hips, cloth, shellGeometry([[0.07, 0.186 * B, 0.142 * B], [0.115, 0.182 * B, 0.14 * B]], { open: 0.8 }));
    for (const s of [-1, 1]) put(hips, cloth, boxGeometry(0.035, 0.24, 0.012, { bevel: 0.004, scale: 0.5 }), s * 0.085, 0, 0.142 * B, [0.05, 0, s * 0.16]); // loose belt ends
  }
  if (o.outfit === 'parka' || o.outfit === 'workcoat') {
    for (const s of [-1, 1]) put(hem, cloth, boxGeometry(0.11, 0.12, 0.03, { bevel: 0.01, scale: 0.5 }), s * 0.115 * B * P, -0.1, 0.145 * B * P, [-0.08, s * 0.45, 0]);
    put(chest, plain(0x1a1a1c, { metalness: 0.4, roughness: 0.4 }), new THREE.BoxGeometry(0.012, 0.42, 0.012), 0, 0.2, 0.134 * B * P + 0.004, [-0.03, 0, 0]);
  }

  // Collar.
  if (fit.collar === 'lapel') {
    put(chest, cloth, shellGeometry([[0.44, 0.115, 0.1, -0.005], [0.53, 0.098, 0.094, -0.012], [0.575, 0.112, 0.104, -0.018]], { open: 1.3 }));
    for (const s of [-1, 1]) put(chest, cloth, lapelGeometry(body, fit.open, s));
  } else if (fit.collar === 'hood') {
    const down = o.hat !== 'hood';
    const roll = new THREE.TorusGeometry(0.086, down ? 0.034 : 0.03, 14, 32);
    roll.rotateX(Math.PI / 2 + 0.24);
    roll.scale(1.12, 1.25, 1);
    put(chest, cloth, roll, 0, 0.5, -0.012);
    if (down) {
      const bag = new THREE.SphereGeometry(0.105, 24, 18);
      bag.scale(1.1, 0.8, 0.62);
      put(chest, cloth, bag, 0, 0.45, -0.115);
    }
    if (o.outfit === 'hoodie') for (const s of [-1, 1]) put(chest, plain(0xb9b4a6), new THREE.CylinderGeometry(0.004, 0.004, 0.17, 5), s * 0.035, 0.385, 0.13 * B * P, [-0.16, 0, 0]);
  } else {
    put(chest, cloth, shellGeometry([[0.46, 0.09, 0.084], [0.535, 0.078, 0.08], [0.52, 0.102, 0.1]], { open: 0.9 }));
  }
  if (o.scarf !== null) {
    // Twice round and two ends, one of them always longer.
    const wool = material('knit', { color: o.scarf, side: THREE.DoubleSide, rim: 1 });
    for (const [y, r, thick, lean] of [[0.505, 0.083, 0.03, 0.2], [0.535, 0.076, 0.027, 0.08]]) {
      const wrap = new THREE.TorusGeometry(r, thick, 12, 34);
      wrap.scale(1.06, 1, 1).rotateX(Math.PI / 2 + lean);
      put(chest, wool, wrap, 0, y, 0.004);
    }
    const loose = drapeMaterial(wool, drape, 0.47, 0.42);
    for (const [x, long, turn] of [[-0.03, 0.37, -0.07], [0.036, 0.28, 0.1]]) {
      const tail = new THREE.PlaneGeometry(0.085, long, 5, 12);
      const p = tail.attributes.position;
      for (let i = 0; i < p.count; i++) p.setZ(i, 0.014 * Math.cos((p.getX(i) / 0.085) * 5) + 0.006 * Math.sin(p.getY(i) * 26 + x * 60));
      tail.computeVertexNormals();
      put(chest, loose, tail, x, 0.485 - long / 2, 0.128 * B * P + 0.022, [-0.1, 0, turn]);
    }
  }
  if (has('holster')) {
    const strap = plain(0x2a1c12, { roughness: 0.5 });
    for (const s of [-1, 1]) put(chest, strap, new THREE.BoxGeometry(0.024, 0.32, 0.01), s * 0.075, 0.32, 0.122 * B, [-0.12, 0, s * 0.22]);
    put(chest, strap, new THREE.BoxGeometry(0.05, 0.17, 0.075), 0.142 * B, 0.17, 0.07, [0.2, 0, 0.1]);
    put(chest, plain(0x15161a, { metalness: 0.5 }), new THREE.BoxGeometry(0.03, 0.075, 0.04), 0.15 * B, 0.27, 0.095, [0.5, 0, 0.1]);
  }

  // Arms: shoulder -> elbow -> hand.
  const arms = [-1, 1].map((s) => {
    const shoulder = joint(chest, s * 0.186 * B, 0.398);
    put(shoulder, cloth, limbGeometry(0.062 * (1 + (fit.sleeve - 1) * 0.75), 0.053 * fit.sleeve, JOINTS.upperArm));
    const elbow = joint(shoulder, 0, -JOINTS.upperArm);
    put(elbow, cloth, limbGeometry(0.056 * fit.sleeve, 0.046 * fit.sleeve, JOINTS.forearm - 0.03));
    put(elbow, cloth, new THREE.CylinderGeometry(0.05 * fit.sleeve, 0.053 * fit.sleeve, 0.045, 22), 0, -JOINTS.forearm + 0.05, 0); // cuff
    const hand = joint(elbow, 0, -JOINTS.forearm);
    const palm = new THREE.SphereGeometry(0.043, 18, 14);
    palm.scale(0.62, 1.12, 0.95);
    put(hand, glove, palm, 0, -0.035, 0.004);
    for (let f = 0; f < 4; f++) put(hand, glove, new THREE.CapsuleGeometry(0.0105, 0.05, 5, 10), 0, -0.088 + Math.abs(f - 1.4) * 0.006, -0.026 + f * 0.0185, [0.24, 0, -s * 0.12]);
    put(hand, glove, new THREE.CapsuleGeometry(0.012, 0.036, 5, 10), -s * 0.012, -0.04, 0.046, [0.75, 0, 0]);
    return { shoulder, elbow, hand };
  });

  // Neck and head.
  const neck = joint(chest, 0, 0.5);
  const thick = 1 + (B - 1) * 0.5;
  put(neck, skin, new THREE.CylinderGeometry(0.05 * thick, 0.06 * thick, 0.13, 24), 0, 0.03, -0.004);
  const head = joint(neck, 0, 0.17, 0.012);
  // Skull, hair, hat and ears grow together, so nothing pokes through on a big man.
  head.scale.set(1 + (B - 1) * 0.34, 1 + (B - 1) * 0.2, 1 + (B - 1) * 0.26);
  const face = new THREE.Mesh(
    headGeometry({ jaw: o.jaw, width: 0.98, age: o.age }),
    rimmed(new THREE.MeshStandardMaterial({ map: faceTexture(o), roughness: 0.58 }), 0.9),
  );
  head.add(face);
  for (const s of [-1, 1]) {
    // A rim, and the hollow inside it.
    const ear = new THREE.TorusGeometry(0.0155, 0.0058, 8, 20);
    ear.scale(0.72, 1.2, 0.8);
    put(head, skin, ear, s * 0.0845, -0.004, -0.008, [0, s * 1.2, 0]);
    const bowl = new THREE.SphereGeometry(0.017, 12, 10);
    bowl.scale(0.4, 1.15, 0.8);
    put(head, skin, bowl, s * 0.0795, -0.006, -0.006, [0, s * 0.3, 0]);
  }

  const hairMat = material('hair', { color: o.hairColor, rim: 1.1, side: THREE.DoubleSide });
  const cap = (scale, theta, y = 0, z = 0, tilt = 0) => {
    const g = new THREE.SphereGeometry(1, 34, 22, 0, TAU, 0, theta);
    g.scale(...scale);
    return [g, 0, y, z, [tilt, 0, 0]];
  };
  if (o.hair !== 'none' && o.hat !== 'hood') {
    const hatted = o.hat !== 'none';
    // Under a hat only the sides and the back show, and it lies flat.
    if (o.hair === 'bob') put(head, hairMat, hairGeometry([0.82, 2.3, 2.42], { lift: 0.15, locks: 13, sweep: 0.9 }));
    else put(head, hairMat, hairGeometry([hatted ? 0.6 : 0.88, 1.62, 2.12], { lift: hatted ? 0.02 : 0.07 }));
  }
  if (o.beard > 0) {
    const shape = { jaw: o.jaw, width: 0.98, age: o.age };
    const at = (turn, points) => {
      const a = Math.abs(turn);
      const i = points.findIndex(([x]) => x >= a);
      if (i <= 0) return points[i === 0 ? 0 : points.length - 1][1];
      const [[x0, y0], [x1, y1]] = [points[i - 1], points[i]];
      const t = (a - x0) / (x1 - x0);
      return y0 + (y1 - y0) * t * t * (3 - 2 * t);
    };
    // Up the jaw to the ears, round under the mouth, and down past the chin by however long he has let it go.
    put(head, hairMat, whiskers(shape, 1.62, 0.007 + o.beard * 0.011, (turn) => [at(turn, [[0, -0.6], [0.3, -0.58], [0.5, -0.36], [0.85, -0.3], [1.25, -0.12], [1.62, 0.12]]), at(turn, [[0, -0.985], [0.7, -0.97], [1.62, -0.55]])]));
    put(head, hairMat, whiskers(shape, 0.56, 0.0055 + o.beard * 0.004, (turn) => [at(turn, [[0, -0.285], [0.12, -0.27], [0.56, -0.42]]), at(turn, [[0, -0.375], [0.12, -0.4], [0.56, -0.55]])]));
  }
  if (o.hat === 'beanie') {
    const knit = material('knit', { color: o.hatColor, rim: 1.1 });
    put(head, knit, ...cap([0.095, 0.142, 0.112], 1.42, 0.012, -0.007, -0.16));
    const roll = new THREE.TorusGeometry(0.093, 0.0165, 14, 36);
    roll.rotateX(Math.PI / 2);
    roll.scale(1, 1.5, 1.16);
    put(head, knit, roll, 0, 0.046, -0.006, [-0.16, 0, 0]);
  } else if (o.hat === 'cap') {
    const twill = material('cloth', { color: o.hatColor, rim: 1.1 });
    put(head, twill, ...cap([0.093, 0.126, 0.11], 1.46, 0.016, -0.004, -0.1));
    // Curved down at the sides, from years of the same two hands.
    const brim = new THREE.CylinderGeometry(0.086, 0.09, 0.009, 30, 1, false, -Math.PI / 2, Math.PI);
    const bp = brim.attributes.position;
    for (let i = 0; i < bp.count; i++) bp.setY(i, bp.getY(i) - (bp.getX(i) / 0.09) ** 2 * 0.02);
    brim.scale(0.95, 1, 1.15);
    brim.computeVertexNormals();
    put(head, twill, shellGeometry([[0, 0.0945, 0.1125], [0.022, 0.0935, 0.111]], { steps: 1 }), 0, 0.034, -0.004, [-0.1, 0, 0]); // band
    put(head, twill, new THREE.SphereGeometry(0.008, 10, 8), 0, 0.142, -0.016);
    put(head, material('cloth', { color: o.hatColor }), brim, 0, 0.045, 0.072, [0.14, 0, 0]);
  } else if (o.hat === 'hood') {
    put(head, cloth, shellGeometry([[-0.15, 0.11, 0.1, -0.02], [-0.06, 0.112, 0.118, -0.016], [0.05, 0.112, 0.122, -0.012], [0.11, 0.09, 0.1, -0.014], [0.145, 0.04, 0.05, -0.018], [0.152, 0.002, 0.002, -0.02]], { open: 1.75 }));
    if (o.beanieUnder !== false) put(head, material('knit', { color: o.hatColor }), ...cap([0.09, 0.132, 0.104], 1.2, 0.01, -0.004, -0.05));
  }
  if (has('glasses')) {
    const wire = plain(0xb9b2a0, { metalness: 0.8, roughness: 0.25 });
    for (const s of [-1, 1]) {
      put(head, wire, new THREE.TorusGeometry(0.0195, 0.0016, 6, 18), s * 0.026, 0.009, 0.084, [0, s * 0.16, 0]);
      put(head, wire, new THREE.CylinderGeometry(0.0013, 0.0013, 0.085, 4), s * 0.063, 0.012, 0.042, [Math.PI / 2, 0, s * 0.42]);
      const lens = new THREE.Mesh(new THREE.CircleGeometry(0.0185, 16), new THREE.MeshStandardMaterial({ color: 0xc8dcec, transparent: true, opacity: 0.24, roughness: 0.05, metalness: 0.4 }));
      lens.position.set(s * 0.026, 0.009, 0.0835);
      lens.rotation.y = s * 0.16;
      head.add(lens);
    }
    put(head, wire, new THREE.CylinderGeometry(0.0013, 0.0013, 0.014, 4), 0, 0.012, 0.088, [0, 0, Math.PI / 2]);
  }

  // Hand props. Facing +z, the right hand is on the -x side: index 0.
  const right = arms[0].hand;
  const left = arms[1].hand;
  // Things that can be knocked out of a hand hang on their own group, so they can be let go of.
  const held = [];
  const hold = (hand, ...parts) => {
    const g = new THREE.Group();
    for (const [mat, geometry, at, turn] of parts) {
      const m = new THREE.Mesh(geometry, mat);
      m.position.set(...at);
      m.rotation.x = turn;
      g.add(m);
    }
    hand.add(g);
    held.push(g);
  };
  if (has('bettingSlip')) {
    const slip = new THREE.PlaneGeometry(0.075, 0.14, 5, 7);
    const p = slip.attributes.position;
    for (let i = 0; i < p.count; i++) p.setZ(i, Math.sin(i * 2.3) * 0.009 + Math.cos(i * 0.9) * 0.006);
    slip.computeVertexNormals();
    put(right, material('paper', { side: THREE.DoubleSide }), slip, 0, -0.12, 0.05, [-0.5, 0.35, 0.1]);
  }
  if (has('clipboard')) {
    put(left, material('wood_dark'), new THREE.BoxGeometry(0.23, 0.31, 0.022), -0.1, -0.06, 0.06, [0.35, 0, -0.1]);
    put(left, material('paper'), new THREE.BoxGeometry(0.2, 0.27, 0.008), -0.1, -0.056, 0.077, [0.35, 0, -0.1]);
    put(left, plain(0x9a9ca0, { metalness: 0.7, roughness: 0.3 }), new THREE.BoxGeometry(0.09, 0.024, 0.022), -0.09, 0.08, 0.126, [0.35, 0, -0.1]);
  }
  if (has('flashlight')) {
    const black = plain(0x1b1c20, { metalness: 0.5, roughness: 0.4 });
    hold(left, [black, new THREE.CylinderGeometry(0.02, 0.02, 0.2, 10), [0, -0.06, 0.07], Math.PI / 2], [black, new THREE.CylinderGeometry(0.034, 0.022, 0.05, 12), [0, -0.06, 0.18], Math.PI / 2]);
  }
  if (has('pistol')) {
    const steel = plain(0x1c1d22, { metalness: 0.6, roughness: 0.35 });
    hold(right, [steel, new THREE.BoxGeometry(0.026, 0.17, 0.032), [0, -0.13, 0.05], 0], [steel, new THREE.BoxGeometry(0.026, 0.045, 0.09), [0, -0.05, 0.02], 0.2]);
  }
  if (has('shotgun')) {
    const steel = plain(0x24262b, { metalness: 0.65, roughness: 0.32 });
    const g = new THREE.Group();
    for (const dx of [-0.014, 0.014]) {
      const barrel = new THREE.Mesh(new THREE.CylinderGeometry(0.0135, 0.0135, 0.56, 10), steel);
      barrel.rotation.x = Math.PI / 2;
      barrel.position.set(dx, 0, 0.4);
      g.add(barrel);
    }
    const stock = new THREE.Mesh(new THREE.BoxGeometry(0.045, 0.085, 0.3), material('walnut'));
    stock.position.set(0, -0.04, -0.14);
    stock.rotation.x = 0.16;
    const fore = new THREE.Mesh(new THREE.BoxGeometry(0.05, 0.04, 0.22), material('walnut'));
    fore.position.set(0, -0.03, 0.27);
    const breech = new THREE.Mesh(new THREE.BoxGeometry(0.046, 0.062, 0.13), steel);
    breech.position.set(0, -0.01, 0.07);
    g.add(stock, fore, breech);
    // Held across the body: pointing forward once the arm is raised level.
    g.position.set(-0.02, -0.06, 0.02);
    g.rotation.x = Math.PI / 2;
    right.add(g);
  }
  if (has('bag')) put(right, material('paper', { color: 0xb08a5c }), new THREE.BoxGeometry(0.13, 0.27, 0.1), 0, -0.24, 0.02);

  for (const g of joints) {
    g.userData.batch.build(g);
    delete g.userData.batch;
  }

  const shadow = new THREE.Mesh(
    new THREE.PlaneGeometry(1.15, 1.15),
    new THREE.MeshBasicMaterial({ map: spriteTexture('blob'), color: 0x000000, transparent: true, opacity: 0.72, depthWrite: false, polygonOffset: true, polygonOffsetFactor: -3 }),
  );
  shadow.rotation.x = -Math.PI / 2;
  shadow.position.y = 0.03;
  shadow.userData.blob = shadow.material.opacity;
  root.add(shadow);

  return {
    root, hips, chest, hem, neck, head, arms, legs, shadow, held, options: o,
    drape: { uniform: drape.value, x: 0, z: 0, vx: 0, vz: 0, last: null },
    phase: 0, swing: 0, time: Math.random() * 20, look: { yaw: 0, pitch: 0 }, flinch: 0, fall: 0,
    base: { lean: 0, hunch: 0, hips: 0 },
  };
}

/** The named cast. */
export const CAST = {
  howard: { outfit: 'trench', coat: 0x5a4a34, shirt: 0xb8b0a0, pants: 0x2a2a30, pantsFabric: 'cloth', build: 1.05, height: 1.03, hair: 'short', hairColor: 0x6a655e, brow: [84, 78, 72], age: 0.85, stubble: 0.85 },
  walt: { outfit: 'workcoat', scarf: 0x6b7a4a, coat: 0x7c6238, pants: 0x3a3d46, hat: 'cap', hatColor: 0x37503a, build: 1.18, hairColor: 0x8a8580, brow: [128, 122, 116], beard: 0.5, age: 0.9, stubble: 0.4 },
  denny: { outfit: 'parka', coat: 0x35506e, hat: 'beanie', hatColor: 0x8d332a, skin: [206, 160, 134], age: 0.7, stubble: 0.7 },
  customer: { outfit: 'hoodie', coat: 0x574c42, pants: 0x38352f, hat: 'hood', hatColor: 0x3a3632, extras: ['bag'], stubble: 0.8 },
  lookout: { outfit: 'parka', coat: 0x3d4a3a, hat: 'hood', hatColor: 0x24291f, build: 1.1, extras: ['flashlight'], stubble: 0.8 },
  jess: { outfit: 'trench', coat: 0x23262e, shirt: 0x8d8a80, pants: 0x1c1e24, pantsFabric: 'cloth', build: 0.88, height: 0.96, jaw: 0.84, hair: 'bob', hairColor: 0x6b3320, brow: [84, 44, 30], skin: [212, 166, 142], stubble: 0, age: 0.35, lips: 0.55, eyes: '#3f5a4c', extras: ['holster', 'bettingSlip'] },
  miles: { outfit: 'parka', coat: 0xa06a2c, pants: 0x4a4436, build: 0.94, height: 0.97, jaw: 0.88, hair: 'short', hairColor: 0x2a1d16, skin: [168, 118, 88], brow: [36, 26, 22], stubble: 0.05, age: 0.1, extras: ['glasses', 'clipboard'] },
  earl: { outfit: 'workcoat', scarf: 0x8a4a34, coat: 0x4a4038, pants: 0x35333a, hat: 'cap', hatColor: 0x6d5a34, build: 1.1, hairColor: 0xa39d94, brow: [150, 142, 132], beard: 0.8, age: 1, stubble: 0.3 },
  gus: { outfit: 'flannel', coat: 0x9a3a30, shirt: 0xb6ae9c, pants: 0x3c4454, hat: 'beanie', hatColor: 0x2f3b34, skin: [150, 104, 78], brow: [40, 32, 28], age: 0.8, stubble: 0.5 },
  dale: { outfit: 'workcoat', coat: 0xb07424, pants: 0x34363c, hat: 'cap', hatColor: 0x20242a, build: 1.24, beard: 0.7, hairColor: 0x5a3820, brow: [92, 58, 36], age: 0.6, stubble: 0.6 },
  ronnie: { outfit: 'hoodie', coat: 0x46525c, pants: 0x2c3038, hat: 'beanie', hatColor: 0xb0812c, build: 0.94, age: 0.45, stubble: 0.7 },
  luther: { outfit: 'workcoat', coat: 0x2f3f58, pants: 0x23262e, hat: 'cap', hatColor: 0x1f2b40, build: 1.12, hairColor: 0xb8b2a8, skin: [118, 80, 60], brow: [150, 144, 136], beard: 0.35, age: 0.85, stubble: 0.3, extras: ['clipboard'] },
  mercer: { outfit: 'flannel', coat: 0x6a5232, shirt: 0xc2b89c, pants: 0x3a3630, pantsFabric: 'cloth', build: 0.96, height: 1.02, hair: 'short', hairColor: 0x3a281c, brow: [58, 42, 30], age: 0.35, stubble: 0.45, extras: ['glasses'] },
  halvorsen: { outfit: 'parka', coat: 0x26304a, pants: 0x1c2030, hat: 'cap', hatColor: 0x1a2136, build: 1.14, hairColor: 0xb08a50, brow: [168, 132, 84], age: 0.25, stubble: 0.35, extras: ['holster'] },
  devin: { outfit: 'flannel', scarf: 0xa3262c, coat: 0x2f6a62, shirt: 0xdcd0b4, pants: 0x2b2f3a, build: 0.95, height: 1.01, jaw: 0.92, hat: 'beanie', hatColor: 0x8a2a2c, hairColor: 0x1e1512, skin: [184, 130, 96], brow: [30, 22, 18], age: 0.05, stubble: 0.3, eyes: '#4a3020' },
  kowalczyk: { outfit: 'workcoat', coat: 0x4b5a50, pants: 0x33363c, hat: 'cap', hatColor: 0x2b2a26, build: 1.14, height: 0.98, hairColor: 0xc4bfb4, brow: [168, 162, 152], beard: 0.95, age: 1, stubble: 0.2, gloves: 0x5a4630 },
  harlan: { outfit: 'trench', scarf: 0xe4dcc6, coat: 0x6b1f2c, shirt: 0xe4dcc6, pants: 0x241c20, pantsFabric: 'cloth', gloves: 0xe6dcc0, build: 0.98, height: 1.05, jaw: 0.95, hair: 'short', hairColor: 0x1c1816, brow: [44, 36, 32], age: 0.6, stubble: 0 },
  transit: { outfit: 'parka', coat: 0x2c3440, pants: 0x20232a, hat: 'beanie', hatColor: 0x16181d, build: 1.08, extras: ['flashlight', 'pistol'], stubble: 0.7, age: 0.5 },
  yardguard: { outfit: 'hoodie', coat: 0x5a3f2a, pants: 0x2c2c30, hat: 'hood', hatColor: 0x1d1a18, build: 1.12, extras: ['flashlight', 'pistol'], stubble: 0.9, age: 0.6 },
  sal: { outfit: 'trench', coat: 0x4c3a2a, shirt: 0xa39a86, pants: 0x25242a, pantsFabric: 'cloth', build: 1.44, height: 1.09, jaw: 1.3, hair: 'short', hairColor: 0x55504c, brow: [66, 58, 54], age: 1, stubble: 0.9, scar: true, extras: ['shotgun'] },
};

export function castMember(name, extra = {}) {
  return createHumanoidCharacter({ ...CAST[name], ...extra });
}

// ---------------------------------------------------------------- motion ----

const ease = (v, target, rate, dt) => v + (target - v) * Math.min(1, dt * rate);

/** Coat hems and scarf ends: dragged by where the body goes, sprung back by their own weight. */
function drag(rig, dt) {
  const d = rig.drape;
  const { x, z } = rig.root.position;
  d.last ??= { x, z };
  const [mx, mz] = dt > 0 ? [(x - d.last.x) / dt, (z - d.last.z) / dt] : [0, 0];
  d.last = { x, z };
  const fast = Math.hypot(mx, mz);
  const real = fast < 12; // farther than that in a frame and he was put there
  const { y: yaw } = rig.root.rotation;
  const side = real ? mx * Math.cos(yaw) - mz * Math.sin(yaw) : 0;
  const ahead = real ? mx * Math.sin(yaw) + mz * Math.cos(yaw) : 0;
  for (const [k, v, goal] of [['x', 'vx', clamp(-side * 0.06, -0.14, 0.14)], ['z', 'vz', clamp(-ahead * 0.06, -0.2, 0.14)]]) {
    d[v] += ((goal - d[k]) * 70 - d[v] * 7) * Math.min(dt, 0.05);
    d[k] = clamp(d[k] + d[v] * Math.min(dt, 0.05), -0.24, 0.24);
  }
  const swing = Math.sin(rig.time * 0.9) * 0.006;
  d.uniform.set(d.x + swing, 0.004 + Math.min(0.02, (real ? fast : 0) * 0.007), d.z, rig.time);
}

/** Rest pose with breathing and a slow shift of weight. Call first; other poses layer on top. */
export function poseIdle(rig, dt) {
  rig.time += dt;
  drag(rig, dt);
  const t = rig.time;
  const { lean, hunch } = rig.base;
  const breath = Math.sin(t * 1.55);
  const shift = Math.sin(t * 0.31) * 0.6 + Math.sin(t * 0.17 + 2) * 0.4;
  rig.chest.scale.set(1 + breath * 0.008, 1 + breath * 0.004, 1 + breath * 0.02);
  rig.hips.position.set(shift * 0.022 + lean * 0.05, JOINTS.hip - Math.abs(shift) * 0.006, 0);
  rig.hips.rotation.set(0, 0, -shift * 0.035 - lean * 0.1);
  rig.chest.rotation.set(hunch * 0.3 + breath * 0.006, 0, shift * 0.045 + lean * 0.05);
  rig.neck.rotation.x = -hunch * 0.12;
  rig.hem.rotation.set(0, 0, shift * 0.02);
  const S = [-1, 1];
  rig.legs.forEach((l, i) => {
    // The free leg bends while the other carries the weight.
    const free = Math.max(0, -S[i] * shift);
    l.hip.rotation.set(-0.05 - free * 0.14, 0, S[i] * 0.045 + shift * 0.035 + lean * 0.1);
    l.knee.rotation.x = 0.08 + free * 0.26;
    l.ankle.rotation.set(-0.03 - free * 0.12, S[i] * 0.16, -S[i] * 0.045 - shift * 0.02);
  });
  rig.arms.forEach((a, i) => {
    a.shoulder.rotation.set(0.04 + breath * 0.012 - hunch * 0.12, 0, S[i] * (0.13 + breath * 0.008));
    a.elbow.rotation.set(-0.24 - hunch * 0.2, 0, 0);
    a.hand.rotation.set(0, 0, 0);
  });
}

/** Two-joint walk layered over the idle, driven by meters actually moved. */
export function poseWalk(rig, moved, dt) {
  const speed = dt > 0 ? moved / dt : 0;
  rig.swing = ease(rig.swing, speed > 0.1 ? 1 : 0, 9, dt);
  if (rig.swing < 0.01) return;
  const run = clamp((speed - 1.6) / 3, 0, 1);
  rig.phase += moved * (4.3 - run * 1.6);
  const k = rig.swing;
  const stride = (0.46 + run * 0.32) * k;
  rig.legs.forEach((l, i) => {
    const p = rig.phase + i * Math.PI;
    const s = Math.sin(p);
    l.hip.rotation.x = l.hip.rotation.x * (1 - k) - s * stride - run * 0.14 * k;
    // The knee folds as the leg swings through, and gives slightly on contact.
    const lift = Math.max(0, Math.cos(p)) ** 1.4;
    l.knee.rotation.x = l.knee.rotation.x * (1 - k) + (0.1 + lift * (0.95 + run * 0.6) + Math.max(0, s) * 0.12) * k;
    l.ankle.rotation.x = l.ankle.rotation.x * (1 - k) + (-0.05 - lift * 0.1 + Math.max(0, -s) * 0.28) * k;
  });
  rig.arms.forEach((a, i) => {
    const s = Math.sin(rig.phase + i * Math.PI);
    a.shoulder.rotation.x += (s * (0.4 + run * 0.35) - 0.04) * k;
    a.elbow.rotation.x -= (0.16 + run * 0.8 + Math.max(0, -s) * 0.34) * k;
  });
  rig.hips.position.y -= Math.abs(Math.sin(rig.phase)) * 0.022 * k;
  rig.hips.rotation.y = Math.sin(rig.phase) * 0.1 * k;
  rig.chest.rotation.y = -Math.sin(rig.phase) * 0.16 * k;
  rig.chest.rotation.x += (0.03 + run * 0.16) * k;
  rig.hem.rotation.x = Math.cos(rig.phase * 2) * 0.05 * k + run * 0.12 * k;
}

/** Turn the head, then the chest, toward a world point. `amount` 0..1. */
export function poseLook(rig, target, amount, dt) {
  let yaw = Math.sin(rig.time * 0.37) * 0.22 + Math.sin(rig.time * 0.91) * 0.06;
  let pitch = Math.sin(rig.time * 0.53) * 0.04;
  if (target && amount > 0) {
    const { x, y, z } = rig.root.position;
    let d = Math.atan2(target[0] - x, target[2] - z) - rig.root.rotation.y;
    d = Math.atan2(Math.sin(d), Math.cos(d));
    // Nobody is an owl: past the shoulder, give up and look away again.
    const fade = amount * (1 - clamp((Math.abs(d) - 1.5) / 0.5, 0, 1));
    yaw += (clamp(d, -1.25, 1.25) - yaw) * fade;
    pitch += (clamp(-Math.atan2(target[1] - y - 1.62 * rig.root.scale.y, Math.hypot(target[0] - x, target[2] - z)), -0.6, 0.6) - pitch) * fade;
  }
  rig.look.yaw = ease(rig.look.yaw, yaw, 4.5, dt);
  rig.look.pitch = ease(rig.look.pitch, pitch, 5, dt);
  rig.head.rotation.set(rig.look.pitch - rig.base.hunch * 0.12, rig.look.yaw * 0.72, 0);
  rig.chest.rotation.y += rig.look.yaw * 0.24;
}

/** Talking with the hands. style: 'point' jabs, 'shrug' opens both palms, 'small' barely moves. */
export function poseTalk(rig, on, style, dt) {
  rig.talk = ease(rig.talk ?? 0, on ? 1 : 0, 6, dt);
  const k = rig.talk;
  if (k < 0.01) return;
  const t = rig.time;
  rig.head.rotation.x += Math.sin(t * 8.3) * 0.045 * k;
  rig.head.rotation.z = Math.sin(t * 2.1) * 0.06 * k;
  const [r, l] = rig.arms;
  if (style === 'point') {
    const jab = Math.max(0, Math.sin(t * 5.2));
    r.shoulder.rotation.x -= (0.62 + jab * 0.24) * k;
    r.elbow.rotation.x -= (0.98 - jab * 0.55) * k;
    r.shoulder.rotation.z -= 0.12 * k;
    l.elbow.rotation.x -= 0.5 * k;
  } else if (style === 'shrug') {
    const wave = Math.sin(t * 3.1);
    for (const [a, s] of [[r, -1], [l, 1]]) {
      a.shoulder.rotation.x -= (0.36 + wave * 0.12) * k;
      a.shoulder.rotation.z += s * (0.16 + wave * 0.1) * k;
      a.elbow.rotation.x -= (1.12 + wave * 0.2) * k;
      a.elbow.rotation.z += s * 0.3 * k;
    }
  } else {
    r.elbow.rotation.x -= (0.5 + Math.sin(t * 3.4) * 0.14) * k;
    r.shoulder.rotation.x -= 0.16 * k;
  }
}

/** Forearms up to a fire. */
export function poseWarmHands(rig, k = 1) {
  rig.arms.forEach((a, i) => {
    a.shoulder.rotation.x -= 0.55 * k;
    a.elbow.rotation.x -= (0.92 + Math.sin(rig.time * 5 + i) * 0.05) * k;
    a.hand.rotation.x = -0.7 * k;
  });
  rig.chest.rotation.x += 0.1 * k;
}

/** Arms folded around a clipboard, or hugged against the cold. */
export function poseClutch(rig) {
  const [r, l] = rig.arms;
  l.shoulder.rotation.set(-0.5, 0, -0.12);
  l.elbow.rotation.set(-1.45, 0, -0.42);
  r.shoulder.rotation.set(-0.42, 0, 0.05);
  r.elbow.rotation.set(-1.6, 0, 0.62);
}

/** A clipboard held upright against the chest, with the other hand over it: paperwork as a shield. */
export function poseShield(rig) {
  const [r, l] = rig.arms;
  l.shoulder.rotation.set(-0.2, 0, -0.1);
  l.elbow.rotation.set(-2.2, 0, -0.55);
  l.hand.rotation.x = -0.4;
  r.shoulder.rotation.set(-0.3, 0, 0.05);
  r.elbow.rotation.set(-1.9, 0, 0.75);
}

/** Shoulders and one boot against a wall, hands in his pockets. `k` 0..1. */
export function poseLean(rig, k = 1) {
  const [free, stand] = rig.legs;
  rig.hips.position.z -= 0.03 * k;
  rig.hips.position.y -= 0.02 * k;
  rig.chest.rotation.x -= 0.13 * k;
  rig.head.rotation.x += 0.1 * k;
  stand.hip.rotation.x = -0.14 * k;
  stand.knee.rotation.x = 0.06;
  free.hip.rotation.x = -0.62 * k;
  free.knee.rotation.x = 1.5 * k;
  free.ankle.rotation.x = 0.1;
  rig.arms.forEach((a, i) => {
    const s = i ? 1 : -1;
    a.shoulder.rotation.set(0.32 * k, 0, s * 0.2);
    a.elbow.rotation.set(-0.78 * k, 0, -s * 0.34 * k);
  });
}

/** One hand carries a light at chest height. */
export function poseFlashlight(rig, k = 1) {
  const l = rig.arms[1];
  l.shoulder.rotation.x += (-0.5 - l.shoulder.rotation.x) * k;
  l.elbow.rotation.x += (-1.02 - l.elbow.rotation.x) * k;
  l.hand.rotation.x = 1.52 * k;
}

/** Two-handed aim. `k` 0..1 raises the weapon; `pitch` follows the target; `kick` is recoil. */
export function poseAim(rig, k, { pitch = 0, kick = 0, long = false } = {}) {
  if (k < 0.01) return;
  const [r, l] = rig.arms;
  const mix = (joint, x, z) => {
    joint.rotation.x += (x - joint.rotation.x) * k;
    joint.rotation.z += (z - joint.rotation.z) * k;
  };
  if (long) {
    mix(r.shoulder, -0.85 - pitch - kick * 0.3, -0.12);
    mix(r.elbow, -0.72 + kick * 0.2, 0.3);
    mix(l.shoulder, -1.22 - pitch - kick * 0.4, -0.42);
    mix(l.elbow, -0.42, -0.55);
  } else {
    mix(r.shoulder, -1.42 - pitch - kick * 0.5, 0.2);
    mix(r.elbow, -0.14, 0.08);
    mix(l.shoulder, -1.3 - pitch, -0.42);
    mix(l.elbow, -0.35, -0.2);
  }
  rig.chest.rotation.x += 0.08 * k;
}

/** Damage reactions: a flinch that decays, and a fall that does not. */
export function poseHurt(rig, dt, { down = false, hit = false, stunned = 0 } = {}) {
  if (hit) rig.flinch = 1;
  rig.flinch = Math.max(0, rig.flinch - dt * 3);
  rig.fall = ease(rig.fall, down ? 1 : 0, 5, dt);
  if (rig.flinch > 0) {
    rig.chest.rotation.x -= Math.sin(rig.flinch * Math.PI) * 0.3;
    rig.chest.rotation.y += Math.sin(rig.flinch * Math.PI) * 0.35;
  }
  if (stunned > 0) {
    // Forearms over the eyes, swaying.
    const k = Math.min(1, stunned * 2);
    for (const [a, s] of [[rig.arms[0], -1], [rig.arms[1], 1]]) {
      a.shoulder.rotation.set(-1.3 * k, 0, -s * 0.3 * k);
      a.elbow.rotation.set(-1.75 * k, 0, -s * 0.5 * k);
    }
    rig.chest.rotation.x += 0.24 * k;
    rig.chest.rotation.z += Math.sin(rig.time * 5) * 0.1 * k;
  }
  if (rig.fall > 0.01) {
    const f = rig.fall;
    // Sits down hard against whatever is behind him.
    rig.hips.position.y = JOINTS.hip + (0.17 - JOINTS.hip) * f;
    rig.hips.position.z = -0.2 * f;
    rig.hips.rotation.x = -0.32 * f;
    rig.chest.rotation.x += 0.42 * f;
    rig.head.rotation.x += 0.4 * f;
    rig.legs.forEach((l, i) => {
      l.hip.rotation.x += (-1.3 - l.hip.rotation.x) * f;
      l.hip.rotation.z = (i ? 0.24 : -0.16) * f;
      l.knee.rotation.x += ((i ? 0.18 : 0.62) - l.knee.rotation.x) * f;
    });
    rig.arms.forEach((a, i) => {
      a.shoulder.rotation.x += ((i ? -0.72 : 0.3) - a.shoulder.rotation.x) * f;
      a.elbow.rotation.x += ((i ? -0.9 : -0.3) - a.elbow.rotation.x) * f;
    });
  }
}
