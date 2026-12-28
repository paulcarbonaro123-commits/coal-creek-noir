// Reusable trim: the cornices, plinths, windows, roofs, pipes and wires that stop a wall being a box.
import * as THREE from 'three';
import { material, plain } from '../engine/textures.js';
import { art } from '../engine/signage.js';
import { moldingGeometry } from './geometry.js';

const IRON = 0x2b2a2a;
// Profiles, as [out from the wall, up] in meters. A mason would know them by name.
const CORNICE = [[0, 0], [0.1, 0], [0.11, 0.05], [0.15, 0.09], [0.21, 0.11], [0.26, 0.15], [0.28, 0.21], [0.28, 0.25], [0.38, 0.28], [0.41, 0.31], [0.41, 0.4], [0.38, 0.42], [0, 0.42]];
const SILL = [[0, 0], [0.2, 0], [0.24, 0.02], [0.27, 0.05], [0.28, 0.08], [0.27, 0.11], [0.24, 0.13], [0, 0.14]];
const CAP = [[0, 0], [0.1, 0], [0.13, 0.02], [0.14, 0.05], [0.12, 0.08], [0.08, 0.1], [0, 0.12]];

/**
 * One face of a building. `axis` is the direction the wall runs, `plane` is where it stands and
 * `out` (+1 or -1) is the way it faces. Offsets are measured outward from the plaster.
 */
export class Facade {
  constructor(batch, { axis, plane, out }) {
    Object.assign(this, { batch, axis, plane, out });
  }

  point(along, y, proud) {
    const n = this.plane + this.out * proud;
    return this.axis === 'x' ? [along, y, n] : [n, y, along];
  }

  /** w runs along the wall, d sticks out from it. */
  box(mat, along, y, proud, [w, h, d], opts = {}) {
    const { lean = 0, tilt = 0, ...rest } = opts;
    // lean turns the box in the plane of the wall; tilt pitches it away from the wall.
    if (lean || tilt) rest.rot = this.axis === 'x' ? [tilt * this.out, 0, lean] : [lean, 0, -tilt * this.out];
    return this.batch.box(mat, this.point(along, y, proud), this.axis === 'x' ? [w, h, d] : [d, h, w], rest);
  }

  /** A length of molding on the wall. `outline` is [out, up] points, measured from height y. */
  mold(mat, along, y, length, outline) {
    const yaw = this.axis === 'x' ? (this.out > 0 ? 0 : Math.PI) : this.out * (Math.PI / 2);
    this.batch.add(moldingGeometry(outline, length).rotateY(yaw).translate(...this.point(along, y, 0)), mat);
  }

  plinth(a0, a1, height = 0.55) {
    const stone = material('stone');
    // Blocks, not a strip. No two masons cut the same length.
    const n = Math.max(1, Math.round((a1 - a0) / 1.25));
    for (let i = 0; i < n; i++) {
      const [p, q] = [i, i + 1].map((k) => a0 - 0.05 + ((a1 - a0 + 0.1) * (k === 0 || k === n ? k : k + 0.16 * Math.sin(k * 5.1 + a0))) / n);
      this.box(stone, (p + q) / 2, height / 2, 0.05, [q - p, height, 0.12 + 0.02 * Math.sin(i * 7.7)]);
    }
    this.mold(stone, (a0 + a1) / 2, height, a1 - a0 + 0.14, CAP);
  }

  /** Molded cornice over corbels, with a snow cap. */
  cornice(a0, a1, top, { mat = material('brick_dark'), dentils = true, snow = true } = {}) {
    const mid = (a0 + a1) / 2;
    const w = a1 - a0;
    this.box(mat, mid, top - 0.66, 0.06, [w, 0.12, 0.14]);
    this.mold(material('stone'), mid, top - 0.38, w + 0.1, CORNICE);
    if (dentils) {
      const n = Math.max(2, Math.round(w / 0.55));
      for (let i = 0; i < n; i++) this.box(material('stone'), a0 + (w * (i + 0.5)) / n, top - 0.48, 0.08, [0.19, 0.22, 0.17]);
    }
    if (snow) this.box(material('snow'), mid, top + 0.09, 0.14, [w + 0.14, 0.1, 0.44]);
  }

