// The shared machinery: Howard, his tools, the camera and the clock. Levels plug into it.
import * as THREE from 'three';
import { HOWARD } from '../data/dialogue.js';
import { levelById, loadout } from '../data/levels.js';
import { LEADS } from '../data/notepad.js';
import { DAMAGE, PULSE } from '../data/weapons.js';
import { AudioEngine } from './audio/engine.js';
import { rayBox } from './engine/collision.js';
import { DayNight } from './engine/daynight.js';
import { pickTarget } from './engine/interaction.js';
import { Player } from './engine/player.js';
import { pixelRatio, Settings } from './engine/settings.js';
import { CoalStreet } from './levels/coalStreet.js';
import { Depot } from './levels/depot.js';
import { TowYard } from './levels/towyard.js';
import { DialogueScene, Ending } from './ui/cutscene.js';
import { EvolutionSequence, SKIP_KEYS } from './ui/evolution.js';
import { Hud } from './ui/hud.js';
import { Notepad } from './ui/notepad.js';
import { Lamp } from './weapons/lamp.js';
import { Revolver } from './weapons/revolver.js';
import { footstepRadius, NOISE } from './world/noise.js';

const LEVEL_CLASSES = { street: CoalStreet, depot: Depot, towyard: TowYard };
const SEE_THROUGH = new Set(['chainlink', 'bars', 'gate', 'rail', 'grate', 'maggate']);
const MAX_HEALTH = 100;

export class Game {
  constructor({ renderer, input, doc, settings = new Settings() }) {
    this.renderer = renderer;
    this.input = input;
    this.settings = settings;
    this.mode = 'title'; // title | play | paused | evolve | cutscene | ending
    this.time = 0;
    this.tapesFound = 0;
    this.onTitle = () => {};

    this.camera = new THREE.PerspectiveCamera(74, 1, 0.05, 160);
    this.audio = new AudioEngine(this.camera);
    this.gun = new Revolver(this.audio);
    this.lamp = new Lamp(this.audio, this.gun.scene);
    this.hud = new Hud(doc);
    this.notepad = new Notepad(doc.getElementById('notepad'));
    const evo = doc.getElementById('evolution');
    this.skipPrompt = doc.getElementById('skip');
    this.evolution = new EvolutionSequence(this.audio, {
      root: evo, flash: evo.querySelector('.flash'), heading: evo.querySelector('strong'), detail: evo.querySelector('span'), skip: this.skipPrompt,
    });
    this.scenePlayer = new DialogueScene(doc, this);
    this.ending = new Ending(doc, this.audio);
    this.ambient = { color: new THREE.Color(), intensity: 1, warm: 1 };

    settings.subscribe((key, value) => {
      if (key === 'sensitivity' || key === 'invertY') input[key] = value;
      else if (key === 'volume') this.audio.setVolume(value);
      else if (key === 'renderScale') this.resize();
    });
    this.loadLevel('street');
  }

  // -------------------------------------------------------------- levels ----

  /** Build a level from scratch. `carried` is what Howard already has; the rest is granted. */
  loadLevel(id, carried = {}) {
    const def = levelById(id);
    const gear = loadout(def, carried);
    this.level?.dispose();
    this.decals = [];
    this.daynight = new DayNight('night');
    this.sky = this.daynight.update(0);
    this.target = null;
    this.evolving = null;
    this.leaving = null;
    this.downTimer = 0;
    this.health = MAX_HEALTH;
    this.sinceHurt = 99;
    this.hud.hurt(0);
    this.tapesFound = gear.tapes;
    this.introduced = false;

    this.gun.setVersion(gear.revolver);
    this.gun.reserve = gear.reserve;
    this.lamp.setVersion(gear.lamp);
    this.lamp.on = false;

    this.level = new LEVEL_CLASSES[id](this, def, gear);
    this.audio.attach(this.level.scene, this.level.world);
    this.player = new Player(this.level.world, def.start, def.ladders.map((l) => ({ ...l })));
    this.#bindPlayer();
    this.level.build();
    this.#placeCamera();
    this.level.env.settle(this.sky, this.camera);
    this.renderer.compile?.(this.level.scene, this.camera);
  }

