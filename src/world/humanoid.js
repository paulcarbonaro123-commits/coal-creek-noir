// Articulated people. createHumanoidCharacter() builds a jointed rig with real proportions;
// the pose functions below move it: breathing, walking, watching, arguing, aiming, falling.
import * as THREE from 'three';
import { material, plain, spriteTexture } from '../engine/textures.js';
import { artTexture } from '../engine/signage.js';
import { StaticBatch } from './geometry.js';

// Joint heights in meters for a 1.78 m adult.
export const JOINTS = {
  hip: 0.93, knee: 0.44, thigh: 0.45, calf: 0.4, shoulder: 0.45, upperArm: 0.29, forearm: 0.26, neck: 0.53, spine: 0.96,
};
const TAU = Math.PI * 2;
const clamp = (v, a, b) => Math.max(a, Math.min(b, v));

/** 128x128 shaded face, front projection: eyes, brows, nose shadow, mouth, stubble. */
function faceTexture({ skin, brow, stubble = 0, age = 0.4, eyes = '#4a4038', lips = 0.35, scar = false }) {
  const rgb = (c, k = 1) => `rgb(${c.map((v) => Math.min(255, v * k) | 0).join(' ')})`;
  const key = `face:${skin}:${brow}:${stubble}:${age}:${eyes}:${lips}:${scar}`;
  return artTexture(key, 128, 128, (g, w, h, random) => {
    g.fillStyle = rgb(skin);
    g.fillRect(0, 0, w, h);
    const shade = (x, y, rx, ry, color, a) => {
      g.save();
      g.translate(x, y);
      g.scale(1, ry / rx);
      const r = g.createRadialGradient(0, 0, 0, 0, 0, rx);
      r.addColorStop(0, color.replace(')', ` / ${a})`));
      r.addColorStop(1, color.replace(')', ' / 0)'));
      g.fillStyle = r;
      g.fillRect(-rx, -rx, rx * 2, rx * 2);
      g.restore();
    };
    const dark = 'rgb(58 30 26)';
    // Planes of the skull: temples, cheek hollows, brow ridge, under the lip.
    for (const s of [-1, 1]) {
      shade(64 + s * 46, 46, 20, 34, dark, 0.4);
      shade(64 + s * 32, 84, 15, 24, dark, 0.2 + age * 0.28);
      shade(64 + s * 25, 71, 13, 8, 'rgb(190 84 66)', 0.32); // cold cheeks
      shade(64 + s * 18, 52, 15, 11, dark, 0.52); // eye socket
      shade(64 + s * 6, 62, 6, 18, dark, 0.34); // side of the nose
    }
    shade(64, 60, 5, 20, 'rgb(255 226 200)', 0.32);
    shade(64, 78, 13, 5, dark, 0.6);
    shade(64, 101, 17, 6, dark, 0.32);
    shade(64, 24, 34, 14, 'rgb(255 226 200)', 0.18);
    for (const s of [-1, 1]) {
      const x = 64 + s * 18;
      g.fillStyle = '#d9d0c4';
      g.beginPath();
      g.ellipse(x, 54, 8, 3.7, s * 0.06, 0, 7);
      g.fill();
      g.fillStyle = eyes;
      g.beginPath();
      g.arc(x, 54, 3.5, 0, 7);
      g.fill();
      g.fillStyle = '#0c0a0a';
      g.beginPath();
      g.arc(x, 54, 1.8, 0, 7);
      g.fill();
      g.fillStyle = 'rgb(255 255 255 / 0.85)';
      g.fillRect(x - 2, 52, 1.6, 1.6);
      // Heavy upper lid, tired lower one.
      g.strokeStyle = 'rgb(38 20 18 / 0.9)';
      g.lineWidth = 2.4;
      g.beginPath();
      g.ellipse(x, 54.4, 8.6, 4.8, s * 0.06, Math.PI * 1.05, Math.PI * 1.95);
      g.stroke();
      g.strokeStyle = `rgb(70 36 32 / ${0.3 + age * 0.4})`;
      g.lineWidth = 1.4;
      g.beginPath();
      g.ellipse(x, 55, 9, 6.5, 0, 0.25, Math.PI - 0.25);
      g.stroke();
      // Brows, hair by hair.
      g.strokeStyle = rgb(brow, 0.8);
      g.lineWidth = 1.3;
      for (let i = 0; i < 22; i++) {
        const t = i / 21;
        const bx = 64 + s * (8 + t * 20);
        const by = 45 - Math.sin(t * 2.3) * 3.6 + random() * 1.6;
        g.beginPath();
        g.moveTo(bx, by + 1.6);
        g.lineTo(bx + s * 3.6, by - 1.6);
        g.stroke();
      }
      g.fillStyle = 'rgb(44 20 18 / 0.75)';
      g.beginPath();
      g.ellipse(64 + s * 4.6, 77.5, 2.3, 1.5, 0, 0, 7);
      g.fill();
    }
    g.fillStyle = `rgb(142 72 64 / ${0.35 + lips})`;
    g.beginPath();
    g.moveTo(50, 92);
    g.quadraticCurveTo(58, 88, 64, 90);
    g.quadraticCurveTo(70, 88, 78, 92);
    g.quadraticCurveTo(64, 99.5, 50, 92);
    g.fill();
    g.strokeStyle = 'rgb(52 22 20 / 0.9)';
    g.lineWidth = 1.7;
    g.beginPath();
    g.moveTo(49, 92.4);
    g.quadraticCurveTo(64, 94.6, 79, 92.4);
    g.stroke();
    if (age > 0.5) {
      g.strokeStyle = 'rgb(74 38 32 / 0.4)';
      g.lineWidth = 1.2;
      for (const s of [-1, 1]) {
        g.beginPath();
        g.moveTo(64 + s * 11, 78);
        g.quadraticCurveTo(64 + s * 19, 86, 64 + s * 19, 97);
        g.stroke();
      }
      for (const y of [27, 32, 37]) {
        g.beginPath();
        g.moveTo(44, y);
        g.quadraticCurveTo(64, y - 3, 84, y);
        g.stroke();
      }
    }
    for (let i = 0; i < stubble * 2600; i++) {
      const x = 22 + random() * 84;
      const y = 74 + random() * 50;
      const jaw = y > 100 || Math.abs(x - 64) > 24 || (y > 80 && y < 89 && Math.abs(x - 64) < 18);
      if (!jaw && random() < 0.75) continue;
      g.fillStyle = rgb(brow, 0.75).replace(')', ' / 0.5)');
      g.fillRect(x, y, 1.1, 1.5);
    }
    if (scar) {
      g.strokeStyle = 'rgb(226 164 146 / 0.9)';
      g.lineWidth = 2;
      g.beginPath();
      g.moveTo(88, 34);
      g.lineTo(80, 60);
      g.lineTo(84, 82);
      g.stroke();
    }
  }, { grime: 0.12, swatch: skin });
}

