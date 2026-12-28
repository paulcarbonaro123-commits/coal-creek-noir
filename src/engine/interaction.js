// Finds what is under the crosshair and within arm's reach. Pure.
import { rayBox } from './collision.js';

export const REACH = 2.1;

/**
 * items: [{ id, min, max, enabled?(), reach?, through?: [colliderId] }]
 * `through` lists colliders the prop is attached to, which must not hide it.
 */
export function pickTarget(items, origin, dir, world) {
  let best = null;
  let bestT = Infinity;
  for (const item of items) {
    if (item.enabled && !item.enabled()) continue;
    const t = rayBox(origin, dir, item.min, item.max);
    if (t > (item.reach ?? REACH) || t >= bestT) continue;
    const through = item.through ?? [];
    const wall = world.raycast(origin, dir, t, (c) => !through.includes(c.id) && c.opaque);
    if (wall && wall.distance < t - 0.02) continue;
    best = item;
    bestT = t;
  }
  return best;
}
