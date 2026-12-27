// Howard's Case Notepad. Flips up in front of him; the world does not stop for it.
import { LEADS, PHONE_LATE, PHONE_LOG } from '../../data/notepad.js';

const GUNS = { 1: 'the .38', 2: 'the .357' };
const LAMPS = { 1: "Novak's pocket lamp", 2: 'the arc lamp' };
const ORDER = ['street', 'depot', 'towyard'];

/** Everything on Howard's phone by the time he reaches a level. Newest last, three at most. */
export function phoneLog(level) {
  const late = ORDER.slice(0, ORDER.indexOf(level) + 1).flatMap((id) => PHONE_LATE[id] ?? []);
  return [...PHONE_LOG, ...late].slice(-3);
}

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

  /** state: { level, lead, slip: { from, text }, tapes, gun, lamp, carrying: [text], compassOn } */
  render(state) {
    const lead = LEADS[state.lead];
    const left = this.#el('section', 'lead');
    left.append(this.#el('h2', '', 'Lead'), this.#el('h3', '', lead.title), this.#el('p', '', lead.body));
    if (state.slip) {
      const slip = this.#el('div', 'slip');
      slip.append(this.#el('b', '', state.slip.from), this.#el('p', '', state.slip.text));
      left.append(slip);
    }

    const items = [GUNS[state.gun], LAMPS[state.lamp], ...state.carrying].filter(Boolean);
    if (state.tapes) items.push(`${state.tapes} microcassette${state.tapes > 1 ? 's' : ''}`);
    left.append(this.#el('p', 'pockets', `On me: ${items.join(', ')}.`), this.#el('p', 'hint', `Compass ${state.compassOn ? 'out' : 'put away'} (M)`));

    const right = this.#el('section', 'log');
    right.append(this.#el('h2', '', 'Phone'));
    for (const c of phoneLog(state.level)) {
      const row = this.#el('div', c.kind === 'MISSED CALL' ? 'call missed' : 'call');
      row.append(this.#el('b', '', c.from), this.#el('span', '', `${c.time}  ${c.kind}`));
      if (c.text) row.append(this.#el('p', '', c.text));
      right.append(row);
    }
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
