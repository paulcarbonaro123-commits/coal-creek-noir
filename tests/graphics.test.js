// How it looks, as far as Node can tell: presets, the way back when effects will not start, and shapes, mist and grass that behave.
import test from 'node:test';
import assert from 'node:assert/strict';
import { readdirSync, readFileSync } from 'node:fs';
import { join } from 'node:path';
import { fileURLToPath } from 'node:url';
import * as THREE from 'three';
import { LuminosityHighPassShader } from 'three/addons/shaders/LuminosityHighPassShader.js';
import { FOLIAGE } from '../data/foliage.js';
import { LEVELS } from '../data/levels.js';
import { Graphics } from '../src/engine/graphics.js';
import { DEFAULT_GRAPHICS, GRAPHICS, suggestGraphics, toneMap, undoToneMap, usesPost } from '../src/engine/quality.js';
import { Settings, STORAGE_KEY } from '../src/engine/settings.js';
import { Menu } from '../src/ui/menu.js';
import { bevelFor, boxGeometry } from '../src/world/geometry.js';
import { castMember, poseIdle } from '../src/world/humanoid.js';
import { MistField } from '../src/world/mist.js';
import { fakePage, fakeStorage, makeGame } from './harness.js';

const NAMES = Object.keys(GRAPHICS);
const root = fileURLToPath(new URL('..', import.meta.url));

test('three presets, each costing more than the last', () => {
  assert.deepEqual(NAMES, ['low', 'medium', 'high']);
  for (const key of ['texture', 'keys', 'shadow', 'sun', 'bloom', 'foliage', 'layers', 'wisps']) {
    const [low, medium, high] = NAMES.map((n) => GRAPHICS[n][key]);
    assert.ok(low <= medium && medium <= high && low < high, `${key}: ${low}, ${medium}, ${high}`);
  }
  assert.deepEqual(NAMES.map((n) => usesPost(GRAPHICS[n])), [false, true, true]);
  assert.deepEqual(NAMES.map((n) => GRAPHICS[n].contact), [false, false, true]);
  for (const n of NAMES) for (const key of ['texture', 'shadow', 'sun']) assert.ok(GRAPHICS[n][key] === 0 || Number.isInteger(Math.log2(GRAPHICS[n][key])), `${n} ${key}`);
});

test('the preset is remembered, survives rubbish in storage, and is only guessed on a first visit', () => {
  const storage = fakeStorage();
  const settings = new Settings(storage, { graphics: 'low' });
  assert.equal(settings.get('graphics'), 'low', 'a guess counts when nothing is saved');
  assert.equal(storage.data[STORAGE_KEY], undefined, 'and is not written down as a choice');
  settings.set('graphics', 'high');
  assert.equal(JSON.parse(storage.data[STORAGE_KEY]).graphics, 'high');
  assert.equal(new Settings(storage, { graphics: 'low' }).get('graphics'), 'high', 'what was chosen beats a guess');
  assert.equal(settings.set('graphics', 'ultra'), DEFAULT_GRAPHICS);
  for (const bad of ['{"graphics":"ultra"}', '{"graphics":null}', 'not json']) assert.equal(new Settings(fakeStorage({ [STORAGE_KEY]: bad })).get('graphics'), DEFAULT_GRAPHICS, bad);
  assert.equal(suggestGraphics('ANGLE (AMD, AMD Radeon(TM) Graphics (0x00001638) Direct3D11)'), 'medium');
  assert.equal(suggestGraphics('ANGLE (NVIDIA, NVIDIA GeForce RTX 3070 Direct3D11)'), 'high');
  assert.equal(suggestGraphics('Google SwiftShader'), 'low');
  assert.equal(suggestGraphics(), DEFAULT_GRAPHICS);
});

