// Howard's Case Notepad. Flips up in front of him; the world does not stop for it.
import { LEADS, PHONE_LOG, JESS_NOTE, MILES_NOTE } from '../../data/notepad.js';

export class Notepad {
  constructor(root) {
    this.root = root;
    this.doc = root.ownerDocument;
    this.open = false;
  }

  #el(tag, className, text) {
    const e = this.doc.createElement(tag);
    if (className) e.className = className;
    if (text) e.textContent = text;
    return e;
  }

  /** state: { lead, tapes, tapeTotal, hasSalt, version, compassOn } */
  render(state) {
    const lead = LEADS[state.lead];
    const left = this.#el('section', 'lead');
    left.append(this.#el('h2', '', 'Lead'), this.#el('h3', '', lead.title), this.#el('p', '', lead.body));

    const pockets = this.#el('p', 'pockets');
    const items = [state.version >= 2 ? 'the .357' : 'the .38'];
    if (state.hasSalt) items.push('a heavy bag, no label');
    if (state.tapes) items.push(`${state.tapes} microcassette${state.tapes > 1 ? 's' : ''}`);
    if (state.lead === 'done') items.push('one deed');
    pockets.textContent = `On me: ${items.join(', ')}.`;
    left.append(pockets, this.#el('p', 'hint', `Compass ${state.compassOn ? 'out' : 'put away'} (M)`));

    const right = this.#el('section', 'log');
    right.append(this.#el('h2', '', 'Phone'));
    for (const c of PHONE_LOG) {
      const row = this.#el('div', c.kind === 'MISSED CALL' ? 'call missed' : 'call');
      row.append(this.#el('b', '', c.from), this.#el('span', '', `${c.time}  ${c.kind}`));
      if (c.text) row.append(this.#el('p', '', c.text));
      right.append(row);
    }
    const note = state.lead === 'done' ? MILES_NOTE : JESS_NOTE;
    const slip = this.#el('div', 'slip');
    slip.append(this.#el('b', '', note.from), this.#el('p', '', note.text));
    right.append(slip);
    this.root.replaceChildren(left, right);
  }

  toggle(state) {
    this.open = !this.open;
    if (this.open) this.render(state);
    this.root.classList.toggle('open', this.open);
    this.root.setAttribute('aria-hidden', String(!this.open));
    return this.open;
  }

  refresh(state) {
    if (this.open) this.render(state);
  }
}
