// Voices. Any line on screen can be spoken: by a recording if one exists in audio/vo/, otherwise, while
// Prototype Voice Readout is on, by whatever voices the browser came with. Drop audio/vo/<lineId>.ogg into
// the project and that line is recorded from then on. No list to keep, and no request for a file that isn't there.
import { VOICE_PRESETS } from '../../data/voices.js';
import { findLine } from '../data/dialogueRegistry.js';

// Vite swaps this for a table of the files that exist. Under Node there is no Vite and there are no recordings.
const FILES = import.meta.env ? import.meta.glob('../../audio/vo/*.ogg', { query: '?url', import: 'default', eager: true }) : {};
export const recordedLines = (files) => new Map(Object.entries(files).map(([path, url]) => [path.split('/').pop().replace(/\.ogg$/, ''), url]));

const FEMALE = /female|zira|jenny|aria|ana\b|michelle|hazel|susan|libby|sonia|emma|ava\b|samantha|victoria|karen|moira|tessa|fiona|kate|serena|allison|catherine|linda|heera|clara|natasha|emily|google us english/i;
const MALE = /\bmale|david|mark|guy|ryan|christopher|eric|roger|steffan|george|james|daniel|alex\b|fred|tom\b|thomas|oliver|arthur|brian|andrew|william|liam|ravi|richard|sean/i;
export const genderOf = ({ name }) => (FEMALE.test(name) ? 'female' : MALE.test(name) ? 'male' : null);

/**
 * The installed voice for a preset, and how to tune it: { voice, pitch, rate }.
 * With no voice of the right gender, any English one is bent toward it by pitch.
 */
export function castVoice(presetId, voices) {
  const preset = VOICE_PRESETS[presetId];
  const english = voices.filter((v) => /^en/i.test(v.lang ?? ''));
  const pool = english.filter((v) => genderOf(v) === preset.gender);
  const { pitch, rate } = preset;
  if (!pool.length) {
    const bend = preset.gender === 'female' ? Math.max(1.35, pitch * 1.4) : Math.min(0.8, pitch * 0.85);
    return { voice: english[0] ?? voices[0] ?? null, pitch: Math.min(2, bend), rate };
  }
  for (const name of preset.prefer) {
    const found = pool.find((v) => v.name.includes(name));
    if (found) return { voice: found, pitch, rate };
  }
  return { voice: pool[preset.slot % pool.length], pitch, rate };
}

/** Who may talk over whom. A thought waits for nobody except a scene. */
export const PRIORITY = { overheard: 0, bark: 1, aside: 1, thought: 1, tape: 2, scene: 2, phone: 3, monologue: 3 };
const LONGEST = 14; // seconds. Some browsers forget to say when they have finished

export class VoiceSystem {
  /** `synth` and `Utterance` are the browser's speech API; leave them out and only recordings play. */
  constructor(audio, { synth = null, Utterance = null, files = recordedLines(FILES), readout = true } = {}) {
    this.audio = audio;
    this.synth = synth;
    this.Utterance = Utterance;
    this.files = files;
    this.readout = readout;
    this.volume = 0.8;
    this.now = null; // { line, priority, via: 'file' | 'speech', left, ... }
    this.recordings = new Map(); // lineId -> AudioBuffer, or null for a file that would not decode
    this.voices = [];
    if (synth) {
      this.voices = synth.getVoices();
      synth.addEventListener?.('voiceschanged', () => { this.voices = synth.getVoices(); });
    }
  }

  get speaking() {
    return this.now !== null;
  }

  /** True while this very line is still being spoken, so a scene can wait for its own actor. */
  saying(text) {
    return this.now !== null && this.now.line.text === text;
  }

  setReadout(on) {
    this.readout = on;
    if (!on && this.now?.via === 'speech') this.stop();
  }

  /** Say a line that is on screen. Returns the registry entry if it is being spoken. */
  say(text, { speaker = '', volume = 1, priority } = {}) {
    const line = findLine(text, speaker);
    if (!line || volume <= 0.02) return null;
    const rank = priority ?? PRIORITY[line.scene];
    if (this.now && this.now.priority > rank) return null;
    const url = this.files.get(line.lineId);
    const recorded = url && this.audio?.ready && this.recordings.get(line.lineId) !== null;
    if (!recorded && !(this.readout && this.synth && this.Utterance)) return null;
    this.stop();
    this.now = { line, priority: rank, left: LONGEST, via: recorded ? 'file' : 'speech' };
    if (recorded) this.#play(this.now, url, volume);
    else this.#read(this.now, volume);
    return line;
  }

  async #play(job, url, volume) {
    const { lineId } = job.line;
    try {
      if (!this.recordings.has(lineId)) this.recordings.set(lineId, await this.audio.decode(url));
    } catch {
      this.recordings.set(lineId, null); // not a sound file after all: read it out next time
    }
    const buffer = this.recordings.get(lineId);
    if (this.now !== job) return; // skipped while it was loading
    if (!buffer) this.now = null;
    else {
      job.left = buffer.duration + 0.1;
      job.handle = this.audio.playBuffer(buffer, { volume });
    }
  }

  #read(job, volume) {
    const { voice, pitch, rate } = castVoice(job.line.voicePreset, this.voices);
    const u = new this.Utterance(job.line.text.replace(/^\.\.\./, ''));
    if (voice) u.voice = voice;
    Object.assign(u, { pitch, rate, volume: Math.min(1, this.volume * volume), lang: voice?.lang ?? 'en-US' });
    u.onend = u.onerror = () => { if (this.now === job) this.now = null; };
    job.utterance = u; // keep a reference, or some browsers collect it and never call back
    this.synth.speak(u);
  }

  stop() {
    const job = this.now;
    this.now = null;
    job?.handle?.stop(0.05);
    if (job?.via === 'speech') this.synth.cancel();
  }

  pause(on) {
    if (this.now?.via === 'speech') on ? this.synth.pause() : this.synth.resume();
  }

  update(dt) {
    if (this.now && (this.now.left -= dt) <= 0) this.stop();
  }
}
