// People who talk: looping arguments, one-time briefings with asides, and the liquor store's steady trade.
import { VOICES } from '../../data/dialogue.js';
import { PRIORITY } from '../audio/voiceSystem.js';
import { castMember, poseClutch, poseIdle, poseLean, poseLook, poseTalk, poseWalk, poseWarmHands } from './humanoid.js';

const HEARING = 17;
const SUBTITLES = 9;
const ACTIVE = 26;
const NOTICE = 5.5;

export class Conversation {
  /**
   * people: { [who]: { x, y, z, yaw, pose, base } }, pose: idle | clutch | warm | lean.
   * loop: lines that repeat for as long as anyone is near. reaction: lines after a gunshot.
   */
  constructor(scene, { people, loop = null, reaction = null }) {
    this.people = Object.entries(people).map(([who, p]) => {
      const rig = castMember(who);
      Object.assign(rig.base, p.base);
      rig.root.position.set(p.x, p.y, p.z);
      rig.root.rotation.y = p.yaw;
      scene.add(rig.root);
      return { who, rig, home: p, voice: VOICES[who] };
    });
    this.center = ['x', 'y', 'z'].map((a) => this.people.reduce((s, p) => s + p.home[a], 0) / this.people.length);
    this.loop = loop;
    this.reaction = reaction;
    this.#play(loop, true);
    this.gap = 0.8;
  }

  #play(script, looping, onDone = null) {
    this.script = script;
    this.looping = looping;
    this.onDone = onDone;
    this.index = -1;
    this.left = 0;
    this.talkFor = 0;
    this.gap = 0.25;
    this.speaker = null;
  }

  /** Say something once. A loop, if there is one, picks up where it left off. */
  say(script, onDone = null) {
    if (this.looping && this.script) this.resume = this.index;
    this.#play(script, false, onDone);
  }

  get busy() {
    return this.script !== null && !this.looping;
  }

  distance(ear) {
    return Math.hypot(...this.center.map((v, i) => v + (i === 1 ? 1.6 : 0) - ear[i]));
  }

  /** They notice gunfire. Briefly. */
  hearGunshot() {
    if (!this.reaction || !this.looping) return;
    this.say(this.reaction);
    this.gap = 1.1;
  }

  update(dt, { ear, audio, hud }) {
    const distance = this.distance(ear);
    if (this.script && (distance < ACTIVE || this.busy)) this.#talk(dt, distance, ear, audio, hud);
    for (const p of this.people) {
      const { rig, home } = p;
      if (distance > 45) continue;
      const talking = this.speaker === p.who;
      poseIdle(rig, dt);
      if (home.pose === 'clutch') poseClutch(rig);
      else if (home.pose === 'lean') poseLean(rig);
      else if (home.pose === 'warm' && !talking) poseWarmHands(rig);
      poseTalk(rig, talking, p.voice.gesture, dt);
      const near = Math.hypot(home.x - ear[0], home.z - ear[2]) < NOTICE;
      const partner = this.people.find((o) => o !== p && (this.speaker === o.who || !this.speaker));
      const target = near && !talking ? ear : partner ? [partner.home.x, partner.home.y + 1.6, partner.home.z] : near ? ear : null;
      poseLook(rig, target, near ? 0.9 : 0.6, dt);
      poseWalk(rig, p.moved ?? 0, dt);
    }
  }

  #talk(dt, distance, ear, audio, hud) {
    if (this.gap > 0) {
      this.gap -= dt;
      return;
    }
    this.left -= dt;
    const speaking = this.index >= 0 && this.left > -5 && audio.voice?.saying(this.script[this.index]?.text);
    if (this.left <= 0 && !speaking && !this.#advance()) return;
    const line = this.script[this.index];
    const voice = VOICES[line.who];
    if (!this.announced && (distance < SUBTITLES || this.busy)) {
      this.announced = true;
      if (distance < SUBTITLES * 1.6) {
        const volume = Math.min(1, Math.max(0.1, 1.15 - distance / HEARING));
        hud.speak(voice.name, line.text, voice.color, this.left - 0.2, this.looping ? { volume, priority: PRIORITY.overheard } : { volume });
      }
    }
    this.talkFor -= dt;
    this.speaker = this.talkFor > 0 ? line.who : null;
    if (!this.speaker) return;
    this.syllable -= dt;
    if (this.syllable > 0) return;
    this.syllable = 0.12 + Math.random() * 0.1;
    const who = this.people.find((p) => p.who === line.who);
    if (distance < HEARING) audio.syllable(who ? [who.home.x, who.home.y + 1.6, who.home.z] : this.unseen === line.who ? this.center : ear, voice.pitch);
  }

  /** Next line. False when there is nothing left to say. */
  #advance() {
    this.index += 1;
    if (this.index >= this.script.length) {
      if (this.looping) {
        this.index = 0;
        this.gap = 1.6;
      } else {
        const done = this.onDone;
        const from = this.resume ?? -1;
        this.#play(this.loop, true);
        this.index = Math.max(-1, from - 1); // finish the interrupted thought
        this.gap = 0.9;
        done?.();
        return false;
      }
    }
    const { text } = this.script[this.index];
    this.left = 1.5 + text.length * 0.052;
    this.talkFor = Math.min(this.left - 0.5, 0.35 + text.length * 0.045);
    this.announced = false;
    this.syllable = 0;
    return this.gap <= 0;
  }
}

