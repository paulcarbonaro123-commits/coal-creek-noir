// The alley lookout: paid by the hour, cold, and not deaf.
import * as THREE from 'three';
import { LOOKOUT, PROPS } from '../../data/map.js';
import { LOOKOUT_BARKS } from '../../data/dialogue.js';
import { buildPerson, walkCycle } from './people.js';
import { findPath, nearestNode, sightRate } from './perception.js';
import { hear } from './noise.js';

const SPEED = { patrol: 1.25, investigate: 2, chase: 4.7 };
const CATCH_DISTANCE = 1.15;
const turnToward = (yaw, target, max) => {
  const d = Math.atan2(Math.sin(target - yaw), Math.cos(target - yaw));
  return yaw + Math.max(-max, Math.min(max, d));
};

/** AI only. No Three.js objects, so tests can run it headless. */
export class LookoutBrain {
  constructor(world, callbacks = {}) {
    this.world = world;
    this.on = { bark() {}, caught() {}, alert() {}, step() {}, ...callbacks };
    this.reset();
  }

  reset() {
    const start = LOOKOUT.nodes[LOOKOUT.start];
    this.pos = { x: start.x, y: 0, z: start.z };
    this.yaw = start.face;
    this.state = 'patrol'; // patrol | wary | investigate | search | chase | down
    this.patrolIndex = 0;
    this.pause = start.pause;
    this.path = [];
    this.awareness = 0;
    this.lastSeen = null;
    this.sinceSeen = Infinity;
    this.timer = 0;
    this.stuck = 0;
    this.moved = 0;
    this.stride = 0;
  }

  get eye() {
    return [this.pos.x, this.pos.y + 1.6, this.pos.z];
  }

  get bounds() {
    const { x, y, z } = this.pos;
    return { min: [x - 0.32, y, z - 0.32], max: [x + 0.32, y + 1.8, z + 0.32] };
  }

