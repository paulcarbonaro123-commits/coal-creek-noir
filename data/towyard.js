// Level 3: the Mayor's Renewal Tow-Yard and its crusher barn. Meters: +x east, +z south, +y up.
// Dirt road to the south, fence at z=14, side garage straddling it, yard, then the barn.
import { parkSedan, snowPatches, solids, standpipe } from './build.js';

const PIT = -1.3;
const LOFT = 4.6; // catwalk height

export const YARD_GROUND = [
  { id: 'road', x0: -34, x1: 34, z0: 14.3, z1: 26, y: 0, surface: 'dirt' },
  { id: 'verge', x0: -34, x1: 12, z0: 14, z1: 14.3, y: 0, surface: 'dirt' },
  { id: 'verge_e', x0: 26, x1: 34, z0: 14, z1: 14.3, y: 0, surface: 'dirt' },
  // Garage slab, in pieces around the grease pit.
  { id: 'garage_w', x0: 12, x1: 19.6, z0: 3, z1: 14.3, y: 0.02, surface: 'concrete' },
  { id: 'garage_e', x0: 21.8, x1: 26, z0: 3, z1: 14.3, y: 0.02, surface: 'concrete' },
  { id: 'garage_s', x0: 19.6, x1: 21.8, z0: 12.5, z1: 14.3, y: 0.02, surface: 'concrete' },
  { id: 'pit', x0: 19.6, x1: 21.8, z0: -3, z1: 12.5, y: PIT, surface: 'concrete' },
  { id: 'yard_w', x0: -34, x1: 12, z0: -14, z1: 14, y: 0, surface: 'dirt' },
  { id: 'yard_mid', x0: 12, x1: 19.6, z0: -14, z1: 3, y: 0, surface: 'dirt' },
  { id: 'yard_e', x0: 21.8, x1: 34, z0: -14, z1: 3, y: 0, surface: 'dirt' },
  { id: 'yard_n', x0: 19.6, x1: 21.8, z0: -14, z1: -3, y: 0, surface: 'dirt' },
  { id: 'yard_se', x0: 26, x1: 34, z0: 3, z1: 14, y: 0, surface: 'dirt' },
  { id: 'barn', x0: -15, x1: 15, z0: -36, z1: -14, y: 0.02, surface: 'concrete' },
  { id: 'side_w', x0: -34, x1: -15, z0: -36, z1: -14, y: 0, surface: 'dirt' },
  { id: 'side_e', x0: 15, x1: 34, z0: -36, z1: -14, y: 0, surface: 'dirt' },
];

export const YARD_SNOW = snowPatches(YARD_GROUND, [
  { x: -26, z: 23, rx: 7, rz: 2.2, on: 'road' },
  { x: -8, z: 23.6, rx: 8, rz: 1.8, on: 'road' },
  { x: 13, z: 23.8, rx: 7, rz: 1.7, on: 'road' },
  { x: 31, z: 17.4, rx: 2.4, rz: 1.8, on: 'road' },
  { x: -20, z: 16.2, rx: 6, rz: 1.4, on: 'road' },
  { x: -28, z: 11, rx: 5, rz: 2.4, on: 'yard_w' },
  { x: -14, z: 3.6, rx: 7, rz: 1.4, on: 'yard_w' },
  { x: -16, z: -10.6, rx: 6, rz: 2.2, on: 'yard_w' },
  { x: 4, z: -11, rx: 5.5, rz: 1.8, on: 'yard_w' },
  { x: 6, z: 11.6, rx: 4.6, rz: 1.8, on: 'yard_w' },
  { x: 16, z: -7, rx: 3.4, rz: 3, on: 'yard_mid' },
  { x: 28, z: -8, rx: 4.6, rz: 4.6, on: 'yard_e' },
  { x: -27, z: -22, rx: 5, rz: 5, on: 'side_w' },
  { x: -19.4, z: -31, rx: 3.4, rz: 3.6, on: 'side_w' },
  { x: 25, z: -25, rx: 6, rz: 7, on: 'side_e' },
]);

