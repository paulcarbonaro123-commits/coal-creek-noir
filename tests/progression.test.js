// Tapes, the trunk, the pockets and the tape deck, played through the real game.
import test from 'node:test';
import assert from 'node:assert/strict';
import { dueMilestones, KEEPSAKES, MILESTONES, reelCount, swapPocket, tapeProgress } from '../data/gear.js';
import { LEVELS } from '../data/levels.js';
import { TAPE_ZERO, TAPES } from '../src/data/cassettes.js';
import { Bot, seedRandom } from './harness.js';

const ids = (n) => TAPES.slice(0, n).map((t) => t.id);

/** Stand behind Howard's car and open the trunk. */
function trunk(b) {
  const { car } = b.level.def;
  b.game.player.place({ x: car.x - Math.cos(car.yaw) * 3.1, y: 0, z: car.z, yaw: 0 });
  b.use('howard_trunk');
}

function skipEvolution(b) {
  b.until('the evolution', () => b.game.mode === 'evolve', 4);
  b.press('Space');
  assert.equal(b.game.mode, 'play');
}

/** Six tapes from one level teach him something. Sit through it, or don't. */
function skipLessons(b) {
  b.tick();
  b.until('the lessons to end', () => {
    if (b.game.mode === 'evolve') b.press('Space');
    return b.game.mode === 'play' && !b.game.lessons.length && !b.game.evolving;
  }, 30);
}

test('the trunk pays at three, nine and eighteen, each once', () => {
  assert.deepEqual(MILESTONES.map((m) => [m.at, m.id]), [[3, 'gloves'], [9, 'die'], [18, 'cylinder']]);
  assert.deepEqual(dueMilestones(2), []);
  assert.deepEqual(dueMilestones(10).map((m) => m.id), ['gloves', 'die']);
  assert.deepEqual(dueMilestones(18, ['gloves', 'die']).map((m) => m.id), ['cylinder']);
  assert.equal(tapeProgress('street', ids(3)), 'CASSETTE 03/06 \u2014 TRUNK LOCKBOX READY');
  assert.equal(tapeProgress('street', ids(4), ['gloves']), 'CASSETTE 04/06 \u2014 5 MORE FOR THE LOCKBOX');
  assert.equal(tapeProgress('street', ids(6), ['gloves']), 'CASSETTE 06/06 \u2014 SET COMPLETE');
  assert.equal(reelCount('depot', ids(8)), '02/06');
});

test('two pockets, and never the same thing in both', () => {
  const owned = ['token', 'medal', 'die'];
  let pockets = ['token', 'medal'];
  assert.deepEqual(swapPocket(['token', 'medal'], pockets, 0), pockets, 'nothing spare, nothing changes');
  const seen = new Set();
  for (let i = 0; i < 6; i++) {
    pockets = swapPocket(owned, pockets, i % 2);
    assert.equal(new Set(pockets).size, 2);
    pockets.forEach((p) => seen.add(p));
  }
  assert.deepEqual([...seen].sort(), [...owned].sort());
  assert.deepEqual(Object.keys(KEEPSAKES).sort(), [...owned].sort());
});

test('a found tape shows its card and its count', () => {
  const b = new Bot('street');
  const cards = [];
  b.game.hud.toast = (card) => cards.push(card);
  b.game.player.place({ x: 21.4, y: 0, z: 30.2, yaw: 0 });
  b.use('tape_sideroad');
  assert.equal(b.game.tapesFound, 1);
  assert.equal(cards[0].title, 'Survey Marks');
  assert.equal(cards[0].line, 'CASSETTE 01/06 \u2014 2 MORE FOR THE LOCKBOX');
  b.game.loadLevel('street', b.game.carried);
  assert.ok(!b.level.tapes.some((t) => t.id === 'tape_sideroad'), 'and it is not there twice');
});

test('the trunk: empty, then gloves, then the die, then the cylinder and Tape 00', () => {
  const b = new Bot('street');
  trunk(b);
  assert.equal(b.game.gear.claimed.length, 0);

  ids(3).forEach((id) => b.game.addTape(id));
  trunk(b);
  assert.equal(b.game.player.gloves, false, 'not before he has looked at them');
  skipEvolution(b);
  assert.equal(b.game.player.gloves, true);
  assert.deepEqual(b.game.gear.claimed, ['gloves']);

  ids(9).slice(3).forEach((id) => b.game.addTape(id));
  skipLessons(b);
  trunk(b);
  assert.deepEqual(b.game.gear.keepsakes, ['token', 'medal', 'die']);

  ids(18).slice(9).forEach((id) => b.game.addTape(id));
  skipLessons(b);
  trunk(b);
  skipEvolution(b);
  assert.equal(b.game.gun.version, 3);
  assert.equal(b.game.gun.spec.quiet, true);
  assert.deepEqual(b.game.gear.claimed, ['gloves', 'die', 'cylinder']);
  const claimed = [...b.game.gear.claimed];
  b.wait(1);
  trunk(b);
  assert.deepEqual(b.game.gear.claimed, claimed, 'three drawers, no more');
});

