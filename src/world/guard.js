// Lookouts: paid by the hour, cold, and not deaf. Some of them are armed.
import * as THREE from 'three';
import { findPath, nearestNode, sightRate } from './perception.js';
import { lightShaft } from './geometry.js';
import { hear } from './noise.js';
import { WALL_SLAM } from '../../data/weapons.js';
import {
  castMember, poseAim, poseFlashlight, poseHurt, poseIdle, poseLook, poseWalk, poseWarmHands,
} from './humanoid.js';

const SPEED = { patrol: 1.25, investigate: 2, chase: 4.7, combat: 2.6 };
const CATCH_DISTANCE = 1.15;
const AIM_SECONDS = 0.85;
export const GUARD_DAMAGE = 13;

export const turnToward = (yaw, target, max) => {
  const d = Math.atan2(Math.sin(target - yaw), Math.cos(target - yaw));
  return yaw + Math.max(-max, Math.min(max, d));
};

/** Odds that a guard's shot lands. Distance, movement, stance and darkness all help Howard. */
export function hitChance({ distance, speed = 0, crouched = false, light = 1 }) {
  return Math.max(0.06, Math.min(0.72, 0.84 - distance * 0.034 - Math.min(speed, 6) * 0.055 - (crouched ? 0.12 : 0) - (1 - light) * 0.28));
}

/** AI only. No Three.js objects, so tests can run it headless. */
export class GuardBrain {
  /** config: { start, patrol, armed, health, territory }, nav: { nodes, edges } */
  constructor(world, nav, config, callbacks = {}, random = Math.random) {
    this.world = world;
    this.nav = nav;
    this.config = config;
    this.random = random;
    this.on = { bark() {}, caught() {}, alert() {}, step() {}, shoot() {}, slam() {}, ...callbacks };
    this.reset();
  }

  reset() {
    const start = this.nav.nodes[this.config.start];
    this.pos = { x: start.x, y: 0, z: start.z };
    this.pos.y = this.world.support(start.x, start.z, 0.4)?.y ?? 0;
    this.yaw = start.face ?? 0;
    this.state = 'patrol'; // patrol | wary | investigate | search | chase | combat | down
    this.health = this.config.health ?? 1;
    this.patrolIndex = 0;
    this.pause = start.pause ?? 0;
    this.path = [];
    this.awareness = 0;
    this.lastSeen = null;
    this.sinceSeen = Infinity;
    this.timer = 0;
    this.stuck = 0;
    this.moved = 0;
    this.stride = 0;
    this.dazzled = 0;
    this.aim = 0;
    this.shots = 0;
    this.cooldown = 0;
    this.kick = 0;
    this.seeing = false;
    this.wasHit = false;
    this.stunned = 0; // seconds of seeing stars: no legs, no eyes, no trigger
    this.push = null; // { x, z, speed } while somebody else is deciding where he goes
    this.disarmed = false; // whatever he was holding is on the floor
  }

  get armed() {
    return Boolean(this.config.armed) && !this.disarmed;
  }

  /** A boot in the chest: he goes that way until he hits something, and that is worse. `dir` is { x, z }. */
  shove(dir, speed, seconds) {
    this.push = { x: dir.x, z: dir.z, speed };
    if (this.state === 'down') return;
    this.stunned = Math.max(this.stunned, seconds);
    this.knownBy = 'boot';
  }

  /** Hand on the collar, thumb on the wrist. Nobody hears it, and he wakes up not knowing who. */
  disarm(dir, speed, seconds) {
    if (this.state === 'down') return false;
    this.disarmed = true;
    this.push = { x: dir.x, z: dir.z, speed };
    this.stunned = Math.max(this.stunned, seconds);
    this.knownBy = this.state === 'combat' || this.state === 'chase' ? 'boot' : 'nobody';
    this.path = [];
    this.aim = 0;
    return true;
  }