export const YARD = {
  loft: LOFT,
  miles: { x: -17, y: 0, z: 12.6, yaw: 0 },
  drivers: { x: 7.4, y: 0, z: 17.2 },
  drum: { x: 7.4, y: 0, z: 18.6 },
  soda: { x: 10.4, y: 0, z: 14.75 },
  junction: { x: 28.4, y: 2.3, z: 15.3 },
  floodlight: { x: 16.7, y: 4.3, z: 14.9 },
  lift: { x: 20.7, z0: 6.9, z1: 12.6, up: 1.9 },
  liftSwitch: { x: 18.2, y: 1.35, z: 3.36 },
  ladderLock: { x: -15.32, y: 3.35, z: -23.35 },
  ladder: { x: -15.06, z: -24, y0: 0, y1: LOFT, n: [-1, 0], raised: 3 },
  barn: { x0: -15, x1: 15, z0: -36, z1: -14, h: 8, rise: 3 },
  loftDoor: { z0: -22.6, z1: -21.2, y1: 6.8 },
  office: { x0: 9.5, x1: 14.7, z0: -19.6, z1: -14.3, h: 3 },
  officeDoor: { z0: -17.7, z1: -16.4 },
  safe: { x: 14.1, y: 0.02, z: -15 },
  crusher: { x0: -5, x1: 1, z0: -33.2, z1: -29.9, h: 3.4 },
  salStart: { x: 1.6, z: -25.4 },
  garageRoof: 4.2,
  hoist: { x0: 15, x1: 16.5, z0: -24.4, z1: -20.2, y: 4.6 }, // landing on the barn's east wall
  barnTrigger: { x0: -14.7, x1: 14.7, z0: -35.7, z1: -14.3 },
};

/** Bus 17, parked nose north against the barn, under the hoist, waiting its turn at the press. */
export const YARD_BUS = { x: 18.5, z: -22, yaw: Math.PI / 2, door: { x: 19.75, z: -25.2 }, camera: [18.9, 2.05, -26.2] };
/** Three boxes of other people's houses, by the fence where Novak can see them. */
export const ESCROW = { x0: -10.4, x1: -7.9, z0: 11.7, z1: 12.8, h: 0.62 };
/** Where a narrow car stood long enough to melt its own shape in the snow. */
export const COUPE = { x: 30.2, z: 22.6 };
export const CRIB = { x0: 30.6, x1: 33.8, z0: -13.5, z1: -10.3, h: 2.5, door: [31.6, 32.7] };

export const YARD_CAR = { x: -28.6, y: 0, z: 23.4, yaw: Math.PI };

export const YARD_PIPES = [
  standpipe('garage_pipe', { at: [12.72, 0.02, 14.3], n: [0, 1], height: 4.75, ledge: [12.95, 4.2, 13.4] }),
  // Somebody bent this one round a beam that isn't there any more.
  standpipe('hoist_pipe', { at: [15, 0, -18.9], n: [1, 0], height: 5.1, ledge: [15.8, 4.6, -20.8], jog: [2.4, -0.6] }),
];

const { list, add, fence, stairs } = solids();
const G = YARD;
const B = G.barn;

// Edges.
add('bank_s', -36, 0, 26, 36, 2.2, 27, { kind: 'bank' });
add('edge_w', -34.2, 0, -36, -34, 3.2, 26, { kind: 'corrugated', surface: 'metal' });
add('edge_e', 34, 0, -36, 34.2, 3.2, 26, { kind: 'corrugated', surface: 'metal' });
add('edge_n', -34.2, 0, -36.2, 34.2, 3.2, -36, { kind: 'corrugated', surface: 'metal' });
fence('fence_w', -34, 14, -4, 14, 3, { barbed: true });
fence('main_gate', -4, 14, 4, 14, 3, { barbed: true });
fence('fence_mid', 4, 14, 12, 14, 3, { barbed: true });
fence('fence_e', 26, 14, 34, 14, 3, { barbed: true });

// Miles's corner: a pen for impounded bicycles, with a gap he found.
fence('pen_w', -20, 10, -20, 14, 2.4);
fence('pen_e', -14, 10, -14, 14, 2.4);
fence('pen_n', -20, 10, -14, 10, 2.4);
add('miles', G.miles.x - 0.25, 0, G.miles.z - 0.25, G.miles.x + 0.25, 1.75, G.miles.z + 0.25, { kind: 'npc', opaque: false });

