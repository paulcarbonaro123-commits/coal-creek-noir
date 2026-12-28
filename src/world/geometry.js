// Building blocks, merged per material so a whole level is a few dozen draw calls.
import * as THREE from 'three';
import { mergeGeometries } from 'three/addons/utils/BufferGeometryUtils.js';

const BEVEL = { most: 0.032, share: 0.16, least: 0.035 };

/** How far in from its corners a box of this size is worn. Slivers stay square: nobody could see it. */
export function bevelFor(w, h, d) {
  const thin = Math.min(w, h, d);
  return thin < BEVEL.least ? 0 : Math.min(BEVEL.most, thin * BEVEL.share);
}

/**
 * Box with UVs scaled so one texture repeat covers `scale` meters, or once per face if `fit`.
 * `bevel` in meters rounds its edges: the flat faces keep flat normals and the rim between them turns from one to the next,
 * so an edge catches light like something that has been handled. Left out, it suits the size. 0 is a plain box.
 */
export function boxGeometry(w, h, d, { scale = 2, fit = false, bevel = bevelFor(w, h, d) } = {}) {
  if (bevel > 0) return wornBox([w, h, d], bevel, fit ? null : scale);
  const g = new THREE.BoxGeometry(w, h, d);
  if (fit) return g;
  const uv = g.attributes.uv;
  const faces = [[d, h], [d, h], [w, d], [w, d], [w, h], [w, h]];
  for (let f = 0; f < 6; f++) {
    for (let i = f * 4; i < f * 4 + 4; i++) uv.setXY(i, (uv.getX(i) * faces[f][0]) / scale, (uv.getY(i) * faces[f][1]) / scale);
  }
  return g;
}

// The six faces: which axis they look down, which way, and which axes their picture runs along (same as BoxGeometry).
const FACES = [
  [0, 1, 2, -1, 1, 1], [0, -1, 2, 1, 1, 1], [1, 1, 0, 1, 2, -1], [1, -1, 0, 1, 2, 1], [2, 1, 0, 1, 1, 1], [2, -1, 0, -1, 1, 1],
];

/** 44 triangles: six faces, twelve edges, eight corners. */
function wornBox(size, r, scale) {
  const half = size.map((v) => v / 2);
  const pos = [];
  const nor = [];
  const uvs = [];
  const index = [];
  const known = new Int16Array(8 * 3 * 6).fill(-1); // corner, the way it faces, whose picture it carries
  const uvOn = ([, , u, us, v, vs], p) => {
    const s = p[u] * us + half[u];
    const t = p[v] * vs + half[v];
    return scale ? [s / scale, t / scale] : [s / size[u], t / size[v]];
  };
  const tri = (corners, face) => {
    // Wind it to face the way its normals do.
    const [a, b, c] = corners;
    const e = [0, 1, 2].map((k) => b.p[k] - a.p[k]);
    const f = [0, 1, 2].map((k) => c.p[k] - a.p[k]);
    const n = [e[1] * f[2] - e[2] * f[1], e[2] * f[0] - e[0] * f[2], e[0] * f[1] - e[1] * f[0]];
    const out = [0, 1, 2].reduce((sum, k) => sum + n[k] * (a.n[k] + b.n[k] + c.n[k]), 0) > 0;
    const f6 = FACES.indexOf(face);
    for (const v of out ? [a, b, c] : [a, c, b]) {
      const key = (v.id * 3 + v.axis) * 6 + f6;
      if (known[key] < 0) {
        known[key] = pos.length / 3;
        pos.push(...v.p);
        nor.push(...v.n);
        uvs.push(...uvOn(face, v.p));
      }
      index.push(known[key]);
    }
  };
  /** The corner (sx, sy, sz) as it sits on the face that looks along `axis`. */
  const at = (signs, axis) => ({ id: (signs[0] > 0 ? 1 : 0) + (signs[1] > 0 ? 2 : 0) + (signs[2] > 0 ? 4 : 0), axis, p: signs.map((s, k) => s * (half[k] - (k === axis ? 0 : r))), n: signs.map((s, k) => (k === axis ? s : 0)) });
  const faceOf = (axis, sign) => FACES[axis * 2 + (sign > 0 ? 0 : 1)];
  for (const face of FACES) {
    const [axis, sign, u, , v] = face;
    const c = (su, sv) => {
      const s = [0, 0, 0];
      s[axis] = sign;
      s[u] = su;
      s[v] = sv;
      return at(s, axis);
    };
    tri([c(-1, -1), c(1, -1), c(1, 1)], face);
    tri([c(-1, -1), c(1, 1), c(-1, 1)], face);
  }
  for (let along = 0; along < 3; along++) {
    const [a, b] = [0, 1, 2].filter((k) => k !== along);
    for (const sa of [-1, 1]) {
      for (const sb of [-1, 1]) {
        const c = (end, axis) => {
          const s = [0, 0, 0];
          s[along] = end;
          s[a] = sa;
          s[b] = sb;
          return at(s, axis);
        };
        const face = faceOf(a, sa);
        tri([c(-1, a), c(1, a), c(1, b)], face);
        tri([c(-1, a), c(1, b), c(-1, b)], face);
      }
    }
  }
  for (const x of [-1, 1]) for (const y of [-1, 1]) for (const z of [-1, 1]) tri([at([x, y, z], 0), at([x, y, z], 1), at([x, y, z], 2)], faceOf(1, y));
  const g = new THREE.BufferGeometry();
  g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3));
  g.setAttribute('normal', new THREE.Float32BufferAttribute(nor, 3));
  g.setAttribute('uv', new THREE.Float32BufferAttribute(uvs, 2));
  g.setIndex(index);
  return g;
}

