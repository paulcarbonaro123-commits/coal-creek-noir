// Axis-aligned collision world. Pure: no Three.js, no DOM.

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
      if (x + radius <= c.min[0] || x - radius >= c.max[0]) continue;
      if (z + radius <= c.min[2] || z - radius >= c.max[2]) continue;
      return c;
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

  /** Move with per-axis sliding, sub-stepped so nothing tunnels. Mutates and returns `pos`. */
  slide(pos, dx, dz, radius, height, step = 0.45) {
    const steps = Math.max(1, Math.ceil(Math.hypot(dx, dz) / 0.08));
    let hitX = false;
    let hitZ = false;
    let touched = null;
    const free = (x, z) => {
      const c = this.blocked(x, pos.y, z, radius, height, step);
      if (c) touched = c;
      return !c;
    };
    for (let i = 0; i < steps; i++) {
      if (free(pos.x + dx / steps, pos.z)) pos.x += dx / steps;
      else hitX = true;
      if (free(pos.x, pos.z + dz / steps)) pos.z += dz / steps;
      else hitZ = true;
    }
    return { hitX, hitZ, touched };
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