// Road: drivers, drum, soda machine, tow trucks for cover.
const D = G.drivers;
add('driver_dale', D.x - 1.1, 0, D.z - 0.28, D.x - 0.5, 1.85, D.z + 0.28, { kind: 'npc', opaque: false });
add('driver_ronnie', D.x + 0.5, 0, D.z - 0.25, D.x + 1, 1.8, D.z + 0.25, { kind: 'npc', opaque: false });
add('drum', G.drum.x - 0.34, 0, G.drum.z - 0.34, G.drum.x + 0.34, 0.95, G.drum.z + 0.34, { kind: 'barrel', surface: 'metal' });
add('soda', G.soda.x - 0.45, 0, G.soda.z - 0.4, G.soda.x + 0.45, 1.85, G.soda.z + 0.4, { kind: 'soda', surface: 'metal' });
add('tow_gate', -3.6, 0, 18.1, 1.7, 1.75, 20.1, { kind: 'car', surface: 'metal' });
add('tow_cover', 13, 0, 19.1, 18.3, 1.75, 21.1, { kind: 'car', surface: 'metal' });
add('crate_road', 20.6, 0, 19.6, 21.8, 1.1, 20.8, { kind: 'crate' });

// Side garage. The fence stops at its walls: the only way through is under.
const wall = (id, x0, y0, z0, x1, y1, z1) => add(id, x0, y0, z0, x1, y1, z1, { kind: 'brickwall' });
wall('garage_wall_w', 12, 0, 3, 12.3, 4, 14.3);
wall('garage_wall_e', 25.7, 0, 3, 26, 4, 14.3);
wall('garage_wall_n', 12, 0, 3, 26, 4, 3.3);
wall('garage_wall_s1', 12, 0, 14, 15, 4, 14.3);
wall('garage_wall_s2', 18.4, 0, 14, 26, 4, 14.3);
wall('garage_wall_s3', 15, 2.9, 14, 18.4, 4, 14.3);
add('garage_roof', 12, 4, 3, 26, 4.2, 14.3, { kind: 'roof' });
// Up here is not a way in. The wire goes all the way round, and past the corners.
const wire = { kind: 'chainlink', opaque: false, surface: 'metal', barbed: true };
add('garage_parapet', 12, 4.2, 14, 26, 4.7, 14.3, { kind: 'invisible' });
add('roof_wire_n', 12, 4.2, 3.05, 26, 6.3, 3.15, wire);
add('roof_wire_w', 12, 3.2, 3.05, 12.1, 6.3, 15.4, wire);
add('roof_wire_e', 25.9, 3.2, 3.05, 26, 6.3, 15.4, wire);
add('roof_unit', 20.6, 4.2, 5.2, 22.4, 5, 6.4, { kind: 'steelwall', surface: 'metal' });
parkSedan(add, YARD_CAR);
add('workbench', 23.4, 0, 3.3, 25.7, 0.95, 4.1, { kind: 'counter' });
add('tool_chest', 12.3, 0, 4.4, 13, 1.2, 6, { kind: 'locker', surface: 'metal', color: 0x8a2c24 });
add('tires', 13, 0, 12.4, 14, 0.9, 13.4, { kind: 'tires' });

// Grease pit and the crawlway out of it.
add('pit_wall_w', 19.3, PIT - 0.3, -3, 19.6, 0, 12.8, { kind: 'earth' });
add('pit_wall_e', 21.8, PIT - 0.3, -3, 22.1, 0, 12.8, { kind: 'earth' });
add('pit_wall_s', 19.6, PIT - 0.3, 12.5, 21.8, 0, 12.8, { kind: 'earth' });
stairs('pit_steps', { x0: 19.6, x1: 21.8, z0: 10.9, z1: 12.5, from: PIT, to: 0, count: 4, axis: 'z', base: PIT - 0.3 });
for (let i = 0; i < 4; i++) add(`yard_steps_${i}`, 19.6, PIT - 0.3, -3 + i * 0.4, 21.8, -0.325 * i, -2.6 + i * 0.4, { kind: 'stair' });
add('plate_in', 19.6, -0.1, 3.3, 21.8, 0.02, 6.9, { kind: 'tread', surface: 'metal' });
add('plate_out', 19.6, -0.1, -0.2, 21.8, 0.02, 3.3, { kind: 'tread', surface: 'metal' });
for (const [i, x] of [19.2, 22.2].entries()) add(`lift_post_${i}`, x - 0.14, 0, 9.61, x + 0.14, 3.9, 9.89, { kind: 'post', opaque: false, surface: 'metal' });
add('lift_low', 19.5, -0.12, G.lift.z0, 21.9, 1.5, G.lift.z1, { kind: 'lift', surface: 'metal' });
add('lift_high', 19.5, G.lift.up, G.lift.z0, 21.9, G.lift.up + 1.6, G.lift.z1, { kind: 'lift', surface: 'metal' });