/** Someone with something to tell Howard once, and asides for as long as he keeps asking. */
export class Contact extends Conversation {
  constructor(scene, { person, who, briefing, asides, onBriefed = () => {} }) {
    super(scene, { people: { [who]: person } });
    Object.assign(this, { who, briefing, asides, onBriefed, briefed: false, aside: 0 });
  }

  talk() {
    if (this.busy) return;
    if (!this.briefed) {
      this.briefed = true;
      this.say(this.briefing, this.onBriefed);
      return;
    }
    this.say([{ who: this.who, text: this.asides[this.aside % this.asides.length] }]);
    this.aside += 1;
  }

  /** Howard knows something now. Said once, whatever they had been saying before. */
  confront(script, onDone) {
    if (this.busy) return;
    this.briefed = true;
    this.say(script, onDone);
  }

  update(dt, context) {
    super.update(dt, context);
    if (!this.briefed && !this.hold && context.near !== false && this.distance(context.ear) < 3.4) this.talk();
  }
}

/** Somebody on the far side of a door. No one to look at, only where the voice comes from. */
export class Unseen extends Conversation {
  constructor(scene, { at, who, script, asides, onDone = () => {} }) {
    super(scene, { people: {} });
    Object.assign(this, { center: at, unseen: who, script_: script, asides, onDone_: onDone, told: false, aside: 0 });
  }

  talk() {
    if (this.busy) return;
    if (!this.told) {
      this.told = true;
      this.say(this.script_, this.onDone_);
      return;
    }
    this.say([{ who: this.unseen, text: this.asides[this.aside % this.asides.length] }]);
    this.aside += 1;
  }
}

/** Harlan Cross, on his way out. He says his piece, and then he is a door swinging. */
export class Rival extends Conversation {
  constructor(scene, { person, script, route, speed = 1.75 }) {
    super(scene, { people: { harlan: person } });
    Object.assign(this, { lines: script, route, speed, state: 'waiting', leg: 0 }); // waiting | here | leaving | gone
  }

  /** Howard has walked in on him. */
  meet() {
    if (this.state !== 'waiting') return;
    this.state = 'here';
    this.stay = 3.2;
    this.say(this.lines);
  }

