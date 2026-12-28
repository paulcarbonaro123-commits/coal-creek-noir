// Every module loads in plain Node, and every generated asset is well-formed.
import test from 'node:test';
import assert from 'node:assert/strict';
import { readdirSync, readFileSync } from 'node:fs';
import { join, relative } from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';
import * as THREE from 'three';
import * as humanoid from '../src/world/humanoid.js';

const root = fileURLToPath(new URL('..', import.meta.url));
const files = ['src', 'data'].flatMap((dir) => readdirSync(join(root, dir), { recursive: true, withFileTypes: true })
  .filter((f) => f.isFile() && f.name.endsWith('.js'))
  .map((f) => join(f.parentPath, f.name)));

test('every module imports without a browser', async () => {
  assert.ok(files.length >= 40, `only found ${files.length} modules`);
  for (const file of files) await assert.doesNotReject(import(pathToFileURL(file)), `importing ${relative(root, file)}`);
});

test('data modules stay plain data', () => {
  for (const file of files.filter((f) => /^(src[\\/])?data[\\/]/.test(relative(root, f)))) {
    assert.doesNotMatch(readFileSync(file, 'utf8'), /^import .*three|document\.|window\./m, relative(root, file));
  }
});

// Surfaces with nothing to emboss: glass, cutouts, paint, print.
const FLAT = new Set(['needles roughnessMap', 'knit roughnessMap']);

test('surfaces are painted at 512, trilinear, with normals and roughness', async () => {
  const { SURFACE_NAMES, material, surfaceMaps } = await import('../src/engine/textures.js');
  for (const name of SURFACE_NAMES) {
    const maps = surfaceMaps(name);
    for (const [slot, t] of Object.entries(maps)) {
      const size = slot === 'roughnessMap' ? 256 : 512; // nobody can see a sharper edge on a shine
      assert.deepEqual([t.image.width, t.image.height], [size, size], `${name} ${slot}`);
      assert.equal(t.minFilter, THREE.LinearMipmapLinearFilter, `${name} ${slot}`);
      assert.equal(t.colorSpace, slot === 'map' ? THREE.SRGBColorSpace : THREE.NoColorSpace, `${name} ${slot}`);
      if (!FLAT.has(`${name} ${slot}`)) assert.ok(new Set(t.image.data).size > 1, `${name} ${slot} is blank`);
    }
    const m = material(name);
    assert.ok(m.isMeshStandardMaterial);
    assert.ok(m.normalMap && m.roughnessMap, name);
    // Normals point out of the surface, on average straight out, or a flat wall would light like a slope.
    const { data } = m.normalMap.image;
    const mean = [0, 0, 0];
    for (let i = 0; i < data.length; i += 4) for (let c = 0; c < 3; c++) mean[c] += data[i + c];
    const [x, y, z] = mean.map((v) => v / (data.length / 4) / 127.5 - 1);
    assert.ok(Math.abs(x) < 0.03 && Math.abs(y) < 0.03 && z > 0.5, `${name} leans ${[x, y, z]}`);
  }
});

test('Low gets smaller surfaces from the same paint', async () => {
  const { paintSurface } = await import('../src/engine/surface.js');
  const s = paintSurface('brick_red');
  const [small, big] = [s.bake(256), s.bake(512)];
  assert.deepEqual([small.color.length, big.color.length], [256 * 256 * 4, 512 * 512 * 4]);
  const mean = (d) => d.reduce((a, b) => a + b, 0) / d.length;
  assert.ok(Math.abs(mean(small.color) - mean(big.color)) < 3);
});

test('wet asphalt is patchy: puddles shine, the crown does not', async () => {
  const { surfaceMaps } = await import('../src/engine/textures.js');
  const { data } = surfaceMaps('asphalt').roughnessMap.image;
  let low = 255;
  let high = 0;
  for (let i = 1; i < data.length; i += 4) {
    low = Math.min(low, data[i]);
    high = Math.max(high, data[i]);
  }
  assert.ok(low < 90 && high > 150, `roughness ${low}..${high}`);
});

