import * as THREE from 'three';
import { Game } from './game.js';
import { Input } from './engine/input.js';

export function boot(doc) {
  const canvas = doc.getElementById('view');
  const title = doc.getElementById('title');
  const play = doc.getElementById('play');
  const win = doc.defaultView;

  let renderer;
  try {
    renderer = new THREE.WebGLRenderer({ canvas, antialias: false, powerPreference: 'high-performance' });
  } catch {
    play.textContent = 'This browser has WebGL switched off';
    play.disabled = true;
    return null;
  }

  const input = new Input(canvas);
  input.attach();
  const game = new Game({ renderer, input, doc });
  game.resize();
  win.addEventListener('resize', () => game.resize());

  const start = async () => {
    // Audio must be created inside the click, before anything is awaited.
    try {
      game.audio.unlock();
    } catch (error) {
      console.warn('Playing without sound:', error);
    }
    await input.capture();
    title.classList.remove('on');
    if (game.mode === 'title') game.begin();
    else if (game.mode === 'paused') game.mode = game.resumeMode;
  };
  const pause = () => {
    if (game.mode !== 'play' && game.mode !== 'evolve') return;
    game.resumeMode = game.mode;
    game.mode = 'paused';
    input.active = false;
    input.down.clear();
    game.audio.setPaused(true);
    play.textContent = 'Back to the street';
    title.classList.add('on');
  };
  play.addEventListener('click', start);
  input.onLockLost = pause;
  win.addEventListener('keydown', async (e) => {
    if (e.code === 'Escape' && input.fallback) pause();
    if (e.code === 'KeyF' && input.active) {
      if (doc.fullscreenElement) doc.exitFullscreen();
      else {
        await doc.documentElement.requestFullscreen().catch(() => {});
        // In full screen, Chromium lets us hold Ctrl+W so a crouch-walk cannot close the tab.
        win.navigator.keyboard?.lock?.(['KeyW', 'ControlLeft', 'Tab']).catch(() => {});
      }
    }
  });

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
  play.textContent = 'Walk the block';
  win.requestAnimationFrame(frame);

  // Console access for playtesting: npm run dev, or ?debug on a built page.
  if (import.meta.env?.DEV || new URLSearchParams(win.location.search).has('debug')) win.coal = { game, input };
  return game;
}

if (typeof document !== 'undefined') boot(document);