/** A closed molding: `outline` is [out, up] points, swept `length` along x and centered on it. For cornices, sills and arches. */
export function moldingGeometry(outline, length, scale = 2) {
  const g = new THREE.ExtrudeGeometry(new THREE.Shape(outline.map(([x, y]) => new THREE.Vector2(x, y))), { depth: length, bevelEnabled: false, curveSegments: 1 });
  g.translate(0, 0, -length / 2).rotateY(-Math.PI / 2);
  const { position: p, uv } = g.attributes;
  for (let i = 0; i < uv.count; i++) uv.setXY(i, p.getX(i) / scale, (p.getY(i) + p.getZ(i)) / scale);
  return g;
}

/** Side silhouette pushed out to `width`, centered on z, with a small bevel. */
export function profileGeometry(points, width, { bevel = 0.05, scale = 2 } = {}) {
  const g = new THREE.ExtrudeGeometry(new THREE.Shape(points.map(([x, y]) => new THREE.Vector2(x, y))), {
    depth: width - bevel * 2, bevelEnabled: bevel > 0, bevelThickness: bevel, bevelSize: bevel, bevelOffset: -bevel, bevelSegments: 1,
  });
  g.translate(0, 0, -width / 2 + bevel);
  const uv = g.attributes.uv;
  for (let i = 0; i < uv.count; i++) uv.setXY(i, uv.getX(i) / scale, uv.getY(i) / scale);
  return g;
}

export class StaticBatch {
  constructor() {
    this.byMaterial = new Map();
    this.matrix = null;
  }

  /** Everything added inside `fn` is placed at a position and yaw. */
  at([x, y, z], yaw, fn) {
    const outer = this.matrix;
    const m = new THREE.Matrix4().makeRotationY(yaw).setPosition(x, y, z);
    this.matrix = outer ? outer.clone().multiply(m) : m;
    fn(this);
    this.matrix = outer;
    return this;
  }

  add(geometry, material) {
    // Everything shares corners where it can: smooth shapes are a fifth of the work that way.
    const g = geometry;
    if (!g.index) g.setIndex(Array.from({ length: g.attributes.position.count }, (_, i) => i));
    if (this.matrix) g.applyMatrix4(this.matrix);
    if (!this.byMaterial.has(material)) this.byMaterial.set(material, []);
    this.byMaterial.get(material).push(g);
    return g;
  }