test('every sound synthesizes to clean audio', async () => {
  const { soundNames, synthesize } = await import('../src/audio/synth.js');
  for (const name of soundNames()) {
    let peak = 0;
    for (const v of synthesize(name)) {
      if (!Number.isFinite(v)) assert.fail(`${name} has a bad sample`);
      peak = Math.max(peak, Math.abs(v));
    }
    assert.ok(peak > 0.5 && peak <= 1, `${name} peaks at ${peak}`);
  }
});

test('surfaces sound different underfoot', async () => {
  const { synthesize, brightness, FOOTSTEP_VARIANTS } = await import('../src/audio/synth.js');
  const { SURFACES } = await import('../data/build.js');
  const mean = (s) => {
    let sum = 0;
    for (let i = 0; i < FOOTSTEP_VARIANTS; i++) sum += brightness(synthesize(`step_${s}_${i}`));
    return sum / FOOTSTEP_VARIANTS;
  };
  const tone = Object.fromEntries(SURFACES.map((s) => [s, mean(s)]));
  assert.ok(tone.asphalt > tone.fresh_snow * 1.15 && tone.fresh_snow > tone.dirt * 1.1, JSON.stringify(tone));
  assert.equal(new Set(Object.values(tone)).size, SURFACES.length);
});

test('impulse resampling matches the context rate', async () => {
  const { impulse, resample } = await import('../src/audio/synth.js');
  const out = resample(impulse(1), 48000);
  assert.equal(out.length, 48000);
  assert.ok(out.every(Number.isFinite));
});

test('the day/night cycle runs dusk, night, morning', async () => {
  const { DayNight, sampleSky, KEYFRAMES } = await import('../src/engine/daynight.js');
  const d = new DayNight('dusk', 1);
  const seen = [d.phase];
  for (let i = 0; i < 3; i++) {
    d.advance();
    for (let t = 0; t < 1.2; t += 0.1) d.update(0.1);
    assert.equal(d.moving, false);
    seen.push(d.phase);
  }
  assert.deepEqual(seen, ['dusk', 'night', 'morning', 'dusk']);
  assert.equal(sampleSky(1).streetlight, 1);
  assert.equal(sampleSky(2).streetlight, 0);
  assert.ok(KEYFRAMES.night.neon > KEYFRAMES.morning.neon);
});

test('everyone who speaks has a voice, and every lead has a page', async () => {
  const D = await import('../src/data/dialogue.js');
  const { LEADS } = await import('../src/data/notepad.js');
  const { DepotPuzzle } = await import('../src/world/depotPuzzle.js');
  const { YardPuzzle } = await import('../src/world/yardPuzzle.js');
  const scripts = [D.ARGUMENT, D.BUS_ARGUMENT, D.TOW_ARGUMENT, D.JESS_BRIEFING, D.MILES_BRIEFING, D.SAL_CUTSCENE];
  for (const line of scripts.flat()) assert.ok(D.VOICES[line.who] && line.text, JSON.stringify(line));
  assert.ok(D.BUS_ARGUMENT.some((l) => /Eleven-forty/.test(l.text)));
  assert.ok(D.TOW_ARGUMENT.some((l) => /catalytic/i.test(l.text)));
  assert.match(D.COLLECTOR_LETTER.join(' '), /THE COLLECTOR/);
  for (const key of ['find_hatch', 'iced', 'thawing', 'cellar', 'cage', 'file', 'done', new DepotPuzzle().lead, new YardPuzzle().lead, 'chapter_end']) assert.ok(LEADS[key], key);
});

// ------------------------------------------------------------ characters ----

const world = (o) => {
  const v = new THREE.Vector3();
  o.updateWorldMatrix(true, false);
  return v.setFromMatrixPosition(o.matrixWorld);
};
const joints = (rig) => [rig.root, rig.hips, rig.chest, rig.hem, rig.neck, rig.head, ...rig.legs.flatMap((l) => [l.hip, l.knee, l.ankle]), ...rig.arms.flatMap((a) => [a.shoulder, a.elbow, a.hand])];

