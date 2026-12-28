// What the town hangs up, and what the other side paints. Plain data, drawn by src/world/symbols.js.
// The lore behind each piece is in vault/02_Lore_and_Rituals.

/** The four colors the night is allowed. */
export const PALETTE = {
  crimson: 0xff2a3c, // neon, tail-lights
  oxblood: 0x8a2024, // cloth
  verdigris: 0x4f8c7c, // copper trim, bridge steel, boxcars
  amber: 0xffa23c, // streetlamps, barroom glass
  violet: 0xb48cff, // ink only the V2 lamp can read
};

const CURB = 0.15;
const FLOOR = 0.15;

/**
 * ribbons: red cloth knotted at `at`, tails falling on the `n` side. `fade` 0 new .. 1 pink.
 * salt: a line across a threshold, centered at `at`, running along `axis`.
 * stencils: an upside-down miner's lamp and three brass survey nails.
 * boards: a hook board. `brass` lists the hooks with a tag still on them, `old` the honest ones, gone green.
 * billboards: center of the panel, the way it faces, and how far its legs run down.
 * pools: color lying on wet ground. Each follows the nearest lamp within reach, if there is one.
 */
export const RITUALS = {
  street: {
    whistle: 70,
    ribbons: [
      { at: [-35.05, CURB + 1, -7.35], n: [0, 1], fade: 0.7 },
      { at: [-32.95, CURB + 1, -7.6], n: [1, 0], fade: 0.2 },
      { at: [-32.95, CURB + 1, -7.3], n: [1, 0], fade: 0.9 },
      { at: [32.45, CURB + 1, -7.4], n: [-1, 0], fade: 0.5 },
      { at: [34.55, CURB + 1, -7.3], n: [0, 1], fade: 0.1 },
      { at: [27, 1.6, 21.2], n: [-1, 0], fade: 0.8 },
    ],
    salt: [
      { at: [-22.5, CURB, -7.45], axis: 'x', len: 1.9 },
      { at: [-34, CURB, -7.4], axis: 'x', len: 1.7 },
      { at: [33.5, CURB, -7.4], axis: 'x', len: 1.7 },
    ],
    stencils: [
      { at: [-4.98, 1.7, -9.7], n: [1, 0], size: 0.8 },
      { at: [6, 1.6, -20.02], n: [0, -1], size: 0.75 },
    ],
    boards: [{ at: [37.45, 9.85, 13.7], n: [-1, 0], w: 1.7, h: 0.95, hooks: [7, 3], brass: [6], old: [8, 9, 12, 14, 16, 19], bulb: [35.6, 10.35, 13.7], zone: 'hut' }],
    billboards: [
      { at: [20.5, 8.9, -9.3], n: [0, 1], w: 7.6, h: 3.8, legs: 2.4 },
      { at: [-33, 8.5, 9.4], n: [0, -1], w: 7, h: 3.5, legs: 2.3 },
    ],
    pools: [
      { at: [30.05, 5.8], size: [5.6, 4], color: 'amber', opacity: 0.28, y: CURB + 0.02 },
      { at: [36.95, 5.8], size: [5.6, 4], color: 'amber', opacity: 0.28, y: CURB + 0.02 },
      { at: [-5, 1.4], size: [12, 8], color: 'crimson', opacity: 0.32 },
    ],
  },
  depot: {
    whistle: 80,
    ribbons: [
      { at: [-26, 1.5, 23.95], n: [0, -1], fade: 0.6 },
      { at: [-24.6, 1.35, 23.95], n: [0, -1], fade: 0.15 },
      { at: [-23.4, 1.6, 23.95], n: [0, -1], fade: 0.9 },
      { at: [-6, FLOOR + 1.3, -12.5], n: [0, 1], fade: 0.4 },
    ],
    salt: [{ at: [0, FLOOR, 8.5], axis: 'x', len: 3 }],
    stencils: [
      { at: [-17.2, 2.4, -20.62], n: [0, 1], size: 0.95 },
      { at: [5.9, 1.8, -8.02], n: [0, -1], size: 0.75 },
    ],
    boards: [{ at: [-31.96, 5.65, 11.2], n: [1, 0], w: 1.6, h: 0.9, hooks: [7, 3], brass: [2, 5], old: [10, 13, 17], bulb: [-31.5, 6.45, 11.2] }],
    billboards: [{ at: [25.5, 3.5, 22.6], n: [0, -1], w: 6.6, h: 3.3, legs: 1.9 }],
    pools: [
      { at: [-17.4, 16.6], size: [7, 5], color: 'crimson', opacity: 0.42 },
      { at: [0, 12.6], size: [11, 5], color: 'verdigris', opacity: 0.36 },
      { at: [-5.6, 10.2], size: [8, 4.4], color: 'amber', opacity: 0.2, y: FLOOR + 0.02 },
      { at: [5.6, 10.2], size: [8, 4.4], color: 'amber', opacity: 0.2, y: FLOOR + 0.02 },
      { at: [-25.1, -18.6], size: [6, 5], color: 'crimson', opacity: 0.34, y: 0.1 },
    ],
  },
  towyard: {
    whistle: 75,
    ribbons: [
      { at: [-22, 2.86, 8.02], n: [0, 1], fade: 0.25, mirror: true },
      { at: [-14, 1.5, 13.4], n: [1, 0], fade: 0.6 },
      { at: [-24.6, 1.6, 14.06], n: [0, 1], fade: 0.9 },
    ],
    salt: [{ at: [-17, 0, 13.5], axis: 'x', len: 2.6 }],
    stencils: [
      { at: [-4.75, 1.8, -13.98], n: [0, 1], size: 0.8 },
      { at: [19.6, 1.8, 14.32], n: [0, 1], size: 0.75 },
    ],
    boards: [{ at: [15.04, 6.25, -21.9], n: [1, 0], w: 1.6, h: 0.9, hooks: [7, 3], brass: [3], old: [15], bulb: [15.5, 7.05, -21.9] }],
    billboards: [{ at: [-19, 5.2, 28], n: [0, -1], w: 7.4, h: 3.7, legs: 3.4 }],
    pools: [
      { at: [10.4, 16.4], size: [6, 5], color: 'crimson', opacity: 0.38 },
      { at: [7.4, 18.2], size: [5.4, 5], color: 'amber', opacity: 0.2 },
      { at: [-9, -12.4], size: [9, 4.4], color: 'amber', opacity: 0.3 },
      { at: [9, -12.4], size: [9, 4.4], color: 'amber', opacity: 0.3 },
    ],
  },
};
