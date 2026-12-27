// Map, collision, puzzle, hearing and sight.
import test from 'node:test';
import assert from 'node:assert/strict';
import { CASSETTES, COLLIDERS, GROUND, HATCH, LOOKOUT, PROPS, SNOW, SURFACES, BUILDINGS } from '../data/map.js';
import { CollisionWorld, rayBox } from '../src/engine/collision.js';
import { pickTarget } from '../src/engine/interaction.js';
import { audibility, footstepRadius, hear, NOISE } from '../src/world/noise.js';
import { findPath, playerVisibility, sightRate } from '../src/world/perception.js';
import { CellarPuzzle, THAW_SECONDS } from '../src/world/puzzle.js';
import { LookoutBrain } from '../src/world/lookout.js';

const makeWorld = () => new CollisionWorld(COLLIDERS, GROUND, SNOW);

test('colliders are valid and uniquely named', () => {
  assert.equal(new Set(COLLIDERS.map((c) => c.id)).size, COLLIDERS.length);
  for (const c of COLLIDERS) {
    for (let a = 0; a < 3; a++) assert.ok(c.max[a] > c.min[a], `${c.id} is inside out`);
    assert.ok(SURFACES.includes(c.surface), `${c.id}: ${c.surface}`);
  }
  for (const g of GROUND) assert.ok(SURFACES.includes(g.surface), g.id);
  for (const id of ['bulkhead', 'cage_gate', 'dumpster', 'landing']) assert.ok(COLLIDERS.some((c) => c.id === id), id);
});

test('the ground reports the right surface underfoot', () => {
  const w = makeWorld();
  const at = (x, z, y = 0) => w.support(x, z, y)?.surface;
  assert.equal(at(0, 0), 'asphalt');
  assert.equal(at(23, 14), 'dirt');
  assert.equal(at(-23.5, -7.2), 'fresh_snow');
  assert.equal(at(-5, 6), 'concrete');
  assert.equal(at(-4.3, -16, 4), 'metal');
  for (const s of SNOW) assert.equal(at(...s.center), 'fresh_snow', s.id);
});

test('the street is sealed: nobody walks off the map', () => {
  const w = makeWorld();
  for (let i = 0; i < 64; i++) {
    const a = (i / 64) * Math.PI * 2;
    for (const [x, z] of [[0, 0], [23, 18], [2, -28], [-9, -23]]) {
      const pos = { x, y: 0, z };
      for (let step = 0; step < 300; step++) {
        w.slide(pos, Math.cos(a) * 0.3, Math.sin(a) * 0.3, 0.35, 1.75);
        const floor = w.support(pos.x, pos.z, pos.y);
        assert.ok(floor, `fell out at ${pos.x.toFixed(1)}, ${pos.z.toFixed(1)}`);
        pos.y = floor.y;
      }
    }
  }
});

test('the bulkhead covers the stairwell until it is opened', () => {
  const w = makeWorld();
  const mid = [(HATCH.x0 + HATCH.x1) / 2, -21.5];
  assert.ok(w.support(...mid, 1).y > 0.5);
  w.setEnabled('bulkhead', false);
  assert.ok(w.support(...mid, 0).y < -1);
});

test('sight is blocked by brick, not by chain-link', () => {
  const w = makeWorld();
  assert.equal(w.lineOfSight([-10, 1.6, 0], [-10, 1.6, -25]), false);
  assert.equal(w.lineOfSight([-3, 1.6, -23], [-7, 1.6, -23]), true);
});

test('ray against box', () => {
  assert.equal(rayBox([0, 0, 0], [1, 0, 0], [2, -1, -1], [3, 1, 1]), 2);
  assert.equal(rayBox([0, 0, 0], [-1, 0, 0], [2, -1, -1], [3, 1, 1]), Infinity);
  assert.equal(rayBox([2.5, 0, 0], [1, 0, 0], [2, -1, -1], [3, 1, 1]), 0);
});

