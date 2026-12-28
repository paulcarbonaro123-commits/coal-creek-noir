// Level 2: Coal Creek Bus Depot and the railyard behind it. Meters: +x east, +z south, +y up.
// Forecourt to the south, terminal in the middle, platform on its north side, then tracks.
import { parkSedan, snowPatches, solids, standpipe } from './build.js';

const FLOOR = 0.15;
const H = 4.6;

export const DEPOT_GROUND = [
  { id: 'forecourt', x0: -32, x1: 32, z0: 10, z1: 24, y: 0, surface: 'asphalt' },
  { id: 'forecourt_w', x0: -32, x1: -16, z0: 8, z1: 10, y: 0, surface: 'asphalt' },
  { id: 'forecourt_e', x0: 16, x1: 32, z0: 8, z1: 10, y: 0, surface: 'asphalt' },
  { id: 'front_walk', x0: -16, x1: 16, z0: 8, z1: 10, y: FLOOR, surface: 'concrete' },
  { id: 'hall', x0: -14, x1: 14, z0: -8, z1: 8, y: FLOOR, surface: 'tile' },
  { id: 'platform', x0: -20, x1: 20, z0: -13, z1: -8, y: FLOOR, surface: 'concrete' },
  { id: 'bus_lane', x0: -32, x1: -14, z0: -13, z1: 8, y: 0, surface: 'asphalt' },
  // The yard goes around the hole under the school: there is a room down there nobody drew.
  { id: 'service_yard', x0: 14, x1: 32, z0: -13, z1: 4.15, y: 0, surface: 'dirt' },
  { id: 'service_yard_w', x0: 14, x1: 24.65, z0: 4.15, z1: 8, y: 0, surface: 'dirt' },
  { id: 'service_yard_e', x0: 30.85, x1: 32, z0: 4.15, z1: 8, y: 0, surface: 'dirt' },
  { id: 'service_yard_s', x0: 24.65, x1: 30.85, z0: 7.55, z1: 8, y: 0, surface: 'dirt' },
  { id: 'annex_floor', x0: 17, x1: 24.35, z0: -5, z1: 4, y: FLOOR, surface: 'tile' },
  { id: 'film_floor', x0: 17, x1: 24.5, z0: 4, z1: 7.5, y: FLOOR, surface: 'tile' },
  { id: 'boiler_floor', x0: 24.35, x1: 30.85, z0: -4.85, z1: 4.02, y: FLOOR, surface: 'concrete' },
  { id: 'evidence_floor', x0: 24.65, x1: 30.85, z0: 4.15, z1: 7.55, y: -1.2, surface: 'concrete' },
  { id: 'shed_floor', x0: 20, x1: 26, z0: -32, z1: -26, y: 0.02, surface: 'concrete' },
  { id: 'railyard', x0: -32, x1: 32, z0: -36, z1: -13, y: 0, surface: 'gravel' },
  { id: 'dirt_road', x0: 32, x1: 44, z0: -13, z1: -5, y: 0, surface: 'dirt' },
];

export const DEPOT_SNOW = snowPatches(DEPOT_GROUND, [
  { x: -26, z: 21, rx: 5, rz: 2.4, on: 'forecourt' },
  { x: -3, z: 21.6, rx: 7, rz: 2, on: 'forecourt' },
  { x: 25, z: 20, rx: 6, rz: 3.4, on: 'forecourt' },
  { x: -10.5, z: 9.2, rx: 4.6, rz: 0.8, on: 'front_walk' },
  { x: 10, z: 9.3, rx: 5, rz: 0.7, on: 'front_walk' },
  { x: -16.4, z: 1, rx: 1.8, rz: 5, on: 'bus_lane' },
  { x: -29.6, z: -6, rx: 2, rz: 5.5, on: 'bus_lane' },
  { x: 15.3, z: 1, rx: 1, rz: 2.8, on: 'service_yard' },
  { x: 24, z: -6.9, rx: 4.6, rz: 1.5, on: 'service_yard' },
  { x: 16, z: -12.2, rx: 3.6, rz: 0.8, on: 'platform' },
  { x: -17.4, z: -9.4, rx: 2.4, rz: 1.2, on: 'platform' },
  { x: -11, z: -19.2, rx: 7, rz: 1.1, on: 'railyard' },
  { x: 14, z: -19.6, rx: 5, rz: 1.5, on: 'railyard' },
  { x: 16.6, z: -26, rx: 3, rz: 3, on: 'railyard' },
  { x: -1, z: -26, rx: 7, rz: 1.8, on: 'railyard' },
  { x: -24, z: -25.4, rx: 4.6, rz: 2, on: 'railyard' },
  { x: 8, z: -33.6, rx: 8, rz: 1.8, on: 'railyard' },
  { x: 29, z: -22, rx: 2.4, rz: 6, on: 'railyard' },
]);

export const FLEET_ROUTE = '4417';

