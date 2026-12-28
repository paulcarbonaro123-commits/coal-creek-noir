// Settings, menu, cutscene skipping, level loading and the three puzzle state machines.
import test from 'node:test';
import assert from 'node:assert/strict';
import { FLEET_ROUTE } from '../data/depot.js';
import { LEVELS } from '../data/levels.js';
import { EVOLUTION_CARDS, EVOLUTION_TIMELINE, REVOLVER, SKIP_PROMPT } from '../data/weapons.js';
import { Player } from '../src/engine/player.js';
import { pixelRatio, SENSITIVITY, Settings, STORAGE_KEY } from '../src/engine/settings.js';
import { evolutionPhase, EvolutionSequence } from '../src/ui/evolution.js';
import { Menu } from '../src/ui/menu.js';
import { DepotPuzzle } from '../src/world/depotPuzzle.js';
import { CellarPuzzle, THAW_SECONDS } from '../src/world/puzzle.js';
import { LIFT_SECONDS, YardPuzzle } from '../src/world/yardPuzzle.js';
import { Bot, fakePage, fakeStorage, makeGame, seedRandom } from './harness.js';

// -------------------------------------------------------------- settings ----

test('sensitivity persists between visits and stays in range', () => {
  const storage = fakeStorage();
  assert.equal(new Settings(storage).get('sensitivity'), 1);
  new Settings(storage).set('sensitivity', '1.75');
  assert.equal(new Settings(storage).get('sensitivity'), 1.75);
  const s = new Settings(storage);
  assert.equal(s.set('sensitivity', 99), 2.5);
  assert.equal(s.set('sensitivity', 0), 0.15);
  assert.equal(s.set('sensitivity', 'fast'), SENSITIVITY.default);
  s.set('invertY', true);
  s.set('renderScale', 'retro');
  const again = new Settings(storage);
  assert.deepEqual([again.get('invertY'), again.get('renderScale')], [true, 'retro']);
});

test('broken or blocked storage falls back to defaults', () => {
  assert.equal(new Settings(fakeStorage({ [STORAGE_KEY]: '{oops' })).get('sensitivity'), 1);
  assert.equal(new Settings(fakeStorage({ [STORAGE_KEY]: '{"sensitivity":null}' })).get('sensitivity'), 1);
  const blocked = { getItem() { throw new Error('denied'); }, setItem() { throw new Error('denied'); } };
  const s = new Settings(blocked);
  assert.equal(s.set('sensitivity', 2), 2);
});

test('the slider drives the camera directly, and invert flips only pitch', () => {
  const settings = new Settings(fakeStorage());
  const { game, input } = makeGame({ settings });
  const turn = () => {
    game.player.yaw = 0;
    game.player.pitch = 0;
    Object.assign(input, { dx: 100, dy: 50 });
    game.player.look(input);
    return [game.player.yaw, game.player.pitch];
  };
  const [yaw, pitch] = turn();
  assert.ok(yaw !== 0 && pitch !== 0);
  settings.set('sensitivity', 2);
  assert.ok(Math.abs(turn()[0] - yaw * 2) < 1e-9);
  settings.set('invertY', true);
  assert.ok(Math.abs(turn()[1] + pitch * 2) < 1e-9);
  assert.ok(Math.abs(turn()[0] - yaw * 2) < 1e-9);
  assert.ok(game.player instanceof Player);
});

test('native render scale by default, capped at 2; retro is a choice', () => {
  assert.equal(new Settings().get('renderScale'), 'native');
  assert.deepEqual([pixelRatio('native', 1), pixelRatio('native', 1.5), pixelRatio('native', 3), pixelRatio('retro', 3)], [1, 1.5, 2, 0.5]);
});

test('the menu offers three labelled levels and live settings', () => {
  const doc = fakePage();
  const storage = fakeStorage();
  const picked = [];
  const menu = new Menu(doc, new Settings(storage), { play() {}, fullscreen() {}, level: (id) => picked.push(id) });
  assert.deepEqual(menu.levelButtons.map((b) => b.textContent), ['Level 1: Coal Street', 'Level 2: Bus Depot & Railyard', 'Level 3: Renewal Tow-Yard [Boss]']);
  for (const b of menu.levelButtons) b.fire('click');
  assert.deepEqual(picked, LEVELS.map((l) => l.id));
  const slider = doc.getElementById('sensitivity');
  assert.deepEqual([slider.min, slider.max], [0.15, 2.5]);
  slider.value = '0.60';
  slider.fire('input');
  assert.equal(doc.getElementById('sensitivity-value').textContent, '0.60');
  assert.equal(new Settings(storage).get('sensitivity'), 0.6);
});