test('props respond only within reach and never through walls', () => {
  const w = makeWorld();
  const item = { id: 'x', min: [-0.2, 1, -2.2], max: [0.2, 1.4, -2] };
  assert.equal(pickTarget([item], [0, 1.2, 0], [0, 0, -1], w), item);
  assert.equal(pickTarget([item], [0, 1.2, 0.5], [0, 0, -1], w), null);
  const behindWall = { id: 'y', min: [-10.2, 1, -8.6], max: [-9.8, 1.4, -8.4] };
  assert.equal(pickTarget([behindWall], [-10, 1.2, -7.2], [0, 0, -1], w), null);
});

// ---------------------------------------------------------------- puzzle ----

test('salt route: quiet and quick', () => {
  const p = new CellarPuzzle();
  assert.equal(p.lead, 'find_hatch');
  assert.deepEqual(p.useHatch(), ['hatch_frozen']);
  assert.equal(p.latch, 'frozen');
  assert.equal(p.lead, 'iced');
  assert.deepEqual(p.takeSalt(), ['salt_pickup']);
  assert.deepEqual(p.takeSalt(), []);
  assert.deepEqual(p.useHatch(), ['hatch_salted']);
  assert.equal(p.latch, 'thawing');
  assert.equal(p.hasSalt, false);
  assert.deepEqual(p.update(THAW_SECONDS.salt * 0.9), []);
  assert.deepEqual(p.update(THAW_SECONDS.salt * 0.2), ['hatch_free']);
  assert.equal(p.lead, 'cellar');
  assert.deepEqual(p.useHatch(), ['hatch_open']);
  assert.deepEqual(p.useHatch(), []);
});

test('breaker route: slower, and salt can still speed it up', () => {
  const p = new CellarPuzzle();
  assert.deepEqual(p.throwBreaker(), ['breaker_on']);
  assert.deepEqual(p.throwBreaker(), ['breaker_done']);
  assert.deepEqual(p.update(THAW_SECONDS.breaker / 2), []);
  assert.deepEqual(p.useHatch(), ['hatch_thawing']);
  p.takeSalt();
  assert.deepEqual(p.useHatch(), ['hatch_salted']);
  assert.deepEqual(p.update(THAW_SECONDS.salt / 2 + 0.01), ['hatch_free']);
});

test('only the .357 breaks the padlock', () => {
  const p = new CellarPuzzle();
  assert.deepEqual(p.shootPadlock(), ['padlock_ping_v1']);
  assert.deepEqual(p.takeFile(), []);
  assert.deepEqual(p.evolve(), ['evolve']);
  assert.deepEqual(p.evolve(), []);
  assert.deepEqual(p.shootPadlock(), ['padlock_broken']);
  assert.deepEqual(p.takeFile(), ['evidence']);
  assert.equal(p.lead, 'done');
});

// ------------------------------------------------------- noise and sight ----

test('noise fades with distance and through walls', () => {
  assert.equal(audibility(10, 10), 0);
  assert.ok(audibility(10, 2) > audibility(10, 6));
  assert.ok(audibility(10, 2, 1) < audibility(10, 2, 0));
  assert.ok(footstepRadius('metal', 'walk') > footstepRadius('dirt', 'walk'));
  assert.ok(footstepRadius('fresh_snow', 'crouch') < footstepRadius('fresh_snow', 'walk'));
});

test('the breaker carries to the barrel; a quiet crouch does not', () => {
  const w = makeWorld();
  const post = LOOKOUT.nodes.barrel;
  const ear = [post.x, 1.6, post.z];
  const breaker = [PROPS.breaker.x, PROPS.breaker.y, PROPS.breaker.z - 0.3];
  assert.ok(hear(w, { radius: NOISE.breaker_clunk, pos: breaker }, ear) >= 0.06);
  assert.equal(hear(w, { radius: footstepRadius('asphalt', 'crouch'), pos: [-0.6, 0.3, -11.4] }, ear), 0);
});

