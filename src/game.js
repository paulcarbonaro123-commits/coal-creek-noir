// The shared machinery: Howard, his tools, the camera and the clock. Levels plug into it.
import * as THREE from 'three';
import { HOWARD } from './data/dialogue.js';
import { FOOTAGE } from './data/vhsTapes.js';
import { BREATH, dueMilestones, KEEPSAKES, MEDAL_LEAVES, movesFor, swapPocket, tapeProgress } from '../data/gear.js';
import { levelById, loadout } from '../data/levels.js';
import { LEADS } from './data/notepad.js';
import { GIFTS, MEMORIES } from './data/talks.js';
import { nextWeather, WEATHER } from '../data/weather.js';
import { COACHMAN, DAMAGE, MELEE, PULSE } from '../data/weapons.js';
import { AudioEngine } from './audio/engine.js';
import { VoiceSystem } from './audio/voiceSystem.js';
import { TAPE_ZERO, tapeById, TAPES } from './data/cassettes.js';
import { rayBox } from './engine/collision.js';
import { blendSky, DayNight, SPRING } from './engine/daynight.js';
import { pickTarget } from './engine/interaction.js';
import { Graphics } from './engine/graphics.js';
import { Player } from './engine/player.js';
import { GRAPHICS } from './engine/quality.js';
import { pixelRatio, Settings } from './engine/settings.js';
import { setSurfaceSize } from './engine/textures.js';
import { CoalStreet } from './levels/coalStreet.js';
import { Depot } from './levels/depot.js';
import { TowYard } from './levels/towyard.js';
import { DialogueScene, Ending } from './ui/cutscene.js';
import { TapeDeck } from './ui/deck.js';
import { EvolutionSequence, SKIP_KEYS } from './ui/evolution.js';
import { Hud } from './ui/hud.js';
import { cassetteIcon, keepsakeIcon, RIBBON, videoIcon } from './ui/icons.js';
import { Notepad } from './ui/notepad.js';
import { PhoneCall } from './ui/phone.js';
import { PrologueScene } from './ui/prologue.js';
import { TalkView } from './ui/talk.js';
import { VhsPlayer } from './ui/vhsPlayer.js';
import { Coachman } from './weapons/coachman.js';
import { Lamp } from './weapons/lamp.js';
import { inReach, MeleeClock, MoveView } from './weapons/moves.js';
import { Revolver } from './weapons/revolver.js';
import { footstepRadius, NOISE } from './world/noise.js';
import { SuspectBoard } from './world/suspects.js';
import { stepCarries, stepSound } from './world/weatherSystem.js';

const LEVEL_CLASSES = { street: CoalStreet, depot: Depot, towyard: TowYard };
const SEE_THROUGH = new Set(['chainlink', 'bars', 'gate', 'rail', 'grate', 'maggate']);
const MAX_HEALTH = 100;
const FOV = 74;
const TALK_FOV = 60; // a step closer, without taking one
/** What U steps through, in the order Howard would come by them. */
const PREVIEWS = ['revolver', 'lamp', 'gloves', 'kick', 'hook', 'coachman', 'revolver3'];
const PIPE_TEXT = {
  slick: 'Rusted Standpipe \u2014 Too Slick Without Grip Gloves', bottom: 'Hold [E] Climb Pipe', top: 'Hold [E] Slide Down Pipe',
};

