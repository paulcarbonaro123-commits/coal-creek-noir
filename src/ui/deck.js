// Howard's tape deck: hiss, motor, and somebody else's voice, one line at a time.

const PITCH = { VANCE: 0.88, PIKE: 0.74, CRANE: 1.42, TOLLIVER: 1.02, SAL: 0.66, GABLE: 1.12, HALE: 0.96, CROSS: 0.92, COLLECTOR: 0.6 };
export const lineSeconds = (text) => 1.5 + text.length * 0.06;

export class TapeDeck {
  /** on.line({ who, text }, seconds) for each line, on.change() whenever the page should be redrawn. */
  constructor(audio, on) {
    this.audio = audio;
    this.on = on;
    this.tape = null; // what is loaded
    this.playing = false;
    this.shown = 0; // lines heard so far
    this.left = 0;
  }

  play(tape) {
    this.#hush();
    this.tape = tape;
    this.playing = true;
    this.shown = 0;
    this.left = 0.7; // leader tape
    this.voice = null;
    this.audio.play('tape_play', { volume: 0.5 });
    this.hiss = this.audio.play('tape_hiss', { volume: 0.16, loop: true });
    this.on.change();
  }

  /** `quiet` is for level changes, where nobody should hear the button. */
  stop(quiet = false) {
    if (!this.playing) return;
    this.playing = false;
    this.#hush();
    if (!quiet) this.audio.play('tape_stop', { volume: 0.45 });
    this.on.change();
  }

  toggle(tape) {
    if (this.playing && this.tape?.id === tape.id) this.stop();
    else this.play(tape);
  }

  #hush() {
    this.hiss?.stop(0.08);
    this.hiss = null;
  }

  update(dt) {
    if (!this.playing) return;
    if (this.voice?.left > 0) {
      this.voice.wait -= dt;
      if (this.voice.wait <= 0 && !this.audio.voice?.speaking) {
        this.voice.wait = 0.15;
        this.voice.left -= 1;
        this.audio.play(`murmur_${(this.voice.left * 3) % 5}`, { volume: 0.13, rate: this.voice.pitch * (0.94 + Math.random() * 0.12) });
      }
    }
    this.left -= dt;
    if (this.left > 0 || (this.left > -5 && this.audio.voice?.saying(this.tape.lines[this.shown - 1]?.text))) return;
    const line = this.tape.lines[this.shown];
    if (!line) {
      this.stop();
      return;
    }
    this.shown += 1;
    this.left = lineSeconds(line.text);
    this.voice = { pitch: PITCH[line.who] ?? 1, left: Math.min(24, Math.ceil(line.text.length / 5)), wait: 0 };
    this.on.line(line, this.left);
    this.on.change();
  }
}
