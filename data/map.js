// Coal Street Night Block. Units are meters: +x east, +z south, +y up.
// This file is the single source of truth for both the visuals and the collision world.

import { parkSedan, snowPatches, solids, standpipe, SURFACES } from './build.js';

export { SURFACES };
const CURB = 0.15;

// ---------------------------------------------------------------- ground ----
// Walkable patches. The back lot is split so the cellar stairwell is a real hole.
export const HATCH = { x0: 3, x1: 5.2, z0: -23, z1: -20 };

export const GROUND = [
  { id: 'main_street', x0: -40, x1: 40, z0: -5, z1: 5, y: 0, surface: 'asphalt' },
  { id: 'walk_north', x0: -40, x1: 40, z0: -8, z1: -5, y: CURB, surface: 'concrete' },
  { id: 'walk_south_w', x0: -40, x1: 19.5, z0: 5, z1: 8, y: CURB, surface: 'concrete' },
  { id: 'walk_south_e', x0: 27, x1: 40, z0: 5, z1: 8, y: CURB, surface: 'concrete' },
  { id: 'side_road', x0: 19.5, x1: 27, z0: 5, z1: 36, y: 0, surface: 'dirt' },
  { id: 'alley', x0: -5, x1: 0, z0: -20, z1: -8, y: 0, surface: 'asphalt' },
  { id: 'lot_west', x0: -17, x1: HATCH.x0, z0: -34, z1: -20, y: 0, surface: 'dirt' },
  { id: 'lot_mid', x0: HATCH.x0, x1: HATCH.x1, z0: -34, z1: HATCH.z0, y: 0, surface: 'dirt' },
  { id: 'lot_east', x0: HATCH.x1, x1: 14, z0: -34, z1: -20, y: 0, surface: 'dirt' },
  { id: 'rexall_floor', x0: 7.6, x1: 14.4, z0: 8, z1: 14.8, y: CURB, surface: 'tile' },
  { id: 'cellar_floor', x0: 1, x1: 9, z0: -19.3, z1: -11, y: -3, surface: 'concrete' },
];

// Fresh snow lies on top of whatever is below it. Each entry is an irregular polygon.
const SNOW_SEEDS = [
  // north sidewalk
  { x: -34, z: -7, rx: 5.5, rz: 1.5, on: 'walk_north' },
  { x: -23.5, z: -7.2, rx: 3.4, rz: 1.2, on: 'walk_north' },
  { x: -12, z: -6.9, rx: 5, rz: 1.5, on: 'walk_north' },
  { x: 7, z: -7, rx: 6, rz: 1.5, on: 'walk_north' },
  { x: 21, z: -6.8, rx: 5.5, rz: 1.6, on: 'walk_north' },
  { x: 34, z: -7, rx: 5, rz: 1.4, on: 'walk_north' },
  // south sidewalk (the liquor store salts its own front step)
  { x: -33, z: 7, rx: 6, rz: 1.5, on: 'walk_south_w' },
  { x: -18, z: 7.1, rx: 4.6, rz: 1.3, on: 'walk_south_w' },
  { x: 11, z: 6.9, rx: 6.5, rz: 1.5, on: 'walk_south_w' },
  { x: 34, z: 7, rx: 5.5, rz: 1.5, on: 'walk_south_e' },
  // street shoulders
  { x: -26, z: -4.4, rx: 7, rz: 1, on: 'main_street' },
  { x: 14, z: -4.3, rx: 8, rz: 1.1, on: 'main_street' },
  { x: -30, z: 4.4, rx: 8, rz: 0.9, on: 'main_street' },
  { x: 33, z: 4.4, rx: 6, rz: 0.9, on: 'main_street' },
  // alley
  { x: -0.9, z: -10.2, rx: 1.3, rz: 1.9, on: 'alley' },
  { x: -3.6, z: -17.4, rx: 1.6, rz: 2.3, on: 'alley' },
  // back lot
  { x: -9, z: -23, rx: 3.6, rz: 2.4, on: 'lot_west' },
  { x: -1.4, z: -29, rx: 4, rz: 3.2, on: 'lot_west' },
  { x: 10, z: -24, rx: 3.6, rz: 3.2, on: 'lot_east' },
  { x: 9.5, z: -31, rx: 4, rz: 2.2, on: 'lot_east' },
  // side road
  { x: 20.8, z: 14, rx: 1.5, rz: 5, on: 'side_road' },
  { x: 25.6, z: 24, rx: 1.7, rz: 6, on: 'side_road' },
  { x: 23, z: 33.5, rx: 3.6, rz: 2, on: 'side_road' },
];