test('a humanoid has elbows, knees and human proportions', () => {
  const rig = humanoid.createHumanoidCharacter();
  for (const l of rig.legs) {
    assert.equal(l.knee.parent, l.hip);
    assert.equal(l.ankle.parent, l.knee);
  }
  for (const a of rig.arms) {
    assert.equal(a.elbow.parent, a.shoulder);
    assert.equal(a.hand.parent, a.elbow);
  }
  rig.root.updateMatrixWorld(true);
  const box = new THREE.Box3().setFromObject(rig.root);
  const height = box.max.y - box.min.y;
  assert.ok(height > 1.65 && height < 1.95, `${height} m tall`);
  assert.ok(Math.abs(box.min.y) < 0.05, 'boots on the ground');
  const knee = world(rig.legs[0].knee).y;
  assert.ok(knee > 0.4 && knee < 0.6);
});

test('the whole cast builds, poses, walks, aims and falls without breaking a joint', () => {
  for (const name of Object.keys(humanoid.CAST)) {
    const rig = humanoid.castMember(name);
    const step = (extra) => {
      humanoid.poseIdle(rig, 1 / 30);
      extra?.();
      humanoid.poseLook(rig, [1, 1.6, 2], 1, 1 / 30);
      rig.root.updateMatrixWorld(true);
      for (const j of joints(rig)) assert.ok(j.matrixWorld.elements.every(Number.isFinite), `${name}`);
    };
    for (let i = 0; i < 30; i++) step(() => humanoid.poseWalk(rig, 0.05, 1 / 30));
    for (const style of ['point', 'shrug', 'small']) for (let i = 0; i < 10; i++) step(() => humanoid.poseTalk(rig, true, style, 1 / 30));
    step(() => humanoid.poseAim(rig, 1));
    for (let i = 0; i < 60; i++) step(() => humanoid.poseHurt(rig, 1 / 30, { down: true }));
    assert.ok(world(rig.hips).y < 0.5, `${name} goes down`);
  }
});

test('walking swings opposite legs and bends both knees', () => {
  const rig = humanoid.createHumanoidCharacter();
  let opposite = 0;
  const bend = [0, 0];
  for (let i = 0; i < 90; i++) {
    humanoid.poseIdle(rig, 1 / 30);
    humanoid.poseWalk(rig, 1.3 / 30, 1 / 30);
    const [a, b] = rig.legs;
    if (i > 20 && a.hip.rotation.x * b.hip.rotation.x < 0) opposite += 1;
    rig.legs.forEach((l, k) => (bend[k] = Math.max(bend[k], l.knee.rotation.x)));
  }
  assert.ok(opposite > 45, `${opposite} of 70 frames`);
  for (const b of bend) assert.ok(b > 0.6, `knee only bent ${b}`);
});

test('heads turn to follow someone close, and not past the shoulder', () => {
  const settle = (target) => {
    const rig = humanoid.createHumanoidCharacter();
    for (let i = 0; i < 90; i++) {
      humanoid.poseIdle(rig, 1 / 30);
      humanoid.poseLook(rig, target, 1, 1 / 30);
    }
    return rig.look.yaw;
  };
  assert.ok(settle([2, 1.6, 2]) > 0.6);
  assert.ok(settle([-2, 1.6, 2]) < -0.6);
  assert.ok(Math.abs(settle([0.1, 1.6, -3])) < 0.4);
});

// ----------------------------------------------------------------- tools ----

const extent = (model) => {
  const box = new THREE.Box3();
  model.root.updateMatrixWorld(true);
  model.root.traverseVisible((o) => o.isMesh && box.expandByObject(o));
  return box.getSize(new THREE.Vector3());
};

test('each evolution changes the silhouette', async () => {
  const { buildRevolver, setRevolverVersion } = await import('../src/weapons/revolver.js');
  const { buildLamp, setLampVersion } = await import('../src/weapons/lamp.js');
  const gun = buildRevolver();
  setRevolverVersion(gun, 1);
  const before = extent(gun).z;
  setRevolverVersion(gun, 2);
  assert.ok(extent(gun).z > before * 1.3, 'longer barrel');
  const lamp = buildLamp();
  setLampVersion(lamp, 1);
  const small = extent(lamp);
  setLampVersion(lamp, 2);
  assert.ok(extent(lamp).length() > small.length() * 1.1, 'bulkier lamp');
});
