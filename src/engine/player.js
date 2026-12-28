// Howard's body: weight, friction, ladders, drainpipes, crouching, hiding.
// Pure simulation: reads an input-like object, writes position and view angles.
import { LandingDip, PHYSICS, projectOnWall, steer } from './physics.js';
import { CLIMB, PipeClimb, pipeEnd } from './pipes.js';

export const BODY = { radius: 0.35, stand: 1.75, crouch: 1.05, eyeStand: 1.62, eyeCrouch: 0.92 };
const SPEED = { crouch: 1.7, walk: 3.6, sprint: 6 };
const STRIDE = { crouch: 1.15, walk: 1.55, sprint: 2.1 };
const SENSITIVITY = 0.0022;

const LADDER_GAP = 0.48; // how far Howard hangs off the rungs

/**
 * ladders: [{ x, z, y0, y1, n: [nx, nz], top: { x, y, z }, enabled }], n pointing away from the wall.
 * pipes: see pipes.js. A hiding place is { in: { x, y, z }, out: { x, y, z } }.
 */
export class Player {
  constructor(world, start, ladders = [], pipes = []) {
    this.world = world;
    this.ladders = ladders;
    this.pipes = pipes;
    this.gloves = false; // Lineman's Pipe-Grip Gloves: without them a pipe is just a pipe
    this.home = start;
    this.pos = { x: 0, y: 0, z: 0 };
    this.vel = { x: 0, y: 0, z: 0 };
    this.events = { step() {}, land() {}, rung() {}, pipe() {} };
    this.place(start);
  }

  place({ x, y, z, yaw }) {
    Object.assign(this.pos, { x, y, z });
    Object.assign(this.vel, { x: 0, y: 0, z: 0 });
    this.yaw = yaw;
    this.pitch = 0;
    this.mode = 'walk'; // walk | ladder | pipe | hide | tween
    this.ladder = null;
    this.climb = null;
    this.gripping = 0; // 0..1, hands closing on a pipe
    this.letGo = true; // E has been up since the last climb
    this.sinceGround = 0;
    this.dip = new LandingDip();
    this.sway = 0;
    this.touched = null;
    this.grounded = true;
    this.crouched = false;
    this.crouchToggle = false;
    this.eye = BODY.eyeStand;
    this.viewY = y;
    this.stride = 0;
    this.bob = 0;
    this.ladderCooldown = 0;
    this.surface = 'asphalt';
    this.gait = 'walk';
    this.tween = null;
  }

  get hiding() {
    return this.mode === 'hide';
  }

  get height() {
    return this.crouched ? BODY.crouch : BODY.stand;
  }

  get speed() {
    return Math.hypot(this.vel.x, this.vel.z);
  }

  /** World-space eye position. */
  eyePosition() {
    const sway = this.grounded && this.mode === 'walk' ? Math.sin(this.bob * Math.PI * 2) * 0.028 : 0;
    return [this.pos.x, this.viewY + this.eye + sway + this.dip.offset, this.pos.z];
  }

  forward() {
    const c = Math.cos(this.pitch);
    return [-Math.sin(this.yaw) * c, Math.sin(this.pitch), -Math.cos(this.yaw) * c];
  }

