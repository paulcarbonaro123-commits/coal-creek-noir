// One map: sound geometry, sealed edges, walkable patrols, reachable collectibles.
// Each level has its own test file, so node checks the three side by side.
import test from 'node:test';
import assert from 'node:assert/strict';
import { SURFACES } from '../data/build.js';
import { levelById } from '../data/levels.js';
import { DUMPSTER_SPOT } from '../data/map.js';
import { CollisionWorld } from '../src/engine/collision.js';
import { pickTarget } from '../src/engine/interaction.js';
import { rng } from '../src/engine/random.js';
import { GuardBrain } from '../src/world/guard.js';
import { findPath } from '../src/world/perception.js';

const makeWorld = (id) => {
  const l = levelById(id);
  return new CollisionWorld(l.colliders, l.ground, l.snow);
};
/** Everything that a key, a puzzle or a boot can open. */
const DOORS = ['bulkhead', 'cage_gate', 'evidence_gate', 'office_door', 'lift_low', 'rex_door', 'stockroom_door', 'riser_panel', 'darkroom_door', 'boiler_crates', 'yard_shed'];
const DT = 1 / 30;
const nobody = { pos: { x: -90, y: 0, z: 0 }, head: [-90, 1.6, 0], visibility: 0, hiding: false, speed: 0, crouched: false, light: 0 };

export function checkMap(id) {
  const level = levelById(id);
  test(`${level.name}: geometry is valid and uniquely named`, () => {
    assert.equal(new Set(level.colliders.map((c) => c.id)).size, level.colliders.length);
    for (const c of level.colliders) {
      for (let a = 0; a < 3; a++) assert.ok(c.max[a] > c.min[a], `${c.id} is inside out`);
      assert.ok(SURFACES.includes(c.surface), `${c.id}: ${c.surface}`);
    }
    for (const g of level.ground) assert.ok(SURFACES.includes(g.surface), g.id);
  });

  test(`${level.name}: nobody walks off the map`, () => {
    const w = makeWorld(level.id);
    const from = [level.start, level.respawn, ...Object.values(level.nav.nodes)].map((n) => [n.x, n.z]);
    for (const [x, z] of from) {
      for (let i = 0; i < 24; i++) {
        const a = (i / 24) * Math.PI * 2;
        const pos = { x, y: w.support(x, z, 0.5)?.y ?? 0, z };
        for (let step = 0; step < 300; step++) {
          const { x: px, y: py, z: pz } = pos;
          w.slide(pos, Math.cos(a) * 0.3, Math.sin(a) * 0.3, 0.35, 1.75);
          const floor = w.support(pos.x, pos.z, pos.y);
          assert.ok(floor, `fell out at ${pos.x.toFixed(1)}, ${pos.z.toFixed(1)}`);
          pos.y = floor.y;
          if (pos.x === px && pos.y === py && pos.z === pz) break; // pinned: nothing more can happen
        }
      }
    }
  });

  test(`${level.name}: starts, pickups and patrol posts are in the open`, () => {
    const w = makeWorld(level.id);
    for (const s of [level.start, level.respawn]) assert.equal(w.blocked(s.x, s.y + 0.02, s.z, 0.35, 1.75), null, JSON.stringify(s));
    const { nodes } = level.nav;
    for (const [id, n] of Object.entries(nodes)) {
      const y = w.support(n.x, n.z, 0.45)?.y ?? 0;
      assert.equal(w.blocked(n.x, y + 0.02, n.z, 0.3, 1.75), null, id);
    }
    for (const g of level.guards) for (const id of g.patrol) assert.ok(findPath(level.nav, g.start, id).length, `${g.id} to ${id}`);
  });

  test(`${level.name}: every patrol walks its whole beat`, () => {
    const w = makeWorld(level.id);
    for (const config of level.guards) {
      const g = new GuardBrain(w, level.nav, config, {}, rng(1));
      const visited = new Set();
      for (let t = 0; t < 240; t += DT) {
        g.update(DT, nobody);
        for (const id of config.patrol) if (Math.hypot(level.nav.nodes[id].x - g.pos.x, level.nav.nodes[id].z - g.pos.z) < 0.3) visited.add(id);
      }
      for (const id of config.patrol) assert.ok(visited.has(id), `${config.id} never reached ${id}`);
      assert.equal(g.state, 'patrol');
    }
  });

  test(`${level.name}: six cassettes, spread out`, () => {
    assert.equal(level.cassettes.length, 6);
    for (const a of level.cassettes) for (const b of level.cassettes) if (a !== b) assert.ok(Math.hypot(a.x - b.x, a.z - b.z) > 6, `${a.id} ${b.id}`);
  });

  checkReach(level);
}

/** Everywhere Howard can stand once the level's doors are open: walk, jump 1.2 m up, drop any height. */
function standing(level) {
  const w = makeWorld(level.id);
  for (const id of DOORS) if (w.get(id)) w.setEnabled(id, false);
  const S = 0.3;
  const seen = new Map();
  const queue = [];
  const visit = (px, pz, y) => {
    // Snap to one grid, so routes from different seeds line up.
    const [i, j] = [Math.round(px / S), Math.round(pz / S)];
    const key = `${i},${j},${Math.round(y * 2)}`;
    if (seen.has(key)) return;
    const at = [i * S, y, j * S];
    seen.set(key, at);
    queue.push(at);
  };
  visit(level.start.x, level.start.z, w.support(level.start.x, level.start.z, 0.4).y);
  for (const l of level.ladders) visit(l.top.x, l.top.z, l.top.y);
  for (const { top } of level.pipes) visit(top.x, top.z, top.y);
  if (level.id === 'street') visit(DUMPSTER_SPOT.in.x, DUMPSTER_SPOT.in.z, DUMPSTER_SPOT.in.y);
  while (queue.length) {
    const [x, y, z] = queue.pop();
    for (const [dx, dz] of [[S, 0], [-S, 0], [0, S], [0, -S]]) {
      for (const hop of [0, 1.2]) {
        if (hop && w.blocked(x, y + hop, z, 0.35, 1.05, 0)) continue;
        if (w.blocked(x + dx, y + hop, z + dz, 0.35, 1.05)) continue;
        const floor = w.support(x + dx, z + dz, y + hop);
        if (floor) visit(x + dx, z + dz, floor.y);
        break; // walked straight through: no need to jump
      }
    }
  }
  return { w, places: [...seen.values()] };
}

function checkReach(level) {
  test(`${level.name}: every cassette and pickup can be reached`, () => {
    const { w, places } = standing(level);
    assert.ok(places.length > 2000, `only ${places.length} places to stand`);
    for (const c of [...level.cassettes, ...level.pickups]) {
      const at = [c.x, c.y + 0.08, c.z];
      const item = { id: c.id, min: at.map((v) => v - 0.13), max: at.map((v) => v + 0.13), through: c.through };
      const ok = places.some(([x, y, z]) => Math.hypot(x - c.x, z - c.z) < 1.9 && [1.6, 0.95].some((h) => {
        const eye = [x, y + h, z];
        const d = at.map((v, i) => v - eye[i]);
        const len = Math.hypot(...d);
        return pickTarget([item], eye, d.map((v) => v / len), w) === item;
      }));
      assert.ok(ok, `${c.id} is out of reach`);
    }
  });
}
