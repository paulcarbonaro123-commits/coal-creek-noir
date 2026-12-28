// Howard's weight: acceleration, stopping, wall slide, step-up, gravity, coyote time, and pipes.
import test from 'node:test';
import assert from 'node:assert/strict';
import { LEVELS } from '../data/levels.js';
import { CollisionWorld } from '../src/engine/collision.js';
import { accelerate, applyFriction, canStepUp, LandingDip, PHYSICS, projectOnWall } from '../src/engine/physics.js';
import { CLIMB, PipeClimb, pipeEnd, pipeLength, pipePoint } from '../src/engine/pipes.js';
import { Player } from '../src/engine/player.js';
import { Bot } from './harness.js';

const DT = 1 / 60;
const FLOOR = [{ id: 'floor', x0: -50, x1: 50, z0: -50, z1: 50, y: 0, surface: 'asphalt' }];
const solid = (id, min, max) => ({ id, min, max, kind: 'wall', surface: 'concrete', opaque: true });

/** A player on an empty lot. yaw 0 faces -z. */
function howard({ solids = [], ground = FLOOR, at = { x: 0, y: 0, z: 0 }, yaw = 0 } = {}) {
  const player = new Player(new CollisionWorld(solids, ground, []), { ...at, yaw });
  const down = new Set();
  const hits = new Set();
  const input = { dx: 0, dy: 0, held: (...k) => k.some((c) => down.has(c)), hit: (...k) => k.some((c) => hits.has(c)) };
  const run = (seconds, each) => {
    for (let t = 0; t < seconds - 1e-9; t += DT) {
      player.update(DT, input);
      hits.clear();
      each?.(t);
    }
  };
  return { player, down, hits, run };
}

test('he is at a walk in a fifth of a second and stops inside half a meter', () => {
  const { player, down, run } = howard();
  down.add('KeyW');
  run(0.2);
  assert.ok(player.speed > 3.6 * 0.85, `${player.speed} m/s after 0.2 s`);
  run(1);
  const from = player.pos.z;
  down.clear();
  run(0.5);
  assert.equal(player.speed, 0, 'no ice');
  assert.ok(Math.abs(player.pos.z - from) < 0.5, `slid ${Math.abs(player.pos.z - from)} m`);
});

test('friction never reverses, acceleration never overshoots', () => {
  assert.deepEqual(applyFriction({ x: 0.1, z: 0 }, 1, true), { x: 0, z: 0 });
  const v = { x: 0, z: 0 };
  for (let i = 0; i < 100; i++) accelerate(v, { x: 1, z: 0 }, 3.6, 13, DT);
  assert.ok(Math.abs(v.x - 3.6) < 1e-9);
});

test('in the air he can lean, not steer, and there is no second jump', () => {
  const { player, down, hits, run } = howard();
  down.add('KeyW');
  run(0.6);
  hits.add('Space');
  run(DT);
  down.clear();
  down.add('KeyS');
  let peak = 0;
  run(0.2, () => (peak = Math.max(peak, player.pos.y)));
  assert.ok(player.vel.z < 0, 'still going the way he jumped');
  hits.add('Space');
  const rising = player.vel.y;
  run(DT);
  assert.ok(player.vel.y < rising, 'no double jump');
  run(1, () => (peak = Math.max(peak, player.pos.y)));
  assert.ok(peak > 0.85 && peak < 1, `jumped ${peak} m`);
  assert.equal(PHYSICS.gravity, 24);
});

test('wall slide: only the part of the push that goes into the wall is lost', () => {
  const v = projectOnWall({ x: 3, z: -4 }, [0, 1]);
  assert.deepEqual(v, { x: 3, z: 0 });
  assert.deepEqual(projectOnWall({ x: 3, z: 4 }, [0, 1]), { x: 3, z: 4 }, 'walking away is free');
  const k = Math.SQRT1_2;
  const d = projectOnWall({ x: 0, z: -2 }, [k, k]);
  assert.ok(Math.abs(d.x * k + d.z * k) < 1e-9, 'nothing left into a slanted wall');
});