  /** Sliding backward. Something solid in the way costs him extra. */
  #slide(dt) {
    const { push } = this;
    const step = push.speed * dt;
    const { x, z } = this.pos;
    this.world.slide(this.pos, push.x * step, push.z * step, 0.3, 1.75);
    const floor = this.world.support(this.pos.x, this.pos.z, this.pos.y);
    if (floor && this.pos.y - floor.y < 0.6) this.pos.y = floor.y;
    else Object.assign(this.pos, { x, z });
    const went = Math.hypot(this.pos.x - x, this.pos.z - z);
    if (push.speed > 2.5 && went < step * 0.5) {
      this.push = null;
      if (this.state !== 'down') this.stunned += WALL_SLAM;
      this.on.slam(this.pos, push);
      return;
    }
    push.speed -= dt * 14;
    if (push.speed <= 0) this.push = null;
  }

  /** On his feet again, with an opinion about it. */
  #comeRound() {
    this.path = [];
    if (this.knownBy === 'boot' && this.lastSeen) {
      this.awareness = 1;
      this.#engage();
      return;
    }
    this.state = 'search';
    this.timer = 5;
    this.searchYaw = this.yaw;
    this.awareness = 0.3;
  }

  get eye() {
    return [this.pos.x, this.pos.y + 1.6, this.pos.z];
  }

  get bounds() {
    const { x, y, z } = this.pos;
    return { min: [x - 0.32, y, z - 0.32], max: [x + 0.32, y + 1.8, z + 0.32] };
  }

  get headBounds() {
    const { x, y, z } = this.pos;
    return { min: [x - 0.16, y + 1.5, z - 0.16], max: [x + 0.16, y + 1.84, z + 0.16] };
  }

  #inTerritory(x, z) {
    const t = this.config.territory;
    return x > t.x0 && x < t.x1 && z > t.z0 && z < t.z1;
  }

  #goTo(x, z) {
    const { nodes } = this.nav;
    const from = nearestNode(nodes, this.pos.x, this.pos.z);
    const to = nearestNode(nodes, x, z);
    const route = findPath(this.nav, from, to).map((id) => nodes[id]);
    // Skip the first node when it would mean doubling back.
    if (route.length > 1) {
      const [a, b] = route;
      if (Math.hypot(b.x - this.pos.x, b.z - this.pos.z) < Math.hypot(b.x - a.x, b.z - a.z)) route.shift();
    } else route.length = 0;
    this.path = route.map((n) => ({ x: n.x, z: n.z }));
    if (this.#inTerritory(x, z)) this.path.push({ x, z });
    else if (this.path.length === 0) this.path.push({ x: nodes[to].x, z: nodes[to].z });
  }

  /** Returns how loudly the noise arrived, 0..1. */
  hearNoise(noise) {
    if (this.state === 'down' || this.stunned > 0) return 0;
    const level = hear(this.world, noise, this.eye);
    if (level < 0.06 || this.state === 'chase' || this.state === 'combat') return level;
    if (this.state === 'patrol') this.on.bark('suspicious');
    this.awareness = Math.min(0.9, this.awareness + level * 0.35);
    this.state = 'investigate';
    this.pause = 0;
    this.linger = noise.linger ?? 0;
    this.#goTo(noise.pos[0], noise.pos[2]);
    return level;
  }

  /** Returns 'down', 'hit' or null. A hit tells him exactly where it came from. */
  takeHit(damage = 1, from = null) {
    if (this.state === 'down') return null;
    this.health -= damage;
    this.wasHit = true;
    if (this.health <= 0) {
      this.state = 'down';
      this.on.bark('down');
      return 'down';
    }
    this.on.bark('hit');
    this.aim = 0;
    this.cooldown = Math.max(this.cooldown, 0.7);
    if (from) this.lastSeen = { x: from[0], z: from[2] };
    this.awareness = 1;
    this.#engage();
    return 'hit';
  }

  /** The arc lamp's flash: no sight, no aim, no flashlight. Being knocked silly works the same, quietly. */
  dazzle(seconds, { quiet = false } = {}) {
    if (this.state === 'down') return;
    if (this.dazzled <= 0 && !quiet) this.on.bark('dark');
    this.dazzled = Math.max(this.dazzled, seconds);
    this.aim = 0;
    if (this.state === 'combat' || this.state === 'chase') {
      this.state = 'search';
      this.timer = seconds + 2;
      this.searchYaw = this.yaw;
      this.path = [];
      this.awareness = 0.4;
    }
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
    const { x, z } = this.pos;
    this.world.slide(this.pos, (dx / d) * step, (dz / d) * step, 0.3, 1.75);
    const floor = this.world.support(this.pos.x, this.pos.z, this.pos.y);
    // Guards stay on their own level. Nobody pays them enough to climb into a pit.
    if (floor && this.pos.y - floor.y < 0.6) this.pos.y = floor.y;
    else {
      this.pos.x = x;
      this.pos.z = z;
    }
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
    const { nodes } = this.nav;
    this.state = 'patrol';
    this.awareness = 0;
    const { patrol } = this.config;
    // Rejoin the beat at its nearest stop, by a route that goes around walls.
    let best = 0;
    patrol.forEach((id, i) => {
      const d = (k) => Math.hypot(nodes[k].x - this.pos.x, nodes[k].z - this.pos.z);
      if (d(id) < d(patrol[best])) best = i;
    });
    this.patrolIndex = best;
    const n = nodes[patrol[best]];
    this.#goTo(n.x, n.z);
    this.pause = 0;
  }

  #engage() {
    if (this.armed) {
      this.state = 'combat';
      this.timer = 0;
      this.path = [];
    } else this.state = 'chase';
  }

  /** player: { pos, head: [x,y,z], visibility 0..1, hiding, speed, crouched, light } */
  update(dt, player) {
    this.moved = 0;
    this.wasHit = false;
    this.kick = Math.max(0, this.kick - dt * 5);
    this.cooldown = Math.max(0, this.cooldown - dt);
    if (this.push) this.#slide(dt);
    if (this.state === 'down') return;
    if (this.dazzled > 0) this.dazzled -= dt;
    if (this.stunned > 0) {
      this.stunned -= dt;
      this.seeing = false;
      this.aim = 0;
      if (this.stunned <= 0) this.#comeRound();
      return;
    }

    const blind = this.dazzled > 0;
    const rate = blind ? 0 : sightRate({
      from: this.eye, facing: this.yaw, to: player.head, visibility: player.visibility,
      clear: player.visibility > 0 && this.world.lineOfSight(this.eye, player.head),
    });
    const theirTurf = this.#inTerritory(player.pos.x, player.pos.z);
    // Someone on the public street is nobody's business.
    const seen = rate > 0 && theirTurf;
    this.seeing = seen;
    if (seen) {
      this.awareness = Math.min(1, this.awareness + rate * dt);
      this.lastSeen = { x: player.pos.x, z: player.pos.z };
      this.sinceSeen = 0;
    } else {
      this.sinceSeen += dt;
      this.awareness = Math.max(0, this.awareness - dt * 0.18);
    }

    if (this.state !== 'chase' && this.state !== 'combat' && this.awareness >= 1) {
      this.on.bark('sight');
      this.on.alert();
      this.timer = 0;
      this.#engage();
    } else if ((this.state === 'patrol' || this.state === 'search') && seen && this.awareness > 0.35) {
      if (this.state === 'patrol') this.on.bark('suspicious');
      this.state = 'wary';
      this.timer = 0.9;
    }

    switch (this.state) {
      case 'patrol': this.#patrol(dt); break;
      case 'wary':
        this.yaw = turnToward(this.yaw, Math.atan2(this.lastSeen.x - this.pos.x, this.lastSeen.z - this.pos.z), dt * 5);
        this.timer -= dt;
        if (this.timer <= 0) {
          this.state = 'investigate';
          this.linger = 0;
          this.#goTo(this.lastSeen.x, this.lastSeen.z);
        }
        break;
      case 'investigate':
        if (blind) break;
        if (this.#walk(dt, SPEED.investigate)) {
          this.state = 'search';
          this.timer = 4 + (this.linger ?? 0);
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
      case 'combat': this.#combat(dt, player, seen); break;
      case 'chase': this.#chase(dt, player, seen, theirTurf); break;
      default:
    }
  }

  #patrol(dt) {
    const { nodes } = this.nav;
    const { patrol } = this.config;
    if (this.pause > 0) {
      this.pause -= dt;
      const { face } = nodes[patrol[this.patrolIndex]];
      if (face !== undefined) this.yaw = turnToward(this.yaw, face, dt * 3);
      return;
    }
    if (this.path.length === 0) {
      this.patrolIndex = (this.patrolIndex + 1) % patrol.length;
      const n = nodes[patrol[this.patrolIndex]];
      this.path = [{ x: n.x, z: n.z }];
    }
    if (this.#walk(dt, SPEED.patrol)) {
      const n = nodes[patrol[this.patrolIndex]];
      this.pause = n.pause ?? 0;
      if (this.pause >= 6 && this.random() < 0.45) this.on.bark('warm');
    }
  }

  #combat(dt, player, seen) {
    if (!seen) {
      this.aim = Math.max(0, this.aim - dt * 2);
      if (this.sinceSeen > 1.2 && this.path.length === 0 && this.timer === 0) this.#goTo(this.lastSeen.x, this.lastSeen.z);
      const arrived = this.#walk(dt, SPEED.combat);
      if (this.sinceSeen > 1.2) this.timer += dt;
      if (this.timer > 7 || (this.sinceSeen > 2.5 && arrived)) {
        this.state = 'search';
        this.timer = 5;
        this.searchYaw = this.yaw;
        this.awareness = 0.4;
        this.path = [];
      }
      return;
    }
    const dx = player.pos.x - this.pos.x;
    const dz = player.pos.z - this.pos.z;
    const distance = Math.hypot(dx, dz);
    this.timer = 0;
    // After a pair of shots he finds somewhere else to stand.
    if (this.shots >= 2 && this.path.length) {
      this.#walk(dt, SPEED.combat);
      if (this.path.length === 0) this.shots = 0;
      return;
    }
    if (this.shots >= 2) this.shots = 0;
    this.yaw = turnToward(this.yaw, Math.atan2(dx, dz), dt * 7);
    if (distance > 14) {
      this.path = [{ x: player.pos.x, z: player.pos.z }];
      this.#walk(dt, SPEED.combat);
      return;
    }
    this.path = [];
    if (this.cooldown > 0) return;
    this.aim += dt / AIM_SECONDS;
    if (this.aim < 1) return;
    this.aim = 0.45;
    this.kick = 1;
    this.shots += 1;
    this.cooldown = 0.75 + this.random() * 0.6;
    this.on.shoot({ hit: this.random() < hitChance({ distance, speed: player.speed, crouched: player.crouched, light: player.light }), damage: GUARD_DAMAGE });
    if (this.shots >= 2) {
      const { nodes } = this.nav;
      const here = nearestNode(nodes, this.pos.x, this.pos.z);
      const near = this.nav.edges.filter((e) => e.includes(here)).map(([a, b]) => (a === here ? b : a)).filter((id) => Math.hypot(nodes[id].x - this.pos.x, nodes[id].z - this.pos.z) < 11);
      const pick = near[Math.floor(this.random() * near.length)];
      if (pick) this.path = [{ x: nodes[pick].x, z: nodes[pick].z }];
    }
  }

  #chase(dt, player, seen, theirTurf) {
    const d = Math.hypot(player.pos.x - this.pos.x, player.pos.z - this.pos.z);
    const level = Math.abs(player.pos.y - this.pos.y) < 1.3;
    // Climbing into the dumpster in front of him fools nobody.
    const cornered = player.hiding && this.sinceSeen < 2.5 && d < 2.3;
    if (cornered || (d < CATCH_DISTANCE && level && !player.hiding && this.#canReach(player.pos))) {
      this.on.caught();
      return;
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
  }
}

