// The campaign, in order. Each entry is everything the engine needs to stand a level up.
import {
  CASSETTES, COLLIDERS, GROUND, LOOKOUT, PLAYER_START, RESPAWN, SNOW, STREET_GUARDS, STREET_INTERIORS, STREET_LADDERS,
} from './map.js';
import {
  DEPOT_CASSETTES, DEPOT_CIPHERS, DEPOT_COLLIDERS, DEPOT_GROUND, DEPOT_GUARDS, DEPOT_INTERIORS, DEPOT_NAV, DEPOT_PICKUPS, DEPOT_SNOW,
} from './depot.js';
import {
  YARD_CASSETTES, YARD_CIPHERS, YARD_COLLIDERS, YARD_GROUND, YARD_GUARDS, YARD_INTERIORS, YARD_LADDERS, YARD_NAV, YARD_PICKUPS, YARD_SNOW,
} from './towyard.js';

export const LEVELS = [
  {
    id: 'street', number: 1, name: 'Coal Street', card: 'Coal Street', sub: 'Marrow Creek, Pennsylvania. Tuesday, 9:40 PM.',
    ground: GROUND, snow: SNOW, colliders: COLLIDERS, ladders: STREET_LADDERS, interiors: STREET_INTERIORS,
    start: PLAYER_START, respawn: RESPAWN, nav: LOOKOUT, guards: STREET_GUARDS,
    cassettes: CASSETTES, pickups: [], ciphers: [], fogScale: 0.8,
    grants: { revolver: 1, lamp: 0 }, next: 'depot', lead: 'find_hatch',
  },
  {
    id: 'depot', number: 2, name: 'Bus Depot & Railyard', card: 'Coal Creek Bus Depot', sub: 'Edge of downtown. Wednesday, 12:15 AM.',
    ground: DEPOT_GROUND, snow: DEPOT_SNOW, colliders: DEPOT_COLLIDERS, ladders: [], interiors: DEPOT_INTERIORS,
    start: { x: -29.4, y: 0, z: 18.6, yaw: -Math.PI / 2 }, respawn: { x: -24, y: 0, z: 19, yaw: -Math.PI / 2 }, nav: DEPOT_NAV, guards: DEPOT_GUARDS,
    cassettes: DEPOT_CASSETTES, pickups: DEPOT_PICKUPS, ciphers: DEPOT_CIPHERS, fogScale: 0.72,
    grants: { revolver: 2, lamp: 0 }, next: 'towyard', lead: 'depot_jess',
  },
  {
    id: 'towyard', number: 3, name: 'Renewal Tow-Yard', boss: true, card: "The Mayor's Renewal Tow-Yard", sub: 'End of the dirt road. Wednesday, 2:50 AM.',
    ground: YARD_GROUND, snow: YARD_SNOW, colliders: YARD_COLLIDERS, ladders: YARD_LADDERS, interiors: YARD_INTERIORS,
    start: { x: -31, y: 0, z: 20, yaw: -Math.PI / 2 }, respawn: { x: -24, y: 0, z: 19, yaw: -Math.PI / 2 }, nav: YARD_NAV, guards: YARD_GUARDS,
    cassettes: YARD_CASSETTES, pickups: YARD_PICKUPS, ciphers: YARD_CIPHERS, fogScale: 0.78,
    grants: { revolver: 2, lamp: 2 }, next: null, lead: 'yard_miles',
  },
];

export const levelById = (id) => {
  const level = LEVELS.find((l) => l.id === id);
  if (!level) throw new Error(`Unknown level: ${id}`);
  return level;
};

/** What Howard carries into a level: at least what the story has given him by then. */
export function loadout(level, carried = {}) {
  return {
    revolver: Math.max(level.grants.revolver, carried.revolver ?? 0),
    lamp: Math.max(level.grants.lamp, carried.lamp ?? 0),
    tapes: carried.tapes ?? 0,
    reserve: Math.max(24, carried.reserve ?? 0),
  };
}