test('walking diagonally along a wall keeps its along-the-wall speed', () => {
  for (const [name, solids] of [
    ['one wall', [solid('w', [-40, 0, -2], [40, 3, -1.5])]],
    ['a wall built from pieces', Array.from({ length: 40 }, (_, i) => solid(`w${i}`, [-20 + i, 0, -2], [-19 + i, 3, -1.5]))],
  ]) {
    const { player, down, run } = howard({ solids, at: { x: -10, y: 0, z: 0 }, yaw: -Math.PI / 4 });
    down.add('KeyW');
    run(1.2);
    const from = player.pos.x;
    let slowest = Infinity;
    run(2, () => (slowest = Math.min(slowest, player.vel.x)));
    const along = 3.6 * Math.SQRT1_2;
    assert.ok(player.pos.x - from > along * 2 * 0.95, `${name}: ${player.pos.x - from} m`);
    assert.ok(slowest > along * 0.9, `${name}: caught at ${slowest} m/s`);
    assert.ok(player.pos.z > -1.16, `${name}: went into it`);
  }
});

test('step-up: 0.35 m is a stair, more is a wall', () => {
  assert.equal(canStepUp(0, 0.35), true);
  assert.equal(canStepUp(0, 0.36), false);
  assert.equal(canStepUp(1, 0.9), false, 'down is not up');
  const stairs = Array.from({ length: 5 }, (_, i) => solid(`s${i}`, [-2, 0, -20], [2, 0.3 * (i + 1), -2 - i * 0.4]));
  const up = howard({ solids: stairs });
  up.down.add('KeyW');
  let grounded = true;
  up.run(2, () => (grounded &&= up.player.grounded));
  assert.ok(Math.abs(up.player.pos.y - 1.5) < 1e-6, `at ${up.player.pos.y}`);
  assert.ok(grounded, 'without leaving the ground');
  assert.ok(up.player.speed > 3.4, 'or slowing down');

  const crate = howard({ solids: [solid('c', [-2, 0, -20], [2, 0.5, -2])] });
  crate.down.add('KeyW');
  crate.run(2);
  assert.equal(crate.player.pos.y, 0);
});

test('coyote time: a jump just past the ledge counts, a late one does not', () => {
  const ledge = [solid('ledge', [-3, 0, -2], [3, 2, 4])];
  const jumpAfter = (delay) => {
    const { player, down, hits, run } = howard({ solids: ledge, at: { x: 0, y: 2, z: 0 } });
    down.add('KeyW');
    for (let i = 0; i < 200 && player.grounded; i++) run(DT);
    run(delay);
    hits.add('Space');
    run(DT);
    return player.vel.y;
  };
  assert.ok(jumpAfter(0.05) > 5);
  assert.ok(jumpAfter(0.2) < 0);
});

test('the camera dips on a hard landing and settles', () => {
  const dip = new LandingDip();
  dip.hit(1);
  assert.equal(dip.update(DT), 0, 'a curb is nothing');
  dip.hit(8);
  let low = 0;
  for (let t = 0; t < 0.8; t += DT) low = Math.min(low, dip.update(DT));
  assert.ok(low < -0.02 && low > -0.15, `dipped ${low} m`);
  assert.ok(Math.abs(dip.offset) < 0.002);
});

// ----------------------------------------------------------------- pipes ----

const PIPE = { id: 'p', path: [[0, 0, 0], [0, 4, 0]], n: [0, 1], top: { x: 0, y: 4, z: -0.6 } };

test('a pipe is a small state machine: climb, slip, climb, top', () => {
  assert.equal(pipeLength(PIPE), 4);
  assert.deepEqual(pipePoint(PIPE, 2), [0, 2, 0]);
  assert.equal(pipeEnd(PIPE, { x: 0, y: 0, z: 0.8 }), 'bottom');
  assert.equal(pipeEnd(PIPE, { x: 0, y: 0, z: -0.8 }), null, 'not through the wall');
  assert.equal(pipeEnd(PIPE, { x: 0, y: 4, z: -0.6 }), 'top');

  const c = new PipeClimb(PIPE);
  const events = [];
  const run = (seconds, holding) => {
    for (let t = 0; t < seconds; t += DT) events.push(...c.update(DT, holding));
  };
  run(1, true);
  assert.equal(c.state, 'climb');
  const high = c.s;
  assert.ok(high > 1 && high < 2.5);
  run(0.2, false);
  assert.equal(c.state, 'slide');
  assert.ok(c.s < high, 'letting go slides him down');
  run(4, true);
  assert.equal(c.state, 'top');
  assert.equal(c.progress, 1);
  assert.equal(events.filter((e) => e === 'slip').length, 1);
  assert.equal(events.filter((e) => e === 'top').length, 1);
  assert.ok(events.filter((e) => e === 'grip').length >= 5, 'hand over hand');
  assert.deepEqual(c.update(DT, true), [], 'and it is over');
});