  #place(g, [x, y, z], opts, material) {
    if (opts.rot) g.applyMatrix4(new THREE.Matrix4().makeRotationFromEuler(new THREE.Euler(...opts.rot)));
    g.translate(x, y, z);
    return this.add(g, material);
  }

  /** Box by center and size. opts: rot [x,y,z], scale, fit. */
  box(material, center, [w, h, d], opts = {}) {
    return this.#place(boxGeometry(w, h, d, opts), center, opts, material);
  }

  /** Box by corners. */
  span(material, min, max, opts = {}) {
    const size = max.map((v, i) => v - min[i]);
    return this.box(material, min.map((v, i) => v + size[i] / 2), size, opts);
  }

  cylinder(material, center, rTop, rBottom, height, sides = 12, opts = {}) {
    const g = new THREE.CylinderGeometry(rTop, rBottom, height, sides, 1, opts.open ?? false);
    const uv = g.attributes.uv;
    const s = opts.scale ?? 1;
    const around = Math.max(1, Math.round((Math.PI * 2 * Math.max(rTop, rBottom)) / s));
    if (!opts.fit) for (let i = 0; i < uv.count; i++) uv.setXY(i, uv.getX(i) * around, (uv.getY(i) * height) / s);
    return this.#place(g, center, opts, material);
  }

  profile(material, center, points, width, opts = {}) {
    return this.#place(profileGeometry(points, width, opts), center, opts, material);
  }

  /** Flat fan polygon at height y, for snow patches. */
  polygon(material, center, points, y, scale = 2) {
    const verts = [];
    for (let i = 0; i < points.length; i++) verts.push(center, points[(i + 1) % points.length], points[i]);
    const g = new THREE.BufferGeometry();
    g.setAttribute('position', new THREE.Float32BufferAttribute(verts.flatMap(([x, z]) => [x, y, z]), 3));
    g.setAttribute('normal', new THREE.Float32BufferAttribute(verts.flatMap(() => [0, 1, 0]), 3));
    g.setAttribute('uv', new THREE.Float32BufferAttribute(verts.flatMap(([x, z]) => [x / scale, z / scale]), 2));
    return this.add(g, material);
  }

  /** Mounded snow: a low dome over the polygon, feathered to nothing at the rim. */
  drift(material, center, outline, y, height = 0.09, scale = 2) {
    // Round the outline off, then let the wind nibble at it.
    const curve = new THREE.CatmullRomCurve3(outline.map(([x, z]) => new THREE.Vector3(x, 0, z)), true, 'catmullrom', 0.6);
    const count = outline.length * 5;
    const points = Array.from({ length: count }, (_, i) => {
      const p = curve.getPoint(i / count);
      const k = 1 + 0.03 * Math.sin(i * 1.1 + center[0]) + 0.03 * Math.sin(i * 0.6 + center[1]);
      return [center[0] + (p.x - center[0]) * k, center[1] + (p.z - center[1]) * k];
    });
    const ring = (k, h) => points.map(([x, z]) => [center[0] + (x - center[0]) * k, h, center[1] + (z - center[1]) * k]);
    const rings = [ring(1, 0.004), ring(0.82, height * 0.6), ring(0.5, height * 0.95)];
    const top = [center[0], height, center[1]];
    const verts = [];
    const n = points.length;
    for (let i = 0; i < n; i++) {
      const j = (i + 1) % n;
      for (let r = 0; r < 2; r++) verts.push(rings[r][i], rings[r + 1][i], rings[r][j], rings[r][j], rings[r + 1][i], rings[r + 1][j]);
      verts.push(rings[2][i], top, rings[2][j]);
    }
    const g = new THREE.BufferGeometry();
    g.setAttribute('position', new THREE.Float32BufferAttribute(verts.flatMap(([a, b, c]) => [a, y + b, c]), 3));
    g.setAttribute('uv', new THREE.Float32BufferAttribute(verts.flatMap(([a, , c]) => [a / scale, c / scale]), 2));
    g.computeVertexNormals();
    // Winding depends on which way the outline runs. Snow always faces up.
    const normal = g.attributes.normal;
    if (normal.getY(0) < 0) {
      const p = g.attributes.position;
      for (let i = 0; i < p.count; i += 3) {
        for (const attr of [p, g.attributes.uv]) {
          const a = Array.from({ length: attr.itemSize }, (_, k) => attr.getComponent(i + 1, k));
          for (let k = 0; k < attr.itemSize; k++) {
            attr.setComponent(i + 1, k, attr.getComponent(i + 2, k));
            attr.setComponent(i + 2, k, a[k]);
          }
        }
      }
      g.computeVertexNormals();
    }
    return this.add(g, material);
  }

  /** Cable through a list of points, sagging between them. */
  cable(material, points, radius = 0.028, sag = 0.18) {
    const path = [];
    points.forEach((p, i) => {
      path.push(new THREE.Vector3(...p));
      const n = points[i + 1];
      if (!n) return;
      const span = Math.hypot(n[0] - p[0], n[2] - p[2]);
      path.push(new THREE.Vector3((p[0] + n[0]) / 2, (p[1] + n[1]) / 2 - sag * Math.min(1, span / 4), (p[2] + n[2]) / 2));
    });
    return this.add(new THREE.TubeGeometry(new THREE.CatmullRomCurve3(path), path.length * 5, radius, 6), material);
  }

  build(parent) {
    const out = [];
    for (const [material, list] of this.byMaterial) {
      const mesh = new THREE.Mesh(mergeGeometries(list), material);
      if (!this.keepMatrices) mesh.matrixAutoUpdate = false;
      parent.add(mesh);
      out.push(mesh);
      list.forEach((g) => g.dispose());
    }
    this.byMaterial.clear();
    return out;
  }
}

/** Painted things cast and catch shadows. Glass, glows and anything see-through only catch them. */
export function castShadows(root) {
  root.traverse((o) => {
    if (!o.isMesh || !o.material?.isMeshStandardMaterial) return;
    o.receiveShadow = true;
    o.castShadow = !o.material.transparent;
  });
}

/** A group whose parts are merged per material: for things that move as one piece. */
export function assembly(fn) {
  const batch = new StaticBatch();
  fn(batch);
  const group = new THREE.Group();
  batch.build(group);
  return group;
}