test('the menu offers all three and passes the choice on', () => {
  const doc = fakePage();
  const settings = new Settings();
  new Menu(doc, settings, { play() {}, level() {}, weather() {}, fullscreen() {} });
  const pick = doc.getElementById('graphics');
  assert.deepEqual(pick.children.map((o) => [o.value, o.textContent]), [['low', 'Low'], ['medium', 'Medium'], ['high', 'High']]);
  assert.equal(pick.value, DEFAULT_GRAPHICS);
  pick.value = 'high';
  pick.fire('change');
  assert.equal(settings.get('graphics'), 'high');
  assert.match(readFileSync(join(root, 'index.html'), 'utf8'), /<select id="graphics">/);
});

const lights = (scene) => {
  let n = 0;
  scene.traverse((o) => { if (o.isLight) n += 1; });
  return n;
};

test('changing preset in the middle of a game changes what is drawn and nothing about the game', () => {
  const { game, renderer } = makeGame();
  let drawn = 0;
  renderer.render = () => (drawn += 1);
  game.begin();
  const grass = [];
  for (const name of NAMES) {
    game.settings.set('graphics', name);
    const { env, foliage, mist } = game.level;
    const preset = GRAPHICS[name];
    assert.equal(game.graphics.name, name);
    assert.equal(env.keys.length, preset.keys);
    assert.equal(env.sun.castShadow, preset.sun > 0);
    for (const { light } of env.keys) assert.equal(light.shadow.mapSize.x, preset.shadow);
    assert.equal(mist.sheets.length, preset.layers);
    assert.equal(mist.field.wisps.length, preset.wisps);
    grass.push(foliage.count);
    // Lights are counted into every shader. A preset may change how many there are. Playing may not.
    const before = lights(game.level.scene);
    const { x, z } = game.player.pos;
    for (let i = 0; i < 90; i++) game.tick(1 / 30);
    assert.equal(lights(game.level.scene), before, `${name} adds or drops a light while playing`);
    assert.ok(Math.hypot(game.player.pos.x - x, game.player.pos.z - z) < 0.01);
    drawn = 0;
    game.render();
    assert.ok(drawn >= 2, `${name} draws the level and his hands`);
  }
  assert.ok(grass[0] < grass[1] && grass[1] < grass[2], grass.join(' < '));
  const [key] = game.level.env.keys;
  assert.ok(key.fixture?.overhead && key.light.intensity > 1, 'a lamp overhead is throwing shadows');
});

test('no WebGL, or effects that fall over, still leaves a picture', (t) => {
  const plain = new Graphics({ render() {}, clearDepth() {} }, 'high');
  assert.equal(plain.post, false, 'nothing to run effects on');
  assert.equal(plain.setPreset('nonsense'), DEFAULT_GRAPHICS);

  // A browser that says yes and then fails: once when the chain is built, once in the middle of a frame.
  const warn = console.warn;
  const said = [];
  console.warn = (...a) => said.push(a.join(' '));
  t.after(() => (console.warn = warn));
  const log = [];
  const renderer = {
    capabilities: { isWebGL2: true }, shadowMap: {}, extensions: { has: () => { throw new Error('context lost'); } },
    setRenderTarget: (to) => log.push(to === null ? 'screen' : 'target'), clearDepth() {}, render: () => log.push('render'),
  };
  const built = new Graphics(renderer, 'high');
  assert.equal(built.post, false);
  assert.equal(built.broken, true);
  built.render({}, {}, () => log.push('hands'));
  assert.deepEqual(log.slice(-2), ['render', 'hands']);

  const drawing = new Graphics({ ...renderer, extensions: { has: () => { throw new Error('no'); } } }, 'low');
  drawing.composer = { get renderTarget2() { throw new Error('lost in a frame'); }, passes: [] };
  drawing.world = {};
  log.length = 0;
  drawing.render({}, {}, () => log.push('hands'));
  assert.deepEqual(log.filter((k) => k === 'render' || k === 'hands'), ['render', 'hands']);
  assert.equal(drawing.post, false, 'and it does not try again');
  assert.ok(said.length >= 2 && said.every((s) => /without effects/.test(s)));
});