export const SNOW = snowPatches(GROUND, SNOW_SEEDS);

// -------------------------------------------------------------- buildings ----
// `face` is the side that looks at the main street.
export const BUILDINGS = [
  { id: 'shoes', x0: -40, x1: -28, z0: -20, z1: -8, h: 7.5, face: 's', wall: 'brick_red', sign: ['HOLLIS', 'SHOES'], signColor: 'cream', front: 'boarded' },
  { id: 'hardware', x0: -28, x1: -17, z0: -20, z1: -8, h: 6.5, gable: ['z', 2.8], face: 's', wall: 'clapboard', sign: ['KESSLER', 'HARDWARE'], signColor: 'green', front: 'soaped' },
  { id: 'majestic', x0: -17, x1: -5, z0: -20, z1: -8, h: 10, face: 's', wall: 'brick_dark', sign: ['MAJESTIC'], signColor: 'red', front: 'boarded', marquee: ['THANK YOU', 'GOODNIGHT'] },
  { id: 'savings', x0: 0, x1: 14, z0: -20, z1: -8, h: 8.5, face: 's', wall: 'stucco', sign: ['FIRST ANTHRACITE', 'SAVINGS & TRUST'], signColor: 'blue', front: 'boarded' },
  { id: 'fiveten', x0: 14, x1: 27, z0: -20, z1: -8, h: 6.5, face: 's', wall: 'brick_red', sign: ['MILLERS', '5 AND 10'], signColor: 'red', front: 'soaped' },
  { id: 'bakery', x0: 27, x1: 40, z0: -20, z1: -8, h: 7.2, gable: ['x', 2.4], face: 's', wall: 'brick_dark', sign: ['COAL ST', 'BAKERY'], signColor: 'cream', front: 'boarded' },
  { id: 'skate', x0: -40, x1: -26, z0: 8, z1: 20, h: 6.2, face: 'n', wall: 'brick_dark', sign: ['SKATELAND'], signColor: 'blue', front: 'boarded' },
  { id: 'diner', x0: -26, x1: -12, z0: 8, z1: 20, h: 6.8, gable: ['x', 2.6], face: 'n', wall: 'stucco', sign: ['DOTTIES', 'DINER'], signColor: 'red', front: 'soaped' },
  { id: 'liquor', x0: -12, x1: 2, z0: 8, z1: 20, h: 6, face: 'n', wall: 'brick_red', front: 'liquor' },
  { id: 'drug', x0: 2, x1: 19.5, z0: 8, z1: 20, h: 7.8, gable: ['x', 2.8], face: 'n', wall: 'clapboard', sign: ["GABLE'S", 'REXALL'], signColor: 'green', front: 'rexall' },
  { id: 'union', x0: 27, x1: 40, z0: 8, z1: 20, h: 8.2, face: 'n', wall: 'brick_red', sign: ['UNION HALL', 'LOCAL 214'], signColor: 'cream', front: 'tavern' },
];

// ---------------------------------------------------------- Gable's Rexall ----
/** The one shop on the block with a floor. Shop in front, stockroom behind a door somebody nailed shut. */
export const REXALL = {
  x0: 7.6, x1: 14.4, z0: 8, z1: 14.8, h: 3.2, wall: 12, door: [10.5, 11.5], doorTop: 2.35, stock: [12.6, 13.6], stockTop: 2.3,
  counter: { x0: 8.1, x1: 11.4, z0: 10.5, z1: 11.1, y: 1.1 }, selectric: { x: 9.75, y: 1.1, z: 10.78 }, card: [11.38, 1.28, 7.98], pipe: [14.22, 8.55],
};
/** Bus 17, its stop, and the man who drove it. */
export const BUS_STOP = { bus: { x: 16, z: -3.62 }, shelter: { x0: 12.2, x1: 15.2, z0: -7.85, z1: -6.35 }, bench: { x0: 12.5, x1: 14.6, z0: -7.72, z1: -7.28, y: 0.6 }, luther: { x: 16.7, z: -6.1 } };
/** The Damp Lamp has the ground floor of the union hall. */
/** Under the beer sign, and what he saw going into the drum. */
export const DEVIN = { x: 35.35, z: 7.66, yaw: Math.PI };
export const DRUM = { x: 11.35, z: -7.05 };
export const PUB = { ledge: { x0: 28, x1: 32.1, z0: 7.7, z1: 8, y: 0.74 }, door: 33.5, lamp: [33.5, 3.05, 6.95] };