  update(dt, context) {
    if (this.state === 'gone') return;
    const [me] = this.people;
    me.moved = 0;
    if (this.state === 'here') {
      this.stay -= dt;
      if (this.stay <= 0) this.state = 'leaving';
    } else if (this.state === 'leaving' && this.leg < this.route.length) {
      const [tx, tz] = this.route[this.leg];
      const { home, rig } = me;
      const d = Math.hypot(tx - home.x, tz - home.z);
      me.moved = Math.min(d, this.speed * dt);
      if (d < 0.08) this.leg += 1;
      else {
        home.x += ((tx - home.x) / d) * me.moved;
        home.z += ((tz - home.z) / d) * me.moved;
        const turn = Math.atan2(tx - home.x, tz - home.z) - rig.root.rotation.y;
        rig.root.rotation.y += Math.atan2(Math.sin(turn), Math.cos(turn)) * Math.min(1, dt * 7);
        rig.root.position.set(home.x, home.y, home.z);
        this.center = [home.x, home.y, home.z];
      }
    }
    super.update(dt, context);
  }

  leave() {
    this.state = 'gone';
    this.people[0].rig.root.visible = false;
  }
}

/** Someone is always on the way to, or from, the liquor store. */
export class Customer {
  constructor(scene, world) {
    this.world = world;
    this.rig = castMember('customer');
    this.bag = this.rig.arms[0].hand;
    scene.add(this.rig.root);
    this.route = [[36, 6.6], [-4.4, 6.6], [-5, 7.75]];
    this.#restart();
    this.pos.x = 14; // already on the way when the game starts
  }

  #restart() {
    this.leg = 1;
    this.inbound = true;
    this.pos = { x: this.route[0][0], z: this.route[0][1] };
    this.wait = 0;
    this.rig.root.visible = true;
  }

  /** Bounds for aim checks, or null while inside the store. */
  get bounds() {
    if (!this.rig.root.visible) return null;
    const { x, y, z } = this.rig.root.position;
    return { min: [x - 0.35, y, z - 0.35], max: [x + 0.35, y + 1.85, z + 0.35] };
  }

  update(dt, player, audio) {
    if (this.wait > 0) {
      this.wait -= dt;
      if (this.wait > 0) return;
      if (this.inbound) {
        this.inbound = false;
        this.leg = 1;
        this.pos = { x: -5, z: 7.75 };
        this.rig.root.visible = true;
        audio.playAt('door_bell', [-5, 2.2, 7.6], { volume: 0.4, ref: 2.5 });
      } else if (Math.hypot(player.x - this.route[0][0], player.z - this.route[0][1]) > 24) this.#restart();
      else this.wait = 3;
      return;
    }
    const [tx, tz] = this.route[this.leg];
    const dx = tx - this.pos.x;
    const dz = tz - this.pos.z;
    const d = Math.hypot(dx, dz);
    const ahead = Math.hypot(player.x - (this.pos.x + (dx / (d || 1)) * 0.7), player.z - (this.pos.z + (dz / (d || 1)) * 0.7));
    const step = ahead < 0.75 ? 0 : Math.min(d, 1.15 * dt);
    if (d < 0.05) {
      if (this.inbound && this.leg < 2) this.leg = 2;
      else if (!this.inbound && this.leg > 0) this.leg = 0;
      if ((this.inbound && Math.hypot(this.pos.x + 5, this.pos.z - 7.75) < 0.1) || (!this.inbound && this.pos.x > 35.9)) {
        this.rig.root.visible = false;
        this.wait = this.inbound ? 7 : 10;
        if (this.inbound) audio.playAt('door_bell', [-5, 2.2, 7.6], { volume: 0.4, ref: 2.5 });
      }
    } else {
      this.pos.x += (dx / d) * step;
      this.pos.z += (dz / d) * step;
      this.rig.root.rotation.y = Math.atan2(dx, dz);
    }
    const y = this.world.support(this.pos.x, this.pos.z, 0.2)?.y ?? 0;
    this.rig.root.position.set(this.pos.x, y, this.pos.z);
    poseIdle(this.rig, dt);
    poseWalk(this.rig, step, dt);
    poseLook(this.rig, [player.x, 1.6, player.z], Math.hypot(player.x - this.pos.x, player.z - this.pos.z) < 4 ? 0.8 : 0, dt);
  }
}
