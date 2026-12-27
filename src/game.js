// Wires the pure simulation (puzzle, perception, noise, collision) to pictures and sound.
import * as THREE from 'three';
import {
  CASSETTES, CASSETTE_HUM_RADIUS, COLLIDERS, GROUND, PLAYER_START, PROPS, RESPAWN, SNOW,
} from '../data/map.js';
import { HOWARD } from '../data/dialogue.js';
import { LEADS } from '../data/notepad.js';
import { AudioEngine } from './audio/engine.js';
import { CollisionWorld, rayBox } from './engine/collision.js';
import { DayNight } from './engine/daynight.js';
import { pickTarget } from './engine/interaction.js';
import { Player } from './engine/player.js';
import { EvolutionSequence } from './ui/evolution.js';
import { Hud } from './ui/hud.js';
import { Notepad } from './ui/notepad.js';
import { Revolver } from './weapons/revolver.js';
import { footstepRadius, NOISE } from './world/noise.js';
import { Customer, Locals } from './world/people.js';
import { LookoutBody, LookoutBrain } from './world/lookout.js';
import { playerVisibility } from './world/perception.js';
import { Props } from './world/props.js';
import { CellarPuzzle } from './world/puzzle.js';
import { Street } from './world/street.js';

const box = (x, y, z, w, h, d) => ({ min: [x - w / 2, y - h / 2, z - d / 2], max: [x + w / 2, y + h / 2, z + d / 2] });
const HATCH_NOISE_POS = [4.1, 1, -23.4];
const LOCK = { x: PROPS.cage.gate0 + 0.08, y: -1.85, z: PROPS.cage.z0 - 0.12 };

export class Game {
  constructor({ renderer, input, doc }) {
    this.renderer = renderer;
    this.input = input;
    this.mode = 'title'; // title | play | paused | evolve
    this.pixelScale = 0.5;
    this.time = 0;

    this.world = new CollisionWorld(COLLIDERS, GROUND, SNOW);
    this.puzzle = new CellarPuzzle();
    this.daynight = new DayNight('night');
    this.sky = this.daynight.update(0);

    this.scene = new THREE.Scene();
    this.camera = new THREE.PerspectiveCamera(74, 1, 0.06, 140);
    this.audio = new AudioEngine(this.scene, this.camera, this.world);
    this.street = new Street(this.scene);
    this.props = new Props(this.scene);
    this.locals = new Locals(this.scene);
    this.customer = new Customer(this.scene, this.world);
    this.lookoutBody = new LookoutBody(this.scene);
    this.lookout = new LookoutBrain(this.world, {
      bark: (kind) => this.#bark(kind),
      caught: () => this.#caught(),
      alert: () => this.audio.play('alert_sting', { volume: 0.4, reverb: 0.4 }),
      step: (surface, p) => this.audio.playAt(`step_${surface}_${Math.floor(Math.random() * 4)}`, [p.x, p.y + 0.1, p.z], { volume: 0.5, ref: 1.6, rolloff: 1.5 }),
    });
    this.player = new Player(this.world, PLAYER_START);
    this.player.events = {
      step: (surface, gait) => {
        this.audio.footstep(surface, gait);
        this.emitNoise(footstepRadius(surface, gait), [this.player.pos.x, this.player.pos.y + 0.3, this.player.pos.z]);
      },
      land: (impact, surface) => {
        this.audio.footstep(surface, 'sprint');
        if (impact > 3) this.audio.play('land', { volume: Math.min(0.8, impact * 0.09) });
        const soft = surface === 'fresh_snow' || surface === 'dirt' ? 0.5 : 1;
        this.emitNoise(NOISE.land_hard * soft * Math.min(1.5, impact / 6), [this.player.pos.x, this.player.pos.y + 0.3, this.player.pos.z]);
      },
      rung: () => {
        this.audio.play(`step_metal_${Math.floor(Math.random() * 4)}`, { volume: 0.16, rate: 1.25, reverb: 0.2 });
        this.emitNoise(NOISE.ladder_rung, [this.player.pos.x, this.player.pos.y + 0.5, this.player.pos.z]);
      },
    };
    this.gun = new Revolver(this.audio);

    this.hud = new Hud(doc);
    this.notepad = new Notepad(doc.getElementById('notepad'));
    const evo = doc.getElementById('evolution');
    this.evolution = new EvolutionSequence(this.audio, {
      root: evo, flash: evo.querySelector('.flash'), heading: evo.querySelector('strong'), detail: evo.querySelector('span'),
    });

    this.tapesFound = 0;
    this.evolvePending = 0;
    this.caughtTimer = 0;
    this.decals = [];
    this.muzzleLight = new THREE.PointLight(0xffb45a, 0, 14, 1.2);
    this.scene.add(this.muzzleLight);
    this.ambient = { color: new THREE.Color(), intensity: 1, warm: 1 };

    this.#sounds();
    this.items = this.#interactables();
  }

