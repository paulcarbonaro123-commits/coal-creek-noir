// A bot plays the real game from the first line to the end card, one keypress at a time.
import test from 'node:test';
import assert from 'node:assert/strict';
import { DEPOT, FLEET_ROUTE } from '../data/depot.js';
import { HOWARD } from '../src/data/dialogue.js';
import { PROPS } from '../data/map.js';
import { YARD } from '../data/towyard.js';
import { Bot, seedRandom } from './harness.js';

const heard = (bot, key) => assert.ok(bot.log.includes(HOWARD[key]), `Howard never said ${key}`);
const guard = (bot, id) => bot.level.guards.find((g) => g.brain.config.id === id).brain;

// ----------------------------------------------------------------- Level 1 ----

test('Level 1, quiet: salt, hatch, trunk, .357, padlock, deed, coal tunnel', (t) => {
  seedRandom(t);
  const b = new Bot('street');
  assert.equal(b.game.gun.version, 1);
  b.walk(PROPS.salt.x, -6.4);
  b.use('salt');
  b.path([[-2.2, -4], [-2.6, -12], [-2.6, -19], [1, -25], [4.1, -24]]);
  b.use('hatch');
  b.until('the ice', () => b.puzzle.latch === 'free', 40);
  b.use('hatch');
  b.wait(1);
  b.walk(4.1, -18);
  assert.ok(Math.abs(b.pos.y + 3) < 0.05, `cellar floor, got ${b.pos.y}`);

  // The .38 only scratches it.
  b.path([[4, -15.4], [7.6, -15.2]]);
  const lock = b.level.items.find((i) => i.id === 'padlock');
  const at = lock.min.map((v, i) => (v + lock.max[i]) / 2);
  assert.ok(b.shoot(...at));
  heard(b, 'padlock_ping_v1');

  b.walk(PROPS.trunk.x + 1.2, PROPS.trunk.z);
  b.use('trunk');
  b.until('the evolution', () => b.game.mode === 'evolve', 4);
  b.wait(1);
  b.press('Space');
  assert.equal(b.game.mode, 'play');
  assert.equal(b.game.gun.version, 2);
  heard(b, 'trunk_after');

  b.path([[4, -15.4], [7.6, -15.2]]);
  b.shoot(...at);
  assert.equal(b.puzzle.cage, 'broken');
  b.path([[7.6, -13.4], [PROPS.evidence.x - 0.2, -12.6]]);
  b.use('evidence');
  assert.equal(b.level.lead, 'done');
  b.walk(8.2, PROPS.tunnel.z - 0.2);
  b.use('tunnel');
  b.until('the depot', () => b.level.def.id === 'depot', 6);
  assert.equal(b.game.gun.version, 2, 'the .357 comes along');
  assert.equal(b.game.mode, 'play');
  for (const s of ['asphalt', 'dirt', 'fresh_snow', 'concrete']) assert.ok(b.surfaces.has(s), `never heard ${s}`);
});

test('Level 1, loud: fire escape, breaker, crates, dumpster', (t) => {
  seedRandom(t);
  const b = new Bot('street');
  const { player } = b.game;
  b.path([[-2.6, -5], [-3, -13.55]]);
  b.input.down.add('KeyW');
  b.look(-6, 1.6, -13.55);
  b.until('the ladder', () => player.mode === 'ladder', 3);
  b.until('the landing', () => player.mode === 'walk', 6);
  b.input.down.clear();
  b.path([[-4.3, -20.7], [-10.2, -21.2]]);
  b.wait(1);
  assert.equal(b.pos.y, 0);
  b.walk(-11, -21);
  b.use('breaker');
  assert.equal(b.puzzle.breakerOn, true);
  // The fence is too tall to clear without the crates.
  assert.throws(() => b.walk(-3.5, -22, { jump: true, limit: 5 }), /stuck/);
  b.walk(-8.6, -24.2);
  b.walk(-7.05, -25.3, { jump: true, limit: 4 });
  b.walk(-5.85, -25.3, { jump: true, limit: 4 });
  b.walk(-3.6, -25.3, { jump: true, limit: 4, near: 0.4 });
  b.wait(1);
  b.path([[-2.6, -19], [-2.6, -14.3]]);
  b.use('dumpster');
  b.wait(0.8);
  assert.equal(player.hiding, true);
  b.input.down.add('ControlLeft');
  b.wait(0.8);
  assert.ok(player.eyePosition()[1] < 1.25, 'crouched, he is below the rim');
  b.use('tape_dumpster');
  assert.equal(b.game.tapesFound, 1, 'the tape in the trash');
  b.input.down.clear();
  b.look(-1.05, 1.6, -20);
  b.tick();
  b.press('KeyE');
  b.wait(0.8);
  assert.equal(player.mode, 'walk');
});