/** The body: jointed figure, flashlight and visible beam. */
export class GuardBody {
  constructor(scene, brain, { fires = [] } = {}) {
    this.brain = brain;
    this.fires = fires;
    this.rig = castMember(brain.config.rig);
    scene.add(this.rig.root);
    this.beam = new THREE.Group();
    this.shaft = lightShaft(0xfff0c8, 0.06, 1.7, 6);
    this.shaft.rotation.x = -Math.PI / 2;
    this.beam.add(this.shaft);
    scene.add(this.beam);
    this.raise = 0;
    this.time = 0;
    this.origin = new THREE.Vector3();
    this.torchOn = false;
  }

  /** darkness 0..1 dims the beam by day. target is Howard's head. */
  update(dt, darkness, target) {
    const { brain, rig } = this;
    this.time += dt;
    const { x, y, z } = brain.pos;
    const down = brain.state === 'down';
    rig.root.position.set(x, y, z);
    rig.root.rotation.y = brain.yaw;
    const fire = this.fires.some((f) => Math.hypot(x - f.x, z - f.z) < 1.7);
    const warming = fire && brain.state === 'patrol' && brain.pause > 0;
    const { armed } = brain;
    for (const h of rig.held) h.visible = !brain.disarmed;
    const fighting = brain.state === 'combat' && brain.dazzled <= 0;

    poseIdle(rig, dt);
    poseWalk(rig, brain.moved, dt);
    if (warming) poseWarmHands(rig);
    else if (!down && !brain.disarmed) poseFlashlight(rig, 1);
    this.raise += ((armed && fighting ? 1 : 0) - this.raise) * Math.min(1, dt * 8);
    const pitch = target ? Math.atan2(target[1] - y - 1.45, Math.hypot(target[0] - x, target[2] - z)) : 0;
    poseAim(rig, this.raise, { pitch, kick: brain.kick });
    const interested = brain.seeing || brain.state === 'wary' || fighting;
    poseLook(rig, interested && !down ? target : null, 1, dt);
    poseHurt(rig, dt, { down, hit: brain.wasHit, stunned: down ? 0 : Math.max(brain.stunned, brain.dazzled - (armed ? 3 : 0)) });

    this.torchOn = !down && !warming && !brain.disarmed && brain.dazzled <= 0;
    this.beam.visible = this.torchOn && darkness > 0.05;
    this.shaft.material.uniforms.opacity.value = 0.16 * darkness;
    const sx = Math.sin(brain.yaw);
    const cz = Math.cos(brain.yaw);
    // Left hand, chest height.
    this.origin.set(x + sx * 0.42 + cz * 0.2, y + 1.18, z + cz * 0.42 - sx * 0.2);
    this.beam.position.copy(this.origin);
    this.beam.rotation.set(0.05 - pitch * this.raise, brain.yaw, 0, 'YXZ');
  }

  /** Borrow one of the environment's spot lights. */
  light(spot, darkness) {
    const { brain } = this;
    spot.color.setHex(0xfff0c8);
    spot.angle = 0.42;
    spot.distance = 18;
    spot.intensity = this.torchOn ? 64 * (0.25 + 0.75 * darkness) : 0;
    spot.position.copy(this.origin);
    spot.target.position.set(brain.pos.x + Math.sin(brain.yaw) * 7, brain.pos.y + 0.7, brain.pos.z + Math.cos(brain.yaw) * 7);
  }
}
