// The numbers and the math behind Howard's weight. Pure functions on plain { x, z } velocities.

export const PHYSICS = {
  gravity: 24,
  jump: 6.7, // clears 0.93 m, the same crates as ever
  step: 0.35, // curbs, thresholds and stairs; anything taller needs a jump
  coyote: 0.1, // seconds after leaving a ledge that a jump still counts
  accel: 13,
  friction: 9,
  stopSpeed: 2.4, // below this, braking is linear: he stops, he does not drift
  airAccel: 2.2,
  airDrag: 0.5,
};

/** Shed ground speed. `braking` is true when no direction is held, and digs the heels in. */
export function applyFriction(vel, dt, braking, grip = 1) {
  const speed = Math.hypot(vel.x, vel.z);
  if (speed < 1e-4) {
    vel.x = 0;
    vel.z = 0;
    return vel;
  }
  const drop = (braking ? Math.max(speed, PHYSICS.stopSpeed) : speed) * PHYSICS.friction * grip * dt;
  const keep = Math.max(0, speed - drop) / speed;
  vel.x *= keep;
  vel.z *= keep;
  return vel;
}

/** Push along the unit direction `wish`, never past `max` in that direction. */
export function accelerate(vel, wish, max, accel, dt) {
  const current = vel.x * wish.x + vel.z * wish.z;
  const push = Math.min(max - current, accel * max * dt);
  if (push > 0) {
    vel.x += wish.x * push;
    vel.z += wish.z * push;
  }
  return vel;
}

/** One frame of horizontal intent, on the ground or in the air. `max` is 0 with no keys held. */
export function steer(vel, wish, max, grounded, dt, grip = 1) {
  if (grounded) applyFriction(vel, dt, max === 0, grip);
  else {
    const k = Math.exp(-PHYSICS.airDrag * dt);
    vel.x *= k;
    vel.z *= k;
  }
  if (max > 0) accelerate(vel, wish, max, grounded ? PHYSICS.accel * grip : PHYSICS.airAccel, dt);
  return vel;
}

/** Wall slide: drop the part of `vel` that points into a surface with unit normal [nx, nz]. */
export function projectOnWall(vel, [nx, nz]) {
  const into = vel.x * nx + vel.z * nz;
  if (into < 0) {
    vel.x -= nx * into;
    vel.z -= nz * into;
  }
  return vel;
}

/** Can a body with feet at `feet` walk up onto `top` without jumping? */
export const canStepUp = (feet, top, step = PHYSICS.step) => top - feet > 0 && top - feet <= step + 1e-9;

/** Camera dip on landing: a stiff, well-damped spring that settles in about a third of a second. */
export class LandingDip {
  offset = 0;
  speed = 0;

  hit(impact) {
    if (impact > 2.5) this.speed = -Math.min(2.4, impact * 0.22);
  }

  update(dt) {
    // Two half steps keep it stable at 30 frames a second.
    for (let i = 0; i < 2; i++) {
      this.speed += (-190 * this.offset - 24 * this.speed) * (dt / 2);
      this.offset += this.speed * (dt / 2);
    }
    if (Math.abs(this.offset) < 1e-4 && Math.abs(this.speed) < 1e-3) this.offset = this.speed = 0;
    return this.offset;
  }
}
