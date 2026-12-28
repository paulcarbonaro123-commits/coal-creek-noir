// Level 2 logic as a pure state machine. Two ways into the dispatcher's room:
//
//   fuel valve -> starter -> board lights up -> number on the board -> keypad -> gate
//   luggage cart under the transom -> climb through -> gate opens from the inside
//
// Then: locker (lamp V1) -> ballast (lamp V2) -> hidden ink -> manifest -> service road.
import { FLEET_ROUTE } from '../../data/depot.js';

export class DepotPuzzle {
  constructor({ lamp = 0 } = {}) {
    this.briefed = false;
    this.fuel = false;
    this.power = false;
    this.entry = '';
    this.gate = 'locked'; // locked | open
    this.examinedGate = false;
    this.inside = false;
    this.lamp = lamp;
    this.hasManifest = false;
  }

  openValve() {
    if (this.fuel) return ['valve_done'];
    this.fuel = true;
    return ['valve_open'];
  }

  pressStarter() {
    if (this.power) return ['generator_done'];
    if (!this.fuel) return ['starter_dry'];
    this.power = true;
    return ['generator_on'];
  }

  examineGate() {
    this.examinedGate = true;
    if (this.gate === 'open') return [];
    return [this.power ? 'gate_shut' : 'gate_dead'];
  }

  /** One key on the pad: '0'-'9', or 'C' to clear. */
  pressKey(key) {
    this.examinedGate = true;
    if (!this.power) return ['keypad_dead'];
    if (this.gate === 'open') return [];
    if (key === 'C') {
      this.entry = '';
      return ['key'];
    }
    this.entry += key;
    if (this.entry.length < FLEET_ROUTE.length) return ['key'];
    const right = this.entry === FLEET_ROUTE;
    this.entry = '';
    if (!right) return ['keypad_wrong'];
    this.gate = 'open';
    return ['keypad_open'];
  }

  /** The push bar on the dispatcher's side needs no power. */
  releaseGate() {
    if (this.gate === 'open') return [];
    this.gate = 'open';
    return ['gate_release'];
  }

  enterRoom(byTransom) {
    if (this.inside) return [];
    this.inside = true;
    return byTransom && this.gate === 'locked' ? ['transom_through'] : [];
  }

  openLocker() {
    if (this.lamp >= 1) return ['locker_empty'];
    this.lamp = 1;
    return ['locker_lamp'];
  }

  useBallast() {
    if (this.lamp === 0) return ['bench_before'];
    if (this.lamp >= 2) return ['bench_done'];
    return ['bench'];
  }

  evolve() {
    if (this.lamp >= 2) return [];
    this.lamp = 2;
    return ['evolve'];
  }

  takeManifest() {
    if (this.hasManifest) return [];
    if (this.lamp < 2) return ['manifest_hidden'];
    this.hasManifest = true;
    return ['manifest'];
  }

  useRoad() {
    return [this.hasManifest ? 'level_exit' : 'road_early'];
  }

  /** Key into LEADS in src/data/notepad.js. */
  get lead() {
    if (this.hasManifest) return 'depot_road';
    if (this.lamp >= 2) return 'depot_cipher';
    if (this.lamp === 1) return 'depot_bench';
    if (this.gate === 'open' || this.inside) return 'depot_locker';
    if (this.power) return 'depot_code';
    if (this.examinedGate) return 'depot_power';
    return this.briefed ? 'depot_gate' : 'depot_jess';
  }
}