/** Cranium, brow, cheekbones, jaw and chin, sculpted from one sphere. */
function headGeometry({ jaw = 1, width = 1 } = {}) {
  const g = new THREE.SphereGeometry(1, 24, 20);
  const p = g.attributes.position;
  const uv = g.attributes.uv;
  for (let i = 0; i < p.count; i++) {
    let x = p.getX(i);
    const y = p.getY(i);
    let z = p.getZ(i);
    const front = Math.max(0, z);
    // Narrow to the jaw below the cheekbones, then pull a chin forward.
    const low = Math.max(0, -y - 0.12);
    x *= 1 - low * low * 0.62 / jaw;
    z *= 1 - low * 0.12;
    if (z < 0) z *= 1 - low * 0.45;
    const cheek = Math.exp(-(((y + 0.12) / 0.26) ** 2)) * front;
    x *= 1 + cheek * 0.05;
    // The face is flatter than a ball, with a ridge at the brow and hollows at the eyes.
    if (z > 0.55) z = 0.55 + (z - 0.55) * 0.55;
    z += Math.exp(-(((y - 0.2) / 0.09) ** 2)) * front * 0.05;
    z -= Math.exp(-(((y - 0.06) / 0.1) ** 2)) * Math.exp(-(((Math.abs(x) - 0.34) / 0.18) ** 2)) * front * 0.1;
    z += Math.exp(-(((y + 0.86) / 0.18) ** 2)) * Math.exp(-((x / 0.3) ** 2)) * front * 0.32 * jaw;
    z += Math.exp(-(((y + 0.46) / 0.1) ** 2)) * Math.exp(-((x / 0.2) ** 2)) * front * 0.06; // lips
    // Project the painted face from the front; the back of the skull reads edge skin.
    uv.setXY(i, z > -0.05 ? clamp(0.5 + x * 0.47, 0.02, 0.98) : 0.03, clamp(0.5 + y * 0.49, 0.01, 0.99));
    p.setXYZ(i, x * 0.082 * width, y * 0.122, z * 0.098);
  }
  g.computeVertexNormals();
  return g;
}

