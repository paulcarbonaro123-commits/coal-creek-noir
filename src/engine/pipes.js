// Climbing a drainpipe, hand over hand. Pure: a pipe is data, a climb is a small state machine.
//
// pipe: { id, path: [[x, y, z], ...] bottom to top, n: [nx, nz] away from the wall, top: { x, y, z } }

export const CLIMB = {
  speed: 1.75, // average, uneven: pull, reach, pull
  slide: 3.4,
  hold: 0.18, // seconds of E before his hands close
  reach: 0.5, // meters of pipe per handhold
  gap: 0.42, // how far Howard hangs off it
  near: 1.35,
};

export function pipeLength({ path }) {
  let length = 0;
  for (let i = 1; i < path.length; i++) length += Math.hypot(...path[i].map((v, a) => v - path[i - 1][a]));
  return length;
}

/** The point `s` meters up the pipe. */
export function pipePoint({ path }, s) {
  let left = Math.max(0, s);
  for (let i = 1; i < path.length; i++) {
    const a = path[i - 1];
    const b = path[i];
    const len = Math.hypot(...b.map((v, k) => v - a[k]));
    if (left <= len || i === path.length - 1) {
      const t = Math.min(1, left / len);
      return a.map((v, k) => v + (b[k] - v) * t);
    }
    left -= len;
  }
  return [...path[0]];
}

/** Which end of a pipe is in arm's reach: 'bottom', 'top' or null. */
export function pipeEnd(pipe, pos) {
  const [x, y, z] = pipe.path[0];
  if (Math.abs(pos.y - y) < 0.7) {
    const off = (pos.x - x) * pipe.n[0] + (pos.z - z) * pipe.n[1];
    if (off > -0.1 && Math.hypot(pos.x - x, pos.z - z) < CLIMB.near) return 'bottom';
  }
  const t = pipe.top;
  if (Math.abs(pos.y - t.y) < 0.5 && Math.hypot(pos.x - t.x, pos.z - t.z) < CLIMB.near) return 'top';
  return null;
}

export class PipeClimb {
  /** `from` is the end he takes hold at. */
  constructor(pipe, from = 'bottom') {
    this.pipe = pipe;
    this.length = pipeLength(pipe);
    this.s = from === 'top' ? this.length - 0.3 : 0;
    // From above, the same press must not send him straight back up.
    this.latched = from === 'top';
    this.state = from === 'top' ? 'slide' : 'climb'; // climb | slide | top | ground
    this.hand = this.s;
    this.phase = 0;
    this.fall = 0;
  }

  get progress() {
    return Math.max(0, Math.min(1, this.s / this.length));
  }

  get done() {
    return this.state === 'top' || this.state === 'ground';
  }

  /** Where Howard's feet are. */
  feet() {
    const [x, y, z] = pipePoint(this.pipe, this.s);
    return { x: x + this.pipe.n[0] * CLIMB.gap, y, z: z + this.pipe.n[1] * CLIMB.gap };
  }

  /** Returns what happened: 'grip' (a hand moves), 'slip' (he let go), 'top', 'ground'. */
  update(dt, holding) {
    if (this.done) return [];
    const events = [];
    if (!holding) this.latched = false;
    if (holding && !this.latched) {
      this.state = 'climb';
      this.fall = 0;
      this.phase += (dt * CLIMB.speed) / CLIMB.reach;
      this.s += CLIMB.speed * (1 + 0.6 * Math.sin(this.phase * Math.PI * 2)) * dt;
    } else {
      if (this.state === 'climb') events.push('slip');
      this.state = 'slide';
      this.fall = Math.min(CLIMB.slide, this.fall + dt * 9);
      this.s -= this.fall * dt;
    }
    if (Math.abs(this.s - this.hand) >= CLIMB.reach) {
      this.hand = this.s;
      if (this.state === 'climb') events.push('grip');
    }
    if (this.s >= this.length) {
      this.s = this.length;
      this.state = 'top';
      events.push('top');
    } else if (this.s <= 0) {
      this.s = 0;
      // Holding on at the bottom is just the start of a climb.
      if (!holding || this.latched) {
        this.state = 'ground';
        events.push('ground');
      }
    }
    return events;
  }
}
