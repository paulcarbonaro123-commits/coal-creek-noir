// Coal Street: static geometry, street lighting, sky, fog and snowfall.
import * as THREE from 'three';
import {
  BUILDINGS, CARS, COLLIDERS, GROUND, SNOW, STREETLIGHTS, PROPS, CABLE_FEED, CABLE_LOAD,
} from '../../data/map.js';
import { material, paintSign, paintNeon, toTexture, texture } from '../engine/textures.js';
import { rng } from '../engine/pixels.js';
import { StaticBatch } from './geometry.js';

const GROUND_TEXTURE = {
  asphalt: ['asphalt', { wet: true }, 4],
  dirt: ['dirt', {}, 3],
  concrete: ['sidewalk', {}, 1.5],
};

const KIND_TEXTURE = {
  lotwall: ['brick_dark', 2],
  underpass: ['concrete', 3],
  crate: ['crate', 0],
  cellarwall: ['concrete', 2],
  cellarceiling: ['wood', 2],
  earth: ['concrete', 2],
  stair: ['concrete', 1.5],
  shelf: ['wood', 1.5],
};

function signMaterial(lines, color) {
  const { pixels, rows } = paintSign(lines, color);
  return { mat: new THREE.MeshLambertMaterial({ map: toTexture(pixels), flatShading: true }), rows };
}

export class Street {
  constructor(scene) {
    this.scene = scene;
    this.root = new THREE.Group();
    scene.add(this.root);
    this.batch = new StaticBatch();
    this.cones = [];
    this.lampLights = [];
    this.neon = [];
    this.time = 0;
    this.indoors = 0;

    this.#ground();
    this.#solids();
    this.#buildings();
    this.#fireEscape();
    this.#vehicles();
    this.#scenery();
    this.#streetlights();
    this.batch.build(this.root);
    this.#liquorNeon();
    this.#sky();
    this.#snowfall();
  }