  /**
   * Stones standing on each other's shoulders. It springs from height y, `w` across and `rise` high: a third of the way up for a
   * window, half of w for a full round.
   */
  arch(a, y, w, rise, { mat = material('stone'), size = 0.24, proud = 0.07, deep = 0.18, fill = true } = {}) {
    const r = (w * w) / 4 / (2 * rise) + rise / 2;
    const half = r > w / 2 + 1e-6 && rise < w / 2 ? Math.asin(w / 2 / r) : Math.PI / 2;
    const n = Math.max(5, Math.round((half * 2 * (r + size / 2)) / Math.max(0.2, size * 0.95)) | 1);
    const step = (half * 2) / n;
    for (let i = 0; i < n; i++) {
      const t = -half + step * (i + 0.5);
      const key = i === (n - 1) / 2;
      const tall = size * (key ? 1.35 : 1 + 0.07 * Math.sin(i * 9.1 + a));
      const at = r + tall / 2;
      const wide = 2 * (r + tall * 0.5) * Math.tan(step / 2) * 0.985;
      this.box(mat, a + Math.sin(t) * at, y + rise - r + Math.cos(t) * at, proud + (key ? 0.025 : 0), [wide, tall, deep], { lean: this.axis === 'x' ? -t : t });
    }
    if (fill) this.box(mat, a, y + rise * 0.42, 0.035, [w * 0.96, rise * 0.9, 0.06]);
  }

  band(a0, a1, y, height = 0.18, proud = 0.12, mat = material('stone')) {
    this.box(mat, (a0 + a1) / 2, y, proud / 2, [a1 - a0, height, proud]);
    this.mold(mat, (a0 + a1) / 2, y + height / 2, a1 - a0, CAP);
  }

  pilasters(positions, y0, y1, mat, width = 0.45) {
    for (const a of positions) {
      this.box(mat, a, (y0 + y1) / 2, 0.08, [width, y1 - y0, 0.18]);
      this.box(material('stone'), a, y1 - 0.06, 0.1, [width + 0.12, 0.16, 0.24]);
      this.box(material('stone'), a, y1 - 0.2, 0.09, [width + 0.06, 0.07, 0.21]);
      this.box(material('stone'), a, y0 + 0.16, 0.09, [width + 0.08, 0.24, 0.22]);
    }
  }

  /**
   * A window set back in its frame: deep surround, sill with snow, mullions in front of the glass.
   * lit: frosted and glowing. boarded: how many planks went up.
   */
  window(a, y, w, h, { lit = false, glass = null, cols = 2, rows = 2, boarded = 0, random = Math.random, lintel = true, snow = true } = {}) {
    const frame = material('wood_dark');
    const pane = glass ?? (lit ? material('glass_frosted', { emissive: 0xffd9a8, emissiveIntensity: 0.95 }) : material('glass_dark', { metalness: 0.3 }));
    this.box(pane, a, y, 0.012, [w, h, 0.02], { fit: true });
    for (const s of [-1, 1]) this.box(frame, a + s * (w / 2 + 0.05), y, 0.08, [0.1, h + 0.2, 0.2]);
    this.box(frame, a, y + h / 2 + 0.05, 0.08, [w, 0.1, 0.2]);
    for (let i = 1; i < cols; i++) this.box(frame, a - w / 2 + (w * i) / cols, y, 0.035, [0.05, h, 0.05]);
    for (let i = 1; i < rows; i++) this.box(frame, a, y - h / 2 + (h * i) / rows, 0.035, [w, 0.05, 0.05]);
    this.mold(material('stone'), a, y - h / 2 - 0.13, w + 0.36, SILL);
    if (lit) (this.batch.lit ??= []).push({ pos: this.point(a, y, 0.1), n: this.axis === 'x' ? [0, this.out] : [this.out, 0], w, h, boarded });
    if (snow) this.box(material('snow'), a, y - h / 2 + 0.03, 0.15, [w + 0.2, 0.07, 0.22]);
    if (lintel && w < 1.8) this.arch(a, y + h / 2 + 0.1, w + 0.16, Math.min(0.24, w * 0.17), { size: 0.22 });
    else if (lintel) this.box(material('stone'), a, y + h / 2 + 0.2, 0.06, [w + 0.4, 0.2, 0.16]);
    for (let i = 0; i < boarded; i++) {
      this.box(material('wood'), a + (random() - 0.5) * 0.2, y - h / 2 + (h * (i + 0.5)) / boarded, 0.21 + (i % 2) * 0.03, [w + 0.25 + random() * 0.35, Math.min(0.28, h / boarded - 0.05), 0.045], { lean: (random() - 0.5) * 0.18 });
    }
  }