test('eighteen tapes at once pay out one cutscene at a time', () => {
  const b = new Bot('depot', { carried: { tapes: ids(18) } });
  const { reserve } = b.game.gun;
  trunk(b);
  assert.equal(b.game.gun.reserve, reserve + 12, 'he already has gloves: rounds instead');
  skipEvolution(b);
  assert.deepEqual(b.game.gear.claimed, ['gloves', 'die', 'cylinder']);
});

test('what he earned goes with him, on foot and from the menu', () => {
  const b = new Bot('street', { carried: { tapes: ids(6), claimed: ['gloves', 'die'], keepsakes: ['token', 'medal', 'die'], pockets: ['die', 'medal'], gloves: true } });
  b.game.leaveLevel();
  b.until('the depot', () => b.level.def.id === 'depot', 10);
  assert.equal(b.game.tapesFound, 6);
  assert.equal(b.game.player.gloves, true);
  assert.deepEqual(b.game.gear.pockets, ['die', 'medal']);
  b.game.jumpTo('towyard');
  assert.equal(b.game.tapesFound, 6);
  assert.deepEqual(b.game.gear.pockets, ['die', 'medal']);
});

test('the car, its trunk and a way up are in every level', () => {
  for (const level of LEVELS) {
    assert.ok(level.pipes.length >= 2, level.id);
    const { start, car } = level;
    assert.ok(Math.hypot(start.x - car.x, start.z - car.z) < 8, `${level.id}: the car is by the start`);
    const b = new Bot(level.id);
    trunk(b);
  }
});

test('the last round of a loaded die staggers; the others do not', (t) => {
  seedRandom(t);
  const b = new Bot('depot', { carried: { pockets: ['die', 'medal'], keepsakes: ['token', 'medal', 'die'] } });
  let staggered = 0;
  const target = { bounds: { min: [-1, -1, -1], max: [1, 1, 1] }, headBounds: { min: [0, 90, 0], max: [1, 91, 1] }, hit: () => 'hit', stagger: () => (staggered += 1) };
  b.game.player.place({ x: 0, y: 0, z: 17.5, yaw: 0 });
  target.bounds = { min: [-0.5, 0, 14.5], max: [0.5, 2, 15] };
  b.level.targets = () => [target];
  b.wait(0.6);
  while (b.game.gun.rounds > 1) {
    b.shoot(0, 1, 14.7);
    b.wait(0.7);
  }
  assert.equal(staggered, 0);
  b.shoot(0, 1, 14.7);
  assert.equal(staggered, 1);
});

test('the notepad plays a tape, line by line, with hiss, and stops when it closes', () => {
  const b = new Bot('street', { carried: { tapes: ids(2) } });
  const { deck } = b.game;
  const played = [];
  const play = b.game.audio.play.bind(b.game.audio);
  b.game.audio.play = (name, opts) => {
    played.push(name);
    return play(name, opts);
  };
  b.press('KeyJ');
  assert.equal(b.game.notepad.onTapes, true);
  b.press('Digit5');
  assert.equal(deck.playing, false, 'he has not found that one');
  b.press('Digit1');
  assert.equal(deck.playing, true);
  b.until('the tape to run out', () => !deck.playing, 40);
  assert.equal(deck.shown, TAPES[0].lines.length);
  assert.ok(played.includes('tape_hiss') && played.includes('tape_play') && played.includes('tape_stop'));
  b.press('Digit0');
  assert.equal(deck.playing, false, 'Tape 00 is still in the lockbox');
  b.game.gear.claimed.push('cylinder');
  b.press('Digit0');
  assert.equal(deck.tape, TAPE_ZERO);
  b.press('KeyJ');
  assert.equal(b.game.notepad.open, false);
});

test('pockets change from the keyboard', () => {
  const b = new Bot('street', { carried: { keepsakes: ['token', 'medal', 'die'] } });
  b.press('KeyJ');
  b.press('KeyZ');
  assert.deepEqual(b.game.gear.pockets, ['die', 'medal']);
  assert.equal(b.game.has('token'), false);
});

test('the whistle blows once early, and Howard says one thing about it', () => {
  for (const { id } of LEVELS) {
    const b = new Bot(id);
    const blown = [];
    const play = b.game.audio.play.bind(b.game.audio);
    b.game.audio.play = (name, opts) => {
      if (name === 'curfew_whistle') blown.push(name);
      return play(name, opts);
    };
    b.level.guards.length = 0;
    b.level.whistle = 0.2;
    b.wait(8);
    assert.equal(blown.length, 1, id);
    assert.equal(b.log.filter((l) => /nine|Nine/.test(l)).length, 1, id);
  }
});
