// One conversation with choices, as a state machine. Pure: no page, no sound. src/ui/talk.js puts it on screen.

/** phase: 'idle' before it starts and between visits, 'saying' while a line is up, 'asking' while Howard chooses, 'over'. */
export class Talk {
  /**
   * tree: an entry of TALKS. kept(flag): what is remembered already.
   * on: { keep(flag), clue(id), give(what), end({ left }) }
   */
  constructor(tree, { kept = () => false, on = {} } = {}) {
    this.tree = tree;
    this.kept = kept;
    this.on = on;
    this.phase = 'idle';
    this.queue = [];
    this.asked = new Set(); // answers that are used up
    this.given = new Set(); // nobody is handed the same jar twice
    this.at = tree.start; // where the next visit starts
    this.beat = null;
    this.pending = undefined; // where Howard's own line leads: a beat, or null for the end
    this.walked = false;
  }

  /** Nothing more to say but asides. */
  get done() {
    return this.phase !== 'saying' && this.phase !== 'asking' && this.at === null;
  }

  get busy() {
    return this.phase === 'saying' || this.phase === 'asking';
  }

  /** The line being said: { who, text }. */
  get line() {
    return this.queue[0] ?? null;
  }

  /** Howard walks up. False if there is no talk left to have. */
  begin() {
    if (this.busy || this.at === null) return false;
    if (this.walked && this.returnTo) {
      // He left in the middle of a question. They pick up where he stood.
      this.walked = false;
      this.beat = this.returnTo;
      this.returnTo = null;
      this.pending = undefined;
      this.queue = this.tree.back ? [{ who: this.tree.who, text: this.tree.back }] : [];
      this.phase = 'saying';
      if (!this.queue.length) this.#after();
      return true;
    }
    this.walked = false;
    this.#enter(this.at);
    return true;
  }

  #effects({ keep, clues, gives }) {
    if (keep) this.on.keep?.(keep);
    for (const id of clues ?? []) this.on.clue?.(id);
    if (gives && !this.given.has(gives)) {
      this.given.add(gives);
      this.on.give?.(gives);
    }
  }

  #enter(id) {
    const beat = this.tree.beats[id];
    if (!beat) throw new Error(`No beat called ${id}`);
    this.beat = id;
    this.pending = undefined;
    this.#effects(beat);
    this.queue = (beat.say ?? []).map((s) => (typeof s === 'string' ? { who: this.tree.who, text: s } : s));
    this.phase = 'saying';
    if (!this.queue.length) this.#after();
  }

  /** The line on screen is finished. */
  next() {
    if (this.phase !== 'saying') return;
    this.queue.shift();
    if (!this.queue.length) this.#after();
  }

  #after() {
    if (this.pending !== undefined) {
      const to = this.pending;
      this.pending = undefined;
      if (to) this.#enter(to);
      else this.#finish(null);
      return;
    }
    const beat = this.tree.beats[this.beat];
    if (this.options().length) this.phase = 'asking';
    else if (beat.next) this.#enter(beat.next);
    else this.#finish(beat.then ?? null);
  }

  #finish(then) {
    this.phase = 'over';
    this.at = then;
    this.on.end?.({ left: false });
  }

  /** What Howard can say now: [{ text, ... }]. */
  options() {
    const beat = this.tree.beats[this.beat];
    return (beat?.replies ?? []).filter((r) => (r.again || !this.asked.has(`${this.beat}:${r.text}`)) && (!r.if || this.kept(r.if)) && (!r.unless || !this.kept(r.unless)));
  }

  /** He says one of them. */
  choose(i) {
    if (this.phase !== 'asking') return false;
    const reply = this.options()[i];
    if (!reply) return false;
    this.asked.add(`${this.beat}:${reply.text}`);
    this.#effects(reply);
    this.queue = [{ who: 'howard', text: reply.text }];
    this.pending = reply.to ?? null;
    this.phase = 'saying';
    return true;
  }

  /** He turns and goes. Returns what they say to his back, if anything. */
  leave() {
    if (!this.busy) return null;
    // In the middle of a question they wait for him there. In the middle of a sentence they start it again.
    this.returnTo = this.phase === 'asking' ? this.beat : null;
    if (this.phase === 'saying') this.at = this.pending === undefined ? this.beat : this.pending;
    this.walked = true;
    this.phase = 'idle';
    this.queue = [];
    this.pending = undefined;
    this.on.end?.({ left: true });
    return this.tree.left ?? null;
  }
}

/** Every beat somebody could get to, starting anywhere a visit can start. For checking a tree hangs together. */
export function reachable(tree) {
  const seen = new Set();
  const stack = [tree.start];
  while (stack.length) {
    const id = stack.pop();
    if (!id || seen.has(id)) continue;
    seen.add(id);
    const b = tree.beats[id];
    if (!b) continue;
    stack.push(b.next, b.then, ...(b.replies ?? []).map((r) => r.to));
  }
  return seen;
}