  #sounds() {
    const b = PROPS.barrel;
    const at = [b.x, 1.1, b.z];
    this.fireSound = this.audio.loopAt('fire_loop', at, { volume: 1, ref: 1.6, rolloff: 1.5 });
    this.audio.loopAt('fire_rumble', at, { volume: 0.8, ref: 1.2, rolloff: 1.7 });
    this.audio.loopAt('neon_buzz', [-5, 4.4, 7.4], { volume: 0.12, ref: 2.2, rolloff: 1.8 });
    // The live feed hums along its run and stops dead at the breaker box.
    this.audio.loopAt('mains_hum', [-4.6, 5.9, -18.5], { volume: 0.34, ref: 1.6, rolloff: 1.9 });
    this.audio.loopAt('mains_hum', [-10.9, 2.2, -20.5], { volume: 0.4, ref: 1.3, rolloff: 1.9 });
    this.tapeSounds = Object.fromEntries(CASSETTES.map((c) => [
      c.id, this.audio.loopAt('tape_whir', [c.x, c.y + 0.1, c.z], { volume: 0.3, ref: 0.5, maxDistance: CASSETTE_HUM_RADIUS, occlude: false }),
    ]));
  }

  #interactables() {
    const p = this.puzzle;
    const d = PROPS.dumpster;
    const L = PROPS.ladder;
    const walking = () => this.player.mode === 'walk';
    const inside = () => this.player.inDumpster;
    const items = [
      {
        id: 'salt', kind: 'use', ...box(PROPS.salt.x, PROPS.salt.y + 0.3, PROPS.salt.z, 0.55, 0.65, 0.45),
        enabled: () => walking() && !p.hasSalt && !p.saltUsed, use: () => this.#handle(p.takeSalt()),
      },
      {
        id: 'hatch', kind: 'use', min: [3.4, 0.1, -23.15], max: [4.8, 0.75, -21.3], through: ['bulkhead'], reach: 2.4,
        enabled: () => walking() && p.latch !== 'open', use: () => this.#handle(p.useHatch()),
      },
      {
        id: 'breaker', kind: 'use', ...box(PROPS.breaker.x + 0.05, PROPS.breaker.y, PROPS.breaker.z, 0.85, 0.95, 0.36),
        enabled: walking, use: () => this.#handle(p.throwBreaker()),
      },
      {
        id: 'dumpster', kind: 'hide', min: [d.x0, 0.2, d.z0], max: [d.x1, d.h + 0.5, d.z1], through: ['dumpster'],
        enabled: walking, use: () => this.#enterDumpster(),
      },
      {
        id: 'ladder', kind: 'climb', min: [L.x - 0.1, 0, L.z - 0.35], max: [L.x + 0.1, 4.8, L.z + 0.35], reach: 1.8,
        enabled: () => walking() && this.player.pos.y < 1, use: () => this.player.grabLadder(),
      },
      {
        id: 'ladder_top', kind: 'climb', min: [L.x - 0.1, 3.7, L.z - 0.35], max: [L.x + 0.7, 4.9, L.z + 0.45],
        enabled: () => walking() && this.player.pos.y > 3.5,
        use: () => {
          this.player.pos.y = 3.7;
          this.player.grabLadder();
        },
      },
      {
        id: 'trunk', kind: 'use', ...box(PROPS.trunk.x, -2.55, PROPS.trunk.z, 1.6, 0.8, 1.1), through: ['trunk'],
        enabled: walking, use: () => this.#openTrunk(),
      },
      {
        id: 'padlock', kind: 'use', ...box(LOCK.x, LOCK.y, LOCK.z, 0.3, 0.42, 0.2),
        enabled: () => walking() && p.cage === 'locked', use: () => {
          this.audio.playAt('latch_rattle', [LOCK.x, LOCK.y, LOCK.z], { volume: 0.4, rate: 1.7 });
          this.hud.think(p.weaponVersion < 2 ? HOWARD.locked_padlock_v1 : 'Hardened steel. So is the .357.');
        },
      },
      {
        id: 'evidence', kind: 'use', ...box(PROPS.evidence.x, PROPS.evidence.y + 0.84, PROPS.evidence.z, 0.55, 0.25, 0.45),
        enabled: () => walking() && p.cage === 'broken' && !p.hasFile, use: () => this.#handle(p.takeFile()),
      },
      { id: 'liquor', kind: 'use', ...box(-5, 1.35, 7.95, 1.4, 2.3, 0.2), enabled: walking, use: () => this.hud.think(HOWARD.liquor) },
      {
        id: 'payphone', kind: 'use', ...box(PROPS.payphone.x, 1.55, PROPS.payphone.z + 0.1, 0.5, 0.7, 0.4), through: ['payphone'],
        enabled: walking, use: () => this.hud.think(HOWARD.payphone),
      },
      { id: 'poster', kind: 'use', ...box(PROPS.poster.x, PROPS.poster.y, -7.83, 0.6, 0.75, 0.2), enabled: walking, use: () => this.hud.think(HOWARD.poster) },
    ];
    for (const c of CASSETTES) {
      const hidden = c.id === 'tape_dumpster';
      items.push({
        id: c.id, kind: 'use', ...box(c.x, c.y + 0.08, c.z, 0.38, 0.28, 0.34), through: ['dumpster', 'tires', 'catwalk'],
        taken: false,
        enabled() {
          return !this.taken && (hidden ? inside() : walking());
        },
        use: () => this.#takeTape(c.id),
      });
    }
    return items;
  }

  // ------------------------------------------------------------- actions ----

  /** Everything loud goes through here so the lookout hears what the player hears. */
  emitNoise(radius, pos) {
    if (this.mode !== 'play') return 0;
    return this.lookout.hearNoise({ radius, pos });
  }

  #handle(events) {
    const at = (name, pos, opts) => this.audio.playAt(name, pos, opts);
    const b = PROPS.breaker;
    for (const e of events) {
      if (HOWARD[e]) this.hud.think(HOWARD[e]);
      switch (e) {
        case 'salt_pickup':
          this.audio.play('pickup', { volume: 0.5 });
          break;
        case 'hatch_frozen':
        case 'hatch_thawing':
          at('latch_rattle', HATCH_NOISE_POS, { volume: 0.9, reverb: 0.6 });
          this.emitNoise(NOISE.latch_rattle, HATCH_NOISE_POS);
          break;
        case 'hatch_salted':
          at('salt_pour', HATCH_NOISE_POS, { volume: 0.6 });
          break;
        case 'hatch_free':
          at('ice_crack', HATCH_NOISE_POS, { volume: 1 });
          break;
        case 'hatch_open':
          this.world.setEnabled('bulkhead', false);
          at('hatch_creak', HATCH_NOISE_POS, { volume: 0.8, reverb: 0.5 });
          this.emitNoise(NOISE.hatch_creak, HATCH_NOISE_POS);
          break;
        case 'breaker_on':
          at('breaker_clunk', [b.x, b.y, b.z - 0.2], { volume: 1, reverb: 0.7 });
          this.audio.loopAt('mains_hum', [2.9, 1.4, -21], { volume: 0.3, ref: 1.2, rolloff: 1.9 });
          this.emitNoise(NOISE.breaker_clunk, [b.x, b.y, b.z - 0.3]);
          break;
        case 'padlock_ping_v1':
          at('ricochet', [LOCK.x, LOCK.y, LOCK.z], { volume: 0.7 });
          break;
        case 'padlock_broken':
          at('lock_break', [LOCK.x, LOCK.y, LOCK.z], { volume: 1, reverb: 0.6 });
          this.world.setEnabled('cage_gate', false);
          break;
        case 'evidence':
          this.audio.play('paper_flip', { volume: 0.6 });
          break;
        default:
      }
    }
    this.notepad.refresh(this.#notes());
  }

  #enterDumpster() {
    this.player.enterDumpster();
    this.audio.playAt('dumpster_clang', [-1, 1.2, -14.3], { volume: 0.45 });
    this.emitNoise(NOISE.dumpster_clang, [-2.2, 1.2, -14.3]);
    if (!this.dumpsterVisited) this.hud.think(HOWARD.dumpster_in);
    this.dumpsterVisited = true;
  }

  #leaveDumpster() {
    this.player.leaveDumpster();
    this.audio.playAt('dumpster_clang', [-1, 1.2, -14.3], { volume: 0.3, rate: 1.15 });
    this.emitNoise(NOISE.dumpster_clang * 0.7, [-2.2, 1.2, -14.3]);
  }

  #openTrunk() {
    if (this.puzzle.weaponVersion >= 2) {
      this.hud.think(HOWARD.trunk_done);
      return;
    }
    this.hud.think(HOWARD.trunk, 2.4);
    this.audio.play('cylinder_open', { volume: 0.5, rate: 0.6 });
    this.beginEvolution(1.7);
  }

  /** Also the `U` debug key. */
  beginEvolution(delay = 0.45) {
    if (this.evolvePending > 0 || this.mode !== 'play') return;
    this.evolvePending = delay;
  }

  #startEvolution() {
    this.mode = 'evolve';
    this.hud.show(false);
    this.hud.fade(0);
    this.hud.fadeLevel = 0;
    if (this.notepad.open) this.toggleNotepad();
    this.evolution.start(() => {
      this.puzzle.evolve();
      this.gun.setVersion(2);
      this.gun.lowered = 1;
      this.mode = 'play';
      this.hud.show(true);
      this.hud.fadeLevel = 1;
      this.hud.ammo(this.gun.rounds, this.gun.reserve);
    });
  }

  #takeTape(id) {
    this.items.find((i) => i.id === id).taken = true;
    this.props.takeTape(id);
    this.tapeSounds[id].stop();
    this.audio.play('tape_click', { volume: 0.6 });
    this.hud.think(HOWARD.tape[this.tapesFound]);
    this.tapesFound += 1;
    this.notepad.refresh(this.#notes());
  }

  #bark(kind) {
    const text = this.lookoutBody.bark(kind);
    const { x, z } = this.lookout.pos;
    const far = Math.hypot(x - this.player.pos.x, z - this.player.pos.z);
    if (far > 20) return;
    this.hud.speak('LOOKOUT', text, '#c9a08f', 1.4 + text.length * 0.05);
    for (let i = 0; i < Math.min(5, text.length / 4); i++) setTimeout(() => this.audio.syllable([x, 1.6, z], 118), i * 150);
  }

  #caught() {
    if (this.caughtTimer > 0) return;
    this.caughtTimer = 1.5;
    this.audio.play('caught', { volume: 0.6, reverb: 0.4 });
    this.hud.fade(1);
  }

  #fire() {
    const result = this.gun.tryFire();
    if (!result) return;
    this.hud.ammo(this.gun.rounds, this.gun.reserve);
    if (result === 'empty') {
      if (this.gun.reserve === 0) this.hud.think(HOWARD.empty);
      return;
    }
    const eye = this.player.eyePosition();
    const dir = this.player.forward();
    this.player.pitch = Math.min(1.5, this.player.pitch + this.gun.spec.recoil * 0.35);
    this.muzzleLight.position.set(eye[0] + dir[0], eye[1] + dir[1], eye[2] + dir[2]);
    this.muzzleLight.intensity = 70;
    this.emitNoise(this.gun.spec.noiseRadius, eye);
    if (Math.hypot(eye[0] - PROPS.locals.x, eye[2] - PROPS.locals.z) < 45) this.locals.hearGunshot();

    // Bullets pass through chain-link and bars, except where they meet the padlock.
    const wall = this.world.raycast(eye, dir, 90, (c) => !['chainlink', 'bars', 'gate', 'rail', 'grate'].includes(c.kind));
    const reach = wall?.distance ?? 90;
    const lookout = this.lookout.bounds;
    if (this.lookout.state !== 'down' && rayBox(eye, dir, lookout.min, lookout.max) < reach) {
      this.lookout.takeHit();
      this.hud.think(HOWARD.lookout_down);
      return;
    }
    const lock = box(LOCK.x, LOCK.y + 0.03, LOCK.z, 0.3, 0.36, 0.2);
    if (this.puzzle.cage === 'locked' && rayBox(eye, dir, lock.min, lock.max) < reach) {
      this.#handle(this.puzzle.shootPadlock());
      return;
    }
    if (wall) this.#impact(eye, dir, wall);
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
    if (!this.decalGeometry) {
      this.decalGeometry = new THREE.PlaneGeometry(0.09, 0.09);
      this.decalMaterial = new THREE.MeshBasicMaterial({ color: 0x0b0b0d, polygonOffset: true, polygonOffsetFactor: -4, polygonOffsetUnits: -4 });
    }
    const decal = this.decals.length >= 24 ? this.decals.shift() : new THREE.Mesh(this.decalGeometry, this.decalMaterial);
    decal.position.set(...p.map((v, i) => v + n[i] * 0.015));
    decal.lookAt(...decal.position.toArray().map((v, i) => v + n[i]));
    this.scene.add(decal);
    this.decals.push(decal);
    const metal = collider.surface === 'metal';
    this.audio.playAt(metal ? 'ricochet' : 'impact', p, { volume: metal ? 0.6 : 0.8 });
    // A round into sheet metal rings where it lands, which is a useful place to be loud.
    if (metal) this.emitNoise(NOISE.gun_impact_metal, p.map((v, i) => v + n[i] * 0.1));
  }

  #notes() {
    return {
      lead: this.puzzle.lead, tapes: this.tapesFound, hasSalt: this.puzzle.hasSalt,
      version: this.puzzle.weaponVersion, compassOn: this.hud.compassOn,
    };
  }

  toggleNotepad() {
    this.audio.play('paper_flip', { volume: 0.45 });
    return this.notepad.toggle(this.#notes());
  }

  cyclePixelScale() {
    this.pixelScale = this.pixelScale === 0.5 ? 1 : 0.5;
    this.resize();
  }

  resize() {
    const canvas = this.renderer.domElement;
    const w = canvas.clientWidth || 1;
    const h = canvas.clientHeight || 1;
    this.renderer.setPixelRatio(1);
    this.renderer.setSize(Math.max(1, Math.round(w * this.pixelScale)), Math.max(1, Math.round(h * this.pixelScale)), false);
    this.aspect = w / h;
    this.camera.aspect = this.aspect;
    this.camera.updateProjectionMatrix();
  }

  // --------------------------------------------------------------- frame ----

  /** How lit Howard is, 0..1. Fire, floodlight and daylight all count. */
  #lightOnPlayer() {
    const { x, y, z } = this.player.pos;
    if (y < -1) return 0.5;
    const day = [0.6, 0.15, 1][['dusk', 'night', 'morning'].indexOf(this.daynight.phase)];
    const fire = Math.max(0, 1 - Math.hypot(x - PROPS.barrel.x, z - PROPS.barrel.z) / 7);
    const flood = this.puzzle.breakerOn && z < -20 ? Math.max(0, 1.2 - Math.hypot(x - PROPS.flood.x, z - PROPS.flood.z) / 18) : 0;
    return Math.min(1, Math.max(day, fire, flood));
  }

  /** True when the muzzle is on someone who has done nothing wrong. */
  #aimingAtCivilian(eye, dir) {
    const wall = this.world.raycast(eye, dir, 40);
    if (wall?.collider.kind === 'npc') return true;
    const c = this.customer.bounds;
    return Boolean(c) && rayBox(eye, dir, c.min, c.max) < (wall?.distance ?? 40);
  }

  tick(dt) {
    this.time += dt;
    this.sky = this.daynight.update(dt);
    if (this.mode === 'play') this.#play(dt);
    else if (this.mode === 'evolve') {
      if (this.evolution.skippable && (this.input.hit('KeyE', 'Space', 'Enter', 'Mouse0'))) this.evolution.finish();
      else this.evolution.update(dt);
    } else if (this.mode === 'title') this.#titleCamera();
    if (this.mode === 'paused') return;

    this.muzzleLight.intensity *= Math.exp(-dt * 28);
    this.hud.update(dt);
    const indoors = this.mode !== 'title' && this.player.pos.y < -1.2 ? 1 : 0;
    this.street.update(dt, this.sky, this.camera, indoors);
    this.props.update(dt, this);
    this.lookoutBody.update(dt, this.lookout, this.sky.cone);
    this.fireSound.setVolume(1.5 + 0.7 * (this.props.flicker - 0.95));
    this.audio.update(dt, { indoors: indoors === 1 });
    this.locals.update(dt, { ear: this.camera.position.toArray(), audio: this.audio, hud: this.hud });
    this.customer.update(dt, this.mode === 'title' ? { x: 99, z: 99 } : this.player.pos, this.audio);
  }

  #titleCamera() {
    this.camera.position.set(-15.5 + Math.sin(this.time * 0.11) * 1.2, 1.7, -2.6);
    this.camera.rotation.set(0.05, -2.2 + Math.sin(this.time * 0.09) * 0.07, 0, 'YXZ');
  }

  #play(dt) {
    const { input, player, puzzle } = this;

    if (this.caughtTimer > 0) {
      const before = this.caughtTimer;
      this.caughtTimer -= dt;
      if (before > 0.6 && this.caughtTimer <= 0.6) {
        player.place(RESPAWN);
        this.lookout.reset();
        this.hud.fade(0);
        this.hud.think(HOWARD.caught);
      }
      this.#placeCamera();
      return;
    }
    if (this.evolvePending > 0) {
      this.evolvePending -= dt;
      this.hud.fade(this.evolvePending < 0.45 ? 1 : 0);
      if (this.evolvePending <= 0) {
        this.#startEvolution();
        return;
      }
    }

    if (input.hit('KeyN')) this.daynight.advance();
    if (input.hit('KeyU')) this.beginEvolution();
    if (input.hit('Tab')) this.toggleNotepad();
    if (input.hit('KeyM')) {
      this.hud.compassOn = !this.hud.compassOn;
      this.notepad.refresh(this.#notes());
    }
    if (input.hit('KeyP')) this.cyclePixelScale();

    player.update(dt, input);
    this.#placeCamera();
    if (player.pos.y < -2) puzzle.enteredCellar = true;

    // Hands.
    const eye = player.eyePosition();
    const dir = player.forward();
    this.target = this.notepad.open ? null : pickTarget(this.items, eye, dir, this.world);
    if (input.hit('KeyE')) {
      if (this.target) this.target.use();
      else if (player.inDumpster) this.#leaveDumpster();
      else if (player.mode === 'ladder') input.hits.add('Space');
    } else if (player.inDumpster && input.hit('Space')) this.#leaveDumpster();

    // Gun.
    const civilian = this.#aimingAtCivilian(eye, dir);
    const lower = civilian || this.notepad.open || player.mode !== 'walk' || this.evolvePending > 0;
    if (input.hit('Mouse0') && !lower) this.#fire();
    if (input.hit('KeyR') && !lower) {
      this.gun.startReload();
      this.hud.ammo(this.gun.rounds, this.gun.reserve);
    }
    const wasReloading = this.gun.reloading;
    const light = this.#lightOnPlayer();
    this.ambient.color.copy(this.street.hemi.color);
    this.ambient.intensity = 1.1 + 1.6 * light;
    this.ambient.warm = 0.8 + 1.6 * light;
    this.gun.update(dt, { input, player, lower, light: this.ambient });
    if (wasReloading && !this.gun.reloading) this.hud.ammo(this.gun.rounds, this.gun.reserve);
    this.hud.crosshair(this.target ? this.target.kind : civilian ? 'lowered' : '');

    // World.
    const events = puzzle.update(dt);
    if (events.length) this.#handle(events);
    const overhead = player.pos.y > 2.5 ? 0.35 : 1; // people rarely look up
    this.lookout.update(dt, {
      pos: player.pos,
      head: [player.pos.x, player.pos.y + player.eye, player.pos.z],
      visibility: overhead * playerVisibility({ crouched: player.crouched, light, inDumpster: player.inDumpster }),
      inDumpster: player.inDumpster,
    });
    this.hud.updateCompass(player.pos, player.yaw, LEADS[puzzle.lead].target);
  }

  #placeCamera() {
    this.camera.position.set(...this.player.eyePosition());
    this.camera.rotation.set(this.player.pitch, this.player.yaw, 0, 'YXZ');
  }

  begin() {
    this.mode = 'play';
    this.hud.show(true);
    this.hud.ammo(this.gun.rounds, this.gun.reserve);
    if (!this.started) {
      this.started = true;
      this.hud.fadeLevel = 1;
      this.hud.think(HOWARD.start, 6);
    }
  }

  render() {
    const r = this.renderer;
    r.autoClear = false;
    r.clear();
    if (this.mode === 'evolve') {
      this.evolution.render(r, this.aspect);
      return;
    }
    r.render(this.scene, this.camera);
    if (this.mode !== 'title') this.gun.render(r, this.aspect);
  }
}