export const DEPOT = {
  floor: FLOOR,
  height: H,
  jess: { x: -11.2, y: 0, z: 15.1, yaw: -Math.PI * 0.62 },
  sedan: { x: -13.2, z: 16.6 },
  locals: { x: 9, y: FLOOR, z: -9.7 },
  board: { x: 2.4, y: 2.75, z: -8.06, w: 3.4, h: 1.05 },
  gate: { x: 4.15, z0: 3, z1: 4.4, h: 2.45 },
  keypad: { x: 3.93, y: 1.5, z: 2.45 },
  release: { x: 4.42, y: 1.45, z: 2.5 },
  transom: { z0: -5.2, z1: -3.6, y0: 2.1, y1: 3.95 },
  cart: { x: -2.2, z: -4.7, w: 1.5, d: 0.86, h: 0.75 },
  locker: { x: 12.9, y: FLOOR, z: 5.6 },
  bench: { x: 11.6, y: FLOOR + 0.92, z: 7.25 },
  generator: { x: 23.4, y: 0, z: -29.7 },
  valve: { x: 24.62, y: 0.82, z: -27.35 },
  starter: { x: 22.8, y: 0.95, z: -28.98 },
  barrel: { x: 9.6, y: 0, z: -19.7 },
  boxcar: { x: -2, z: -22, floor: 1.23 },
  manifest: { x: 1.9, y: 1.23, z: -22.5 },
  exit: { x: 31.8, z0: -11, z1: -7 },
  shed: { x0: 20, x1: 26, z0: -32, z1: -26, h: 2.8 },
  junction: { x: -5.86, y: 2.1, z: -12.45 },
  roof: H + 0.3,
  balcony: { x0: -32, x1: -30.5, z0: 7.9, z1: 13, y: 3.9 }, // fire escape on the warehouse
};

/**
 * The end of Steam Tunnel B: a lobby, a closet, a boiler room and what is behind it. It was the school's
 * before it was the city's, and nobody has told the mascot.
 */
export const ANNEX = {
  floor: FLOOR,
  x0: 17, x1: 31, z0: -5, z1: 7.7, h: 3.4,
  door: [20.2, 21.6], side: [-2.2, -1.2], boilerDoor: [0.6, 1.8], closet: [18.4, 19.6], panel: [28.2, 29.3],
  cinder: { x: 23.3, z: -3.6 }, trophies: { x0: 23.75, z0: -2.6, z1: -0.5 }, gym: 23.25,
  mercer: { x: 21.4, z: 2.2, yaw: Math.PI },
  harlan: { x: 22.9, z: -1.6, yaw: Math.PI / 2 },
  harlanExit: [[18.2, -1.7], [16.2, -1.7], [15.5, -0.4], [15.5, 11], [14.9, 21.5]],
  boiler: { x0: 25.3, x1: 28.7, z0: -4.4, z1: -2.4, h: 2.3 },
  risers: [25.35, 26.15, 26.95], riserZ: 3.82, dripOrder: [1, 2, 0], gauge: [27.6, 1.7, 3.97], note: [24.52, 1.6, 2.7],
  table: { x0: 25.1, x1: 26.7, z0: 6.45, z1: 7.25, y: -0.46 },
};
/** Behind the lobby: the AV closet, and the Film Club's darkroom off it. The key is in a film can. */
export const FILM_CLUB = {
  door: [20.95, 22.05],
  cart: { x: 21.55, z: 7.02, w: 0.92, d: 0.58, h: 0.98 },
  shelf: { x0: 22.52, x1: 22.9, z0: 5.45, z1: 7 }, can: { z: 6.1 },
  wall: { x: 20.325, z0: 4.95, z1: 5.95 }, // where the darkroom door is
  room: { x0: 17.3, x1: 20.25, z0: 4.3, z1: 7.4 },
  enlarger: { x: 17.75, z: 4.6 }, line: { x: 18.7, y: 2.02, z: 7.2 }, prints: { z: 5.75 }, calendar: { z: 6.75 },
  slip: { x: 22.72, z: 3.6 }, // what comes under the gym doors
};
/** The old gym lockers. `hutch` is whose door will not shut. */
export const LOCKERS = { x0: 17.32, x1: 17.72, z0: -0.95, z1: 1.15, w: 0.35, h: 1.8, hutch: 2 };
/** The side of the boiler room that Walt would rather you didn't look at. */
export const WALT = {
  person: { x: 29.3, z: -0.75, yaw: -1.1 },
  cot: { x0: 29.95, x1: 30.68, z0: -3.3, z1: -1.4 }, jars: { x0: 30.38, x1: 30.7, z0: -0.5, z1: 1.15 },
  still: { x0: 29.85, x1: 30.65, z0: 1.4, z1: 2.4 }, chart: [30.05, 1.68, 3.96],
};
export const CRUISER = { x: 26.2, z: 19.6 };
export const HALVORSEN = { x: 25.3, y: 0, z: 18.3, yaw: Math.PI };

/** O'Connell had it brought round. */
export const DEPOT_CAR = { x: -27.4, y: 0, z: 22.2, yaw: Math.PI };

