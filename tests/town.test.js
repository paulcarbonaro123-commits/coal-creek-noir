// The town answering back: weather, the phone, Gable's, the school, the pipe, the bus. All of it optional.
import test from 'node:test';
import assert from 'node:assert/strict';
import { BUS_STOP, REXALL } from '../data/map.js';
import { ANNEX } from '../data/depot.js';
import { LEVELS } from '../data/levels.js';
import { nextWeather, WEATHER, WEATHER_ORDER } from '../data/weather.js';
import { steer } from '../src/engine/physics.js';
import { Weather } from '../src/engine/weather.js';
import { SteamPipe } from '../src/world/steampipe.js';
import { Bot } from './harness.js';

const at = (b, x, y, z) => b.game.player.place({ x, y, z, yaw: 0 });

test('each level has its own weather, and W goes round all four', () => {
  assert.deepEqual(LEVELS.map((l) => l.weather), ['anthracite_fog', 'sleet_needle', 'ridge_whiteout']);
  assert.equal(WEATHER_ORDER.length, 4);
  const b = new Bot('street');
  const seen = new Set();
  for (let i = 0; i < 4; i++) seen.add(b.game.cycleWeather());
  assert.deepEqual([...seen].sort(), Object.values(WEATHER).map((w) => w.name).sort());
  assert.equal(b.level.env.weather.id, 'anthracite_fog', 'and back to where it started');
  assert.equal(nextWeather('sleet_needle') in WEATHER, true);
});

test('weather slides from one kind to the next, and black ice is slower to stop on', () => {
  const w = new Weather('sleet_needle');
  const before = w.fog;
  w.set('ridge_whiteout', 10);
  w.update(5);
  const { fog } = new Weather('ridge_whiteout');
  assert.ok(w.fog > Math.min(before, fog) && w.fog < Math.max(before, fog));
  w.update(6);
  assert.equal(w.fog, fog);
  const stop = (grip) => {
    const v = { x: 3, z: 0 };
    for (let i = 0; i < 6; i++) steer(v, { x: 0, z: 0 }, 0, true, 1 / 60, grip);
    return v.x;
  };
  assert.ok(stop(new Weather('black_ice_thaw').grip) > stop(1));
});

test('New Jersey calls: C answers it, and C is his knees again afterwards', () => {
  const b = new Bot('street');
  const heard = [];
  const speak = b.game.hud.speak.bind(b.game.hud);
  b.game.hud.speak = (who, text, ...rest) => {
    heard.push(who);
    speak(who, text, ...rest);
  };
  const { phone, player } = b.game;
  b.until('the phone', () => phone.ringing, 40);
  b.press('KeyC');
  assert.equal(phone.state, 'talking');
  assert.equal(player.crouched, false);
  b.until('her to hang up', () => phone.state === 'done', 160);
  for (const who of ['HOWARD', 'ALEXANDRA', 'MAYA']) assert.ok(heard.some((h) => h.toUpperCase().includes(who)), `${who} in ${[...new Set(heard)]}`);
  b.press('KeyC');
  b.wait(0.4);
  assert.equal(player.crouched, true);
});

test('he can let it ring, and call back from the pay phone', () => {
  const b = new Bot('street');
  const { phone } = b.game;
  b.until('the phone', () => phone.ringing, 40);
  b.until('it to stop', () => phone.state === 'missed', 30);
  at(b, 4.2, 0.15, 6.5);
  b.use('payphone');
  assert.equal(phone.state, 'talking');
});

test("Gable's: a card in the lock, a room behind it, and Luther's four miles", () => {
  const b = new Bot('street');
  at(b, 11, 0.15, 6.9);
  assert.equal(b.level.card.visible, true);
  b.use('rexall_door');
  assert.equal(b.level.card.visible, false);
  b.walk(11, 9.4);
  assert.equal(b.level.env.room.id, 'rexall');
  b.wait(5);
  assert.ok(b.log.some((l) => /clove/i.test(l)));
  b.walk(REXALL.selectric.x, 9.7);
  b.use('selectric');
  at(b, BUS_STOP.luther.x, 0.15, BUS_STOP.luther.z - 1.1);
  b.until('Luther to finish', () => b.level.driver.briefed && !b.level.driver.busy, 90);
  assert.ok(b.level.notes().carrying.length >= 2);
});

test('the pipe wants its risers in the order they drip, and says so when it does not get them', () => {
  const p = new SteamPipe([1, 2, 0]);
  assert.deepEqual(p.tap(1), ['pipe_right']);
  assert.equal(p.pressure, 40);
  assert.deepEqual(p.tap(0), ['pipe_wrong']);
  assert.equal(p.pressure, 60);
  assert.deepEqual([1, 2, 0].flatMap((i) => p.tap(i)), ['pipe_right', 'pipe_right', 'pipe_open']);
  assert.equal(p.pressure, 0);
  assert.equal(p.panel, 'open');
  assert.deepEqual(p.tap(2), ['pipe_done']);
});

test('the school: Harlan leaves, Mercer talks, the pipe opens the wall, on foot', () => {
  const b = new Bot('depot');
  b.level.guards.forEach(({ brain }) => brain.takeHit(9));
  const { harlan, mercer } = b.level;
  at(b, 20.9, 0, -7.5);
  b.walk(20.9, -3.9);
  assert.equal(harlan.state, 'here');
  b.walk(21.2, -0.2);
  b.until('him to go', () => harlan.state === 'gone', 60);
  assert.equal(harlan.people[0].rig.root.visible, false);
  b.until('Mercer to finish', () => mercer.briefed && !mercer.busy, 90);
  assert.equal(b.level.roster.visible, true);
  b.path([[22.8, 1.2], [25.4, 1.2]]);
  // What the player hears: which riser speaks, and in what order.
  const order = [];
  b.level.leakage.onStep = () => order.push(ANNEX.risers.findIndex((x) => x === b.level.leakage.spots[b.level.leakage.step][0]));
  b.until('a full turn', () => order.length >= 6, 30);
  assert.deepEqual([...new Set(order)].sort(), [0, 1, 2]);
  b.walk(26.1, 2.7);
  const wrong = b.level.pipe.order[1];
  b.use(`riser_${wrong}`);
  assert.equal(b.level.pipe.pressure, 60);
  for (const i of b.level.pipe.order) b.use(`riser_${i}`);
  assert.equal(b.level.pipe.panel, 'open');
  b.path([[28.75, 3], [28.75, 5.9], [27.2, 6.1]]);
  assert.ok(b.pos.y < -1.1, 'down there');
  b.use('tape_boiler');
  assert.equal(b.game.tapesFound, 1);
  b.path([[28.75, 6], [28.75, 2.8]]);
  assert.ok(b.pos.y > 0.1, 'and back up');
});

test('the yard: Jess rings after Novak, and the camera tape comes out of Bus 17', () => {
  const b = new Bot('towyard');
  const { phone } = b.game;
  at(b, -17, 0, 15);
  b.until('Novak to finish', () => b.level.miles.briefed && !b.level.miles.busy, 120);
  b.until('the phone', () => phone.ringing, 12);
  assert.equal(b.game.doc?.getElementById?.('phone-from').textContent ?? phone.name.textContent, "Jess O'Connell");
  b.press('KeyC');
  b.until('her to hang up', () => phone.state === 'done', 60);
  b.level.guards.forEach(({ brain }) => brain.takeHit(9));
  at(b, 20.6, 0, -25.6);
  b.use('dashcam');
  b.use('dashcam');
  assert.equal(b.level.hasDashcam, true);
  assert.ok(b.level.notes().carrying.some((c) => /Bus 17/.test(c)));
});