  door(a, base, { w = 1.05, h = 2.15, mat = material('door'), boarded = false, transom = true, step = true } = {}) {
    const frame = material('wood_dark');
    this.box(mat, a, base + h / 2, 0.03, [w, h, 0.05], { fit: true });
    for (const s of [-1, 1]) this.box(frame, a + s * (w / 2 + 0.07), base + h / 2 + (transom ? 0.25 : 0), 0.09, [0.14, h + (transom ? 0.5 : 0), 0.22]);
    this.box(frame, a, base + h + 0.05, 0.09, [w, 0.1, 0.22]);
    if (transom) {
      this.box(material('glass_dark', { metalness: 0.3 }), a, base + h + 0.28, 0.02, [w, 0.36, 0.03], { fit: true });
      this.box(frame, a, base + h + 0.52, 0.1, [w + 0.3, 0.12, 0.26]);
    }
    this.mold(material('stone'), a, base + h + (transom ? 0.6 : 0.1), w + 0.5, SILL);
    if (step) this.box(material('stone'), a, base - 0.02, 0.2, [w + 0.5, 0.12, 0.42]);
    if (boarded) for (const r of [-0.6, 0.55]) this.box(material('wood'), a, base + 1.2, 0.23, [w + 0.75, 0.24, 0.045], { lean: r });
  }

  drainpipe(a, y0, y1) {
    const pipe = material('rust');
    const b = this.batch;
    const round = (y, len, r) => b.cylinder(pipe, this.point(a, y, 0.13), r, r, len, 8);
    round((y0 + y1) / 2 + 0.1, y1 - y0 - 0.2, 0.055);
    for (let y = y0 + 0.7; y < y1; y += 1.9) {
      round(y, 0.09, 0.072);
      this.box(pipe, a, y, 0.05, [0.2, 0.05, 0.1]);
    }
    this.box(pipe, a, y1, 0.14, [0.3, 0.26, 0.24]);
    this.box(pipe, a, y0 + 0.12, 0.24, [0.11, 0.11, 0.3], { tilt: 0.5 });
  }

  /** Window air conditioner on brackets, with the stain it earned. */
  acUnit(a, y) {
    this.box(material('painted_steel', { color: 0xb6b0a0 }), a, y, 0.28, [0.78, 0.46, 0.56], { scale: 1 });
    for (let i = 0; i < 6; i++) this.box(plain(IRON), a, y - 0.16 + i * 0.065, 0.565, [0.64, 0.022, 0.02]);
    for (const s of [-1, 1]) this.box(material('rust'), a + s * 0.3, y - 0.32, 0.24, [0.05, 0.05, 0.6], { tilt: 0.5 });
    this.box(material('snow'), a, y + 0.26, 0.28, [0.74, 0.07, 0.5]);
  }

  vent(a, y, w = 0.7, h = 0.5) {
    this.box(material('metal'), a, y, 0.06, [w + 0.12, h + 0.12, 0.12]);
    for (let i = 0; i < 5; i++) this.box(plain(IRON), a, y - h / 2 + (h * (i + 0.5)) / 5, 0.13, [w, 0.03, 0.05], { tilt: 0.6 });
  }

  /** Wall lamp housing. Returns the bulb position. */
  lamp(a, y) {
    this.box(material('metal'), a, y + 0.12, 0.16, [0.08, 0.08, 0.34]);
    this.batch.cylinder(material('metal'), this.point(a, y + 0.06, 0.34), 0.06, 0.19, 0.16, 12);
    return this.point(a, y - 0.04, 0.34);
  }

  sign(mat, a, y, w, h, proud = 0.1) {
    this.box(plain(IRON), a, y, proud - 0.03, [w + 0.14, h + 0.14, 0.08]);
    this.box(mat, a, y, proud + 0.02, [w, h, 0.05], { fit: true });
  }

  leaseCard(a, y) {
    this.box(art('for_lease'), a, y, 0.04, [0.9, 0.45, 0.01], { fit: true });
  }
}

