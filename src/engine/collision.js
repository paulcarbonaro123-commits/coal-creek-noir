// Axis-aligned collision world. Pure: no Three.js, no DOM.
import { projectOnWall } from './physics.js';

export function pointInPolygon(x, z, points) {
  let inside = false;
  for (let i = 0, j = points.length - 1; i < points.length; j = i++) {
    const [xi, zi] = points[i];
    const [xj, zj] = points[j];
    if (zi > z !== zj > z && x < ((xj - xi) * (z - zi)) / (zj - zi) + xi) inside = !inside;
  }
  return inside;
}

/** Slab test. Returns entry distance along `d` (0 if starting inside), or Infinity. */
export function rayBox(o, d, min, max) {
  let near = -Infinity;
  let far = Infinity;
  for (let a = 0; a < 3; a++) {
    if (Math.abs(d[a]) < 1e-9) {
      if (o[a] < min[a] || o[a] > max[a]) return Infinity;
      continue;
    }
    let t0 = (min[a] - o[a]) / d[a];
    let t1 = (max[a] - o[a]) / d[a];
    if (t0 > t1) [t0, t1] = [t1, t0];
    near = Math.max(near, t0);
    far = Math.min(far, t1);
    if (near > far) return Infinity;
  }
  if (far < 0) return Infinity;
  return Math.max(near, 0);
}

/** Is a circle of `radius` at x, z over this collider? Round, so nobody snags on a corner. */
function overlaps(c, x, z, radius) {
  const dx = x - Math.max(c.min[0], Math.min(c.max[0], x));
  const dz = z - Math.max(c.min[2], Math.min(c.max[2], z));
  return dx * dx + dz * dz < radius * radius;
}

/** Shortest way out of a collider: { nx, nz, depth }. */
function pushOut(c, x, z, radius) {
  const dx = x - Math.max(c.min[0], Math.min(c.max[0], x));
  const dz = z - Math.max(c.min[2], Math.min(c.max[2], z));
  const d = Math.hypot(dx, dz);
  if (d > 1e-6) return { nx: dx / d, nz: dz / d, depth: radius - d };
  // Center inside the box: leave by the nearest face.
  const faces = [[-1, 0, x - c.min[0]], [1, 0, c.max[0] - x], [0, -1, z - c.min[2]], [0, 1, c.max[2] - z]];
  const [nx, nz, gap] = faces.sort((a, b) => a[2] - b[2])[0];
  return { nx, nz, depth: gap + radius };
}

export class CollisionWorld {
  constructor(colliders, ground, snow) {
    // Props that move get their own copy, so reloading a level starts them where they belong.
    this.colliders = colliders.map((c) => (c.dynamic ? { ...c, min: [...c.min], max: [...c.max] } : c));
    this.ground = ground;
    this.snow = snow;
    this.disabled = new Set();
  }

  setEnabled(id, enabled) {
    if (enabled) this.disabled.delete(id);
    else this.disabled.add(id);
  }

  get(id) {
    return this.colliders.find((c) => c.id === id);
  }

  /** Slide a dynamic collider. Returns false, and leaves it alone, if something is in the way. */
  shift(id, dx, dz) {
    const m = this.get(id);
    const x0 = m.min[0] + dx;
    const x1 = m.max[0] + dx;
    const z0 = m.min[2] + dz;
    const z1 = m.max[2] + dz;
    for (const c of this.active()) {
      if (c === m || c.max[1] <= m.min[1] + 0.05 || c.min[1] >= m.max[1]) continue;
      if (x1 > c.min[0] && x0 < c.max[0] && z1 > c.min[2] && z0 < c.max[2]) return false;
    }
    m.min[0] = x0;
    m.max[0] = x1;
    m.min[2] = z0;
    m.max[2] = z1;
    return true;
  }

  *active() {
    for (const c of this.colliders) if (!this.disabled.has(c.id)) yield c;
  }