export const DEPOT_PIPES = [
  standpipe('terminal_pipe', { at: [-13.1, FLOOR, 8], n: [0, 1], height: 5.4, ledge: [-13.1, H + 0.3, 7.1] }),
  standpipe('warehouse_pipe', { at: [-32, 0, 7.2], n: [1, 0], height: 4.6, ledge: [-31.4, 3.9, 8.5] }),
];

const { list, add, fence } = solids();
const P = DEPOT;

// Edges of the map.
add('warehouse_w', -34, 0, -36, -32, 7, 24, { kind: 'brickwall' });
add('retaining_n', -34, 0, -37, 34, 3, -36, { kind: 'slab' });
fence('fence_s', -32, 24, 32, 24, 2.6);
fence('fence_e_n', 32, -36, 32, P.exit.z0, 2.8, { barbed: true });
fence('fence_e_s', 32, P.exit.z1, 32, 24, 2.8, { barbed: true });
add('road_gate', 31.95, 0, P.exit.z0, 32.05, 2.6, P.exit.z1, { kind: 'chainlink', opaque: false, surface: 'metal' });
fence('road_n', 32, -13, 44, -13, 2.4);
fence('road_s', 32, -5, 44, -5, 2.4);
add('road_end', 44, 0, -13, 44.2, 3, -5, { kind: 'invisible' });

// Terminal shell. `skin` is [surface on the low side, surface on the high side] of the thin axis.
const wall = (id, x0, y0, z0, x1, y1, z1, skin) => add(id, x0, y0, z0, x1, y1, z1, { kind: 'skinned', skin });
const south = ['tile_wall', 'brick_tan'];
const north = ['brick_tan', 'tile_wall'];
wall('t_south_w', -14, 0, 7.7, -1.5, H, 8, south);
wall('t_south_e', 1.5, 0, 7.7, 14, H, 8, south);
wall('t_south_top', -1.5, 2.6, 7.7, 1.5, H, 8, south);
add('front_leaf', 0.1, FLOOR, 7.78, 1.5, 2.6, 7.92, { kind: 'leaf' });
wall('t_north_w', -14, 0, -8, -8.5, H, -7.7, north);
wall('t_north_e', -6.5, 0, -8, 14, H, -7.7, north);
wall('t_north_top', -8.5, 2.6, -8, -6.5, H, -7.7, north);
wall('t_west', -14, 0, -7.7, -13.7, H, 7.7, ['brick_tan', 'tile_wall']);
wall('t_east', 13.7, 0, -7.7, 14, H, 7.7, ['plaster', 'brick_tan']);
const part = ['tile_wall', 'plaster'];
const T = P.transom;
wall('part_n', 4, 0, -7.7, 4.3, H, T.z0, part);
wall('part_sill', 4, 0, T.z0, 4.3, T.y0, T.z1, part);
wall('part_over', 4, T.y1, T.z0, 4.3, H, T.z1, part);
wall('part_mid', 4, 0, T.z1, 4.3, H, P.gate.z0, part);
wall('part_gate_top', 4, P.gate.h + 0.1, P.gate.z0, 4.3, H, P.gate.z1, part);
wall('part_s', 4, 0, P.gate.z1, 4.3, H, 7.7, part);
add('evidence_gate', 4.08, FLOOR, P.gate.z0, 4.22, P.gate.h + 0.1, P.gate.z1, { kind: 'maggate', opaque: false, surface: 'metal' });
wall('inner_w', 4.3, 0, 0, 10, H, 0.3, ['plaster', 'plaster']);
wall('inner_e', 11.3, 0, 0, 13.7, H, 0.3, ['plaster', 'plaster']);
wall('inner_top', 10, 2.5, 0, 11.3, H, 0.3, ['plaster', 'plaster']);
add('terminal_ceiling', -14, H, -8, 14, H + 0.3, 8, { kind: 'ceiling' });

// Waiting hall.
for (const [i, [x, z]] of [[-9, -3], [-3, -3], [-9, 3.4], [-3, 3.4]].entries()) add(`column_${i}`, x - 0.24, FLOOR, z - 0.24, x + 0.24, H, z + 0.24, { kind: 'column' });
for (const [i, [x, z]] of [[-5.6, -0.4], [-5.6, 4.6], [-11.8, -0.4]].entries()) add(`bench_${i}`, x - 1.5, FLOOR, z - 0.5, x + 1.5, FLOOR + 0.45, z + 0.5, { kind: 'bench', opaque: false });
add('newsstand', -13.7, FLOOR, 3, -12.3, FLOOR + 1.05, 6.4, { kind: 'counter' });
add('vending', -13.7, FLOOR, -4.4, -12.9, FLOOR + 1.9, -3.3, { kind: 'vending', surface: 'metal' });
add('cart', P.cart.x - P.cart.w / 2, FLOOR, P.cart.z - P.cart.d / 2, P.cart.x + P.cart.w / 2, FLOOR + P.cart.h, P.cart.z + P.cart.d / 2, { kind: 'cart', opaque: false, surface: 'metal', dynamic: true });