/** Stacks of crushed cars: [x, z, long axis, how many high]. */
export const STACKS = [
  [-28.6, 7, 'x', 2], [-22.8, 7, 'x', 3], [-10.6, 7.4, 'x', 2], [-4.6, 7.4, 'x', 3], [2.2, 7.4, 'x', 2], [7.6, 3, 'z', 2],
  [-27, -0.6, 'x', 3], [-21, -0.6, 'x', 2], [-13.4, -0.6, 'x', 3], [-7.4, -0.6, 'x', 2], [-1, -0.6, 'x', 3],
  [13.4, -3.4, 'z', 2], [27.4, -2, 'z', 3], [30.6, 7, 'z', 2], [27, -11, 'x', 2],
  [-30, -17, 'x', 3], [-24.4, -29, 'x', 2], [-31, -29, 'z', 3], [23, -20, 'z', 3], [23, -30, 'x', 2],
];
export const BARN_STACKS = [[-8.6, -19, 'x', 2], [-0.8, -21.4, 'z', 1], [5, -21.4, 'x', 2], [-8.4, -27.4, 'z', 2], [4.4, -28.8, 'x', 1], [11.6, -26.4, 'z', 2]];
for (const [set, name] of [[STACKS, 'stack'], [BARN_STACKS, 'barn_stack']]) {
  set.forEach(([x, z, axis, n], i) => {
    const [hx, hz] = axis === 'x' ? [2.25, 0.92] : [0.92, 2.25];
    add(`${name}_${i}`, x - hx, 0, z - hz, x + hx, 0.98 * n + 0.1, z + hz, { kind: 'stack', surface: 'metal' });
  });
}
for (const [i, [x, z]] of [[-16, -7], [9.4, -12.4]].entries()) add(`mast_${i}`, x - 0.15, 0, z - 0.15, x + 0.15, 8, z + 0.15, { kind: 'mast', opaque: false, surface: 'metal' });
add('crate_nw', -32.8, 0, -35, -31.8, 0.6, -34, { kind: 'crate' });

// Crusher barn.
const steel = { kind: 'corrugated', surface: 'metal' };
const L = G.loftDoor;
add('barn_s1', B.x0, 0, B.z1 - 0.3, -3.5, B.h, B.z1, steel);
add('barn_s2', 3.5, 0, B.z1 - 0.3, B.x1, B.h, B.z1, steel);
add('barn_s3', -3.5, 5, B.z1 - 0.3, 3.5, B.h, B.z1, steel);
add('barn_doors', -3.5, 0, B.z1 - 0.24, 3.5, 5, B.z1 - 0.06, { kind: 'barndoor', surface: 'metal' });
add('barn_n', B.x0, 0, B.z0, B.x1, B.h, B.z0 + 0.3, steel);
add('barn_e', B.x1 - 0.3, 0, B.z0, B.x1, B.h, B.z1, steel);
add('barn_w1', B.x0, 0, B.z0, B.x0 + 0.3, B.h, L.z0, steel);
add('barn_w2', B.x0, 0, L.z1, B.x0 + 0.3, B.h, B.z1, steel);
add('barn_w3', B.x0, 0, L.z0, B.x0 + 0.3, LOFT, L.z1, steel);
add('barn_w4', B.x0, L.y1, L.z0, B.x0 + 0.3, B.h, L.z1, steel);
add('barn_roof', B.x0, B.h, B.z0, B.x1, B.h + 0.2, B.z1, { kind: 'invisible' });

