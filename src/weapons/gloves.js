// Lineman's Pipe-Grip Gloves: the pair in the trunk, and the hands you see on a pipe.
import * as THREE from 'three';
import { material, plain } from '../engine/textures.js';

const LEATHER = 0xa8763c;

/** One glove, palm toward +z, fingers up. Returns its three stages so the cutscene can add them in turn. */
function glove(side) {
  const root = new THREE.Group();
  const [body, pads, cuff] = [0, 1, 2].map(() => {
    const g = new THREE.Group();
    root.add(g);
    return g;
  });
  const hide = material('leather', { color: LEATHER });
  const rubber = plain(0x17181b, { roughness: 0.95 });
  const steel = material('metal');
  const put = (parent, geometry, mat, pos, rot = [0, 0, 0], scale = [1, 1, 1]) => {
    const m = new THREE.Mesh(geometry, mat);
    m.position.set(...pos);
    m.rotation.set(...rot);
    m.scale.set(...scale);
    parent.add(m);
  };
  put(body, new THREE.SphereGeometry(0.046, 20, 14), hide, [0, 0, 0], [0, 0, 0], [0.98, 1.12, 0.52]);
  for (let i = 0; i < 4; i++) {
    const x = (i - 1.5) * 0.0215;
    const len = [0.042, 0.052, 0.05, 0.036][side > 0 ? i : 3 - i];
    put(body, new THREE.CapsuleGeometry(0.0108, len, 5, 12), hide, [x, 0.058 + len * 0.42, 0.007], [0.22, 0, -x * 2.4]);
    put(pads, new THREE.BoxGeometry(0.016, len * 0.8, 0.007), rubber, [x * 1.08, 0.062 + len * 0.42, 0.0195], [0.22, 0, -x * 2.4]);
  }
  put(body, new THREE.CapsuleGeometry(0.0125, 0.036, 5, 12), hide, [side * -0.052, 0.012, 0.013], [0.2, 0, side * 0.85]);
  put(body, new THREE.CylinderGeometry(0.036, 0.047, 0.075, 20, 1, true), material('leather', { color: LEATHER, side: THREE.DoubleSide }), [0, -0.077, 0], [0, 0, 0], [1, 1, 0.72]);
  // Ribbed rubber across the palm, riveted at the corners.
  for (let i = 0; i < 5; i++) put(pads, new THREE.BoxGeometry(0.066 - Math.abs(i - 2) * 0.006, 0.0085, 0.009), rubber, [0, -0.026 + i * 0.0135, 0.0225]);
  for (const x of [-0.03, 0.03]) for (const y of [-0.034, 0.036]) put(pads, new THREE.SphereGeometry(0.0042, 10, 8), plain(0xb08a3a, { metalness: 0.7, roughness: 0.3 }), [x, y, 0.023]);
  // Strap, buckle and the hook that does the work.
  put(cuff, new THREE.CylinderGeometry(0.041, 0.043, 0.017, 20), rubber, [0, -0.058, 0], [0, 0, 0], [1, 1, 0.76]);
  put(cuff, new THREE.BoxGeometry(0.024, 0.024, 0.006), steel, [0, -0.058, 0.0345]);
  put(cuff, new THREE.TorusGeometry(0.014, 0.0034, 8, 16, Math.PI * 1.4), steel, [0, -0.033, 0.036], [0.3, 0, 0.6]);
  return { root, body, pads, cuff };
}

export function buildGloves() {
  const root = new THREE.Group();
  const pair = [-1, 1].map((side) => {
    const g = glove(side);
    g.root.position.set(side * 0.066, 0, side * 0.012);
    g.root.rotation.set(0, side * 0.3, side * -0.12);
    root.add(g.root);
    return g;
  });
  return { root, pair };
}

/** Bare leather first, then rubber, then steel. */
export function gloveStages({ root, pair }) {
  return {
    root, offset: [0, -0.012, 0], zoom: 1.12, spinner: null, out: [],
    in: pair.flatMap((g, i) => [[g.pads, 'barrel', [0, 0, 0.6]], [g.cuff, 'grip', [i ? 0.5 : -0.5, -0.2, 0]]]),
  };
}

/** A closed fist round a pipe that runs up through the origin. The back of the hand faces +z. */
export function buildClimbingHand(side) {
  const root = new THREE.Group();
  const hide = material('leather', { color: LEATHER });
  const put = (geometry, mat, pos, rot = [0, 0, 0], scale = [1, 1, 1]) => {
    const m = new THREE.Mesh(geometry, mat);
    m.position.set(...pos);
    m.rotation.set(...rot);
    m.scale.set(...scale);
    root.add(m);
  };
  for (let i = 0; i < 4; i++) put(new THREE.TorusGeometry(0.094, 0.0125, 8, 18, Math.PI * 1.25), hide, [0, (i - 1.5) * 0.025, 0], [Math.PI / 2, 0, side > 0 ? 0.35 : -0.35 - Math.PI * 0.25]);
  put(new THREE.SphereGeometry(0.052, 16, 12), hide, [side * 0.06, 0, 0.078], [0, side * 0.6, 0], [0.95, 1.05, 0.5]);
  put(new THREE.CylinderGeometry(0.036, 0.05, 0.12, 16), hide, [side * 0.082, -0.075, 0.118], [0.75, 0, side * 0.35]);
  put(new THREE.CylinderGeometry(0.052, 0.062, 0.24, 16), material('cloth', { color: 0x6d5d42 }), [side * 0.122, -0.2, 0.228], [0.75, 0, side * 0.35]);
  root.visible = false;
  return root;
}
