// Collision, hearing, sight, guards and Sal.
import test from 'node:test';
import assert from 'node:assert/strict';
import { LEVELS, levelById, loadout } from '../data/levels.js';
import { HATCH, LOOKOUT, PROPS, STREET_GUARDS } from '../data/map.js';
import { SAL_NAV, YARD } from '../data/towyard.js';
import { CollisionWorld, rayBox } from '../src/engine/collision.js';
import { pickTarget } from '../src/engine/interaction.js';
import { rng } from '../src/engine/random.js';
import { SAL, SalBrain, shotgunDamage } from '../src/world/boss.js';
import { GuardBrain, hitChance } from '../src/world/guard.js';
import { audibility, footstepRadius, hear, NOISE } from '../src/world/noise.js';
import { playerVisibility, sightRate } from '../src/world/perception.js';

const makeWorld = (id = 'street') => {
  const l = levelById(id);
  return new CollisionWorld(l.colliders, l.ground, l.snow);
};
const DT = 1 / 30;
const nobody = { pos: { x: -90, y: 0, z: 0 }, head: [-90, 1.6, 0], visibility: 0, hiding: false, speed: 0, crouched: false, light: 0 };

// ------------------------------------------------------------------ maps ----

test('three levels, in order, each leading to the next', () => {
  assert.deepEqual(LEVELS.map((l) => l.id), ['street', 'depot', 'towyard']);
  assert.deepEqual(LEVELS.map((l) => l.next), ['depot', 'towyard', null]);
  assert.throws(() => levelById('casino'));
});

test('level select grants what the story would have given by then', () => {
  assert.deepEqual(LEVELS.map((l) => loadout(l)).map((k) => [k.revolver, k.lamp]), [[1, 0], [2, 0], [2, 2]]);
  assert.equal(loadout(levelById('street'), { revolver: 2 }).revolver, 2, 'and never takes anything away');
  assert.deepEqual(loadout(levelById('depot'), { tapes: ['tape_landing'] }).tapes, ['tape_landing']);
  assert.deepEqual(LEVELS.map((l) => loadout(l).gloves), [false, true, true], 'the menu hands out the climbing gloves');
  assert.equal(loadout(levelById('depot'), {}, false).gloves, false, 'walking there does not');
  assert.equal(levelById('depot').guards.length, 3);
  assert.ok(levelById('depot').guards.every((g) => g.armed));
});