test('the breaker enclosure cannot be entered from the lot', (t) => {
  seedRandom(t);
  const b = new Bot('street');
  b.game.player.place({ x: -3.5, y: 0, z: -23, yaw: 0 });
  assert.throws(() => b.walk(-8, -23, { jump: true, keys: ['ShiftLeft'], limit: 6 }), /stuck/);
});

// ----------------------------------------------------------------- Level 2 ----

const TO_SHED = [[0, 1.6], [-7.5, 1.6], [-7.5, -10.6], [4.6, -11], [16, -11.4], [16.4, -15], [16.4, -22], [18.4, -28.9], [21, -28.9]];

/** From the dispatcher's door to the service road. Both routes in end this way. */
function finishDepot(b) {
  b.walk(11.6, 5.6);
  b.use('locker');
  assert.equal(b.game.lamp.version, 1);
  b.walk(11.8, 6.3);
  b.use('bench');
  b.until('the evolution', () => b.game.mode === 'evolve', 4);
  b.press('Enter');
  assert.equal(b.game.lamp.version, 2);
  heard(b, 'lamp_after');

  // Ink the eye skips: nothing without the beam, plain with it.
  const words = b.level.ciphers.find((c) => c.id === 'office_words');
  b.walk(7.4, 3.8);
  b.game.lamp.on = false;
  b.look(...words.pos);
  b.wait(1);
  assert.ok(words.seen < 0.05);
  b.game.lamp.on = true;
  b.wait(1);
  assert.ok(words.seen > 0.5, `ink at ${words.seen}`);

  b.path([[5.4, 3.7], [2.6, 3.7], [0, 1.6], [-7.5, 1.6], [-7.5, -11], [-7.5, -15], [-2, -18.8]]);
  b.walk(-2, -22, { jump: true, limit: 8 });
  b.wait(0.6);
  assert.ok(Math.abs(b.pos.y - DEPOT.boxcar.floor) < 0.05, `boxcar floor, got ${b.pos.y}`);
  b.walk(0.6, -22.2);
  b.use('manifest');
  heard(b, 'manifest');
  b.path([[-2, -22], [-2, -17.5], [4, -15], [16, -14.8], [22, -9.4], [30.9, -9]]);
  b.use('road');
  b.until('the tow-yard', () => b.level.def.id === 'towyard', 6);
  assert.equal(b.game.lamp.version, 2);
}

