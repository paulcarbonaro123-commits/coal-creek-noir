// A conversation on screen: one line at a time, then what Howard can say back, on a small card.
// 1 to 4 answer. Space walks away, from anybody, at any point. E hurries a line along.
import { VOICES } from '../data/dialogue.js';

export const TALK_KEYS = { leave: ['Space'], hurry: ['KeyE', 'Enter', 'Mouse0'] };
export const LEAVE_PROMPT = '[SPACE] Walk away';
const lineSeconds = (text) => 1.2 + text.length * 0.052;
const SHORTEST = 0.35; // a line is up at least this long, so one press never eats two

export class TalkView {
  constructor(doc, { hud, audio }) {
    this.doc = doc;
    this.root = doc.getElementById('replies');
    this.list = this.root.querySelector('ol');
    this.prompt = this.root.querySelector('span');
    this.bars = doc.getElementById('letterbox');
    this.hud = hud;
    this.audio = audio;
    this.running = false;
  }

  /** mouth(who): where a voice comes from. onLine(who or null): who is talking now. onEnd({ left, parting }). */
  start(talk, { mouth, onLine = () => {}, onEnd = () => {} }) {
    Object.assign(this, { talk, mouth, onLine, onEnd, running: true, shown: null, asking: false });
    this.prompt.textContent = LEAVE_PROMPT;
    this.bars.classList.add('on');
    this.root.classList.add('on');
    this.#show();
  }

  /** Put up whatever the talk has got to: the next line, or the card. */
  #show() {
    const { talk } = this;
    if (talk.phase === 'saying') {
      const { who, text } = talk.line;
      const voice = VOICES[who];
      this.shown = talk.line;
      this.left = lineSeconds(text);
      this.age = 0;
      this.mumble = text.length * 0.045;
      this.syllable = 0;
      this.#card(null);
      this.onLine(who);
      this.hud.speak(voice.name, text, voice.color, this.left + 0.4);
    } else if (talk.phase === 'asking') {
      this.onLine(null);
      this.hud.holdSpeech(); // the question stays up while he thinks
      this.#card(talk.options());
    }
  }

  #card(options) {
    this.asking = Boolean(options);
    this.root.classList.toggle('asking', this.asking);
    if (!options) return;
    this.list.replaceChildren(...options.map((o) => {
      const li = this.doc.createElement('li');
      li.textContent = o.text;
      return li;
    }));
  }

  #close(result) {
    if (!this.running) return;
    this.running = false;
    this.root.classList.remove('on', 'asking');
    this.bars.classList.remove('on');
    this.hud.hush();
    this.onLine(null);
    this.onEnd(result);
  }

  /** Space. */
  leave() {
    if (!this.running) return;
    const parting = this.talk.leave();
    this.#close({ left: true, parting });
  }

  update(dt, input) {
    if (!this.running) return;
    const { talk } = this;
    if (input.hit(...TALK_KEYS.leave)) {
      this.leave();
      return;
    }
    if (talk.phase === 'asking') {
      for (let i = 0; i < 4; i++) {
        if (!input.hit(`Digit${i + 1}`, `Numpad${i + 1}`) || !talk.choose(i)) continue;
        this.#show();
        break;
      }
      return;
    }
    if (talk.phase !== 'saying' || !this.shown) {
      this.#close({ left: false });
      return;
    }
    this.age += dt;
    this.left -= dt;
    this.mumble -= dt;
    this.syllable -= dt;
    const { who, text } = this.shown;
    if (this.mumble > 0 && this.syllable <= 0) {
      this.syllable = 0.12 + Math.random() * 0.1;
      this.audio.syllable(this.mouth(who), VOICES[who].pitch);
    } else if (this.mumble <= 0) this.onLine(null);
    const hurried = this.age > SHORTEST && input.hit(...TALK_KEYS.hurry);
    const spoken = this.left <= 0 && !(this.left > -5 && this.audio.voice?.saying(text));
    if (!hurried && !spoken) return;
    if (hurried) this.hud.voice?.stop();
    talk.next();
    if (talk.phase === 'over') this.#close({ left: false });
    else this.#show();
  }
}
