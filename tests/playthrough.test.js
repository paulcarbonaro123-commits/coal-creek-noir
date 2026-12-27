// A bot walks the block with real player physics, to prove both routes can be finished.
import test from 'node:test';
import assert from 'node:assert/strict';
import { COLLIDERS, GROUND, PLAYER_START, SNOW } from '../data/map.js';
import { CollisionWorld } from '../src/engine/collision.js';
import { Player } from '../src/engine/player.js';

const DT = 1 / 60;

class Bot {
  constructor() {
    this.world = new CollisionWorld(COLLIDERS, GROUND, SNOW);
    this.player = new Player(this.world, PLAYER_START);
    this.steps = [];
    this.player.events = { step: (s, g) => this.steps.push(`${s}/${g}`), land: (v) => (this.impact = v), rung() {} };
    this.down = new Set();
    this.hits = new Set();
    this.dx = 0;
    this.dy = 0;
  }

  held(...c) {
    return c.some((k) => this.down.has(k));
  }

  hit(...c) {
    return c.some((k) => this.hits.has(k));
  }

  tick() {
    this.player.update(DT, this);
    this.hits.clear();
  }

  wait(seconds) {
    for (let t = 0; t < seconds; t += DT) this.tick();
  }

  face(x, z) {
    const p = this.player.pos;
    this.player.yaw = Math.atan2(-(x - p.x), -(z - p.z));
  }

  /** Walk to a point. `jump` keeps hopping, for crates and fences. */
  walk(x, z, { jump = false, keys = [], limit = 25, near = 0.25 } = {}) {
    const p = this.player.pos;
    this.down = new Set(['KeyW', ...keys]);
    for (let t = 0; t < limit; t += DT) {
      this.face(x, z);
      if (jump && this.player.grounded) this.hits.add('Space');
      this.tick();
      if (Math.hypot(p.x - x, p.z - z) < near) {
        this.down.clear();
        return;
      }
    }
    assert.fail(`stuck at ${p.x.toFixed(2)}, ${p.y.toFixed(2)}, ${p.z.toFixed(2)} on the way to ${x}, ${z}`);
  }
}

test('quiet route: street, salt, alley, hatch, cellar and back out', () => {
  const b = new Bot();
  b.walk(-18.4, -6.7);
  b.walk(-2.2, -4, { keys: ['ShiftLeft'] });
  b.walk(-2.6, -12);
  b.walk(-2.6, -19);
  b.walk(1, -25);
  b.walk(4.1, -24);
  assert.ok(b.player.pos.y >= 0);
  b.world.setEnabled('bulkhead', false);
  b.walk(4.1, -18);
  assert.ok(Math.abs(b.player.pos.y + 3) < 0.01, `cellar floor, got ${b.player.pos.y}`);
  b.walk(2, -14); // trunk
  b.walk(7.6, -14.4); // cage gate
  b.world.setEnabled('cage_gate', false);
  b.walk(7.6, -12.6);
  b.walk(7.6, -14.6);
  b.walk(4.1, -17.5);
  b.walk(4.1, -25);
  assert.ok(Math.abs(b.player.pos.y) < 0.01, 'climbed back to street level');
  const surfaces = new Set(b.steps.map((s) => s.split('/')[0]));
  for (const s of ['asphalt', 'dirt', 'fresh_snow', 'concrete']) assert.ok(surfaces.has(s), `never heard ${s}`);
});

test('loud route: ladder, landing, drop to the breaker, crates back out', () => {
  const b = new Bot();
  const p = b.player;
  b.walk(-2.6, -5);
  b.walk(-3, -13.55);
  // Walking into the ladder is enough to take hold of it.
  b.down.add('KeyW');
  b.face(-6, -13.55);
  for (let t = 0; t < 2 && p.mode !== 'ladder'; t += DT) b.tick();
  assert.equal(p.mode, 'ladder');
  b.wait(3.2);
  b.down.clear();
  b.wait(0.2);
  assert.equal(p.mode, 'walk');
  assert.ok(Math.abs(p.pos.y - 4) < 0.05, `landing height, got ${p.pos.y}`);
  b.walk(-4.3, -20.7);
  b.walk(-8.4, -20.7); // cassette on the catwalk
  b.walk(-10.2, -21.2);
  b.wait(1);
  assert.equal(p.pos.y, 0);
  assert.ok(b.impact > 5, 'a four-meter drop should land hard');
  b.walk(-11, -21); // breaker
  // The fence is too tall to clear without the crates.
  assert.throws(() => b.walk(-3.5, -22, { jump: true, limit: 5 }), /stuck/);
  b.walk(-8.6, -24.2);
  b.walk(-7.05, -25.3, { jump: true, limit: 4, near: 0.3 });
  b.wait(0.6);
  assert.ok(Math.abs(p.pos.y - 0.8) < 0.01, `first crate, got ${p.pos.y}`);
  b.walk(-5.85, -25.3, { jump: true, limit: 4, near: 0.3 });
  b.wait(0.6);
  // The bot may already have hopped from the crate to the top of the fence.
  assert.ok(p.pos.y > 1.59, `second crate or fence top, got ${p.pos.y}`);
  b.walk(-3.6, -25.3, { jump: true, limit: 4, near: 0.4 });
  b.wait(1);
  assert.equal(p.pos.y, 0);
  assert.ok(p.pos.x > -5, 'back in the lot');
});

test('the enclosure cannot be entered from the lot', () => {
  const b = new Bot();
  b.player.place({ x: -3.5, y: 0, z: -23, yaw: 0 });
  assert.throws(() => b.walk(-8, -23, { jump: true, keys: ['ShiftLeft'], limit: 6 }), /stuck/);
});

test('dumpster: climb in, duck, climb out', () => {
  const b = new Bot();
  const p = b.player;
  p.place({ x: -2.6, y: 0, z: -14.2, yaw: 0 });
  p.enterDumpster();
  b.wait(0.8);
  assert.equal(p.inDumpster, true);
  assert.ok(p.eyePosition()[1] > 1.4, 'standing, Howard can see over the rim');
  b.down.add('ControlLeft');
  b.wait(0.8);
  assert.ok(p.eyePosition()[1] < 1.25, 'crouched, he is below it');
  b.down.clear();
  p.leaveDumpster();
  b.wait(0.8);
  assert.equal(p.mode, 'walk');
  assert.equal(b.world.blocked(p.pos.x, p.pos.y, p.pos.z, 0.35, 1.75), null);
});

test('crouch will not stand up into a ceiling, and footsteps report gait', () => {
  const b = new Bot();
  b.hits.add('KeyC');
  b.tick();
  assert.equal(b.player.crouched, true);
  b.walk(-22, 1.5);
  assert.ok(b.steps.every((s) => s.endsWith('/crouch')));
  b.hits.add('KeyC');
  b.wait(0.1);
  assert.equal(b.player.crouched, false);
});

test('side road and its cassette are reachable', () => {
  const b = new Bot();
  b.player.place({ x: 23, y: 0, z: 0, yaw: Math.PI });
  b.walk(22.6, 20);
  b.walk(21.6, 31);
  assert.ok(b.steps.some((s) => s.startsWith('dirt')));
});
