// Things more than one level needs: trees, light masts, trash bags, crates of luggage, machines.
import * as THREE from 'three';
import { material, plain } from '../engine/textures.js';

export function hemlock(b, x, z, h) {
  b.cylinder(material('wood_dark'), [x, 0.8, z], 0.12, 0.2, 1.8, 8);
  for (let k = 0; k < 4; k++) {
    b.cylinder(material('needles'), [x, 1.3 + h * (0.17 + k * 0.21), z], 0.02, h * (0.25 - k * 0.05), h * 0.32, 11);
    if (k > 1) b.cylinder(material('snow'), [x, 1.38 + h * (0.2 + k * 0.21), z], 0.01, h * (0.15 - k * 0.033), h * 0.2, 11);
  }
}

export function treeline(b, random, count, x0, x1, z0, z1) {
  for (let i = 0; i < count; i++) hemlock(b, x0 + random() * (x1 - x0), z0 + random() * (z1 - z0), 5 + random() * 5.5);
}

export function trashBag(b, x, y, z, s) {
  const g = new THREE.SphereGeometry(s, 12, 9);
  const v = g.attributes.position;
  for (let i = 0; i < v.count; i++) {
    const k = 1 + 0.1 * Math.sin(v.getX(i) * 31 + x) * Math.cos(v.getZ(i) * 27 + v.getY(i) * 19);
    v.setXYZ(i, v.getX(i) * k, Math.max(-s * 0.5, v.getY(i) * k * 0.95), v.getZ(i) * k);
  }
  g.computeVertexNormals();
  g.translate(x, y + s * 0.5, z);
  b.add(g, plain(0x121215, { roughness: 0.32 }));
}

export function tireStack(b, x, y, z, n) {
  for (let i = 0; i < n; i++) {
    const g = new THREE.TorusGeometry(0.29, 0.115, 10, 22);
    g.rotateX(Math.PI / 2);
    g.translate(x + Math.sin(i * 4 + x) * 0.05, y + 0.12 + i * 0.225, z + Math.cos(i * 3) * 0.04);
    b.add(g, plain(0x17171b, { roughness: 0.9 }));
  }
}

/** Tall yard mast with a pair of floodlights. Returns the fixture. */
export function floodMast(level, x, z, dir, opts = {}) {
  const b = level.batch;
  const steel = material('metal');
  const [dx, dz] = dir;
  b.cylinder(steel, [x, 4, z], 0.07, 0.13, 8, 12);
  b.cylinder(material('concrete'), [x, 0.2, z], 0.26, 0.3, 0.4, 14);
  const across = dx ? [0.08, 0.08, 1.7] : [1.7, 0.08, 0.08];
  b.box(steel, [x, 7.8, z], across);
  const at = [x + dx * 0.5, 7.35, z + dz * 0.5];
  const f = level.env.add({ pos: at, color: 0xe3ecff, intensity: 70, range: 24, decay: 1.25, stealth: 11, breakable: true, sky: 'streetlight', glow: 2.6, ...opts });
  for (const s of [-0.55, 0.55]) {
    const p = [x + dx * 0.22 + (dx ? 0 : s), 7.62, z + dz * 0.22 + (dx ? s : 0)];
    b.box(steel, p, dx ? [0.3, 0.36, 0.5] : [0.5, 0.36, 0.3], { rot: dx ? [0, 0, -dx * 0.5] : [dz * 0.5, 0, 0] });
    level.glowBox(f, [p[0] + dx * 0.15, p[1] - 0.1, p[2] + dz * 0.15], dx ? [0.06, 0.26, 0.42] : [0.42, 0.26, 0.06], 0xf4f8ff, 0x24272c);
  }
  level.env.cone(f, { radius: 4.6, height: 7, opacity: 0.13 });
  return f;
}

