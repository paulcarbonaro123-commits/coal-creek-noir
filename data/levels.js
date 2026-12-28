// The campaign, in order. Each entry is everything the engine needs to stand a level up.
import { MOVES, movesBefore, movesFor, STARTING_KEEPSAKES } from './gear.js';
import {
  CASSETTES, COLLIDERS, GROUND, HOWARD_CAR, LOOKOUT, PLAYER_START, RESPAWN, SNOW, STREET_CIPHERS, STREET_GUARDS, STREET_INTERIORS, STREET_LADDERS, STREET_PICKUPS, STREET_PIPES,
} from './map.js';
import {
  DEPOT_CAR, DEPOT_CASSETTES, DEPOT_CIPHERS, DEPOT_COLLIDERS, DEPOT_GROUND, DEPOT_GUARDS, DEPOT_INTERIORS, DEPOT_NAV, DEPOT_PICKUPS, DEPOT_PIPES, DEPOT_SNOW,
} from './depot.js';
import {
  YARD_CAR, YARD_CASSETTES, YARD_CIPHERS, YARD_COLLIDERS, YARD_GROUND, YARD_GUARDS, YARD_INTERIORS, YARD_LADDERS, YARD_NAV, YARD_PICKUPS, YARD_PIPES, YARD_SNOW,
} from './towyard.js';

export const LEVELS = [
  {
    id: 'street', number: 1, name: 'Coal Street', card: 'Coal Street', sub: 'Marrow Creek, Pennsylvania. Tuesday, 8:52 PM.',
    ground: GROUND, snow: SNOW, colliders: COLLIDERS, ladders: STREET_LADDERS, pipes: STREET_PIPES, car: HOWARD_CAR, interiors: STREET_INTERIORS,
    start: PLAYER_START, respawn: RESPAWN, nav: LOOKOUT, guards: STREET_GUARDS,
    cassettes: CASSETTES, pickups: STREET_PICKUPS, ciphers: STREET_CIPHERS, fogScale: 0.8,
    grants: { revolver: 1, lamp: 0, gloves: false }, next: 'depot', lead: 'find_hatch', weather: 'anthracite_fog',
  },
  {
    id: 'depot', number: 2, name: 'Bus Depot & Railyard', card: 'Coal Creek Bus Depot', sub: 'Edge of downtown. Wednesday, 12:15 AM.',
    ground: DEPOT_GROUND, snow: DEPOT_SNOW, colliders: DEPOT_COLLIDERS, ladders: [], pipes: DEPOT_PIPES, car: DEPOT_CAR, interiors: DEPOT_INTERIORS,
    start: { x: -29.4, y: 0, z: 18.6, yaw: -Math.PI / 2 }, respawn: { x: -24, y: 0, z: 19, yaw: -Math.PI / 2 }, nav: DEPOT_NAV, guards: DEPOT_GUARDS,
    cassettes: DEPOT_CASSETTES, pickups: DEPOT_PICKUPS, ciphers: DEPOT_CIPHERS, fogScale: 0.72,
    grants: { revolver: 2, lamp: 0, gloves: true }, next: 'towyard', lead: 'depot_jess', weather: 'sleet_needle',
  },
  {
    id: 'towyard', number: 3, name: 'Renewal Tow-Yard', boss: true, card: "The Mayor's Renewal Tow-Yard", sub: 'End of the dirt road. Wednesday, 2:50 AM.',
    ground: YARD_GROUND, snow: YARD_SNOW, colliders: YARD_COLLIDERS, ladders: YARD_LADDERS, pipes: YARD_PIPES, car: YARD_CAR, interiors: YARD_INTERIORS,
    start: { x: -31, y: 0, z: 20, yaw: -Math.PI / 2 }, respawn: { x: -24, y: 0, z: 19, yaw: -Math.PI / 2 }, nav: YARD_NAV, guards: YARD_GUARDS,
    cassettes: YARD_CASSETTES, pickups: YARD_PICKUPS, ciphers: YARD_CIPHERS, fogScale: 0.78,
    grants: { revolver: 2, lamp: 2, gloves: true }, next: null, lead: 'yard_miles', weather: 'ridge_whiteout',
  },
];

export const levelById = (id) => {
  const level = LEVELS.find((l) => l.id === id);
  if (!level) throw new Error(`Unknown level: ${id}`);
  return level;
};

/**
 * What Howard carries into a level: at least what the story has given him by then.
 * `jump` is a level picked from the menu, which also hands him the climbing gloves and the moves of every
 * level before it. On foot he earns those. `carried.allMoves` is the playtest switch in Settings.
 */
export function loadout(level, carried = {}, jump = true) {
  const claimed = [...(carried.claimed ?? [])];
  return {
    revolver: Math.max(level.grants.revolver, carried.revolver ?? 0),
    lamp: Math.max(level.grants.lamp, carried.lamp ?? 0),
    gloves: Boolean(carried.gloves) || claimed.includes('gloves') || (jump && level.grants.gloves),
    tapes: [...(carried.tapes ?? [])], // cassette ids
    moves: Object.keys(MOVES).filter((id) => carried.allMoves || (carried.moves ?? []).includes(id)
      || movesFor(carried.tapes ?? []).includes(id) || (jump && movesBefore(level.id).includes(id))),
    shells: Math.max(6, carried.shells ?? 0),
    claimed, // trunk milestones already collected
    keepsakes: [...(carried.keepsakes ?? STARTING_KEEPSAKES)],
    pockets: [...(carried.pockets ?? STARTING_KEEPSAKES)],
    reserve: Math.max(24, carried.reserve ?? 0),
    clues: [...(carried.clues ?? [])], // what is pinned to the suspect board
    footage: [...(carried.footage ?? [])], // video tapes he has watched
  };
}
