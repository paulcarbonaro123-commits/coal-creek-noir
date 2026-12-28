// Eighteen days of weather in March 2026, late winter to the thaw, and the two turns Chapter 1's own night takes.
// Plain numbers: src/world/weatherSystem.js blends them and hangs the icicles, src/world/environment.js draws the air.
//   fog      multiplies the level's fog, and tint pulls its color (rgb 0..1) by `mix`
//   snow     what falls: how many of the flakes, how fast (m/s), the wind that carries them, size, opacity
//   grip     how well shoes hold, 1 is dry
//   muffle   how much of a footstep the weather swallows, 0..1
//   roar     how much of a gunshot it swallows, 0..1
//   reach    how far an outdoor lamp gets, 1 is a clear night
//   wet      sheen on the ground. grime: how gray the snow is. melt: how much of it has gone. thaw: ruts and mud showing
//   rime     snow blown thin over bare ground
//   icicles  how long they are. drip: how fast the eaves run. knock: how hard the boilers are working
//   dawn     0 is whatever hour it is, 1 is a clear morning. birds: who has come back
//   wind     loudness of the wind. loop: the sound of the rest of it, and how loud
export const WEATHER = {
  ch1_hard_freeze: {
    name: 'Anthracite Freezing Fog', when: 'Hard freeze, early March', season: true,
    fog: 2.5, tint: [0.25, 0.255, 0.26], mix: 0.78, ambient: 0.95,
    snow: { amount: 0.09, fall: 0.45, wind: [0.25, 0.1], size: 0.055, opacity: 0.5 }, grip: 1, muffle: 0, roar: 0, reach: 1,
    wet: 0, rime: 0, grime: 0, melt: 0, thaw: 0, icicles: 1, drip: 0, knock: 1, dawn: 0, birds: 0, wind: 0.22, loop: 'fog_loop', volume: 0.35,
  },
  ch2_dirty_slush_thaw: {
    name: 'Dirty Slush Thaw', when: 'Thaw, second week of March', season: true,
    fog: 1.2, tint: [0.19, 0.19, 0.185], mix: 0.5, ambient: 1.05,
    snow: { amount: 0.08, fall: 5.5, wind: [0.6, 0.2], size: 0.02, opacity: 0.35 }, grip: 0.62, muffle: 0, roar: 0, reach: 1,
    wet: 0.95, rime: 0, grime: 1, melt: 0.4, thaw: 1, icicles: 0.55, drip: 1, knock: 0.3, dawn: 0, birds: 0, wind: 0.15, loop: 'slush_loop', volume: 0.42,
  },
  ch3_ridge_blizzard: {
    name: 'Ridge Whiteout', when: 'Blizzard, mid-March', season: true,
    fog: 3.7, tint: [0.5, 0.53, 0.58], mix: 0.88, ambient: 1.12,
    snow: { amount: 1, fall: 2.6, wind: [8.6, 3.2], size: 0.1, opacity: 0.85 }, grip: 0.85, muffle: 0.35, roar: 0.55, reach: 0.64,
    wet: 0, rime: 1, grime: 0, melt: 0, thaw: 0, icicles: 1, drip: 0, knock: 0.6, dawn: 0, birds: 0, wind: 0.42, loop: 'whiteout_loop', volume: 0.7,
  },
  epilogue_spring_thaw: {
    name: 'First Morning of Spring', when: 'Case closed', season: true,
    fog: 1, tint: [0.8, 0.76, 0.66], mix: 0, ambient: 1,
    snow: { amount: 0, fall: 0.5, wind: [0.2, 0.1], size: 0.03, opacity: 0 }, grip: 1, muffle: 0, roar: 0, reach: 1,
    wet: 0.6, rime: 0, grime: 0.12, melt: 0.8, thaw: 0.7, icicles: 0.4, drip: 0.6, knock: 0, dawn: 1, birds: 1, wind: 0.05, loop: 'spring_loop', volume: 0.3,
  },

  // Level 2's own night: the squall it opens on, and what it turns to.
  sleet_needle: {
    name: 'Sleet-Needle Squall', when: 'Level 2', season: false,
    fog: 1.3, tint: [0.13, 0.16, 0.2], mix: 0.45, ambient: 0.95,
    snow: { amount: 0.6, fall: 8.5, wind: [5.2, 1.6], size: 0.042, opacity: 0.8 }, grip: 0.92, muffle: 0.25, roar: 0.1, reach: 1,
    wet: 0.3, rime: 0, grime: 0, melt: 0, thaw: 0, icicles: 0.9, drip: 0, knock: 0, dawn: 0, birds: 0, wind: 0.3, loop: 'sleet_loop', volume: 0.5,
  },
  black_ice_thaw: {
    name: 'Black-Ice Thaw', when: 'Level 2, later', season: false,
    fog: 0.72, tint: [0.09, 0.11, 0.15], mix: 0.3, ambient: 1.08,
    snow: { amount: 0.23, fall: 6, wind: [0.4, 0.1], size: 0.026, opacity: 0.5 }, grip: 0.42, muffle: 0, roar: 0, reach: 1,
    wet: 1, rime: 0, grime: 0.3, melt: 0.15, thaw: 0, icicles: 0.8, drip: 0.35, knock: 0, dawn: 0, birds: 0, wind: 0.15, loop: 'thaw_loop', volume: 0.4,
  },
};
/** The four seasons, in campaign order. These are what W and Settings go through. */
export const WEATHER_ORDER = Object.keys(WEATHER).filter((id) => WEATHER[id].season);
/** The next one along, for the debug key. */
export const nextWeather = (id) => WEATHER_ORDER[(WEATHER_ORDER.indexOf(id) + 1) % WEATHER_ORDER.length];

/**
 * Where the seasons show, by level.
 *   eaves    tin that drips and grows icicles: [x0, z0, x1, z1, y]
 *   boilers  iron that knocks in a hard freeze: [x, y, z]
 *   ruts     where something heavy went through before the freeze: [x0, z0, x1, z1]
 *   nails    brass survey nails, for buildings that are not for sale: [x, z]
 */
export const SEASON_SPOTS = {
  street: {
    eaves: [[5.5, 6.96, 16.5, 6.96, 2.88], [-11.5, 6.88, 1.5, 6.88, 2.95], [14, -7.62, 27, -7.62, 6.38], [-3.6, -20, -3.6, -14, 3.95], [-9, -21.42, -5, -21.42, 3.95]],
    boilers: [[14.1, 1.4, 8.6], [31.2, 0.4, 9.2]],
    ruts: [[22.6, 6.4, 22.6, 35], [-13.5, -27.5, 12.5, -26.4]],
    nails: [[20.1, 10.6], [26.4, 17], [-6.4, -21.9], [11.8, -21.4]],
  },
  depot: {
    eaves: [[-4, 10.22, 4, 10.22, 3.03], [-20, -13.52, 20, -13.52, 3.41]],
    boilers: [[27, 1.4, -2.3]],
    ruts: [[15, -9.6, 43, -8.6]],
    nails: [[30.8, -5.7], [15.2, -11.4], [28.4, -12.2]],
  },
  towyard: {
    eaves: [[12, 14.72, 26, 14.72, 4.58], [-15.5, -36, -15.5, -14, 7.8], [15.5, -36, 15.5, -14, 7.8]],
    boilers: [[14.3, 0.8, -18.6]],
    ruts: [[-33, 19.4, 33, 19], [3, 12, 5.4, -13]],
    nails: [[-30.5, 14.9], [32.8, 15.2], [-13.2, -12.6], [10.8, 12.9]],
  },
};
