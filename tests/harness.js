// Runs the real game in Node: stub page, stub renderer, real everything else.
// The Bot plays through Input, exactly as a person would: keys, mouse look, E, trigger.
import assert from 'node:assert/strict';
import { rng } from '../src/engine/random.js';
import { Input } from '../src/engine/input.js';
import { Settings } from '../src/engine/settings.js';
import { Game } from '../src/game.js';
import { TALKS } from '../src/data/talks.js';
import { Talk } from '../src/world/talk.js';

class El {
  constructor(tag = 'div') {
    this.tag = tag;
    this.children = [];
    this.listeners = {};
    this.style = { setProperty() {} };
    this.dataset = {};
    this.found = {};
    this.textContent = '';
    this.clientWidth = 1280;
    this.clientHeight = 720;
    this.offsetWidth = 100;
    const names = new Set();
    this.classList = {
      add: (...n) => n.forEach((k) => names.add(k)),
      remove: (...n) => n.forEach((k) => names.delete(k)),
      toggle: (n, on = !names.has(n)) => (on ? names.add(n) : names.delete(n)),
      contains: (n) => names.has(n),
    };
  }

  append(...c) {
    this.children.push(...c);
  }

  replaceChildren(...c) {
    this.children = c;
  }

  setAttribute() {}

  addEventListener(type, fn) {
    (this.listeners[type] ??= []).push(fn);
  }

  fire(type) {
    for (const fn of this.listeners[type] ?? []) fn({ preventDefault() {} });
  }

  querySelector(q) {
    return (this.found[q] ??= Object.assign(new El(), { ownerDocument: this.ownerDocument }));
  }

  /** All text below this element. */
  get text() {
    return [this.textContent, ...this.children.map((c) => (typeof c === 'string' ? c : c.text))].join(' ');
  }
}

export function fakePage() {
  const byId = {};
  const doc = {
    defaultView: { devicePixelRatio: 1 },
    getElementById: (id) => (byId[id] ??= Object.assign(new El(), { ownerDocument: doc })),
    createElement: (tag) => Object.assign(new El(tag), { ownerDocument: doc }),
  };
  doc.getElementById('levelcard').append(new El('small'), new El('strong'), new El('span'));
  return doc;
}

export function fakeStorage(data = {}) {
  return { data, getItem: (k) => data[k] ?? null, setItem: (k, v) => (data[k] = String(v)) };
}

/** On Low unless told otherwise: the rules are the same, and small surfaces are painted in a third of the time. */
export function makeGame({ settings = new Settings(null, { graphics: 'low' }) } = {}) {
  const doc = fakePage();
  const canvas = doc.getElementById('view');
  const renderer = { domElement: canvas, setPixelRatio: (r) => (renderer.ratio = r), setSize() {}, render() {}, clear() {}, clearDepth() {} };
  const input = new Input(canvas);
  const game = new Game({ renderer, input, doc, settings });
  return { game, input, doc, renderer };
}

/** What is said, in order, if Howard gives these answers (1 is the first on the card): [[who, text]]. */
export function route(name, picks) {
  const talk = new Talk(TALKS[name]);
  const said = [];
  const left = [...picks];
  talk.begin();
  while (talk.busy) {
    if (talk.phase === 'asking') {
      assert.ok(left.length, `${name} asks more than ${picks.length} questions`);
      talk.choose(left.shift() - 1);
    } else {
      said.push([talk.line.who, talk.line.text]);
      talk.next();
    }
  }
  return said;
}

/** The same dice every run. */
export function seedRandom(t, seed = 7) {
  const real = Math.random;
  let dice = rng(seed);
  Math.random = () => dice();
  // Building a level throws more dice the first time than the second, because painted signs are kept between games.
  // A Bot starts the dice again once its level stands, so the game it plays does not depend on which test ran before it.
  Math.random.again = () => (dice = rng(seed));
  t.after(() => (Math.random = real));
}

const DT = 1 / 30;