export class Game {
  constructor({ renderer, input, doc, settings = new Settings(), speech = {} }) {
    this.renderer = renderer;
    this.input = input;
    this.settings = settings;
    this.mode = 'title'; // title | prologue | play | talk | paused | evolve | cutscene | footage | ending
    this.time = 0;
    this.tapes = new Set(); // cassette ids
    this.onTitle = () => {};
    this.weatherPreview = null; // a season picked in Settings or with W, over the level's own
    this.previewed = 0;

    setSurfaceSize(GRAPHICS[settings.get('graphics')].texture); // before anything is painted
    this.graphics = new Graphics(renderer, settings.get('graphics'));
    this.camera = new THREE.PerspectiveCamera(FOV, 1, 0.05, 160);
    this.audio = new AudioEngine(this.camera);
    this.gun = new Revolver(this.audio);
    this.lamp = new Lamp(this.audio, this.gun.scene);
    this.coachman = new Coachman(this.audio, this.gun.scene);
    this.melee = new MeleeClock();
    this.moveView = new MoveView(this.gun.scene);
    this.slot = 1; // 1 the revolver, 3 the Coachman
    this.hud = new Hud(doc);
    this.voice = new VoiceSystem(this.audio, speech);
    this.audio.voice = this.voice;
    this.hud.voice = this.voice;
    this.notepad = new Notepad(doc.getElementById('notepad'), (action) => this.#act(action));
    this.cursor = { el: doc.getElementById('cursor'), x: 0, y: 0 };
    this.deck = new TapeDeck(this.audio, {
      change: () => this.refreshNotepad(),
      line: ({ who, text }, seconds) => {
        if (!this.notepad.onTapes) this.hud.speak(who, text, RIBBON[this.deck.tape.ribbon], seconds);
        this.emitNoise(NOISE.tape_deck, this.player.eyePosition());
      },
    });
    const evo = doc.getElementById('evolution');
    this.skipPrompt = doc.getElementById('skip');
    this.evolution = new EvolutionSequence(this.audio, {
      root: evo, flash: evo.querySelector('.flash'), heading: evo.querySelector('strong'), detail: evo.querySelector('span'), skip: this.skipPrompt,
    });
    this.phone = new PhoneCall(doc.getElementById('phone'), doc.getElementById('phone-from'), this);
    this.scenePlayer = new DialogueScene(doc, this);
    this.prologue = new PrologueScene(doc, this);
    this.talkView = new TalkView(doc, this);
    this.vhs = new VhsPlayer(doc, this.audio);
    this.ending = new Ending(doc, this.audio);
    this.ambient = { color: new THREE.Color(), intensity: 1, warm: 1 };

    settings.subscribe((key, value) => {
      if (key === 'sensitivity' || key === 'invertY') input[key] = value;
      else if (key === 'volume') {
        this.audio.setVolume(value);
        this.voice.volume = value;
      } else if (key === 'voiceReadout') this.voice.setReadout(value);
      else if (key === 'renderScale') this.resize();
      else if (key === 'graphics') this.#setGraphics(value);
      else if (key === 'debugGloves') this.#wearGloves();
    });
    this.loadLevel('street');
  }

  // -------------------------------------------------------------- levels ----

  /** Build a level from scratch. `carried` is what Howard already has; the rest is granted. See loadout() for `jump`. */
  loadLevel(id, carried = {}, jump = true) {
    const def = levelById(id);
    const gear = loadout(def, carried, jump);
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
    this.tapes = new Set(gear.tapes);
    this.gear = gear; // gloves, claimed, keepsakes, pockets: changed as Howard earns things
    this.board = new SuspectBoard(gear.clues);
    this.boardFresh = false;
    this.medalSpent = false;
    this.afterTalk = null;
    this.vhs.close();
    this.deck.stop(true);
    this.deck.tape = null;
    this.introduced = false;
    this.phone.reset();

    this.gun.setVersion(gear.revolver);
    this.gun.reserve = gear.reserve;
    this.coachman.reset();
    this.coachman.reserve = gear.shells;
    this.melee.cancel();
    this.moveView.update(this.melee);
    this.slot = 1;
    this.lessons = []; // moves paid for and not yet shown
    this.lamp.setVersion(gear.lamp);
    this.lamp.on = false;

    this.level = new LEVEL_CLASSES[id](this, def, gear);
    this.ownWeather = def.weather;
    if (this.weatherPreview) this.level.env.weather.set(this.weatherPreview);
    this.sky = this.#skyNow(0);
    this.audio.attach(this.level.scene, this.level.world);
    this.player = new Player(this.level.world, def.start, def.ladders.map((l) => ({ ...l })), def.pipes);
    this.#wearGloves();
    this.#bindPlayer();
    this.level.build();
    this.level.setGraphics(this.graphics.preset, this.graphics.post);
    this.#placeCamera();
    this.level.env.settle(this.sky, this.camera);
    this.level.seasons.update(0);
    this.graphics.compile(this.level.scene, this.camera);
  }

  /** Low, Medium or High, there and then. Only how fine the surfaces are painted waits for the next visit. */
  #setGraphics(name) {
    if (!this.level || name === this.graphics.name) return;
    this.graphics.setPreset(name);
    this.level.setGraphics(this.graphics.preset, this.graphics.post);
    this.level.env.settle(this.sky, this.camera);
    // Shadows on or off is a different shader for everything already on screen.
    this.level.scene.traverse((o) => { for (const m of [o.material].flat()) if (m) m.needsUpdate = true; });
    this.graphics.compile(this.level.scene, this.camera);
  }

