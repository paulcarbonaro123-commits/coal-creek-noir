// Who looks guilty, and who has stopped. Pure: a stage is worked out from the clues found, so the clues are all
// there is to carry from level to level.
import { CLUES, SUSPECTS } from '../../data/suspects.js';

export class SuspectBoard {
  constructor(found = []) {
    this.found = [...new Set(found)].filter((id) => CLUES[id]); // clue ids, oldest first
  }

  has(...ids) {
    return ids.every((id) => this.found.includes(id));
  }

  /** null (nobody has said his name yet) | 'active' | 'cleared' | 'lead'. A lead waits until he is cleared. */
  stage(suspect) {
    const to = this.found.filter((id) => CLUES[id].suspect === suspect).map((id) => CLUES[id].to);
    if (!to.length) return null;
    if (!to.includes('cleared')) return 'active';
    return to.includes('lead') ? 'lead' : 'cleared';
  }

  /** Pin something up. Returns { suspect, from, to }, or null if it was up already. */
  add(id) {
    if (!CLUES[id]) throw new Error(`Unknown clue: ${id}`);
    if (this.has(id)) return null;
    const { suspect } = CLUES[id];
    const from = this.stage(suspect);
    this.found.push(id);
    return { suspect, from, to: this.stage(suspect) };
  }

  /** Everybody whose name is up: { id, name, who, stage, evidence: [text] }. */
  rows() {
    return Object.entries(SUSPECTS).flatMap(([id, { name, who }]) => {
      const stage = this.stage(id);
      return stage ? [{ id, name, who, stage, evidence: this.found.filter((c) => CLUES[c].suspect === id).map((c) => CLUES[c].text) }] : [];
    });
  }
}