/** Tapered, rounded limb hanging down from its joint. */
function limbGeometry(rTop, rBottom, length, { flat = 1, sides = 12 } = {}) {
  const points = [];
  for (let i = 0; i <= 4; i++) {
    const a = (i / 4) * (Math.PI / 2);
    points.push(new THREE.Vector2(Math.cos(a) * rTop, Math.sin(a) * rTop * 0.8));
  }
  points.reverse();
  // A little muscle a third of the way down.
  for (const [t, k] of [[0.18, 1.05], [0.36, 1.06], [0.6, 1.01], [0.85, 0.99], [1, 1]]) points.push(new THREE.Vector2((rTop + (rBottom - rTop) * t) * k, -length * t));
  points.push(new THREE.Vector2(rBottom * 0.7, -length - rBottom * 0.5), new THREE.Vector2(0.001, -length - rBottom * 0.7));
  const g = new THREE.LatheGeometry(points.reverse(), sides);
  g.scale(1, 1, flat);
  return g;
}

/** Elliptical tube through [y, halfWidth, halfDepth, zOffset] rings. `open` leaves a gap at the front. */
function shellGeometry(rings, { open = 0, sides = 22, uvScale = 0.5 } = {}) {
  const pos = [];
  const uv = [];
  const index = [];
  const span = TAU - open;
  for (const [y, w, d, oz = 0] of rings) {
    for (let i = 0; i <= sides; i++) {
      const a = open / 2 + (span * i) / sides;
      pos.push(Math.sin(a) * w, y, Math.cos(a) * d + oz);
      uv.push((i / sides) * (1 / uvScale), y / uvScale);
    }
  }
  const row = sides + 1;
  const rising = rings[1][0] > rings[0][0];
  for (let r = 0; r < rings.length - 1; r++) {
    for (let i = 0; i < sides; i++) {
      const a = r * row + i;
      if (rising) index.push(a, a + 1, a + row, a + 1, a + row + 1, a + row);
      else index.push(a, a + row, a + 1, a + 1, a + row, a + row + 1);
    }
  }
  const g = new THREE.BufferGeometry();
  g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3));
  g.setAttribute('uv', new THREE.Float32BufferAttribute(uv, 2));
  g.setIndex(index);
  g.computeVertexNormals();
  return g;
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
    skin: [196, 148, 122], brow: [58, 42, 34], hairColor: 0x3a2a22, hair: 'short', hat: 'none', hatColor: 0x6e2c28, beard: 0,
    stubble: 0.3, age: 0.4, build: 1, height: 1, jaw: 1, scar: false, eyes: '#4a4038', extras: [], ...options,
  };
  const fit = OUTFITS[o.outfit];
  const has = (name) => o.extras.includes(name);
  const cloth = material(fit.fabric, { color: o.coat, side: THREE.DoubleSide });
  const shirt = material('cloth', { color: o.shirt });
  const denim = material(o.pantsFabric, { color: o.pants });
  const boot = material('leather', { color: o.boots });
  const glove = material('leather', { color: o.gloves });
  const skin = material('skin', { color: new THREE.Color(...o.skin.map((v, i) => Math.min(1, v / [196, 148, 122][i]))).getHex() });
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
    put(knee, boot, new THREE.CylinderGeometry(0.066, 0.06, 0.17, 12), 0, -JOINTS.calf + 0.03, 0);
    const ankle = joint(knee, 0, -JOINTS.calf + 0.01);
    const sole = new THREE.CapsuleGeometry(0.052, 0.15, 4, 10);
    sole.rotateX(Math.PI / 2);
    sole.scale(0.92, 0.82, 1);
    put(ankle, boot, sole, 0, -0.02, 0.055);
    put(ankle, plain(0x0c0b0b, { roughness: 0.95 }), new THREE.BoxGeometry(0.1, 0.022, 0.27), 0, -0.05, 0.05);
    put(ankle, boot, new THREE.SphereGeometry(0.056, 10, 8), 0, -0.004, -0.015);
    return { hip, knee, ankle };
  });

  // Spine and chest. The shirt sits under whatever coat hangs open over it.
  const chest = joint(hips, 0, 0.06);
  put(chest, shirt, shellGeometry([[-0.02, 0.145 * B, 0.1 * B], [0.12, 0.148 * B, 0.103 * B], [0.28, 0.172 * B, 0.115 * B], [0.4, 0.172 * B, 0.105 * B], [0.47, 0.1, 0.075], [0.5, 0.055, 0.05]]));
  const P = fit.puff;
  const body = [
    [0.0, 0.168 * B * P, 0.128 * B * P], [0.12, 0.166 * B * P, 0.127 * B * P], [0.26, 0.186 * B * P, 0.138 * B * P], [0.37, 0.196 * B * P, 0.13 * B * P],
    [0.44, 0.172 * B, 0.108 * B], [0.485, 0.105, 0.085], [0.51, 0.074, 0.072],
  ];
  put(chest, cloth, shellGeometry(body, { open: fit.open }));
  // Rounded shoulders carry the coat past the ribcage.
  for (const s of [-1, 1]) {
    const cap = new THREE.SphereGeometry(0.083 * fit.sleeve, 14, 10);
    cap.scale(1.05, 0.86, 1);
    put(chest, cloth, cap, s * 0.186 * B, 0.415, 0);
  }

  // Skirt of the coat. It hangs from the hips and swings on its own joint.
  const hem = joint(hips, 0, 0.1);
  const drop = fit.hem;
  const flare = o.outfit === 'trench' ? 0.075 : 0.012;
  put(hem, cloth, shellGeometry([
    [0.06, 0.17 * B * P, 0.13 * B * P], [-0.06, 0.182 * B * P, 0.142 * B * P], [drop * 0.55 - 0.1, (0.19 + flare * 0.6) * B * P, (0.15 + flare * 0.6) * B * P], [drop - 0.1, (0.19 + flare) * B * P, (0.152 + flare) * B * P, -0.01],
  ], { open: fit.open * 1.25 }));
  if (o.outfit === 'trench') {
    put(hips, cloth, shellGeometry([[0.07, 0.186 * B, 0.142 * B], [0.115, 0.182 * B, 0.14 * B]], { open: 0.8 }));
    for (const s of [-1, 1]) put(hips, cloth, new THREE.BoxGeometry(0.035, 0.24, 0.012), s * 0.085, 0, 0.142 * B, [0.05, 0, s * 0.16]); // loose belt ends
  }
  if (o.outfit === 'parka' || o.outfit === 'workcoat') {
    for (const s of [-1, 1]) put(hem, cloth, new THREE.BoxGeometry(0.11, 0.12, 0.03), s * 0.115 * B * P, -0.1, 0.145 * B * P, [-0.08, s * 0.45, 0]);
    put(chest, plain(0x1a1a1c, { metalness: 0.4, roughness: 0.4 }), new THREE.BoxGeometry(0.012, 0.42, 0.012), 0, 0.2, 0.134 * B * P + 0.004, [-0.03, 0, 0]);
  }

  // Collar.
  if (fit.collar === 'lapel') {
    put(chest, cloth, shellGeometry([[0.44, 0.115, 0.1, -0.005], [0.53, 0.098, 0.094, -0.012], [0.575, 0.112, 0.104, -0.018]], { open: 1.3 }));
    for (const s of [-1, 1]) {
      const lapel = new THREE.BoxGeometry(0.075, 0.25, 0.014);
      put(chest, cloth, lapel, s * 0.092, 0.35, 0.128 * B, [-0.12, s * 0.42, s * 0.3]);
    }
  } else if (fit.collar === 'hood') {
    const down = o.hat !== 'hood';
    const roll = new THREE.TorusGeometry(0.088, down ? 0.044 : 0.03, 8, 18);
    roll.rotateX(Math.PI / 2 + 0.24);
    roll.scale(1.1, 1, 1);
    put(chest, cloth, roll, 0, 0.5, -0.012);
    if (down) {
      const bag = new THREE.SphereGeometry(0.105, 12, 10);
      bag.scale(1.1, 0.8, 0.62);
      put(chest, cloth, bag, 0, 0.45, -0.115);
    }
    if (o.outfit === 'hoodie') for (const s of [-1, 1]) put(chest, plain(0xb9b4a6), new THREE.CylinderGeometry(0.004, 0.004, 0.17, 5), s * 0.035, 0.385, 0.13 * B * P, [-0.16, 0, 0]);
  } else {
    put(chest, cloth, shellGeometry([[0.46, 0.09, 0.084], [0.535, 0.078, 0.08], [0.52, 0.102, 0.1]], { open: 0.9 }));
  }
  if (has('holster')) {
    const strap = plain(0x2a1c12, { roughness: 0.5 });
    for (const s of [-1, 1]) put(chest, strap, new THREE.BoxGeometry(0.024, 0.32, 0.01), s * 0.075, 0.32, 0.122 * B, [-0.12, 0, s * 0.22]);
    put(chest, strap, new THREE.BoxGeometry(0.05, 0.17, 0.075), 0.142 * B, 0.17, 0.07, [0.2, 0, 0.1]);
    put(chest, plain(0x15161a, { metalness: 0.5 }), new THREE.BoxGeometry(0.03, 0.075, 0.04), 0.15 * B, 0.27, 0.095, [0.5, 0, 0.1]);
  }

  // Arms: shoulder -> elbow -> hand.
  const arms = [-1, 1].map((s) => {
    const shoulder = joint(chest, s * 0.196 * B, 0.415);
    put(shoulder, cloth, limbGeometry(0.066 * fit.sleeve, 0.053 * fit.sleeve, JOINTS.upperArm));
    const elbow = joint(shoulder, 0, -JOINTS.upperArm);
    put(elbow, cloth, limbGeometry(0.056 * fit.sleeve, 0.046 * fit.sleeve, JOINTS.forearm - 0.03));
    put(elbow, cloth, new THREE.CylinderGeometry(0.05 * fit.sleeve, 0.053 * fit.sleeve, 0.045, 12), 0, -JOINTS.forearm + 0.05, 0); // cuff
    const hand = joint(elbow, 0, -JOINTS.forearm);
    const palm = new THREE.SphereGeometry(0.043, 10, 8);
    palm.scale(0.62, 1.12, 0.95);
    put(hand, glove, palm, 0, -0.035, 0.004);
    for (let f = 0; f < 4; f++) put(hand, glove, new THREE.CapsuleGeometry(0.0105, 0.05, 3, 6), 0, -0.088 + Math.abs(f - 1.4) * 0.006, -0.026 + f * 0.0185, [0.24, 0, -s * 0.12]);
    put(hand, glove, new THREE.CapsuleGeometry(0.012, 0.036, 3, 6), -s * 0.012, -0.04, 0.046, [0.75, 0, 0]);
    return { shoulder, elbow, hand };
  });

  // Neck and head.
  const neck = joint(chest, 0, 0.5);
  const thick = 1 + (B - 1) * 0.5;
  put(neck, skin, new THREE.CylinderGeometry(0.05 * thick, 0.06 * thick, 0.13, 12), 0, 0.03, -0.004);
  const head = joint(neck, 0, 0.17, 0.012);
  // Skull, hair, hat and ears grow together, so nothing pokes through on a big man.
  head.scale.set(1 + (B - 1) * 0.34, 1 + (B - 1) * 0.2, 1 + (B - 1) * 0.26);
  const face = new THREE.Mesh(
    headGeometry({ jaw: o.jaw, width: 0.98 }),
    new THREE.MeshStandardMaterial({ map: faceTexture(o), roughness: 0.62 }),
  );
  head.add(face);
  // Nose: bridge, tip and wings.
  const nose = new THREE.ConeGeometry(0.0165, 0.052, 8);
  nose.scale(0.86, 1, 0.9);
  put(head, skin, nose, 0, -0.004, 0.071, [-0.36, 0, 0]);
  const tip = new THREE.SphereGeometry(0.0125, 8, 6);
  put(head, skin, tip, 0, -0.026, 0.081);
  for (const s of [-1, 1]) {
    put(head, skin, new THREE.SphereGeometry(0.0085, 6, 5), s * 0.011, -0.029, 0.072);
    const ear = new THREE.SphereGeometry(0.024, 8, 8);
    ear.scale(0.36, 1.15, 0.72);
    put(head, skin, ear, s * 0.081, -0.008, -0.008, [0, s * 0.35, 0]);
  }

  const hairMat = material('hair', { color: o.hairColor });
  const cap = (scale, theta, y = 0, z = 0, tilt = 0) => {
    const g = new THREE.SphereGeometry(1, 18, 12, 0, TAU, 0, theta);
    g.scale(...scale);
    return [g, 0, y, z, [tilt, 0, 0]];
  };
  if (o.hair !== 'none' && o.hat !== 'hood') {
    put(head, hairMat, ...cap([0.088, 0.128, 0.104], 1.5, 0.004, -0.008, -0.42));
    if (o.hair === 'bob') {
      put(head, hairMat, shellGeometry([[-0.115, 0.082, 0.07, -0.03], [-0.03, 0.095, 0.092, -0.024], [0.06, 0.09, 0.098, -0.016]], { open: 2.5 }));
      put(head, hairMat, new THREE.BoxGeometry(0.1, 0.03, 0.02), 0.022, 0.076, 0.074, [-0.3, 0, -0.32]);
    } else {
      put(head, hairMat, shellGeometry([[-0.055, 0.074, 0.074, -0.026], [0.03, 0.087, 0.096, -0.014]], { open: 2.7 }));
    }
  }
  if (o.beard > 0) {
    const g = new THREE.SphereGeometry(1, 14, 10, 0, TAU, Math.PI * 0.6, Math.PI * 0.4);
    g.scale(0.066 * o.jaw, 0.118 + o.beard * 0.03, 0.082);
    put(head, hairMat, g, 0, -0.012, 0.018);
    put(head, hairMat, new THREE.BoxGeometry(0.056, 0.012, 0.014), 0, -0.042, 0.076); // mustache
  }
  if (o.hat === 'beanie') {
    const knit = material('knit', { color: o.hatColor });
    put(head, knit, ...cap([0.095, 0.142, 0.112], 1.42, 0.012, -0.007, -0.16));
    const roll = new THREE.TorusGeometry(0.093, 0.0165, 8, 20);
    roll.rotateX(Math.PI / 2);
    roll.scale(1, 1.5, 1.16);
    put(head, knit, roll, 0, 0.046, -0.006, [-0.16, 0, 0]);
  } else if (o.hat === 'cap') {
    const twill = material('cloth', { color: o.hatColor });
    put(head, twill, ...cap([0.093, 0.126, 0.11], 1.46, 0.016, -0.004, -0.1));
    const brim = new THREE.CylinderGeometry(0.086, 0.09, 0.009, 16, 1, false, -Math.PI / 2, Math.PI);
    brim.scale(0.95, 1, 1.15);
    put(head, twill, brim, 0, 0.045, 0.072, [0.14, 0, 0]);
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
  root.add(shadow);

  return {
    root, hips, chest, hem, neck, head, arms, legs, shadow, held, options: o,
    phase: 0, swing: 0, time: Math.random() * 20, look: { yaw: 0, pitch: 0 }, flinch: 0, fall: 0,
    base: { lean: 0, hunch: 0, hips: 0 },
  };
}

