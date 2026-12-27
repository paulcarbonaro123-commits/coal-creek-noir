// Helpers for writing level data. Plain data in, plain data out.

export const SURFACES = ['asphalt', 'dirt', 'fresh_snow', 'concrete', 'metal', 'gravel', 'tile', 'metal_grating'];

/** Collects axis-aligned solids. opaque: blocks sight and muffles sound. */
export function solids() {
  const list = [];
  const add = (id, x0, y0, z0, x1, y1, z1, opts = {}) => {
    const c = {
      id,
      min: [Math.min(x0, x1), Math.min(y0, y1), Math.min(z0, z1)],
      max: [Math.max(x0, x1), Math.max(y0, y1), Math.max(z0, z1)],
      opaque: true, surface: 'concrete', kind: 'wall', ...opts,
    };
    list.push(c);
    return c;
  };
  const fence = (id, x0, z0, x1, z1, h, opts = {}) => {
    const alongX = Math.abs(x1 - x0) > Math.abs(z1 - z0);
    const t = 0.05;
    return add(id, alongX ? x0 : x0 - t, 0, alongX ? z0 - t : z0, alongX ? x1 : x1 + t, h, alongX ? z1 + t : z1, { kind: 'chainlink', opaque: false, surface: 'metal', ...opts });
  };
  /** Stair run climbing from (x0,z0) toward dir, each step solid down to `base`. */
  const stairs = (id, { x0, x1, z0, z1, from, to, count, axis, base }, opts = {}) => {
    const run = (axis === 'x' ? x1 - x0 : z1 - z0) / count;
    for (let i = 0; i < count; i++) {
      const top = from + ((to - from) * (i + 1)) / count;
      if (axis === 'x') add(`${id}_${i}`, x0 + run * i, base, z0, x0 + run * (i + 1), top, z1, { kind: 'stair', ...opts });
      else add(`${id}_${i}`, x0, base, z0 + run * i, x1, top, z0 + run * (i + 1), { kind: 'stair', ...opts });
    }
  };
  return { list, add, fence, stairs };
}

/** Irregular snow patches clipped to the ground they lie on. seeds: { x, z, rx, rz, on }. */
export function snowPatches(ground, seeds) {
  return seeds.map((seed, index) => {
    const g = ground.find((k) => k.id === seed.on);
    const points = [];
    for (let i = 0; i < 24; i++) {
      const a = (i / 24) * Math.PI * 2;
      // Low harmonics only: a melted edge, no spikes.
      const wobble = 0.8 + 0.13 * Math.sin(a * 2 + index * 1.9) + 0.07 * Math.sin(a * 3 + index * 2.7);
      points.push([
        Math.min(g.x1, Math.max(g.x0, seed.x + Math.cos(a) * seed.rx * wobble)),
        Math.min(g.z1, Math.max(g.z0, seed.z + Math.sin(a) * seed.rz * wobble)),
      ]);
    }
    return { id: `snow_${index}`, on: seed.on, y: g.y, points, center: [seed.x, seed.z] };
  });
}