  /** Highest walkable top at or below `feet + step`. Null over a void. */
  support(x, z, feet, radius = 0.25, step = 0.45) {
    const limit = feet + step;
    let best = null;
    for (const g of this.ground) {
      if (x < g.x0 || x > g.x1 || z < g.z0 || z > g.z1) continue;
      if (g.y <= limit && (!best || g.y > best.y)) best = { y: g.y, surface: g.surface, ground: g };
    }
    if (best) {
      for (const s of this.snow) {
        if (s.on === best.ground.id && pointInPolygon(x, z, s.points)) {
          best = { ...best, surface: 'fresh_snow' };
          break;
        }
      }
    }
    for (const c of this.active()) {
      const top = c.max[1];
      if (top > limit || (best && top <= best.y)) continue;
      if (x + radius <= c.min[0] || x - radius >= c.max[0]) continue;
      if (z + radius <= c.min[2] || z - radius >= c.max[2]) continue;
      best = { y: top, surface: c.surface, collider: c };
    }
    return best;
  }

  /** The first solid that a standing body at this position would intersect, or null. */
  blocked(x, feet, z, radius, height, step = 0.45) {
    for (const c of this.active()) {
      if (c.max[1] <= feet + step || c.min[1] >= feet + height) continue;
      if (overlaps(c, x, z, radius)) return c;
    }
    return null;
  }

  /** Lowest ceiling above the head, or Infinity. */
  ceiling(x, z, head, radius) {
    let lowest = Infinity;
    for (const c of this.active()) {
      if (c.min[1] < head - 0.05) continue;
      if (x + radius <= c.min[0] || x - radius >= c.max[0]) continue;
      if (z + radius <= c.min[2] || z - radius >= c.max[2]) continue;
      lowest = Math.min(lowest, c.min[1]);
    }
    return lowest;
  }

  /**
   * Move by dx, dz, gliding along whatever is in the way. Mutates `pos`.
   * Each contact removes only the part of the motion that points into it, so a diagonal walk
   * along a wall keeps its full speed along that wall. Sub-stepped so nothing tunnels.
   * Returns { normals: [[nx, nz], ...], touched }: the surfaces met, for the caller's velocity.
   */
  slide(pos, dx, dz, radius, height, step = 0.45) {
    const steps = Math.max(1, Math.ceil(Math.hypot(dx, dz) / 0.08));
    const move = { x: dx / steps, z: dz / steps };
    const normals = [];
    let touched = null;
    for (let i = 0; i < steps; i++) {
      let x = pos.x + move.x;
      let z = pos.z + move.z;
      let c = this.blocked(x, pos.y, z, radius, height, step);
      for (let k = 0; c && k < 4; k++) {
        touched = c;
        const { nx, nz, depth } = pushOut(c, x, z, radius);
        x += nx * (depth + 1e-5);
        z += nz * (depth + 1e-5);
        if (!normals.some((n) => n[0] * nx + n[1] * nz > 0.999)) normals.push([nx, nz]);
        projectOnWall(move, [nx, nz]);
        c = this.blocked(x, pos.y, z, radius, height, step);
      }
      if (c) break; // wedged in a corner: stay put
      pos.x = x;
      pos.z = z;
    }
    return { normals, touched };
  }

  /** Nearest hit along a unit ray: { distance, collider } or null. */
  raycast(origin, dir, maxDistance, filter = null) {
    let best = null;
    for (const c of this.active()) {
      if (filter && !filter(c)) continue;
      const t = rayBox(origin, dir, c.min, c.max);
      if (t < maxDistance && (!best || t < best.distance)) best = { distance: t, collider: c };
    }
    return best;
  }

  /** Opaque solids crossed by the segment a -> b. */
  occluders(a, b) {
    const d = [b[0] - a[0], b[1] - a[1], b[2] - a[2]];
    const len = Math.hypot(...d);
    if (len < 1e-6) return [];
    const dir = d.map((v) => v / len);
    const out = [];
    for (const c of this.active()) {
      if (c.opaque && rayBox(a, dir, c.min, c.max) < len) out.push(c);
    }
    return out;
  }

  lineOfSight(a, b) {
    return this.occluders(a, b).length === 0;
  }
}