const CASES = [0x4a3326, 0x2f3b4a, 0x5b2c28, 0x3c4434, 0x6a5a3c, 0x2a2a2e];
/** Suitcases stacked to fill a box. */
export function luggage(b, min, max, random) {
  const [w, , d] = max.map((v, i) => v - min[i]);
  const alongX = w > d;
  const n = Math.max(1, Math.round((alongX ? w : d) / 0.7));
  for (let i = 0; i < n; i++) {
    let y = min[1];
    while (y < max[1] - 0.14) {
      const h = Math.min(max[1] - y, 0.2 + random() * 0.2);
      const k = (i + 0.5) / n;
      const c = [alongX ? min[0] + w * k : min[0] + w / 2, y + h / 2, alongX ? min[2] + d / 2 : min[2] + d * k];
      const size = alongX ? [w / n - 0.05, h - 0.02, d * (0.75 + random() * 0.22)] : [w * (0.75 + random() * 0.22), h - 0.02, d / n - 0.05];
      b.box(material('leather', { color: CASES[Math.floor(random() * CASES.length)] }), c, size, { scale: 0.8, rot: [0, (random() - 0.5) * 0.14, 0] });
      for (const s of [-0.28, 0.28]) b.box(plain(0xa08a50, { metalness: 0.6, roughness: 0.4 }), alongX ? [c[0] + s * size[0], c[1], c[2] + size[2] / 2] : [c[0] + size[0] / 2, c[1], c[2] + s * size[2]], [0.04, 0.05, 0.04]);
      y += h;
    }
  }
}

/** Slatted terminal bench, long axis x. */
export function pew(b, min, max) {
  const wood = material('wood');
  const iron = plain(0x1f2023, { metalness: 0.5, roughness: 0.5 });
  const w = max[0] - min[0];
  const cx = (min[0] + max[0]) / 2;
  const cz = (min[2] + max[2]) / 2;
  const d = max[2] - min[2];
  for (const s of [-0.32, 0, 0.32]) b.box(wood, [cx, max[1] - 0.03, cz + s * d], [w, 0.05, d * 0.28]);
  for (let i = 0; i < 3; i++) b.box(wood, [cx, max[1] + 0.16 + i * 0.16, min[2] + 0.03 - i * 0.02], [w, 0.12, 0.04], { rot: [-0.14, 0, 0] });
  for (const s of [-1, 0, 1]) {
    b.box(iron, [cx + s * (w / 2 - 0.1), (min[1] + max[1]) / 2, cz], [0.06, max[1] - min[1], d]);
    b.box(iron, [cx + s * (w / 2 - 0.1), max[1] + 0.26, min[2] + 0.01], [0.05, 0.56, 0.05], { rot: [-0.14, 0, 0] });
  }
}

/** Steel desk with the mess on top. */
export function desk(b, min, max, random) {
  const steel = material('painted_steel', { color: 0x5c6456 });
  const top = max[1];
  const [w, , d] = max.map((v, i) => v - min[i]);
  const cx = (min[0] + max[0]) / 2;
  const cz = (min[2] + max[2]) / 2;
  b.box(material('wood_dark'), [cx, top - 0.03, cz], [w, 0.06, d]);
  for (const s of [-1, 1]) {
    b.box(steel, [cx + s * (w / 2 - 0.28), (min[1] + top) / 2 - 0.03, cz], [0.5, top - min[1] - 0.06, d - 0.1]);
    for (let i = 0; i < 3; i++) for (const f of [-1, 1]) b.box(plain(0x9a9a92, { metalness: 0.6, roughness: 0.4 }), [cx + s * (w / 2 - 0.28), min[1] + 0.16 + i * 0.22, cz + f * (d / 2 - 0.04)], [0.16, 0.025, 0.02]);
  }
  for (let i = 0; i < 9; i++) b.box(material('paper'), [cx + (random() - 0.5) * (w - 0.5), top + 0.004 + i * 0.002, cz + (random() - 0.5) * (d - 0.4)], [0.21, 0.004, 0.28], { fit: true, rot: [0, random() * 3, 0] });
}

/** Rotary wall phone. Faces along `n`. */
export function wallPhone(facade, a, y) {
  const black = plain(0x0b0b0d, { roughness: 0.3 });
  facade.box(black, a, y, 0.07, [0.24, 0.34, 0.14]);
  facade.box(plain(0xc9c4b2), a, y - 0.03, 0.142, [0.13, 0.13, 0.01]);
  facade.box(black, a, y + 0.13, 0.17, [0.3, 0.06, 0.07]);
}