// ----------------------------------------------------------- prop anchors ----
export const PROPS = {
  barrel: { x: -4.0, y: 0, z: -10.4 },
  dumpster: { x0: -2, x1: -0.1, z0: -15, z1: -12.4, h: 1.3 },
  ladder: { x: -4.86, z: -13.55, y0: 0, y1: 4, half: 0.32 },
  landing: { x0: -5, x1: -3.6, z0: -20, z1: -14, y: 4 },
  catwalk: { x0: -9, x1: -3.6, z0: -21.4, z1: -20, y: 4 },
  enclosure: { x0: -13, x1: -5, z0: -26, z1: -20, h: 2.4 },
  breaker: { x: -11, y: 1.45, z: -20.16 },
  hatch: HATCH,
  salt: { x: -18.4, y: CURB, z: -7.55 },
  tunnel: { x: 8.94, y: -3, z: -12.75 },
  trunk: { x: 2.0, y: -3, z: -12.6 },
  cage: { x0: 6.4, x1: 9, z0: -13.6, z1: -11, gate0: 7.1, gate1: 8.2 },
  evidence: { x: 8.1, y: -3, z: -11.7 },
  cellarBulb: { x: 4.4, y: -0.75, z: -15.2 },
  flood: { x: 1.4, y: 6.2, z: -20.3 },
  liquorDoor: { x: -5, z: 7.94 },
  locals: { x: -9.4, y: CURB, z: 6.7 },
  payphone: { x: 4.2, y: CURB, z: 7.5 },
  poster: { x: -13.2, y: 1.75, z: -7.88 },
  truck: { x: 24.9, z: 26.5 },
  tires: { x: 20.6, z: 31.2 },
  hut: { x0: 33.4, x1: 37.6, z0: 11.6, z1: 15.8, y: 8.2, h: 2.5, door0: 13, door1: 14.3 },
  stoops: [-34, 33.5], // tenement doors with a rail either side
  poles: [[-36, 5.6], [-12.6, 5.6], [10.6, 5.6], [32, 5.6]],
};

export const STREETLIGHTS = [
  { x: -31, z: -5.35, dir: 1 },
  { x: -13.5, z: -5.35, dir: 1, flicker: true },
  { x: 8.5, z: -5.35, dir: 1 },
  { x: 31, z: -5.35, dir: 1 },
  { x: -21, z: 5.35, dir: -1 },
  { x: 18.6, z: 5.35, dir: -1 },
];

export const CARS = [
  { x: 9, z: 3.8, len: 4.4, wid: 1.8, color: 0x3d4a57, axis: 'x' },
  { x: -17, z: 3.8, len: 4.4, wid: 1.8, color: 0x5b3a33, axis: 'x' },
  { x: 27, z: -3.7, len: 4.4, wid: 1.8, color: 0x4d4f45, axis: 'x', wreck: true },
];

/** Howard's own car, at the west end of the block. Everything he can't carry is in the trunk. */
export const HOWARD_CAR = { x: -31.8, y: 0, z: 3.6, yaw: Math.PI };

export const STREET_PIPES = [
  // Up the side of the union hall, to the roof where Local 214 kept its board.
  standpipe('union_pipe', { at: [27, 0, 8.9], n: [-1, 0], height: 8.5, ledge: [28, 8.2, 8.9] }),
  // Inside the breaker cage, back up to the catwalk.
  standpipe('cage_pipe', { at: [-9.75, 0, -20], n: [0, -1], height: 4.6, ledge: [-8.5, 4, -20.7] }),
];