  #inTerritory(x, z) {
    const t = LOOKOUT.territory;
    return x > t.x0 && x < t.x1 && z > t.z0 && z < t.z1;
  }

  #goTo(x, z) {
    const from = nearestNode(LOOKOUT.nodes, this.pos.x, this.pos.z);
    const to = nearestNode(LOOKOUT.nodes, x, z);
    const nodes = findPath(LOOKOUT, from, to).map((id) => LOOKOUT.nodes[id]);
    // Skip the first node when it would mean doubling back.
    if (nodes.length > 1) {
      const [a, b] = nodes;
      if (Math.hypot(b.x - this.pos.x, b.z - this.pos.z) < Math.hypot(b.x - a.x, b.z - a.z)) nodes.shift();
    } else nodes.length = 0;
    this.path = nodes.map((n) => ({ x: n.x, z: n.z }));
    if (this.#inTerritory(x, z)) this.path.push({ x, z });
    else if (this.path.length === 0) this.path.push({ x: LOOKOUT.nodes[to].x, z: LOOKOUT.nodes[to].z });
  }

  /** Returns how loudly the noise arrived, 0..1. */
  hearNoise(noise) {
    if (this.state === 'down') return 0;
    const level = hear(this.world, noise, this.eye);
    if (level < 0.06 || this.state === 'chase') return level;
    if (this.state === 'patrol') this.on.bark('suspicious');
    this.awareness = Math.min(0.9, this.awareness + level * 0.35);
    this.state = 'investigate';
    this.#goTo(noise.pos[0], noise.pos[2]);
    return level;
  }

  takeHit() {
    if (this.state === 'down') return;
    this.state = 'down';
    this.on.bark('down');
  }

  #canReach(target) {
    const from = [this.pos.x, this.pos.y + 1, this.pos.z];
    const d = [target.x - from[0], 0, target.z - from[2]];
    const len = Math.hypot(...d);
    return len < 0.01 || !this.world.raycast(from, d.map((v) => v / len), len, (c) => c.kind !== 'npc');
  }

  #walk(dt, speed) {
    const target = this.path[0];
    if (!target) return true;
    const dx = target.x - this.pos.x;
    const dz = target.z - this.pos.z;
    const d = Math.hypot(dx, dz);
    if (d < 0.2) {
      this.path.shift();
      this.stuck = 0;
      return this.path.length === 0;
    }
    this.yaw = turnToward(this.yaw, Math.atan2(dx, dz), dt * 6);
    const step = Math.min(d, speed * dt);
    const x = this.pos.x;
    const z = this.pos.z;
    this.world.slide(this.pos, (dx / d) * step, (dz / d) * step, 0.3, 1.75);
    const floor = this.world.support(this.pos.x, this.pos.z, this.pos.y);
    if (floor) this.pos.y = floor.y;
    this.moved = Math.hypot(this.pos.x - x, this.pos.z - z);
    this.stride += this.moved;
    if (this.stride > 1.4) {
      this.stride = 0;
      this.on.step(floor?.surface ?? 'asphalt', this.pos);
    }
    this.stuck = this.moved < step * 0.3 ? this.stuck + dt : 0;
    if (this.stuck > 0.8) {
      this.path.shift();
      this.stuck = 0;
      return this.path.length === 0;
    }
    return false;
  }

  #resumePatrol() {
    this.state = 'patrol';
    this.awareness = 0;
    const near = nearestNode(LOOKOUT.nodes, this.pos.x, this.pos.z);
    this.patrolIndex = Math.max(0, LOOKOUT.patrol.indexOf(near));
    const n = LOOKOUT.nodes[LOOKOUT.patrol[this.patrolIndex]];
    this.path = [{ x: n.x, z: n.z }];
    this.pause = 0;
  }

  /** player: { pos, head: [x,y,z], visibility 0..1, inDumpster } */
  update(dt, player) {
    this.moved = 0;
    if (this.state === 'down') return;

    const rate = sightRate({
      from: this.eye, facing: this.yaw, to: player.head, visibility: player.visibility,
      clear: player.visibility > 0 && this.world.lineOfSight(this.eye, player.head),
    });
    const theirTurf = this.#inTerritory(player.pos.x, player.pos.z);
    // Someone on the public street is nobody's business.
    const seen = rate > 0 && theirTurf;
    if (seen) {
      this.awareness = Math.min(1, this.awareness + rate * dt);
      this.lastSeen = { x: player.pos.x, z: player.pos.z };
      this.sinceSeen = 0;
    } else {
      this.sinceSeen += dt;
      this.awareness = Math.max(0, this.awareness - dt * 0.18);
    }

    if (this.state !== 'chase' && this.awareness >= 1) {
      this.state = 'chase';
      this.timer = 0;
      this.on.bark('sight');
      this.on.alert();
    } else if ((this.state === 'patrol' || this.state === 'search') && seen && this.awareness > 0.35) {
      if (this.state === 'patrol') this.on.bark('suspicious');
      this.state = 'wary';
      this.timer = 0.9;
    }

    switch (this.state) {
      case 'patrol': {
        if (this.pause > 0) {
          this.pause -= dt;
          const face = LOOKOUT.nodes[LOOKOUT.patrol[this.patrolIndex]].face;
          if (face !== undefined) this.yaw = turnToward(this.yaw, face, dt * 3);
          break;
        }
        if (this.path.length === 0) {
          this.patrolIndex = (this.patrolIndex + 1) % LOOKOUT.patrol.length;
          const n = LOOKOUT.nodes[LOOKOUT.patrol[this.patrolIndex]];
          this.path = [{ x: n.x, z: n.z }];
        }
        if (this.#walk(dt, SPEED.patrol)) {
          const id = LOOKOUT.patrol[this.patrolIndex];
          this.pause = LOOKOUT.nodes[id].pause ?? 0;
          if (id === 'barrel') this.on.bark('barrel');
        }
        break;
      }
      case 'wary':
        this.yaw = turnToward(this.yaw, Math.atan2(this.lastSeen.x - this.pos.x, this.lastSeen.z - this.pos.z), dt * 5);
        this.timer -= dt;
        if (this.timer <= 0) {
          this.state = 'investigate';
          this.#goTo(this.lastSeen.x, this.lastSeen.z);
        }
        break;
      case 'investigate':
        if (this.#walk(dt, SPEED.investigate)) {
          this.state = 'search';
          this.timer = 4;
          this.searchYaw = this.yaw;
        }
        break;
      case 'search':
        this.timer -= dt;
        this.yaw = turnToward(this.yaw, this.searchYaw + Math.sin(this.timer * 1.7) * 1.5, dt * 3);
        if (this.timer <= 0) {
          this.on.bark('lost');
          this.#resumePatrol();
        }
        break;
      case 'chase': {
        const d = Math.hypot(player.pos.x - this.pos.x, player.pos.z - this.pos.z);
        const level = Math.abs(player.pos.y - this.pos.y) < 1.3;
        // Climbing into the dumpster in front of him fools nobody.
        const cornered = player.inDumpster && this.sinceSeen < 2.5 && d < 2.3;
        if (cornered || (d < CATCH_DISTANCE && level && !player.inDumpster && this.#canReach(player.pos))) {
          this.on.caught();
          break;
        }
        const goal = this.lastSeen;
        const direct = seen && this.#canReach(player.pos);
        if (direct) this.path = [{ x: goal.x, z: goal.z }];
        else if (this.path.length === 0) this.#goTo(goal.x, goal.z);
        const arrived = this.#walk(dt, SPEED.chase);
        this.timer = direct ? 0 : this.timer + dt;
        if (!theirTurf || this.sinceSeen > 4 || this.timer > 7 || (arrived && !seen)) {
          this.state = 'search';
          this.timer = 3.5;
          this.searchYaw = this.yaw;
          this.awareness = 0.3;
          this.path = [];
        }
        break;
      }
    }
  }
}

