// Late February to the thaw: what each season does to a level, the keys that preview it, and the story files behind it.
import test from 'node:test';
import assert from 'node:assert/strict';
import { LEVELS } from '../data/levels.js';
import { SEASON_SPOTS, WEATHER, WEATHER_ORDER } from '../data/weather.js';
import { soundNames } from '../src/audio/synth.js';
import { CASE_BEGINS, CHAPTERS, chapterById, EPISODES } from '../src/data/episodes.js';
import { LEADS } from '../src/data/notepad.js';
import { material } from '../src/engine/textures.js';
import { dripCover, shotCarries, stepCarries, stepSound, Weather } from '../src/world/weatherSystem.js';
import { Bot } from './harness.js';

const SEASONS = ['ch1_hard_freeze', 'ch2_dirty_slush_thaw', 'ch3_ridge_blizzard', 'epilogue_spring_thaw'];

/** Everything played in the world, by name. */
function listen(b) {
  const heard = [];
  const { audio } = b.game;
  const playAt = audio.playAt.bind(audio);
  audio.playAt = (name, pos, opts) => {
    heard.push({ name, pos: [...pos] });
    return playAt(name, pos, opts);
  };
  return heard;
}

test('eighteen days, four seasons, no gaps', () => {
  assert.deepEqual(WEATHER_ORDER, SEASONS);
  assert.deepEqual(CHAPTERS.map((c) => c.weather), SEASONS);
  let day = 1;
  for (const c of CHAPTERS) {
    assert.equal(c.days[0], day, c.id);
    day = c.days[1] + 1;
  }
  assert.equal(day - 1, 18);
  const date = (n) => new Date(Date.parse(`${CASE_BEGINS}T00:00:00Z`) + (n - 1) * 86400000);
  assert.equal(date(1).getUTCDay(), 2, 'it starts on a Tuesday');
  assert.equal(date(18).toISOString().slice(0, 10), '2026-03-20', 'and ends on the first day of spring');
});

test('every episode on paper is a level that stands up', () => {
  assert.deepEqual(LEVELS.map((l) => l.id), EPISODES.map((e) => e.id));
  for (const [i, e] of EPISODES.entries()) {
    assert.ok(chapterById(e.chapter)?.built, e.id);
    assert.ok(WEATHER[e.weather], e.weather);
    assert.ok(LEADS[e.lead], e.lead);
    assert.equal(e.next, EPISODES[i + 1]?.id ?? null);
    assert.ok(LEVELS[i].colliders.length && SEASON_SPOTS[e.id], e.id);
  }
});

test('a running eave covers a footstep a little, and only when it runs', () => {
  const thaw = new Weather('ch2_dirty_slush_thaw');
  const eaves = SEASON_SPOTS.street.eaves;
  const under = dripCover(eaves, { x: 11, y: 0.15, z: 6.96 });
  assert.ok(under > 0.95);
  assert.equal(dripCover(eaves, { x: -30, y: 0, z: 0 }), 0);
  assert.equal(dripCover(eaves, { x: 11, y: 9, z: 6.96 }), 0, 'not from the roof above it');
  const covered = stepCarries(10, thaw, { cover: under });
  assert.ok(covered < 7.6 && covered > 6.5, `${covered}`);
  assert.equal(stepCarries(10, thaw), 10);
  assert.equal(stepCarries(10, thaw, { cover: 1, indoors: 1 }), 10);
  assert.equal(stepCarries(10, new Weather('ch1_hard_freeze'), { cover: 1 }), 10, 'frozen eaves are quiet');
});

test('the blizzard swallows a gunshot outdoors, and the guards hear less of it', () => {
  assert.equal(shotCarries(new Weather('ch1_hard_freeze')), 1);
  const storm = new Weather('ch3_ridge_blizzard');
  assert.ok(shotCarries(storm) < 0.5);
  assert.equal(shotCarries(storm, 1), 1);
  const radius = (id) => {
    const b = new Bot('street');
    b.game.previewWeather(id);
    b.wait(2);
    let loudest = 0;
    b.game.emitNoise = (r) => (loudest = Math.max(loudest, r));
    b.shoot(b.pos.x + 3, 6, b.pos.z);
    return loudest;
  };
  const [clear, blown] = [radius('ch1_hard_freeze'), radius('ch3_ridge_blizzard')];
  assert.ok(clear > 0 && blown < clear * 0.5, `${blown} of ${clear}`);
});