/** Things worth the climb. */
export const STREET_PICKUPS = [
  { id: 'ammo_hut', kind: 'ammo', x: 36.6, y: 8.2 + 0.8, z: 12.2 },
  { id: 'coffee_hut', kind: 'coffee', x: 35.9, y: 8.2 + 0.8, z: 12.2 },
  // Behind Gable's nailed-up stockroom door.
  { id: 'ammo_stock', kind: 'ammo', x: 9.3, y: 1.15, z: 14.1 },
];

/** Ink from after the trouble started. Nobody can read it until they come back with the right lamp. */
export const STREET_CIPHERS = [
  { id: 'cellar_lamp', kind: 'lamp', pos: [8.98, -1.5, -14.9], n: [-1, 0, 0], size: 0.9 },
  { id: 'alley_arrow', kind: 'arrow', pos: [-0.02, 1.7, -16.4], n: [-1, 0, 0], size: 0.9, turn: 0 },
  { id: 'hut_words', kind: 'SEVEN UP|SIX DOWN', pos: [35.4, 9.6, 15.62], n: [0, 0, -1], size: 1.2 },
];

// Hidden Mayor's Ledger Microcassettes.
export const CASSETTES = [
  { id: 'tape_landing', x: -8.4, y: 4.06, z: -20.3, label: 'LEDGER 3' },
  { id: 'tape_dumpster', x: -0.55, y: 0.5, z: -12.9, label: 'LEDGER 7', hidden: true, through: ['dumpster'] },
  { id: 'tape_rexall', x: 8.75, y: 1.16, z: 10.8, label: 'LEDGER 4' },
  { id: 'tape_lamp', x: 29.1, y: 0.8, z: 7.84, label: 'LEDGER 8' },
  { id: 'tape_bus', x: 12.85, y: 0.66, z: -7.5, label: 'LEDGER 10' },
  { id: 'tape_sideroad', x: 20.6, y: 0.62, z: 31.2, label: 'LEDGER 11' },
];
export const CASSETTE_HUM_RADIUS = 5;

export const PLAYER_START = { x: -26, y: 0, z: 1.5, yaw: -Math.PI / 2 };
export const RESPAWN = { x: 6, y: 0, z: 0, yaw: Math.PI / 2 };

// -------------------------------------------------------------- lookout ----
// A small nav graph. `pause` is how long the lookout stands there on patrol.
export const LOOKOUT = {
  start: 'barrel',
  nodes: {
    barrel: { x: -3.0, z: -10.9, pause: 7, face: -Math.PI * 0.35 },
    alley_mid: { x: -3.0, z: -14.5 },
    alley_end: { x: -2.4, z: -19 },
    lot: { x: -1.5, z: -24.5, pause: 3, face: Math.PI * 0.5 },
    hatch: { x: 4.1, z: -24.6, pause: 4, face: 0 },
    lot_east: { x: 10.5, z: -27, pause: 2.5, face: -Math.PI * 0.5 },
    lot_west: { x: -3.2, z: -29.5 },
  },
  edges: [
    ['barrel', 'alley_mid'], ['alley_mid', 'alley_end'], ['alley_end', 'lot'],
    ['lot', 'hatch'], ['hatch', 'lot_east'], ['lot', 'lot_west'],
  ],
  patrol: ['barrel', 'alley_mid', 'alley_end', 'lot', 'hatch', 'lot_east', 'hatch', 'lot', 'alley_end', 'alley_mid'],
  // The lookout is paid to mind the alley and the lot, not the street.
  territory: { x0: -5, x1: 14, z0: -34, z1: -7.4 },
};
export const STREET_GUARDS = [{ id: 'lookout', rig: 'lookout', armed: false, health: 1, start: LOOKOUT.start, patrol: LOOKOUT.patrol, territory: LOOKOUT.territory }];

