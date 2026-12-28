// Four kinds of bad night. Plain numbers: src/engine/environment.js draws them, src/engine/weather.js blends them.
//   fog      multiplies the level's fog, and tint pulls its color (rgb 0..1) by `mix`
//   snow     what falls: how many of the flakes, how fast (m/s), the wind that carries them, size, opacity
//   grip     how well shoes hold, 1 is dry
//   muffle   how much of a footstep the weather swallows, 0..1
//   loop     the sound of it, and how loud
export const WEATHER = {
  anthracite_fog: {
    name: 'Anthracite Freezing Fog', fog: 2.5, tint: [0.25, 0.255, 0.26], mix: 0.78, ambient: 0.95,
    snow: { amount: 0.14, fall: 0.45, wind: [0.25, 0.1], size: 0.055, opacity: 0.5 }, grip: 1, muffle: 0, loop: 'fog_loop', volume: 0.35,
  },
  sleet_needle: {
    name: 'Sleet-Needle Squall', fog: 1.3, tint: [0.13, 0.16, 0.2], mix: 0.45, ambient: 0.95,
    snow: { amount: 0.9, fall: 8.5, wind: [5.2, 1.6], size: 0.042, opacity: 0.8 }, grip: 0.92, muffle: 0.25, loop: 'sleet_loop', volume: 0.5,
  },
  black_ice_thaw: {
    name: 'Black-Ice Thaw', fog: 0.72, tint: [0.09, 0.11, 0.15], mix: 0.3, ambient: 1.08,
    snow: { amount: 0.35, fall: 6, wind: [0.4, 0.1], size: 0.026, opacity: 0.5 }, grip: 0.42, muffle: 0, loop: 'thaw_loop', volume: 0.4,
  },
  ridge_whiteout: {
    name: 'Ridge Whiteout', fog: 2.3, tint: [0.4, 0.43, 0.48], mix: 0.8, ambient: 1.12,
    snow: { amount: 1, fall: 2.3, wind: [6.5, 2.4], size: 0.085, opacity: 0.85 }, grip: 0.85, muffle: 0.35, loop: 'whiteout_loop', volume: 0.55,
  },
};
export const WEATHER_ORDER = Object.keys(WEATHER);
/** The next one along, for the debug key. */
export const nextWeather = (id) => WEATHER_ORDER[(WEATHER_ORDER.indexOf(id) + 1) % WEATHER_ORDER.length];