test('Level 2, loud: valve, starter, the number on the board, keypad', (t) => {
  seedRandom(t);
  const b = new Bot('depot');
  assert.equal(b.game.gun.version, 2, 'jumping in grants the .357');
  b.walk(-12.2, 13.2);
  b.until('Jess', () => b.puzzle.briefed, 90);
  assert.equal(b.level.lead, 'depot_gate');
  b.path([[-0.7, 11.4], [-0.7, 1.6], [2.9, 3.6]]);
  b.use('gate');
  heard(b, 'gate_dead');
  b.walk(2.9, 2.5);
  b.use('key_4');
  heard(b, 'keypad_dead');
  b.path(TO_SHED);
  b.walk(22.6, -27.9);
  b.use('starter');
  heard(b, 'starter_dry');
  b.walk(23.4, -27.4);
  b.use('valve');
  b.walk(22.6, -27.9);
  const yard = guard(b, 'yard');
  yard.reset();
  b.use('starter');
  assert.equal(b.puzzle.power, true);
  assert.notEqual(yard.state, 'patrol', 'the generator brings company');
  assert.equal(b.level.lead, 'depot_code');
  b.path([...TO_SHED].reverse());
  b.walk(2.9, 2.5);
  for (const k of '1111') b.use(`key_${k}`);
  heard(b, 'keypad_wrong');
  assert.equal(b.puzzle.gate, 'locked');
  for (const k of FLEET_ROUTE) b.use(`key_${k}`);
  assert.equal(b.puzzle.gate, 'open');
  b.path([[2.6, 3.7], [5.4, 3.7]]);
  finishDepot(b);
  for (const s of ['asphalt', 'tile', 'gravel', 'concrete', 'metal_grating']) assert.ok(b.surfaces.has(s), `never heard ${s}`);
});

test('Level 2, quiet: push the cart, climb the transom, open the gate from inside', (t) => {
  seedRandom(t);
  const b = new Bot('depot');
  b.path([[-20, 13.4], [-0.7, 13], [-0.7, 1.6], [-7.6, 1.6], [-7.6, -4.7], [-6, -4.7]]);
  const cart = b.level.world.get('cart');
  const start = cart.min[0];
  assert.throws(() => b.walk(6, -4.7, { limit: 7 }), /stuck/, 'the wall stops the cart');
  assert.ok(cart.min[0] - start > 4, `the cart rolled ${cart.min[0] - start}`);
  assert.ok(cart.max[0] > 3.6, 'and is under the transom');
  assert.equal(b.level.cart.position.x, (cart.min[0] + cart.max[0]) / 2, 'what you see is what you stand on');
  b.walk((cart.min[0] + cart.max[0]) / 2, -4.6, { jump: true, limit: 5 });
  b.until('footing', () => b.game.player.grounded, 2);
  b.walk(6, -4.4, { jump: true, limit: 8 });
  assert.equal(b.puzzle.inside, true);
  heard(b, 'transom_through');
  b.path([[9, -3], [10.65, -1.2], [10.65, 1.4], [5.3, 2.6]]);
  b.use('release');
  assert.equal(b.puzzle.gate, 'open');
  assert.equal(b.puzzle.power, false, 'and the lights never came on');
  finishDepot(b);
});

test('the transom is out of reach without the cart', (t) => {
  seedRandom(t);
  const b = new Bot('depot');
  b.game.player.place({ x: 2.8, y: DEPOT.floor, z: -4.4, yaw: 0 });
  assert.throws(() => b.walk(6, -4.4, { jump: true, limit: 6 }), /stuck/);
});

test('guards shoot back, and can be put down', (t) => {
  seedRandom(t, 3);
  const b = new Bot('depot', { ghost: false });
  const brain = guard(b, 'yard');
  b.level.guards = b.level.guards.filter((g) => g.brain === brain);
  b.game.player.place({ x: 2, y: 0, z: -19.4, yaw: 0 });
  b.wait(0.5); // Howard raises the gun
  b.shoot(brain.pos.x, brain.pos.y + 1.2, brain.pos.z);
  assert.equal(brain.state, 'combat');
  // Two misses and he loses Howard in the dark. A shot into the ballast brings him back.
  for (let i = 0; i < 6 && b.game.health === 100; i++) {
    if (brain.state !== 'combat') b.shoot(b.pos.x + 2, 0, b.pos.z);
    for (let t = 0; t < 8 && b.game.health === 100; t += 0.1) b.wait(0.1);
  }
  assert.ok(b.game.health < 100, 'a bullet lands');
  for (let i = 0; i < 12 && brain.state !== 'down'; i++) {
    b.shoot(brain.pos.x, brain.pos.y + 1.2, brain.pos.z);
    b.wait(0.6);
  }
  assert.equal(brain.state, 'down');
});

