// Cars, trucks, a coach and rolling stock, cut from side profiles rather than stacked boxes.
import { PALETTE } from '../../data/rituals.js';
import { material, plain } from '../engine/textures.js';
import { art, signMaterial } from '../engine/signage.js';

const glass = () => material('glass_dark', { metalness: 0.35 });
const rubber = () => plain(0x16161a, { roughness: 0.95 });

function wheel(b, x, y, z, r = 0.33) {
  const rot = [Math.PI / 2, 0, 0];
  b.cylinder(rubber(), [x, y, z], r, r, 0.21, 16, { rot });
  b.cylinder(material('metal'), [x, y, z], r * 0.56, r * 0.56, 0.225, 12, { rot });
}

const BODY = {
  // [x, y] outline, nose at +x. The dip over each axle is the wheel arch.
  sedan: [
    [-2.2, 0.36], [-1.82, 0.32], [-1.72, 0.58], [-1.48, 0.7], [-1.2, 0.7], [-0.96, 0.58], [-0.88, 0.28], [0.9, 0.28], [1, 0.58], [1.22, 0.7], [1.5, 0.7],
    [1.74, 0.58], [1.84, 0.32], [2.22, 0.38], [2.24, 0.66], [2.1, 0.78], [1.05, 0.92], [-1.4, 0.94], [-2.16, 0.86], [-2.24, 0.6],
  ],
  cabin: [[-1.52, 0.92], [-1.02, 1.4], [0.22, 1.42], [1.06, 0.9]],
  roof: [[-1.06, 1.385], [-0.98, 1.44], [0.18, 1.46], [0.28, 1.4]],
};

/** Four-door from the wrong end of the eighties. x is the long axis. */
export function sedan(b, { x, y = 0, z, yaw = 0, color = 0x4a4f55, wreck = false, wheels = true, snow = true, lit = false }) {
  b.at([x, y, z], yaw, () => {
    const paint = material('car_paint', { color });
    const drop = wreck ? -0.18 : 0;
    b.profile(paint, [0, drop, 0], BODY.sedan, 1.74, { bevel: 0.07 });
    b.profile(wreck ? plain(0x0b0c0f) : glass(), [0, drop, 0], BODY.cabin, 1.46, { bevel: 0.1 });
    b.profile(paint, [0, drop, 0], BODY.roof, 1.38, { bevel: 0.03 });
    for (const s of [-1, 1]) {
      // Pillars, handles, trim.
      b.box(paint, [-0.36, 1.16 + drop, s * 0.7], [0.07, 0.5, 0.05]);
      b.box(paint, [0.64, 1.15 + drop, s * 0.7], [0.05, 0.62, 0.05], { rot: [0, 0, 1.02] });
      b.box(plain(0x1b1b1d), [0, 0.6 + drop, s * 0.875], [3.9, 0.07, 0.02]);
      for (const dx of [-0.62, 0.36]) b.box(material('metal'), [dx, 0.8 + drop, s * 0.88], [0.16, 0.03, 0.03]);
      b.box(plain(lit ? 0xfff0c8 : 0x8d8f8c, lit ? { emissive: 0xffe2a0, emissiveIntensity: 2 } : { roughness: 0.2 }), [2.23, 0.6 + drop, s * 0.6], [0.05, 0.15, 0.32]);
      b.box(plain(0x6d1512, lit ? { emissive: 0xff2010, emissiveIntensity: 1 } : { roughness: 0.3 }), [-2.23, 0.68 + drop, s * 0.62], [0.05, 0.14, 0.34]);
    }
    for (const dx of [2.27, -2.27]) b.box(material('metal'), [dx, 0.44 + drop, 0], [0.12, 0.13, 1.72]);
    b.box(plain(0x121214), [2.24, 0.62 + drop, 0], [0.04, 0.14, 0.78]);
    b.box(plain(0xc7c2a8), [-2.3, 0.56 + drop, 0], [0.02, 0.14, 0.32]);
    if (wheels) for (const dx of [-1.34, 1.36]) for (const s of [-1, 1]) wheel(b, dx, 0.33, s * 0.8);
    else if (y < 0.1) for (const dx of [-1.34, 1.36]) for (const s of [-1, 1]) b.box(material('concrete'), [dx, 0.08, s * 0.55], [0.4, 0.16, 0.24]);
    if (snow) {
      b.box(material('snow'), [-0.4, 1.49 + drop, 0], [1.2, 0.08, 1.24]);
      b.box(material('snow'), [1.6, 0.89 + drop, 0], [0.95, 0.06, 1.4], { rot: [0, 0, -0.12] });
      b.box(material('snow'), [-1.8, 0.95 + drop, 0], [0.55, 0.06, 1.4]);
    }
  });
}