// Baggage cage and dispatcher's office.
add('luggage_a', 5, FLOOR, -7.4, 7.4, FLOOR + 1.3, -6.6, { kind: 'luggage' });
add('luggage_b', 12.4, FLOOR, -5, 13.6, FLOOR + 1.6, -1.4, { kind: 'luggage' });
add('dispatch_desk', 6.6, FLOOR, 5.2, 9.2, FLOOR + 0.8, 6.4, { kind: 'desk' });
add('lockers', 12.6, FLOOR, 4.6, 13.7, FLOOR + 1.95, 6.6, { kind: 'locker', surface: 'metal' });
add('ballast_bench', 10.6, FLOOR, 7, 12.6, FLOOR + 0.9, 7.7, { kind: 'counter' });

// Platform.
for (let i = 0; i < 7; i++) add(`canopy_post_${i}`, -18.1 + i * 6, FLOOR, -12.7, -17.9 + i * 6, 3.6, -12.5, { kind: 'canopy_post', opaque: false, surface: 'metal' });
add('canopy', -20, 3.6, -13.4, 20, 3.78, -8, { kind: 'canopy' });
add('platform_bench', 11.4, FLOOR, -9.1, 14.2, FLOOR + 0.45, -8.4, { kind: 'bench', opaque: false });
add('trunk_stack', -1.4, FLOOR, -9.3, 0.4, FLOOR + 1.1, -8.3, { kind: 'luggage' });
add('local_earl', P.locals.x - 0.95, 0, P.locals.z - 0.25, P.locals.x - 0.45, 1.95, P.locals.z + 0.25, { kind: 'npc', opaque: false });
add('local_gus', P.locals.x + 0.45, 0, P.locals.z - 0.25, P.locals.x + 0.95, 1.95, P.locals.z + 0.25, { kind: 'npc', opaque: false });

// Forecourt.
add('jess_car', P.sedan.x - 2.3, 0, P.sedan.z - 0.92, P.sedan.x + 2.3, 1.15, P.sedan.z + 0.92, { kind: 'car', surface: 'metal' });
add('jess', P.jess.x - 0.25, 0, P.jess.z - 0.25, P.jess.x + 0.25, 1.75, P.jess.z + 0.25, { kind: 'npc', opaque: false });
add('van_a', 8.4, 0, 15.1, 13.6, 2.1, 17.1, { kind: 'car', surface: 'metal' });
add('van_b', 16.4, 0, 15.5, 21.6, 2.1, 17.5, { kind: 'car', surface: 'metal' });
add('crate_front', 28.2, 0, 13, 29.2, 0.6, 14, { kind: 'crate' });
parkSedan(add, DEPOT_CAR);

// Terminal roof: a parapet worth stepping over on purpose, and the fan housing.
const roof = P.roof;
for (const [id, x0, z0, x1, z1] of [['s', -14, 7.7, 14, 8], ['n', -14, -8, 14, -7.7], ['w', -14, -7.7, -13.7, 7.7], ['e', 13.7, -7.7, 14, 7.7]]) add(`parapet_${id}`, x0, roof, z0, x1, roof + 0.45, z1, { kind: 'invisible' });
add('roof_unit', 7.6, roof, -4, 9.6, roof + 0.85, -2.6, { kind: 'steelwall', surface: 'metal' });
add('roof_unit_b', -6.4, roof, 0.6, -5, roof + 1.2, 2, { kind: 'steelwall', surface: 'metal' });

// Warehouse fire escape.
const E = P.balcony;
const iron = { opaque: false, surface: 'metal_grating' };
add('balcony', E.x0, E.y - 0.1, E.z0, E.x1, E.y, E.z1, { kind: 'grate', ...iron });
add('balcony_rail_e', E.x1 - 0.05, E.y, E.z0, E.x1, E.y + 1, E.z1, { kind: 'rail', ...iron });
add('balcony_rail_n', E.x0, E.y, E.z1 - 0.05, E.x1, E.y + 1, E.z1, { kind: 'rail', ...iron });
add('coach', -29, 0, -9, -26.4, 3.1, 2, { kind: 'car', surface: 'metal' });