export const STREET_LADDERS = [
  { id: 'fire_escape', x: PROPS.ladder.x, z: PROPS.ladder.z, y0: 0, y1: PROPS.ladder.y1, n: [1, 0], top: { x: PROPS.ladder.x + 0.48, y: PROPS.ladder.y1, z: PROPS.landing.z1 - 0.55 } },
];
export const DUMPSTER_SPOT = { in: { x: -1.05, y: 0.25, z: -14.3 }, out: { x: -2.55, y: 0, z: -14.3 } };
export const STREET_INTERIORS = [
  { id: 'rexall', x0: REXALL.x0, x1: REXALL.x1, y0: 0, y1: REXALL.h, z0: REXALL.z0 + 0.1, z1: REXALL.z1, ambient: 0.42 },
  { id: 'cellar', x0: 0.7, x1: 9.3, y0: -3.4, y1: -0.05, z0: -19.4, z1: -10.6, ambient: 0.32 },
  { id: 'hut', x0: PROPS.hut.x0, x1: PROPS.hut.x1, y0: 8.1, y1: 8.2 + PROPS.hut.h, z0: PROPS.hut.z0, z1: PROPS.hut.z1, ambient: 0.4 },
];

// ------------------------------------------------------------- colliders ----
const { list: colliders, add: solid } = solids();

for (const b of BUILDINGS) if (b.front !== 'rexall') solid(`bldg_${b.id}`, b.x0, 0, b.z0, b.x1, b.h, b.z1, { kind: 'building' });

// Edges of the block: a bricked-up railroad underpass to the west, coal hoppers to the east.
solid('end_west', -42, 0, -8, -40, 7, 8, { kind: 'underpass' });
solid('end_east', 40, 0, -8, 43, 4.2, 8, { kind: 'hoppers', surface: 'metal' });

// Side road: chain-link past the buildings, treeline at the end.
solid('road_fence_w', 19.4, 0, 20, 19.5, 2.4, 36, { kind: 'chainlink', opaque: false, surface: 'metal' });
solid('road_fence_e', 27, 0, 20, 27.1, 2.4, 36, { kind: 'chainlink', opaque: false, surface: 'metal' });
solid('road_end', 19.4, 0, 36, 27.1, 2.4, 36.1, { kind: 'chainlink', opaque: false, surface: 'metal' });

// Gable's: a building with a room in it. BUILDING_PARTS is also what the walls are drawn from.
const X = REXALL;
const drug = BUILDINGS.find((b) => b.id === 'drug');
export const BUILDING_PARTS = [
  ['drug_w', drug.x0, 0, 8, X.x0, drug.h, 20], ['drug_e', X.x1, 0, 8, drug.x1, drug.h, 20], ['drug_s', X.x0, 0, X.z1, X.x1, drug.h, 20], ['drug_top', X.x0, X.h, 8, X.x1, drug.h, X.z1],
  ['rex_front_w', X.x0, 0, 8, X.door[0], X.h, 8.2], ['rex_front_e', X.door[1], 0, 8, X.x1, X.h, 8.2], ['rex_front_top', X.door[0], X.doorTop, 8, X.door[1], X.h, 8.2],
];
for (const [id, ...at] of BUILDING_PARTS) solid(id, ...at, { kind: 'building' });
solid('rex_door', X.door[0], CURB, 8.05, X.door[1], X.doorTop, 8.13, { kind: 'rexdoor' });
solid('rex_wall_w', X.x0, CURB, X.wall, X.stock[0], X.h, X.wall + 0.15, { kind: 'plaster' });
solid('rex_wall_e', X.stock[1], CURB, X.wall, X.x1, X.h, X.wall + 0.15, { kind: 'plaster' });
solid('rex_wall_top', X.stock[0], X.stockTop, X.wall, X.stock[1], X.h, X.wall + 0.15, { kind: 'plaster' });
solid('stockroom_door', X.stock[0], CURB, X.wall + 0.02, X.stock[1], X.stockTop, X.wall + 0.13, { kind: 'planked', breakable: 'door' });
solid('rex_counter', X.counter.x0, CURB, X.counter.z0, X.counter.x1, X.counter.y, X.counter.z1, { kind: 'counter' });
solid('rex_shelf_back', X.x0 + 0.1, CURB, X.wall - 0.26, X.stock[0] - 0.3, 2.35, X.wall, { kind: 'rexshelf' });
solid('rex_shelf_w', X.x0, CURB, 8.6, X.x0 + 0.3, 2.35, 10.2, { kind: 'rexshelf' });
solid('stock_crate_a', 8.7, CURB, 13.7, 9.9, 1.0, 14.6, { kind: 'crate' });
solid('stock_crate_b', 7.7, CURB, 13.5, 8.6, 1.65, 14.6, { kind: 'crate' });
solid('stock_boxes', 11.2, CURB, 14.1, 12.3, 0.95, 14.7, { kind: 'crate' });