// ---------------------------------------------------------------- levels ----

for (const level of LEVELS) {
  test(`${level.name} loads, runs and unloads`, (t) => {
    seedRandom(t);
    const { game, input } = makeGame();
    game.loadLevel(level.id);
    game.begin();
    assert.equal(game.mode, 'play');
    assert.deepEqual([game.gun.version, game.lamp.version], [level.grants.revolver, level.grants.lamp]);
    for (let i = 0; i < 90; i++) {
      game.tick(1 / 30);
      game.render();
      input.endFrame();
    }
    const { x, z } = game.player.pos;
    assert.ok(Math.hypot(x - level.start.x, z - level.start.z) < 0.5, 'nothing shoves Howard around');
    assert.ok(new Set(game.level.items.map((i) => i.id)).size === game.level.items.length, 'prop ids are unique');
    const old = game.level;
    game.loadLevel('street');
    assert.notEqual(game.level, old);
  });
}

test('the notepad opens and shows the current lead on every level', (t) => {
  seedRandom(t);
  for (const level of LEVELS) {
    const b = new Bot(level.id);
    b.press('Tab');
    assert.equal(b.game.notepad.open, true);
    assert.ok(b.doc.getElementById('notepad').text.length > 200, level.id);
  }
});

// ------------------------------------------------------------- cutscenes ----

test('the evolution sequence hits its beats in order', () => {
  const times = Object.values(EVOLUTION_TIMELINE);
  assert.deepEqual(times, [...times].sort((a, b) => a - b));
  assert.equal(evolutionPhase(3.5), 'barrel');
  assert.equal(evolutionPhase(7), 'title');
  assert.match(EVOLUTION_CARDS.revolver.heading, /EVOLVED: Coal-Town \.357 Custom \(V2\)/);
  assert.match(EVOLUTION_CARDS.lamp.heading, /EVOLVED: Overclocked Arc-Lamp/);
  assert.equal(REVOLVER[1].shattersPadlocks, false);
  assert.equal(REVOLVER[2].shattersPadlocks, true);
  assert.equal(SKIP_PROMPT, '[SPACE] Skip Cutscene');
});

test('skipping an evolution silences it and applies the upgrade exactly once', () => {
  const doc = fakePage();
  let playing = 0;
  const audio = { play: () => (playing++, { stop: () => playing-- }) };
  const el = () => doc.createElement('div');
  const card = { root: el(), flash: el(), heading: el(), detail: el(), skip: el() };
  const e = new EvolutionSequence(audio, card);
  for (const kind of ['revolver', 'lamp']) {
    let done = 0;
    e.start(kind, () => (done += 1));
    for (let t = 0; t < 2; t += 1 / 30) e.update(1 / 30);
    assert.equal(done, 0);
    assert.equal(card.skip.textContent, SKIP_PROMPT);
    e.finish();
    e.finish();
    assert.equal(done, 1);
    assert.equal(playing, 0, 'nothing left ringing');
    assert.equal(card.root.classList.contains('on'), false);
    // Watched to the end, it lands in the same place.
    e.start(kind, () => (done += 1));
    for (let t = 0; t < 20 && e.running; t += 1 / 30) e.update(1 / 30);
    assert.equal(done, 2);
  }
});

test('Space or Enter hands control straight back; other keys do nothing', (t) => {
  seedRandom(t);
  for (const key of ['Space', 'Enter']) {
    const b = new Bot('street');
    let applied = 0;
    b.game.evolve('revolver', () => (applied += 1));
    b.until('the cutscene', () => b.game.mode === 'evolve', 4);
    assert.equal(b.doc.getElementById('skip').classList.contains('on'), true);
    b.press('KeyE');
    assert.equal(b.game.mode, 'evolve');
    b.press(key);
    assert.equal(b.game.mode, 'play');
    assert.equal(applied, 1);
    assert.equal(b.doc.getElementById('skip').classList.contains('on'), false);
    const z = b.pos.x;
    b.input.down.add('KeyW');
    b.wait(0.5);
    assert.ok(Math.abs(b.pos.x - z) > 0.5, 'Howard can walk again');
  }
});

// --------------------------------------------------------------- puzzles ----

test('cellar, salt route: quiet and quick', () => {
  const p = new CellarPuzzle();
  assert.equal(p.lead, 'find_hatch');
  assert.deepEqual(p.useHatch(), ['hatch_frozen']);
  assert.equal(p.lead, 'iced');
  assert.deepEqual(p.takeSalt(), ['salt_pickup']);
  assert.deepEqual(p.useHatch(), ['hatch_salted']);
  assert.deepEqual(p.update(THAW_SECONDS.salt * 0.9), []);
  assert.deepEqual(p.update(THAW_SECONDS.salt * 0.2), ['hatch_free']);
  assert.deepEqual(p.useHatch(), ['hatch_open']);
  assert.deepEqual(p.useHatch(), []);
});