  #ground() {
    const b = this.batch;
    for (const g of GROUND) {
      const [name, opts, scale] = g.id === 'cellar_floor' ? ['concrete', {}, 2] : GROUND_TEXTURE[g.surface];
      b.span(material(name, opts), [g.x0, g.y - 0.4, g.z0], [g.x1, g.y, g.z1], { scale });
    }
    const snow = material('snow');
    for (const s of SNOW) b.polygon(snow, s.center, s.points, s.y + 0.02);
    // Worn center line.
    const paint = new THREE.MeshLambertMaterial({ color: 0x8f7f3c });
    for (let x = -37; x < 38; x += 5) b.box(paint, [x, 0.006, 0], [2.2, 0.01, 0.14]);
  }

  #solids() {
    const b = this.batch;
    const link = material('chainlink', { cutout: true });
    const bars = material('bars', { cutout: true });
    const rust = material('rust');
    for (const c of COLLIDERS) {
      if (KIND_TEXTURE[c.kind]) {
        const [name, scale] = KIND_TEXTURE[c.kind];
        b.span(material(name), c.min, c.max, scale ? { scale } : { fit: true });
      } else if (c.kind === 'chainlink') {
        b.span(link, c.min, c.max, { scale: 1 });
        const alongX = c.max[0] - c.min[0] > c.max[2] - c.min[2];
        const len = alongX ? c.max[0] - c.min[0] : c.max[2] - c.min[2];
        for (let d = 0; d <= len + 0.01; d += len / Math.max(1, Math.round(len / 2.5))) {
          const x = alongX ? c.min[0] + d : (c.min[0] + c.max[0]) / 2;
          const z = alongX ? (c.min[2] + c.max[2]) / 2 : c.min[2] + d;
          b.cylinder(rust, [x, c.max[1] / 2, z], 0.04, 0.04, c.max[1] + 0.1, 5);
        }
      } else if (c.kind === 'bars') {
        b.span(bars, c.min, c.max, { scale: 1.35 });
      } else if (c.kind === 'grate') {
        b.span(material('grate', { cutout: true }), c.min, c.max, { scale: 1 });
      }
    }
    // Snow along the tops of the lot walls.
    const snow = material('snow');
    for (const id of ['lot_wall_n', 'lot_wall_w', 'lot_wall_e']) {
      const c = COLLIDERS.find((k) => k.id === id);
      b.span(snow, [c.min[0] - 0.04, 3.4, c.min[2] - 0.04], [c.max[0] + 0.04, 3.5, c.max[2] + 0.04]);
    }
  }

  #buildings() {
    const b = this.batch;
    const random = rng(1998);
    const snow = material('snow');
    const tar = material('tar');
    const wood = material('wood');
    const glass = material('glass_dark');
    const frame = new THREE.MeshLambertMaterial({ color: 0x2c2826, flatShading: true });

    for (const s of BUILDINGS) {
      const wall = material(s.wall);
      const w = s.x1 - s.x0;
      const cx = (s.x0 + s.x1) / 2;
      const out = s.face === 's' ? 1 : -1;
      const z = s.face === 's' ? s.z1 : s.z0;
      b.span(wall, [s.x0, 0, s.z0], [s.x1, s.h, s.z1]);
      b.span(tar, [s.x0 + 0.02, s.h, s.z0 + 0.02], [s.x1 - 0.02, s.h + 0.05, s.z1 - 0.02]);
      // Panels sit proud of the front wall.
      const panel = (mat, x, y, pw, ph, depth, opts = {}) => b.box(mat, [x, y, z + (out * depth) / 2 + (opts.off ?? 0) * out], [pw, ph, depth], { fit: true, ...opts });

      panel(frame, cx, s.h - 0.15, w, 0.5, 0.32);
      b.box(snow, [cx, s.h + 0.14, z + out * 0.1], [w, 0.1, 0.5]);

      const winW = w / 2 - 1.9;
      const left = s.x0 + 0.6 + winW / 2;
      const right = s.x1 - 0.6 - winW / 2;
      if (s.front === 'liquor') {
        const lit = material('shelves', { glow: true });
        for (const x of [left, right]) {
          panel(frame, x, 1.75, winW + 0.24, 2.5, 0.08);
          // Two repeats of shelving per window keeps the bottles bottle-sized.
          for (const dx of [-winW / 4, winW / 4]) panel(lit, x + dx, 1.75, winW / 2, 2.2, 0.12);
        }
        panel(material('liquor_door', { glow: true }), cx, 1.3, 1.35, 2.3, 0.1);
        panel(frame, cx, 3.25, w - 0.4, 0.22, 0.9);
      } else {
        const pane = s.front === 'soaped' ? material('glass_soaped') : glass;
        for (const x of [left, right]) {
          panel(frame, x, 1.75, winW + 0.24, 2.5, 0.08);
          const n = Math.max(1, Math.round(winW / 2.2));
          for (let i = 0; i < n; i++) panel(pane, x - winW / 2 + (winW / n) * (i + 0.5), 1.75, winW / n, 2.2, 0.12);
          if (s.front === 'boarded') {
            for (let i = 0; i < 4; i++) {
              panel(wood, x + (random() - 0.5) * 0.3, 0.95 + i * 0.55, winW + 0.3 + random() * 0.4, 0.3, 0.06, { off: 0.12, fit: false, rot: [0, 0, (random() - 0.5) * 0.16] });
            }
          }
          b.box(snow, [x, 0.52, z + out * 0.16], [winW + 0.3, 0.07, 0.3]);
        }
        panel(material('door'), cx, 1.25, 1.25, 2.2, 0.1);
        if (s.front === 'boarded') {
          for (const r of [-0.6, 0.55]) panel(wood, cx, 1.35, 1.9, 0.26, 0.06, { off: 0.11, fit: false, rot: [0, 0, r] });
        }
      }

      if (s.sign) {
        const { mat, rows } = signMaterial(s.sign, s.signColor);
        const sw = s.sign.length === 1 ? 6 : 4.6;
        const sh = (sw * rows) / 64;
        panel(mat, cx, 3.35 + sh / 2, sw, sh, 0.16, { rows });
      }
      if (s.marquee) {
        const { mat, rows } = signMaterial(s.marquee, 'marquee');
        const my = 6.7;
        b.box(frame, [cx, my, z + out * 0.8], [6.4, 1.7, 1.5]);
        panel(mat, cx, my, 6, 1.45, 0.04, { rows, off: 1.55 });
        b.box(snow, [cx, my + 0.9, z + out * 0.8], [6.5, 0.12, 1.6]);
      }
      if (s.h >= 7.5) {
        const y = s.marquee ? 8.8 : 6.55;
        const n = Math.floor(w / 3);
        for (let i = 0; i < n; i++) {
          const x = s.x0 + (w / n) * (i + 0.5);
          if (Math.abs(x - cx) < 0.1 && s.marquee) continue;
          panel(glass, x, y, 1.1, 1.3, 0.08);
        }
      }
    }

    // Rear and side details seen from the alley and the back lot.
    const lit = material('window_lit', { glow: true });
    b.box(glass, [-4.97, 5.35, -17], [0.08, 1.4, 1.1], { fit: true });
    b.box(lit, [0.03, 5.9, -11.4], [0.08, 1.2, 0.95], { fit: true });
    b.box(material('door'), [9.5, 1.1, -20.05], [1.1, 2.2, 0.1], { fit: true });
    b.box(wood, [9.5, 1.3, -20.13], [1.8, 0.26, 0.06], { rot: [0, 0, 0.5] });

    // "Raise your family in Marrow Creek": a ghost sign on the union hall's side wall.
    b.box(material('mural'), [26.97, 3.6, 12.5], [0.08, 5, 5], { fit: true });
    // The town welcome board, bolted to the bricked-up underpass.
    b.box(material('welcome'), [-39.95, 3.3, 0], [0.12, 4.2, 4.2], { fit: true });
    b.box(material('poster'), [PROPS.poster.x, PROPS.poster.y, PROPS.poster.z + 0.09], [0.55, 0.7, 0.02], { fit: true });
  }

  #fireEscape() {
    const b = this.batch;
    const rust = material('rust');
    const { ladder: L, landing: P, catwalk: W } = PROPS;
    for (const side of [-1, 1]) b.box(rust, [L.x, 2.3, L.z + side * L.half], [0.06, 4.9, 0.06]);
    for (let y = 0.35; y < 4.7; y += 0.36) b.box(rust, [L.x, y, L.z], [0.05, 0.05, L.half * 2]);

    const rail = (x0, z0, x1, z1) => {
      const len = Math.hypot(x1 - x0, z1 - z0);
      const alongX = Math.abs(x1 - x0) > Math.abs(z1 - z0);
      for (const h of [0.5, 1]) b.box(rust, [(x0 + x1) / 2, P.y + h, (z0 + z1) / 2], alongX ? [len, 0.05, 0.05] : [0.05, 0.05, len]);
      const n = Math.round(len / 0.9);
      for (let i = 0; i <= n; i++) b.box(rust, [x0 + ((x1 - x0) * i) / n, P.y + 0.5, z0 + ((z1 - z0) * i) / n], [0.04, 1, 0.04]);
    };
    rail(P.x1 - 0.03, W.z0, P.x1 - 0.03, P.z1);
    rail(W.x0, W.z0 + 0.03, W.x1, W.z0 + 0.03);
    // Brackets down to the wall.
    for (const z of [-14.3, -16.8, -19.4]) b.box(rust, [-4.35, 3.45, z], [1.75, 0.07, 0.07], { rot: [0, 0, 0.75] });
    for (const x of [-8.6, -6.4]) b.box(rust, [x, 3.45, -20.65], [0.07, 0.07, 1.75], { rot: [0.75, 0, 0] });
    // Snow the wind left on the corner of the catwalk.
    b.box(material('snow'), [-4.2, 4.04, -21], [1, 0.06, 0.6]);

    const rubber = new THREE.MeshLambertMaterial({ color: 0x14141a });
    b.cable(rubber, CABLE_FEED);
    b.cable(rubber, CABLE_LOAD);
    b.cylinder(material('wood'), [-5.4, 3.6, -7.6], 0.09, 0.12, 7.4, 6);
  }

  #vehicles() {
    const b = this.batch;
    const glass = new THREE.MeshPhongMaterial({ color: 0x10141c, specular: 0x8890a0, shininess: 60, flatShading: true });
    const rubber = new THREE.MeshLambertMaterial({ color: 0x15151a, flatShading: true });
    const snow = material('snow');
    const wheel = (x, y, z, r = 0.33) => b.cylinder(rubber, [x, y, z], r, r, 0.22, 8, { rot: [Math.PI / 2, 0, 0] });
    for (const c of CARS) {
      const paint = new THREE.MeshPhongMaterial({ color: c.color, map: texture('metal'), specular: 0x333840, shininess: 24, flatShading: true });
      const lower = c.wreck ? 0.38 : 0.55;
      b.box(paint, [c.x, lower, c.z], [c.len, 0.5, c.wid]);
      b.box(glass, [c.x + 0.2, lower + 0.47, c.z], [2.1, 0.46, c.wid - 0.22]);
      b.box(paint, [c.x + 0.2, lower + 0.72, c.z], [1.8, 0.07, c.wid - 0.2]);
      b.box(snow, [c.x + 0.2, lower + 0.8, c.z], [1.75, 0.1, c.wid - 0.3]);
      b.box(snow, [c.x - 1.55, lower + 0.28, c.z], [1.1, 0.08, c.wid - 0.3]);
      if (!c.wreck) for (const dx of [-1.35, 1.35]) for (const dz of [-1, 1]) wheel(c.x + dx, 0.33, c.z + dz * (c.wid / 2 - 0.08));
      else for (const dx of [-1.35, 1.35]) for (const dz of [-0.6, 0.6]) b.box(material('concrete'), [c.x + dx, 0.09, c.z + dz], [0.4, 0.18, 0.3]);
    }
    // Pickup on the side road, nose to the fence.
    const t = PROPS.truck;
    const rust = material('rust');
    b.box(rust, [t.x, 0.62, t.z], [1.8, 0.5, 4.7]);
    b.box(rust, [t.x, 1.15, t.z + 0.5], [1.75, 0.6, 1.5]);
    b.box(glass, [t.x, 1.18, t.z + 0.5], [1.79, 0.38, 1.2]);
    for (const dx of [-0.85, 0.85]) b.box(rust, [t.x + dx, 0.98, t.z - 1.3], [0.08, 0.3, 2.1]);
    b.box(snow, [t.x, 0.92, t.z - 1.3], [1.6, 0.14, 2]);
    b.box(snow, [t.x, 1.5, t.z + 0.5], [1.7, 0.1, 1.4]);
    for (const dz of [-1.5, 1.5]) for (const dx of [-0.85, 0.85]) b.cylinder(rubber, [t.x + dx, 0.34, t.z + dz], 0.36, 0.36, 0.22, 8, { rot: [0, 0, Math.PI / 2] });
    // Tire stack.
    const r = PROPS.tires;
    for (let i = 0; i < 2; i++) b.cylinder(rubber, [r.x + i * 0.05, 0.13 + i * 0.25, r.z], 0.4, 0.42, 0.23, 9);
  }

  #scenery() {
    const b = this.batch;
    const rust = material('rust');
    const metal = material('metal');
    const snow = material('snow');
    const closed = material('road_closed');
    const coal = new THREE.MeshLambertMaterial({ color: 0x15151a, flatShading: true });
    const dark = new THREE.MeshLambertMaterial({ color: 0x1b1b20, flatShading: true });

    // Road-closed sawhorses at both ends.
    for (const [x, z, yaw] of [[-37.6, -2.6, 0.1], [-37.4, 2.3, -0.12], [37.4, -2.4, 0.08], [37.6, 2.6, -0.1]]) {
      b.box(closed, [x, 0.85, z], [0.06, 0.7, 2.2], { fit: true, rot: [0, yaw, 0] });
      for (const dz of [-0.9, 0.9]) b.box(material('wood'), [x, 0.45, z + dz], [0.5, 0.9, 0.08]);
    }
    // Underpass mouth, bricked shut around a dark arch.
    b.box(dark, [-39.97, 1.3, 0], [0.08, 2.4, 7]);
    // Coal hoppers parked across the east end.
    b.box(dark, [41.5, 0.5, 0], [2, 0.3, 17]);
    for (const z of [-4.2, 4.2]) {
      b.box(rust, [41.5, 2.2, z], [2.7, 2.9, 7.6]);
      for (let k = -3; k <= 3; k += 1.5) b.box(metal, [40.1, 2.2, z + k], [0.1, 2.9, 0.12]);
      b.cylinder(coal, [41.5, 3.8, z], 0.6, 2, 0.7, 7);
      b.box(snow, [41.5, 4.1, z], [0.9, 0.1, 2.2]);
      for (const k of [-2.6, 2.6]) b.cylinder(dark, [40.4, 0.42, z + k], 0.42, 0.42, 0.16, 8, { rot: [0, 0, Math.PI / 2] });
    }
    // Bare hemlocks past the end of the side road.
    const random = rng(41);
    const needle = new THREE.MeshLambertMaterial({ color: 0x1f2c28, flatShading: true });
    for (let i = 0; i < 16; i++) {
      const x = 10 + random() * 27;
      const z = 38 + random() * 9;
      const h = 5 + random() * 5;
      b.cylinder(dark, [x, 0.8, z], 0.14, 0.2, 1.8, 5);
      for (let k = 0; k < 3; k++) b.cylinder(k === 2 ? snow : needle, [x, 1.4 + h * (0.2 + k * 0.27), z], 0, h * (0.27 - k * 0.07), h * 0.36, 6);
    }
    b.box(snow, [23, -0.2, 43], [44, 0.36, 14]);

    // Payphone.
    const p = PROPS.payphone;
    b.box(metal, [p.x, p.y + 1.05, p.z + 0.3], [0.8, 2.1, 0.1]);
    for (const dx of [-0.38, 0.38]) b.box(metal, [p.x + dx, p.y + 1.5, p.z + 0.05], [0.05, 1.1, 0.55]);
    b.box(new THREE.MeshLambertMaterial({ color: 0x2e4a86, flatShading: true }), [p.x, p.y + 2.1, p.z + 0.05], [0.84, 0.24, 0.6]);
    b.box(dark, [p.x, p.y + 1.4, p.z + 0.15], [0.32, 0.5, 0.18]);
    b.box(metal, [p.x - 0.09, p.y + 1.42, p.z + 0.03], [0.07, 0.34, 0.08]);

    // Hydrant, mailbox, trash bags, plowed ridges.
    const red = new THREE.MeshLambertMaterial({ color: 0x7c2f28, flatShading: true });
    b.cylinder(red, [15.5, 0.5, -5.5], 0.12, 0.16, 0.7, 6);
    b.cylinder(red, [15.5, 0.9, -5.5], 0.02, 0.15, 0.14, 6);
    b.box(new THREE.MeshLambertMaterial({ color: 0x27406e, flatShading: true }), [-15, 0.8, 5.7], [0.55, 1.1, 0.5]);
    for (const [x, z, s] of [[-0.5, -11.6, 0.4], [-0.95, -11.9, 0.32], [11.6, -21, 0.42], [12.3, -20.8, 0.36], [1.1, -33, 0.4]]) b.cylinder(dark, [x, s * 0.55, z], s * 0.35, s, s * 1.2, 6);
    for (const [x, z, len] of [[-24, -4.75, 9], [16, -4.7, 10], [-31, 4.7, 9], [33, 4.75, 8]]) b.cylinder(snow, [x, 0.05, z], 0.3, 0.36, len, 5, { rot: [0, 0, Math.PI / 2] });

    // Cellar clutter.
    for (const [x, y, z, s] of [[6, -2.75, -17, 0.5], [6.7, -2.72, -17.2, 0.55], [1.6, -2.7, -17.8, 0.6]]) b.box(material('crate'), [x, y, z], [s, s, s], { fit: true });
    for (let i = 0; i < 5; i++) b.box(material('paper'), [5.8 + i * 0.62, -0.96, -18.65], [0.4, 0.26, 0.3], { fit: true });
  }

  #streetlights() {
    const b = this.batch;
    const pole = material('metal');
    this.lampFace = new THREE.MeshBasicMaterial({ color: 0xffb35c });
    for (const s of STREETLIGHTS) {
      const armZ = s.z + s.dir * 1.6;
      b.cylinder(pole, [s.x, 3, s.z], 0.07, 0.11, 6, 6);
      b.box(pole, [s.x, 5.95, s.z + s.dir * 0.8], [0.08, 0.08, 1.7]);
      b.box(pole, [s.x, 5.95, armZ], [0.34, 0.16, 0.7]);
      b.box(this.lampFace, [s.x, 5.85, armZ], [0.26, 0.06, 0.56]);

      const light = new THREE.PointLight(0xff9f45, 1, 19, 1.35);
      light.position.set(s.x, 5.5, armZ);
      this.root.add(light);

      const g = new THREE.ConeGeometry(2.9, 5.7, 10, 1, true);
      const colors = [];
      for (let i = 0; i < g.attributes.position.count; i++) colors.push(...(g.attributes.position.getY(i) > 0 ? [1, 0.52, 0.17] : [0, 0, 0]));
      g.setAttribute('color', new THREE.Float32BufferAttribute(colors, 3));
      const cone = new THREE.Mesh(g, new THREE.MeshBasicMaterial({
        vertexColors: true, transparent: true, blending: THREE.AdditiveBlending, depthWrite: false, side: THREE.DoubleSide, fog: false,
      }));
      cone.position.set(s.x, 2.95, armZ);
      this.root.add(cone);
      this.lampLights.push({ light, cone, flicker: s.flicker, level: 1 });
    }
  }

  #liquorNeon() {
    const store = BUILDINGS.find((k) => k.id === 'liquor');
    const cx = (store.x0 + store.x1) / 2;
    const add = (text, color, x, y, w) => {
      const { pixels, rows } = paintNeon(text, color);
      const map = toTexture(pixels);
      map.repeat.set(1, rows / 64);
      map.offset.set(0, 1 - rows / 64);
      const mat = new THREE.MeshBasicMaterial({ map, alphaTest: 0.4, side: THREE.DoubleSide });
      const m = new THREE.Mesh(new THREE.PlaneGeometry(w, (w * rows) / 64), mat);
      m.position.set(x, y, store.z0 - 0.34);
      m.rotation.y = Math.PI;
      this.root.add(m);
      this.neon.push({ mat, base: new THREE.Color(1, 1, 1) });
    };
    const backing = new THREE.Mesh(new THREE.BoxGeometry(10.4, 2, 0.2), new THREE.MeshLambertMaterial({ color: 0x191318, flatShading: true }));
    backing.position.set(cx, 4.5, store.z0 - 0.12);
    this.root.add(backing);
    add('LIQUOR', [255, 40, 62], cx, 4.5, 14);
    add('COLD BEER', [60, 170, 255], store.x0 + 3, 2.45, 3.4);
    add('LOTTERY', [80, 255, 130], store.x1 - 3, 2.45, 3);

    this.neonLight = new THREE.PointLight(0xff3350, 1, 17, 1.3);
    this.neonLight.position.set(cx, 4.2, store.z0 - 1.5);
    this.windowLight = new THREE.PointLight(0xffcf86, 1, 10, 1.4);
    this.windowLight.position.set(cx, 1.9, store.z0 - 1.1);
    this.root.add(this.neonLight, this.windowLight);

    // Painted reflection on the wet road.
    this.reflection = new THREE.Mesh(
      new THREE.PlaneGeometry(13, 8),
      new THREE.MeshBasicMaterial({ map: texture('blob'), color: 0xff2844, transparent: true, blending: THREE.AdditiveBlending, depthWrite: false, fog: false }),
    );
    this.reflection.rotation.x = -Math.PI / 2;
    this.reflection.position.set(cx, 0.03, 1.2);
    this.root.add(this.reflection);
  }

  #sky() {
    this.hemi = new THREE.HemisphereLight(0xffffff, 0x000000, 1);
    this.sun = new THREE.DirectionalLight(0xffffff, 1);
    this.scene.add(this.hemi, this.sun);
    this.scene.fog = new THREE.FogExp2(0x000000, 0.03);
    this.skyUniforms = { horizon: { value: new THREE.Color() }, zenith: { value: new THREE.Color() } };
    this.dome = new THREE.Mesh(
      new THREE.SphereGeometry(100, 12, 8),
      new THREE.ShaderMaterial({
        uniforms: this.skyUniforms,
        vertexShader: 'varying float vH; void main() { vH = normalize(position).y; gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.0); }',
        // Quantized bands, like an 8-bit sky texture.
        fragmentShader: 'uniform vec3 horizon; uniform vec3 zenith; varying float vH; void main() { float k = floor(clamp(vH * 1.6, 0.0, 1.0) * 12.0) / 12.0; gl_FragColor = vec4(mix(horizon, zenith, k), 1.0);\n#include <colorspace_fragment>\n}',
        side: THREE.BackSide,
        depthWrite: false,
        fog: false,
      }),
    );
    this.dome.renderOrder = -1;
    this.scene.add(this.dome);
  }

  #snowfall() {
    const count = 700;
    this.flakes = new Float32Array(count * 3);
    const random = rng(5);
    for (let i = 0; i < count; i++) this.flakes.set([random() * 30, random() * 12, random() * 30], i * 3);
    const g = new THREE.BufferGeometry();
    g.setAttribute('position', new THREE.BufferAttribute(new Float32Array(count * 3), 3));
    this.snow = new THREE.Points(g, new THREE.PointsMaterial({ color: 0xdfe6f2, size: 0.05, sizeAttenuation: true, transparent: true, opacity: 0.7 }));
    this.snow.frustumCulled = false;
    this.scene.add(this.snow);
  }

  /** `sky` comes from DayNight. `indoors` is 0 on the street and 1 in the cellar. */
  update(dt, sky, camera, indoors) {
    this.time += dt;
    this.indoors += (indoors - this.indoors) * Math.min(1, dt * 5);
    const outside = 1 - this.indoors;

    const fog = this.scene.fog;
    fog.color.setRGB(...sky.fog, THREE.SRGBColorSpace).multiplyScalar(0.15 + 0.85 * outside);
    fog.density = sky.fogDensity;
    this.skyUniforms.horizon.value.copy(fog.color);
    this.skyUniforms.zenith.value.copy(fog.color).multiplyScalar(0.42);
    this.dome.position.copy(camera.position);

    this.hemi.color.setRGB(...sky.ambient, THREE.SRGBColorSpace);
    this.hemi.groundColor.setRGB(...sky.ground, THREE.SRGBColorSpace);
    this.hemi.intensity = sky.ambientIntensity * 2 * (0.22 + 0.78 * outside);
    this.sun.color.setRGB(...sky.sun, THREE.SRGBColorSpace);
    this.sun.intensity = sky.sunIntensity * 2 * outside;
    this.sun.position.set(...sky.sunDir).multiplyScalar(50);

    for (const [i, l] of this.lampLights.entries()) {
      l.level = 1;
      if (l.flicker) {
        const n = Math.sin(this.time * 31) * Math.sin(this.time * 7.3) * Math.sin(this.time * 1.7);
        l.level = n > 0.32 ? 0.12 : 1;
      }
      l.light.intensity = 62 * sky.streetlight * l.level;
      const d = Math.hypot(camera.position.x - l.cone.position.x, camera.position.z - l.cone.position.z);
      // Fade the cone out as the camera walks into it, or its edge cuts across the view.
      const inside = Math.min(1, Math.max(0, (d - 2.6) / 3));
      l.cone.material.opacity = 0.17 * inside * sky.cone * l.level * Math.exp(-((d * fog.density * 0.8) ** 2));
      l.cone.visible = l.cone.material.opacity > 0.01;
      if (i === 0) this.lampFace.color.setRGB(1, 0.72, 0.4).multiplyScalar(0.35 + 0.65 * sky.streetlight);
    }

    const buzz = Math.sin(this.time * 47) * Math.sin(this.time * 3.1) > 0.9 ? 0.55 : 1;
    this.neonLevel = sky.neon * buzz;
    for (const n of this.neon) n.mat.color.copy(n.base).multiplyScalar(0.35 + 0.65 * this.neonLevel);
    this.neonLight.intensity = 34 * this.neonLevel;
    this.windowLight.intensity = 13 * (0.4 + 0.6 * sky.neon);
    this.reflection.material.opacity = 0.3 * this.neonLevel ** 2;

    this.snow.visible = this.indoors < 0.5;
    this.snow.material.opacity = 0.25 + 0.6 * sky.snowfall;
    if (this.snow.visible) this.#moveSnow(camera.position);
  }

  /** Snow wraps in a box that follows the camera. */
  #moveSnow(eye) {
    const out = this.snow.geometry.attributes.position;
    const f = this.flakes;
    const t = this.time;
    const wrap = (v, size) => ((v % size) + size) % size;
    for (let i = 0; i < f.length; i += 3) {
      const x = wrap(f[i] + t * 0.5 + Math.sin(t + i) * 0.25 - eye.x, 30) - 15;
      const y = wrap(f[i + 1] - t * 1.25 - eye.y, 12) - 5;
      const z = wrap(f[i + 2] + t * 0.2 - eye.z, 30) - 15;
      // A flake against the lens would be a white brick. Drop it out of sight.
      const close = x * x + y * y + z * z < 2.6;
      out.setXYZ(i / 3, eye.x + x, close ? -500 : eye.y + y, eye.z + z);
    }
    out.needsUpdate = true;
  }
}