// Outside landing at the top of the counterweight ladder, then the loft inside.
const grate = { kind: 'grate', opaque: false, surface: 'metal_grating' };
add('landing', -16.5, LOFT - 0.1, -23.5, B.x0, LOFT, -20.5, grate);
add('landing_rail_w', -16.5, LOFT, -23.5, -16.44, LOFT + 1, -20.5, { kind: 'rail', opaque: false, surface: 'metal' });
add('landing_rail_s', -16.5, LOFT, -20.56, B.x0, LOFT + 1, -20.5, { kind: 'rail', opaque: false, surface: 'metal' });
const J = G.hoist;
add('hoist', J.x0, J.y - 0.1, J.z0, J.x1, J.y, J.z1, grate);
add('hoist_rail_e', J.x1 - 0.06, J.y, J.z0, J.x1, J.y + 1, J.z1, { kind: 'rail', opaque: false, surface: 'metal' });
add('hoist_rail_n', J.x0, J.y, J.z0, J.x1, J.y + 1, J.z0 + 0.06, { kind: 'rail', opaque: false, surface: 'metal' });
add('loft_w', B.x0, LOFT - 0.1, B.z0 + 0.3, -12.7, LOFT, B.z1 - 0.3, grate);
add('loft_n', -12.7, LOFT - 0.1, B.z0 + 0.3, 6.7, LOFT, -33.7, grate);
for (let i = 0; i < 15; i++) {
  const top = LOFT - ((i + 1) * LOFT) / 16;
  add(`loft_stair_${i}`, 6.7 + i * 0.4, 0, B.z0 + 0.3, 7.1 + i * 0.4, top, -34, { kind: 'tread', surface: 'metal_grating' });
}
add('loft_rail_n', -12.7, LOFT, -33.76, 6.7, LOFT + 1, -33.7, { kind: 'rail', opaque: false, surface: 'metal' });
add('loft_rail_e', -12.76, LOFT, -33.7, -12.7, LOFT + 1, B.z1 - 0.3, { kind: 'rail', opaque: false, surface: 'metal' });
for (const [i, [x, z]] of [[-12.78, -19], [-12.78, -24.4], [-12.78, -29.4], [-8.4, -33.78], [4.4, -33.78]].entries()) add(`loft_post_${i}`, x - 0.07, 0, z - 0.07, x + 0.07, LOFT - 0.1, z + 0.07, { kind: 'post', opaque: false, surface: 'metal' });

add('crusher', G.crusher.x0, 0, G.crusher.z0, G.crusher.x1, G.crusher.h, G.crusher.z1, { kind: 'crusher', surface: 'metal' });
const O = G.office;
add('office_n', O.x0, 0, O.z0, O.x1, O.h, O.z0 + 0.15, { kind: 'plaster' });
add('office_w1', O.x0, 0, O.z0, O.x0 + 0.15, O.h, G.officeDoor.z0, { kind: 'plaster' });
add('office_w2', O.x0, 0, G.officeDoor.z1, O.x0 + 0.15, O.h, O.z1, { kind: 'plaster' });
add('office_w3', O.x0, 2.2, G.officeDoor.z0, O.x0 + 0.15, O.h, G.officeDoor.z1, { kind: 'plaster' });
add('office_roof', O.x0, O.h, O.z0, O.x1, O.h + 0.15, O.z1, { kind: 'roof' });
add('office_door', O.x0 + 0.03, 0, G.officeDoor.z0, O.x0 + 0.12, 2.2, G.officeDoor.z1, { kind: 'officedoor' });
add('office_desk', 11.6, 0, -19.3, 13.6, 0.8, -18.2, { kind: 'desk' });
add('safe', G.safe.x - 0.45, 0, G.safe.z - 0.5, G.safe.x + 0.55, 1.15, G.safe.z + 0.5, { kind: 'safe', surface: 'metal' });

// The bus, the boxes, and the tool crib somebody boarded over.
const N = YARD_BUS;
add('bus17', N.x - 1.2, 0, N.z - 4.9, N.x + 1.2, 2.95, N.z + 4.9, { kind: 'bus', surface: 'metal' });
const M = ESCROW;
add('escrow', M.x0, 0, M.z0, M.x1, M.h, M.z1, { kind: 'escrow' });
const K = CRIB;
add('crib_n', K.x0, 0, K.z0, K.x1, K.h, K.z0 + 0.12, steel);
add('crib_e', K.x1 - 0.12, 0, K.z0, K.x1, K.h, K.z1, steel);
add('crib_w', K.x0, 0, K.z0, K.x0 + 0.12, K.h, K.z1, steel);
add('crib_s1', K.x0, 0, K.z1 - 0.12, K.door[0], K.h, K.z1, steel);
add('crib_s2', K.door[1], 0, K.z1 - 0.12, K.x1, K.h, K.z1, steel);
add('crib_s3', K.door[0], 2.1, K.z1 - 0.12, K.door[1], K.h, K.z1, steel);
add('crib_roof', K.x0 - 0.1, K.h, K.z0 - 0.1, K.x1 + 0.1, K.h + 0.1, K.z1 + 0.1, { kind: 'roof' });
add('crib_bench', K.x0 + 0.12, 0, K.z0 + 0.12, K.x1 - 0.12, 0.85, K.z0 + 0.72, { kind: 'counter' });
add('yard_shed', K.door[0], 0, K.z1 - 0.11, K.door[1], 2.1, K.z1 - 0.01, { kind: 'planked', breakable: 'door' });

