// Level 3 logic as a pure state machine:
//   blow the junction box (guard walks out) -> raise the lift -> crawl under -> shoot the
//   counterweight lock (ladder drops) -> loft -> Sal -> his keys -> the safe -> chapter end.

export const LIFT_SECONDS = 3.4;

export class YardPuzzle {
  constructor() {
    this.briefed = false;
    this.junction = 'live'; // live | blown
    this.lift = 0; // 0 down .. 1 up
    this.lifting = false;
    this.inYard = false;
    this.ladder = 'raised'; // raised | lowered
    this.boss = 'waiting'; // waiting | cutscene | fight | down
    this.safe = 'locked'; // locked | open
  }

  blowJunction() {
    if (this.junction === 'blown') return [];
    this.junction = 'blown';
    return ['junction_out'];
  }

  useLift() {
    if (this.lifting || this.lift >= 1) return ['lift_done'];
    this.lifting = true;
    return ['lift_start'];
  }

  shootLadderLock(weaponVersion) {
    if (this.ladder === 'lowered') return [];
    if (weaponVersion < 2) return ['padlock_ping_v1'];
    this.ladder = 'lowered';
    return ['ladder_down'];
  }

  enterYard() {
    if (this.inYard) return [];
    this.inYard = true;
    return ['crawl'];
  }

  enterBarn() {
    if (this.boss !== 'waiting') return [];
    this.inYard = true;
    this.boss = 'cutscene';
    return ['boss_cutscene'];
  }

  beginFight() {
    if (this.boss !== 'cutscene') return [];
    this.boss = 'fight';
    return ['boss_fight'];
  }

  /** Howard lost. Sal goes back to his mark and the fight starts over, without the talk. */
  retryFight() {
    if (this.boss !== 'fight') return [];
    return ['boss_fight'];
  }

  defeatBoss() {
    if (this.boss !== 'fight') return [];
    this.boss = 'down';
    return ['sal_down'];
  }

  openSafe() {
    if (this.boss !== 'down' || this.safe === 'open') return [];
    this.safe = 'open';
    return ['safe'];
  }

  update(dt) {
    if (!this.lifting || this.lift >= 1) return [];
    this.lift = Math.min(1, this.lift + dt / LIFT_SECONDS);
    if (this.lift < 1) return [];
    this.lifting = false;
    return ['lift_up'];
  }

  get lead() {
    if (this.safe === 'open') return 'chapter_end';
    if (this.boss === 'down') return 'yard_office';
    if (this.boss !== 'waiting') return 'yard_sal';
    if (this.inYard) return 'yard_ladder';
    if (this.junction === 'blown' || this.lift > 0) return 'yard_pit';
    return this.briefed ? 'yard_garage' : 'yard_miles';
  }
}
