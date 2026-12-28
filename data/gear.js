// What the tapes buy, and what Howard keeps in his coat. No stats: each thing does one thing.

import { TAPES } from '../src/data/cassettes.js';

export const TAPE_TOTAL = TAPES.length;
export const TAPES_PER_LEVEL = 6;
export const POCKETS = 2;
const two = (n) => String(n).padStart(2, '0');

/** The lockbox in Howard's trunk. It pays out in order. */
export const MILESTONES = [
  { at: 3, id: 'gloves', name: "Lineman's Pipe-Grip Gloves" },
  { at: 9, id: 'die', name: "Jess's Shaved Brass Die" },
  { at: 18, id: 'cylinder', name: 'Tape 00 and the Ported Subsonic Cylinder' },
];

/** Milestones reached and not yet collected, in order. */
export const dueMilestones = (count, claimed = []) => MILESTONES.filter((m) => count >= m.at && !claimed.includes(m.id));

/** Six of six in a level teaches Howard something, and he keeps it. */
export const MOVES = {
  kick: { level: 'street', key: 'V', name: 'Breaching Boot-Kick', does: 'Nailed doors, crates, and people standing near a wall.' },
  hook: { level: 'depot', key: 'Q', name: 'Jersey Collar-Hook & Disarm', does: 'Up close and quiet. Whatever was in his hand is on the floor.' },
  coachman: { level: 'towyard', key: '3', name: 'Sawed-Off "Coachman" 12-Gauge', does: 'Two barrels, one opinion. 1 puts the revolver back.' },
};
const LEVEL_ORDER = ['street', 'depot', 'towyard'];

/** How many of a level's six tapes are in the lockbox. `tapes` is any iterable of cassette ids. */
export function levelTapes(level, tapes) {
  const have = new Set(tapes);
  return TAPES.filter((t) => t.level === level && have.has(t.id)).length;
}
/** Every move paid for by a full set. */
export const movesFor = (tapes) => Object.keys(MOVES).filter((id) => levelTapes(MOVES[id].level, tapes) >= TAPES_PER_LEVEL);
/** What the level switcher hands over: the moves of every level before this one. */
export const movesBefore = (level) => Object.keys(MOVES).filter((id) => LEVEL_ORDER.indexOf(MOVES[id].level) < LEVEL_ORDER.indexOf(level));

/** The reel counter: which of this level's six he has. */
export const reelCount = (level, tapes) => `${two(levelTapes(level, tapes))}/${two(TAPES_PER_LEVEL)}`;

/** The last line of the pickup card. */
export function tapeProgress(level, tapes, claimed = []) {
  const count = [...tapes].length;
  const head = `CASSETTE ${reelCount(level, tapes)}`;
  if (levelTapes(level, tapes) >= TAPES_PER_LEVEL) return `${head} \u2014 SET COMPLETE`;
  if (dueMilestones(count, claimed).length) return `${head} \u2014 TRUNK LOCKBOX READY`;
  const next = MILESTONES.find((m) => m.at > count);
  return next ? `${head} \u2014 ${next.at - count} MORE FOR THE LOCKBOX` : head;
}

/** Trench-coat keepsakes. `does` is what a player reads in the notepad. */
export const KEEPSAKES = {
  token: { name: "Maya's Turnpike Token", does: 'He gets his breath back sooner.' },
  medal: { name: 'Chipped St. Christopher', does: 'Takes the one that would have put him down. Once a night.' },
  die: { name: "Jess's Shaved Brass Die", does: 'The last round in the cylinder staggers whoever it finds.' },
};
export const STARTING_KEEPSAKES = ['token', 'medal'];

/** Next thing for a pocket: whatever he owns that is not already in the other one. */
export function swapPocket(owned, pockets, i) {
  const free = owned.filter((id) => !pockets.includes(id) || pockets[i] === id);
  const next = free[(free.indexOf(pockets[i]) + 1) % free.length];
  return pockets.map((id, k) => (k === i ? next : id));
}

/** What each keepsake changes, in one place. */
export const BREATH = { plain: { after: 5, upTo: 60 }, token: { after: 3, upTo: 85 } };
export const MEDAL_LEAVES = 24;
export const STAGGER = { guard: 3, sal: 2.2 };
