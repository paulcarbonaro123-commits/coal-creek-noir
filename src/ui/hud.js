// Crosshair, subtitles, ammo, compass and fades. Plain DOM over the canvas.

export class Hud {
  constructor(doc) {
    const $ = (id) => doc.getElementById(id);
    this.el = {
      hud: $('hud'), crosshair: $('crosshair'), thought: $('thought'), speech: $('speech'), ammo: $('ammo'),
      compass: $('compass'), marker: $('marker'), points: $('points'), fade: $('fade'),
      vignette: $('vignette'), hitmark: $('hitmark'), card: $('levelcard'),
      pipe: $('pipe'), ring: $('pipe').querySelector('.ring'), pipeText: $('pipe').querySelector('span'),
      toast: $('toast'), toastIcon: $('toast').querySelector('.icon'), toastSmall: $('toast').querySelector('small'),
      toastTitle: $('toast').querySelector('strong'), toastLine: $('toast').querySelector('.words span'),
    };
    this.voice = null; // a VoiceSystem, if anybody is listening
    this.said = { speech: '', thought: '' };
    this.toasts = [];
    this.toastTime = 0;
    this.thoughtTime = 0;
    this.speechTime = 0;
    this.ammoTime = 0;
    this.cardTime = 0;
    this.hitTime = 0;
    this.pain = 0;
    this.compassOn = true;
    this.fadeTarget = 0;
    this.fadeLevel = 0;
    this.cardinals = [['N', 0], ['E', Math.PI / 2], ['S', Math.PI], ['W', -Math.PI / 2]].map(([label, bearing]) => {
      const el = doc.createElement('i');
      el.textContent = label;
      this.el.points.append(el);
      return { el, bearing };
    });
  }

  show(on) {
    this.shown = on;
    this.el.hud.classList.toggle('on', on);
  }

  /** kind: '' | 'use' | 'climb' | 'hide' | 'lowered'. The dot changes; nothing pops up. */
  crosshair(kind) {
    if (this.kind === kind) return;
    this.kind = kind;
    this.el.crosshair.className = kind;
  }

  /** A standpipe in reach: { text, able, grip: 0..1 }, or null. */
  pipe(state) {
    this.el.pipe.classList.toggle('on', Boolean(state));
    if (!state) return;
    this.el.pipe.classList.toggle('able', state.able);
    if (this.el.pipeText.textContent !== state.text) this.el.pipeText.textContent = state.text;
    this.el.ring.style.strokeDashoffset = String(1 - state.grip);
  }

  /** A card that slides in from the right. Several wait their turn. { icon, small, title, line, color } */
  toast(card) {
    this.toasts.push(card);
  }

  #nextToast(dt) {
    if (!this.shown) return; // nobody reads one through a cutscene
    this.toastTime -= dt;
    if (this.toastTime <= 0.35) this.el.toast.classList.remove('on');
    if (this.toastTime > 0 || !this.toasts.length) return;
    const { icon, small, title, line, color } = this.toasts.shift();
    this.el.toastIcon.innerHTML = icon;
    this.el.toastSmall.textContent = small;
    this.el.toastTitle.textContent = title;
    this.el.toastLine.textContent = line;
    this.el.toast.style.setProperty('--ribbon', color);
    this.el.toast.classList.add('on');
    this.toastTime = 5;
  }

  /** Howard, to himself. */
  think(text, seconds = 1.8 + text.length * 0.055) {
    this.said.thought = text;
    this.voice?.say(text, { speaker: 'howard' });
    this.el.thought.textContent = text;
    this.el.thought.classList.add('on');
    this.thoughtTime = seconds;
  }

  /** `voice` is { volume, priority } for a line heard from across the street. */
  speak(name, text, color, seconds, voice = {}) {
    this.said.speech = text;
    this.voice?.say(text, { speaker: name.toLowerCase(), ...voice });
    const who = this.el.speech.ownerDocument.createElement('b');
    who.textContent = `${name}: `;
    who.style.color = color;
    this.el.speech.replaceChildren(who, text);
    this.el.speech.classList.add('on');
    this.speechTime = seconds;
  }

  /** Whatever was said last stays on screen until somebody says something else. */
  holdSpeech() {
    if (this.el.speech.classList.contains('on')) this.speechTime = 3600;
  }

  /** Cut whoever is talking, Howard's own head included. */
  hush() {
    this.voice?.stop();
    this.speechTime = 0;
    this.thoughtTime = 0;
    this.el.speech.classList.remove('on');
    this.el.thought.classList.remove('on');
  }

  /** Level name over the first seconds of play. */
  card(small, name, sub, seconds = 5) {
    const [a, b, c] = this.el.card.children;
    a.textContent = small;
    b.textContent = name;
    c.textContent = sub;
    this.el.card.classList.add('on');
    this.cardTime = seconds;
  }

  /** A tick on the crosshair when a round lands on somebody. */
  hit(strong) {
    this.el.hitmark.className = strong ? 'on strong' : 'on';
    this.hitTime = strong ? 0.28 : 0.16;
  }

  /** Howard keeps no health bar. The edges of the world close in instead. 0..1. */
  hurt(level) {
    this.pain = level;
  }

  ammo(rounds, reserve) {
    this.el.ammo.textContent = `${rounds} | ${reserve}`;
    this.el.ammo.classList.add('on');
    this.ammoTime = 2.6;
  }

  fade(to) {
    this.fadeTarget = to;
  }

  /** `yaw` is the view yaw; `target` is [x, z] or null. */
  updateCompass(pos, yaw, target) {
    this.el.compass.classList.toggle('on', this.compassOn);
    if (!this.compassOn) return;
    const heading = -yaw; // 0 = north (-z), clockwise positive
    const place = (el, bearing, clamp) => {
      let d = Math.atan2(Math.sin(bearing - heading), Math.cos(bearing - heading));
      const span = Math.PI / 2.4;
      const visible = Math.abs(d) <= span;
      if (clamp) d = Math.max(-span, Math.min(span, d));
      el.style.left = `${50 + (d / span) * 50}%`;
      el.style.opacity = visible || clamp ? '' : '0';
      return visible;
    };
    for (const c of this.cardinals) place(c.el, c.bearing, false);
    this.el.marker.hidden = !target;
    if (target) {
      const ahead = place(this.el.marker, Math.atan2(target[0] - pos.x, -(target[1] - pos.z)), true);
      this.el.marker.classList.toggle('edge', !ahead);
    }
  }

  update(dt) {
    // A line stays up for as long as somebody is still saying it.
    for (const k of ['speech', 'thought']) if (this[`${k}Time`] > 0 && this.voice?.saying(this.said[k])) this[`${k}Time`] = Math.max(this[`${k}Time`], 0.25);
    const tick = (key, el) => {
      if (this[key] > 0) {
        this[key] -= dt;
        if (this[key] <= 0) el.classList.remove('on');
      }
    };
    tick('thoughtTime', this.el.thought);
    tick('speechTime', this.el.speech);
    tick('ammoTime', this.el.ammo);
    tick('cardTime', this.el.card);
    this.#nextToast(dt);
    if (this.hitTime > 0) {
      this.hitTime -= dt;
      if (this.hitTime <= 0) this.el.hitmark.className = '';
    }
    this.el.vignette.style.opacity = this.pain.toFixed(3);
    this.fadeLevel += Math.max(-dt * 1.8, Math.min(dt * 2.6, this.fadeTarget - this.fadeLevel));
    this.el.fade.style.opacity = this.fadeLevel.toFixed(3);
  }
}
