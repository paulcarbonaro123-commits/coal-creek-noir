// "Big" Sal Vance. A pure brain (telegraphs, flanks, goes blind) and a body that shows it.
import * as THREE from 'three';
import { findPath, nearestNode } from './perception.js';
import { turnToward } from './guard.js';
import { glowMaterial } from '../engine/textures.js';
import { castMember, poseAim, poseHurt, poseIdle, poseLook, poseTalk, poseWalk } from './humanoid.js';

export const SAL = {
  health: 14,
  telegraph: 0.95, // seconds of raised barrels before the blast
  lock: 0.24, // he commits to a spot this long before firing
  reload: 2.3,
  range: 17,
  speed: 2.5,
  blindFor: 4,
  loftAt: 0.62, // fraction of health at which he heads for the catwalk
  rageAt: 0.3,
};

/** Double-barrel damage. Close is terrible, far is survivable, sidestepping halves it. */
export function shotgunDamage(distance, sidestep = 0) {
  const base = distance < 4 ? 72 : distance < 8 ? 46 : distance < 13 ? 26 : 13;
  return Math.round(base * (sidestep > 1.6 ? 0 : sidestep > 0.8 ? 0.45 : 1));
}

export class SalBrain {
  constructor(world, nav, start, callbacks = {}, random = Math.random) {
    this.world = world;
    this.nav = nav;
    this.start = start;
    this.random = random;
    this.on = { bark() {}, telegraph() {}, blast() {}, reload() {}, step() {}, down() {}, ...callbacks };
    this.reset();
  }

  reset() {
    this.pos = { x: this.start.x, y: 0.02, z: this.start.z };
    this.yaw = -Math.PI / 2;
    this.health = SAL.health;
    this.state = 'idle'; // idle | hunt | telegraph | reload | flank | blind | down
    this.timer = 0;
    this.path = [];
    this.blind = 0;
    this.moved = 0;
    this.stride = 0;
    this.kick = 0;
    this.locked = null;
    this.wasHit = false;
    this.wentUp = false;
    this.flanks = 0;
    this.cool = 0;
  }

  get phase() {
    const k = this.health / SAL.health;
    return k > SAL.loftAt ? 1 : k > SAL.rageAt ? 2 : 3;
  }

  get eye() {
    return [this.pos.x, this.pos.y + 1.72, this.pos.z];
  }

  get bounds() {
    const { x, y, z } = this.pos;
    return { min: [x - 0.42, y, z - 0.42], max: [x + 0.42, y + 1.95, z + 0.42] };
  }

  get headBounds() {
    const { x, y, z } = this.pos;
    return { min: [x - 0.18, y + 1.62, z - 0.18], max: [x + 0.18, y + 2, z + 0.18] };
  }

  begin() {
    if (this.state !== 'idle') return;
    this.state = 'hunt';
    this.cool = 1.1;
  }

  /** Lights popping in his face, or the lamp itself. */
  stun(seconds = SAL.blindFor, { quiet = false } = {}) {
    if (this.state === 'down' || this.state === 'idle') return false;
    if (this.state !== 'blind' && !quiet) this.on.bark('blind');
    this.blind = Math.max(this.blind, seconds);
    this.state = 'blind';
    this.locked = null;
    this.path = [];
    return true;
  }

  /** Blind men make bigger targets: double damage. Returns 'down', 'hit' or null. */
  takeHit(damage = 1) {
    if (this.state === 'down' || this.state === 'idle') return null;
    this.health -= damage * (this.state === 'blind' ? 2 : 1);
    this.wasHit = true;
    if (this.health <= 0) {
      this.health = 0;
      this.state = 'down';
      this.on.bark('down');
      this.on.down();
      return 'down';
    }
    if (this.random() < 0.4) this.on.bark('hit');
    // A solid hit can spoil the shot he was lining up.
    if (this.state === 'telegraph' && damage >= 2) {
      this.state = 'flank';
      this.#pickFlank(null);
    }
    return 'hit';
  }