  #bindPlayer() {
    const at = (h) => [this.player.pos.x, this.player.pos.y + h, this.player.pos.z];
    this.player.events = {
      step: (surface, gait) => {
        this.audio.footstep(surface, gait);
        this.emitNoise(footstepRadius(surface, gait), at(0.3));
      },
      land: (impact, surface) => {
        this.audio.footstep(surface, 'sprint');
        if (impact > 3) this.audio.play('land', { volume: Math.min(0.8, impact * 0.09) });
        const soft = surface === 'fresh_snow' || surface === 'dirt' ? 0.5 : 1;
        this.emitNoise(NOISE.land_hard * soft * Math.min(1.5, impact / 6), at(0.3));
      },
      rung: () => {
        this.audio.play(`step_metal_${Math.floor(Math.random() * 4)}`, { volume: 0.16, rate: 1.25, reverb: 0.2 });
        this.emitNoise(NOISE.ladder_rung, at(0.5));
      },
    };
  }

  get carried() {
    return { revolver: this.gun.version, lamp: this.lamp.version, tapes: this.tapesFound, reserve: this.gun.reserve };
  }

  /** Fade out, then on to the next level with everything Howard is carrying. */
  leaveLevel() {
    if (this.leaving) return;
    this.leaving = this.level.def.next;
    this.hud.fade(1);
  }

  begin() {
    this.mode = 'play';
    this.hud.show(true);
    this.hud.ammo(this.gun.rounds, this.gun.reserve);
    if (this.introduced) return;
    this.introduced = true;
    this.hud.fadeLevel = 1;
    this.hud.fade(0);
    const { number, card, sub } = this.level.def;
    this.hud.card(`Chapter 1, Level ${number}`, card, sub);
    this.hud.think(HOWARD[this.level.opening], 6);
  }

  toTitle() {
    this.loadLevel('street');
    this.mode = 'title';
    this.hud.show(false);
    this.hud.fadeLevel = 1;
    this.hud.fade(0);
    this.onTitle();
  }

  // ------------------------------------------------------------- actions ----

  /** Everything loud goes through here so the guards hear what the player hears. */
  emitNoise(radius, pos, linger = 0) {
    if (this.mode !== 'play') return 0;
    return this.level.hearNoise({ radius, pos, linger });
  }

  /** Queue a V1 -> V2 cutscene. `apply` runs when it ends or is skipped. */
  evolve(kind, apply, delay = 0.45) {
    if (this.evolving || this.mode !== 'play') return;
    this.evolving = { kind, apply, left: delay };
  }

  #startEvolution() {
    const { kind, apply } = this.evolving;
    this.evolving = null;
    this.mode = 'evolve';
    this.hud.show(false);
    this.hud.fade(0);
    this.hud.fadeLevel = 0;
    if (this.notepad.open) this.toggleNotepad();
    this.skipPrompt.classList.add('on');
    this.evolution.start(kind, () => {
      this.skipPrompt.classList.remove('on');
      if (kind === 'revolver') this.gun.setVersion(2);
      else {
        this.lamp.setVersion(2);
        this.lamp.on = true;
      }
      this.gun.lowered = 1;
      this.mode = 'play';
      this.hud.show(true);
      this.hud.fadeLevel = 1;
      this.hud.ammo(this.gun.rounds, this.gun.reserve);
      apply();
    });
  }

  /** scene: see DialogueScene.start. */
  playScene(scene, onDone) {
    this.mode = 'cutscene';
    this.hud.show(false);
    this.hud.hush();
    if (this.notepad.open) this.toggleNotepad();
    this.scenePlayer.start(scene, () => {
      this.mode = 'play';
      this.hud.show(true);
      onDone();
    });
  }

  endChapter() {
    this.mode = 'ending';
    this.hud.show(false);
    this.audio.stopAll();
    this.ending.start(() => this.toTitle());
  }

  addTape() {
    this.hud.think(HOWARD.tape[this.tapesFound % HOWARD.tape.length]);
    this.tapesFound += 1;
    this.refreshNotepad();
  }

  /** Pickups. False when Howard has no use for one right now. */
  collect(kind) {
    if (kind === 'ammo') {
      this.gun.reserve += 12;
      this.audio.play('pickup', { volume: 0.5 });
      this.hud.ammo(this.gun.rounds, this.gun.reserve);
      this.hud.think(HOWARD.ammo);
      return true;
    }
    if (this.health > MAX_HEALTH - 5) {
      this.hud.think(HOWARD.coffee_full);
      return false;
    }
    this.health = Math.min(MAX_HEALTH, this.health + 65);
    this.audio.play('sip', { volume: 0.5 });
    this.hud.think(HOWARD.coffee);
    return true;
  }

  hurt(damage) {
    if (damage <= 0 || this.downTimer > 0 || this.mode !== 'play') return;
    this.health -= damage;
    this.sinceHurt = 0;
    this.audio.play('hurt', { volume: 0.7 });
    this.player.pitch = Math.min(1.5, this.player.pitch + damage * 0.0016);
    if (this.health <= 0) this.knockOut('shot_down');
    else if (this.health < 40 && !this.warned) {
      this.warned = true;
      this.hud.think(HOWARD.hurt);
    }
  }

  /** Caught or shot down: fade, and come to at the last checkpoint. */
  knockOut(line) {
    if (this.downTimer > 0) return;
    this.downTimer = 1.5;
    this.downLine = line;
    this.audio.play('caught', { volume: 0.6, reverb: 0.4 });
    this.hud.fade(1);
  }

  #recover(dt) {
    const before = this.downTimer;
    this.downTimer -= dt;
    if (before > 0.6 && this.downTimer <= 0.6) {
      this.player.place(this.level.checkpoint);
      this.health = MAX_HEALTH;
      this.warned = false;
      if (this.gun.rounds + this.gun.reserve < 12) this.gun.reserve = 12; // never strand anyone without a shot
      for (const g of this.level.guards) if (g.brain.state !== 'down') g.brain.reset();
      this.level.onRespawn();
      this.hud.fade(0);
      this.hud.think(HOWARD[this.downLine]);
    }
    this.#placeCamera();
  }

  #fire(eye, dir) {
    const result = this.gun.tryFire();
    if (!result) return;
    this.hud.ammo(this.gun.rounds, this.gun.reserve);
    if (result === 'empty') {
      if (this.gun.reserve === 0) this.hud.think(HOWARD.empty);
      return;
    }
    const { level } = this;
    this.player.pitch = Math.min(1.5, this.player.pitch + this.gun.spec.recoil * 0.35);
    level.env.flash(eye.map((v, i) => v + dir[i]), 0xffb45a, 70);

    // Bullets pass through chain-link, bars and grating.
    const wall = level.world.raycast(eye, dir, 90, (c) => !SEE_THROUGH.has(c.kind));
    let reach = wall?.distance ?? 90;
    let struck = null;
    for (const t of level.targets()) {
      const d = rayBox(eye, dir, t.bounds.min, t.bounds.max);
      if (d < reach) {
        reach = d;
        struck = t;
      }
    }
    if (struck) {
      const head = rayBox(eye, dir, struck.headBounds.min, struck.headBounds.max) < Infinity;
      const outcome = struck.hit((head ? DAMAGE.head : DAMAGE.body) * (this.gun.version >= 2 ? 1 : 0.75), eye);
      if (outcome) {
        this.hud.hit(outcome === 'down');
        const at = eye.map((v, i) => v + dir[i] * reach);
        this.audio.playAt('body_hit', at, { volume: 0.8, reverb: 0.1 });
        level.puff(at, { color: 0x9a948a, size: 0.35, life: 0.35 });
        if (outcome === 'down' && level.def.id === 'street') this.hud.think(HOWARD.lookout_down);
      }
    } else if (!level.onShot(eye, dir, reach) && wall) this.#impact(eye, dir, wall);
    this.emitNoise(this.gun.spec.noiseRadius, eye);
    level.hearGunshot(eye);
  }

  #impact(eye, dir, { distance, collider }) {
    const p = eye.map((v, i) => v + dir[i] * distance);
    // Face normal: the axis on which the hit point sits on the box surface.
    let axis = 0;
    let best = Infinity;
    for (let a = 0; a < 3; a++) {
      const gap = Math.min(Math.abs(p[a] - collider.min[a]), Math.abs(p[a] - collider.max[a]));
      if (gap < best) {
        best = gap;
        axis = a;
      }
    }
    const n = [0, 0, 0];
    n[axis] = -Math.sign(dir[axis]) || 1;
    if (this.decals.length < 24) {
      this.decals.push(new THREE.Mesh(new THREE.CircleGeometry(0.035, 10), new THREE.MeshBasicMaterial({ color: 0x0a0a0c, polygonOffset: true, polygonOffsetFactor: -4, polygonOffsetUnits: -4 })));
    } else this.decals.push(this.decals.shift());
    const decal = this.decals.at(-1);
    decal.position.set(...p.map((v, i) => v + n[i] * 0.012));
    decal.lookAt(...decal.position.toArray().map((v, i) => v + n[i]));
    this.level.scene.add(decal);
    const metal = collider.surface.startsWith('metal');
    const out = p.map((v, i) => v + n[i] * 0.1);
    this.level.puff(out, metal ? { name: 'spark', color: 0xffc070, size: 0.4, life: 0.14, rise: 0, opacity: 1 } : { color: 0x8a867c, size: 0.6, life: 0.7 });
    this.audio.playAt(metal ? 'ricochet' : 'impact', p, { volume: metal ? 0.6 : 0.8 });
    // A round into sheet metal rings where it lands, which is a useful place to be loud.
    if (metal) this.emitNoise(NOISE.gun_impact_metal, out);
  }

  /** V2 lamp: everything electric ahead of Howard goes out, and so do people's eyes. */
  #pulse(eye, dir) {
    if (!this.lamp.pulse()) return;
    const { level } = this;
    level.env.flash(eye.map((v, i) => v + dir[i] * 0.6), 0xc9d2ff, 220);
    const dark = level.env.pulse(level.world, eye, dir, PULSE.range);
    dark.slice(0, 5).forEach((f) => {
      this.audio.playAt('bulb_pop', f.pos, { volume: 0.7, ref: 3, rate: 0.85 + Math.random() * 0.3 });
      level.puff(f.pos, { name: 'spark', color: 0xbfd0ff, size: 1.6, life: 0.3, rise: 0, opacity: 1 });
    });
    for (const { brain } of level.guards) {
      const d = brain.eye.map((v, i) => v - eye[i]);
      const len = Math.hypot(...d);
      const ahead = (d[0] * dir[0] + d[1] * dir[1] + d[2] * dir[2]) / (len || 1);
      if (len < PULSE.range && ahead > 0.3 && level.world.lineOfSight(eye, brain.eye)) brain.dazzle(PULSE.dazzle);
    }
    this.emitNoise(NOISE.arc_pulse, eye);
    level.onPulse(dark, eye, dir);
  }

  // ------------------------------------------------------------- notepad ----

  notes() {
    return {
      level: this.level.def.id, lead: this.level.lead, tapes: this.tapesFound, gun: this.gun.version, lamp: this.lamp.version,
      compassOn: this.hud.compassOn, ...this.level.notes(),
    };
  }

  refreshNotepad() {
    this.notepad.refresh(this.notes());
  }

  toggleNotepad() {
    this.audio.play('paper_flip', { volume: 0.45 });
    return this.notepad.toggle(this.notes());
  }

  resize() {
    const canvas = this.renderer.domElement;
    const w = canvas.clientWidth || 1;
    const h = canvas.clientHeight || 1;
    const scale = this.settings.get('renderScale');
    this.renderer.setPixelRatio(pixelRatio(scale, canvas.ownerDocument?.defaultView?.devicePixelRatio));
    this.renderer.setSize(w, h, false);
    canvas.classList.toggle('retro', scale === 'retro');
    this.aspect = w / h;
    this.camera.aspect = this.aspect;
    this.camera.updateProjectionMatrix();
  }

  // --------------------------------------------------------------- frame ----

  tick(dt) {
    if (this.mode === 'paused') return;
    this.time += dt;
    this.sky = this.daynight.update(dt);
    if (this.mode === 'play') this.#play(dt);
    else if (this.mode === 'evolve') {
      if (this.input.hit(...SKIP_KEYS)) this.evolution.finish();
      else this.evolution.update(dt);
    } else if (this.mode === 'cutscene') {
      if (this.input.hit(...SKIP_KEYS)) this.scenePlayer.finish();
      else this.scenePlayer.update(dt);
      if (this.scenePlayer.running) this.scenePlayer.placeCamera(this.camera);
      else this.#placeCamera();
    } else if (this.mode === 'ending') {
      if (this.input.hit(...SKIP_KEYS)) this.ending.advance();
      this.ending.update(dt);
    } else if (this.mode === 'title') this.level.titleCamera?.(this.camera, this.time);

    this.hud.update(dt);
    this.level.update(dt);
    this.audio.update(dt, { indoors: this.level.env.indoors > 0.5 });
  }

  #play(dt) {
    const { input, player, level } = this;
    if (this.downTimer > 0) {
      this.#recover(dt);
      return;
    }
    if (this.leaving && this.hud.fadeLevel > 0.99) {
      this.loadLevel(this.leaving, this.carried);
      this.begin();
      return;
    }
    if (this.evolving) {
      this.evolving.left -= dt;
      this.hud.fade(this.evolving.left < 0.45 ? 1 : 0);
      if (this.evolving.left <= 0) {
        this.#startEvolution();
        return;
      }
    }

    if (input.hit('KeyN')) this.daynight.advance();
    if (input.hit('Tab')) this.toggleNotepad();
    if (input.hit('KeyM')) {
      this.hud.compassOn = !this.hud.compassOn;
      this.refreshNotepad();
    }
    if (input.hit('KeyP')) this.settings.set('renderScale', this.settings.get('renderScale') === 'retro' ? 'native' : 'retro');

    player.update(dt, input);
    this.#placeCamera();

    // Hands.
    const eye = player.eyePosition();
    const dir = player.forward();
    this.target = this.notepad.open ? null : pickTarget(level.items, eye, dir, level.world);
    if (input.hit('KeyE')) {
      if (this.target) this.target.use();
      else if (player.hiding) level.leaveHide();
      else if (player.mode === 'ladder') input.hits.add('Space');
    } else if (player.hiding && input.hit('Space')) level.leaveHide();
    if (this.mode !== 'play') return; // that was a cutscene

    // Gun and lamp.
    const civilian = level.aimingAtCivilian(eye, dir);
    const lower = civilian || this.notepad.open || player.mode !== 'walk' || Boolean(this.evolving);
    if (input.hit('Mouse0') && !lower) this.#fire(eye, dir);
    if (input.hit('KeyR') && !lower) {
      this.gun.startReload();
      this.hud.ammo(this.gun.rounds, this.gun.reserve);
    }
    if (input.hit('KeyL')) this.lamp.toggle();
    if (input.hit('KeyF', 'Mouse2')) {
      if (this.lamp.version < 2) this.lamp.toggle();
      else if (!this.notepad.open) this.#pulse(eye, dir);
    }
    const wasReloading = this.gun.reloading;
    const light = level.lightOn(player.pos);
    this.ambient.color.copy(level.env.hemi.color);
    this.ambient.intensity = 1.1 + 1.6 * light;
    this.ambient.warm = 0.8 + 1.8 * light;
    this.gun.update(dt, { input, player, lower, light: this.ambient });
    this.lamp.update(dt, { sway: this.gun.sway, bob: this.gun.bob, lower: this.notepad.open || player.mode !== 'walk' });
    this.lamp.light(level.env.spots[0], eye, dir, level.world.raycast(eye, dir, 24, (c) => c.opaque)?.distance);
    if (wasReloading && !this.gun.reloading) this.hud.ammo(this.gun.rounds, this.gun.reserve);
    this.hud.crosshair(this.target ? this.target.kind : civilian ? 'lowered' : '');

    // Howard shakes off a graze. A real beating takes coffee.
    this.sinceHurt += dt;
    if (this.sinceHurt > 5 && this.health < 60) this.health = Math.min(60, this.health + dt * 7);
    this.hud.hurt(Math.min(1, Math.max(0, 1 - this.health / 85) + Math.max(0, 0.35 - this.sinceHurt)));

    level.simulate(dt, light);
    this.hud.updateCompass(player.pos, player.yaw, LEADS[level.lead].target);
  }

  #placeCamera() {
    this.camera.position.set(...this.player.eyePosition());
    this.camera.rotation.set(this.player.pitch, this.player.yaw, 0, 'YXZ');
  }

  render() {
    const r = this.renderer;
    if (this.mode === 'ending') return;
    r.autoClear = false;
    r.clear();
    if (this.mode === 'evolve') {
      this.evolution.render(r, this.aspect);
      return;
    }
    r.render(this.level.scene, this.camera);
    if (this.mode === 'play' || this.mode === 'paused') this.gun.render(r, this.aspect);
  }
}