test('cellar, breaker route: slower, and salt can still speed it up', () => {
  const p = new CellarPuzzle();
  assert.deepEqual(p.throwBreaker(), ['breaker_on']);
  assert.deepEqual(p.throwBreaker(), ['breaker_done']);
  assert.deepEqual(p.update(THAW_SECONDS.breaker / 2), []);
  p.takeSalt();
  assert.deepEqual(p.useHatch(), ['hatch_salted']);
  assert.deepEqual(p.update(THAW_SECONDS.salt / 2 + 0.01), ['hatch_free']);
});

test('only the .357 breaks the padlock', () => {
  const p = new CellarPuzzle();
  assert.deepEqual(p.shootPadlock(), ['padlock_ping_v1']);
  assert.deepEqual(p.takeFile(), []);
  assert.deepEqual(p.evolve(), ['evolve']);
  assert.deepEqual(p.shootPadlock(), ['padlock_broken']);
  assert.deepEqual(p.takeFile(), ['evidence']);
  assert.equal(p.lead, 'done');
});

test('depot, generator route: fuel, starter, number, gate', () => {
  const p = new DepotPuzzle();
  assert.deepEqual(p.examineGate(), ['gate_dead']);
  assert.deepEqual(p.pressKey('4'), ['keypad_dead']);
  assert.deepEqual(p.pressStarter(), ['starter_dry']);
  assert.deepEqual(p.openValve(), ['valve_open']);
  assert.deepEqual(p.pressStarter(), ['generator_on']);
  assert.equal(p.lead, 'depot_code');
  p.pressKey('9');
  p.pressKey('C');
  const said = [...FLEET_ROUTE].flatMap((k) => p.pressKey(k));
  assert.deepEqual(said, ['key', 'key', 'key', 'keypad_open']);
  assert.equal(p.gate, 'open');
});

test('depot, transom route: no power needed', () => {
  const p = new DepotPuzzle();
  assert.deepEqual(p.enterRoom(true), ['transom_through']);
  assert.deepEqual(p.releaseGate(), ['gate_release']);
  assert.equal(p.power, false);
  assert.equal(p.lead, 'depot_locker');
});

test('depot, after the gate: lamp, overclock, ink, manifest, road', () => {
  const p = new DepotPuzzle();
  assert.deepEqual(p.useRoad(), ['road_early']);
  assert.deepEqual(p.useBallast(), ['bench_before']);
  assert.deepEqual(p.openLocker(), ['locker_lamp']);
  assert.deepEqual(p.takeManifest(), ['manifest_hidden'], 'V1 light shows nothing');
  assert.deepEqual(p.useBallast(), ['bench']);
  assert.deepEqual(p.evolve(), ['evolve']);
  assert.deepEqual(p.takeManifest(), ['manifest']);
  assert.deepEqual(p.useRoad(), ['level_exit']);
});

test('tow-yard: junction, lift, ladder, boss, safe, in that order', () => {
  const p = new YardPuzzle();
  assert.deepEqual(p.openSafe(), [], 'Sal has the keys');
  assert.deepEqual(p.defeatBoss(), []);
  assert.deepEqual(p.blowJunction(), ['junction_out']);
  assert.deepEqual(p.blowJunction(), []);
  assert.deepEqual(p.useLift(), ['lift_start']);
  assert.deepEqual(p.update(LIFT_SECONDS / 2), []);
  assert.deepEqual(p.update(LIFT_SECONDS), ['lift_up']);
  assert.deepEqual(p.enterYard(), ['crawl']);
  assert.deepEqual(p.shootLadderLock(1), ['padlock_ping_v1']);
  assert.deepEqual(p.shootLadderLock(2), ['ladder_down']);
  assert.deepEqual(p.beginFight(), [], 'not before he has had his say');
  assert.deepEqual(p.enterBarn(), ['boss_cutscene']);
  assert.deepEqual(p.enterBarn(), []);
  assert.deepEqual(p.beginFight(), ['boss_fight']);
  assert.deepEqual(p.retryFight(), ['boss_fight']);
  assert.deepEqual(p.defeatBoss(), ['sal_down']);
  assert.equal(p.lead, 'yard_office');
  assert.deepEqual(p.openSafe(), ['safe']);
  assert.deepEqual(p.openSafe(), []);
  assert.equal(p.lead, 'chapter_end');
});