  #glide(to, seconds, then) {
    this.mode = 'tween';
    this.tween = { from: { ...this.pos }, to, t: 0, seconds, then };
    Object.assign(this.vel, { x: 0, y: 0, z: 0 });
  }

  grabLadder(ladder) {
    this.mode = 'ladder';
    this.ladder = ladder;
    this.pos.x = ladder.x + ladder.n[0] * LADDER_GAP;
    this.pos.z = ladder.z + ladder.n[1] * LADDER_GAP;
    this.pos.y = Math.min(Math.max(this.pos.y, ladder.y0), ladder.y1 - 0.1);
    this.rungAt = this.pos.y;
    Object.assign(this.vel, { x: 0, y: 0, z: 0 });
  }

  /** The pipe in reach: { pipe, end } or null. From the ground he has to be facing it. */
  get pipeInReach() {
    if (this.mode !== 'walk' || !this.grounded) return null;
    for (const pipe of this.pipes) {
      const end = pipeEnd(pipe, this.pos);
      if (!end) continue;
      const dx = pipe.path[0][0] - this.pos.x;
      const dz = pipe.path[0][2] - this.pos.z;
      const away = Math.hypot(dx, dz);
      if (end === 'top' || away < 0.45 || (-Math.sin(this.yaw) * dx - Math.cos(this.yaw) * dz) / away > 0.35) return { pipe, end };
    }
    return null;
  }

  grabPipe(pipe, end) {
    this.climb = new PipeClimb(pipe, end);
    this.gripping = 0;
    this.letGo = false;
    this.crouchToggle = false;
    this.crouched = false;
    this.#glide(this.climb.feet(), end === 'top' ? 0.45 : 0.22, 'pipe');
    this.tween.climb = true;
    this.events.pipe('grab');
  }

  enterHide(spot) {
    this.spot = spot;
    this.#glide({ ...spot.in }, 0.55, 'hide');
  }

  leaveHide() {
    this.#glide({ ...this.spot.out }, 0.5, 'walk');
  }

  /** `input.sensitivity` and `input.invertY` come from the settings menu. */
  look(input) {
    const speed = SENSITIVITY * (input.sensitivity ?? 1);
    this.yaw -= input.dx * speed;
    this.pitch = Math.max(-1.5, Math.min(1.5, this.pitch - input.dy * speed * (input.invertY ? -1 : 1)));
  }

  update(dt, input) {
    this.look(input);
    this.ladderCooldown = Math.max(0, this.ladderCooldown - dt);
    this.#updateCrouch(input);

    if (this.mode === 'tween') this.#updateTween(dt);
    else if (this.mode === 'ladder') this.#updateLadder(dt, input);
    else if (this.mode === 'pipe') this.#updatePipe(dt, input);
    else if (this.mode === 'walk') this.#updateWalk(dt, input);
    if (this.mode !== 'pipe') this.sway *= Math.exp(-dt * 8);
    this.dip.update(dt);

    const k = 1 - Math.exp(-dt * 12);
    this.eye += ((this.crouched ? BODY.eyeCrouch : BODY.eyeStand) - this.eye) * k;
    // Smooth curbs and stairs, but never lag far behind a fall.
    this.viewY += (this.pos.y - this.viewY) * (1 - Math.exp(-dt * 18));
    if (Math.abs(this.pos.y - this.viewY) > 0.6) this.viewY = this.pos.y + Math.sign(this.viewY - this.pos.y) * 0.6;
  }

  #updateCrouch(input) {
    if (input.hit('KeyC')) this.crouchToggle = !this.crouchToggle;
    const want = this.crouchToggle || input.held('ControlLeft', 'ControlRight');
    if (want) this.crouched = true;
    else if (this.crouched) {
      const headroom = this.mode !== 'walk' || !this.world.blocked(this.pos.x, this.pos.y, this.pos.z, BODY.radius, BODY.stand, PHYSICS.step);
      if (headroom) this.crouched = false;
    }
  }

  #updateTween(dt) {
    const w = this.tween;
    w.t = Math.min(1, w.t + dt / w.seconds);
    const e = w.t * w.t * (3 - 2 * w.t);
    for (const a of ['x', 'y', 'z']) this.pos[a] = w.from[a] + (w.to[a] - w.from[a]) * e;
    this.pos.y += Math.sin(w.t * Math.PI) * (w.then === 'hide' ? 0.9 : 0.1) * (w.climb ? 0 : 1);
    if (w.t >= 1) {
      this.mode = w.then;
      this.tween = null;
    }
  }

  #wish(input) {
    const f = (input.held('KeyW', 'ArrowUp') ? 1 : 0) - (input.held('KeyS', 'ArrowDown') ? 1 : 0);
    const s = (input.held('KeyD', 'ArrowRight') ? 1 : 0) - (input.held('KeyA', 'ArrowLeft') ? 1 : 0);
    const len = Math.hypot(f, s) || 1;
    const sin = Math.sin(this.yaw);
    const cos = Math.cos(this.yaw);
    return { f, s, x: (-sin * f + cos * s) / len, z: (-cos * f - sin * s) / len, any: f !== 0 || s !== 0 };
  }

  #updateLadder(dt, input) {
    const { f } = this.#wish(input);
    const L = this.ladder;
    // Half-Life rule: forward climbs, unless you are looking down at your boots.
    const dir = f * (this.pitch < -0.7 ? -1 : 1);
    this.pos.y += dir * 2.1 * dt;
    if (Math.abs(this.pos.y - this.rungAt) > 0.55) {
      this.rungAt = this.pos.y;
      this.events.rung();
    }
    if (input.hit('Space')) {
      this.mode = 'walk';
      this.ladderCooldown = 0.6;
      this.vel.x = L.n[0] * 2;
      this.vel.z = L.n[1] * 2;
      this.grounded = false;
    } else if (this.pos.y >= L.y1) {
      this.ladderCooldown = 0.8;
      this.#glide({ ...L.top }, 0.45, 'walk');
      this.tween.climb = true;
    } else if (this.pos.y <= L.y0 && dir < 0) {
      this.pos.y = L.y0;
      this.mode = 'walk';
      this.ladderCooldown = 0.5;
    }
  }

  #updatePipe(dt, input) {
    const { climb } = this;
    for (const e of climb.update(dt, input.held('KeyE'))) this.events.pipe(e);
    Object.assign(this.pos, climb.feet());
    // Shoulders roll from hand to hand.
    this.sway += (Math.sin(climb.phase * Math.PI) * 0.05 * (climb.state === 'climb' ? 1 : 0.3) - this.sway) * Math.min(1, dt * 10);
    if (climb.state === 'top') {
      this.climb = null;
      this.#glide({ ...climb.pipe.top }, 0.5, 'walk');
      this.tween.climb = true;
    } else if (climb.state === 'ground') {
      this.climb = null;
      this.mode = 'walk';
      this.dip.hit(4);
    }
  }

  /** Hold E at a pipe and his hands close on it. `free` is false when E means something else. */
  reachForPipe(dt, input, free) {
    // Still holding on from the last climb does not start the next one.
    if (!input.held('KeyE')) this.letGo = true;
    const near = free && this.gloves && this.letGo ? this.pipeInReach : null;
    if (!near || !input.held('KeyE')) {
      this.gripping = 0;
      return;
    }
    this.gripping = Math.min(1, this.gripping + dt / CLIMB.hold);
    if (this.gripping >= 1) this.grabPipe(near.pipe, near.end);
  }

  /** The ladder Howard is standing against, if any. */
  #ladderHere() {
    return this.ladders.find((L) => {
      if (L.enabled === false || this.pos.y > L.y1 - 0.05 || this.pos.y < L.y0 - 0.3) return false;
      const dx = this.pos.x - L.x;
      const dz = this.pos.z - L.z;
      const off = dx * L.n[0] + dz * L.n[1];
      const side = Math.abs(dx * L.n[1]) + Math.abs(dz * L.n[0]);
      return side < 0.42 && off > -0.1 && off < 0.75;
    });
  }

  #updateWalk(dt, input) {
    const wish = this.#wish(input);
    this.gait = this.crouched ? 'crouch' : input.held('ShiftLeft', 'ShiftRight') && wish.f > 0 ? 'sprint' : 'walk';

    // Walk into the ladder, or drop past it, and Howard takes hold.
    const near = this.ladderCooldown === 0 ? this.#ladderHere() : null;
    if (near) {
      const off = (this.pos.x - near.x) * near.n[0] + (this.pos.z - near.z) * near.n[1];
      const into = wish.any && wish.x * near.n[0] + wish.z * near.n[1] < -0.6 && off < 0.6;
      if (into || (!this.grounded && this.pos.y > near.y0 + 0.3)) {
        this.grabLadder(near);
        return;
      }
    }

    const max = wish.any ? SPEED[this.gait] : 0;
    steer(this.vel, wish, max, this.grounded, dt, this.grip ?? 1);

    const beforeX = this.pos.x;
    const beforeZ = this.pos.z;
    const hit = this.world.slide(this.pos, this.vel.x * dt, this.vel.z * dt, BODY.radius, this.height, PHYSICS.step);
    this.touched = hit.touched && wish.any ? { collider: hit.touched, x: wish.x, z: wish.z } : null;
    for (const n of hit.normals) projectOnWall(this.vel, n);

    this.sinceGround = this.grounded ? 0 : this.sinceGround + dt;
    if (this.sinceGround < PHYSICS.coyote && input.hit('Space') && !this.crouched) {
      this.vel.y = PHYSICS.jump;
      this.grounded = false;
      this.sinceGround = PHYSICS.coyote; // one push per ledge
    }

    const floor = this.world.support(this.pos.x, this.pos.z, this.pos.y, 0.25, PHYSICS.step);
    if (this.grounded) {
      // Stay glued to stairs and curbs; let go of real drops.
      if (floor && this.pos.y - floor.y < PHYSICS.step + 0.05) {
        if (floor.y > this.pos.y + 0.02 && this.world.blocked(this.pos.x, floor.y, this.pos.z, BODY.radius, this.height, PHYSICS.step)) {
          // A step up with no headroom over it is a wall.
          this.pos.x = beforeX;
          this.pos.z = beforeZ;
          this.vel.x = 0;
          this.vel.z = 0;
          return;
        }
        this.pos.y = floor.y;
        this.surface = floor.surface;
      } else {
        this.grounded = false;
        this.vel.y = 0;
      }
    } else {
      // Midpoint step: the same arc at any frame rate.
      let y = this.pos.y + (this.vel.y - (PHYSICS.gravity * dt) / 2) * dt;
      this.vel.y -= PHYSICS.gravity * dt;
      if (this.vel.y > 0) {
        const roof = this.world.ceiling(this.pos.x, this.pos.z, this.pos.y + this.height, BODY.radius);
        if (y + this.height > roof) {
          y = roof - this.height;
          this.vel.y = 0;
        }
      }
      if (floor && this.vel.y <= 0 && y <= floor.y) {
        const impact = -this.vel.y;
        y = floor.y;
        this.vel.y = 0;
        this.grounded = true;
        this.surface = floor.surface;
        this.dip.hit(impact);
        this.events.land(impact, floor.surface);
      }
      this.pos.y = y;
      // Nothing below: never let the player leave the world.
      if (this.pos.y < -12) this.place({ ...this.home, yaw: this.yaw });
    }

    if (this.grounded) {
      const moved = Math.hypot(this.pos.x - beforeX, this.pos.z - beforeZ);
      this.stride += moved;
      this.bob += moved / (STRIDE[this.gait] * 2);
      if (this.stride > STRIDE[this.gait]) {
        this.stride = 0;
        this.events.step(this.surface, this.gait);
      }
    }
  }
}
