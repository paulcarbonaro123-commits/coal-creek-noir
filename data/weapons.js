// Evolutions, not stats. Each version changes the silhouette and unlocks a verb.
export const REVOLVER = {
  1: {
    name: 'Service .38',
    rounds: 6,
    fireDelay: 0.42,
    reloadTime: 2.1,
    recoil: 0.055,
    noiseRadius: 45,
    shattersPadlocks: false,
    sound: 'shot_38',
  },
  2: {
    name: 'Coal-Town .357 Custom',
    rounds: 6,
    fireDelay: 0.55,
    reloadTime: 1.9,
    recoil: 0.1,
    noiseRadius: 60,
    shattersPadlocks: true,
    sound: 'shot_357',
  },
};

export const MAX_VERSION = 2;
export const RESERVE_ROUNDS = 24;

// Seconds from the start of the evolution sequence.
export const EVOLUTION_TIMELINE = {
  chamberIn: 0.0, // gameplay dims, wireframe chamber fades up
  wireframe: 1.6, // solid V1 dissolves to wireframe, spin accelerates
  barrel: 3.4, // extended barrel flies in and snaps on
  sight: 4.2, // rib and front sight
  grip: 5.0, // taped grip wraps on
  flash: 6.0, // white flash, model turns solid
  title: 6.4, // "EVOLVED" card
  done: 10.0, // returns to gameplay by itself
};

export const EVOLUTION_CARD = {
  heading: 'EVOLVED: Coal-Town .357 Custom (V2)',
  detail: 'Shatters Heavy Padlocks',
};
