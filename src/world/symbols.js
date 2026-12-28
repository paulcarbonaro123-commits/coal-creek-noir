// The town's wards and the other side's marks: red cloth, rock salt, inverted lamps, brass tags, billboards.
// Everything here is drawn into the level's static batch from data/rituals.js.
import * as THREE from 'three';
import { PALETTE } from '../../data/rituals.js';
import { rng } from '../engine/random.js';
import { art, signMaterial, stencilMaterial } from '../engine/signage.js';
import { material, plain } from '../engine/textures.js';

const BRASS = { metalness: 0.4, roughness: 0.3 }; // full metal goes black with nothing to reflect
const yawOf = (n) => Math.atan2(n[0], n[1]);
const seed = (at) => Math.abs(Math.round(at[0] * 131 + at[2] * 17)) + 1;

/** A strip of red on a rail. A granny knot, so a cold hand can undo it. */
export function ribbon(b, { at, n, fade = 0.4, mirror = false }) {
  const random = rng(seed(at));
  const red = new THREE.Color(PALETTE.oxblood).lerp(new THREE.Color(0xb98884), fade * 0.75);
  const cloth = plain(red.getHex(), { roughness: 0.95, side: THREE.DoubleSide });
  b.at(at, yawOf(n), (k) => {
    if (mirror) {
      k.box(plain(0x16181c), [0, 0.05, -0.02], [0.2, 0.13, 0.05]);
      k.box(material('metal'), [0, 0.02, -0.08], [0.04, 0.04, 0.12]);
    }
    k.box(cloth, [0, 0, 0.01], [0.075, 0.075, 0.085], { rot: [0.2, 0.3, 0.5] });
    for (const s of [-1, 1]) {
      // Each tail hangs, turns, and hangs again.
      const len = 0.17 + random() * 0.1;
      const lean = s * (0.16 + random() * 0.2);
      const [x, y] = [s * 0.02 + Math.sin(lean) * len * 0.5, -0.03 - Math.cos(lean) * len * 0.5];
      k.box(cloth, [x, y, 0.045], [0.05, len, 0.005], { rot: [0.1, s * 0.3, lean] });
      const low = len * 0.8;
      k.box(cloth, [x + Math.sin(lean) * len * 0.5, y - Math.cos(lean) * len * 0.5 - low * 0.48, 0.05], [0.052, low, 0.005], { rot: [-0.12, -s * 0.5, -lean * 0.5] });
    }
  });
}

/** Rock salt poured by hand across a doorway: heavy at the start, thin at the end. */
export function saltLine(b, { at, axis = 'x', len }) {
  const random = rng(seed(at));
  const salt = plain(0xf1f0ea, { roughness: 0.9 });
  const [x, y, z] = at;
  const put = (along, across, size, h) => b.box(salt, axis === 'x' ? [x + along, y + h / 2, z + across] : [x + across, y + h / 2, z + along], size, { rot: [0, random() * 0.5 - 0.25, 0] });
  const n = Math.round(len / 0.09);
  for (let i = 0; i < n; i++) {
    const k = i / n;
    const wide = 0.075 - k * 0.03 + random() * 0.025;
    put((k - 0.5) * len, Math.sin(k * 5) * 0.02 + (random() - 0.5) * 0.02, axis === 'x' ? [0.12, 0.022, wide] : [wide, 0.022, 0.12], 0.022);
  }
  for (let i = 0; i < n * 2; i++) put((random() - 0.5) * len, (random() - 0.5) * 0.3, [0.014, 0.012, 0.014], 0.012);
}

/** Upside down, the lamp means the air is not safe. The nails pass for survey marks. */
export function stencil(b, { at, n, size }) {
  b.at(at, yawOf(n), (k) => {
    k.box(stencilMaterial(), [0, 0, 0.004], [size, size, 0.004], { fit: true });
    const brass = plain(0xd0a544, BRASS);
    for (const [x, y] of [[0, 0.09], [-0.09, -0.06], [0.09, -0.06]]) k.cylinder(brass, [size * 0.52 + x, y, 0.012], 0.02, 0.024, 0.02, 12, { rot: [Math.PI / 2, 0, 0] });
  });
}