/** Pickup; with `tow`, it carries a boom and a light bar. */
export function pickup(b, { x, z, yaw = 0, color = 0x5a4a3c, tow = false, flat = false }) {
  b.at([x, 0, z], yaw, () => {
    const paint = material('car_paint', { color });
    const s0 = flat ? -0.14 : 0;
    b.profile(paint, [0, s0, 0], [
      [-2.6, 0.5], [-1.95, 0.46], [-1.85, 0.74], [-1.6, 0.86], [-1.34, 0.86], [-1.1, 0.74], [-1, 0.42], [1.14, 0.42], [1.26, 0.74], [1.5, 0.86], [1.76, 0.86], [2.02, 0.74], [2.12, 0.46],
      [2.56, 0.52], [2.6, 0.98], [1.2, 1.1], [-0.3, 1.1], [-0.3, 0.8], [-2.62, 0.8],
    ], 1.86, { bevel: 0.06 });
    b.profile(glass(), [0, s0, 0], [[-0.28, 1.08], [-0.2, 1.72], [0.66, 1.74], [1.22, 1.08]], 1.62, { bevel: 0.08 });
    b.profile(paint, [0, s0, 0], [[-0.24, 1.7], [-0.16, 1.8], [0.62, 1.82], [0.74, 1.72]], 1.56, { bevel: 0.03 });
    for (const s of [-1, 1]) {
      b.box(paint, [-1.45, 1.0 + s0, s * 0.88], [2.3, 0.44, 0.08]);
      b.box(paint, [0.96, 1.4 + s0, s * 0.8], [0.06, 0.84, 0.06], { rot: [0, 0, 0.7] });
      b.box(plain(0x8d8f8c, { roughness: 0.2 }), [2.6, 0.78 + s0, s * 0.68], [0.05, 0.2, 0.24]);
      for (const dx of [-1.47, 1.64]) wheel(b, dx, 0.38 + s0 * 0.6, s * 0.84, 0.38);
    }
    b.box(paint, [-2.58, 1.0 + s0, 0], [0.07, 0.44, 1.7]);
    b.box(material('metal'), [2.66, 0.54 + s0, 0], [0.13, 0.17, 1.84]);
    if (tow) {
      const steel = material('hazard');
      b.box(steel, [-1.5, 1.62, 0], [2.5, 0.13, 0.13], { rot: [0, 0, -0.5], scale: 0.7 });
      b.box(material('metal'), [-0.7, 1.4, 0], [0.12, 1.3, 0.5]);
      b.box(plain(0x121214), [-2.55, 1.5, 0], [0.03, 1.1, 0.03]);
      b.box(material('metal'), [-2.55, 0.92, 0], [0.16, 0.12, 0.6]);
      b.box(plain(0xc87818, { emissive: 0xff8a10, emissiveIntensity: 0.7 }), [0.2, 1.89, 0], [0.22, 0.12, 1.2]);
    } else b.box(material('snow'), [-1.45, 0.88 + s0, 0], [2.1, 0.12, 1.6]);
    b.box(material('snow'), [1.9, 1.09 + s0, 0], [1, 0.06, 1.5], { rot: [0, 0, -0.08] });
  });
}

/** Panel van in municipal white. */
export function van(b, { x, z, yaw = 0, color = 0xb9b9b0, label = true }) {
  b.at([x, 0, z], yaw, () => {
    const paint = material('car_paint', { color });
    b.profile(paint, [0, 0, 0], [
      [-2.5, 0.42], [-1.9, 0.4], [-1.8, 0.7], [-1.55, 0.8], [-1.3, 0.8], [-1.06, 0.7], [-0.96, 0.36], [1.2, 0.36], [1.3, 0.7], [1.54, 0.8], [1.8, 0.8], [2.04, 0.7], [2.14, 0.42],
      [2.52, 0.48], [2.55, 1.0], [2.2, 1.18], [1.5, 2.06], [1.3, 2.14], [-2.4, 2.14], [-2.52, 2.02],
    ], 1.92, { bevel: 0.08 });
    b.profile(glass(), [0, 0, 0], [[1.36, 1.22], [1.4, 1.94], [1.55, 1.94], [2.12, 1.24]], 1.95, { bevel: 0.02 });
    for (const s of [-1, 1]) {
      if (label) b.box(art('renewal'), [-0.7, 1.36, s * 0.968], [1.7, 1.05, 0.012], { fit: true });
      b.box(plain(0xd9d4bd, { roughness: 0.2 }), [2.54, 0.76, s * 0.7], [0.05, 0.2, 0.26]);
      for (const dx of [-1.42, 1.68]) wheel(b, dx, 0.36, s * 0.86, 0.36);
    }
    for (const dx of [2.6, -2.56]) b.box(plain(0x222226), [dx, 0.48, 0], [0.12, 0.18, 1.86]);
    b.box(material('snow'), [-0.6, 2.18, 0], [3.3, 0.09, 1.7]);
  });
}