test('fog comes out the same color with and without the effects chain', () => {
  for (const rgb of [[0.01, 0.012, 0.02], [0.03, 0.04, 0.07], [0.2, 0.24, 0.3], [0.6, 0.5, 0.35]]) {
    toneMap(undoToneMap(rgb)).forEach((v, i) => assert.ok(Math.abs(v - rgb[i]) < 1e-6, `${rgb} came back ${v}`));
  }
  assert.ok(undoToneMap([0, 0, 0]).every((v) => v >= 0 && v < 0.01));
});

test('every line of shader this game rewrites is still there to rewrite', () => {
  const { standard, basic } = THREE.ShaderLib;
  for (const chunk of ['common', 'opaque_fragment', 'normal_fragment_begin']) assert.ok(standard.fragmentShader.includes(`#include <${chunk}>`), chunk);
  for (const chunk of ['common', 'begin_vertex', 'project_vertex']) assert.ok(standard.vertexShader.includes(`#include <${chunk}>`), chunk);
  assert.ok(basic.fragmentShader.includes('#include <tonemapping_fragment>'));
  assert.ok(LuminosityHighPassShader.fragmentShader.includes('texture2D( tDiffuse, vUv )'));
  // Removed from three.js: asking for it only logs a warning.
  for (const f of readdirSync(join(root, 'src'), { recursive: true }).filter((n) => String(n).endsWith('.js'))) {
    assert.doesNotMatch(readFileSync(join(root, 'src', f), 'utf8'), /THREE\.PCFSoftShadowMap/, f);
  }
  // Run the rewrites on the real thing.
  const { game } = makeGame();
  const seen = new Set();
  game.level.scene.traverse((o) => {
    for (const m of [o.material].flat()) {
      if (!m?.isMeshStandardMaterial || seen.has(m.customProgramCacheKey())) continue;
      seen.add(m.customProgramCacheKey());
      const shader = { uniforms: {}, vertexShader: standard.vertexShader, fragmentShader: standard.fragmentShader };
      m.onBeforeCompile(shader);
      if (m.customProgramCacheKey().startsWith('rim')) assert.match(shader.fragmentShader, /rimStrength \*/);
      if (m.customProgramCacheKey().includes('drape')) assert.match(shader.vertexShader, /drape\.xz \* loose/);
      if (m.customProgramCacheKey() === 'leaf') assert.match(shader.vertexShader, /windTime/);
    }
  });
  for (const kind of ['rim', 'rimdrape', 'leaf']) assert.ok(seen.has(kind), `nothing on Coal Street uses ${kind}`);
});

test('a rounded box is closed, the right size, and square when nobody could tell', () => {
  const size = [1, 2, 3];
  const g = boxGeometry(...size);
  const { position: p, normal: n } = g.attributes;
  const at = (a, i) => new THREE.Vector3().fromBufferAttribute(a, g.index.getX(i));
  const edges = new Map();
  let volume = 0;
  for (let i = 0; i < g.index.count; i += 3) {
    const [a, b, c] = [at(p, i), at(p, i + 1), at(p, i + 2)];
    volume += a.dot(b.clone().cross(c)) / 6;
    const name = (v) => v.toArray().map((k) => k.toFixed(4)).join();
    for (const [q, r] of [[a, b], [b, c], [c, a]]) edges.set([name(q), name(r)].join('>'), true);
    const out = b.clone().sub(a).cross(c.clone().sub(a));
    assert.ok(out.dot(at(n, i)) > 0, 'faces outward');
  }
  for (const e of edges.keys()) assert.ok(edges.has(e.split('>').reverse().join('>')), `a hole along ${e}`);
  assert.ok(volume > 5.9 && volume < 6, `${volume}`);
  g.computeBoundingBox();
  assert.deepEqual(g.boundingBox.max.toArray().map((v) => +v.toFixed(4)), size.map((v) => v / 2));
  assert.equal(bevelFor(2, 2, 0.01), 0);
  assert.equal(boxGeometry(1, 1, 1, { bevel: 0 }).attributes.position.count, 24);
});

