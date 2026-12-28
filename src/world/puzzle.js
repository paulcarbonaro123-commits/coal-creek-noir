// The cellar puzzle, as a pure state machine. The game turns returned events into
// sound, noise and dialogue; nothing here knows about rendering.
//
//   frozen --salt (quiet, fast)-------> thawing --> free --> open
//          --breaker (loud, slow)-----/

export const THAW_SECONDS = { salt: 7, breaker: 16 };

export class CellarPuzzle {
  constructor() {
    this.latch = 'frozen'; // frozen | thawing | free | open
    this.hasSalt = false;
    this.breakerOn = false;
    this.thaw = 0; // 0..1
    this.thawRate = 0;
    this.examinedHatch = false;
    this.cage = 'locked'; // locked | broken
    this.weaponVersion = 1;
    this.hasFile = false;
  }

  takeSalt() {
    if (this.hasSalt) return [];
    this.hasSalt = true;
    return ['salt_pickup'];
  }

  useHatch() {
    this.examinedHatch = true;
    switch (this.latch) {
      case 'frozen':
        if (this.hasSalt) {
          this.hasSalt = false;
          this.saltUsed = true;
          this.#startThaw('salt');
          return ['hatch_salted'];
        }
        return ['hatch_frozen'];
      case 'thawing':
        // Impatience is loud, and salt still helps a hatch the heat tape is working on.
        if (this.hasSalt) {
          this.hasSalt = false;
          this.saltUsed = true;
          this.#startThaw('salt');
          return ['hatch_salted'];
        }
        return ['hatch_thawing'];
      case 'free':
        this.latch = 'open';
        return ['hatch_open'];
      default:
        return [];
    }
  }

  throwBreaker() {
    if (this.breakerOn) return ['breaker_done'];
    this.breakerOn = true;
    if (this.latch === 'frozen' || this.latch === 'thawing') this.#startThaw('breaker');
    return ['breaker_on'];
  }

  /** Shoot the cage padlock with the current revolver. */
  shootPadlock(version = this.weaponVersion) {
    if (this.cage === 'broken') return [];
    if (version < 2) return ['padlock_ping_v1'];
    this.cage = 'broken';
    return ['padlock_broken'];
  }

  evolve() {
    if (this.weaponVersion >= 2) return [];
    this.weaponVersion = 2;
    return ['evolve'];
  }

  takeFile() {
    if (this.cage !== 'broken' || this.hasFile) return [];
    this.hasFile = true;
    return ['evidence'];
  }

  update(dt) {
    if (this.latch !== 'thawing') return [];
    this.thaw = Math.min(1, this.thaw + dt * this.thawRate);
    if (this.thaw < 1) return [];
    this.latch = 'free';
    return ['hatch_free'];
  }

  /** Key into LEADS in src/data/notepad.js. */
  get lead() {
    if (this.hasFile) return 'done';
    if (this.cage === 'broken') return 'file';
    if (this.latch === 'open') return this.enteredCellar ? 'cage' : 'cellar';
    if (this.latch === 'free') return 'cellar';
    if (this.latch === 'thawing') return 'thawing';
    return this.examinedHatch ? 'iced' : 'find_hatch';
  }

  #startThaw(source) {
    this.latch = 'thawing';
    this.thawRate = Math.max(this.thawRate, 1 / THAW_SECONDS[source]);
  }
}