/** The named cast. */
export const CAST = {
  howard: { outfit: 'trench', coat: 0x5a4a34, shirt: 0xb8b0a0, pants: 0x2a2a30, pantsFabric: 'cloth', build: 1.05, height: 1.03, hair: 'short', hairColor: 0x6a655e, brow: [84, 78, 72], age: 0.85, stubble: 0.85 },
  walt: { outfit: 'workcoat', coat: 0x7c6238, pants: 0x3a3d46, hat: 'cap', hatColor: 0x37503a, build: 1.18, hairColor: 0x8a8580, brow: [128, 122, 116], beard: 0.5, age: 0.9, stubble: 0.4 },
  denny: { outfit: 'parka', coat: 0x35506e, hat: 'beanie', hatColor: 0x8d332a, skin: [206, 160, 134], age: 0.7, stubble: 0.7 },
  customer: { outfit: 'hoodie', coat: 0x574c42, pants: 0x38352f, hat: 'hood', hatColor: 0x3a3632, extras: ['bag'], stubble: 0.8 },
  lookout: { outfit: 'parka', coat: 0x3d4a3a, hat: 'hood', hatColor: 0x24291f, build: 1.1, extras: ['flashlight'], stubble: 0.8 },
  jess: { outfit: 'trench', coat: 0x23262e, shirt: 0x8d8a80, pants: 0x1c1e24, pantsFabric: 'cloth', build: 0.88, height: 0.96, jaw: 0.84, hair: 'bob', hairColor: 0x6b3320, brow: [84, 44, 30], skin: [212, 166, 142], stubble: 0, age: 0.35, lips: 0.55, eyes: '#3f5a4c', extras: ['holster', 'bettingSlip'] },
  miles: { outfit: 'parka', coat: 0xa06a2c, pants: 0x4a4436, build: 0.94, height: 0.97, jaw: 0.88, hair: 'short', hairColor: 0x2a1d16, skin: [168, 118, 88], brow: [36, 26, 22], stubble: 0.05, age: 0.1, extras: ['glasses', 'clipboard'] },
  earl: { outfit: 'workcoat', coat: 0x4a4038, pants: 0x35333a, hat: 'cap', hatColor: 0x6d5a34, build: 1.1, hairColor: 0xa39d94, brow: [150, 142, 132], beard: 0.8, age: 1, stubble: 0.3 },
  gus: { outfit: 'flannel', coat: 0x9a3a30, shirt: 0xb6ae9c, pants: 0x3c4454, hat: 'beanie', hatColor: 0x2f3b34, skin: [150, 104, 78], brow: [40, 32, 28], age: 0.8, stubble: 0.5 },
  dale: { outfit: 'workcoat', coat: 0xb07424, pants: 0x34363c, hat: 'cap', hatColor: 0x20242a, build: 1.24, beard: 0.7, hairColor: 0x5a3820, brow: [92, 58, 36], age: 0.6, stubble: 0.6 },
  ronnie: { outfit: 'hoodie', coat: 0x46525c, pants: 0x2c3038, hat: 'beanie', hatColor: 0xb0812c, build: 0.94, age: 0.45, stubble: 0.7 },
  luther: { outfit: 'workcoat', coat: 0x2f3f58, pants: 0x23262e, hat: 'cap', hatColor: 0x1f2b40, build: 1.12, hairColor: 0xb8b2a8, skin: [118, 80, 60], brow: [150, 144, 136], beard: 0.35, age: 0.85, stubble: 0.3, extras: ['clipboard'] },
  mercer: { outfit: 'flannel', coat: 0x6a5232, shirt: 0xc2b89c, pants: 0x3a3630, pantsFabric: 'cloth', build: 0.96, height: 1.02, hair: 'short', hairColor: 0x3a281c, brow: [58, 42, 30], age: 0.35, stubble: 0.45, extras: ['glasses'] },
  halvorsen: { outfit: 'parka', coat: 0x26304a, pants: 0x1c2030, hat: 'cap', hatColor: 0x1a2136, build: 1.14, hairColor: 0xb08a50, brow: [168, 132, 84], age: 0.25, stubble: 0.35, extras: ['holster'] },
  devin: { outfit: 'flannel', coat: 0x2f6a62, shirt: 0xdcd0b4, pants: 0x2b2f3a, build: 0.95, height: 1.01, jaw: 0.92, hat: 'beanie', hatColor: 0x8a2a2c, hairColor: 0x1e1512, skin: [184, 130, 96], brow: [30, 22, 18], age: 0.05, stubble: 0.3, eyes: '#4a3020' },
  kowalczyk: { outfit: 'workcoat', coat: 0x4b5a50, pants: 0x33363c, hat: 'cap', hatColor: 0x2b2a26, build: 1.14, height: 0.98, hairColor: 0xc4bfb4, brow: [168, 162, 152], beard: 0.95, age: 1, stubble: 0.2, gloves: 0x5a4630 },
  harlan: { outfit: 'trench', coat: 0x6b1f2c, shirt: 0xe4dcc6, pants: 0x241c20, pantsFabric: 'cloth', gloves: 0xe6dcc0, build: 0.98, height: 1.05, jaw: 0.95, hair: 'short', hairColor: 0x1c1816, brow: [44, 36, 32], age: 0.6, stubble: 0 },
  transit: { outfit: 'parka', coat: 0x2c3440, pants: 0x20232a, hat: 'beanie', hatColor: 0x16181d, build: 1.08, extras: ['flashlight', 'pistol'], stubble: 0.7, age: 0.5 },
  yardguard: { outfit: 'hoodie', coat: 0x5a3f2a, pants: 0x2c2c30, hat: 'hood', hatColor: 0x1d1a18, build: 1.12, extras: ['flashlight', 'pistol'], stubble: 0.9, age: 0.6 },
  sal: { outfit: 'trench', coat: 0x4c3a2a, shirt: 0xa39a86, pants: 0x25242a, pantsFabric: 'cloth', build: 1.44, height: 1.09, jaw: 1.3, hair: 'short', hairColor: 0x55504c, brow: [66, 58, 54], age: 1, stubble: 0.9, scar: true, extras: ['shotgun'] },
};

export function castMember(name, extra = {}) {
  return createHumanoidCharacter({ ...CAST[name], ...extra });
}

// ---------------------------------------------------------------- motion ----

const ease = (v, target, rate, dt) => v + (target - v) * Math.min(1, dt * rate);

/** Rest pose with breathing and a slow shift of weight. Call first; other poses layer on top. */
export function poseIdle(rig, dt) {
  rig.time += dt;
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