// Railyard.
add('boxcar_a', -19.6, 0, -23.45, -8.4, 3.95, -20.55, { kind: 'boxcar', surface: 'metal' });
const X = P.boxcar;
add('boxcar_b_floor', X.x - 5.5, 0, X.z - 1.38, X.x + 5.5, X.floor, X.z + 1.38, { kind: 'boxcar', surface: 'metal_grating' });
add('boxcar_b_n', X.x - 5.5, X.floor, X.z - 1.38, X.x + 5.5, 3.95, X.z - 1.28, { kind: 'boxcar', surface: 'metal' });
add('boxcar_b_s1', X.x - 5.5, X.floor, X.z + 1.28, X.x - 1.25, 3.95, X.z + 1.38, { kind: 'boxcar', surface: 'metal' });
add('boxcar_b_s2', X.x + 1.25, X.floor, X.z + 1.28, X.x + 5.5, 3.95, X.z + 1.38, { kind: 'boxcar', surface: 'metal' });
add('boxcar_b_w', X.x - 5.5, X.floor, X.z - 1.28, X.x - 5.4, 3.95, X.z + 1.28, { kind: 'boxcar', surface: 'metal' });
add('boxcar_b_e', X.x + 5.4, X.floor, X.z - 1.28, X.x + 5.5, 3.95, X.z + 1.28, { kind: 'boxcar', surface: 'metal' });
add('boxcar_b_roof', X.x - 5.5, 3.85, X.z - 1.38, X.x + 5.5, 3.95, X.z + 1.38, { kind: 'boxcar', surface: 'metal' });
add('boxcar_step', -2.6, 0, -20.5, -1.4, 0.62, -19.8, { kind: 'crate' });
add('manifest_crate', P.manifest.x - 0.45, X.floor, P.manifest.z - 0.4, P.manifest.x + 0.45, X.floor + 0.75, P.manifest.z + 0.4, { kind: 'crate' });
add('decoy_crate_a', -6.6, X.floor, -23.1, -5.7, X.floor + 0.8, -22.2, { kind: 'crate' });
add('decoy_crate_b', -5.2, X.floor, -21.8, -4.5, X.floor + 0.7, -21.1, { kind: 'crate' });
add('boxcar_c', -27.6, 0, -31.45, -16.4, 3.95, -28.55, { kind: 'boxcar', surface: 'metal' });
add('boxcar_d', -13.6, 0, -31.45, -2.4, 3.95, -28.55, { kind: 'boxcar', surface: 'metal' });
add('ties_a', 11.4, 0, -25, 14, 0.95, -23.4, { kind: 'ties' });
add('ties_b', 4.6, 0, -31, 7.2, 1.15, -29.5, { kind: 'ties' });
add('barrel', P.barrel.x - 0.34, 0, P.barrel.z - 0.34, P.barrel.x + 0.34, 0.95, P.barrel.z + 0.34, { kind: 'barrel', surface: 'metal' });
add('signal_box', 18.4, 0, -16, 19.4, 1.9, -15.2, { kind: 'cabinet', surface: 'metal' });
add('crate_nw', -29.6, 0, -34.4, -28.6, 0.6, -33.4, { kind: 'crate' });
for (const [i, [x, z]] of [[19, -14.2], [-6.6, -25.6]].entries()) add(`mast_${i}`, x - 0.15, 0, z - 0.15, x + 0.15, 8, z + 0.15, { kind: 'mast', opaque: false, surface: 'metal' });

// Generator shed.
const S = P.shed;
add('shed_n', S.x0, 0, S.z0, S.x1, S.h, S.z0 + 0.15, { kind: 'corrugated', surface: 'metal' });
add('shed_s', S.x0, 0, S.z1 - 0.15, S.x1, S.h, S.z1, { kind: 'corrugated', surface: 'metal' });
add('shed_e', S.x1 - 0.15, 0, S.z0, S.x1, S.h, S.z1, { kind: 'corrugated', surface: 'metal' });
add('shed_w1', S.x0, 0, S.z0, S.x0 + 0.15, S.h, -29.7, { kind: 'corrugated', surface: 'metal' });
add('shed_w2', S.x0, 0, -28.2, S.x0 + 0.15, S.h, S.z1, { kind: 'corrugated', surface: 'metal' });
add('shed_w_top', S.x0, 2.2, -29.7, S.x0 + 0.15, S.h, -28.2, { kind: 'corrugated', surface: 'metal' });
add('shed_roof', S.x0, S.h, S.z0, S.x1, S.h + 0.1, S.z1, { kind: 'invisible' });
add('generator', 22.2, 0, -30.4, 24.6, 1.25, -29, { kind: 'generator', surface: 'metal' });
add('fuel_tank', 24.7, 0, -28.3, 25.7, 1.5, -26.4, { kind: 'tank', surface: 'metal' });

