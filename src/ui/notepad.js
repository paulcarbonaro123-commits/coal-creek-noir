// Howard's Case Notepad. Flips up in front of him; the world does not stop for it.
// Three pages: the case (Tab), the suspects (K), and the tapes and coat pockets (J).
import { dueMilestones, KEEPSAKES, MILESTONES, MOVES, reelCount, TAPE_TOTAL, tapeProgress } from '../../data/gear.js';
import { levelById, LEVELS } from '../../data/levels.js';
import { FOOTAGE } from '../../data/footage.js';
import { LEADS, NO_SUSPECTS, PHONE_LATE, PHONE_LOG } from '../../data/notepad.js';
import { STAGE_ORDER, STAGES } from '../../data/suspects.js';
import { TAPE_ZERO, TAPES } from '../data/loreData.js';
import { cassetteIcon, emptySlot, keepsakeIcon } from './icons.js';

const GUNS = { 1: 'the .38', 2: 'the .357', 3: 'the .357 with the quiet cylinder' };
const LAMPS = { 1: "Novak's pocket lamp", 2: 'the arc lamp' };
const ORDER = ['street', 'depot', 'towyard'];

const PAGES = [['case', 'Case (Tab)'], ['suspects', 'Suspects (K)'], ['tapes', 'Tapes (J)']];

/** Everything on Howard's phone by the time he reaches a level. Newest last, three at most. */
export function phoneLog(level) {
  const late = ORDER.slice(0, ORDER.indexOf(level) + 1).flatMap((id) => PHONE_LATE[id] ?? []);
  return [...PHONE_LOG, ...late].slice(-3);
}

export class Notepad {
  /** `act` is called with 'tape:3' or 'pocket:0' when something on a page is pressed. */
  shelf = 'street';

  constructor(root, act = () => {}) {
    this.root = root;
    this.doc = root.ownerDocument;
    this.open = false;
    this.page = 'case'; // case | suspects | tapes
    // With the pointer free the page takes real clicks. With it locked, Game moves a cursor instead.
    root.addEventListener('click', (e) => this.#press(e.target, act));
    this.pressAt = (x, y) => this.#press(this.doc.elementFromPoint?.(x, y), act);
  }

  #press(element, act) {
    const action = element?.closest?.('[data-act]')?.dataset.act;
    if (action) act(action);
    return Boolean(action);
  }

