// The first thing anybody sees: black, then snow, then one sodium lamp a long way off and the title.
// ColdOpen (the timing) and SnowField (the flakes) are pure. ColdOpenView draws them on a canvas.
import { rng } from '../engine/random.js';

/** Seconds: black until `black`, snow building until `title`, then the lamp and menu over `fade`. */
export const COLD_OPEN = { black: 1, title: 3.2, fade: 1.5, skipFade: 0.35 };

const clamp01 = (v) => Math.max(0, Math.min(1, v));
const smooth = (v) => v * v * (3 - 2 * v);

export function coldOpenPhase(time) {
  if (time < COLD_OPEN.black) return 'black';
  return time < COLD_OPEN.title ? 'snow' : 'title';
}

export class ColdOpen {
  time = 0;
  skipped = false;

  get phase() {
    return coldOpenPhase(this.time);
  }

  /** How much of the snow has arrived, 0..1. */
  get snow() {
    return smooth(clamp01((this.time - COLD_OPEN.black) / (COLD_OPEN.title - COLD_OPEN.black)));
  }

  /** How far up the lamp, the lettering and the buttons are, 0..1. */
  get title() {
    return smooth(clamp01((this.time - COLD_OPEN.title) / (this.skipped ? COLD_OPEN.skipFade : COLD_OPEN.fade)));
  }

  /** The black is allowed to run long while a level loads. It never eats into the snow. */
  update(dt) {
    this.time = this.phase === 'black' ? Math.min(COLD_OPEN.black, this.time + dt) : this.time + dt;
  }

  /** Any key, any click: straight to the menu. */
  skip() {
    if (this.phase === 'title') return false;
    this.time = COLD_OPEN.title;
    this.skipped = true;
    return true;
  }
}

/** Far to near. Speeds are screen heights a second, sizes are pixels on a 1080 px tall screen. */
export const SNOW_LAYERS = [
  { count: 210, size: [0.8, 1.5], fall: 0.028, wind: 0.012, sway: 0.002, alpha: 0.34 },
  { count: 120, size: [1.6, 2.8], fall: 0.055, wind: 0.026, sway: 0.006, alpha: 0.5 },
  { count: 54, size: [4, 7], fall: 0.1, wind: 0.05, sway: 0.014, alpha: 0.4 },
  { count: 16, size: [14, 30], fall: 0.17, wind: 0.095, sway: 0.03, alpha: 0.2 },
];

/** Every flake in 0..1 of the screen, seeded, so the same snow falls every time. */
export class SnowField {
  constructor(seed = 47) {
    const random = rng(seed);
    this.time = 0;
    this.flakes = SNOW_LAYERS.flatMap((layer, depth) => Array.from({ length: layer.count }, () => ({
      depth, x: random(), y: random(), size: layer.size[0] + random() * (layer.size[1] - layer.size[0]),
      pace: 0.8 + random() * 0.4, phase: random() * Math.PI * 2, alpha: layer.alpha * (0.6 + random() * 0.4),
      arrives: random() * 0.75, // the first flakes come alone
    })));
  }

  /** A slow wind that leans, eases off and leans again. Never still, never a gale. */
  get wind() {
    return 1 + 0.45 * Math.sin(this.time * 0.31) + 0.25 * Math.sin(this.time * 0.83 + 1);
  }

  update(dt) {
    this.time += dt;
    const { wind } = this;
    for (const f of this.flakes) {
      const layer = SNOW_LAYERS[f.depth];
      f.y += layer.fall * f.pace * dt;
      f.x += (layer.wind * wind + layer.sway * Math.sin(this.time * 1.1 * f.pace + f.phase)) * dt;
      // A margin of 4% on every side, so nothing pops at an edge.
      if (f.y > 1.04) f.y -= 1.08;
      if (f.x > 1.04) f.x -= 1.08;
      else if (f.x < -0.04) f.x += 1.08;
    }
  }

  /** 0..1: how visible one flake is once `snow` of the storm has arrived. */
  static presence(flake, snow) {
    return clamp01((snow - flake.arrives) / 0.25);
  }
}

const LAMP = { x: 0.76, y: 0.45 };