test('the ground reports the right surface underfoot', () => {
  const at = (id, x, z, y = 0.3) => makeWorld(id).support(x, z, y)?.surface;
  assert.equal(at('street', 0, 0), 'asphalt');
  assert.equal(at('street', 23, 14), 'dirt');
  assert.equal(at('street', -5, 6), 'concrete');
  assert.equal(at('street', -4.3, -16, 4), 'metal');
  assert.equal(at('depot', 0, 1.6), 'tile');
  assert.equal(at('towyard', -15.8, -21.9, YARD.loft), 'metal_grating');
  for (const l of LEVELS) assert.ok(l.snow.length > 0 && l.snow.every((s) => at(l.id, ...s.center) === 'fresh_snow'), l.id);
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

// ------------------------------------------------------- noise and sight ----

test('noise fades with distance and through walls', () => {
  assert.equal(audibility(10, 10), 0);
  assert.ok(audibility(10, 2) > audibility(10, 6));
  assert.ok(audibility(10, 2, 1) < audibility(10, 2, 0));
  assert.ok(footstepRadius('metal_grating', 'walk') > footstepRadius('dirt', 'walk'));
  assert.ok(footstepRadius('gravel', 'crouch') < footstepRadius('gravel', 'walk'));
});

test('the breaker carries to the barrel; a quiet crouch does not', () => {
  const w = makeWorld();
  const post = LOOKOUT.nodes.barrel;
  const ear = [post.x, 1.6, post.z];
  assert.ok(hear(w, { radius: NOISE.breaker_clunk, pos: [PROPS.breaker.x, PROPS.breaker.y, PROPS.breaker.z - 0.3] }, ear) >= 0.06);
  assert.equal(hear(w, { radius: footstepRadius('asphalt', 'crouch'), pos: [-0.6, 0.3, -11.4] }, ear), 0);
});

test('sight depends on facing, stance and cover', () => {
  const base = { from: [0, 1.6, 0], facing: 0, to: [0, 1.6, 5], clear: true };
  assert.ok(sightRate({ ...base, visibility: 1 }) > 0);
  assert.equal(sightRate({ ...base, visibility: 1, facing: Math.PI }), 0);
  assert.equal(sightRate({ ...base, visibility: 1, clear: false }), 0);
  assert.equal(playerVisibility({ crouched: true, light: 1, hiding: true }), 0);
  assert.ok(playerVisibility({ crouched: false, light: 1, hiding: true }) > 0);
  assert.ok(playerVisibility({ crouched: true, light: 0.2 }) < playerVisibility({ crouched: false, light: 0.2 }));
});

// ---------------------------------------------------------------- guards ----

const streetGuard = (callbacks) => new GuardBrain(makeWorld(), LOOKOUT, STREET_GUARDS[0], callbacks, rng(2));

test('a loud latch draws the lookout to the hatch', () => {
  const barks = [];
  const g = streetGuard({ bark: (k) => barks.push(k) });
  Object.assign(g.pos, { x: LOOKOUT.nodes.lot.x, z: LOOKOUT.nodes.lot.z });
  g.hearNoise({ radius: NOISE.latch_rattle, pos: [4.1, 1, -23.4] });
  assert.equal(g.state, 'investigate');
  assert.deepEqual(barks, ['suspicious']);
  let nearest = Infinity;
  for (let t = 0; t < 8; t += DT) {
    g.update(DT, nobody);
    nearest = Math.min(nearest, Math.hypot(g.pos.x - 4.1, g.pos.z + 23.4));
  }
  assert.ok(nearest < 1.2, `got within ${nearest.toFixed(2)} m`);
});

test('spotted in the alley means caught; the street is safe', () => {
  const run = (pos) => {
    let caught = false;
    const g = streetGuard({ caught: () => (caught = true) });
    const player = { ...nobody, pos, head: [pos.x, 1.6, pos.z], visibility: 1, light: 1 };
    g.yaw = Math.atan2(pos.x - g.pos.x, pos.z - g.pos.z);
    g.pause = 0;
    for (let t = 0; t < 10 && !caught; t += DT) g.update(DT, player);
    return caught;
  };
  assert.equal(run({ x: -2.5, y: 0, z: -17 }), true);
  assert.equal(run({ x: -2.5, y: 0, z: -3 }), false);
});

test('armed guards fight, flinch and fall; a flash breaks their aim', () => {
  const level = levelById('depot');
  const config = level.guards.find((g) => g.id === 'yard');
  const g = new GuardBrain(makeWorld('depot'), level.nav, config, {}, rng(4));
  assert.equal(g.takeHit(1, [2, 1.6, -19]), 'hit');
  assert.equal(g.state, 'combat');
  g.dazzle(4);
  assert.equal(g.state, 'search');
  assert.equal(g.takeHit(5), 'down');
  assert.equal(g.takeHit(5), null);
  assert.equal(g.hearNoise({ radius: 60, pos: [g.pos.x, 1, g.pos.z] }), 0);
});

test('cover, distance, movement and darkness all spoil a shot', () => {
  const near = { distance: 6, speed: 0, crouched: false, light: 1 };
  for (const change of [{ distance: 16 }, { speed: 5 }, { crouched: true }, { light: 0 }]) assert.ok(hitChance({ ...near, ...change }) < hitChance(near), JSON.stringify(change));
});

// ------------------------------------------------------------------- Sal ----

const HOWARD = { pos: { x: 0, y: YARD.loft, z: 0 }, head: [0, 0, 0], light: 1 };
function sal(callbacks = {}) {
  const w = makeWorld('towyard');
  return new SalBrain(w, SAL_NAV, YARD.salStart, callbacks, rng(5));
}
const facing = (s, distance = 6) => {
  // Somewhere on the barn floor he can see.
  for (let a = 0; a < 6.3; a += 0.2) {
    const pos = { x: s.pos.x + Math.cos(a) * distance, y: s.pos.y, z: s.pos.z + Math.sin(a) * distance };
    const head = [pos.x, pos.y + 1.6, pos.z];
    if (s.world.lineOfSight(s.eye, head)) return { pos, head, light: 1 };
  }
  return assert.fail('no clear ground');
};

test('Sal waits for his cue, then telegraphs before every blast', () => {
  const log = [];
  const s = sal({ telegraph: () => log.push('telegraph'), blast: () => log.push('blast') });
  s.update(1, HOWARD);
  assert.equal(s.state, 'idle');
  assert.equal(s.takeHit(5), null, 'no free shots before the talking is done');
  s.begin();
  const player = facing(s);
  let raised = 0;
  for (let t = 0; t < 8 && !log.includes('blast'); t += DT) {
    s.update(DT, player);
    if (s.state === 'telegraph') raised += DT;
  }
  assert.deepEqual(log, ['telegraph', 'blast']);
  assert.ok(raised > 0.8, `only ${raised.toFixed(2)}s of warning`);
});

test('distance and a sidestep save Howard from the double barrel', () => {
  assert.ok(shotgunDamage(3) > shotgunDamage(7) && shotgunDamage(7) > shotgunDamage(15));
  assert.equal(shotgunDamage(3, 2), 0);
  assert.ok(shotgunDamage(3) < 100, 'one blast never kills from full health');
});

test('blind, he stops shooting and takes double', () => {
  let blasts = 0;
  const s = sal({ blast: () => (blasts += 1) });
  assert.equal(s.stun(), false, 'not before the fight');
  s.begin();
  const player = facing(s);
  assert.equal(s.stun(), true);
  for (let t = 0; t < SAL.blindFor - 0.2; t += DT) s.update(DT, player);
  assert.equal(blasts, 0);
  assert.equal(s.state, 'blind');
  s.takeHit(1);
  assert.equal(s.health, SAL.health - 2);
  for (let t = 0; t < 0.5; t += DT) s.update(DT, player);
  assert.notEqual(s.state, 'blind');
});

test('Sal changes tactics as he loses blood: catwalk, then rage, then down', () => {
  const barks = [];
  let downs = 0;
  const s = sal({ bark: (k) => barks.push(k), down: () => (downs += 1) });
  s.begin();
  const player = facing(s, 9);
  assert.equal(s.phase, 1);
  s.takeHit(6);
  assert.equal(s.phase, 2);
  let highest = 0;
  for (let t = 0; t < 40; t += DT) {
    s.update(DT, player);
    highest = Math.max(highest, s.pos.y);
  }
  assert.ok(barks.includes('loft'));
  assert.ok(highest > YARD.loft - 0.2, `climbed to ${highest.toFixed(1)}`);
  s.takeHit(4);
  assert.equal(s.phase, 3);
  assert.equal(s.takeHit(9), 'down');
  assert.equal(s.takeHit(9), null);
  assert.equal(downs, 1);
  s.reset();
  assert.deepEqual([s.state, s.health], ['idle', SAL.health]);
});