/** Dead highway coach, 11 m, long axis x. */
export function coach(b, { x, z, yaw = 0 }) {
  b.at([x, 0, z], yaw, () => {
    const paint = material('painted_steel', { color: 0x9aa4a8 });
    b.profile(paint, [0, 0, 0], [[-5.5, 0.42], [-4.1, 0.4], [-4, 0.9], [-3, 0.9], [-2.9, 0.4], [3, 0.4], [3.1, 0.9], [4.1, 0.9], [4.2, 0.4], [5.35, 0.46], [5.5, 1.3], [5.2, 2.9], [4.9, 3.1], [-5.2, 3.1], [-5.5, 2.8]], 2.5, { bevel: 0.1 });
    b.box(material('painted_steel', { color: 0x2e4a72 }), [0, 1.25, 0], [10.8, 0.34, 2.53]);
    for (const s of [-1, 1]) {
      for (let i = 0; i < 7; i++) b.box(glass(), [-4.4 + i * 1.36, 2.12, s * 1.245], [1.16, 0.78, 0.03], { fit: true });
      for (const dx of [-3.5, 3.6]) wheel(b, dx, 0.46, s * 1.1, 0.46);
    }
    b.box(glass(), [5.38, 2.05, 0], [0.05, 1.3, 2.1], { fit: true, rot: [0, 0, 0.19] });
    b.box(material('snow'), [-0.1, 3.14, 0], [10.2, 0.14, 2.2]);
  });
}

/** A Coal Creek Transit bus, 9.6 m, long axis x, nose toward +x. `dead` is one that has been to the yard. */
export function townBus(b, { x, y = 0, z, yaw = 0, number = '17', dead = false }) {
  b.at([x, y, z], yaw, () => {
    const paint = material('painted_steel', { color: dead ? 0x8a6a2c : 0xc08a2a });
    const dark = plain(0x17171b, { roughness: 0.8 });
    b.profile(paint, [0, 0, 0], [[-4.8, 0.5], [-3.6, 0.44], [-3.5, 0.86], [-2.6, 0.86], [-2.5, 0.44], [2.3, 0.44], [2.4, 0.86], [3.3, 0.86], [3.4, 0.44], [4.7, 0.5], [4.8, 1.3], [4.66, 2.7], [4.4, 2.92], [-4.55, 2.92], [-4.8, 2.65]], 2.35, { bevel: 0.1 });
    b.box(material('painted_steel', { color: PALETTE.verdigris }), [0, 1.14, 0], [9.5, 0.22, 2.39]);
    b.box(dark, [0, 0.98, 0], [9.5, 0.05, 2.4]);
    for (const s of [-1, 1]) {
      for (let i = 0; i < 6; i++) {
        b.box(glass(), [-3.95 + i * 1.24, 1.98, s * 1.17], [1.06, 0.74, 0.03], { fit: true });
        b.box(dark, [-3.95 + i * 1.24, 1.98, s * 1.182], [1.08, 0.03, 0.02]);
      }
      b.box(signMaterial([number], 'cream', 1.4), [3.86, 0.98 + 0.42, s * 1.182], [0.42, 0.3, 0.02], { fit: true });
      for (const dx of [-3.05, 2.85]) wheel(b, dx, 0.44, s * 1.02, 0.44);
      b.box(dark, [4.9, 2.3, s * 1.2], [0.05, 0.34, 0.16]);
      b.box(plain(0xe8dcb4, { roughness: 0.2 }), [4.79, 0.82, s * 0.86], [0.05, 0.2, 0.24]);
      b.box(plain(0x7a1814, { roughness: 0.3 }), [-4.81, 0.98, s * 0.92], [0.05, 0.2, 0.2]);
    }
    // Folding door on the curb side, a windscreen, a route blind, and bumpers.
    for (const dx of [3.02, 3.42]) b.box(glass(), [dx, 1.5, 1.186], [0.36, 1.7, 0.03], { fit: true });
    b.box(glass(), [4.77, 1.92, 0], [0.05, 0.92, 2], { fit: true, rot: [0, 0, 0.07] });
    b.box(signMaterial([`${number}  COAL ST`], 'marquee', 6), [4.72, 2.62, 0], [0.04, 0.25, 1.5], { fit: true });
    for (const dx of [4.9, -4.88]) b.box(dark, [dx, 0.56, 0], [0.14, 0.22, 2.2]);
    b.box(material('snow'), [-0.1, 2.97, 0], [8.8, 0.12, 2.05]);
    if (dead) for (const [dx, w] of [[-1.4, 1.9], [1.7, 1.2]]) b.box(material('rust'), [dx, 0.74, 1.183], [w, 0.4, 0.02]);
  });
}