  #route(id) {
    const { nodes } = this.nav;
    // Nodes on the loft only count when he is up there.
    const up = this.pos.y > 3;
    const pool = Object.fromEntries(Object.entries(nodes).filter(([, n]) => Boolean(n.loft) === up));
    const from = nearestNode(pool, this.pos.x, this.pos.z);
    this.path = findPath(this.nav, from, id).map((k) => ({ x: nodes[k].x, z: nodes[k].z }));
    if (this.path.length > 1 && Math.hypot(this.path[1].x - this.pos.x, this.path[1].z - this.pos.z) < Math.hypot(this.path[1].x - this.path[0].x, this.path[1].z - this.path[0].z)) this.path.shift();
  }

  #pickFlank(player) {
    const { nodes } = this.nav;
    this.flanks += 1;
    if (this.phase === 2 && !this.wentUp) {
      this.wentUp = true;
      this.on.bark('loft');
      this.#route('l_n');
      return;
    }
    const up = this.pos.y > 3;
    // In the last third he comes down and closes in.
    const loft = up && this.phase === 2 && this.flanks % 4 !== 0;
    const options = Object.entries(nodes).filter(([id, n]) => id !== 'f_stair' && Boolean(n.loft) === loft && Math.hypot(n.x - this.pos.x, n.z - this.pos.z) > 3);
    const want = this.phase === 3 ? 5 : 9;
    const rank = ([, n]) => (player ? Math.abs(Math.hypot(n.x - player.pos.x, n.z - player.pos.z) - want) : 0) + this.random() * 5;
    const best = options.map((o) => [rank(o), o[0]]).sort((a, b) => a[0] - b[0])[0];
    if (best) this.#route(best[1]);
    if (this.random() < 0.45) this.on.bark('flank');
  }

  #walk(dt, speed) {
    const t = this.path[0];
    if (!t) return true;
    const dx = t.x - this.pos.x;
    const dz = t.z - this.pos.z;
    const d = Math.hypot(dx, dz);
    if (d < 0.25) {
      this.path.shift();
      return this.path.length === 0;
    }
    const step = Math.min(d, speed * dt);
    const { x, z } = this.pos;
    this.world.slide(this.pos, (dx / d) * step, (dz / d) * step, 0.36, 1.9);
    const floor = this.world.support(this.pos.x, this.pos.z, this.pos.y);
    if (floor) this.pos.y = floor.y;
    this.moved = Math.hypot(this.pos.x - x, this.pos.z - z);
    this.yaw = turnToward(this.yaw, Math.atan2(dx, dz), dt * 6);
    this.stride += this.moved;
    if (this.stride > 1.5) {
      this.stride = 0;
      this.on.step(floor?.surface ?? 'concrete', this.pos);
    }
    this.stuck = this.moved < step * 0.3 ? (this.stuck ?? 0) + dt : 0;
    if (this.stuck > 0.7) {
      this.stuck = 0;
      this.path.shift();
    }
    return this.path.length === 0;
  }

  /** player: { pos, head, light 0..1 }. In the dark he has to get closer to be sure. */
  update(dt, player) {
    this.moved = 0;
    this.wasHit = false;
    this.kick = Math.max(0, this.kick - dt * 2.5);
    this.cool = Math.max(0, this.cool - dt);
    if (this.state === 'idle' || this.state === 'down') return;

    const dx = player.pos.x - this.pos.x;
    const dz = player.pos.z - this.pos.z;
    const distance = Math.hypot(dx, dz, player.pos.y - this.pos.y);
    const clear = this.world.lineOfSight(this.eye, player.head);
    const speed = SAL.speed * (this.phase === 3 ? 1.3 : 1);
    const face = () => (this.yaw = turnToward(this.yaw, Math.atan2(dx, dz), dt * 5));

    switch (this.state) {
      case 'blind':
        this.blind -= dt;
        this.yaw += Math.sin(this.blind * 5) * dt * 2.4;
        if (this.blind <= 0) {
          this.state = 'flank';
          this.#pickFlank(player);
        }
        break;
      case 'hunt':
        if (clear && distance < SAL.range * (0.45 + 0.55 * (player.light ?? 1))) {
          face();
          if (this.cool <= 0) {
            this.state = 'telegraph';
            this.timer = SAL.telegraph * (this.phase === 3 ? 0.82 : 1);
            this.locked = null;
            this.on.telegraph();
            this.on.bark('aim');
          }
        } else if (this.path.length === 0) this.#pickFlank(player);
        else this.#walk(dt, speed);
        break;
      case 'telegraph':
        this.timer -= dt;
        if (this.timer > SAL.lock) face();
        else if (!this.locked) this.locked = { x: player.pos.x, z: player.pos.z };
        if (this.timer <= 0) {
          const sidestep = this.locked ? Math.hypot(player.pos.x - this.locked.x, player.pos.z - this.locked.z) : 0;
          this.kick = 1;
          this.on.blast({ damage: clear ? shotgunDamage(distance, sidestep) : 0, clear, distance });
          this.state = 'reload';
          this.timer = SAL.reload * (this.phase === 3 ? 0.8 : 1);
          this.on.reload();
          this.#pickFlank(player);
        }
        break;
      case 'reload':
      case 'flank': {
        this.timer -= dt;
        const arrived = this.#walk(dt, speed);
        if (this.timer <= 0 && (arrived || (clear && distance < 11 && this.path.length < 2))) {
          this.state = 'hunt';
          this.cool = 0.25 + this.random() * 0.5;
        }
        break;
      }
      default:
    }
  }
}