test('the arc flash plunges the platform into the dark', (t) => {
  seedRandom(t);
  const b = new Bot('depot', { carried: { lamp: 2 } });
  b.game.player.place({ x: 2, y: DEPOT.floor, z: -11, yaw: Math.PI / 2 });
  const J = DEPOT.junction;
  assert.ok(b.level.canopyLights.every((f) => f.power > 0));
  b.wait(0.5);
  b.pulse(J.x, J.y, J.z + 0.3);
  assert.ok(b.level.canopyLights.every((f) => !f.lit), 'one box, four lights');
  assert.equal(b.game.lamp.ready, false, 'and it needs a moment');
  b.game.lamp.on = false;
  b.wait(0.2);
  assert.ok(b.level.lightOn(b.pos) < 0.5);
});

// ----------------------------------------------------------------- Level 3 ----

/** Through the junction box, the lift, the drain and the ladder, to Sal. */
function reachBarn(b) {
  b.path([[-24, 18.4], [-17, 15.4]]);
  b.until('Miles', () => b.puzzle.briefed, 120);
  b.path([[-8, 16], [5, 15.9], [12, 17.4], [12, 22.4], [18.9, 22.4]]);
  const garage = guard(b, 'garage');
  const J = YARD.junction;
  b.pulse(J.x, J.y, J.z + 0.3);
  assert.equal(b.puzzle.junction, 'blown');
  assert.equal(b.level.floodlight.lit, false, 'the floodlight dies with its box');
  let nearest = Infinity;
  b.until('the guard to walk out', () => (nearest = Math.min(nearest, Math.hypot(garage.pos.x - J.x, garage.pos.z - 16.3))) < 1.5, 25);
  b.path([[19.4, 22.4], [19.4, 17], [16.7, 17], [16.7, 13.4], [20.7, 13.4]]);
  assert.throws(() => b.walk(20.7, 8, { limit: 3 }), /stuck/, 'the parked sedan is a lid');
  b.path([[18.2, 13.4], [18.2, 4.4]]);
  b.use('lift_switch');
  b.until('the lift', () => b.puzzle.lift === 1, 6);
  heard(b, 'lift_up');
  b.path([[18.2, 13.4], [20.7, 13.4], [20.7, 8.6]]);
  assert.ok(b.pos.y < -1.2, `pit floor, got ${b.pos.y}`);
  assert.throws(() => b.walk(20.7, 2, { limit: 3 }), /stuck/, 'too low to walk');
  b.path([[20.7, -1.2], [20.7, -4.4]], { keys: ['ControlLeft'] });
  assert.ok(Math.abs(b.pos.y) < 0.05, 'out in the yard');
  heard(b, 'crawl');
  b.wait(0.3);
  assert.equal(b.level.lead, 'yard_ladder');
  b.path([[17.4, -5.4], [10, -8], [0, -11.8], [-11, -10.4], [-18.6, -8], [-19.4, -16], [-18.4, -24]]);
  // Hauled up: no way to grab it yet.
  assert.throws(() => b.walk(-14, -24, { limit: 2 }), /stuck/);
  assert.equal(b.game.player.mode, 'walk');
  b.walk(-18.4, -24);
  const K = YARD.ladderLock;
  b.shoot(K.x, K.y - 0.04, K.z);
  assert.equal(b.puzzle.ladder, 'lowered');
  b.wait(1);
  b.input.down.add('KeyW');
  b.look(-14, 1.6, -24);
  b.until('the ladder', () => b.game.player.mode === 'ladder', 4);
  b.until('the landing', () => b.game.player.mode === 'walk', 6);
  b.input.down.clear();
  assert.ok(Math.abs(b.pos.y - YARD.loft) < 0.1, `landing, got ${b.pos.y}`);
}