  #bindPlayer() {
    const at = (h) => [this.player.pos.x, this.player.pos.y + h, this.player.pos.z];
    this.player.events = {
      step: (surface, gait) => {
        const { env, seasons } = this.level;
        this.audio.footstep(surface, gait, stepSound(surface, env.weather));
        this.emitNoise(stepCarries(footstepRadius(surface, gait), env.weather, { indoors: env.indoors, cover: seasons.cover(this.player.pos) }), at(0.3));
      },
      land: (impact, surface) => {
        this.audio.footstep(surface, impact > 3 ? 'sprint' : 'walk', stepSound(surface, this.level.env.weather));
        if (impact > 3) this.audio.landing(surface, impact);
        const soft = surface === 'fresh_snow' || surface === 'dirt' ? 0.5 : 1;
        this.emitNoise(NOISE.land_hard * soft * Math.min(1.5, impact / 7.9), at(0.3));
      },
      rung: () => {
        this.audio.play(`step_metal_${Math.floor(Math.random() * 4)}`, { volume: 0.16, rate: 1.25, reverb: 0.2 });
        this.emitNoise(NOISE.ladder_rung, at(0.5));
      },
      pipe: (kind) => {
        const { audio } = this;
        if (kind === 'grab') audio.play('pipe_grab', { volume: 0.4, reverb: 0.25 });
        else if (kind === 'slip') audio.play('pipe_slip', { volume: 0.3, reverb: 0.15 });
        else if (kind === 'ground') audio.landing(this.player.surface, 4);
        if (kind !== 'grip' && kind !== 'top') this.emitNoise(kind === 'slip' ? NOISE.pipe_slip : NOISE.pipe_grip, at(0.6));
        if (kind !== 'grip') return;
        audio.play('leather_grip', { volume: 0.26, rate: 0.9 + Math.random() * 0.25 });
        audio.play('pipe_creak', { volume: 0.2, rate: 0.85 + Math.random() * 0.35, reverb: 0.25 });
        this.emitNoise(NOISE.pipe_grip, at(1));
      },
    };
  }

  get carried() {
    const { gloves, claimed, keepsakes, pockets, footage } = this.gear;
    return {
      revolver: this.gun.version, lamp: this.lamp.version, reserve: this.gun.reserve, shells: this.coachman.reserve,
      tapes: [...this.tapes], moves: [...this.gear.moves], gloves, claimed, keepsakes, pockets,
      clues: [...this.board.found], footage, said: [...this.gear.said],
    };
  }

  /** Learned for good, or lent by the playtest switch. id: 'kick' | 'hook' | 'coachman'. */
  hasMove(id) {
    return this.gear.moves.includes(id) || this.settings.get('grantMoves');
  }

  /** Whatever is in his right hand. */
  get weapon() {
    return this.slot === 3 ? this.coachman : this.gun;
  }

  /** Weapon slots. Asking for something he does not own changes nothing. */
  equip(slot) {
    if (slot === this.slot || (slot === 3 && !this.hasMove('coachman')) || this.weapon.reloading) return;
    this.slot = slot;
    this.weapon.lowered = 1;
    this.audio.play('cloth', { volume: 0.45, rate: slot === 3 ? 0.8 : 1.1 });
    this.hud.ammo(this.weapon.rounds, this.weapon.reserve);
  }

  get tapesFound() {
    return this.tapes.size;
  }

  /**
   * A level picked from the menu. The story starts over there, but tapes and what they bought are Howard's
   * to keep, so a missed tape can be gone back for. So is the lamp, on the street where he first needed it.
   */
  jumpTo(id) {
    const { tapes, moves, claimed, keepsakes, pockets, clues, footage, said, lamp } = this.carried;
    this.loadLevel(id, { tapes, moves, claimed, keepsakes, pockets, clues, footage, said, revolver: claimed.includes('cylinder') ? 3 : 0, lamp: id === 'street' ? lamp : 0 });
  }

  #wearGloves() {
    if (this.player) this.player.gloves = this.gear.gloves || this.settings.get('debugGloves');
  }

  /** Fade out, then on to the next level with everything Howard is carrying. */
  leaveLevel() {
    if (this.leaving) return;
    this.leaving = this.level.def.next;
    this.hud.fade(1);
  }

  /** Onto the street. `prologue`: by way of the opening scene, if this level has one and he has only just arrived. */
  begin({ prologue = false } = {}) {
    this.audio.wake();
    const scene = prologue && !this.introduced ? this.level.prologue?.() : null;
    if (scene) {
      this.mode = 'prologue';
      this.hud.show(false);
      this.hud.hush();
      // Nobody skips it the first time. After that it is a cutscene like any other.
      this.prologue.start(scene, () => {
        this.settings.set('seenPrologue', true);
        this.camera.fov = FOV;
        this.camera.updateProjectionMatrix();
        this.#placeCamera();
        this.begin();
      }, { skippable: this.settings.get('seenPrologue') });
      return;
    }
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

  /** The hour, leaning toward morning if the season has brought one. */
  #skyNow(dt) {
    return blendSky(this.daynight.update(dt), SPRING, this.level.env.weather.dawn);
  }

  /** The level's own weather turns. A preview stays up over it. */
  turnWeather(id, seconds) {
    this.ownWeather = id;
    if (!this.weatherPreview) this.level.env.weather.set(id, seconds);
  }

  /** Playtest: put a season over whatever the level has, on every level, until told otherwise. null gives it back. */
  previewWeather(id) {
    const { env, seasons } = this.level;
    this.weatherPreview = id;
    env.weather.set(id ?? this.ownWeather, this.mode === 'play' ? 1.5 : 0);
    if (this.mode === 'play') this.hud.card(WEATHER[env.weather.id].when, env.weather.name, '', 3);
    else {
      // Nothing moves behind the menu, so show it there and then.
      this.sky = this.#skyNow(0);
      env.settle(this.sky, this.camera);
      seasons.update(0);
    }
  }

  /** Playtest: the next season along. Returns its id. */
  cycleWeather() {
    this.previewWeather(nextWeather(this.level.env.weather.id));
    return this.weatherPreview;
  }

  /** Playtest: watch the next evolution. It plays like the real one and changes nothing he owns. */
  previewEvolution() {
    if (this.evolving || this.leaving || this.mode !== 'play') return;
    this.evolve(PREVIEWS[this.previewed % PREVIEWS.length], () => {}, 0.45, true);
    this.previewed += 1;
  }

  toTitle() {
    this.audio.asleep = true;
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

  /** Queue a V1 -> V2 cutscene. `apply` runs when it ends or is skipped. `preview` leaves his gear alone. */
  evolve(kind, apply, delay = 0.45, preview = false) {
    if (this.evolving || this.mode !== 'play') return;
    this.evolving = { kind, apply, left: delay, preview };
  }

  #startEvolution() {
    const { kind, apply, preview } = this.evolving;
    this.evolving = null;
    this.mode = 'evolve';
    this.hud.show(false);
    this.hud.fade(0);
    this.hud.fadeLevel = 0;
    const lit = this.lamp.on;
    this.#putAway();
    this.skipPrompt.classList.add('on');
    this.evolution.start(kind, () => {
      this.skipPrompt.classList.remove('on');
      if (preview) this.lamp.on = lit;
      else if (kind === 'revolver') this.gun.setVersion(Math.max(2, this.gun.version));
      else if (kind === 'revolver3') this.gun.setVersion(3);
      else if (kind === 'lamp') {
        this.lamp.setVersion(2);
        this.lamp.on = true;
      } else if (kind === 'coachman') this.slot = 3;
      this.gun.lowered = 1;
      this.coachman.lowered = 1;
      this.mode = 'play';
      this.hud.show(true);
      this.hud.fadeLevel = 1;
      this.hud.ammo(this.weapon.rounds, this.weapon.reserve);
      apply();
    });
  }

  /** scene: see DialogueScene.start. */
  playScene(scene, onDone) {
    this.mode = 'cutscene';
    this.hud.show(false);
    this.hud.hush();
    this.#putAway();
    this.scenePlayer.start(scene, () => {
      this.mode = 'play';
      this.hud.show(true);
      onDone();
    });
  }

  /** Somebody will remember this. Memories are only ever added. flag: a key of MEMORIES. */
  keep(flag) {
    if (!MEMORIES[flag]) throw new Error(`Unknown memory: ${flag}`);
    if (!this.gear.said.includes(flag)) this.gear.said.push(flag);
  }

  kept(flag) {
    return this.gear.said.includes(flag);
  }

  /** Handed something across a counter, or through a letter slot. what: a key of GIFTS. He says what he thinks of it afterward. */
  give(what) {
    const gift = GIFTS[what];
    this.health = Math.min(MAX_HEALTH, this.health + gift.heals);
    this.audio.play('sip', { volume: 0.5 });
    this.afterTalk = gift.thought;
  }

  /**
   * A conversation with choices. `talk` is a Talk, `face` is where the other person's head is.
   * Howard stands still for it, and can walk away at any point. False if it did not start.
   */
  talkTo(talk, { face, onLine = () => {}, onEnd = () => {} }) {
    if (this.mode !== 'play' || this.evolving || this.leaving || this.downTimer > 0) return false;
    if (this.level.guards.some(({ brain }) => brain.state === 'chase' || brain.state === 'combat')) {
      this.hud.think(HOWARD.talk_busy);
      return false;
    }
    if (!talk.begin()) return false;
    this.mode = 'talk';
    this.hud.show(false);
    this.#putAway();
    this.talkFace = face;
    this.talkView.start(talk, {
      mouth: (who) => (who === 'howard' ? this.player.eyePosition() : face),
      onLine,
      onEnd: (result) => {
        this.mode = 'play';
        this.hud.show(true);
        if (this.afterTalk) this.hud.think(HOWARD[this.afterTalk]);
        this.afterTalk = null;
        this.refreshNotepad();
        onEnd(result);
      },
    });
    return true;
  }

  /** He turns to whoever he is talking to, and stays turned. */
  #faceTalk(dt) {
    const { player } = this;
    const [ex, ey, ez] = player.eyePosition();
    const [x, y, z] = this.talkFace;
    const turn = Math.atan2(-(x - ex), -(z - ez)) - player.yaw;
    const k = Math.min(1, dt * 5);
    player.yaw += Math.atan2(Math.sin(turn), Math.cos(turn)) * k;
    player.pitch += (Math.atan2(y - ey, Math.hypot(x - ex, z - ez)) - player.pitch) * k;
    this.#placeCamera();
  }

  /**
   * A tape with a picture on it, on whatever set is nearest. Closing it, or letting it run out, gives the room back.
   * The first time, it goes in his coat and on the case page.
   */
  playFootage(id) {
    if (this.mode !== 'play' || this.evolving || this.leaving || this.downTimer > 0) return false;
    const first = !this.gear.footage.includes(id);
    this.mode = 'footage';
    this.hud.show(false);
    this.hud.hush();
    this.#putAway();
    this.vhs.start(FOOTAGE[id], () => {
      this.mode = 'play';
      this.hud.show(true);
      if (first) {
        this.gear.footage.push(id);
        this.hud.toast({ icon: videoIcon(), color: '#4f8c7c', small: `Found footage ${FOOTAGE[id].number}`, title: FOOTAGE[id].title, line: 'In the notepad (Tab), to replay (B)' });
        this.level.onFootage(id);
      }
      this.refreshNotepad();
    });
    return true;
  }

  /** Something for the suspect board. A pencil for a note, a rubber stamp when it changes where a man stands. */
  clue(id) {
    const pinned = this.board.add(id);
    if (!pinned) return false;
    this.audio.play(pinned.from === pinned.to ? 'pencil' : 'stamp', { volume: pinned.from === pinned.to ? 0.3 : 0.45 });
    this.boardFresh = !(this.notepad.open && this.notepad.page === 'suspects');
    this.refreshNotepad();
    return true;
  }

  endChapter() {
    this.mode = 'ending';
    this.#putAway();
    this.hud.show(false);
    this.audio.stopAll();
    this.ending.start(() => this.toTitle());
  }

  /** Notepad down, tape off. */
  #putAway() {
    this.deck.stop(true);
    if (this.notepad.open) this.toggleNotepad(this.notepad.page);
  }

  addTape(id) {
    const tape = tapeById(id);
    this.hud.think(HOWARD.tape[this.tapesFound % HOWARD.tape.length]);
    this.tapes.add(id);
    this.audio.play('cassette_latch', { volume: 0.6 });
    this.hud.toast({
      icon: cassetteIcon(tape.ribbon, { spin: true, number: tape.ledger }), color: RIBBON[tape.ribbon],
      small: `Mayor's Ledger ${tape.ledger}`, title: tape.title, line: tapeProgress(tape.level, this.tapes, this.gear.claimed),
    });
    // The sixth of six pays at once, wherever he is standing.
    for (const move of movesFor(this.tapes)) if (!this.gear.moves.includes(move) && !this.lessons.includes(move)) this.lessons.push(move);
    this.refreshNotepad();
  }

  /** Shows what six tapes bought, once Howard has a hand free. */
  #teach() {
    const move = this.lessons[0];
    this.evolve(move, () => {
      this.lessons.shift();
      this.gear.moves.push(move);
      if (move === 'coachman') this.coachman.reset();
      this.hud.think(HOWARD[move]);
      this.refreshNotepad();
    }, 1.6);
  }

  /** The lockbox in Howard's own car. It pays at 3, 9 and 18. */
  openTrunk() {
    if (this.evolving) return;
    const due = dueMilestones(this.tapesFound, this.gear.claimed);
    this.level.openCar(due.length ? 9 : 4);
    if (due.length) this.#pay(due);
    else this.hud.think(HOWARD[this.gear.claimed.length === 3 ? 'car_done' : this.tapesFound ? 'car_waiting' : 'car_empty']);
  }

  /** One drawer at a time, so two cutscenes never talk over each other. */
  #pay([prize, ...rest]) {
    if (!prize) return;
    const { gear } = this;
    const done = (line) => {
      gear.claimed.push(prize.id);
      if (line) this.hud.think(HOWARD[line]);
      this.refreshNotepad();
      this.#pay(rest);
    };
    if (prize.id === 'gloves' && gear.gloves) {
      // He was handed a pair already. Somebody thought of that.
      this.gun.reserve += 12;
      this.audio.play('pickup', { volume: 0.5 });
      this.hud.ammo(this.gun.rounds, this.gun.reserve);
      done('gloves_spare');
    } else if (prize.id === 'gloves') {
      this.evolve('gloves', () => {
        gear.gloves = true;
        this.#wearGloves();
        done('gloves');
      }, 1.3);
    } else if (prize.id === 'die') {
      gear.keepsakes.push('die');
      this.audio.play('pickup', { volume: 0.5, rate: 1.4 });
      this.hud.toast({ icon: keepsakeIcon('die'), color: '#c79a3c', small: 'Keepsake', title: KEEPSAKES.die.name, line: 'Put it in a pocket (J)' });
      done('die');
    } else {
      this.evolve('revolver3', () => {
        this.hud.toast({
          icon: cassetteIcon(TAPE_ZERO.ribbon, { spin: true, number: '00' }), color: RIBBON[TAPE_ZERO.ribbon],
          small: 'Tape 00', title: TAPE_ZERO.title, line: 'Tapes and pockets (J)',
        });
        done('cylinder');
      }, 1.3);
    }
  }

  has(keepsake) {
    return this.gear.pockets.includes(keepsake);
  }

  /** Pickups. False when Howard has no use for one right now. */
  collect(kind) {
    if (kind === 'ammo') {
      this.gun.reserve += 12;
      if (this.hasMove('coachman')) this.coachman.reserve += 4;
      this.audio.play('pickup', { volume: 0.5 });
      this.hud.ammo(this.weapon.rounds, this.weapon.reserve);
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
    if (this.health <= 0 && this.has('medal') && !this.medalSpent) {
      this.medalSpent = true;
      this.health = MEDAL_LEAVES;
      this.warned = true;
      this.audio.play('medal_ting', { volume: 0.7, reverb: 0.4 });
      this.hud.think(HOWARD.medal);
    }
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
      this.coachman.reserve = Math.max(4, this.coachman.reserve);
      if (this.gun.rounds + this.gun.reserve < 12) this.gun.reserve = 12; // never strand anyone without a shot
      for (const g of this.level.guards) if (g.brain.state !== 'down') g.brain.reset();
      this.level.onRespawn();
      this.hud.fade(0);
      this.hud.think(HOWARD[this.downLine]);
    }
    this.#placeCamera();
  }

  /** The boot, or the collar and the wrist, at the instant it arrives. */
  #strike(kind) {
    const { player, level } = this;
    const move = MELEE[kind];
    const eye = player.eyePosition();
    const look = player.forward();
    const flat = Math.hypot(look[0], look[2]) || 1;
    const ahead = [look[0] / flat, 0, look[2] / flat];
    const chest = [player.pos.x, player.pos.y + 0.95, player.pos.z];
    const solid = (c) => !['npc'].includes(c.kind);
    const wall = level.world.raycast(chest, ahead, move.reach, solid) ?? level.world.raycast(eye, look, move.reach, solid);
    const found = inReach(move, player.pos, look, level.targets());
    if (found && (!wall || found.ahead < wall.distance + 0.35)) {
      const { target, push } = found;
      const at = [player.pos.x + push.x * found.ahead, player.pos.y + 1.2, player.pos.z + push.z * found.ahead];
      if (kind === 'kick') {
        const outcome = target.hit(move.damage, eye);
        target.shove?.(push, move.shove, move.stagger);
        this.hud.hit(outcome === 'down');
        this.audio.play('boot_kick', { volume: 0.95, reverb: 0.25 });
        this.audio.playAt('body_hit', at, { volume: 0.7 });
      } else {
        target.disarm?.(push, move.shove, move.stagger);
        this.hud.hit(true);
        this.audio.play('punch', { volume: 0.7 });
        this.audio.playAt('disarm_clatter', [at[0], player.pos.y + 0.2, at[2]], { volume: 0.4 });
      }
      level.puff(at, { color: 0x9a948a, size: 0.5, life: 0.35 });
      this.emitNoise(move.noiseRadius, chest);
      return;
    }
    if (kind !== 'kick' || !wall) return;
    player.pitch = Math.min(1.5, player.pitch + 0.03);
    this.audio.play('boot_kick', { volume: 0.95, reverb: 0.35 });
    if (level.breakOpen(wall.collider.id, ahead)) return;
    if (wall.collider.surface.startsWith('metal')) this.audio.playAt('dumpster_clang', eye.map((v, i) => v + ahead[i] * wall.distance), { volume: 0.5 });
    this.emitNoise(NOISE.boot_wall, chest);
  }

  /** Nine pellets. Each finds its own way; everybody they find gets one bill. */
  #blast(eye, dir) {
    const { level } = this;
    const [x, y, z] = dir;
    const flat = Math.hypot(x, z) || 1;
    const right = [-z / flat, 0, x / flat];
    const up = [-(x * y) / flat, flat, -(z * y) / flat];
    const targets = level.targets();
    const bill = new Map();
    let marks = 0;
    let special = false;
    for (let i = 0; i < COACHMAN.pellets; i++) {
      // One down the middle, the rest on two rings that never land quite the same way.
      const r = i === 0 ? 0 : COACHMAN.spread * (i % 2 ? 0.45 : 1) * (0.8 + Math.random() * 0.4);
      const a = (i / (COACHMAN.pellets - 1)) * Math.PI * 2 + Math.random() * 0.5;
      const ray = dir.map((v, k) => v + right[k] * Math.cos(a) * r + up[k] * Math.sin(a) * r);
      const len = Math.hypot(...ray);
      const d = ray.map((v) => v / len);
      const wall = level.world.raycast(eye, d, COACHMAN.range, (c) => !SEE_THROUGH.has(c.kind));
      let reach = wall?.distance ?? COACHMAN.range;
      let struck = null;
      targets.forEach((t, k) => {
        const hit = rayBox(eye, d, t.bounds.min, t.bounds.max);
        if (hit < reach) [reach, struck] = [hit, k];
      });
      if (struck !== null) bill.set(struck, (bill.get(struck) ?? 0) + 1);
      else if (!special && level.onShot(eye, d, reach)) special = true;
      else if (wall && level.breakables.has(wall.collider.id) && wall.distance < 7) level.breakOpen(wall.collider.id, d);
      else if (wall && marks < 4) {
        marks += 1;
        this.#impact(eye, d, wall);
      }
    }
    for (const [k, pellets] of bill) {
      const t = targets[k];
      const outcome = t.hit(pellets * DAMAGE.pellet, eye);
      if (!outcome) continue;
      if (pellets >= 5) t.shove?.({ x: x / flat, z: z / flat }, 5, outcome === 'down' ? 0 : 1.2);
      this.hud.hit(outcome === 'down');
      const at = t.bounds.min.map((v, i) => (v + t.bounds.max[i]) / 2);
      this.audio.playAt('body_hit', at, { volume: 0.9, reverb: 0.1 });
      level.puff(at, { color: 0x9a948a, size: 0.6, life: 0.4 });
      if (outcome === 'down' && level.def.id === 'street') this.hud.think(HOWARD.lookout_down);
    }
    this.emitNoise(COACHMAN.noiseRadius * level.env.shotCarries, eye);
    level.hearGunshot(eye);
  }

  #fireCoachman(eye, dir) {
    const result = this.coachman.tryFire();
    if (!result) return;
    this.hud.ammo(this.coachman.rounds, this.coachman.reserve);
    if (result === 'empty') {
      if (this.coachman.reserve === 0) this.hud.think(HOWARD.empty_coachman);
      return;
    }
    this.player.pitch = Math.min(1.5, this.player.pitch + COACHMAN.recoil * 0.35);
    this.level.env.flash(eye.map((v, i) => v + dir[i]), 0xffb45a, 130);
    this.#blast(eye, dir);
  }

  #fire(eye, dir) {
    if (this.slot === 3) {
      this.#fireCoachman(eye, dir);
      return;
    }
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
    // The shaved die: the round that empties the gun is the one that matters.
    const loaded = this.gun.rounds === 0 && this.has('die');
    if (loaded) {
      const end = eye.map((v, i) => v + dir[i] * reach);
      level.tracer(eye.map((v, i) => v + dir[i] * 0.7 - (i === 1 ? 0.12 : 0)), end);
      level.puff(end, { name: 'spark', color: 0xffc65c, size: 1.3, life: 0.28, rise: 0, opacity: 1 });
      this.audio.play('medal_ting', { volume: 0.22, rate: 1.7 });
    }
    if (struck) {
      const head = rayBox(eye, dir, struck.headBounds.min, struck.headBounds.max) < Infinity;
      const outcome = struck.hit((head ? DAMAGE.head : DAMAGE.body) * (this.gun.version >= 2 ? 1 : 0.75), eye);
      if (outcome) {
        if (loaded && outcome !== 'down') struck.stagger();
        this.hud.hit(outcome === 'down' || loaded);
        const at = eye.map((v, i) => v + dir[i] * reach);
        this.audio.playAt('body_hit', at, { volume: 0.8, reverb: 0.1 });
        level.puff(at, { color: 0x9a948a, size: 0.35, life: 0.35 });
        if (outcome === 'down' && level.def.id === 'street') this.hud.think(HOWARD.lookout_down);
      }
    } else if (!level.onShot(eye, dir, reach) && wall) this.#impact(eye, dir, wall);
    this.emitNoise(this.gun.spec.noiseRadius * level.env.shotCarries, eye);
    if (!this.gun.spec.quiet) level.hearGunshot(eye);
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
    const level = this.level.notes();
    return {
      level: this.level.def.id, lead: this.level.lead, tapes: [...this.tapes], gun: this.gun.version, lamp: this.lamp.version,
      moves: ['kick', 'hook', 'coachman'].filter((id) => this.hasMove(id)),
      gloves: this.player.gloves, claimed: this.gear.claimed, keepsakes: this.gear.keepsakes, pockets: this.gear.pockets,
      deck: { selected: this.deck.tape, playing: this.deck.playing, shown: this.deck.shown }, compassOn: this.hud.compassOn,
      suspects: this.board.rows(), fresh: this.boardFresh, footage: this.gear.footage, ...level,
      carrying: [...level.carrying, ...this.gear.said.map((flag) => MEMORIES[flag].carry).filter(Boolean)],
    };
  }

  refreshNotepad() {
    this.notepad.refresh(this.notes());
  }

  /** page: 'case' | 'suspects' | 'tapes' */
  toggleNotepad(page = 'case') {
    if (page === 'suspects') this.boardFresh = false;
    this.audio.play('paper_flip', { volume: 0.45 });
    const open = this.notepad.toggle(this.notes(), page);
    const canvas = this.renderer.domElement;
    Object.assign(this.cursor, { x: canvas.clientWidth * 0.42, y: canvas.clientHeight * 0.6 });
    this.#moveCursor(0, 0);
    return open;
  }

  /** Something on a page was pressed. */
  #act(action) {
    const [kind, n] = action.split(':');
    if (kind === 'page') {
      if (n !== this.notepad.page) this.toggleNotepad(n);
    } else if (kind === 'footage') this.playFootage(n);
    else if (kind === 'shelf') {
      this.notepad.turnShelf(Number(n) || n);
      this.audio.play('paper_flip', { volume: 0.3 });
      this.refreshNotepad();
    } else if (kind === 'tape') {
      const tape = n === '0' ? TAPE_ZERO : TAPES[n - 1];
      if (n === '0' ? this.gear.claimed.includes('cylinder') : this.tapes.has(tape.id)) this.deck.toggle(tape);
      else if (n !== '0') {
        // An empty slot: only a note about where it might be.
        this.deck.stop();
        this.deck.tape = tape;
        this.refreshNotepad();
      }
    } else {
      this.gear.pockets = swapPocket(this.gear.keepsakes, this.gear.pockets, Number(n));
      this.audio.play('cloth', { volume: 0.4 });
      this.refreshNotepad();
    }
  }

  #moveCursor(dx, dy) {
    const { cursor: c, input } = this;
    const canvas = this.renderer.domElement;
    c.x = Math.min(canvas.clientWidth, Math.max(0, c.x + dx));
    c.y = Math.min(canvas.clientHeight, Math.max(0, c.y + dy));
    c.el.style.transform = `translate(${c.x}px, ${c.y}px)`;
    // With no pointer lock the real cursor is on screen already.
    c.el.classList.toggle('on', this.notepad.open && input.active && !input.fallback);
  }

  /** While the notepad is up, the mouse is a finger on the page. His feet are still his own. */
  #handleNotepad() {
    const { input } = this;
    if (this.notepad.onTapes) this.#handleTapes();
    this.#moveCursor(input.dx, input.dy);
    if (input.hit('Mouse0') && !input.fallback) this.notepad.pressAt(this.cursor.x, this.cursor.y);
    input.dx = 0;
    input.dy = 0;
  }

  /** The tape page has the number row while it is up. */
  #handleTapes() {
    const { input } = this;
    if (input.hit('Digit0', 'Numpad0')) this.#act('tape:0');
    this.notepad.shelfTapes.forEach((t, i) => {
      if (input.hit(`Digit${i + 1}`, `Numpad${i + 1}`)) this.#act(`tape:${t.number}`);
    });
    if (input.hit('Comma')) this.#act('shelf:-1');
    if (input.hit('Period')) this.#act('shelf:1');
    if (input.hit('KeyZ')) this.#act('pocket:0');
    if (input.hit('KeyX')) this.#act('pocket:1');
  }

  resize() {
    const canvas = this.renderer.domElement;
    const w = canvas.clientWidth || 1;
    const h = canvas.clientHeight || 1;
    const scale = this.settings.get('renderScale');
    this.renderer.setPixelRatio(pixelRatio(scale, canvas.ownerDocument?.defaultView?.devicePixelRatio));
    this.renderer.setSize(w, h, false);
    this.graphics.setSize(w, h, this.renderer.getPixelRatio?.() ?? 1);
    canvas.classList.toggle('retro', scale === 'retro');
    this.aspect = w / h;
    this.camera.aspect = this.aspect;
    this.camera.updateProjectionMatrix();
  }

  // --------------------------------------------------------------- frame ----

  tick(dt) {
    if (this.mode === 'paused') return;
    if (this.mode === 'title') {
      // Nobody is on the street yet, so it holds still. ColdOpen has the screen.
      this.audio.update(dt);
      return;
    }
    this.time += dt;
    this.sky = this.#skyNow(dt);
    if (this.mode === 'play') this.#play(dt);
    else if (this.mode === 'evolve') {
      if (this.input.hit(...SKIP_KEYS)) this.evolution.finish();
      else this.evolution.update(dt);
    } else if (this.mode === 'cutscene') {
      if (this.input.hit(...SKIP_KEYS)) this.scenePlayer.finish();
      else this.scenePlayer.update(dt);
      if (this.scenePlayer.running) this.scenePlayer.placeCamera(this.camera);
      else this.#placeCamera();
    } else if (this.mode === 'prologue') {
      if (this.input.hit(...SKIP_KEYS)) this.prologue.skipNow();
      this.prologue.update(dt);
      if (this.prologue.running) this.prologue.placeCamera(this.camera);
    } else if (this.mode === 'talk') {
      this.talkView.update(dt, this.input);
      this.#faceTalk(dt);
    } else if (this.mode === 'footage') {
      if (this.input.hit(...SKIP_KEYS, 'Escape')) this.vhs.close();
      else this.vhs.update(dt);
    } else if (this.mode === 'ending') {
      if (this.input.hit(...SKIP_KEYS)) this.ending.advance();
      this.ending.update(dt);
    }

    // A conversation is a step closer. Everything else is his own eyes.
    const fov = this.mode === 'talk' ? TALK_FOV : FOV;
    if (this.mode !== 'prologue' && this.camera.fov !== fov) {
      const { camera } = this;
      camera.fov += (fov - camera.fov) * Math.min(1, dt * 6);
      if (Math.abs(camera.fov - fov) < 0.05) camera.fov = fov;
      camera.updateProjectionMatrix();
    }
    this.hud.update(dt);
    this.voice.update(dt);
    this.level.update(dt);
    this.audio.update(dt, { indoors: this.level.env.indoors > 0.5, wind: this.level.env.weather.wind });
  }

  #play(dt) {
    const { input, player, level } = this;
    if (this.downTimer > 0) {
      this.#recover(dt);
      return;
    }
    if (this.leaving && this.hud.fadeLevel > 0.99) {
      this.loadLevel(this.leaving, this.carried, false);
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

    if (this.lessons.length && !this.evolving && player.mode === 'walk' && !player.hiding) this.#teach();
    if (input.hit('KeyN')) this.daynight.advance();
    if (input.hit('KeyU')) this.previewEvolution();
    if (input.hit('Tab')) this.toggleNotepad();
    if (input.hit('KeyJ')) this.toggleNotepad('tapes');
    if (input.hit('KeyK')) this.toggleNotepad('suspects');
    if (this.notepad.open) this.#handleNotepad();
    if (input.hit('KeyB') && this.gear.footage.length) this.playFootage(this.gear.footage.at(-1));
    if (this.mode !== 'play') return; // he is watching television
    this.deck.update(dt);
    if (input.hit('KeyM')) {
      this.hud.compassOn = !this.hud.compassOn;
      this.refreshNotepad();
    }
    if (input.hit('KeyP')) this.settings.set('renderScale', this.settings.get('renderScale') === 'retro' ? 'native' : 'retro');

    // While it rings, C is the phone. The rest of the time it is his knees.
    if (this.phone.ringing && input.hit('KeyC')) {
      input.hits.delete('KeyC');
      this.phone.answer();
    }
    this.phone.update(dt, { danger: level.guards.some(({ brain }) => brain.state === 'chase' || brain.state === 'combat') });
    player.grip = level.grip();
    player.update(dt, input);
    this.#placeCamera();

    // Hands.
    const eye = player.eyePosition();
    const dir = player.forward();
    this.target = this.notepad.open ? null : pickTarget(level.items, eye, dir, level.world);
    const pipe = this.target || this.notepad.open ? null : player.pipeInReach;
    if (input.hit('KeyE')) {
      if (this.target) this.target.use();
      else if (pipe && !player.gloves) this.hud.think(HOWARD.pipe_slick);
      else if (player.hiding) level.leaveHide();
      else if (player.mode === 'ladder') input.hits.add('Space');
    } else if (player.hiding && input.hit('Space')) level.leaveHide();
    if (this.mode !== 'play') return; // that was a cutscene
    player.reachForPipe(dt, input, Boolean(pipe));
    if (player.climb) this.hud.pipe({ text: PIPE_TEXT.bottom, able: true, grip: player.climb.progress });
    else this.hud.pipe(pipe && (player.gloves ? { text: PIPE_TEXT[pipe.end], able: true, grip: player.gripping } : { text: PIPE_TEXT.slick, able: false, grip: 0 }));

    // Gun and lamp.
    const civilian = level.aimingAtCivilian(eye, dir);
    const busy = this.notepad.open || player.mode !== 'walk' || Boolean(this.evolving);
    if (!this.notepad.onTapes) {
      if (input.hit('Digit1', 'Numpad1')) this.equip(1);
      if (input.hit('Digit3', 'Numpad3')) this.equip(3);
    }
    if (this.slot === 3 && !this.hasMove('coachman')) this.slot = 1; // the playtest switch went off
    const stranger = level.world.raycast(eye, dir, 2.6)?.collider.kind === 'npc';
    for (const move of ['kick', 'hook']) {
      if (!input.hit(MELEE[move].key) || busy || player.hiding || stranger || !this.hasMove(move) || !this.melee.start(move)) continue;
      this.audio.play('boot_swing', { volume: move === 'kick' ? 0.5 : 0.25, rate: move === 'kick' ? 1 : 1.5 });
    }
    const landed = this.melee.update(dt);
    this.moveView.update(this.melee);
    if (landed) this.#strike(landed);
    const lower = civilian || busy || this.melee.kind === 'hook';
    if (input.hit('Mouse0') && !lower) this.#fire(eye, dir);
    if (input.hit('KeyR') && !lower) {
      this.weapon.startReload();
      this.hud.ammo(this.weapon.rounds, this.weapon.reserve);
    }
    if (input.hit('KeyL')) this.lamp.toggle();
    if (input.hit('KeyF', 'Mouse2')) {
      if (this.lamp.version < 2) this.lamp.toggle();
      else if (!this.notepad.open) this.#pulse(eye, dir);
    }
    const wasReloading = this.weapon.reloading;
    const light = level.lightOn(player.pos);
    this.ambient.color.copy(level.env.hemi.color);
    this.ambient.intensity = 1.1 + 1.6 * light;
    this.ambient.warm = 0.8 + 1.8 * light;
    this.gun.update(dt, { input, player, lower: lower || this.slot !== 1, light: this.ambient });
    this.coachman.update(dt, { gun: this.gun, lower: lower || this.slot !== 3 });
    if (this.coachman.flash > 0) this.gun.key.intensity += 9;
    this.lamp.update(dt, { sway: this.gun.sway, bob: this.gun.bob, lower: this.notepad.open || player.mode !== 'walk' || this.melee.busy || (this.slot === 3 && !this.lamp.on) });
    this.lamp.light(level.env.spots[0], eye, dir, level.world.raycast(eye, dir, 24, (c) => c.opaque)?.distance);
    if (wasReloading && !this.weapon.reloading) this.hud.ammo(this.weapon.rounds, this.weapon.reserve);
    this.hud.crosshair(this.target ? this.target.kind : civilian ? 'lowered' : '');

    // Howard shakes off a graze. A real beating takes coffee.
    this.sinceHurt += dt;
    const breath = BREATH[this.has('token') ? 'token' : 'plain'];
    if (this.sinceHurt > breath.after && this.health < breath.upTo) this.health = Math.min(breath.upTo, this.health + dt * 7);
    this.hud.hurt(Math.min(1, Math.max(0, 1 - this.health / 85) + Math.max(0, 0.35 - this.sinceHurt)));

    level.simulate(dt, light);
    this.hud.updateCompass(player.pos, player.yaw, LEADS[level.lead].target);
  }

  #placeCamera() {
    this.camera.position.set(...this.player.eyePosition());
    this.camera.rotation.set(this.player.pitch, this.player.yaw, this.player.sway, 'YXZ');
  }

  render() {
    const r = this.renderer;
    if (this.mode === 'ending' || this.mode === 'title') return;
    r.autoClear = false;
    r.clear();
    if (this.mode === 'evolve') {
      this.evolution.render(r, this.aspect);
      return;
    }
    const hands = this.mode === 'play' || this.mode === 'paused' ? (renderer) => this.gun.render(renderer, this.aspect) : null;
    this.graphics.render(this.level.scene, this.camera, hands);
  }
}
