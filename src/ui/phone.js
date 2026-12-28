// Howard's cell phone. It rings, he answers with C or lets it go, and he can walk and talk.
import { VOICES } from '../../data/dialogue.js';

const RINGS_FOR = 17; // seconds
const RING_EVERY = 2.5;
const lineSeconds = (text) => 1.4 + text.length * 0.055;

export class PhoneCall {
  /** on: { ring(), missed(), cut(), done() } */
  constructor(card, name, { hud, audio }) {
    this.card = card;
    this.name = name;
    this.hud = hud;
    this.audio = audio;
    this.reset();
  }

  /** Forget whoever was calling. For level changes. */
  reset() {
    this.state = 'idle'; // idle | ringing | talking | missed | done
    this.script = null;
    this.on = {};
    this.card.classList.remove('on');
  }

  get ringing() {
    return this.state === 'ringing';
  }

  ring(script, on = {}, from = 'New Jersey') {
    this.name.textContent = from;
    Object.assign(this, { script, on: { ring() {}, missed() {}, cut() {}, done() {}, ...on }, state: 'ringing', left: RINGS_FOR, next: 0 });
    this.card.classList.add('on');
  }

  answer() {
    if (this.state !== 'ringing' && this.state !== 'missed') return false;
    this.state = 'talking';
    this.index = -1;
    this.left = 0.7;
    this.talk = 0;
    this.card.classList.remove('on');
    this.audio.play('phone_click', { volume: 0.5 });
    return true;
  }

  /** `danger`: somebody is shooting, or running this way. He hangs up. */
  update(dt, { danger = false } = {}) {
    if (this.state === 'ringing') {
      this.left -= dt;
      this.next -= dt;
      if (this.next <= 0) {
        this.next = RING_EVERY;
        this.audio.play('phone_ring', { volume: 0.3 });
        this.on.ring();
      }
      if (this.left > 0 && !danger) return;
      this.state = 'missed';
      this.card.classList.remove('on');
      this.on.missed();
    } else if (this.state === 'talking') this.#talk(dt, danger);
  }

  #talk(dt, danger) {
    if (danger) {
      this.state = 'missed'; // there is still a payphone
      this.hud.hush();
      this.audio.play('phone_click', { volume: 0.5 });
      this.on.cut();
      return;
    }
    this.left -= dt;
    this.talk -= dt;
    const line = this.script[this.index];
    if (line && this.talk > 0 && !this.audio.voice?.speaking) {
      this.syllable = (this.syllable ?? 0) - dt;
      if (this.syllable <= 0) {
        this.syllable = 0.12 + Math.random() * 0.1;
        this.audio.play(`murmur_${Math.floor(Math.random() * 5)}`, { volume: line.who === 'howard' ? 0.2 : 0.12, rate: (VOICES[line.who].pitch / 110) * (0.94 + Math.random() * 0.14) });
      }
    }
    if (this.left > 0 || (line && this.left > -5 && this.audio.voice?.saying(line.text))) return;
    this.index += 1;
    const next = this.script[this.index];
    if (!next) {
      this.state = 'done';
      this.audio.play('phone_click', { volume: 0.4 });
      this.on.done();
      return;
    }
    const voice = VOICES[next.who];
    this.left = lineSeconds(next.text);
    this.talk = next.text.length * 0.045;
    this.hud.speak(voice.name, next.text, voice.color, this.left - 0.1);
  }
}
