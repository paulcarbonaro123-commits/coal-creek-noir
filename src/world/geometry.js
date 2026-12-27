// Low-poly building blocks, merged per material so the whole street is a few dozen draw calls.
import * as THREE from 'three';
import { mergeGeometries } from 'three/addons/utils/BufferGeometryUtils.js';

/** Box with UVs scaled so one 64px texture covers `scale` meters, or once per face if `fit`. */
export function boxGeometry(w, h, d, { scale = 2, fit = false, rows = 64 } = {}) {
  const g = new THREE.BoxGeometry(w, h, d);
  const uv = g.attributes.uv;
  const faces = [[d, h], [d, h], [w, d], [w, d], [w, h], [w, h]];
  for (let f = 0; f < 6; f++) {
    for (let i = f * 4; i < f * 4 + 4; i++) {
      if (fit) uv.setY(i, 1 - (1 - uv.getY(i)) * (rows / 64));
      else uv.setXY(i, (uv.getX(i) * faces[f][0]) / scale, (uv.getY(i) * faces[f][1]) / scale);
    }
  }
  return g;
}

export class StaticBatch {
  constructor() {
    this.byMaterial = new Map();
  }

  add(geometry, material) {
    if (!this.byMaterial.has(material)) this.byMaterial.set(material, []);
    this.byMaterial.get(material).push(geometry);
    return geometry;
  }

  /** Box by center and size. opts: rot [x,y,z], scale, fit, rows. */
  box(material, [x, y, z], [w, h, d], opts = {}) {
    const g = boxGeometry(w, h, d, opts);
    if (opts.rot) g.applyMatrix4(new THREE.Matrix4().makeRotationFromEuler(new THREE.Euler(...opts.rot)));
    g.translate(x, y, z);
    return this.add(g, material);
  }

  /** Box by corners. */
  span(material, min, max, opts = {}) {
    const size = max.map((v, i) => v - min[i]);
    return this.box(material, min.map((v, i) => v + size[i] / 2), size, opts);
  }

  cylinder(material, [x, y, z], rTop, rBottom, height, sides = 7, opts = {}) {
    const g = new THREE.CylinderGeometry(rTop, rBottom, height, sides, 1, opts.open ?? false);
    if (opts.rot) g.applyMatrix4(new THREE.Matrix4().makeRotationFromEuler(new THREE.Euler(...opts.rot)));
    g.translate(x, y, z);
    return this.add(g, material);
  }

  /** Flat fan polygon at height y, for snow patches. */
  polygon(material, center, points, y, scale = 2) {
    const verts = [center, ...points];
    const g = new THREE.BufferGeometry();
    g.setAttribute('position', new THREE.Float32BufferAttribute(verts.flatMap(([x, z]) => [x, y, z]), 3));
    g.setAttribute('normal', new THREE.Float32BufferAttribute(verts.flatMap(() => [0, 1, 0]), 3));
    g.setAttribute('uv', new THREE.Float32BufferAttribute(verts.flatMap(([x, z]) => [x / scale, z / scale]), 2));
    const index = [];
    for (let i = 1; i <= points.length; i++) index.push(0, i === points.length ? 1 : i + 1, i);
    g.setIndex(index);
    return this.add(g, material);
  }

  /** Low-poly cable through a list of points, sagging between them. */
  cable(material, points, radius = 0.028, sag = 0.18) {
    const path = [];
    points.forEach((p, i) => {
      path.push(new THREE.Vector3(...p));
      const n = points[i + 1];
      if (!n) return;
      const span = Math.hypot(n[0] - p[0], n[2] - p[2]);
      path.push(new THREE.Vector3((p[0] + n[0]) / 2, (p[1] + n[1]) / 2 - sag * Math.min(1, span / 4), (p[2] + n[2]) / 2));
    });
    return this.add(new THREE.TubeGeometry(new THREE.CatmullRomCurve3(path), path.length * 5, radius, 4), material);
  }

  build(parent) {
    for (const [material, list] of this.byMaterial) {
      const mesh = new THREE.Mesh(mergeGeometries(list), material);
      mesh.matrixAutoUpdate = false;
      parent.add(mesh);
      list.forEach((g) => g.dispose());
    }
    this.byMaterial.clear();
  }
}

/** Single movable box mesh. */
export function boxMesh(material, size, opts = {}) {
  return new THREE.Mesh(boxGeometry(...size, opts), material);
}