  #el(tag, className, text) {
    const e = this.doc.createElement(tag);
    if (className) e.className = className;
    if (text) e.textContent = text;
    return e;
  }

  #icon(className, markup) {
    const e = this.#el('span', className);
    e.innerHTML = markup;
    return e;
  }

  #button(act, className) {
    const e = this.#el('button', className);
    e.type = 'button';
    e.tabIndex = -1;
    e.dataset.act = act;
    return e;
  }

  render(state) {
    const page = { case: () => this.#casePage(state), suspects: () => this.#suspectPage(state), tapes: () => this.#tapePage(state) }[this.page];
    this.root.replaceChildren(this.#tabs(state), ...page());
  }

  #tabs(state) {
    const tabs = this.#el('div', 'tabs');
    for (const [id, label] of PAGES) {
      const b = this.#button(`page:${id}`, `tab${id === this.page ? ' on' : ''}${id === 'suspects' && state.fresh && this.page !== id ? ' fresh' : ''}`);
      b.textContent = label;
      tabs.append(b);
    }
    return tabs;
  }

  /** One button for each tape with a picture on it, once he has watched it. */
  #replays(state) {
    return state.footage.map((id) => {
      const b = this.#button(`footage:${id}`, 'replay');
      b.append('[Replay Found Footage] (B)', this.#el('small', '', `${FOOTAGE[id].number}: ${FOOTAGE[id].label}`));
      return b;
    });
  }

  /** state.suspects: rows from SuspectBoard. Two columns, the stamps across, the newest evidence under them. */
  #suspectPage(state) {
    const columns = [this.#el('section', 'board'), this.#el('section', 'board log')];
    if (!state.suspects.length) columns[0].append(this.#el('h2', '', 'Suspects'), this.#el('p', '', NO_SUSPECTS));
    state.suspects.forEach((s, i) => {
      const card = this.#el('div', 'suspect');
      const track = this.#el('ol', 'track');
      const at = STAGE_ORDER.indexOf(s.stage);
      STAGE_ORDER.forEach((id, k) => track.append(this.#el('li', k < at ? 'past' : k === at ? `now ${id}` : 'ahead', STAGES[id].stamp)));
      const evidence = this.#el('ul', 'evidence');
      for (const text of s.evidence.slice(-2)) evidence.append(this.#el('li', '', text));
      card.append(this.#el('h3', '', s.name), this.#el('small', '', s.who), track, evidence);
      columns[i % 2].append(card);
    });
    return columns;
  }

  /** state: { level, lead, slip: { from, text }, tapes: [id], gun, lamp, gloves, carrying: [text], compassOn } */
  #casePage(state) {
    const lead = LEADS[state.lead];
    const left = this.#el('section', 'lead');
    left.append(this.#el('h2', '', 'Lead'), this.#el('h3', '', lead.title), this.#el('p', '', lead.body));
    if (state.slip) {
      const slip = this.#el('div', 'slip');
      slip.append(this.#el('b', '', state.slip.from), this.#el('p', '', state.slip.text));
      left.append(slip);
    }

    const items = [GUNS[state.gun], LAMPS[state.lamp], state.gloves && "a lineman's gloves", ...state.carrying].filter(Boolean);
    const n = state.tapes.length;
    if (n) items.push(`${n} microcassette${n > 1 ? 's' : ''}`);
    left.append(...this.#replays(state));
    left.append(this.#el('p', 'pockets', `On me: ${items.join(', ')}.`), this.#el('p', 'hint', `Compass ${state.compassOn ? 'out' : 'put away'} (M)`));

    const right = this.#el('section', 'log');
    right.append(this.#el('h2', '', 'Phone'));
    for (const c of phoneLog(state.level)) {
      const row = this.#el('div', c.kind === 'MISSED CALL' ? 'call missed' : 'call');
      row.append(this.#el('b', '', c.from), this.#el('span', '', `${c.time}  ${c.kind}`));
      if (c.text) row.append(this.#el('p', '', c.text));
      right.append(row);
    }
    return [left, right];
  }

  /** state.deck: { selected, playing, shown }, state.keepsakes: [id], state.pockets: [id, id], state.claimed: [id] */
  #tapePage(state) {
    const { deck } = state;
    const left = this.#el('section', 'tapes');
    left.append(this.#el('h2', '', "The Mayor's Ledger"));
    const rack = this.#el('div', 'rack');
    const slot = (tape, key, found, number = key) => {
      const loaded = deck.selected?.id === tape.id;
      const b = this.#button(`tape:${number}`, `slot${loaded ? ' loaded' : ''}${found ? '' : ' missing'}`);
      b.append(this.#icon('', found ? cassetteIcon(tape.ribbon, { spin: loaded && deck.playing, number: tape.ledger ?? '00' }) : emptySlot()), this.#el('small', '', String(key)));
      return b;
    };
    const shelves = this.#el('div', 'shelves');
    for (const l of LEVELS) {
      const b = this.#button(`shelf:${l.id}`, `shelf${l.id === this.shelf ? ' on' : ''}`);
      b.append(this.#el('b', '', l.name), this.#el('small', '', reelCount(l.id, state.tapes)));
      shelves.append(b);
    }
    left.append(shelves);
    this.shelfTapes.forEach((t, i) => rack.append(slot(t, i + 1, state.tapes.includes(t.id), t.number)));
    left.append(rack);
    const move = Object.entries(MOVES).find(([, m]) => m.level === this.shelf);
    const learned = state.moves.includes(move[0]);
    left.append(this.#el('p', 'hint', learned ? `Learned: ${move[1].name} (${move[1].key}). ${move[1].does}` : 'Six of six from one neighborhood teaches a man something.'));
    const bonus = state.claimed.includes('cylinder');
    if (bonus) {
      const extra = this.#el('div', 'rack');
      extra.append(slot(TAPE_ZERO, 0, true), this.#el('p', '', 'It was under the felt in my own trunk.'));
      left.append(extra);
    }
    left.append(this.#el('p', 'hint', `${tapeProgress(this.shelf, state.tapes, state.claimed)}. Play or stop (1 to 6${bonus ? ', 0' : ''}), turn the page (< >)`));
    const ready = dueMilestones(state.tapes.length, state.claimed).length;
    const paid = MILESTONES.filter((m) => state.claimed.includes(m.id)).length;
    left.append(this.#el('p', 'hint', `Trunk lockbox: ${paid} of ${MILESTONES.length} drawers empty${ready ? ', one unlocked' : ''}.`));

    const right = this.#el('section', 'log');
    const t = deck.selected;
    if (!t) right.append(this.#el('h2', '', 'Transcript'), this.#el('p', '', state.tapes.length ? 'Nothing loaded.' : 'Nothing to play yet.'));
    else {
      right.append(this.#el('h2', '', t.ledger ? `Ledger ${t.ledger}, tape ${t.number} of ${TAPE_TOTAL}` : 'Tape 00'), this.#el('h3', '', t.title));
      if (!t.number || state.tapes.includes(t.id)) {
        const lines = this.#el('div', 'transcript');
        for (const line of t.lines.slice(0, deck.playing ? deck.shown : undefined)) {
          const p = this.#el('p');
          p.append(this.#el('b', '', `${line.who} `), line.text);
          lines.append(p);
        }
        right.append(lines);
      } else right.append(this.#el('p', '', `Don't have it. ${levelById(t.level).name}, if the numbers run in order. ${t.hint}`));
    }

    right.append(this.#el('h2', '', 'Coat pockets'));
    const coat = this.#el('div', 'coat');
    state.pockets.forEach((id, i) => {
      const b = this.#button(`pocket:${i}`, 'pocket');
      const words = this.#el('span', 'words');
      words.append(this.#el('b', '', KEEPSAKES[id].name), this.#el('small', '', KEEPSAKES[id].does));
      b.append(this.#icon('', keepsakeIcon(id)), words);
      coat.append(b);
    });
    right.append(coat);
    const spare = state.keepsakes.filter((id) => !state.pockets.includes(id)).map((id) => KEEPSAKES[id].name);
    if (spare.length) right.append(this.#el('p', 'hint', `In the glovebox: ${spare.join(', ')}. Swap a pocket (Z, X)`));
    return [left, right];
  }

  /** The six tapes on the shelf that is showing. */
  get shelfTapes() {
    return TAPES.filter((t) => t.level === this.shelf);
  }

  /** Another level's shelf: by name, or one step along with -1 or 1. */
  turnShelf(to) {
    const ids = LEVELS.map((l) => l.id);
    this.shelf = typeof to === 'number' ? ids[(ids.indexOf(this.shelf) + to + ids.length) % ids.length] : to;
  }

  /** Opens at `page`. Pressing the same key again closes it; another page's key turns to it. */
  toggle(state, page = 'case') {
    this.open = !(this.open && this.page === page);
    if (this.open) {
      this.page = page;
      this.shelf = state.level;
      this.render(state);
    }
    this.root.classList.toggle('open', this.open);
    this.root.classList.toggle('deck', this.open && page === 'tapes');
    this.root.setAttribute('aria-hidden', String(!this.open));
    return this.open;
  }

  get onTapes() {
    return this.open && this.page === 'tapes';
  }

  refresh(state) {
    if (this.open) this.render(state);
  }
}
