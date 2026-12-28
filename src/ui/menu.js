// Start and pause screen: play, playtest level select, settings.
import { LEVELS } from '../../data/levels.js';
import { WEATHER, WEATHER_ORDER } from '../../data/weather.js';
import { GRAPHICS } from '../engine/quality.js';
import { RENDER_SCALES, SENSITIVITY } from '../engine/settings.js';

export const levelLabel = (l) => `Level ${l.number}: ${l.name}${l.boss ? ' [Boss]' : ''}`;

export class Menu {
  /** on: { play(), level(id), weather(id or null), fullscreen() } */
  constructor(doc, settings, on) {
    const $ = (id) => doc.getElementById(id);
    this.root = $('title');
    this.playButton = $('play');
    this.playButton.addEventListener('click', () => on.play());
    $('fullscreen').addEventListener('click', () => on.fullscreen());

    this.levelButtons = LEVELS.map((l) => {
      const b = doc.createElement('button');
      b.type = 'button';
      b.textContent = levelLabel(l);
      b.addEventListener('click', () => on.level(l.id));
      $('levels').append(b);
      return b;
    });

    // Two drawers under the buttons, one open at a time.
    this.drawers = ['levels', 'settings'].map((id) => ({ id, button: $(`open-${id}`), panel: $(id) }));
    for (const d of this.drawers) d.button.addEventListener('click', () => this.open(this.opened === d.id ? null : d.id));
    this.open(null);

    const speed = $('sensitivity');
    Object.assign(speed, { min: SENSITIVITY.min, max: SENSITIVITY.max, step: SENSITIVITY.step });
    speed.addEventListener('input', () => settings.set('sensitivity', speed.value));
    const volume = $('volume');
    volume.addEventListener('input', () => settings.set('volume', volume.value));
    const invert = $('invert');
    invert.addEventListener('change', () => settings.set('invertY', invert.checked));
    const gloves = $('debug-gloves');
    gloves.addEventListener('change', () => settings.set('debugGloves', gloves.checked));
    for (const [id, key] of [['grant-moves', 'grantMoves'], ['voice-readout', 'voiceReadout']]) {
      const box = $(id);
      box.addEventListener('change', () => settings.set(key, box.checked));
      settings.subscribe((changed, value) => { if (changed === key) box.checked = value; });
    }
    this.weatherPick = $('weather');
    for (const id of ['', ...WEATHER_ORDER]) {
      const o = doc.createElement('option');
      o.value = id;
      o.textContent = id ? `${WEATHER[id].name} (${WEATHER[id].when})` : "The level's own";
      this.weatherPick.append(o);
    }
    this.weatherPick.addEventListener('change', () => on.weather(this.weatherPick.value || null));
    const graphics = $('graphics');
    for (const [value, { label }] of Object.entries(GRAPHICS)) {
      const o = doc.createElement('option');
      o.value = value;
      o.textContent = label;
      graphics.append(o);
    }
    graphics.addEventListener('change', () => settings.set('graphics', graphics.value));
    const scale = $('render-scale');
    for (const [value, label] of Object.entries(RENDER_SCALES)) {
      const o = doc.createElement('option');
      o.value = value;
      o.textContent = label;
      scale.append(o);
    }
    scale.addEventListener('change', () => settings.set('renderScale', scale.value));

    settings.subscribe((key, value) => {
      if (key === 'sensitivity') {
        speed.value = value;
        $('sensitivity-value').textContent = value.toFixed(2);
      } else if (key === 'volume') {
        volume.value = value;
        $('volume-value').textContent = `${Math.round(value * 100)}%`;
      } else if (key === 'invertY') invert.checked = value;
      else if (key === 'debugGloves') gloves.checked = value;
      else if (key === 'renderScale') scale.value = value;
      else if (key === 'graphics') graphics.value = value;
    });
  }

  /** 'levels', 'settings' or null for neither. */
  open(id) {
    this.opened = id;
    for (const d of this.drawers) {
      d.panel.hidden = d.id !== id;
      d.button.setAttribute('aria-expanded', String(d.id === id));
    }
  }

  /** Which season is being previewed, or null for the level's own weather. */
  weather(id) {
    this.weatherPick.value = id ?? '';
  }

  show(label) {
    this.playButton.textContent = label;
    this.busy(false);
    this.root.classList.add('on');
  }

  hide() {
    this.root.classList.remove('on');
  }

  busy(on, label) {
    for (const b of [this.playButton, ...this.levelButtons]) b.disabled = on;
    if (label) this.playButton.textContent = label;
  }
}