test('boots sound like the season', () => {
  const w = Object.fromEntries(SEASONS.map((id) => [id, new Weather(id)]));
  assert.equal(stepSound('fresh_snow', w.ch1_hard_freeze), 'dry_snow');
  assert.equal(stepSound('fresh_snow', w.ch2_dirty_slush_thaw), 'slush');
  assert.equal(stepSound('fresh_snow', w.ch3_ridge_blizzard), 'fresh_snow');
  assert.equal(stepSound('dirt', w.ch2_dirty_slush_thaw), 'mud');
  assert.equal(stepSound('asphalt', w.ch2_dirty_slush_thaw), 'asphalt');
  for (const s of ['dry_snow', 'slush', 'mud']) assert.ok(soundNames().includes(`step_${s}_0`), s);
});

for (const { id } of LEVELS) {
  test(`${id}: each season dresses the level, and adds no lights`, () => {
    const b = new Bot(id);
    const lights = () => {
      let n = 0;
      b.level.scene.traverse((o) => (n += o.isLight ? 1 : 0));
      return n;
    };
    const { seasons } = b.level;
    const before = lights();
    const show = (season) => {
      b.game.previewWeather(season);
      b.wait(2);
      assert.equal(lights(), before, season);
    };
    show('ch1_hard_freeze');
    assert.deepEqual([seasons.banks.visible, seasons.under.visible], [false, false]);
    const cold = material('asphalt').roughness;
    show('ch2_dirty_slush_thaw');
    assert.deepEqual([seasons.banks.visible, seasons.under.visible], [true, true]);
    assert.ok(material('asphalt').roughness < cold * 0.6, 'wet');
    assert.ok(material('snow').color.r < 0.8, 'gray');
    show('ch3_ridge_blizzard');
    assert.ok(b.level.env.weather.reach < 0.8);
    assert.equal(seasons.banks.visible, false);
    show('epilogue_spring_thaw');
    assert.ok(b.game.sky.sunIntensity > 1.5 && b.game.sky.streetlight === 0, 'morning');
    assert.ok(seasons.birds.length >= 4 && seasons.birds.every((k) => k.mesh.visible), `${seasons.birds.length} birds`);
    b.game.previewWeather(null);
    b.wait(2);
    assert.equal(b.level.env.weather.id, b.level.def.weather);
    assert.equal(b.game.sky.streetlight, 1, 'night again');
  });
}

test('the freeze knocks, the thaw drips, and spring sings from the wires', () => {
  const b = new Bot('street');
  const heard = listen(b);
  const names = () => new Set(heard.splice(0).map((h) => h.name));
  b.wait(25);
  assert.ok(names().has('steam_knock'));
  b.game.previewWeather('ch2_dirty_slush_thaw');
  b.game.player.place({ x: 11, y: 0.15, z: 5.9, yaw: 0 });
  b.wait(8);
  const wet = names();
  assert.ok(wet.has('eave_drip') && wet.has('tin_drip'), [...wet].join());
  b.game.previewWeather('epilogue_spring_thaw');
  b.wait(20);
  const songs = heard.filter((h) => h.name.startsWith('bird_'));
  assert.equal(new Set(songs.map((h) => h.name)).size, 3);
  assert.ok(songs.every((h) => h.pos[1] > 4), 'from up on the wire');
});

test('a gunshot empties the wires, and they come back', () => {
  const b = new Bot('street');
  b.game.previewWeather('epilogue_spring_thaw');
  b.wait(2);
  const { birds } = b.level.seasons;
  b.level.hearGunshot([0, 1.5, 0]);
  b.wait(4);
  assert.ok(birds.every((k) => !k.mesh.visible));
  b.wait(25);
  assert.ok(birds.every((k) => k.mesh.visible && k.mesh.position.y === k.home[1]));
});

test('a previewed season follows him to the next level; the level keeps its own underneath', () => {
  const b = new Bot('street');
  b.game.previewWeather('epilogue_spring_thaw');
  b.game.jumpTo('depot');
  assert.equal(b.level.env.weather.id, 'epilogue_spring_thaw');
  b.game.turnWeather('black_ice_thaw', 1);
  assert.equal(b.level.env.weather.id, 'epilogue_spring_thaw', 'the preview stays up');
  b.game.previewWeather(null);
  assert.equal(b.level.env.weather.id, 'black_ice_thaw');
});

test('U plays every evolution in turn and changes nothing he owns', () => {
  const b = new Bot('street');
  const { game } = b;
  const gear = () => JSON.stringify([game.gun.version, game.lamp.version, game.lamp.on, game.slot, game.gun.rounds, game.gun.reserve, game.carried]);
  const before = gear();
  const seen = [];
  for (let i = 0; i < 7; i++) {
    b.press('KeyU');
    b.until('the cutscene', () => game.mode === 'evolve', 3);
    seen.push(game.evolution.kind);
    b.wait(0.3);
    b.press('Space');
    assert.equal(game.mode, 'play');
    assert.equal(gear(), before, seen.at(-1));
  }
  assert.equal(new Set(seen).size, 7);
});