/** Gable roof: two pitched slabs with eaves and brick triangles at the ends. `axis` is the ridge. */
export function gableRoof(b, { x0, x1, z0, z1, y, rise, axis = 'x', wall, roof = material('shingle'), over = 0.35, snow = true }) {
  const alongX = axis === 'x';
  const [a0, a1, c0, c1] = alongX ? [x0, x1, z0, z1] : [z0, z1, x0, x1];
  const half = (c1 - c0) / 2;
  const mid = (c0 + c1) / 2;
  const pitch = Math.atan2(rise, half);
  const len = Math.hypot(rise, half) + over;
  for (const s of [-1, 1]) {
    const cAlong = (a0 + a1) / 2;
    const cAcross = mid + s * (Math.cos(pitch) * len) / 2;
    const cy = y + rise - (Math.sin(pitch) * len) / 2;
    const slab = (mat, lift, thick, inset) => {
      const up = [0, Math.cos(pitch) * lift, s * Math.sin(pitch) * lift];
      const size = [a1 - a0 + over * 2 - inset, thick, len - inset];
      if (alongX) b.box(mat, [cAlong, cy + up[1], cAcross + up[2]], size, { rot: [s * pitch, 0, 0] });
      else b.box(mat, [cAcross + up[2], cy + up[1], cAlong], [size[2], size[1], size[0]], { rot: [0, 0, -s * pitch] });
    };
    slab(material('wood_dark'), 0.04, 0.08, 0.04);
    // Shingles in courses, each lapped over the one below it and none of them quite straight.
    const courses = Math.max(3, Math.round(len / 0.34));
    const wide = a1 - a0 + over * 2;
    const across = Math.max(4, Math.round(wide / 0.85));
    for (let c = 0; c < courses; c++) {
      const down = ((c + 0.5) / courses) * len;
      for (let i = 0; i < across; i++) {
        const j = Math.sin(c * 12.9 + i * 78.2 + a0) * 0.5;
        const along = a0 - over + ((i + 0.5 + (c % 2 ? 0.24 : -0.24) * (i > 0 && i < across - 1 ? 1 : 0)) * wide) / across;
        const lift = 0.115 + j * 0.012;
        const acrossAt = mid + s * (Math.cos(pitch) * down + Math.sin(pitch) * lift);
        const upAt = y + rise - Math.sin(pitch) * down + Math.cos(pitch) * lift;
        const lap = pitch - 0.07 - j * 0.02;
        const size = [wide / across - 0.012, 0.045, len / courses + 0.09];
        if (alongX) b.box(roof, [along, upAt, acrossAt], size, { rot: [s * lap, 0, 0], bevel: 0, scale: 1.4 });
        else b.box(roof, [acrossAt, upAt, along], [size[2], size[1], size[0]], { rot: [0, 0, -s * lap], bevel: 0, scale: 1.4 });
      }
    }
    if (!snow) continue;
    // The wind has had the bottom three courses.
    const deep = len * 0.7;
    const [cs, sn] = [Math.cos(pitch), Math.sin(pitch)];
    const at = [mid + s * (cs * deep * 0.5 + sn * 0.18), y + rise - sn * deep * 0.5 + cs * 0.18];
    const slabSize = [a1 - a0 + over * 1.4, 0.09, deep];
    if (alongX) b.box(material('snow'), [cAlong, at[1], at[0]], slabSize, { rot: [s * pitch, 0, 0] });
    else b.box(material('snow'), [at[0], at[1], cAlong], [slabSize[2], slabSize[1], slabSize[0]], { rot: [0, 0, -s * pitch] });
  }
  // A ridge of stone caps along the top.
  const caps = Math.max(3, Math.round((a1 - a0 + over * 2) / 0.6));
  for (let i = 0; i < caps; i++) {
    const a = a0 - over + ((a1 - a0 + over * 2) * (i + 0.5)) / caps;
    b.box(roof, alongX ? [a, y + rise + 0.1, mid] : [mid, y + rise + 0.1, a], alongX ? [0.6, 0.1, 0.26] : [0.26, 0.1, 0.6], { scale: 1.4 });
  }
  const tri = (a) => {
    const p = [[c0, y], [c1, y], [mid, y + rise]].map(([c, h]) => (alongX ? [a, h, c] : [c, h, a]));
    for (const order of [[0, 1, 2], [0, 2, 1]]) {
      const g = new THREE.BufferGeometry();
      g.setAttribute('position', new THREE.Float32BufferAttribute(order.flatMap((i) => p[i]), 3));
      g.setAttribute('uv', new THREE.Float32BufferAttribute(order.flatMap((i) => [(alongX ? p[i][2] : p[i][0]) / 2, p[i][1] / 2]), 2));
      g.computeVertexNormals();
      b.add(g, wall);
    }
  };
  tri(a0);
  tri(a1);
}

