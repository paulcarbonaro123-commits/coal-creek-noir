// Six tapes a level, and what each set teaches: the boot, the collar hook and the Coachman.
import test from 'node:test';
import assert from 'node:assert/strict';
import { MOVES, movesBefore, movesFor, TAPES_PER_LEVEL } from '../data/gear.js';
import { LEVELS } from '../data/levels.js';
import { COACHMAN, MELEE } from '../data/weapons.js';
import { TAPES } from '../src/data/cassettes.js';
import { MeleeClock } from '../src/weapons/moves.js';
import { Bot, seedRandom } from './harness.js';

const of = (level) => TAPES.filter((t) => t.level === level).map((t) => t.id);

/** Put one guard in front of Howard, looking the other way, and freeze the rest. */
function face(b, gap = 1.1) {
  const g = b.level.guards[0];
  b.level.guards.slice(1).forEach(({ brain }) => brain.takeHit(9));
  const { pos } = g.brain;
  b.game.player.place({ x: pos.x, y: pos.y, z: pos.z + gap, yaw: 0 });
  g.brain.yaw = Math.PI;
  b.look(pos.x, pos.y + 1.2, pos.z);
  return g.brain;
}

test('six tapes in every level, and each set teaches one thing', () => {
  for (const level of LEVELS) assert.equal(of(level.id).length, TAPES_PER_LEVEL, level.id);
  assert.deepEqual(movesFor(of('street')), ['kick']);
  assert.deepEqual(movesFor(of('depot')), ['hook']);
  assert.deepEqual(movesFor(of('towyard')), ['coachman']);
  assert.deepEqual(movesFor(TAPES.map((t) => t.id)), Object.keys(MOVES));
  for (const { id } of LEVELS) assert.deepEqual(movesFor(of(id).slice(1)), [], `${id}: five is not six`);
});

for (const [level, move] of [['street', 'kick'], ['depot', 'hook'], ['towyard', 'coachman']]) {
  test(`${level}: the sixth tape teaches the ${move}, with a cutscene that can be skipped`, () => {
    const b = new Bot(level);
    const tapes = of(level);
    tapes.slice(0, 5).forEach((id) => b.game.addTape(id));
    b.wait(2);
    assert.equal(b.game.hasMove(move), false);
    b.game.addTape(tapes[5]);
    b.until('the lesson', () => b.game.mode === 'evolve', 6);
    b.press('Space');
    assert.equal(b.game.mode, 'play');
    assert.equal(b.game.hasMove(move), true);
    b.game.loadLevel(level, b.game.carried);
    assert.equal(b.game.hasMove(move), true, 'and he does not forget it');
  });
}

test('jumping to a level brings the moves from the ones before it', () => {
  assert.deepEqual(movesBefore('street'), []);
  assert.deepEqual(movesBefore('towyard'), ['kick', 'hook']);
  const b = new Bot('street');
  b.game.jumpTo('towyard');
  assert.deepEqual(['kick', 'hook', 'coachman'].map((m) => b.game.hasMove(m)), [true, true, false]);
  b.game.settings.set('grantMoves', true);
  assert.equal(b.game.hasMove('coachman'), true, 'the playtest switch lends him the rest');
  b.game.settings.set('grantMoves', false);
  assert.equal(b.game.hasMove('coachman'), false);
});

test('a move lands once, at its moment, and then he has to get his balance back', () => {
  for (const kind of ['kick', 'hook']) {
    const clock = new MeleeClock();
    assert.ok(clock.start(kind));
    assert.ok(!clock.start(kind), 'not twice at once');
    let hits = 0;
    let t = 0;
    while (clock.busy && t < 5) {
      if (clock.update(1 / 60)) hits += 1;
      t += 1 / 60;
    }
    assert.equal(hits, 1, kind);
    assert.ok(t > 0.3 && t < 2, `${kind}: ${t}`);
  }
});