// Bus 17 at its stop, a shelter with one dry end, and Luther Gaines.
const S = BUS_STOP;
solid('bus17', S.bus.x - 4.9, 0, S.bus.z - 1.2, S.bus.x + 4.9, 2.95, S.bus.z + 1.2, { kind: 'bus', surface: 'metal' });
solid('stop_back', S.shelter.x0, CURB, S.shelter.z0 - 0.05, S.shelter.x1, 2.35, S.shelter.z0 + 0.02, { kind: 'shelter', opaque: false, surface: 'metal' });
solid('stop_side', S.shelter.x0, CURB, S.shelter.z0, S.shelter.x0 + 0.06, 2.35, S.shelter.z1, { kind: 'shelter', opaque: false, surface: 'metal' });
solid('stop_bench', S.bench.x0, CURB, S.bench.z0, S.bench.x1, S.bench.y, S.bench.z1, { kind: 'shelter' });
solid('luther', S.luther.x - 0.27, 0, S.luther.z - 0.27, S.luther.x + 0.27, 1.95, S.luther.z + 0.27, { kind: 'npc', opaque: false });
solid('devin', DEVIN.x - 0.27, 0, 7.36, DEVIN.x + 0.27, 1.95, 7.95, { kind: 'npc', opaque: false });
solid('trash_drum', DRUM.x - 0.29, CURB, DRUM.z - 0.29, DRUM.x + 0.29, CURB + 0.86, DRUM.z + 0.29, { kind: 'drum', surface: 'metal' });
solid('pub_ledge', PUB.ledge.x0, PUB.ledge.y - 0.09, PUB.ledge.z0, PUB.ledge.x1, PUB.ledge.y, PUB.ledge.z1, { kind: 'ledge' });

// Back lot.
solid('lot_wall_n', -17.3, 0, -34.3, 14.3, 3.4, -34, { kind: 'lotwall' });
solid('lot_wall_w', -17.3, 0, -34, -17, 3.4, -20, { kind: 'lotwall' });
solid('lot_wall_e', 14, 0, -34, 14.3, 3.4, -20, { kind: 'lotwall' });

// Breaker enclosure. Too tall to climb from outside; crates inside get you back out.
const E = PROPS.enclosure;
solid('encl_e', E.x1 - 0.05, 0, E.z0, E.x1 + 0.05, E.h, E.z1, { kind: 'chainlink', opaque: false, surface: 'metal' });
solid('encl_n', E.x0, 0, E.z0 - 0.05, E.x1, E.h, E.z0 + 0.05, { kind: 'chainlink', opaque: false, surface: 'metal' });
solid('encl_w', E.x0 - 0.05, 0, E.z0, E.x0 + 0.05, E.h, E.z1, { kind: 'chainlink', opaque: false, surface: 'metal' });
solid('crate_low', -7.6, 0, -25.9, -6.5, 0.8, -24.8, { kind: 'crate' });
solid('crate_high', -6.4, 0, -25.9, -5.2, 1.6, -24.7, { kind: 'crate' });

// Alley.
const D = PROPS.dumpster;
solid('dumpster', D.x0, 0, D.z0, D.x1, D.h, D.z1, { kind: 'dumpster', surface: 'metal' });
solid('barrel', -4.34, 0, -10.74, -3.66, 0.95, -10.06, { kind: 'barrel', surface: 'metal' });
solid('pallets', -4.9, 0, -19.6, -3.8, 0.55, -18.4, { kind: 'crate' });

