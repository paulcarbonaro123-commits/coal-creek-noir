// Every module loads in plain Node, and every generated asset is well-formed.
import test from 'node:test';
import assert from 'node:assert/strict';
import { readdirSync, readFileSync } from 'node:fs';
import { join, relative } from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';
import * as THREE from 'three';

const root = fileURLToPath(new URL('..', import.meta.url));
const files = ['src', 'data'].flatMap((dir) => readdirSync(join(root, dir), { recursive: true, withFileTypes: true })
  .filter((f) => f.isFile() && f.name.endsWith('.js'))
  .map((f) => join(f.parentPath, f.name)));

test('every module imports without a browser', async () => {
  assert.ok(files.length >= 20, `only found ${files.length} modules`);
  for (const file of files) {
    await assert.doesNotReject(import(pathToFileURL(file)), `importing ${relative(root, file)}`);
  }
});

test('data modules stay plain data', () => {
  for (const file of files.filter((f) => relative(root, f).startsWith('data'))) {
    assert.doesNotMatch(readFileSync(file, 'utf8'), /^import .*three|document\.|window\./m, relative(root, file));
  }
});

test('textures are 64x64 and nearest-filtered', async () => {
  const { TEXTURE_NAMES, texture, paint } = await import('../src/engine/textures.js');
  for (const name of TEXTURE_NAMES) {
    const t = texture(name);
    assert.equal(t.image.width, 64, name);
    assert.equal(t.image.height, 64, name);
    assert.equal(t.magFilter, THREE.NearestFilter, name);
    assert.equal(t.minFilter, THREE.NearestFilter, name);
    assert.ok(new Set(paint(name).data).size > 1, `${name} is blank`);
  }
});

test('signs fit the 10-character line', async () => {
  const { BUILDINGS } = await import('../data/map.js');
  for (const b of BUILDINGS) for (const line of [...(b.sign ?? []), ...(b.marquee ?? [])]) assert.ok(line.length <= 10, line);
});

test('every sound synthesizes to clean audio', async () => {
  const { soundNames, synthesize } = await import('../src/audio/synth.js');
  for (const name of soundNames()) {
    const buf = synthesize(name);
    let peak = 0;
    for (const v of buf) {
      if (!Number.isFinite(v)) assert.fail(`${name} has a bad sample`);
      peak = Math.max(peak, Math.abs(v));
    }
    assert.ok(peak > 0.5 && peak <= 1, `${name} peaks at ${peak}`);
  }
});

test('the three street surfaces sound different', async () => {
  const { synthesize, brightness, FOOTSTEP_VARIANTS } = await import('../src/audio/synth.js');
  const mean = (s) => {
    let sum = 0;
    for (let i = 0; i < FOOTSTEP_VARIANTS; i++) sum += brightness(synthesize(`step_${s}_${i}`));
    return sum / FOOTSTEP_VARIANTS;
  };
  const [asphalt, dirt, snow] = ['asphalt', 'dirt', 'fresh_snow'].map(mean);
  assert.ok(asphalt > snow * 1.15 && snow > dirt * 1.1, JSON.stringify({ asphalt, snow, dirt }));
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
  assert.ok(sampleSky(2).fogDensity > sampleSky(1).fogDensity);
  assert.ok(KEYFRAMES.night.neon > KEYFRAMES.morning.neon);
});

test('every spoken line and lead exists', async () => {
  const { ARGUMENT, LOCALS, HOWARD } = await import('../data/dialogue.js');
  const { LEADS } = await import('../data/notepad.js');
  for (const line of ARGUMENT) assert.ok(LOCALS[line.who] && line.text);
  for (const key of ['hatch_frozen', 'hatch_salted', 'hatch_free', 'hatch_open', 'breaker_on', 'evidence']) assert.ok(HOWARD[key], key);
  assert.equal(HOWARD.tape.length, 3);
  for (const key of ['find_hatch', 'iced', 'thawing', 'cellar', 'cage', 'file', 'done']) assert.ok(LEADS[key], key);
});

test('the evolution sequence hits its beats in order', async () => {
  const { evolutionPhase } = await import('../src/ui/evolution.js');
  const { EVOLUTION_TIMELINE, EVOLUTION_CARD, REVOLVER } = await import('../data/weapons.js');
  const times = Object.values(EVOLUTION_TIMELINE);
  assert.deepEqual(times, [...times].sort((a, b) => a - b));
  assert.equal(evolutionPhase(3.5), 'barrel');
  assert.equal(evolutionPhase(7), 'title');
  assert.match(`${EVOLUTION_CARD.heading} ${EVOLUTION_CARD.detail}`, /EVOLVED: Coal-Town \.357 Custom \(V2\) Shatters Heavy Padlocks/);
  assert.equal(REVOLVER[1].shattersPadlocks, false);
  assert.equal(REVOLVER[2].shattersPadlocks, true);
});

test('V2 changes the revolver silhouette', async () => {
  const { buildRevolver, setRevolverVersion } = await import('../src/weapons/revolver.js');
  const model = buildRevolver();
  const length = () => {
    const bounds = new THREE.Box3();
    model.root.updateMatrixWorld(true);
    model.root.traverseVisible((o) => o.isMesh && bounds.expandByObject(o));
    return bounds.max.z - bounds.min.z;
  };
  const v1 = length();
  setRevolverVersion(model, 2);
  assert.ok(length() > v1 * 1.3, 'the custom barrel should be visibly longer');
});
