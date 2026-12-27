// What the lookout can see, and how the lookout finds the way around. Pure.

export const VISION = {
  range: 15,
  halfAngle: Math.PI * 0.3,
  crouchFactor: 0.5,
  peripheral: 1.6, // notices anyone this close, whichever way they face
};

/** Visibility 0..1 of the player's own body: stance, light and cover. */
export function playerVisibility({ crouched, light, inDumpster }) {
  if (inDumpster && crouched) return 0;
  const lit = 0.45 + 0.55 * Math.min(1, Math.max(0, light));
  return lit * (crouched ? VISION.crouchFactor : 1);
}

/**
 * Rate (per second) at which the lookout becomes certain. 0 means unseen.
 * `facing` is a yaw where 0 looks toward +z.
 */
export function sightRate({ from, facing, to, visibility, clear }) {
  if (!clear || visibility <= 0) return 0;
  const dx = to[0] - from[0];
  const dz = to[2] - from[2];
  const dist = Math.hypot(dx, dz);
  const range = VISION.range * visibility;
  if (dist > range) return 0;
  if (dist > VISION.peripheral) {
    let delta = Math.atan2(dx, dz) - facing;
    delta = Math.atan2(Math.sin(delta), Math.cos(delta));
    if (Math.abs(delta) > VISION.halfAngle) return 0;
  }
  return 0.5 + 2.6 * (1 - dist / range);
}

export function nearestNode(nodes, x, z) {
  let best = null;
  let bestD = Infinity;
  for (const [id, n] of Object.entries(nodes)) {
    const d = Math.hypot(n.x - x, n.z - z);
    if (d < bestD) {
      bestD = d;
      best = id;
    }
  }
  return best;
}

/** Breadth-first path of node ids, inclusive of both ends. */
export function findPath(graph, start, goal) {
  const previous = new Map([[start, null]]);
  const queue = [start];
  while (queue.length) {
    const id = queue.shift();
    if (id === goal) break;
    for (const [a, b] of graph.edges) {
      const next = a === id ? b : b === id ? a : null;
      if (next && !previous.has(next)) {
        previous.set(next, id);
        queue.push(next);
      }
    }
  }
  if (!previous.has(goal)) return [];
  const path = [];
  for (let id = goal; id; id = previous.get(id)) path.unshift(id);
  return path;
}