export const YARD_COLLIDERS = list;

export const YARD_LADDERS = [
  { id: 'counterweight', ...G.ladder, top: { x: -15.75, y: LOFT, z: -22.9 }, enabled: false },
  // Back up from the barn floor, so nobody is ever stuck down there.
  { id: 'barn_ladder', x: -12.68, z: -16, y0: 0.02, y1: LOFT, n: [1, 0], top: { x: -13.6, y: LOFT, z: -16 } },
];

export const YARD_NAV = {
  nodes: {
    garage: { x: 16.7, z: 11.6, pause: 9, face: 0 },
    garage_door: { x: 16.7, z: 15.6 },
    road_e: { x: 23.4, z: 17 },
    junction: { x: 28, z: 16.8, pause: 6, face: Math.PI },
    lane_e: { x: 24, z: -8 },
    crawl: { x: 17.4, z: -5.4, pause: 2, face: Math.PI / 2 },
    lane_c: { x: 10, z: -8, pause: 1 },
    doors: { x: 0, z: -11.6, pause: 5, face: 0 },
    lane_w: { x: -11, z: -10.4 },
    mast: { x: -18.6, z: -8, pause: 3, face: Math.PI * 0.8 },
    west: { x: -19.4, z: -16 },
    ladder: { x: -18.4, z: -24, pause: 4, face: Math.PI / 2 },
    west_n: { x: -19, z: -33 },
    aisle_e: { x: 5, z: 0.4 },
    aisle_c: { x: 2.8, z: 3.6, pause: 2, face: -Math.PI / 2 },
    aisle_w: { x: -17, z: 3.6, pause: 2 },
    gap_w: { x: -17.2, z: -4 },
  },
  edges: [
    ['garage', 'garage_door'], ['garage_door', 'road_e'], ['road_e', 'junction'],
    ['lane_e', 'crawl'], ['crawl', 'lane_c'], ['lane_c', 'doors'], ['doors', 'lane_w'], ['lane_w', 'mast'], ['mast', 'west'], ['west', 'ladder'], ['ladder', 'west_n'],
    ['lane_c', 'aisle_e'], ['aisle_e', 'aisle_c'], ['aisle_c', 'aisle_w'], ['aisle_w', 'gap_w'], ['gap_w', 'mast'],
  ],
};

export const YARD_GUARDS = [
  { id: 'garage', rig: 'yardguard', armed: true, health: 2, start: 'garage', patrol: ['garage'], territory: { x0: 11, x1: 34, z0: 3, z1: 24 } },
  { id: 'lane', rig: 'yardguard', armed: true, health: 2, start: 'doors', patrol: ['doors', 'lane_c', 'crawl', 'lane_c', 'aisle_e', 'aisle_c', 'aisle_e', 'lane_c'], territory: { x0: -34, x1: 34, z0: -36, z1: 14 } },
  { id: 'west', rig: 'yardguard', armed: true, health: 2, start: 'ladder', patrol: ['ladder', 'west', 'mast', 'gap_w', 'aisle_w', 'gap_w', 'mast', 'west'], territory: { x0: -34, x1: 34, z0: -36, z1: 14 } },
];

/** Where Sal walks. Loft nodes sit on the catwalk. */
export const SAL_NAV = {
  nodes: {
    f_sw: { x: -4.4, z: -16.6 }, f_w: { x: -11.4, z: -23.2 }, f_c: { x: -4.6, z: -24.6 }, f_mid: { x: 1.6, z: -25.4 }, f_e: { x: 8, z: -24.6 },
    f_ne: { x: 8.4, z: -31.6 }, f_nw: { x: -11, z: -31.6 }, f_s: { x: 1.8, z: -17.6 }, f_stair: { x: 13.6, z: -34.85 },
    l_ne: { x: 5.8, z: -34.7, loft: true }, l_n: { x: -4, z: -34.7, loft: true }, l_nw: { x: -13.7, z: -34.7, loft: true }, l_w: { x: -13.7, z: -26, loft: true },
  },
  edges: [
    ['f_sw', 'f_s'], ['f_sw', 'f_c'], ['f_w', 'f_c'], ['f_c', 'f_mid'], ['f_mid', 'f_e'], ['f_e', 'f_ne'], ['f_w', 'f_nw'], ['f_s', 'f_mid'], ['f_ne', 'f_stair'],
    ['f_stair', 'l_ne'], ['l_ne', 'l_n'], ['l_n', 'l_nw'], ['l_nw', 'l_w'],
  ],
};