// The school's end of the tunnel.
const A = ANNEX;
const AH = A.h;
const lobby = ['brick_dark', 'plaster'];
const inner = ['plaster', 'plaster'];
const deep = -1.5;
wall('ann_n_w', A.x0, 0, A.z0, A.door[0], AH, A.z0 + 0.3, lobby);
wall('ann_n_e', A.door[1], 0, A.z0, A.x1, AH, A.z0 + 0.3, lobby);
wall('ann_n_top', A.door[0], 2.5, A.z0, A.door[1], AH, A.z0 + 0.3, lobby);
wall('ann_w_n', A.x0, 0, A.z0 + 0.3, A.x0 + 0.3, AH, A.side[0], lobby);
wall('ann_w_s', A.x0, 0, A.side[1], A.x0 + 0.3, AH, A.z1 - 0.3, lobby);
wall('ann_w_top', A.x0, 2.4, A.side[0], A.x0 + 0.3, AH, A.side[1], lobby);
wall('ann_e', A.x1 - 0.3, deep, A.z0 + 0.3, A.x1, AH, A.z1 - 0.3, ['plaster', 'brick_dark']);
wall('ann_s', A.x0, deep, A.z1 - 0.3, A.x1, AH, A.z1, ['plaster', 'brick_dark']);
wall('ann_mid_n', 24.2, 0, A.z0 + 0.3, 24.5, AH, A.boilerDoor[0], inner);
wall('ann_mid_s', 24.2, 0, A.boilerDoor[1], 24.5, AH, 4, inner);
wall('ann_mid_top', 24.2, 2.4, A.boilerDoor[0], 24.5, AH, A.boilerDoor[1], inner);
const C = FILM_CLUB;
wall('ann_gym_w', A.x0 + 0.3, 0, 4, C.door[0], AH, 4.3, inner);
wall('ann_gym_e', C.door[1], 0, 4, 24.5, AH, 4.3, inner);
wall('ann_gym_top', C.door[0], 2.4, 4, C.door[1], AH, 4.3, inner);
wall('film_e', 22.9, 0, 4.3, 23.05, AH, 7.4, inner);
wall('film_mid_n', 20.25, 0, 4.3, 20.4, AH, C.wall.z0, inner);
wall('film_mid_s', 20.25, 0, C.wall.z1, 20.4, AH, 7.4, inner);
wall('film_mid_top', 20.25, 2.3, C.wall.z0, 20.4, AH, C.wall.z1, inner);
add('darkroom_door', 20.29, FLOOR, C.wall.z0, 20.36, 2.3, C.wall.z1, { kind: 'leaf' });
add('av_cart', C.cart.x - C.cart.w / 2, FLOOR, C.cart.z - C.cart.d / 2, C.cart.x + C.cart.w / 2, FLOOR + 1.55, C.cart.z + C.cart.d / 2, { kind: 'avcart', surface: 'metal' });
add('film_shelf', C.shelf.x0, FLOOR, C.shelf.z0, C.shelf.x1, FLOOR + 1.9, C.shelf.z1, { kind: 'filmshelf' });
add('dark_counter', C.room.x0, FLOOR, 4.3, C.room.x1 - 0.4, FLOOR + 0.92, 4.86, { kind: 'counter' });
add('gym_lockers', LOCKERS.x0 - 0.02, FLOOR, LOCKERS.z0, LOCKERS.x1, FLOOR + LOCKERS.h, LOCKERS.z1, { kind: 'gymlockers', surface: 'metal' });
const W = WALT;
add('kowalczyk', W.person.x - 0.27, FLOOR, W.person.z - 0.27, W.person.x + 0.27, 1.95, W.person.z + 0.27, { kind: 'npc', opaque: false });
add('walt_cot', W.cot.x0, FLOOR, W.cot.z0, W.cot.x1, FLOOR + 0.5, W.cot.z1, { kind: 'cot', opaque: false });
add('walt_jars', W.jars.x0, FLOOR, W.jars.z0, W.jars.x1, FLOOR + 1.9, W.jars.z1, { kind: 'jarshelf' });
add('walt_still', W.still.x0, FLOOR, W.still.z0, W.still.x1, FLOOR + 1.25, W.still.z1, { kind: 'still' });
wall('ann_riser_w', 24.5, deep, 4, A.panel[0], AH, 4.3, inner);
wall('ann_riser_e', A.panel[1], deep, 4, A.x1 - 0.3, AH, 4.3, inner);
wall('ann_riser_top', A.panel[0], 2.3, 4, A.panel[1], AH, 4.3, inner);
add('ann_riser_sill', A.panel[0], deep, 4, A.panel[1], FLOOR, 4.3, { kind: 'stair' });
wall('ann_under_w', 24.5, deep, 4.3, 24.8, AH, A.z1 - 0.3, inner);
add('riser_panel', A.panel[0], FLOOR, 4.04, A.panel[1], 2.3, 4.16, { kind: 'panel', surface: 'metal' });
wall('closet_w', A.x0 + 0.3, 0, 1.2, A.closet[0], AH, 1.35, inner);
wall('closet_e', A.closet[1], 0, 1.2, 20.6, AH, 1.35, inner);
wall('closet_top', A.closet[0], 2.2, 1.2, A.closet[1], AH, 1.35, inner);
wall('closet_side', 20.6, 0, 1.2, 20.75, AH, 4, inner);
add('boiler_crates', A.closet[0], FLOOR, 0.72, A.closet[1], 2.2, 1.34, { kind: 'stacked', breakable: 'crates' });
add('annex_ceiling', A.x0, AH, A.z0, A.x1, AH + 0.3, A.z1, { kind: 'ceiling' });
add('cinder', A.cinder.x - 0.42, FLOOR, A.cinder.z - 0.4, A.cinder.x + 0.42, FLOOR + 1.9, A.cinder.z + 0.4, { kind: 'mascot', opaque: false });
add('trophy_case', A.trophies.x0, FLOOR, A.trophies.z0, 24.2, FLOOR + 1.95, A.trophies.z1, { kind: 'trophies' });
add('mercer', A.mercer.x - 0.25, FLOOR, A.mercer.z - 0.25, A.mercer.x + 0.25, 1.95, A.mercer.z + 0.25, { kind: 'npc', opaque: false });
add('boiler', A.boiler.x0, FLOOR, A.boiler.z0, A.boiler.x1, A.boiler.h, A.boiler.z1, { kind: 'boiler', surface: 'metal' });
add('coal_bin', 29.4, FLOOR, -4.7, 30.7, 0.95, -3.4, { kind: 'coalbin' });
add('closet_shelf', A.x0 + 0.3, FLOOR, 3.3, 19.4, FLOOR + 0.9, 3.95, { kind: 'counter' });
for (let i = 0; i < 4; i++) add(`evidence_stair_${i}`, A.panel[0], deep, 4.3 + i * 0.36, A.panel[1], FLOOR - 0.27 * (i + 1), 4.66 + i * 0.36, { kind: 'stair' });
add('evidence_table', A.table.x0, -1.2, A.table.z0, A.table.x1, A.table.y, A.table.z1, { kind: 'evtable' });
add('cruiser', CRUISER.x - 2.3, 0, CRUISER.z - 0.92, CRUISER.x + 2.3, 1.2, CRUISER.z + 0.92, { kind: 'car', surface: 'metal' });
add('halvorsen', HALVORSEN.x - 0.27, 0, HALVORSEN.z - 0.27, HALVORSEN.x + 0.27, 1.85, HALVORSEN.z + 0.27, { kind: 'npc', opaque: false });