test('letting go all the way down lands on the ground, no faster than a slide', () => {
  const c = new PipeClimb(PIPE);
  while (c.s < 3) c.update(DT, true);
  let last = c.s;
  let end = [];
  while (!c.done) {
    end = c.update(DT, false);
    assert.ok((last - c.s) / DT <= CLIMB.slide + 1e-6);
    last = c.s;
  }
  assert.equal(c.state, 'ground');
  assert.ok(end.includes('ground'));
});

test('from the top, the same press takes him down and not straight back up', () => {
  const c = new PipeClimb(PIPE, 'top');
  for (let t = 0; t < 0.5; t += DT) c.update(DT, true);
  assert.equal(c.state, 'slide');
  c.update(DT, false);
  c.update(DT, true);
  assert.equal(c.state, 'climb', 'a second press grips');
});

test('every pipe in the game climbs with real keys, up to its ledge and back down', () => {
  for (const level of LEVELS) {
    for (const pipe of level.pipes) {
      const b = new Bot(level.id, { carried: { gloves: true } });
      const [x, y, z] = pipe.path[0];
      b.game.player.place({ x: x + pipe.n[0] * 0.8, y, z: z + pipe.n[1] * 0.8, yaw: 0 });
      b.look(x, y + 1.5, z);
      b.wait(0.2);
      assert.equal(b.game.player.pipeInReach?.end, 'bottom', pipe.id);
      b.input.hits.add('KeyE');
      b.input.down.add('KeyE');
      b.until(`${pipe.id} to run out`, () => b.game.player.mode === 'walk' && b.pos.y > pipe.top.y - 0.3, 14);
      b.wait(0.4); // still holding E: he must not go straight back over
      assert.equal(b.game.player.mode, 'walk', pipe.id);
      assert.ok(Math.abs(b.pos.y - pipe.top.y) < 0.12, `${pipe.id}: stands at ${b.pos.y}, ledge is ${pipe.top.y}`);
      assert.equal(b.level.world.blocked(b.pos.x, b.pos.y + 0.02, b.pos.z, 0.35, 1.75), null, `${pipe.id}: room to stand`);
      b.input.down.clear();
      b.wait(0.2);
      b.input.down.add('KeyE');
      b.until(`${pipe.id} from the top`, () => b.game.player.mode === 'pipe', 2);
      b.input.down.clear();
      b.until(`${pipe.id} to the ground`, () => b.game.player.mode === 'walk', 8);
      assert.ok(Math.abs(b.pos.y - y) < 0.2, `${pipe.id}: landed at ${b.pos.y}`);
    }
  }
});

test('without gloves the pipe says so, and holding E does nothing', () => {
  const b = new Bot('street');
  const pipe = b.level.def.pipes[0];
  const [x, y, z] = pipe.path[0];
  b.game.player.place({ x: x + pipe.n[0] * 0.8, y, z: z + pipe.n[1] * 0.8, yaw: 0 });
  b.look(x, y + 1.5, z);
  let shown = null;
  const real = b.game.hud.pipe.bind(b.game.hud);
  b.game.hud.pipe = (state) => {
    shown = state;
    real(state);
  };
  b.input.hits.add('KeyE');
  b.input.down.add('KeyE');
  b.wait(1.5);
  assert.equal(b.game.player.mode, 'walk');
  assert.equal(shown.text, 'Rusted Standpipe \u2014 Too Slick Without Grip Gloves');
  assert.ok(b.log.some((l) => /Rust and ice/.test(l)));
  b.game.settings.set('debugGloves', true);
  b.input.down.clear();
  b.wait(0.1);
  assert.equal(shown.text, 'Hold [E] Climb Pipe');
  b.input.down.add('KeyE');
  b.until('the debug gloves to grip', () => b.game.player.mode === 'pipe', 2);
});