test('a loud latch draws the lookout to the hatch', () => {
  const w = makeWorld();
  const barks = [];
  const l = new LookoutBrain(w, { bark: (k) => barks.push(k) });
  Object.assign(l.pos, { x: LOOKOUT.nodes.lot.x, z: LOOKOUT.nodes.lot.z });
  const hidden = { pos: { x: 0, y: 0, z: 2 }, head: [0, 1.6, 2], visibility: 0, inDumpster: false };
  l.hearNoise({ radius: NOISE.latch_rattle, pos: [4.1, 1, -23.4] });
  assert.equal(l.state, 'investigate');
  assert.deepEqual(barks, ['suspicious']);
  let nearest = Infinity;
  for (let t = 0; t < 8; t += 1 / 30) {
    l.update(1 / 30, hidden);
    nearest = Math.min(nearest, Math.hypot(l.pos.x - 4.1, l.pos.z + 23.4));
  }
  assert.ok(nearest < 1.2, `got within ${nearest.toFixed(2)} m`);
});

test('the lookout walks the whole beat without getting stuck', () => {
  const w = makeWorld();
  const l = new LookoutBrain(w);
  const away = { pos: { x: -30, y: 0, z: 0 }, head: [-30, 1.6, 0], visibility: 0, inDumpster: false };
  const visited = new Set();
  for (let t = 0; t < 120; t += 1 / 30) {
    l.update(1 / 30, away);
    for (const [id, n] of Object.entries(LOOKOUT.nodes)) if (Math.hypot(n.x - l.pos.x, n.z - l.pos.z) < 0.3) visited.add(id);
  }
  for (const id of LOOKOUT.patrol) assert.ok(visited.has(id), `never reached ${id}`);
  assert.equal(l.state, 'patrol');
});

test('sight depends on facing, stance and cover', () => {
  const base = { from: [0, 1.6, 0], facing: 0, to: [0, 1.6, 5], clear: true };
  assert.ok(sightRate({ ...base, visibility: 1 }) > 0);
  assert.equal(sightRate({ ...base, visibility: 1, facing: Math.PI }), 0);
  assert.equal(sightRate({ ...base, visibility: 1, clear: false }), 0);
  assert.equal(playerVisibility({ crouched: true, light: 1, inDumpster: true }), 0);
  assert.ok(playerVisibility({ crouched: false, light: 1, inDumpster: true }) > 0);
  assert.ok(playerVisibility({ crouched: true, light: 0.2 }) < playerVisibility({ crouched: false, light: 0.2 }));
});

test('getting spotted in the alley ends in being caught; the street is safe', () => {
  const run = (pos) => {
    let caught = false;
    const l = new LookoutBrain(makeWorld(), { caught: () => (caught = true) });
    const player = { pos, head: [pos.x, 1.6, pos.z], visibility: 1, inDumpster: false };
    l.yaw = Math.atan2(pos.x - l.pos.x, pos.z - l.pos.z);
    l.pause = 0;
    for (let t = 0; t < 10 && !caught; t += 1 / 30) l.update(1 / 30, player);
    return caught;
  };
  assert.equal(run({ x: -2.5, y: 0, z: -17 }), true);
  assert.equal(run({ x: -2.5, y: 0, z: -3 }), false);
});

test('the lookout graph is connected and clear of walls', () => {
  const w = makeWorld();
  for (const [id, n] of Object.entries(LOOKOUT.nodes)) {
    assert.ok(findPath(LOOKOUT, 'barrel', id).length, id);
    assert.equal(w.blocked(n.x, 0, n.z, 0.3, 1.75), null, id);
  }
});

test('three cassettes, spread out, none marked on the map', () => {
  assert.equal(CASSETTES.length, 3);
  for (const a of CASSETTES) for (const b of CASSETTES) if (a !== b) assert.ok(Math.hypot(a.x - b.x, a.z - b.z) > 8);
  assert.ok(BUILDINGS.some((b) => b.front === 'liquor'));
});
