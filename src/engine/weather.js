// Tonight's weather, as numbers that slide from one kind of bad to the next. Pure.
import { WEATHER } from '../../data/weather.js';

const flat = ({ fog, tint, mix, ambient, snow, grip, muffle }) => [fog, ...tint, mix, ambient, snow.amount, snow.fall, ...snow.wind, snow.size, snow.opacity, grip, muffle];

export class Weather {
  constructor(id = 'anthracite_fog') {
    this.id = id;
    this.now = flat(WEATHER[id]);
    this.left = 0;
    this.drift = [0, 0, 0]; // how far everything in the air has traveled
  }

  /** Turn to another kind over `seconds`. */
  set(id, seconds = 0) {
    this.id = id;
    this.from = this.now;
    this.goal = flat(WEATHER[id]);
    this.over = seconds;
    this.left = seconds;
    if (seconds <= 0) this.now = this.goal;
  }

  update(dt) {
    if (this.left > 0) {
      this.left = Math.max(0, this.left - dt);
      const k = 1 - this.left / this.over;
      this.now = this.from.map((v, i) => v + (this.goal[i] - v) * k * k * (3 - 2 * k));
    }
    const [wx, wz] = this.wind;
    this.drift[0] += wx * dt;
    this.drift[1] += this.fall * dt;
    this.drift[2] += wz * dt;
  }

  get fog() { return this.now[0]; }
  get tint() { return this.now.slice(1, 4); }
  get mix() { return this.now[4]; }
  get ambient() { return this.now[5]; }
  get amount() { return this.now[6]; }
  get fall() { return this.now[7]; }
  get wind() { return this.now.slice(8, 10); }
  get size() { return this.now[10]; }
  get opacity() { return this.now[11]; }
  get grip() { return this.now[12]; }
  get muffle() { return this.now[13]; }
  get name() { return WEATHER[this.id].name; }
  get loop() { return WEATHER[this.id].loop; }
  get volume() { return WEATHER[this.id].volume; }
}