export const DEPOT_COLLIDERS = list;

/** Yellow conduit: board, along the wall, down, across the yard, up into the shed. */
export const CONDUIT = [
  [4.2, 3.1, -8.14], [13.85, 3.1, -8.14], [14.4, 3, -12.4], [14.5, 0.1, -13.3], [15.4, 0.07, -17], [16.2, 0.07, -22], [18.4, 0.07, -27.2], [19.86, 0.1, -27.6], [19.92, 1.3, -27.6],
];

export const DEPOT_NAV = {
  nodes: {
    shed: { x: 18.4, z: -29, pause: 3, face: Math.PI / 2 },
    yard_ne: { x: 16.4, z: -22, pause: 1 },
    barrel: { x: 8.7, z: -18.9, pause: 7, face: Math.PI * 0.75 },
    yard_mid: { x: 6.4, z: -26.4 },
    yard_s: { x: -8, z: -18.9 },
    yard_w: { x: -22.4, z: -18.9, pause: 2, face: Math.PI / 2 },
    yard_nw: { x: -22.4, z: -25.9 },
    yard_n: { x: -9, z: -26 },
    ramp: { x: -22, z: -14 },
    plat_w: { x: -16.5, z: -10.6, pause: 2, face: Math.PI },
    plat_door: { x: -7.5, z: -10.6 },
    plat_mid: { x: 4.6, z: -11, pause: 4, face: Math.PI },
    plat_e: { x: 17.6, z: -11.4 },
    lane_n: { x: -21.6, z: -6 },
    lane_s: { x: -21.6, z: 5.4, pause: 4, face: 0 },
    hall_door: { x: -7.5, z: -6, pause: 1 },
    hall_nw: { x: -7.5, z: 1.5 },
    hall_mid: { x: 0.6, z: 1.5, pause: 4, face: Math.PI / 2 },
    hall_front: { x: -0.4, z: 6.2, pause: 3, face: 0 },
    hall_e: { x: 1.6, z: -3 },
    service: { x: 22, z: -9.4, pause: 3, face: Math.PI / 2 },
  },
  edges: [
    ['shed', 'yard_ne'], ['yard_ne', 'barrel'], ['barrel', 'yard_s'], ['yard_s', 'yard_w'], ['yard_w', 'yard_nw'], ['yard_nw', 'yard_n'], ['yard_n', 'yard_mid'], ['yard_mid', 'shed'],
    ['yard_w', 'ramp'], ['ramp', 'plat_w'], ['ramp', 'lane_n'], ['plat_w', 'plat_door'], ['plat_door', 'plat_mid'], ['plat_e', 'plat_mid'], ['plat_e', 'service'], ['plat_e', 'yard_ne'], ['lane_n', 'lane_s'], ['lane_n', 'plat_w'],
    ['plat_door', 'hall_door'], ['hall_door', 'hall_nw'], ['hall_nw', 'hall_mid'], ['hall_mid', 'hall_front'], ['hall_mid', 'hall_e'],
  ],
};

const TERRITORY = { x0: -32, x1: 32, z0: -36, z1: 8 };
export const DEPOT_GUARDS = [
  { id: 'yard', rig: 'transit', armed: true, health: 2, start: 'barrel', patrol: ['barrel', 'yard_ne', 'shed', 'yard_mid', 'yard_n', 'yard_mid', 'shed', 'yard_ne'], territory: TERRITORY },
  { id: 'platform', rig: 'transit', armed: true, health: 2, start: 'lane_n', patrol: ['lane_n', 'lane_s', 'lane_n', 'plat_w', 'plat_door', 'plat_mid', 'plat_door', 'plat_w'], territory: TERRITORY },
  { id: 'hall', rig: 'transit', armed: true, health: 2, start: 'hall_door', patrol: ['hall_door', 'hall_nw', 'hall_mid', 'hall_front', 'hall_mid', 'hall_e', 'hall_mid', 'hall_nw'], territory: TERRITORY },
];

