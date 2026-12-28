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
  3: {
    name: 'Ported Subsonic .357',
    rounds: 6,
    fireDelay: 0.5,
    reloadTime: 1.9,
    recoil: 0.06,
    noiseRadius: 13,
    shattersPadlocks: true,
    quiet: true, // nobody across the street looks up
    sound: 'shot_subsonic',
  },
};

/** Weapon slot 3. Not a version of the revolver: a different argument altogether. */
export const COACHMAN = {
  name: 'Sawed-Off "Coachman"', rounds: 2, reserve: 12, pellets: 9, spread: 0.085, range: 26,
  fireDelay: 0.34, reloadTime: 2.0, recoil: 0.2, noiseRadius: 75, shattersPadlocks: true, sound: 'coachman_shot',
};

/** Hands and boots. `strike` is the moment it lands, in seconds after the key. */
export const MELEE = {
  kick: { key: 'KeyV', reach: 2.3, width: 0.55, strike: 0.17, length: 0.62, cooldown: 0.95, damage: 0.5, shove: 7.5, stagger: 2.6, noiseRadius: 24 },
  hook: { key: 'KeyQ', reach: 1.9, width: 0.6, strike: 0.13, length: 0.74, cooldown: 1.2, damage: 0, shove: 1.4, stagger: 6, noiseRadius: 3.5 },
};
/** A guard shoved this hard into something solid stays down longer. */
export const WALL_SLAM = 1.8;

/** Damage is in guard-sized helpings: most guards take two. */
export const DAMAGE = { body: 1, head: 2, pellet: 0.34 };

// The other tool. V1 lights a wall. V2 reads it, and can put the lights out.
export const LAMP = {
  1: { name: 'Forensic Pocket Lamp', color: 0xffe0a8, intensity: 42, angle: 0.36, range: 15, reveals: false, pulse: false },
  2: { name: 'Overclocked Arc-Lamp', color: 0x9f94ff, intensity: 90, angle: 0.44, range: 22, reveals: true, pulse: true },
};
export const PULSE = { range: 15, cooldown: 2.6, dazzle: 6 };

export const MAX_VERSION = 3;
export const RESERVE_ROUNDS = 24;

// Seconds from the start of the evolution sequence.
export const EVOLUTION_TIMELINE = {
  chamberIn: 0.0, // gameplay dims, wireframe chamber fades up
  wireframe: 1.6, // solid V1 dissolves to wireframe, spin accelerates
  barrel: 3.4, // extended barrel flies in and snaps on
  sight: 4.2, // rib and front sight
  grip: 5.0, // taped grip wraps on
  flash: 6.0, // white flash, model turns solid
  title: 6.4, // the "EVOLVED" card
  done: 10.0, // returns to gameplay by itself
};

export const EVOLUTION_CARDS = {
  revolver: { heading: 'EVOLVED: Coal-Town .357 Custom (V2)', detail: 'Shatters Heavy Padlocks' },
  revolver3: { heading: 'EVOLVED: Ported Subsonic Cylinder (V3)', detail: 'Says It Quietly' },
  gloves: { heading: "UNLOCKED: Lineman's Pipe-Grip Gloves", detail: 'Climbs Standpipes (Hold E)' },
  kick: { heading: 'LEARNED: Breaching Boot-Kick', detail: 'Splinters Nailed Doors and Crates (V)' },
  hook: { heading: 'LEARNED: Jersey Collar-Hook & Disarm', detail: 'Quiet, Close, and Now It\'s On the Floor (Q)' },
  coachman: { heading: 'UNLOCKED: Sawed-Off "Coachman" 12-Gauge', detail: 'Weapon Slot 3. Blasts Heavy Padlocks (3)' },
  lamp: { heading: 'EVOLVED: Overclocked Arc-Lamp (V2)', detail: 'Reads Hidden Ink. Blows Out Lights (F)' },
};
export const SKIP_PROMPT = '[SPACE] Skip Cutscene';