/** Wire hanging between two points under its own weight. */
export function catenary(b, from, to, sag = 0.6, radius = 0.016) {
  const at = (t) => {
    const droop = (Math.cosh((t - 0.5) * 3) - Math.cosh(1.5)) / (Math.cosh(1.5) - 1);
    return [from[0] + (to[0] - from[0]) * t, from[1] + (to[1] - from[1]) * t + droop * sag, from[2] + (to[2] - from[2]) * t];
  };
  const points = Array.from({ length: 11 }, (_, i) => new THREE.Vector3(...at(i / 10)));
  (b.wires ??= []).push({ from, to, at }); // somewhere to sit, come spring
  b.add(new THREE.TubeGeometry(new THREE.CatmullRomCurve3(points), 12, radius, 4), plain(0x101114, { roughness: 0.6 }));
}

/** Wooden pole with crossarm and insulators. Returns its three wire heads. `along` is the wire direction. */
export function utilityPole(b, x, z, { h = 8, along = 'x', transformer = false } = {}) {
  const wood = material('wood_dark');
  b.cylinder(wood, [x, h / 2, z], 0.1, 0.15, h, 10);
  const arm = along === 'x' ? [0.12, 0.14, 2.1] : [2.1, 0.14, 0.12];
  b.box(wood, [x, h - 0.55, z], arm);
  const heads = [-0.9, 0.35, 0.9].map((k) => (along === 'x' ? [x, h - 0.36, z + k] : [x + k, h - 0.36, z]));
  for (const p of heads) b.cylinder(plain(0x35524a, { roughness: 0.2 }), p, 0.035, 0.055, 0.2, 8);
  if (transformer) {
    const p = along === 'x' ? [x + 0.38, h - 1.6, z] : [x, h - 1.6, z + 0.38];
    b.cylinder(material('metal'), p, 0.24, 0.24, 0.8, 12);
    b.cylinder(material('metal'), [p[0], p[1] + 0.45, p[2]], 0.1, 0.22, 0.12, 12);
  }
  return heads;
}

/** Poles with three wires strung between each pair. */
export function powerLine(b, poles, opts = {}) {
  const heads = poles.map(([x, z], i) => utilityPole(b, x, z, { ...opts, transformer: i % 2 === 1 }));
  for (let i = 1; i < heads.length; i++) heads[i].forEach((p, k) => catenary(b, heads[i - 1][k], p, 0.7));
  return heads;
}

// Which weathered surface each kind of collider wears: [surface, meters per repeat].
const KIND = {
  lotwall: ['brick_dark', 2], underpass: ['concrete', 3], cellarwall: ['concrete', 2.5], cellarceiling: ['wood_dark', 2],
  earth: ['concrete', 2], stair: ['concrete', 1.5], shelf: ['wood_dark', 1.5], cheek: null,
  plaster: ['plaster', 3], tilewall: ['tile_wall', 2.4], brickwall: ['brick_red', 2], tanwall: ['brick_tan', 2], corrugated: ['corrugated', 2.2],
  slab: ['concrete', 2], oilslab: ['concrete_oily', 3], roof: ['tar', 3], counter: ['wood_dark', 1.5], tread: ['treadplate', 1.6],
  ceiling: ['ceiling_tile', 2.4], steelwall: ['metal', 2.4], locker: ['painted_steel', 1.2], woodwall: ['wood_dark', 2],
};