/** Single movable box mesh. */
export function boxMesh(material, size, opts = {}) {
  return new THREE.Mesh(boxGeometry(...size, opts), material);
}

let dustClock = { value: 0 };
/** Seconds, for the dust in every beam at once. */
export const setDust = (t) => { dustClock.value = t; };

/** Dusty beam hanging down from the origin: soft at the silhouette, motes and mist turning in it, gone before it lands. */
export function lightShaft(color, rTop, rBottom, height) {
  const g = new THREE.CylinderGeometry(rTop, rBottom, height, 36, 6, true);
  g.translate(0, -height / 2, 0);
  return new THREE.Mesh(g, new THREE.ShaderMaterial({
    uniforms: { color: { value: new THREE.Color(color) }, opacity: { value: 0 }, height: { value: height }, time: dustClock },
    vertexShader: `varying vec3 vN; varying vec3 vV; varying vec3 vP;
      void main() {
        vec4 p = modelViewMatrix * vec4(position, 1.0);
        vN = normalMatrix * normal; vV = -p.xyz; vP = (modelMatrix * vec4(position, 1.0)).xyz;
        vP.y = position.y;
        gl_Position = projectionMatrix * p;
      }`,
    fragmentShader: `uniform vec3 color; uniform float opacity; uniform float height; uniform float time;
      varying vec3 vN; varying vec3 vV; varying vec3 vP;
      void main() {
        float rim = abs(dot(normalize(vN), normalize(vV)));
        float fall = clamp(1.0 + vP.y / height, 0.0, 1.0);
        // Slow swirls of mist crossing the beam.
        vec3 q = vP * vec3(1.3, 1.1, 1.3) + vec3(time * 0.16, time * 0.07, -time * 0.12);
        float mist = sin(q.x + sin(q.y * 1.7 + q.z)) * sin(q.z * 1.2 + sin(q.x * 0.8 - q.y)) * 0.5 + 0.5;
        float a = opacity * rim * rim * (rim * 0.6 + 0.4) * fall * fall * (1.1 + 0.75 * mist);
        #ifdef TONE_MAPPING
        gl_FragColor = vec4(color * a, 1.0);
        #else
        gl_FragColor = vec4(color * pow(a, 1.55) * 1.25, 1.0);
        #endif
      }`,
    transparent: true, blending: THREE.AdditiveBlending, depthWrite: false, side: THREE.DoubleSide,
  }));
}

/** Light leaning out of a high window onto the air in front of it. Faces +z, hangs from the origin. */
export function windowShaft(color, w, h, reach) {
  const g = new THREE.BufferGeometry();
  const verts = [];
  const uv = [];
  // Three sheets through the beam, so it has some body from any side.
  for (const k of [-0.32, 0, 0.32]) {
    const top = h * (0.5 + k * 0.5);
    const low = -h * (0.5 - k * 0.5);
    const a = [-w / 2, top, 0];
    const b = [w / 2, top, 0];
    const c = [-w * 0.95, low - reach * 0.78, reach];
    const d = [w * 0.95, low - reach * 0.78, reach];
    verts.push(...a, ...c, ...b, ...b, ...c, ...d);
    uv.push(0, 0, 0, 1, 1, 0, 1, 0, 0, 1, 1, 1);
  }
  g.setAttribute('position', new THREE.Float32BufferAttribute(verts, 3));
  g.setAttribute('uv', new THREE.Float32BufferAttribute(uv, 2));
  return new THREE.Mesh(g, new THREE.ShaderMaterial({
    uniforms: { color: { value: new THREE.Color(color) }, opacity: { value: 0 }, time: dustClock },
    vertexShader: 'varying vec2 vUv; varying vec3 vP; void main() { vUv = uv; vP = (modelMatrix * vec4(position, 1.0)).xyz; gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.0); }',
    fragmentShader: `uniform vec3 color; uniform float opacity; uniform float time; varying vec2 vUv; varying vec3 vP;
      void main() {
        float side = smoothstep(0.0, 0.28, vUv.x) * smoothstep(1.0, 0.72, vUv.x);
        float mist = sin(vP.x * 1.4 + time * 0.15 + sin(vP.y * 1.9)) * sin(vP.z * 1.3 - time * 0.1) * 0.5 + 0.5;
        float a = opacity * side * pow(1.0 - vUv.y, 1.7) * (0.75 + 0.5 * mist);
        #ifdef TONE_MAPPING
        gl_FragColor = vec4(color * a, 1.0);
        #else
        gl_FragColor = vec4(color * pow(a, 1.55) * 1.25, 1.0);
        #endif
      }`,
    transparent: true, blending: THREE.AdditiveBlending, depthWrite: false, side: THREE.DoubleSide,
  }));
}
