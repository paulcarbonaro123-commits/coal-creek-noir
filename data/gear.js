// What the tapes buy, and what Howard keeps in his coat. No stats: each thing does one thing.

export const TAPE_TOTAL = 9;
export const POCKETS = 2;

/** The lockbox in Howard's trunk. It pays out in order. */
export const MILESTONES = [
  { at: 3, id: 'gloves', name: "Lineman's Pipe-Grip Gloves" },
  { at: 6, id: 'die', name: "Jess's Shaved Brass Die" },
  { at: 9, id: 'cylinder', name: 'Tape 00 and the Ported Subsonic Cylinder' },
];

/** Milestones reached and not yet collected, in order. */
export const dueMilestones = (count, claimed = []) => MILESTONES.filter((m) => count >= m.at && !claimed.includes(m.id));

const two = (n) => String(n).padStart(2, '0');

/** The last line of the pickup card. */
export function tapeProgress(count, claimed = []) {
  const head = `CASSETTE ${two(count)}/${two(TAPE_TOTAL)}`;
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