/** Light out, then lead. Returns how often he was blinded. */
function fightSal(b, limit = 240) {
  const { sal } = b.level;
  let stunned = 0;
  let time = 0;
  const reach = (eye, p) => Math.hypot(...p.map((v, i) => v - eye[i]));
  while (sal.state !== 'down' && time < limit) {
    const eye = b.game.player.eyePosition();
    const light = b.level.worklights.find((f) => f.lit && Math.hypot(f.pos[0] - sal.pos.x, f.pos[2] - sal.pos.z) < 8 && reach(eye, f.pos) < 15 && b.level.world.lineOfSight(eye, f.pos));
    if (sal.state !== 'blind' && light && b.game.lamp.ready) {
      b.pulse(...light.pos);
      if (sal.state === 'blind') stunned += 1;
    } else if (b.level.world.lineOfSight(eye, sal.eye)) b.shoot(sal.pos.x, sal.pos.y + 1.2, sal.pos.z);
    b.wait(0.2);
    time += 0.2;
    b.game.gun.reserve = Math.max(12, b.game.gun.reserve);
  }
  assert.equal(sal.state, 'down', `Sal still has ${sal.health} after ${time.toFixed(0)}s`);
  return stunned;
}

test('Level 3: junction, lift, drain, ladder, Sal, safe, end of chapter', (t) => {
  seedRandom(t);
  const b = new Bot('towyard');
  assert.deepEqual([b.game.gun.version, b.game.lamp.version], [2, 2], 'jumping in grants both tools');
  reachBarn(b);
  b.walk(-15.75, -21.9);
  b.input.down.add('KeyW');
  b.look(0, 6, -21.9);
  b.until('Sal to speak', () => b.game.mode === 'cutscene', 4);
  b.input.down.clear();
  b.wait(2);
  assert.equal(b.level.howard.root.visible, true);
  b.press('Space');
  assert.equal(b.game.mode, 'play');
  assert.equal(b.puzzle.boss, 'fight');
  assert.equal(b.level.howard.root.visible, false);
  assert.ok(fightSal(b) > 0, 'blowing a worklight blinded him at least once');
  assert.equal(b.puzzle.boss, 'down');
  heard(b, 'sal_down');

  b.path([[-13.7, -22], [-13.7, -34.7], [5.8, -34.8], [13.2, -34.9], [13.8, -32.5], [9.2, -31], [9, -23], [8.2, -17]]);
  assert.ok(b.pos.y < 0.1, 'down the loft stairs');
  b.use('office_door');
  heard(b, 'office_open');
  b.path([[10.8, -17.1], [12.7, -15.8]]);
  b.use('safe');
  heard(b, 'safe');
  b.until('the ending', () => b.game.mode === 'ending', 8);
  const page = () => b.doc.getElementById('ending').text;
  assert.match(page(), /THE COLLECTOR/);
  const pages = new Set();
  for (let i = 0; i < 12 && !/End of Chapter 1/.test(page()); i++) {
    b.press('Space');
    b.wait(0.1);
    pages.add(page());
  }
  assert.match(page(), /End of Chapter 1.*Chapter 2: Bad Odds & Burn Barrels Ready Next/);
  assert.ok(pages.size >= 5, 'the monologue plays line by line');
  b.wait(1);
  b.press('Space');
  assert.equal(b.game.mode, 'title');
  assert.equal(b.level.def.id, 'street');
});

test('losing to Sal costs the round, not the level', (t) => {
  seedRandom(t);
  const b = new Bot('towyard', { ghost: false });
  b.game.player.place({ x: -15.8, y: YARD.loft, z: -21.9, yaw: -Math.PI / 2 });
  b.input.down.add('KeyW');
  b.until('Sal to speak', () => b.game.mode === 'cutscene', 4);
  b.input.down.clear();
  b.until('him to finish talking', () => b.game.mode === 'play', 90);
  const { sal } = b.level;
  sal.takeHit(3);
  b.game.hurt(200);
  assert.equal(b.game.downTimer, 0, 'St. Christopher takes the first one');
  b.wait(1);
  b.game.hurt(200);
  b.until('Howard to come round', () => b.game.downTimer <= 0, 4);
  assert.ok(b.game.health > 0);
  assert.equal(b.puzzle.boss, 'fight');
  assert.equal(sal.health, 14);
  assert.notEqual(sal.state, 'idle');
  assert.ok(Math.abs(b.pos.y - YARD.loft) < 0.1);
});