export class SalBody {
  constructor(scene, brain) {
    this.brain = brain;
    this.rig = castMember('sal');
    scene.add(this.rig.root);
    this.raise = 0;
    this.talking = false;
    this.glint = new THREE.Mesh(new THREE.PlaneGeometry(1.1, 1.1), glowMaterial(0xffe6b0, 0, 'spark'));
    scene.add(this.glint);
  }

  /** World position of the muzzle, near enough. */
  muzzle() {
    const { x, y, z } = this.brain.pos;
    const s = Math.sin(this.brain.yaw);
    const c = Math.cos(this.brain.yaw);
    return [x + s * 1.05 - c * 0.12, y + 1.5, z + c * 1.05 + s * 0.12];
  }

  update(dt, camera) {
    const { brain, rig } = this;
    const target = camera.position.toArray();
    rig.root.position.set(brain.pos.x, brain.pos.y, brain.pos.z);
    rig.root.rotation.y = brain.yaw;
    poseIdle(rig, dt);
    poseWalk(rig, brain.moved, dt);
    const aiming = brain.state === 'telegraph' ? 1 : brain.state === 'hunt' || brain.kick > 0.3 ? 0.8 : 0.35;
    this.raise += ((brain.state === 'down' || brain.state === 'blind' ? 0 : aiming) - this.raise) * Math.min(1, dt * 7);
    const pitch = Math.atan2(target[1] - brain.pos.y - 1.5, Math.hypot(target[0] - brain.pos.x, target[2] - brain.pos.z));
    poseAim(rig, this.raise, { pitch: pitch * this.raise, kick: brain.kick, long: true });
    poseTalk(rig, this.talking, 'small', dt);
    poseLook(rig, brain.state === 'down' ? null : target, brain.state === 'blind' ? 0 : 1, dt);
    poseHurt(rig, dt, { down: brain.state === 'down', hit: brain.wasHit, stunned: brain.state === 'blind' ? brain.blind : 0 });
    // Worklight catching the barrels: the tell.
    const tell = brain.state === 'telegraph' ? 0.5 + 0.5 * Math.sin(brain.timer * 38) : 0;
    this.glint.position.set(...this.muzzle());
    this.glint.quaternion.copy(camera.quaternion);
    this.glint.material.opacity = tell;
    this.glint.visible = tell > 0.02;
  }
}