/** Draw every collider whose kind is a plain surface, fence, bars or grating. */
export function buildSolids(b, colliders) {
  const rust = material('rust');
  for (const c of colliders) {
    const size = c.max.map((v, i) => v - c.min[i]);
    const alongX = size[0] > size[2];
    if (KIND[c.kind]) {
      const [name, scale] = KIND[c.kind];
      b.span(material(name, c.color ? { color: c.color } : {}), c.min, c.max, { scale });
    } else if (c.kind === 'skinned') {
      // One finish outside, another inside.
      const thin = size[0] < size[2] ? 0 : 2;
      const mid = c.min[thin] + size[thin] / 2;
      const inner = [...c.max];
      const outer = [...c.min];
      inner[thin] = mid;
      outer[thin] = mid;
      b.span(material(c.skin[0]), c.min, inner, { scale: 2.4 });
      b.span(material(c.skin[1]), outer, c.max, { scale: 2.4 });
    } else if (c.kind === 'crate') {
      b.span(material('crate'), c.min, c.max, { fit: true });
    } else if (c.kind === 'chainlink') {
      const link = material('chainlink');
      const mid = c.min.map((v, i) => v + size[i] / 2);
      b.box(link, mid, alongX ? [size[0], size[1], 0.01] : [0.01, size[1], size[2]], { scale: 0.9 });
      const len = alongX ? size[0] : size[2];
      const n = Math.max(1, Math.round(len / 2.6));
      const along = (k) => (alongX ? [c.min[0] + k, 0, mid[2]] : [mid[0], 0, c.min[2] + k]);
      for (let i = 0; i <= n; i++) {
        const p = along((len * i) / n);
        b.cylinder(rust, [p[0], c.min[1] + size[1] / 2, p[2]], 0.035, 0.035, size[1] + 0.06, 8);
        if (c.barbed) b.box(rust, [p[0], c.max[1] + 0.16, p[2]], [0.03, 0.42, 0.03], { rot: alongX ? [0.6, 0, 0] : [0, 0, -0.6] });
      }
      b.box(rust, [mid[0], c.max[1], mid[2]], alongX ? [len, 0.05, 0.05] : [0.05, 0.05, len]);
      if (c.barbed) {
        for (const k of [0.1, 0.2, 0.3]) {
          const o = k * 0.68;
          b.box(plain(0x6b625a, { metalness: 0.5 }), [mid[0] + (alongX ? 0 : o), c.max[1] + k, mid[2] + (alongX ? o : 0)], alongX ? [len, 0.012, 0.012] : [0.012, 0.012, len]);
        }
      }
    } else if (c.kind === 'bars') {
      bars(b, c.min, c.max);
    } else if (c.kind === 'grate') {
      b.span(material('grate'), c.min, c.max, { scale: 1 });
      const edge = material('rust');
      for (const x of [c.min[0], c.max[0]]) b.box(edge, [x, c.min[1], c.min[2] + size[2] / 2], [0.07, 0.14, size[2]]);
      for (const z of [c.min[2], c.max[2]]) b.box(edge, [c.min[0] + size[0] / 2, c.min[1], z], [size[0], 0.14, 0.07]);
    }
  }
}

/** Real bars, not a picture of bars. */
export function bars(b, min, max, mat = material('metal')) {
  const size = max.map((v, i) => v - min[i]);
  const alongX = size[0] > size[2];
  const len = alongX ? size[0] : size[2];
  const n = Math.max(2, Math.round(len / 0.16));
  const mid = min.map((v, i) => v + size[i] / 2);
  for (let i = 0; i <= n; i++) {
    const k = (len * i) / n;
    b.cylinder(mat, alongX ? [min[0] + k, mid[1], mid[2]] : [mid[0], mid[1], min[2] + k], 0.016, 0.016, size[1], 6);
  }
  for (const y of [min[1] + 0.06, mid[1], max[1] - 0.06]) b.box(mat, [mid[0], y, mid[2]], alongX ? [len, 0.06, 0.05] : [0.05, 0.06, len]);
}

/** Pipe handrail with posts along a straight run at floor height y. */
export function handrail(b, x0, z0, x1, z1, y, mat = material('rust')) {
  const len = Math.hypot(x1 - x0, z1 - z0);
  const alongX = Math.abs(x1 - x0) > Math.abs(z1 - z0);
  const rot = alongX ? [0, 0, Math.PI / 2] : [Math.PI / 2, 0, 0];
  for (const h of [0.5, 1]) b.cylinder(mat, [(x0 + x1) / 2, y + h, (z0 + z1) / 2], 0.025, 0.025, len, 8, { rot });
  const n = Math.max(1, Math.round(len / 1.1));
  for (let i = 0; i <= n; i++) b.cylinder(mat, [x0 + ((x1 - x0) * i) / n, y + 0.5, z0 + ((z1 - z0) * i) / n], 0.022, 0.022, 1, 8);
}

/** Rung ladder flat against a wall. `n` is the outward normal as [x, z]. */
export function ladder(b, { x, z, y0, y1, n }, mat = material('rust')) {
  const half = 0.27;
  const side = [Math.abs(n[1]), Math.abs(n[0])];
  for (const s of [-1, 1]) b.box(mat, [x + side[0] * s * half, (y0 + y1) / 2 + 0.35, z + side[1] * s * half], [0.05, y1 - y0 + 0.9, 0.05]);
  for (let y = y0 + 0.3; y < y1 + 0.7; y += 0.32) b.cylinder(mat, [x, y, z], 0.018, 0.018, half * 2, 6, { rot: n[0] ? [Math.PI / 2, 0, 0] : [0, 0, Math.PI / 2] });
}
