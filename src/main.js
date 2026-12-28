import * as THREE from 'three';
import { Game } from './game.js';
import { Input } from './engine/input.js';
import { EXPOSURE, GRAPHICS, suggestGraphics, usesPost } from './engine/quality.js';
import { Settings } from './engine/settings.js';
import { ColdOpen, ColdOpenView } from './ui/coldOpen.js';
import { Menu } from './ui/menu.js';

const START = 'Begin Investigation';
const RESUME = 'Continue Investigation';
const SPARE_MS = 5; // a frame, on the title, for getting the sounds ready

/** What the browser is willing to say about the graphics chip. */
function gpuName(renderer) {
  const gl = renderer.getContext();
  const info = gl.getExtension('WEBGL_debug_renderer_info');
  return String((info && gl.getParameter(info.UNMASKED_RENDERER_WEBGL)) || gl.getParameter(gl.RENDERER) || '');
}

export function boot(doc) {
  const canvas = doc.getElementById('view');
  const win = doc.defaultView;

  let storage = null;
  try {
    storage = win.localStorage;
  } catch {
    // Storage blocked: settings last for this visit only.
  }
  // The effects chain smooths its own edges. Asking the canvas to do it as well costs a millisecond or two and shows nothing.
  const straight = !usesPost(GRAPHICS[new Settings(storage).get('graphics')]);
  let renderer;
  try {
    renderer = new THREE.WebGLRenderer({ canvas, antialias: straight, powerPreference: 'high-performance' });
  } catch {
    const play = doc.getElementById('play');
    play.textContent = 'This browser has WebGL switched off';
    play.disabled = true;
    doc.body.classList.remove('cold');
    return null;
  }
  renderer.toneMapping = THREE.ACESFilmicToneMapping;
  renderer.toneMappingExposure = EXPOSURE;

  const settings = new Settings(storage, { graphics: suggestGraphics(gpuName(renderer)) });
  const input = new Input(canvas);
  input.attach();

  /** Let the browser paint "Loading" before a level build holds the thread. */
  const painted = () => new Promise((done) => win.requestAnimationFrame(() => win.setTimeout(done, 0)));

  let game = null;
  const cold = new ColdOpen();
  const sky = new ColdOpenView(doc.getElementById('coldopen'));
  /** The first touch of anything skips to the menu, and lets the wind be heard. */
  const nudge = () => {
    if (game && game.mode !== 'title') return;
    cold.skip();
    if (!game) return;
    try {
      game.audio.unlock();
    } catch {
      // No sound here. The menu says nothing about it; Begin will log why.
    }
  };
  win.addEventListener('pointerdown', nudge);
  win.addEventListener('keydown', nudge);
  const drawTitle = (dt, elapsed) => {
    cold.update(cold.phase === 'black' ? elapsed : Math.min(0.25, elapsed)); // the level was built in the dark, and that time counts
    const { classList, style } = doc.body;
    classList.toggle('lit', cold.phase === 'title');
    style.setProperty('--title', cold.title.toFixed(3));
    sky.draw(cold, dt);
    if (cold.phase === 'title') game.audio.prepare(SPARE_MS);
  };
  const takeControl = async () => {
    // Audio must be created inside the click, before anything is awaited.
    try {
      game.audio.unlock();
      game.audio.setPaused(false);
    } catch (error) {
      console.warn('Playing without sound:', error);
    }
    await input.capture();
  };
  /** Off the title and onto the block. */
  const walkOn = (prologue = false) => {
    game.begin({ prologue });
    doc.body.classList.remove('cold');
  };
  const menu = new Menu(doc, settings, {
    play: async () => {
      menu.busy(true);
      await takeControl();
      menu.hide();
      if (game.mode === 'title') walkOn(true);
      else if (game.mode === 'paused') game.mode = game.resumeMode;
    },
    level: async (id) => {
      menu.busy(true, 'Loading');
      const control = takeControl();
      await painted();
      game.hud.hush();
      game.evolution.finish();
      game.jumpTo(id);
      await control;
      menu.hide();
      walkOn();
    },
    weather: (id) => game?.previewWeather(id),
    fullscreen: async () => {
      if (doc.fullscreenElement) {
        doc.exitFullscreen();
        return;
      }
      await doc.documentElement.requestFullscreen().catch(() => {});
      // In full screen, Chromium lets us hold Ctrl+W so a crouch-walk cannot close the tab.
      win.navigator.keyboard?.lock?.(['KeyW', 'ControlLeft', 'Tab']).catch(() => {});
    },
  });
  menu.busy(true, 'Loading');

  const pause = () => {
    if (!['play', 'talk', 'prologue', 'evolve', 'cutscene', 'footage', 'ending'].includes(game.mode)) return;
    game.resumeMode = game.mode;
    game.mode = 'paused';
    input.active = false;
    input.down.clear();
    game.audio.setPaused(true);
    menu.weather(game.weatherPreview);
    menu.show(RESUME);
  };
  let ejected = -Infinity;
  /** Esc gives the pointer back before the page hears about it. Over a tape, that is a man reaching for Stop. */
  input.onLockLost = () => {
    if (game.mode !== 'footage' || !doc.hasFocus()) {
      pause();
      return;
    }
    ejected = win.performance.now();
    game.vhs.close();
    input.loosen();
  };
  win.addEventListener('keydown', (e) => {
    // W on the pause screen turns the weather. In play W is a step forward, so there it takes Alt.
    if (e.code === 'KeyW' && !e.repeat && (game?.mode === 'paused' || (game?.mode === 'play' && e.altKey))) turnWeather();
    if (e.code === 'Escape' && input.active && input.fallback && game.mode !== 'footage' && win.performance.now() - ejected > 400) pause();
  });

  const turnWeather = () => menu.weather(game.cycleWeather());
  let last = win.performance.now();
  const frame = (now) => {
    const elapsed = (now - last) / 1000;
    const dt = Math.min(0.05, elapsed);
    last = now;
    if (!game.manual) {
      game.tick(dt);
      if (game.mode === 'title') drawTitle(dt, elapsed);
      else game.render();
      input.endFrame();
    }
    win.requestAnimationFrame(frame);
  };

  painted().then(() => {
    game = new Game({ renderer, input, doc, settings, speech: { synth: win.speechSynthesis, Utterance: win.SpeechSynthesisUtterance } });
    game.resize();
    win.addEventListener('resize', () => game.resize());
    game.onTitle = () => {
      input.release();
      cold.skip(); // seen it once
      doc.body.classList.add('cold');
      menu.show(START);
    };
    // Console access for playtesting: npm run dev, or ?debug on a built page.
    if (import.meta.env?.DEV || new URLSearchParams(win.location.search).has('debug')) win.coal = { game, input, settings, renderer };
    menu.weather(game.weatherPreview);
    menu.show(START);
    win.requestAnimationFrame(frame);
  });
}

if (typeof document !== 'undefined') boot(document);