test('without the tapes, V, Q and 3 do nothing', () => {
  const b = new Bot('street');
  for (const key of ['KeyV', 'KeyQ', 'Digit3']) b.press(key);
  assert.equal(b.game.melee.busy, false);
  assert.equal(b.game.slot, 1);
});

const DOORS = [['street', 'stockroom_door', { x: 13.1, y: 0.15, z: 11.2 }], ['depot', 'boiler_crates', { x: 19, y: 0.15, z: -0.1 }], ['towyard', 'yard_shed', { x: 32.15, y: 0, z: -9.4 }]];
for (const [level, id, from] of DOORS) {
  test(`${level}: the boot takes ${id} off its hinges, loudly`, () => {
    const b = new Bot(level, { carried: { moves: ['kick'] } });
    const noises = [];
    const emit = b.game.emitNoise.bind(b.game);
    b.game.emitNoise = (r, ...rest) => {
      noises.push(r);
      emit(r, ...rest);
    };
    const { min, max } = b.level.def.colliders.find((c) => c.id === id);
    b.game.player.place({ ...from, yaw: 0 });
    b.look((min[0] + max[0]) / 2, 1.2, (min[2] + max[2]) / 2);
    b.press('KeyV');
    b.wait(1);
    assert.equal(b.level.breakables.has(id), false);
    assert.ok(b.level.world.disabled.has(id), 'the way through is open');
    assert.ok(Math.max(...noises) >= 12, 'half the block heard it');
    assert.ok(b.level.debris.length > 2);
    b.wait(4);
    assert.ok(b.level.debris.every((d) => d.still), 'and the pieces come to rest');
  });
}

test('the boot throws a guard back and leaves him standing there stupid', (t) => {
  seedRandom(t);
  const b = new Bot('depot', { carried: { moves: ['kick'] } });
  const brain = face(b);
  const from = { ...brain.pos };
  b.press('KeyV');
  b.wait(0.9);
  assert.ok(brain.stunned > 0 || brain.state === 'down');
  assert.ok(Math.hypot(brain.pos.x - from.x, brain.pos.z - from.z) > 0.8, 'he went somewhere');
});

test('the collar hook empties his hands, quietly', (t) => {
  seedRandom(t);
  const b = new Bot('depot', { carried: { moves: ['hook'] } });
  const brain = face(b);
  assert.equal(brain.armed, true);
  b.press('KeyQ');
  b.wait(0.9);
  assert.equal(brain.disarmed, true);
  assert.equal(brain.armed, false);
  assert.ok(brain.stunned > 0);
  assert.ok(MELEE.hook.noiseRadius < MELEE.kick.noiseRadius / 2);
});

test('the Coachman: slot 3, two shells, one bad day, and no padlock argues with it', (t) => {
  seedRandom(t);
  const b = new Bot('towyard', { carried: { moves: ['coachman'] } });
  b.press('Digit3');
  assert.equal(b.game.slot, 3);
  b.wait(1);
  const { coachman } = b.game;
  assert.equal(coachman.rounds, 2);
  const K = b.level.def.id === 'towyard' && { x: -15.32, y: 3.35, z: -23.35 };
  b.game.player.place({ x: -18, y: 0, z: -23.35, yaw: -Math.PI / 2 });
  b.wait(0.3);
  b.look(K.x, K.y, K.z);
  b.press('Mouse0');
  assert.equal(coachman.rounds, 1);
  assert.equal(b.puzzle.ladder, 'lowered');
  b.wait(1);
  b.press('Mouse0');
  assert.equal(coachman.rounds, 0);
  const { reserve } = coachman;
  b.press('KeyR');
  b.wait(4);
  assert.equal(coachman.rounds, 2);
  assert.equal(coachman.reserve, reserve - 2);
  b.press('Digit1');
  assert.equal(b.game.slot, 1);
  assert.ok(COACHMAN.pellets >= 8);
});
