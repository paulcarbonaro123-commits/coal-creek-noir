// Crosshair, subtitles, ammo, compass and fades. Plain DOM over the canvas.

export class Hud {
  constructor(doc) {
    const $ = (id) => doc.getElementById(id);
    this.el = {
      hud: $('hud'), crosshair: $('crosshair'), thought: $('thought'), speech: $('speech'), ammo: $('ammo'),
      compass: $('compass'), marker: $('marker'), points: $('points'), fade: $('fade'),
    };
    this.thoughtTime = 0;
    this.speechTime = 0;
    this.ammoTime = 0;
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
    this.el.hud.classList.toggle('on', on);
  }

  /** kind: '' | 'use' | 'climb' | 'hide' | 'lowered'. The dot changes; nothing pops up. */
  crosshair(kind) {
    if (this.kind === kind) return;
    this.kind = kind;
    this.el.crosshair.className = kind;
  }

  /** Howard, to himself. */
  think(text, seconds = 1.8 + text.length * 0.055) {
    this.el.thought.textContent = text;
    this.el.thought.classList.add('on');
    this.thoughtTime = seconds;
  }

  speak(name, text, color, seconds) {
    const who = this.el.speech.ownerDocument.createElement('b');
    who.textContent = `${name}: `;
    who.style.color = color;
    this.el.speech.replaceChildren(who, text);
    this.el.speech.classList.add('on');
    this.speechTime = seconds;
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
    const tick = (key, el) => {
      if (this[key] > 0) {
        this[key] -= dt;
        if (this[key] <= 0) el.classList.remove('on');
      }
    };
    tick('thoughtTime', this.el.thought);
    tick('speechTime', this.el.speech);
    tick('ammoTime', this.el.ammo);
    this.fadeLevel += Math.max(-dt * 1.8, Math.min(dt * 2.6, this.fadeTarget - this.fadeLevel));
    this.el.fade.style.opacity = this.fadeLevel.toFixed(3);
  }
}