export const DEPOT_CASSETTES = [
  { id: 'tape_newsstand', x: -13, y: FLOOR + 1.05, z: 4.4, label: 'LEDGER 12' },
  { id: 'tape_gym', x: 23.92, y: FLOOR, z: -4.4, label: 'LEDGER 13' },
  { id: 'tape_boiler', x: 26.4, y: ANNEX.table.y, z: 6.75, label: 'LEDGER 16' },
  { id: 'tape_cruiser', x: 29.1, y: 0.02, z: 20.3, label: 'LEDGER 18' },
  { id: 'tape_boxcar', x: -29.1, y: 0.6, z: -33.9, label: 'LEDGER 15' },
  { id: 'tape_vans', x: 8.2, y: P.roof + 0.85, z: -3.2, label: 'LEDGER 19' },
];

export const DEPOT_PICKUPS = [
  { id: 'ammo_office', kind: 'ammo', x: 8.6, y: FLOOR + 0.8, z: 5.6 },
  { id: 'ammo_shed', kind: 'ammo', x: 25.2, y: 0.02, z: -31.2 },
  { id: 'ammo_ties', kind: 'ammo', x: 12.6, y: 0.95, z: -24.2 },
  { id: 'ammo_vans', kind: 'ammo', x: 28.7, y: 0.6, z: 13.5 },
  { id: 'ammo_balcony', kind: 'ammo', x: -31.4, y: P.balcony.y, z: 12.2 },
  // Behind the desks somebody stacked against the closet.
  { id: 'ammo_closet', kind: 'ammo', x: 17.9, y: FLOOR + 0.9, z: 3.6 },
  { id: 'coffee_closet', kind: 'coffee', x: 18.8, y: FLOOR + 0.9, z: 3.6 },
  { id: 'coffee_hall', kind: 'coffee', x: -12.9, y: FLOOR + 1.05, z: 5.7 },
  { id: 'coffee_platform', kind: 'coffee', x: -0.5, y: FLOOR + 1.1, z: -8.8 },
];

/** Lamp-only ink. `n` is the wall normal, `turn` rotates the drawing (0 points right as you face it). */
export const DEPOT_CIPHERS = [
  { id: 'office_words', kind: 'THE PAPER RIDES|THE RAILS', pos: [7.4, 2.1, 0.32], n: [0, 0, 1], size: 1.9 },
  { id: 'office_arrow', kind: 'arrow', pos: [4.32, 1.7, 1.7], n: [1, 0, 0], size: 0.9, turn: Math.PI },
  { id: 'hall_arrow', kind: 'arrow', pos: [3.98, 1.8, 0.4], n: [-1, 0, 0], size: 1, turn: Math.PI },
  { id: 'door_arrow', kind: 'arrow', pos: [-5.4, 1.8, -7.68], n: [0, 0, 1], size: 1, turn: Math.PI },
  { id: 'platform_words', kind: 'NOW TURN|AROUND', pos: [-9.9, 1.9, -8.02], n: [0, 0, -1], size: 1.4 },
  { id: 'car_arrow', kind: 'arrow', pos: [-10.2, 2.1, -20.52], n: [0, 0, 1], size: 1.4, turn: 0 },
  { id: 'office_lamp', kind: 'lamp', pos: [13.68, 2.1, 1.9], n: [-1, 0, 0], size: 0.9 },
  { id: 'balcony_words', kind: 'THEY COUNT|AT TWO', pos: [-31.98, 5.5, 8.4], n: [1, 0, 0], size: 0.9 },
  { id: 'crate_mark', kind: 'mark', pos: [1.9, 2.75, -23.26], n: [0, 0, 1], size: 0.9 },
];

export const DEPOT_INTERIORS = [
  { id: 'terminal', x0: -14, x1: 14, y0: -1, y1: H + 0.2, z0: -8, z1: 8, ambient: 0.42 },
  { id: 'evidence', x0: 24.6, x1: 30.9, y0: -1.6, y1: 3.4, z0: 4.15, z1: 7.6, ambient: 0.34 },
  { id: 'filmclub', x0: A.x0 + 0.1, x1: 24.6, y0: -0.2, y1: 3.4, z0: 4.15, z1: 7.6, ambient: 0.3 },
  { id: 'annex', x0: A.x0 + 0.1, x1: A.x1 - 0.1, y0: -0.2, y1: 3.4, z0: A.z0 + 0.1, z1: 4.15, ambient: 0.42 },
  { id: 'shed', x0: S.x0, x1: S.x1, y0: -1, y1: S.h, z0: S.z0, z1: S.z1, ambient: 0.4 },
  { id: 'boxcar', x0: X.x - 5.5, x1: X.x + 5.5, y0: X.floor - 0.1, y1: 3.9, z0: X.z - 1.3, z1: X.z + 1.3, ambient: 0.32 },
];