/** Hook board. An empty hook is somebody home. */
export function tagBoard(b, { at, n, w, h, hooks: [cols, rows], brass = [], old = [] }) {
  b.at(at, yawOf(n), (k) => {
    const wood = material('wood_dark');
    k.box(material('wood'), [0, 0, 0.02], [w, h, 0.04]);
    for (const s of [-1, 1]) {
      k.box(wood, [(s * w) / 2, 0, 0.035], [0.07, h + 0.07, 0.07]);
      k.box(wood, [0, (s * h) / 2, 0.035], [w + 0.07, 0.07, 0.07]);
    }
    k.box(signMaterial(['COAL CREEK CO.  No. 9  CHECK IN'], 'cream', 9), [0, h / 2 - 0.11, 0.045], [w - 0.14, 0.13, 0.01], { fit: true });
    const step = [(w - 0.2) / cols, (h - 0.3) / rows];
    for (let i = 0; i < cols * rows; i++) {
      const x = -w / 2 + 0.1 + step[0] * ((i % cols) + 0.5);
      const y = h / 2 - 0.26 - step[1] * Math.floor(i / cols);
      k.box(material('metal'), [x, y, 0.065], [0.012, 0.012, 0.05]);
      k.box(material('metal'), [x, y + 0.014, 0.088], [0.012, 0.035, 0.01]);
      k.box(plain(0xcfc7ae), [x, y + 0.055, 0.042], [0.06, 0.022, 0.004]);
      const tag = brass.includes(i) ? plain(0xffd45e, BRASS) : old.includes(i) ? plain(PALETTE.verdigris, { metalness: 0.35, roughness: 0.7 }) : null;
      if (!tag) continue;
      k.cylinder(tag, [x, y - 0.052, 0.08], 0.045, 0.045, 0.008, 22, { rot: [Math.PI / 2 + 0.08, 0, 0] });
      k.cylinder(plain(0x241d10), [x, y - 0.022, 0.0855], 0.007, 0.007, 0.004, 8, { rot: [Math.PI / 2, 0, 0] });
    }
  });
}

/** Municipal optimism on steel legs. */
export function billboard(b, { at, n, w, h, legs }) {
  b.at(at, yawOf(n), (k) => {
    const rust = material('rust');
    const green = material('painted_steel', { color: PALETTE.verdigris });
    k.box(plain(0x1a1c1f), [0, 0, 0], [w, h, 0.1]);
    k.box(art('charter', { lit: 0.22 }), [0, 0, 0.06], [w - 0.24, h - 0.24, 0.02], { fit: true });
    for (const s of [-1, 1]) {
      k.box(green, [(s * w) / 2, 0, 0.03], [0.14, h + 0.14, 0.2]);
      k.box(green, [0, (s * h) / 2, 0.03], [w + 0.14, 0.14, 0.2]);
      const x = s * w * 0.36;
      k.box(rust, [x, -legs / 2, -0.12], [0.14, h + legs, 0.14]);
      const run = Math.hypot(legs + h * 0.4, 1.5);
      k.box(rust, [x, -h / 2 - legs / 2 + h * 0.2, -0.85], [0.09, run, 0.09], { rot: [Math.atan2(1.5, legs + h * 0.4), 0, 0] });
      // Lamp arms. The bulbs went first.
      k.box(rust, [x * 0.7, -h / 2 - 0.1, 0.4], [0.05, 0.05, 0.8]);
      k.cylinder(material('metal'), [x * 0.7, -h / 2 - 0.02, 0.8], 0.05, 0.15, 0.16, 14);
    }
    k.box(rust, [0, -h / 2 - 0.22, 0.32], [w, 0.05, 0.5]);
    k.box(material('snow'), [0, h / 2 + 0.11, 0.02], [w + 0.1, 0.1, 0.24]);
  });
}
