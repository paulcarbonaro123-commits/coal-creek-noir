import * as THREE from 'three';
import { Game } from './game.js';
import { Input } from './engine/input.js';
import { Settings } from './engine/settings.js';
import { Menu } from './ui/menu.js';

const START = 'Walk the block';

export function boot(doc) {
  const canvas = doc.getElementById('view');
  const win = doc.defaultView;

  let renderer;
  try {
    renderer = new THREE.WebGLRenderer({ canvas, antialias: true, powerPreference: 'high-performance' });
  } catch {
    const play = doc.getElementById('play');
    play.textContent = 'This browser has WebGL switched off';
    play.disabled = true;
    return null;
  }
  renderer.toneMapping = THREE.ACESFilmicToneMapping;
  renderer.toneMappingExposure = 1.35;

  let storage = null;
  try {
    storage = win.localStorage;
  } catch {
    // Storage blocked: settings last for this visit only.
  }
  const settings = new Settings(storage);
  const input = new Input(canvas);
  input.attach();

  /** Let the browser paint "Loading" before a level build holds the thread. */
  const painted = () => new Promise((done) => win.requestAnimationFrame(() => win.setTimeout(done, 0)));

  let game = null;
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
  const menu = new Menu(doc, settings, {
    play: async () => {
      menu.busy(true);
      await takeControl();
      menu.hide();
      if (game.mode === 'title') game.begin();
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
      game.begin();
    },
    weather: () => turnWeather(),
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
    if (!['play', 'evolve', 'cutscene', 'ending'].includes(game.mode)) return;
    game.resumeMode = game.mode;
    game.mode = 'paused';
    input.active = false;
    input.down.clear();
    game.audio.setPaused(true);
    menu.weather(game.level.env.weather.name);
    menu.show('Resume');
  };
  input.onLockLost = pause;
  win.addEventListener('keydown', (e) => {
    // W on the pause screen turns the weather. In play W is a step forward, so there it takes Alt.
    if (e.code === 'KeyW' && !e.repeat && (game?.mode === 'paused' || (game?.mode === 'play' && e.altKey))) turnWeather();
    if (e.code === 'Escape' && input.active && input.fallback) pause();
  });

  const turnWeather = () => menu.weather(game.cycleWeather());
  let last = win.performance.now();
  const frame = (now) => {
    const dt = Math.min(0.05, (now - last) / 1000);
    last = now;
    if (!game.manual) {
      game.tick(dt);
      game.render();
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
      menu.show(START);
    };
    // Console access for playtesting: npm run dev, or ?debug on a built page.
    if (import.meta.env?.DEV || new URLSearchParams(win.location.search).has('debug')) win.coal = { game, input, settings, renderer };
    menu.weather(game.level.env.weather.name);
    menu.show(START);
    win.requestAnimationFrame(frame);
  });
}

if (typeof document !== 'undefined') boot(document);