export const YARD_CASSETTES = [
  { id: 'tape_garage', x: 21.2, y: 5, z: 5.8, label: 'LEDGER 22' },
  { id: 'tape_dashcam', x: YARD_BUS.door.x + 0.35, y: 0.02, z: YARD_BUS.door.z, label: 'LEDGER 24' },
  { id: 'tape_escrow', x: -8.4, y: ESCROW.h, z: 12.2, label: 'LEDGER 28' },
  { id: 'tape_gate', x: 31.9, y: 0.02, z: 23.3, label: 'LEDGER 30' },
  { id: 'tape_corner', x: -32.3, y: 0.6, z: -34.5, label: 'LEDGER 27' },
  { id: 'tape_loft', x: -13.9, y: LOFT, z: -15, label: 'LEDGER 31' },
];

export const YARD_PICKUPS = [
  { id: 'ammo_bench', kind: 'ammo', x: 25.2, y: 0.95, z: 3.7 },
  { id: 'ammo_hoist', kind: 'ammo', x: 15.9, y: YARD.hoist.y, z: -23.7 },
  // Behind the boards on the tool crib.
  { id: 'ammo_crib', kind: 'ammo', x: 31.4, y: 0.85, z: -13.1 },
  { id: 'ammo_crib_b', kind: 'ammo', x: 33, y: 0.85, z: -13.05 },
  { id: 'coffee_bench', kind: 'coffee', x: 23.8, y: 0.95, z: 3.6 },
  { id: 'ammo_corner', kind: 'ammo', x: -20.2, y: 0, z: -34.6 },
  { id: 'ammo_loft', kind: 'ammo', x: -13.4, y: LOFT, z: -19.4 },
  { id: 'ammo_barn_a', kind: 'ammo', x: 13.6, y: 0.02, z: -23 },
  { id: 'ammo_barn_b', kind: 'ammo', x: -11.4, y: 0.02, z: -17 },
  { id: 'coffee_loft', kind: 'coffee', x: -2, y: LOFT, z: -35.2 },
  { id: 'coffee_barn', kind: 'coffee', x: 7.6, y: 0.02, z: -15.2 },
];

export const YARD_CIPHERS = [
  { id: 'soda_words', kind: 'HE WATCHES|THE LIGHT', pos: [13.95, 2.2, 14.32], n: [0, 0, 1], size: 1.5 },
  { id: 'garage_arrow', kind: 'arrow', pos: [22.6, 2, 14.32], n: [0, 0, 1], size: 1, turn: 0 },
  { id: 'pit_mark', kind: 'arrow', pos: [19.62, -0.62, 8.4], n: [1, 0, 0], size: 0.8, turn: 0 },
  { id: 'pit_lamp', kind: 'lamp', pos: [21.78, -0.6, 6.2], n: [-1, 0, 0], size: 0.7 },
  { id: 'hoist_words', kind: 'ONE STILL|ON THE HOOK', pos: [15.02, 6.2, -23.6], n: [1, 0, 0], size: 1.2 },
  { id: 'barn_words', kind: 'NOT|THIS DOOR', pos: [6.4, 2.2, -13.97], n: [0, 0, 1], size: 1.8 },
  { id: 'barn_arrow', kind: 'arrow', pos: [-7, 2, -13.97], n: [0, 0, 1], size: 1.2, turn: Math.PI },
  { id: 'ladder_mark', kind: 'mark', pos: [-15.03, 2.4, -22.4], n: [-1, 0, 0], size: 0.9 },
];

export const YARD_INTERIORS = [
  { id: 'crib', x0: CRIB.x0, x1: CRIB.x1, y0: -1, y1: CRIB.h, z0: CRIB.z0, z1: CRIB.z1 - 0.1, ambient: 0.4 },
  { id: 'garage', x0: 12, x1: 26, y0: -2, y1: 4.1, z0: 3, z1: 14.3, ambient: 0.4 },
  { id: 'barn', x0: B.x0, x1: B.x1, y0: -1, y1: 11.2, z0: B.z0, z1: B.z1, ambient: 0.3 },
];