export class ColdOpenView {
  constructor(canvas) {
    this.canvas = canvas;
    this.g = canvas.getContext?.('2d', { alpha: false }) ?? null;
    this.field = new SnowField();
    this.sprites = this.g && [this.#flake('226 234 246'), this.#flake('255 196 128')];
  }

  #layer(w, h, paint) {
    const c = this.canvas.ownerDocument.createElement('canvas');
    c.width = w;
    c.height = h;
    paint(c.getContext('2d'), w, h);
    return c;
  }

  #flake(rgb) {
    return this.#layer(64, 64, (g) => {
      const soft = g.createRadialGradient(32, 32, 0, 32, 32, 32);
      soft.addColorStop(0, `rgb(${rgb} / 1)`);
      soft.addColorStop(0.35, `rgb(${rgb} / 0.55)`);
      soft.addColorStop(1, `rgb(${rgb} / 0)`);
      g.fillStyle = soft;
      g.fillRect(0, 0, 64, 64);
    });
  }

  resize() {
    if (!this.g) return;
    const { canvas } = this;
    const ratio = Math.min(1.5, canvas.ownerDocument.defaultView.devicePixelRatio || 1);
    const w = Math.max(1, Math.round(canvas.clientWidth * ratio));
    const h = Math.max(1, Math.round(canvas.clientHeight * ratio));
    if (canvas.width === w && canvas.height === h && this.street) return;
    canvas.width = w;
    canvas.height = h;
    this.street = this.#layer(w, h, (g) => this.#paintStreet(g, w, h));
  }

  /** One lamp at the far end of a street, and just enough of the street for it to be lonely. */
  #paintStreet(g, w, h) {
    const [x, y] = [LAMP.x * w, LAMP.y * h];
    const ground = h * 0.75;
    const glow = (cx, cy, r, stops) => {
      const k = g.createRadialGradient(cx, cy, 0, cx, cy, r);
      for (const [at, color] of stops) k.addColorStop(at, color);
      g.fillStyle = k;
      g.fillRect(0, 0, w, h);
    };
    glow(x, y, h * 0.95, [[0, 'rgb(255 158 60 / 0.42)'], [0.12, 'rgb(230 124 40 / 0.24)'], [0.4, 'rgb(140 66 20 / 0.1)'], [1, 'rgb(60 24 8 / 0)']]);

    // Rooflines, black against the haze.
    g.fillStyle = '#030303';
    const roofs = [[-0.02, 0.5], [0.1, 0.5], [0.1, 0.55], [0.24, 0.55], [0.24, 0.47], [0.33, 0.41], [0.42, 0.47], [0.42, 0.6], [0.55, 0.6], [0.55, 0.655], [0.63, 0.655], [0.63, 0.69], [0.8, 0.69], [0.8, 0.63], [0.87, 0.57], [0.94, 0.63], [0.94, 0.52], [1.02, 0.52]];
    g.beginPath();
    g.moveTo(-0.02 * w, ground);
    for (const [rx, ry] of roofs) g.lineTo(rx * w, ry * h);
    g.lineTo(1.02 * w, ground);
    g.fill();
    // Chimneys and one water tank.
    for (const [cx, cy, cw, ch] of [[0.05, 0.45, 0.014, 0.06], [0.275, 0.4, 0.012, 0.06], [0.48, 0.555, 0.01, 0.05], [0.9, 0.54, 0.01, 0.06], [0.965, 0.455, 0.03, 0.05]]) g.fillRect(cx * w, cy * h, cw * w, ch * h);

    // Snow on the road, lit from one side only.
    const road = g.createLinearGradient(0, ground, 0, h);
    road.addColorStop(0, '#0b0705');
    road.addColorStop(1, '#010101');
    g.fillStyle = road;
    g.fillRect(0, ground, w, h - ground);
    g.save();
    g.beginPath();
    g.rect(0, ground, w, h - ground);
    g.clip();
    g.translate(x, ground + h * 0.035);
    g.scale(1, 0.17);
    const pool = g.createRadialGradient(0, 0, 0, 0, 0, h * 0.44);
    pool.addColorStop(0, 'rgb(255 170 82 / 0.62)');
    pool.addColorStop(0.3, 'rgb(214 118 46 / 0.3)');
    pool.addColorStop(1, 'rgb(90 40 12 / 0)');
    g.fillStyle = pool;
    g.fillRect(-w, -h * 2, w * 2, h * 6);
    g.restore();

    // The cone, the post, the arm, the wires.
    g.filter = `blur(${(h * 0.009).toFixed(1)}px)`;
    const cone = g.createLinearGradient(0, y, 0, ground);
    cone.addColorStop(0, 'rgb(255 176 92 / 0.26)');
    cone.addColorStop(1, 'rgb(255 150 66 / 0.03)');
    g.fillStyle = cone;
    g.beginPath();
    g.moveTo(x - h * 0.008, y);
    g.lineTo(x + h * 0.008, y);
    g.lineTo(x + h * 0.13, ground + h * 0.03);
    g.lineTo(x - h * 0.13, ground + h * 0.03);
    g.fill();
    g.filter = 'none';
    g.strokeStyle = '#050404';
    g.lineCap = 'round';
    g.lineWidth = h * 0.0055;
    g.beginPath();
    g.moveTo(x + h * 0.048, ground + h * 0.02);
    g.lineTo(x + h * 0.048, y + h * 0.014);
    g.quadraticCurveTo(x + h * 0.045, y - h * 0.014, x + h * 0.008, y - h * 0.008);
    g.stroke();
    g.lineWidth = Math.max(1, h * 0.0016);
    for (const [from, sag] of [[0.5, 0.03], [0.482, 0.04]]) {
      g.beginPath();
      g.moveTo(-0.02 * w, (from - 0.13) * h);
      g.quadraticCurveTo(0.4 * w, (from + sag) * h, x + h * 0.048, from * h);
      g.quadraticCurveTo(0.9 * w, (from + sag * 0.4) * h, 1.02 * w, (from - 0.09) * h);
      g.stroke();
    }
    glow(x, y, h * 0.1, [[0, 'rgb(255 222 170 / 0.95)'], [0.09, 'rgb(255 190 110 / 0.7)'], [0.35, 'rgb(255 150 60 / 0.2)'], [1, 'rgb(255 130 40 / 0)']]);

    // Everything falls away toward the edges, and the left is kept dark for the words.
    glow(x, h * 0.52, w * 0.82, [[0, 'rgb(0 0 0 / 0)'], [0.45, 'rgb(0 0 0 / 0.1)'], [1, 'rgb(0 0 0 / 0.94)']]);
  }

  /** `open` is a ColdOpen. */
  draw(open, dt) {
    const { g, canvas, field } = this;
    if (!g) return;
    this.resize();
    field.update(dt);
    const { width: w, height: h } = canvas;
    const { snow, title } = open;
    g.globalAlpha = 1;
    g.fillStyle = '#000';
    g.fillRect(0, 0, w, h);
    if (snow <= 0) return;
    // An old ballast: the lamp is never quite steady.
    const lamp = title * (0.94 + 0.06 * Math.sin(field.time * 9) * Math.sin(field.time * 2.3));
    if (lamp > 0) {
      g.globalAlpha = lamp;
      g.drawImage(this.street, 0, 0);
    }
    const scale = h / 1080;
    const [cold, warm] = this.sprites;
    for (const f of field.flakes) {
      const here = SnowField.presence(f, snow) * f.alpha;
      if (here <= 0) continue;
      const near = Math.hypot((f.x - LAMP.x) * (w / h), f.y - LAMP.y - 0.1) / 0.36;
      const lit = near < 1 ? (1 - near) * title : 0;
      const size = Math.max(1.6, f.size * scale * 2);
      const at = [f.x * w - size / 2, f.y * h - size / 2, size, size];
      g.globalAlpha = Math.min(1, here * (1 - lit));
      g.drawImage(cold, ...at);
      if (lit <= 0) continue;
      g.globalAlpha = Math.min(1, here * lit * 2.2);
      g.drawImage(warm, ...at);
    }
    g.globalAlpha = 1;
  }
}
