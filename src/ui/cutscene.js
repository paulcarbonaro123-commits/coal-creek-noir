// In-engine dialogue scenes and the chapter ending. Both skip on Space or Enter.
import { CHAPTER_END, COLLECTOR_LETTER, VOICES } from '../../data/dialogue.js';
import { SKIP_PROMPT } from '../../data/weapons.js';

const lineSeconds = (text) => 1.3 + text.length * 0.052;

/** Lines spoken over fixed camera shots, letterboxed. */
export class DialogueScene {
  constructor(doc, { hud, audio }) {
    this.bars = doc.getElementById('letterbox');
    this.skip = doc.getElementById('skip');
    this.hud = hud;
    this.audio = audio;
    this.running = false;
  }

  /**
   * lines: [{ who, text }]. shots: { [who]: { from, to, drift } } in world space.
   * mouths: { [who]: () => [x, y, z] } says where each voice comes from.
   */
  start({ lines, shots, mouths, onLine = () => {} }, onDone) {
    Object.assign(this, { lines, shots, mouths, onLine, onDone });
    this.running = true;
    this.index = -1;
    this.left = 0;
    this.shotTime = 0;
    this.bars.classList.add('on');
    this.skip.textContent = SKIP_PROMPT;
    this.skip.classList.add('on');
    this.#next();
  }

  #next() {
    this.index += 1;
    if (this.index >= this.lines.length) {
      this.finish();
      return;
    }
    const line = this.lines[this.index];
    const voice = VOICES[line.who];
    if (this.shot !== this.shots[line.who]) this.shotTime = 0;
    this.shot = this.shots[line.who];
    this.left = lineSeconds(line.text);
    this.talk = line.text.length * 0.045;
    this.syllable = 0;
    this.onLine(line.who);
    this.hud.speak(voice.name, line.text, voice.color, this.left - 0.1);
  }

  finish() {
    if (!this.running) return;
    this.running = false;
    this.bars.classList.remove('on');
    this.skip.classList.remove('on');
    this.hud.hush();
    this.onLine(null);
    this.onDone?.();
  }

  update(dt) {
    if (!this.running) return;
    this.shotTime += dt;
    this.left -= dt;
    this.talk -= dt;
    this.syllable -= dt;
    const { who } = this.lines[this.index];
    if (this.talk > 0 && this.syllable <= 0) {
      this.syllable = 0.12 + Math.random() * 0.1;
      this.audio.syllable(this.mouths[who](), VOICES[who].pitch);
    } else if (this.talk <= 0) this.onLine(null);
    if (this.left <= 0 && !(this.left > -5 && this.audio.voice?.saying(this.lines[this.index].text))) this.#next();
  }

  placeCamera(camera) {
    const { from, to, drift = [0, 0, 0] } = this.shot;
    camera.position.set(...from.map((v, i) => v + drift[i] * this.shotTime));
    camera.lookAt(...to);
  }
}

/** The bracelet, the letter, Howard's monologue and the end card. */
export class Ending {
  constructor(doc, audio) {
    this.doc = doc;
    this.root = doc.getElementById('ending');
    this.skip = doc.getElementById('skip');
    this.audio = audio;
    this.running = false;
  }

  #el(tag, className, text) {
    const e = this.doc.createElement(tag);
    if (className) e.className = className;
    if (text) e.textContent = text;
    return e;
  }

  start(onDone) {
    this.running = true;
    this.onDone = onDone;
    this.stage = 'letter'; // letter | monologue | card
    this.line = -1;
    this.left = 15;
    this.sound = this.audio.play('collector_chord', { volume: 0.5, reverb: 0.8 });
    const letter = this.#el('div', 'letter');
    for (const [i, text] of COLLECTOR_LETTER.entries()) letter.append(this.#el('p', i === COLLECTOR_LETTER.length - 1 ? 'signed' : '', text));
    this.root.replaceChildren(letter);
    this.root.classList.add('on');
    this.skip.textContent = '[SPACE] Continue';
    this.skip.classList.add('on');
  }

  /** Space or Enter: on to the next beat. */
  advance() {
    if (!this.running) return;
    if (this.stage === 'card') {
      if (this.left < 7.4) this.finish(); // a beat, so a held key does not eat the card
      return;
    }
    this.left = 0;
  }

  finish() {
    this.running = false;
    this.sound?.stop(0.8);
    this.audio.voice?.stop();
    this.root.classList.remove('on');
    this.skip.classList.remove('on');
    this.onDone?.();
  }

  update(dt) {
    if (!this.running) return;
    this.left -= dt;
    if (this.left > 0 || (this.stage === 'monologue' && this.left > -5 && this.left < 0 && this.audio.voice?.saying(CHAPTER_END.monologue[this.line]))) return;
    if (this.stage === 'card') return; // waits for the player
    this.line += 1;
    if (this.line < CHAPTER_END.monologue.length) {
      this.stage = 'monologue';
      const text = CHAPTER_END.monologue[this.line];
      this.left = 2 + text.length * 0.058;
      this.audio.voice?.say(text, { speaker: 'howard' });
      this.root.replaceChildren(this.#el('p', 'monologue', text));
      return;
    }
    this.stage = 'card';
    this.left = 8;
    this.sound = this.audio.play('collector_chord', { volume: 0.55, reverb: 0.8 });
    const card = this.#el('div', 'endcard');
    card.append(this.#el('strong', '', CHAPTER_END.heading), this.#el('span', '', CHAPTER_END.next));
    this.root.replaceChildren(card);
    this.skip.textContent = '[SPACE] Back to the title';
  }
}
