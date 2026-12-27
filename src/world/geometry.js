// Building blocks, merged per material so a whole level is a few dozen draw calls.
import * as THREE from 'three';
import { mergeGeometries } from 'three/addons/utils/BufferGeometryUtils.js';

/** Box with UVs scaled so one texture repeat covers `scale` meters, or once per face if `fit`. */
export function boxGeometry(w, h, d, { scale = 2, fit = false } = {}) {
  const g = new THREE.BoxGeometry(w, h, d);
  if (fit) return g;
  const uv = g.attributes.uv;
  const faces = [[d, h], [d, h], [w, d], [w, d], [w, h], [w, h]];
  for (let f = 0; f < 6; f++) {
    for (let i = f * 4; i < f * 4 + 4; i++) uv.setXY(i, (uv.getX(i) * faces[f][0]) / scale, (uv.getY(i) * faces[f][1]) / scale);
  }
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
    const g = geometry.index ? geometry.toNonIndexed() : geometry;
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

/** Dusty beam hanging down from the origin: soft at the silhouette, gone before it lands. */
export function lightShaft(color, rTop, rBottom, height) {
  const g = new THREE.CylinderGeometry(rTop, rBottom, height, 28, 1, true);
  g.translate(0, -height / 2, 0);
  return new THREE.Mesh(g, new THREE.ShaderMaterial({
    uniforms: { color: { value: new THREE.Color(color) }, opacity: { value: 0 }, height: { value: height } },
    vertexShader: 'varying vec3 vN; varying vec3 vV; varying float vH; void main() { vec4 p = modelViewMatrix * vec4(position, 1.0); vN = normalMatrix * normal; vV = -p.xyz; vH = position.y; gl_Position = projectionMatrix * p; }',
    fragmentShader: 'uniform vec3 color; uniform float opacity; uniform float height; varying vec3 vN; varying vec3 vV; varying float vH; void main() { float rim = abs(dot(normalize(vN), normalize(vV))); float fall = clamp(1.0 + vH / height, 0.0, 1.0); gl_FragColor = vec4(color * opacity * rim * rim * rim * fall * fall * 1.7, 1.0); }',
    transparent: true, blending: THREE.AdditiveBlending, depthWrite: false, side: THREE.DoubleSide,
  }));
}