export class Bot {
  /** ghost: bullets and hands pass through him, so a test can be about the route. */
  constructor(level, { ghost = true, carried } = {}) {
    Object.assign(this, makeGame());
    if (level !== 'street' || carried) this.game.loadLevel(level, carried);
    Math.random.again?.();
    this.game.begin();
    this.log = [];
    this.surfaces = new Set();
    const think = this.game.hud.think.bind(this.game.hud);
    this.game.hud.think = (text, s) => {
      this.log.push(text);
      think(text, s);
    };
    const step = this.game.audio.footstep.bind(this.game.audio);
    this.game.audio.footstep = (surface, gait) => {
      this.surfaces.add(surface);
      step(surface, gait);
    };
    if (ghost) {
      this.game.hurt = () => {};
      this.game.knockOut = () => {};
    }
  }

  get level() {
    return this.game.level;
  }

  get pos() {
    return this.game.player.pos;
  }

  get puzzle() {
    return this.game.level.puzzle;
  }

  tick() {
    this.game.tick(DT);
    this.input.endFrame();
  }

  wait(seconds) {
    for (let t = 0; t < seconds; t += DT) this.tick();
  }

  until(what, fn, limit = 120) {
    for (let t = 0; t < limit; t += DT) {
      if (fn()) return t;
      this.tick();
    }
    return assert.fail(`waited ${limit}s for ${what}`);
  }

  press(key) {
    this.input.hits.add(key);
    this.tick();
  }

  look(x, y, z) {
    const { player } = this.game;
    const [ex, ey, ez] = player.eyePosition();
    player.yaw = Math.atan2(-(x - ex), -(z - ez));
    player.pitch = Math.atan2(y - ey, Math.hypot(x - ex, z - ez));
  }

  walk(x, z, { keys = [], jump = false, limit = 30, near = 0.3 } = {}) {
    const { player } = this.game;
    this.input.down = new Set(['KeyW', ...keys]);
    for (let t = 0; t < limit; t += DT) {
      player.yaw = Math.atan2(-(x - this.pos.x), -(z - this.pos.z));
      player.pitch = 0;
      if (jump && player.grounded) this.input.hits.add('Space');
      this.tick();
      if (Math.hypot(this.pos.x - x, this.pos.z - z) < near) {
        this.input.down.clear();
        return;
      }
    }
    this.input.down.clear();
    const at = player.touched?.collider.id;
    assert.fail(`stuck at ${this.pos.x.toFixed(2)}, ${this.pos.y.toFixed(2)}, ${this.pos.z.toFixed(2)} going to ${x}, ${z}${at ? ` against ${at}` : ''}`);
  }

  /** In a conversation: listen until there is something to answer, or it is over. */
  hear() {
    this.until('them to finish', () => this.game.mode !== 'talk' || this.game.talkView.asking, 90);
  }

  /** Say the nth thing on the card, then listen. */
  answer(n) {
    assert.equal(this.game.talkView.asking, true, 'nobody asked him anything');
    this.press(`Digit${n}`);
    this.hear();
  }

  path(points, opts) {
    for (const [x, z] of points) this.walk(x, z, opts);
  }

  /** Look at a prop, check the crosshair agrees, press E. */
  use(id) {
    const item = this.level.items.find((i) => i.id === id);
    assert.ok(item, `no prop called ${id}`);
    this.wait(0.4);
    this.look(...item.min.map((v, i) => (v + item.max[i]) / 2));
    this.tick();
    assert.equal(this.game.target?.id, id, `crosshair on ${this.game.target?.id} at ${this.pos.x.toFixed(2)}, ${this.pos.y.toFixed(2)}, ${this.pos.z.toFixed(2)}, wanted ${id}`);
    this.press('KeyE');
  }

  shoot(x, y, z) {
    const { gun } = this.game;
    if (gun.rounds === 0) {
      this.press('KeyR');
      this.wait(2.4);
    }
    this.until('the gun to come up', () => gun.cooldown === undefined || gun.cooldown <= 0, 5);
    this.look(x, y, z);
    const before = gun.rounds;
    this.press('Mouse0');
    return before !== gun.rounds;
  }

  pulse(x, y, z) {
    this.until('the lamp to charge', () => this.game.lamp.ready, 5);
    this.look(x, y, z);
    this.press('KeyF');
  }
}
