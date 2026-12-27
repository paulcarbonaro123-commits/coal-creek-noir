// Howard's body: GoldSrc-style ground friction and acceleration, ladders, crouching, hiding.
// Pure simulation: reads an input-like object, writes position and view angles.

export const BODY = { radius: 0.35, stand: 1.75, crouch: 1.05, eyeStand: 1.62, eyeCrouch: 0.92 };
const SPEED = { crouch: 1.7, walk: 3.6, sprint: 6 };
const STRIDE = { crouch: 1.15, walk: 1.55, sprint: 2.1 };
const GRAVITY = 15;
const JUMP = 5.1;
const SENSITIVITY = 0.0022;

const LADDER_GAP = 0.48; // how far Howard hangs off the rungs

/**
 * ladders: [{ x, z, y0, y1, n: [nx, nz], top: { x, y, z }, enabled }], n pointing away from the wall.
 * A hiding place is { in: { x, y, z }, out: { x, y, z } }.
 */
export class Player {
  constructor(world, start, ladders = []) {
    this.world = world;
    this.ladders = ladders;
    this.home = start;
    this.pos = { x: 0, y: 0, z: 0 };
    this.vel = { x: 0, y: 0, z: 0 };
    this.events = { step() {}, land() {}, rung() {} };
    this.place(start);
  }

  place({ x, y, z, yaw }) {
    Object.assign(this.pos, { x, y, z });
    Object.assign(this.vel, { x: 0, y: 0, z: 0 });
    this.yaw = yaw;
    this.pitch = 0;
    this.mode = 'walk'; // walk | ladder | hide | tween
    this.ladder = null;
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
    return [this.pos.x, this.viewY + this.eye + sway, this.pos.z];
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
    else if (this.mode === 'walk') this.#updateWalk(dt, input);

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
      const headroom = this.mode !== 'walk' || !this.world.blocked(this.pos.x, this.pos.y, this.pos.z, BODY.radius, BODY.stand);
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
    if (this.grounded) {
      const drop = Math.exp(-dt * 7);
      this.vel.x *= drop;
      this.vel.z *= drop;
    }
    if (wish.any) {
      const current = this.vel.x * wish.x + this.vel.z * wish.z;
      const push = Math.min(max - current, (this.grounded ? 10 : 1.6) * max * dt);
      if (push > 0) {
        this.vel.x += wish.x * push;
        this.vel.z += wish.z * push;
      }
    }

    const beforeX = this.pos.x;
    const beforeZ = this.pos.z;
    const hit = this.world.slide(this.pos, this.vel.x * dt, this.vel.z * dt, BODY.radius, this.height);
    this.touched = hit.touched && wish.any ? { collider: hit.touched, x: wish.x, z: wish.z } : null;
    if (hit.hitX) this.vel.x = 0;
    if (hit.hitZ) this.vel.z = 0;

    if (this.grounded && input.hit('Space') && !this.crouched) {
      this.vel.y = JUMP;
      this.grounded = false;
    }

    const floor = this.world.support(this.pos.x, this.pos.z, this.pos.y);
    if (this.grounded) {
      // Stay glued to stairs and curbs; let go of real drops.
      if (floor && this.pos.y - floor.y < 0.5) {
        this.pos.y = floor.y;
        this.surface = floor.surface;
      } else {
        this.grounded = false;
        this.vel.y = 0;
      }
    } else {
      this.vel.y -= GRAVITY * dt;
      let y = this.pos.y + this.vel.y * dt;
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