/** Marrow Creek police cruiser: a sedan with a light bar that has nothing to say. */
export function cruiser(b, { x, z, yaw = 0 }) {
  sedan(b, { x, z, yaw, color: 0x1c2230 });
  b.at([x, 0, z], yaw, () => {
    const white = material('painted_steel', { color: 0xd8d8d0 });
    for (const s of [-1, 1]) {
      b.box(white, [-0.1, 0.66, s * 0.905], [1.9, 0.42, 0.02]);
      b.box(signMaterial(['POLICE'], 'white', 4), [-0.1, 0.68, s * 0.918], [1.2, 0.28, 0.012], { fit: true });
      b.box(plain(s > 0 ? 0x6a1512 : 0x15306a, { roughness: 0.25 }), [-0.15, 1.52, s * 0.32], [0.2, 0.11, 0.5]);
    }
    b.box(plain(0x1a1a1e, { metalness: 0.4 }), [-0.15, 1.45, 0], [0.26, 0.05, 1.3]);
  });
}

/** Boxcar on the rails, long axis x. The `open` side has its door rolled back. */
export function boxcar(b, { x, z, color = 0x6a3428, open = 0, len = 11 }) {
  b.at([x, 0, z], 0, () => {
    const paint = material('corrugated', { color });
    const dark = material('metal');
    const y0 = 1.15;
    const h = 2.7;
    const doorway = 1.25;
    b.box(material('wood_dark'), [0, y0, 0], [len, 0.16, 2.7]);
    b.box(paint, [0, y0 + h, 0], [len + 0.1, 0.12, 2.86]);
    b.box(material('snow'), [0, y0 + h + 0.1, 0], [len - 0.2, 0.12, 2.6]);
    for (const s of [-1, 1]) {
      b.box(paint, [s * (len / 2 - 0.04), y0 + h / 2, 0], [0.08, h, 2.7]);
      const parts = s === open ? [[-len / 2, -doorway], [doorway, len / 2]] : [[-len / 2, len / 2]];
      for (const [a, c] of parts) b.box(paint, [(a + c) / 2, y0 + h / 2, s * 1.33], [c - a, h, 0.08]);
      b.box(paint, [s === open ? doorway + 1.25 : 0, y0 + h / 2, s * 1.42], [2.5, h - 0.1, 0.07], { scale: 1.2 });
      b.box(dark, [0, y0 + h - 0.05, s * 1.46], [6, 0.07, 0.06]);
      for (const dx of [-len / 2 + 1.6, len / 2 - 1.6]) {
        b.box(dark, [dx, 0.62, s * 0.86], [2, 0.3, 0.1]);
        for (const k of [-0.6, 0.6]) b.cylinder(dark, [dx + k, 0.5, s * 0.72], 0.42, 0.42, 0.12, 16, { rot: [Math.PI / 2, 0, 0] });
      }
    }
    b.box(dark, [0, 0.95, 0], [len - 1, 0.24, 0.4]);
  });
}

/** Rails, ties and a ballast shoulder along x. */
export function track(b, z, x0, x1) {
  const mid = (x0 + x1) / 2;
  const len = x1 - x0;
  b.profile(material('gravel'), [mid, 0, z], [[-1.7, 0], [-1.25, 0.09], [1.25, 0.09], [1.7, 0]], len, { bevel: 0, rot: [0, Math.PI / 2, 0], scale: 1.6 });
  for (let x = x0 + 0.4; x < x1; x += 0.72) b.box(material('wood_dark'), [x, 0.1, z], [0.26, 0.09, 2.5], { rot: [0, Math.sin(x * 7) * 0.03, 0] });
  for (const s of [-1, 1]) {
    b.box(material('metal'), [mid, 0.21, z + s * 0.72], [len, 0.05, 0.075]);
    b.box(material('rust'), [mid, 0.16, z + s * 0.72], [len, 0.08, 0.035]);
  }
}
