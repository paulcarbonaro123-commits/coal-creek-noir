// Walt's pipe, as a pure state machine. Three risers drip in turn: plink, plink, hiss.
// Tap them in the order they speak and the gauge falls by thirds. With nothing behind it, the panel lets go.
export const FULL_PRESSURE = 60;
const DROP = 20;

export class SteamPipe {
  /** `order` lists the risers, by position on the wall, in the order they drip. */
  constructor(order = [1, 2, 0]) {
    this.order = order;
    this.pressure = FULL_PRESSURE;
    this.panel = 'shut'; // shut | open
  }

  /** How many right taps in a row. */
  get step() {
    return (FULL_PRESSURE - this.pressure) / DROP;
  }

  tap(riser) {
    if (this.panel === 'open') return ['pipe_done'];
    if (this.order[this.step] !== riser) {
      this.pressure = FULL_PRESSURE;
      return ['pipe_wrong'];
    }
    this.pressure -= DROP;
    if (this.pressure > 0) return ['pipe_right'];
    this.panel = 'open';
    return ['pipe_open'];
  }
}