// Fire escape.
const L = PROPS.landing;
const W = PROPS.catwalk;
solid('landing', L.x0, L.y - 0.1, L.z0, L.x1, L.y, L.z1, { kind: 'grate', opaque: false, surface: 'metal' });
solid('catwalk', W.x0, W.y - 0.1, W.z0, W.x1, W.y, W.z1, { kind: 'grate', opaque: false, surface: 'metal' });
solid('rail_e', L.x1 - 0.05, L.y, W.z0, L.x1, L.y + 1, L.z1, { kind: 'rail', opaque: false, surface: 'metal' });
solid('rail_n', W.x0, W.y, W.z0, W.x1, W.y + 1, W.z0 + 0.05, { kind: 'rail', opaque: false, surface: 'metal' });

// Cellar shell. The bulkhead and cage gate are removed at runtime when opened.
const H = HATCH;
solid('bulkhead', H.x0 - 0.12, 0, H.z0 - 0.1, H.x1 + 0.12, 0.9, H.z1, { kind: 'bulkhead', surface: 'metal' });
for (const [side, x] of [['w', H.x0 - 0.12], ['e', H.x1]]) solid(`hatch_cheek_${side}`, x, 0, -21.6, x + 0.12, 0.6, -20, { kind: 'cheek' });
solid('stair_w', H.x0 - 0.3, -3.3, H.z0 - 0.3, H.x0, 0, -19.3, { kind: 'earth' });
solid('stair_e', H.x1, -3.3, H.z0 - 0.3, H.x1 + 0.3, 0, -19.3, { kind: 'earth' });
solid('stair_n', H.x0, -3.3, H.z0 - 0.3, H.x1, 0, H.z0, { kind: 'earth' });
export const STAIRS = { count: 10, rise: 0.3, run: 0.4 };
for (let i = 0; i < STAIRS.count; i++) {
  const z = H.z0 + i * STAIRS.run;
  solid(`stair_${i}`, H.x0, -3.3, z, H.x1, -STAIRS.rise * (i + 1), z + STAIRS.run, { kind: 'stair' });
}
solid('cellar_n1', 0.7, -3.3, -19.3, H.x0, 0, -19, { kind: 'cellarwall' });
solid('cellar_n2', H.x1, -3.3, -19.3, 9.3, 0, -19, { kind: 'cellarwall' });
solid('cellar_s', 0.7, -3.3, -11, 9.3, 0, -10.7, { kind: 'cellarwall' });
solid('cellar_w', 0.7, -3.3, -19, 1, 0, -11, { kind: 'cellarwall' });
solid('cellar_e', 9, -3.3, -19, 9.3, 0, -11, { kind: 'cellarwall' });
solid('cellar_ceiling', 0.7, -0.3, -19.3, 9.3, -0.02, -10.7, { kind: 'cellarceiling' });
solid('trunk', 1.2, -3, -13.2, 2.8, -2.35, -12.1, { kind: 'trunk' });
solid('shelf', 5.4, -3, -18.95, 8.8, -1.1, -18.4, { kind: 'shelf' });

const C = PROPS.cage;
solid('cage_w', C.x0 - 0.04, -3, C.z0, C.x0 + 0.04, -0.3, C.z1, { kind: 'bars', opaque: false, surface: 'metal' });
solid('cage_n1', C.x0, -3, C.z0 - 0.04, C.gate0, -0.3, C.z0 + 0.04, { kind: 'bars', opaque: false, surface: 'metal' });
solid('cage_n2', C.gate1, -3, C.z0 - 0.04, C.x1, -0.3, C.z0 + 0.04, { kind: 'bars', opaque: false, surface: 'metal' });
solid('cage_gate', C.gate0, -3, C.z0 - 0.04, C.gate1, -0.3, C.z0 + 0.04, { kind: 'gate', opaque: false, surface: 'metal' });

// Street furniture.
for (const [i, s] of STREETLIGHTS.entries()) {
  solid(`pole_${i}`, s.x - 0.1, 0, s.z - 0.1, s.x + 0.1, 6, s.z + 0.1, { kind: 'pole', opaque: false, surface: 'metal' });
}
for (const [i, c] of CARS.entries()) {
  solid(`car_${i}`, c.x - c.len / 2, 0, c.z - c.wid / 2, c.x + c.len / 2, 0.95, c.z + c.wid / 2, { kind: 'car', surface: 'metal' });
}
parkSedan(solid, HOWARD_CAR);
for (const [i, x] of PROPS.stoops.entries()) for (const s of [-1, 1]) solid(`stoop_${i}${s < 0 ? 'w' : 'e'}`, x + s * 1.05 - 0.03, CURB, -8, x + s * 1.05 + 0.03, CURB + 1, -7.1, { kind: 'rail', opaque: false, surface: 'metal' });