test('mist gets out of his way, closes behind him and never leaves the street empty', () => {
  const field = new MistField(40);
  const walker = { x: 0, z: 0, speed: 0 };
  for (let i = 0; i < 60; i++) field.update(1 / 30, walker, [0.4, 0.1]);
  const near = () => field.wisps.filter((w) => Math.hypot(w.x - walker.x, w.z - walker.z) < 1.6).length;
  Object.assign(field.wisps[0], { x: 0.8, z: 0.2, vx: 0, vz: 0 });
  Object.assign(field.wisps[1], { x: -0.6, z: -0.4, vx: 0, vz: 0 });
  const start = [0, 1].map((i) => Math.hypot(field.wisps[i].x, field.wisps[i].z));
  walker.speed = 5;
  for (let i = 0; i < 45; i++) field.update(1 / 30, walker);
  [0, 1].forEach((i) => assert.ok(Math.hypot(field.wisps[i].x, field.wisps[i].z) > start[i] + 0.5, `wisp ${i} moved off`));
  for (let i = 0; i < 300; i++) {
    walker.x += 5 / 30;
    field.update(1 / 30, walker);
  }
  assert.ok(near() < 6);
  assert.ok(field.trail.some((t) => t.open > 0.4), 'a hole where he has just been');
  for (const w of field.wisps) {
    assert.ok([w.x, w.z, w.vx, w.vz, w.turn].every(Number.isFinite));
    assert.ok(Math.hypot(w.x - walker.x, w.z - walker.z) < 16, 'they come along with him');
    assert.ok(w.alpha >= 0 && w.alpha <= 1);
  }
  walker.speed = 0;
  for (let i = 0; i < 120; i++) field.update(1 / 30, walker);
  assert.ok(field.trail.every((t) => t.open === 0), 'and it has closed again');
});

test('grass grows out of doors, and nothing in the game can feel it', () => {
  for (const level of LEVELS) {
    const spots = FOLIAGE[level.id];
    assert.ok(spots.sedge.length && spots.weeds.length, level.id);
    for (const [kind, beds] of Object.entries(spots)) {
      for (const [x0, z0, x1, z1, count] of beds) {
        assert.ok(x1 > x0 && z1 > z0 && count > 0, `${level.id} ${kind} ${[x0, z0, x1, z1]}`);
        const room = level.interiors.find((r) => x1 > r.x0 && x0 < r.x1 && z1 > r.z0 && z0 < r.z1 && r.y0 > -1 && r.y0 < 1);
        assert.equal(room?.id, undefined, `${level.id} ${kind} at ${[x0, z0]} is growing in the ${room?.id}`);
      }
    }
  }
  const { game } = makeGame();
  assert.ok(game.level.foliage.beds.some((b) => b.name === 'boughs'), 'the hemlocks have branches');
  assert.equal(game.level.world.colliders?.some?.((c) => /sedge|weed|bough/.test(c.id)) ?? false, false);
});

test('coats and scarves are left behind when somebody sets off, and catch up when he stops', () => {
  const rig = castMember('harlan');
  assert.ok(rig.drape.uniform.isVector4);
  for (let i = 0; i < 30; i++) {
    rig.root.position.z += 2 / 30;
    poseIdle(rig, 1 / 30);
  }
  const trailing = rig.drape.uniform.z;
  assert.ok(trailing < -0.05, `${trailing}`);
  for (let i = 0; i < 150; i++) poseIdle(rig, 1 / 30);
  assert.ok(Math.abs(rig.drape.uniform.z) < 0.01);
  rig.root.position.x += 40; // put somewhere else, not run there
  poseIdle(rig, 1 / 30);
  assert.ok(Math.abs(rig.drape.uniform.x) < 0.05);
});