/** The body: mesh, flashlight and visible beam. */
export class LookoutBody {
  constructor(scene) {
    this.person = buildPerson({ coat: 0x3c4a3a, hat: 'hood', hatColor: 0x2c352c, build: 1.1 });
    scene.add(this.person.root);
    this.light = new THREE.SpotLight(0xfff0c8, 60, 17, 0.42, 0.45, 1.2);
    this.target = new THREE.Object3D();
    this.light.target = this.target;
    scene.add(this.light, this.target);
    const g = new THREE.ConeGeometry(1.7, 5, 8, 1, true);
    g.translate(0, -2.5, 0);
    g.rotateX(-Math.PI / 2);
    const colors = [];
    for (let i = 0; i < g.attributes.position.count; i++) colors.push(...(g.attributes.position.getZ(i) < 1 ? [1, 0.94, 0.78] : [0, 0, 0]));
    g.setAttribute('color', new THREE.Float32BufferAttribute(colors, 3));
    this.beam = new THREE.Mesh(g, new THREE.MeshBasicMaterial({
      vertexColors: true, transparent: true, opacity: 0.16, blending: THREE.AdditiveBlending, depthWrite: false, side: THREE.DoubleSide, fog: false,
    }));
    scene.add(this.beam);
    this.fall = 0;
  }

  update(dt, brain, darkness) {
    const { root, arms, head } = this.person;
    const { x, y, z } = brain.pos;
    root.position.set(x, y, z);
    walkCycle(this.person, brain.moved, dt);
    const down = brain.state === 'down';
    this.fall += ((down ? 1 : 0) - this.fall) * Math.min(1, dt * 6);
    root.rotation.set(-1.35 * this.fall, brain.yaw, 0, 'YXZ');
    root.position.y = y + 0.18 * this.fall;

    const warming = brain.state === 'patrol' && brain.pause > 0 && Math.hypot(x - PROPS.barrel.x, z - PROPS.barrel.z) < 1.6;
    if (warming) {
      arms[0].rotation.x = -1.15 + Math.sin(performance.now() / 160) * 0.05;
      arms[1].rotation.x = -1.15;
    } else if (!down) arms[1].rotation.x = -1.25;
    head.rotation.y = brain.state === 'patrol' ? Math.sin(performance.now() / 900) * 0.3 : 0;

    const on = !down && !warming;
   this.beam.visible = on && darkness > 0.05;
    // Intensity, not visibility: changing the light count would recompile every shader.
    this.light.intensity = on ? 60 * (0.25 + 0.75 * darkness) : 0;
    this.beam.material.opacity = 0.16 * darkness;
    const sx = Math.sin(brain.yaw);
    const cz = Math.cos(brain.yaw);
    this.light.position.set(x + sx * 0.4 - cz * 0.25, y + 1.35, z + cz * 0.4 + sx * 0.25);
    this.target.position.set(x + sx * 7, y + 0.5, z + cz * 7);
    this.beam.position.copy(this.light.position);
    this.beam.rotation.set(0.12, brain.yaw, 0, 'YXZ');
  }

  bark(kind) {
    const lines = LOOKOUT_BARKS[kind];
    return lines[Math.floor(Math.random() * lines.length)];
  }
}