// The union hall roof: brick on the sides that face nothing, and the tag hut.
const U = PROPS.hut;
const roof = U.y;
solid('union_parapet_e', 39.7, roof, 8, 40, roof + 1.7, 20, { kind: 'lotwall' });
solid('union_parapet_s', 27, roof, 19.7, 39.7, roof + 1.7, 20, { kind: 'lotwall' });
const tin = { kind: 'corrugated', surface: 'metal' };
solid('hut_n', U.x0, roof, U.z0, U.x1, roof + U.h, U.z0 + 0.15, tin);
solid('hut_s', U.x0, roof, U.z1 - 0.15, U.x1, roof + U.h, U.z1, tin);
solid('hut_e', U.x1 - 0.15, roof, U.z0, U.x1, roof + U.h, U.z1, tin);
solid('hut_w1', U.x0, roof, U.z0, U.x0 + 0.15, roof + U.h, U.door0, tin);
solid('hut_w2', U.x0, roof, U.door1, U.x0 + 0.15, roof + U.h, U.z1, tin);
solid('hut_w3', U.x0, roof + 2.1, U.door0, U.x0 + 0.15, roof + U.h, U.door1, tin);
solid('hut_roof', U.x0 - 0.15, roof + U.h, U.z0 - 0.15, U.x1 + 0.15, roof + U.h + 0.1, U.z1 + 0.15, { kind: 'roof' });
solid('hut_bench', 35.5, roof, U.z0 + 0.15, 37.2, roof + 0.8, U.z0 + 0.75, { kind: 'counter' });
solid('union_stack', 30, roof, 14.6, 30.5, roof + 1.2, 15.1, { kind: 'invisible' });
solid('utility_pole', -5.52, 0, -7.72, -5.28, 7.3, -7.48, { kind: 'utility', opaque: false });
for (const [i, [x, z]] of PROPS.poles.entries()) solid(`line_pole_${i}`, x - 0.15, 0, z - 0.15, x + 0.15, 8, z + 0.15, { kind: 'utility', opaque: false });
const T = PROPS.truck;
solid('truck', T.x - 0.95, 0, T.z - 2.4, T.x + 0.95, 1.1, T.z + 2.4, { kind: 'truck', surface: 'metal' });
const R = PROPS.tires;
solid('tires', R.x - 0.4, 0, R.z - 0.4, R.x + 0.4, 0.5, R.z + 0.4, { kind: 'tires' });
const P = PROPS.payphone;
solid('payphone', P.x - 0.4, 0, P.z - 0.3, P.x + 0.4, 2.1, P.z + 0.42, { kind: 'payphone', surface: 'metal' });
const N = PROPS.locals;
solid('local_walt', N.x - 0.85, 0, N.z - 0.25, N.x - 0.35, 1.8, N.z + 0.25, { kind: 'npc', opaque: false });
solid('local_denny', N.x + 0.35, 0, N.z - 0.25, N.x + 0.85, 1.8, N.z + 0.25, { kind: 'npc', opaque: false });

export const COLLIDERS = colliders;

// Overhead cable: from the pole feed, past the fire escape, down to the dead breaker box...
export const CABLE_FEED = [
  [-5.4, 7.2, -7.6], [-4.7, 6.3, -14.2], [-4.75, 5.9, -20.1], [-8.2, 5.2, -20.4], [-10.9, 4.4, -20.25], [-11, 1.9, -20.2],
];
// ...and from the box to the heat tape on the bulkhead.
export const CABLE_LOAD = [
  [-10.8, 1.9, -20.2], [-10.7, 3.4, -20.25], [-4.9, 3.5, -20.3], [0.2, 3.7, -20.25], [2.7, 3.2, -20.2], [2.8, 1.0, -20.4], [3.4, 0.62, -21.6],
];
