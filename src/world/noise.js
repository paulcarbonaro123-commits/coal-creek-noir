// Acoustic propagation for AI hearing. Pure.
// A noise has a radius: how far it carries in open air. Walls eat into that.

export const NOISE = {
  latch_rattle: 15,
  breaker_clunk: 34, // has to reach the burn barrel through a whole building
  hatch_creak: 11,
  dumpster_clang: 7,
  ladder_rung: 5,
  pipe_grip: 5,
  pipe_slip: 8,
  land_hard: 9,
  tape_deck: 4,
  gun_impact_metal: 20,
  generator_start: 46,
  cart_squeak: 9,
  ladder_drop: 26,
  arc_pulse: 12,
  lift: 9,
  boot_wall: 14,
  boot_door: 30, // splinters carry
  slam: 16,
  steam_wrong: 26, // the length of the tunnel
  phone: 3,
};

// Radius of one footstep, by surface, at walking pace.
export const STEP_NOISE = {
  asphalt: 4.2,
  concrete: 4.2,
  dirt: 3.2,
  fresh_snow: 5.2, // dry snow crunches
  metal: 8,
  metal_grating: 7,
  tile: 6, // hard floor, big room
  gravel: 5.6,
};

export const GAIT_NOISE = { crouch: 0.3, walk: 1, sprint: 2 };

/** How much of the sound survives each wall it passes through. */
export const WALL_TRANSMISSION = 0.45;

/**
 * Loudness from 0 (inaudible) to 1 (at the ear).
 * `occluderCount` is the number of opaque solids between source and listener.
 */
export function audibility(radius, distance, occluderCount = 0) {
  const effective = radius * WALL_TRANSMISSION ** Math.min(occluderCount, 4);
  if (effective <= 0 || distance >= effective) return 0;
  return 1 - distance / effective;
}

export function hear(world, noise, listener) {
  const d = Math.hypot(...noise.pos.map((v, i) => v - listener[i]));
  if (d >= noise.radius) return 0;
  return audibility(noise.radius, d, world.occluders(noise.pos, listener).length);
}

export function footstepRadius(surface, gait) {
  return (STEP_NOISE[surface] ?? STEP_NOISE.asphalt) * GAIT_NOISE[gait];
}
