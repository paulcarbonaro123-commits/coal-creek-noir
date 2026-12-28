// Level 1: the block, the alley, the back lot and the cellar under the bank.
import * as THREE from 'three';
import { ARGUMENT, DEVIN_ASIDES, GUNSHOT_REACTION, LUTHER_ASIDES, MAEVE_ASIDES, PHONE_CALL, PROLOGUE } from '../data/dialogue.js';
import { BUILDING_PARTS, BUILDINGS, BUS_STOP, CABLE_FEED, CABLE_LOAD, CARS, DEVIN, DRUM, DUMPSTER_SPOT, HATCH, PROPS, PUB, REXALL, STREET_LADDERS, STREETLIGHTS } from '../../data/map.js';
import { JESS_NOTE, MILES_NOTE } from '../data/notepad.js';
import { PROLOGUE_CARD, PROLOGUE_CAST, PROLOGUE_SHOTS } from '../../data/prologue.js';
import { PALETTE } from '../../data/rituals.js';
import { rayBox } from '../engine/collision.js';
import { rng } from '../engine/random.js';
import { art, muralMaterial, neonMaterial, signMaterial } from '../engine/signage.js';
import { material, plain } from '../engine/textures.js';
import { bars, catenary, Facade, gableRoof, handrail, ladder, utilityPole } from '../world/architecture.js';
import { assembly, boxMesh, castShadows } from '../world/geometry.js';
import { castMember } from '../world/humanoid.js';
import { NOISE } from '../world/noise.js';
import { Contact, Conversation, Customer } from '../world/people.js';
import { CellarPuzzle } from '../world/puzzle.js';
import { pickup, sedan, townBus } from '../world/vehicles.js';
import { box, ease, Level } from './level.js';
import { tireStack, trashBag, treeline } from './props.js';
import { trashDrum } from './redHerrings.js';

const HATCH_NOISE_POS = [4.1, 1, -23.4];
const LOCK = { x: PROPS.cage.gate0 + 0.08, y: -1.85, z: PROPS.cage.z0 - 0.12 };
const CURB = 0.15;
const CALL_AFTER = 16; // seconds on the street before New Jersey rings
/** Where to look when talking to them. Maeve is a letter slot. */
const FACES = { luther: [BUS_STOP.luther.x, CURB + 1.62, BUS_STOP.luther.z], devin: [DEVIN.x, CURB + 1.6, DEVIN.z], maeve: [PUB.door, 1.35, 8.05] };

export class CoalStreet extends Level {
  opening = 'start';
  finishes = { cellar_floor: ['concrete', 2.5] };

  constructor(game, def, gear) {
    super(game, def, gear);
    this.puzzle = new CellarPuzzle();
    this.puzzle.weaponVersion = gear.revolver;
  }

  get lead() {
    return this.puzzle.lead;
  }

  construct() {
    this.#buildings();
    this.#fireEscape();
    this.#scenery();
    this.#neon();
    this.#unionHall();
    this.#dumpster();
    this.#rexall();
    this.#busStop();
    this.#hatch();
    this.#breaker();
    this.#cellar();
    for (const s of STREETLIGHTS) this.lampPost(s.x, s.z, [0, s.dir], { flicker: s.flicker ? 1 : 0, y: CURB });
    this.burnBarrel(PROPS.barrel.x, PROPS.barrel.z);
    // The live feed hums along its run and stops dead at the breaker box.
    this.audio.loopAt('mains_hum', [-4.6, 5.9, -18.5], { volume: 0.34, ref: 1.6, rolloff: 1.9 });
    this.audio.loopAt('mains_hum', [-10.9, 2.2, -20.5], { volume: 0.4, ref: 1.3, rolloff: 1.9 });
    const { x, y, z } = PROPS.locals;
    this.locals = new Conversation(this.scene, {
      people: { walt: { x: x - 0.6, y, z, yaw: 2 }, denny: { x: x + 0.6, y, z, yaw: -2 } }, loop: ARGUMENT, reaction: GUNSHOT_REACTION,
    });
    this.talkers.push(this.locals);
    this.customer = new Customer(this.scene, this.world);
    this.talks = { luther: this.talkWith('luther'), devin: this.talkWith('devin'), maeve: this.talkWith('maeve') };
    // Jess, Miles and a Howard to look at, for the opening scene. Out of sight the rest of the night.
    this.troupe = Object.fromEntries(['howard', 'jess', 'miles'].map((who) => {
      const rig = castMember(who);
      rig.root.visible = false;
      this.scene.add(rig.root);
      return [who, rig];
    }));
    this.#interactables();
  }

  /** The opening scene: who is in it, and where the camera goes. */
  prologue() {
    for (const rig of Object.values(this.troupe)) castShadows(rig.root);
    return { lines: PROLOGUE, shots: PROLOGUE_SHOTS, places: PROLOGUE_CAST, cast: this.troupe, card: PROLOGUE_CARD };
  }

  // --------------------------------------------------------------- looks ----

  #buildings() {
    const b = this.batch;
    const random = rng(1998);
    for (const s of BUILDINGS) {
      const wall = material(s.wall);
      const w = s.x1 - s.x0;
      const cx = (s.x0 + s.x1) / 2;
      if (s.front === 'rexall') for (const [, x0, y0, z0, x1, y1, z1] of BUILDING_PARTS) b.span(wall, [x0, y0, z0], [x1, y1, z1], { scale: 2.4 });
      else b.span(wall, [s.x0, 0, s.z0], [s.x1, s.h, s.z1], { scale: 2.4 });
      if (s.gable) gableRoof(b, { ...s, y: s.h, rise: s.gable[1], axis: s.gable[0], wall });
      else {
        b.span(material('tar'), [s.x0 + 0.1, s.h, s.z0 + 0.1], [s.x1 - 0.1, s.h + 0.06, s.z1 - 0.1]);
        // The union hall has a hut up there instead of a fan.
        if (s.id !== 'union') b.box(material('metal'), [cx + w * 0.2, s.h + 0.5, (s.z0 + s.z1) / 2], [1.4, 0.9, 1.1]);
        b.cylinder(material('rust'), [cx - w * 0.25, s.h + 0.6, (s.z0 + s.z1) / 2 + 1], 0.14, 0.14, 1.2, 12);
      }

      const front = s.face === 's';
      const f = new Facade(b, { axis: 'x', plane: front ? s.z1 : s.z0, out: front ? 1 : -1 });
      const masonry = s.wall.startsWith('brick') ? wall : material('concrete');
      if (s.front === 'rexall') for (const [x0, x1] of [[s.x0, REXALL.door[0]], [REXALL.door[1], s.x1]]) f.plinth(x0, x1, 0.55);
      else f.plinth(s.x0, s.x1, 0.55);
      f.pilasters([s.x0 + 0.24, s.x1 - 0.24], 0.5, s.h - 0.7, masonry);
      f.cornice(s.x0, s.x1, s.h, { mat: masonry, dentils: s.wall.startsWith('brick') });
      f.band(s.x0, s.x1, 3.2);
      f.drainpipe(front ? s.x1 - 0.75 : s.x0 + 0.75, CURB, s.h - 0.8);

      const winW = w / 2 - 1.9;
      const at = [s.x0 + 0.75 + winW / 2, s.x1 - 0.75 - winW / 2];
      if (s.front === 'liquor') this.#liquorFront(f, s, at, winW);
      else if (s.front === 'rexall') this.#rexallFront(f);
      else {
        const cols = Math.max(2, Math.round(winW / 1.5));
        for (const x of at) {
          const glass = { soaped: () => material('glass_soaped'), tavern: () => art('stained', { glow: true, color: 0xd9c4a4 }) }[s.front]?.() ?? null;
          f.window(x, 1.78, winW - 0.3, 2.1, { cols, rows: 1, glass, boarded: s.front === 'boarded' ? 4 : 0, random, lintel: false });
        }
        f.door(cx, CURB, { boarded: s.front === 'boarded', transom: false });
        if (random() < 0.7 && s.front !== 'tavern') f.leaseCard(at[random() < 0.5 ? 0 : 1], 1.5);
      }
      if (s.sign) {
        const [sw, sh] = s.sign.length === 1 ? [6, 1.15] : [4.8, 1.6];
        f.sign(signMaterial(s.sign, s.signColor, sw / sh), cx, 3.45 + sh / 2, sw, sh, 0.16);
      }
      if (s.marquee) this.#marquee(f, cx, s.marquee);
      if (s.h >= 7) {
        const y = s.marquee ? 8.4 : 6.1;
        const n = Math.floor(w / 3);
        for (let i = 0; i < n; i++) f.window(s.x0 + (w / n) * (i + 0.5), y, 1.05, 1.35, { lit: random() < 0.12, boarded: random() < 0.2 ? 2 : 0, random });
      }
    }

    // The alley, the back lot and the side road see the sides nobody painted.
    const alleyW = new Facade(b, { axis: 'z', plane: -5, out: 1 });
    alleyW.window(-17, 5.7, 1.1, 1.4, {});
    alleyW.window(-10.5, 6.4, 1, 1.3, { boarded: 2, random });
    alleyW.drainpipe(-8.7, 0, 9.4);
    alleyW.vent(-11.8, 2.6);
    alleyW.cornice(-20, -8, 10, { dentils: false });
    const alleyE = new Facade(b, { axis: 'z', plane: 0, out: -1 });
    alleyE.window(-11.2, 5.9, 0.95, 1.25, { lit: true });
    alleyE.window(-17.6, 5.9, 0.95, 1.25, { boarded: 2, random });
    alleyE.acUnit(-11.2, 5);
    alleyE.drainpipe(-19.4, 0, 7.9);
    alleyE.plinth(-20, -8, 0.4);
    alleyE.box(art('for_lease'), -9.6, 2.1, 0.03, [0.9, 0.45, 0.01], { fit: true });
    const rear = new Facade(b, { axis: 'x', plane: -20, out: -1 });
    rear.plinth(0, HATCH.x0 - 0.2, 0.4);
    rear.plinth(HATCH.x1 + 0.2, 14, 0.4);
    rear.door(9.5, 0, { mat: material('steel_door'), boarded: true, transom: false });
    for (const x of [2.2, 7, 11.8]) rear.window(x, 5.4, 1.1, 1.3, { boarded: x === 7 ? 2 : 0, random });
    rear.acUnit(11.8, 4.45);
    rear.drainpipe(13.4, 0, 8);
    rear.drainpipe(-5.4, 0, 9.4);
    rear.window(-13.6, 5.8, 1.1, 1.3, { boarded: 2, random });
    rear.vent(-15.4, 2.4, 0.9, 0.6);
    rear.cornice(0, 14, 8.5, { dentils: false });
    // Copper flashing on the bank and the movie house, green since before the money left.
    const copper = material('painted_steel', { color: PALETTE.verdigris });
    for (const [x0, x1, y] of [[0, 14, 8.62], [-17, -5, 10.12]]) new Facade(b, { axis: 'x', plane: -8, out: 1 }).band(x0, x1, y, 0.14, 0.5, copper);
    const sideW = new Facade(b, { axis: 'z', plane: 19.5, out: 1 });
    sideW.plinth(8, 20, 0.4);
    sideW.window(12, 5.4, 1, 1.3, { lit: true });
    sideW.window(16.4, 5.4, 1, 1.3, { boarded: 2, random });
    sideW.acUnit(12, 4.45);
    sideW.drainpipe(19.3, 0, 7.4);
    sideW.vent(9.6, 2.7);
    const sideE = new Facade(b, { axis: 'z', plane: 27, out: -1 });
    sideE.plinth(8, 20, 0.4);
    sideE.window(18.2, 5.2, 1, 1.3, { boarded: 2, random });
    sideE.box(muralMaterial(), 12.8, 3.7, 0.02, [6, 5.4, 0.01], { fit: true });
    b.box(art('welcome'), [-39.93, 3.5, 0], [0.12, 4.2, 4.2], { fit: true });
    b.box(art('poster'), [PROPS.poster.x, PROPS.poster.y, PROPS.poster.z + 0.24], [0.55, 0.7, 0.012], { fit: true });
    b.box(material('wood'), [PROPS.poster.x, PROPS.poster.y, PROPS.poster.z + 0.16], [0.8, 0.95, 0.12]);
  }

  #liquorFront(f, s, at, winW) {
    const cx = (s.x0 + s.x1) / 2;
    const shelves = art('shelves', { glow: true, color: 0x9a9084 });
    for (const x of at) {
      const n = 2;
      for (let i = 0; i < n; i++) f.box(shelves, x - winW / 2 + (winW / n) * (i + 0.5), 1.78, 0.012, [winW / n - 0.02, 2.1, 0.02], { fit: true });
      for (const [a, w] of [[x - winW / 2, 0.1], [x, 0.06], [x + winW / 2, 0.1]]) f.box(material('metal'), a, 1.78, 0.08, [w, 2.3, 0.2]);
      for (const y of [0.68, 2.88]) f.box(material('metal'), x, y, 0.08, [winW + 0.1, 0.1, 0.2]);
      for (let k = 0; k < 9; k++) f.box(plain(0x1c1c1f, { metalness: 0.5 }), x - winW / 2 + ((k + 0.5) * winW) / 9, 1.78, 0.17, [0.022, 2.2, 0.022]);
    }
    f.box(art('liquor_door', { glow: true }), cx, CURB + 1.12, 0.03, [1.15, 2.24, 0.05], { fit: true });
    for (const d of [-0.66, 0.66]) f.box(material('metal'), cx + d, CURB + 1.15, 0.09, [0.14, 2.4, 0.22]);
    // Awning with a skirt of snow.
    f.box(material('cloth', { color: 0x5a1c1c }), cx, 3.12, 0.55, [s.x1 - s.x0 - 0.6, 0.05, 1.2], { tilt: 0.24 });
    f.box(material('snow'), cx, 3.17, 0.55, [s.x1 - s.x0 - 0.9, 0.05, 1.05], { tilt: 0.24 });
    f.box(plain(0x151216, { roughness: 0.8 }), cx, 4.5, 0.1, [10.6, 2, 0.2]);
    for (const x of [-4.8, 0, 4.8]) f.box(material('rust'), cx + x, 5.62, 0.1, [0.08, 0.4, 0.08]);
  }

  /** Two green windows with show globes in them, and a doorway. */
  #rexallFront(f) {
    const glass = art('apothecary', { glow: true, color: 0xb8c8b0 });
    const trim = material('painted_steel', { color: PALETTE.verdigris });
    for (const x of [6.1, 15.9]) f.window(x, 1.78, 5.6, 2.1, { cols: 3, rows: 1, glass, lintel: false });
    for (const x of [REXALL.door[0] - 0.06, REXALL.door[1] + 0.06]) f.box(trim, x, 1.2, 0.06, [0.12, 2.3, 0.18]);
    f.box(trim, 11, 2.42, 0.06, [1.24, 0.14, 0.2]);
    // Striped awning, with last week on top of it.
    f.box(material('cloth', { color: 0x2f5a44 }), 11, 3.02, 0.5, [11.4, 0.05, 1.1], { tilt: 0.24 });
    f.box(material('snow'), 11, 3.07, 0.5, [11.1, 0.05, 0.95], { tilt: 0.24 });
  }

  /** Inside Gable's: a counter, a warm typewriter, shelves in order, a leak in the wall and a door nailed shut. */
  #rexall() {
    const b = this.batch;
    const X = REXALL;
    const plaster = material('plaster', { color: 0xa9b8a4 });
    for (const [min, max] of [
      [[X.x0, CURB, 8.2], [X.x0 + 0.03, X.h, X.z1]], [[X.x1 - 0.03, CURB, 8.2], [X.x1, X.h, X.z1]], [[X.x0, CURB, X.z1 - 0.03], [X.x1, X.h, X.z1]],
      [[X.x0, CURB, 8.2], [X.door[0], X.h, 8.23]], [[X.door[1], CURB, 8.2], [X.x1, X.h, 8.23]], [[X.door[0], X.doorTop, 8.2], [X.door[1], X.h, 8.23]],
    ]) b.span(plaster, min, max, { scale: 2.4 });
    b.span(material('ceiling_tile'), [X.x0, X.h - 0.04, 8.2], [X.x1, X.h, X.z1], { scale: 2.4 });
    const oak = material('wood_dark');
    const wares = art('apothecary', { glow: true, color: 0x8f9a86 });
    const C = X.counter;
    b.span(material('wood'), [C.x0 - 0.06, C.y - 0.06, C.z0 - 0.06], [C.x1 + 0.06, C.y, C.z1 + 0.04], { scale: 1.5 });
    b.span(material('painted_steel', { color: PALETTE.verdigris }), [C.x0, 0.7, C.z0 - 0.02], [C.x1, 0.78, C.z0], { scale: 1 });
    // Shelves: a carcass, and rows of bottles that are somebody's whole career.
    b.span(oak, [X.x0 + 0.1, CURB, X.wall - 0.26], [X.stock[0] - 0.3, 2.35, X.wall - 0.02], { scale: 1.6 });
    b.box(wares, [(X.x0 + X.stock[0] - 0.2) / 2, 1.42, X.wall - 0.27], [4.4, 1.6, 0.02], { fit: true });
    b.span(oak, [X.x0 + 0.03, CURB, 8.6], [X.x0 + 0.3, 2.35, 10.2], { scale: 1.6 });
    b.box(wares, [X.x0 + 0.31, 1.42, 9.4], [0.02, 1.6, 1.5], { fit: true });
    // The Selectric, its ledger, and the ball that never got to cool.
    const S = X.selectric;
    const shell = plain(0x3c4a44, { roughness: 0.55 });
    b.profile(shell, [S.x, S.y, S.z], [[-0.2, 0], [0.2, 0], [0.2, 0.06], [0.06, 0.15], [-0.17, 0.16], [-0.2, 0.12]], 0.44, { bevel: 0.015, rot: [0, Math.PI / 2, 0] });
    b.box(plain(0x16181a, { roughness: 0.7 }), [S.x, S.y + 0.105, S.z - 0.11], [0.36, 0.012, 0.13], { rot: [0.55, 0, 0] });
    for (let r = 0; r < 4; r++) for (let k = 0; k < 11; k++) b.box(plain(0xcfc8b2, { roughness: 0.5 }), [S.x - 0.15 + k * 0.03 + r * 0.005, S.y + 0.096 + r * 0.014, S.z - 0.16 + r * 0.026], [0.02, 0.008, 0.018], { rot: [0.5, 0, 0] });
    b.box(art('seat_ledger'), [S.x, S.y + 0.24, S.z + 0.12], [0.24, 0.3, 0.006], { fit: true, rot: [0.2, Math.PI, 0] });
    b.box(art('seat_ledger'), [S.x + 0.62, S.y + 0.012, S.z], [0.34, 0.02, 0.42], { fit: true });
    b.cylinder(plain(0x2a2c2e, { metalness: 0.4 }), [C.x1 - 0.3, C.y + 0.1, C.z0 + 0.2], 0.06, 0.09, 0.2, 14);
    // Copper pipe up the corner. It sweats, and it keeps time.
    const copper = material('painted_steel', { color: 0x9a5a34 });
    const [px, pz] = X.pipe;
    b.cylinder(copper, [px - 0.05, X.h / 2, pz], 0.045, 0.045, X.h - CURB, 14);
    for (const y of [0.7, 1.7, 2.6]) b.cylinder(material('rust'), [px - 0.05, y, pz], 0.062, 0.062, 0.08, 14);
    this.leak([[px - 0.1, 2.6, pz], [px - 0.1, 1.7, pz], [px - 0.1, 0.7, pz]]);
    for (const x of [11.75]) b.box(art('foreclosure'), [x, 1.13, 14.4], [0.24, 0.32, 0.02], { fit: true, rot: [-Math.PI / 2, 0, 0.2] });
    this.bulb(9.6, 2.75, 10.2, { zone: 'rexall', color: 0x9fe0b0, intensity: 15, range: 9, wire: 0.4, stealth: 3, flicker: 0.12 });
    this.bulb(10.6, 2.75, 13.4, { zone: 'rexall', color: 0xffc27a, intensity: 7, range: 6, wire: 0.4, stealth: 2 });
    for (const x of [6.1, 15.9]) this.env.add({ pos: [x, 1.9, 6.8], color: 0x6fd08c, intensity: 13, range: 9, stealth: 3 });

    // The front door, picked, with a card left in the lock.
    this.rexDoor = this.put(assembly((d) => {
      d.box(material('wood_dark', { color: 0x4f7a62 }), [-0.5, 1.1, 0], [0.98, 2.18, 0.05], { scale: 1.2 });
      d.box(wares, [-0.5, 1.5, -0.03], [0.62, 0.9, 0.015], { fit: true });
      d.box(plain(0xb08a3a, { metalness: 0.7, roughness: 0.3 }), [-0.9, 1.05, -0.05], [0.06, 0.2, 0.06]);
    }), X.door[1], CURB, 8.09);
    this.card = this.put(boxMesh(art('cross_card'), [0.1, 0.058, 0.004], { fit: true }), X.door[0] + 0.12, CURB + 1.16, 8);
    this.card.rotation.set(0.1, Math.PI, 0.22);
    this.smoke = 0;
  }

  /** Bus 17, a shelter and the only man in town who counts. */
  #busStop() {
    const b = this.batch;
    const { bus, shelter: s, bench, luther } = BUS_STOP;
    townBus(b, { x: bus.x, z: bus.z, yaw: Math.PI });
    const steel = material('painted_steel', { color: PALETTE.verdigris });
    for (const x of [s.x0 + 0.04, s.x1 - 0.04]) for (const z of [s.z0, s.z1]) b.box(steel, [x, 1.3, z], [0.07, 2.3, 0.07]);
    b.box(steel, [(s.x0 + s.x1) / 2, 2.44, (s.z0 + s.z1) / 2], [s.x1 - s.x0 + 0.3, 0.08, s.z1 - s.z0 + 0.4]);
    b.box(material('snow'), [(s.x0 + s.x1) / 2, 2.52, (s.z0 + s.z1) / 2], [s.x1 - s.x0 + 0.2, 0.09, s.z1 - s.z0 + 0.3]);
    b.box(material('glass_soaped'), [(s.x0 + s.x1) / 2, 1.4, s.z0], [s.x1 - s.x0 - 0.1, 1.7, 0.03], { fit: true });
    b.box(material('glass_soaped'), [s.x0 + 0.03, 1.4, (s.z0 + s.z1) / 2], [0.03, 1.7, s.z1 - s.z0 - 0.1], { fit: true });
    b.box(signMaterial(['ROUTE 17', 'LATE BUS'], 'green', 2), [s.x1 - 0.55, 1.75, s.z0 + 0.04], [0.8, 0.4, 0.02], { fit: true });
    for (const k of [0, 1, 2]) b.box(material('wood'), [(bench.x0 + bench.x1) / 2, bench.y - 0.02, bench.z0 + 0.07 + k * 0.15], [bench.x1 - bench.x0, 0.04, 0.12]);
    for (const x of [bench.x0 + 0.2, bench.x1 - 0.2]) b.box(material('metal'), [x, 0.36, (bench.z0 + bench.z1) / 2], [0.06, 0.42, 0.36]);
    trashDrum(b, DRUM, CURB);
    this.driver = new Contact(this.scene, {
      person: { ...luther, y: CURB, yaw: -Math.PI / 2, pose: 'clutch' }, who: 'luther', briefing: [], asides: LUTHER_ASIDES,
    });
    Object.assign(this.driver, { briefed: true, hold: true }); // what he has to tell is a conversation: src/data/talks.js
    this.talkers.push(this.driver);
  }

  #marquee(f, cx, lines) {
    const y = 6.3;
    const steel = material('painted_steel', { color: PALETTE.oxblood });
    f.box(steel, cx, y, 0.85, [6.6, 1.7, 1.7]);
    f.box(signMaterial(lines, 'marquee', 4), cx, y, 1.71, [6.1, 1.4, 0.03], { fit: true });
    for (const h of [-0.82, 0.82]) f.box(material('painted_steel', { color: PALETTE.verdigris }), cx, y + h, 0.88, [6.8, 0.1, 1.82]);
    f.box(material('snow'), cx, y + 0.92, 0.85, [6.7, 0.11, 1.7]);
    for (const dx of [-2.6, 2.6]) f.box(material('rust'), cx + dx, y + 1.5, 0.8, [0.04, 0.04, 2], { tilt: 0.75 });
    for (let i = 0; i < 12; i++) f.box(plain(0x6a6252, { roughness: 0.3 }), cx - 3 + i * 0.545, y - 0.88, 1.5, [0.07, 0.07, 0.07]);
  }

  #fireEscape() {
    const b = this.batch;
    const { landing: P, catwalk: W } = PROPS;
    ladder(b, STREET_LADDERS[0]);
    handrail(b, P.x1 - 0.03, W.z0, P.x1 - 0.03, P.z1, P.y);
    handrail(b, W.x0, W.z0 + 0.03, W.x1, W.z0 + 0.03, P.y);
    const rust = material('rust');
    for (const z of [-14.3, -16.8, -19.4]) b.box(rust, [-4.35, 3.45, z], [1.75, 0.07, 0.07], { rot: [0, 0, 0.75] });
    for (const x of [-8.6, -6.4]) b.box(rust, [x, 3.45, -20.65], [0.07, 0.07, 1.75], { rot: [0.75, 0, 0] });
    b.box(material('snow'), [-4.2, 4.04, -21], [1, 0.06, 0.6]);

    const rubber = plain(0x121216, { roughness: 0.6 });
    b.cable(rubber, CABLE_FEED);
    b.cable(rubber, CABLE_LOAD);
    // Lines down the street, and the drop that feeds the alley.
    const heads = PROPS.poles.map(([x, z], i) => utilityPole(b, x, z, { h: 8, transformer: i === 1 }));
    for (let i = 1; i < heads.length; i++) heads[i].forEach((p, k) => catenary(b, heads[i - 1][k], p, 0.8));
    b.cylinder(material('wood_dark'), [-5.4, 3.65, -7.6], 0.09, 0.13, 7.3, 10);
    b.box(material('wood_dark'), [-5.4, 7, -7.6], [1, 0.12, 0.12]);
    catenary(b, heads[1][0], [-5.4, 7.2, -7.5], 0.5);
    catenary(b, heads[1][0], [-16.9, 7.2, -8], 0.5);
    catenary(b, heads[2][0], [8.2, 7.4, -8], 0.6);
    catenary(b, heads[3][0], [33, 6.6, -8], 0.6);
  }

  #scenery() {
    const b = this.batch;
    const rust = material('rust');
    const metal = material('metal');
    const snow = material('snow');
    const dark = plain(0x17171b, { roughness: 0.9 });
    const line = plain(0x8a7a40, { roughness: 0.9 });
    for (let x = -37; x < 38; x += 5) for (const z of [-0.12, 0.12]) b.box(line, [x, 0.004, z], [3.4, 0.008, 0.09]);
    for (const z of [-5.06, 5.06]) for (const [x0, x1] of z < 0 ? [[-40, 40]] : [[-40, 19.5], [27, 40]]) b.span(material('concrete'), [x0, -0.1, z - 0.08], [x1, 0.165, z + 0.08]);
    for (const [x, z] of [[-9, -4.6], [22, -4.6], [-27, 4.6]]) b.box(plain(0x0a0a0b), [x, 0.005, z], [0.9, 0.01, 0.4]);

    for (const id of ['lot_wall_n', 'lot_wall_w', 'lot_wall_e']) {
      const c = this.def.colliders.find((k) => k.id === id);
      b.span(material('concrete'), [c.min[0] - 0.08, 3.4, c.min[2] - 0.08], [c.max[0] + 0.08, 3.52, c.max[2] + 0.08]);
      b.span(snow, [c.min[0] - 0.05, 3.52, c.min[2] - 0.05], [c.max[0] + 0.05, 3.6, c.max[2] + 0.05]);
    }

    for (const c of CARS) sedan(b, { ...c, yaw: c.x < 0 ? Math.PI : 0, wheels: !c.wreck });
    pickup(b, { x: PROPS.truck.x, z: PROPS.truck.z, yaw: Math.PI / 2, color: 0x5a4636, flat: true });
    tireStack(b, PROPS.tires.x, 0, PROPS.tires.z, 2);

    for (const [x, z, yaw] of [[-37.6, -2.6, 0.1], [-37.4, 2.3, -0.12], [37.4, -2.4, 0.08], [37.6, 2.6, -0.1]]) {
      b.box(art('road_closed'), [x, 0.95, z], [0.05, 0.62, 2.2], { fit: true, rot: [0, yaw, 0] });
      for (const dz of [-0.9, 0.9]) for (const s of [-1, 1]) b.box(material('wood'), [x + s * 0.16, 0.6, z + dz], [0.07, 1.26, 0.07], { rot: [0, 0, s * 0.26] });
    }
    // Underpass mouth, bricked shut around a dark arch.
    b.box(material('brick_dark'), [-39.96, 1.4, 0], [0.1, 2.7, 7.4], { scale: 2 });
    // A full round of dressed stone on two piers, from when the railroad was showing off.
    const mouth = new Facade(b, { axis: 'z', plane: -39.95, out: 1 });
    for (const z of [-3.85, 3.85]) {
      b.box(material('stone'), [-39.8, 0.55, z], [0.5, 1.1, 0.74]);
      b.box(material('stone'), [-39.78, 1.16, z], [0.58, 0.14, 0.86]);
    }
    mouth.arch(0, 1.22, 6.98, 3.4, { size: 0.5, proud: 0.18, deep: 0.46, fill: false });
    b.box(material('stone'), [-39.85, 6.1, 0], [0.5, 0.35, 16]);
    // The bridge itself: riveted copper-green girder over the bricked-up mouth.
    const girder = material('painted_steel', { color: PALETTE.verdigris });
    b.box(girder, [-39.7, 5.3, 0], [0.5, 1.1, 15.6], { scale: 1.6 });
    for (const y of [4.72, 5.88]) b.box(girder, [-39.55, y, 0], [0.7, 0.1, 15.6]);
    for (let z = -7.2; z <= 7.2; z += 1.2) b.box(girder, [-39.42, 5.3, z], [0.1, 1.06, 0.1]);
    b.box(snow, [-39.85, 6.32, 0], [0.5, 0.1, 16]);
    // Coal hoppers parked across the east end.
    b.box(dark, [41.5, 0.5, 0], [2, 0.3, 17]);
    for (const z of [-4.2, 4.2]) {
      b.box(material('corrugated', { color: z < 0 ? 0x4c2e26 : 0x3f7063 }), [41.5, 2.2, z], [2.7, 2.9, 7.6]);
      for (let k = -3; k <= 3; k += 1.5) b.box(metal, [40.1, 2.2, z + k], [0.12, 2.9, 0.12]);
      b.cylinder(material('coal'), [41.5, 3.8, z], 0.6, 2, 0.7, 14);
      b.cylinder(snow, [41.5, 4.12, z], 0.5, 1, 0.14, 14);
      for (const k of [-2.6, 2.6]) b.cylinder(metal, [40.4, 0.42, z + k], 0.42, 0.42, 0.14, 18, { rot: [0, 0, Math.PI / 2] });
    }
    treeline(b, rng(41), 18, 10, 37, 38, 47);
    b.box(snow, [23, -0.2, 43], [44, 0.36, 14]);

    // Payphone.
    const p = PROPS.payphone;
    b.box(metal, [p.x, p.y + 1.05, p.z + 0.3], [0.8, 2.1, 0.08]);
    for (const dx of [-0.38, 0.38]) b.box(material('glass_soaped'), [p.x + dx, p.y + 1.5, p.z + 0.05], [0.03, 1.1, 0.55], { fit: true });
    b.box(plain(0x27457f, { roughness: 0.4 }), [p.x, p.y + 2.1, p.z + 0.05], [0.84, 0.24, 0.6]);
    b.box(plain(0x101115, { roughness: 0.35 }), [p.x, p.y + 1.4, p.z + 0.18], [0.34, 0.52, 0.16]);
    for (let i = 0; i < 12; i++) b.box(plain(0xb9b6aa), [p.x + 0.01 + (i % 3) * 0.05, p.y + 1.48 - Math.floor(i / 3) * 0.05, p.z + 0.095], [0.032, 0.032, 0.01]);
    b.cylinder(plain(0x08080a, { roughness: 0.3 }), [p.x - 0.1, p.y + 1.42, p.z + 0.07], 0.022, 0.022, 0.22, 12);
    for (const dy of [-0.11, 0.11]) b.cylinder(plain(0x08080a, { roughness: 0.3 }), [p.x - 0.1, p.y + 1.42 + dy, p.z + 0.07], 0.034, 0.034, 0.05, 12, { rot: [Math.PI / 2, 0, 0] });

    // Hydrant, mailbox, trash bags, plowed ridges.
    const red = material('painted_steel', { color: 0x8a2f26 });
    b.cylinder(red, [15.5, CURB + 0.34, -5.6], 0.12, 0.13, 0.6, 14);
    b.cylinder(red, [15.5, CURB + 0.7, -5.6], 0.03, 0.15, 0.14, 14);
    b.cylinder(red, [15.5, CURB + 0.45, -5.6], 0.06, 0.06, 0.42, 10, { rot: [0, 0, Math.PI / 2] });
    b.box(material('painted_steel', { color: 0x27406e }), [-15, 0.75, 5.7], [0.55, 0.9, 0.5]);
    b.cylinder(material('painted_steel', { color: 0x27406e }), [-15, 1.2, 5.7], 0.25, 0.25, 0.55, 16, { rot: [0, 0, Math.PI / 2] });
    for (const [x, z, s] of [[-0.5, -11.6, 0.4], [-0.95, -11.9, 0.32], [11.6, -21, 0.42], [12.3, -20.8, 0.36], [1.1, -33, 0.4]]) trashBag(b, x, 0, z, s);
    for (const [x, z, len] of [[-24, -4.75, 9], [16, -4.7, 10], [-31, 4.7, 9], [33, 4.75, 8]]) b.cylinder(snow, [x, 0.02, z], 0.32, 0.34, len, 14, { rot: [0, 0, Math.PI / 2], scale: 2 });
  }

  #neon() {
    const s = BUILDINGS.find((k) => k.id === 'liquor');
    const cx = (s.x0 + s.x1) / 2;
    const sign = this.env.add({ pos: [cx, 4.2, s.z0 - 1.5], color: 0xff3350, intensity: 34, range: 17, decay: 1.3, stealth: 6, sky: 'neon', flicker: 0.35 });
    const tube = (text, color, x, y, w) => {
      const mat = neonMaterial(text, color);
      const m = this.put(new THREE.Mesh(new THREE.PlaneGeometry(w, w / 4), mat), x, y, s.z0 - 0.26);
      m.rotation.y = Math.PI;
      sign.faces.push({ material: mat, on: new THREE.Color(1.5, 1.5, 1.5), off: new THREE.Color(0.25, 0.22, 0.22) });
    };
    tube('LIQUOR', [255, 40, 62], cx, 4.5, 8.4);
    for (const [text, color, x, w] of [['COLD BEER', [60, 170, 255], s.x0 + 3.2, 2.6], ['LOTTERY', [80, 255, 130], s.x1 - 3.2, 2.4]]) {
      tube(text, color, x, 2.42, w);
      this.batch.box(plain(0x0a0a0d), [x, 2.42, s.z0 - 0.22], [w, 0.56, 0.03]);
    }
    this.env.add({ pos: [cx, 1.9, s.z0 - 1.1], color: 0xffcf86, intensity: 14, range: 10, stealth: 4 });
    this.audio.loopAt('neon_buzz', [cx, 4.4, 7.4], { volume: 0.12, ref: 2.2, rolloff: 1.8 });
  }

  /** Local 214: a bar downstairs that still leaves its windows lit, and a hut on the roof. */
  #unionHall() {
    const b = this.batch;
    for (const [x, intensity] of [[30.05, 15], [38.1, 7]]) this.env.add({ pos: [x, 1.9, 6.7], color: PALETTE.amber, intensity, range: 9, stealth: 3 });
    // The Damp Lamp: a miner's lamp over the door that has been leaking since they hung it.
    const L = PUB.ledge;
    b.span(material('concrete'), [L.x0, L.y - 0.09, L.z0], [L.x1, L.y, L.z1], { scale: 1.5 });
    const [lx, ly, lz] = PUB.lamp;
    const brass = plain(0xa87c34, { metalness: 0.7, roughness: 0.35 });
    b.box(material('rust'), [lx, ly + 0.42, lz + 0.52], [0.06, 0.06, 1.05]);
    b.cylinder(brass, [lx, ly + 0.27, lz], 0.05, 0.15, 0.14, 16);
    b.cylinder(brass, [lx, ly - 0.21, lz], 0.15, 0.13, 0.09, 16);
    for (let i = 0; i < 4; i++) b.cylinder(brass, [lx + Math.cos(i * 1.571 + 0.78) * 0.13, ly + 0.02, lz + Math.sin(i * 1.571 + 0.78) * 0.13], 0.009, 0.009, 0.4, 8);
    const flame = this.env.add({ pos: [lx, ly, lz], color: PALETTE.amber, intensity: 20, range: 11, stealth: 4, flicker: 0.25, glow: 0.9 });
    this.glowBox(flame, [lx, ly + 0.02, lz], [0.15, 0.3, 0.15], 0xffb45a, 0x3a2410);
    const pub = neonMaterial('THE DAMP LAMP', [255, 168, 70]);
    const tube = this.put(new THREE.Mesh(new THREE.PlaneGeometry(5.2, 1.3), pub), 30.05, 2.98, 7.62);
    tube.rotation.y = Math.PI;
    flame.faces.push({ material: pub, on: new THREE.Color(0.8, 0.8, 0.8), off: new THREE.Color(0.25, 0.22, 0.2) });
    b.box(plain(0x0c0a0a), [30.05, 2.98, 7.7], [4.9, 0.62, 0.05]);
    this.#devin();
    this.leak([[31.6, 0.3, 8.6], [31.2, 0.3, 9.2], [30.6, 0.3, 9.8]], { volume: 0.7 });
    for (const x of PROPS.stoops) for (const s of [-1, 1]) handrail(b, x + s * 1.05, -8, x + s * 1.05, -7.1, CURB);

    const U = PROPS.hut;
    const snow = material('snow');
    b.box(snow, [31, U.y + 0.05, 17.6], [7, 0.1, 3.4], { scale: 3 });
    b.box(snow, [35.5, U.y + U.h + 0.14, 13.7], [4.1, 0.1, 4], { scale: 3 });
    for (const [x0, z0, x1, z1] of [[39.68, 8, 40.02, 20], [27, 19.68, 39.7, 20.02]]) b.span(material('concrete'), [x0, U.y + 1.7, z0], [x1, U.y + 1.8, z1]);
    // Door frame, a sill, and a stovepipe out of the hut roof.
    const wood = material('wood_dark');
    for (const z of [U.door0 + 0.03, U.door1 - 0.03]) b.box(wood, [U.x0 + 0.05, U.y + 1.05, z], [0.24, 2.1, 0.08]);
    b.box(wood, [U.x0 + 0.05, U.y + 2.1, (U.door0 + U.door1) / 2], [0.24, 0.08, U.door1 - U.door0 + 0.1]);
    b.cylinder(material('rust'), [36.7, U.y + U.h + 0.5, 12.6], 0.09, 0.09, 1, 14);
    b.cylinder(material('rust'), [36.7, U.y + U.h + 1.03, 12.6], 0.03, 0.17, 0.12, 14);
    b.box(material('sack'), [36.9, U.y + 0.16, 15.1], [0.6, 0.32, 0.5]);
    for (let i = 0; i < 5; i++) b.cylinder(plain(0x2a2a2c, { roughness: 0.5 }), [34 + i * 0.32, U.y + 2.02, 15.5], 0.085, 0.11, 0.13, 14); // hard hats on a shelf
    b.box(wood, [34.65, U.y + 1.93, 15.5], [1.8, 0.04, 0.3]);
  }

  /** The cook, on his break, under the red sign. vault/04_Social_Scrapbook/Encounter_Devin_Outside_Damp_Lamp.md */
  #devin() {
    const b = this.batch;
    const { x, z, yaw } = DEVIN;
    const red = [226, 52, 58];
    b.box(plain(0x0c0a0a), [x, 2.72, 7.72], [1.75, 0.62, 0.05]);
    for (const s of [-1, 1]) b.box(material('rust'), [x + s * 0.7, 3.1, 7.82], [0.03, 0.2, 0.24]);
    const beer = neonMaterial('ON TAP', red);
    this.put(new THREE.Mesh(new THREE.PlaneGeometry(1.9, 0.48), beer), x, 2.72, 7.66).rotation.y = Math.PI;
    const lamp = this.env.add({ pos: [x + 0.4, 2.45, 6.1], color: PALETTE.crimson, intensity: 30, range: 9, stealth: 3, flicker: 0.15, glow: 0.55 });
    lamp.faces.push({ material: beer, on: new THREE.Color(1.5, 1.4, 1.4), off: new THREE.Color(0.25, 0.2, 0.2) });
    this.pool(x, 6.7, [4, 3], PALETTE.crimson, 0.2, { y: CURB + 0.02, lamp });
    this.devin = new Contact(this.scene, {
      person: { x, y: CURB, z, yaw, pose: 'lean' }, who: 'devin', briefing: [], asides: DEVIN_ASIDES,
    });
    Object.assign(this.devin, { briefed: true, hold: true });
    this.talkers.push(this.devin);
  }

  #dumpster() {
    const b = this.batch;
    const d = PROPS.dumpster;
    const skin = material('painted_steel', { color: 0x3d5a45 });
    const rib = material('rust');
    const cx = (d.x0 + d.x1) / 2;
    const cz = (d.z0 + d.z1) / 2;
    const w = d.x1 - d.x0;
    const len = d.z1 - d.z0;
    for (const x of [d.x0 + 0.03, d.x1 - 0.03]) {
      b.box(skin, [x, 0.74, cz], [0.06, 1.16, len], { scale: 1.6 });
      for (let i = 0; i < 5; i++) b.box(skin, [x + Math.sign(x - cx) * 0.05, 0.74, d.z0 + 0.12 + (i * (len - 0.24)) / 4], [0.07, 1.1, 0.08]);
    }
    for (const z of [d.z0 + 0.03, d.z1 - 0.03]) b.box(skin, [cx, 0.74, z], [w, 1.16, 0.06], { scale: 1.6 });
    b.box(rib, [cx, 0.16, cz], [w, 0.1, len]);
    for (const z of [d.z0, d.z1]) b.box(rib, [cx, 1.28, z], [w + 0.1, 0.09, 0.09]);
    for (const x of [d.x0, d.x1]) b.box(rib, [x, 1.28, cz], [0.09, 0.09, len + 0.1]);
    b.box(art('county'), [d.x0 - 0.045, 0.86, cz], [0.012, 0.42, 1.1], { fit: true });
    for (const z of [d.z0 + 0.3, d.z1 - 0.3]) for (const x of [d.x0 + 0.2, d.x1 - 0.2]) b.cylinder(plain(0x111113), [x, 0.07, z], 0.07, 0.07, 0.06, 10, { rot: [0, 0, Math.PI / 2] });
    for (const [x, z, s] of [[-1.4, -13, 0.34], [-0.5, -14.6, 0.3], [-1.5, -14.6, 0.26]]) b.add(new THREE.SphereGeometry(s, 10, 8).translate(x, 0.36, z), plain(0x17171c, { roughness: 0.35 }));

    const half = len / 2;
    const lid = (z) => this.put(assembly((k) => {
      k.box(plain(0x202428, { roughness: 0.6 }), [-w / 2, 0.02, 0], [w + 0.06, 0.05, half - 0.03]);
      for (const dz of [-0.35, 0, 0.35]) k.box(plain(0x202428, { roughness: 0.6 }), [-w / 2, 0.055, dz], [w - 0.1, 0.03, 0.08]);
    }), d.x1, d.h + 0.04, z);
    const shut = lid(d.z1 - half / 2);
    this.put(assembly((k) => k.box(material('snow'), [-w / 2, 0.08, 0], [w - 0.1, 0.07, half - 0.15])), 0, 0, 0, shut);
    this.lid = lid(d.z0 + half / 2);
    this.lidAngle = 0.55;
  }

  #hatch() {
    const H = HATCH;
    const mid = (H.x0 + H.x1) / 2;
    const width = H.x1 - H.x0;
    const steel = material('metal');
    const side = [[0, 0], [3.1, 0], [3.1, 0.88], [0, 0.2]].map(([z, y]) => [z, y]);
    for (const x of [H.x0 - 0.06, H.x1 + 0.06]) this.batch.profile(material('concrete'), [x, 0, H.z0 - 0.1], side, 0.12, { bevel: 0, rot: [0, -Math.PI / 2, 0] });
    this.batch.box(material('concrete'), [mid, 0.1, H.z0 - 0.06], [width, 0.2, 0.12]);
    const slope = this.put(new THREE.Group(), mid, 0.24, H.z0 - 0.05);
    slope.rotation.x = -0.213;
    this.doors = [-1, 1].map((s) => {
      const pivot = this.put(assembly((b) => {
        const cx = (-s * width) / 4;
        b.box(material('rust'), [cx, 0, 1.54], [width / 2 - 0.02, 0.05, 3.08]);
        for (const z of [0.12, 1.54, 2.96]) b.box(steel, [cx, 0.04, z], [width / 2 - 0.06, 0.03, 0.1]);
        for (const x of [cx - 0.44, cx + 0.44]) b.box(steel, [x, 0.04, 1.54], [0.08, 0.03, 2.9]);
        for (const z of [0.6, 2.5]) b.cylinder(steel, [0, 0.04, z], 0.035, 0.035, 0.3, 10, { rot: [Math.PI / 2, 0, 0] });
        b.cylinder(steel, [-s * (width / 2 - 0.2), 0.08, 1.7], 0.014, 0.014, 0.3, 8, { rot: [Math.PI / 2, 0, 0] });
      }), (s * width) / 2, 0, 0, slope);
      return { pivot, s };
    });
    this.hatchOpen = 0;
    this.latch = this.put(assembly((b) => {
      b.box(steel, [0, 0, 0], [0.62, 0.05, 0.09]);
      b.box(steel, [0.12, 0.04, 0.05], [0.07, 0.1, 0.3]);
    }), 0, 0.08, 0.95, slope);
    this.ice = this.put(new THREE.Group(), 0, 0.08, 0.95, slope);
    const ice = material('ice', { transparent: true, opacity: 0.8 });
    for (const [x, y, z, sx, sy, sz] of [[0, 0, 0, 0.46, 0.13, 0.24], [0.26, -0.02, 0.2, 0.2, 0.09, 0.2], [-0.3, -0.03, -0.12, 0.22, 0.08, 0.16], [0.05, -0.05, -0.5, 0.12, 0.05, 0.4]]) {
      this.put(new THREE.Mesh(new THREE.IcosahedronGeometry(1, 1), ice), x, y, z, this.ice).scale.set(sx, sy, sz);
    }
    this.saltGrains = this.put(assembly((b) => {
      for (let i = 0; i < 40; i++) b.box(plain(0xf2f2ee), [Math.sin(i * 5.1) * 0.42, 0.05 + (i % 3) * 0.02, Math.cos(i * 3.7) * 0.26], [0.018, 0.018, 0.018]);
    }), 0, 0.12, 0.95, slope);
    this.heatTape = new THREE.MeshBasicMaterial({ color: 0x1a1414 });
    this.put(new THREE.Mesh(new THREE.BoxGeometry(0.05, 0.02, 1.3), this.heatTape), -0.28, 0.05, 0.75, slope);
    this.put(new THREE.Mesh(new THREE.BoxGeometry(0.6, 0.02, 0.05), this.heatTape), 0, 0.05, 1.38, slope);

    const s = PROPS.salt;
    this.saltBag = this.put(new THREE.Group(), s.x, s.y, s.z);
    const bag = this.put(new THREE.Mesh(new THREE.CapsuleGeometry(0.17, 0.26, 6, 16), material('sack')), 0, 0.28, 0, this.saltBag);
    bag.scale.set(1.2, 1, 0.72);
    bag.rotation.set(-0.16, 0.35, 0.09);
    const cap = this.put(new THREE.Mesh(new THREE.SphereGeometry(0.17, 14, 8), material('snow')), 0.02, 0.53, -0.03, this.saltBag);
    cap.scale.set(1.1, 0.35, 0.7);
  }

  #breaker() {
    const p = PROPS.breaker;
    this.batch.box(material('metal'), [p.x, p.y, p.z], [0.62, 0.84, 0.24], { scale: 1.2 });
    this.batch.box(art('breaker'), [p.x, p.y, p.z - 0.13], [0.56, 0.78, 0.02], { fit: true });
    for (const dx of [-0.2, 0.2]) this.batch.cylinder(material('rust'), [p.x + dx, p.y - 0.92, p.z + 0.04], 0.03, 0.03, 1, 10);
    this.lever = this.put(assembly((b) => {
      b.box(material('metal'), [0, 0.1, 0], [0.04, 0.24, 0.05]);
      b.cylinder(plain(0x9a2a20, { roughness: 0.4 }), [0, 0.28, 0], 0.035, 0.03, 0.16, 12);
    }), p.x + 0.36, p.y, p.z);
    this.leverAngle = 0;
    this.pilot = new THREE.MeshBasicMaterial({ color: 0x3a0d0a });
    this.put(new THREE.Mesh(new THREE.SphereGeometry(0.035, 12, 8), this.pilot), p.x - 0.2, p.y + 0.47, p.z);

    const f = PROPS.flood;
    this.batch.box(material('metal'), [f.x, f.y, f.z + 0.1], [0.12, 0.12, 0.4]);
    this.flood = this.env.add({ pos: [f.x, f.y - 0.4, f.z - 1.2], color: 0xdfe9ff, intensity: 46, range: 24, decay: 1.2, stealth: 16, power: 0, glow: 2.6 });
    const face = new THREE.MeshBasicMaterial({ color: 0x20242a });
    const head = this.put(assembly((b) => b.box(material('metal'), [0, 0, 0], [0.5, 0.34, 0.22])), f.x, f.y, f.z - 0.2);
    this.put(new THREE.Mesh(new THREE.BoxGeometry(0.44, 0.28, 0.02), face), 0, 0, -0.115, head);
    head.rotation.x = 0.5;
    this.flood.faces.push({ material: face, on: new THREE.Color(0xf2f6ff), off: new THREE.Color(0x20242a) });
  }

  #cellar() {
    const b = this.batch;
    const c = PROPS.cellarBulb;
    this.bulb(c.x, c.y, c.z, { zone: 'cellar', intensity: 11, range: 12, wire: 0.4, flicker: 0.2, stealth: 7 });
    for (let x = 1.6; x < 9; x += 1.5) b.box(material('wood_dark'), [x, -0.38, -15], [0.12, 0.18, 8]);
    b.cylinder(material('rust'), [5, -0.6, -11.25], 0.06, 0.06, 7.8, 12, { rot: [0, 0, Math.PI / 2] });
    b.cylinder(material('rust'), [1.2, -1.8, -11.25], 0.06, 0.06, 2.4, 12);
    for (const [x, y, z, s] of [[6, -2.75, -17, 0.5], [6.7, -2.72, -17.2, 0.55], [1.6, -2.7, -17.8, 0.6]]) b.box(material('crate'), [x, y, z], [s, s, s], { fit: true });
    for (let i = 0; i < 5; i++) b.box(material('paper', { color: 0xa8946a }), [5.8 + i * 0.62, -0.96, -18.65], [0.42, 0.28, 0.32]);

    const t = PROPS.trunk;
    b.box(material('painted_steel', { color: 0x3b4638 }), [t.x, t.y + 0.24, t.z], [1.5, 0.48, 0.95]);
    for (const dx of [-0.72, 0.72]) for (const dz of [-0.45, 0.45]) b.box(material('metal'), [t.x + dx, t.y + 0.24, t.z + dz], [0.09, 0.5, 0.09]);
    this.trunkLid = this.put(assembly((k) => {
      k.box(material('painted_steel', { color: 0x3b4638 }), [0, 0.06, -0.47], [1.54, 0.14, 0.99]);
      for (const dx of [-0.5, 0.5]) k.box(plain(0xb09a55, { metalness: 0.6, roughness: 0.4 }), [dx, 0, -0.98], [0.1, 0.2, 0.03]);
      k.box(material('paper'), [0.1, 0.135, -0.5], [0.3, 0.01, 0.2], { fit: true, rot: [0, 0.3, 0] });
    }), t.x, t.y + 0.49, t.z + 0.46);
    this.trunkOpen = 0;

    const g = PROPS.cage;
    const gw = g.gate1 - g.gate0;
    this.cageDoor = this.put(assembly((k) => bars(k, [-gw, 0, -0.03], [0, 2.7, 0.03])), g.gate1, -3, g.z0);
    this.gateOpen = 0;
    this.padlock = this.put(assembly((k) => {
      k.box(plain(0x9c8440, { metalness: 0.7, roughness: 0.35 }), [0, 0, 0], [0.18, 0.2, 0.08]);
      k.add(new THREE.TorusGeometry(0.07, 0.016, 10, 20, Math.PI).translate(0, 0.1, 0), plain(0xa8adb5, { metalness: 0.8, roughness: 0.25 }));
      k.cylinder(plain(0x111111), [0, -0.02, -0.042], 0.016, 0.016, 0.01, 10, { rot: [Math.PI / 2, 0, 0] });
    }), LOCK.x, LOCK.y, LOCK.z);
    this.lockFall = 0;

    const e = PROPS.evidence;
    b.box(material('crate'), [e.x, e.y + 0.4, e.z], [0.8, 0.8, 0.6], { fit: true });
    this.file = this.put(assembly((k) => {
      k.box(material('paper', { color: 0xc09a5c }), [0, 0, 0], [0.42, 0.03, 0.32], { fit: true });
      k.box(material('paper'), [0.03, 0.022, -0.02], [0.36, 0.012, 0.28], { fit: true });
    }), e.x, e.y + 0.82, e.z);
    this.file.rotation.y = 0.2;

    // The coal door at the back of the cage.
    const n = PROPS.tunnel;
    const wall = new Facade(b, { axis: 'z', plane: 9, out: -1 });
    wall.door(n.z, n.y, { w: 0.9, h: 2, mat: material('steel_door'), transom: false, step: false });
    wall.box(material('coal'), n.z, n.y + 0.04, 0.32, [1.1, 0.08, 0.5]);
  }

  // --------------------------------------------------------------- hands ----

  #interactables() {
    const p = this.puzzle;
    const { audio, walking } = this;
    const d = PROPS.dumpster;
    const L = PROPS.ladder;
    const escape = this.player.ladders[0];
    const look = (id, area, key, extra = {}) => this.items.push({ id, kind: 'use', ...area, enabled: walking, use: () => this.say(key), ...extra });
    this.items.push(
      {
        id: 'salt', kind: 'use', ...box(PROPS.salt.x, PROPS.salt.y + 0.3, PROPS.salt.z, 0.55, 0.65, 0.45),
        enabled: () => walking() && !p.hasSalt && !p.saltUsed, use: () => this.handle(p.takeSalt()),
      },
      {
        id: 'hatch', kind: 'use', min: [3.4, 0.1, -23.15], max: [4.8, 0.75, -21.3], through: ['bulkhead'], reach: 2.4,
        enabled: () => walking() && p.latch !== 'open', use: () => this.handle(p.useHatch()),
      },
      {
        id: 'breaker', kind: 'use', ...box(PROPS.breaker.x + 0.05, PROPS.breaker.y, PROPS.breaker.z, 0.85, 0.95, 0.36),
        enabled: walking, use: () => this.handle(p.throwBreaker()),
      },
      {
        id: 'dumpster', kind: 'hide', min: [d.x0, 0.2, d.z0], max: [d.x1, d.h + 0.5, d.z1], through: ['dumpster'],
        enabled: walking, use: () => this.#enterDumpster(),
      },
      {
        id: 'ladder', kind: 'climb', min: [L.x - 0.1, 0, L.z - 0.35], max: [L.x + 0.1, 4.8, L.z + 0.35], reach: 1.8,
        enabled: () => walking() && this.player.pos.y < 1, use: () => this.player.grabLadder(escape),
      },
      {
        id: 'ladder_top', kind: 'climb', min: [L.x - 0.1, 3.7, L.z - 0.35], max: [L.x + 0.7, 4.9, L.z + 0.45],
        enabled: () => walking() && this.player.pos.y > 3.5,
        use: () => {
          this.player.pos.y = L.y1 - 0.3;
          this.player.grabLadder(escape);
        },
      },
      {
        id: 'trunk', kind: 'use', ...box(PROPS.trunk.x, -2.55, PROPS.trunk.z, 1.6, 0.8, 1.1), through: ['trunk'],
        enabled: walking, use: () => this.#openTrunk(),
      },
      {
        id: 'padlock', kind: 'use', ...box(LOCK.x, LOCK.y, LOCK.z, 0.3, 0.42, 0.2),
        enabled: () => walking() && p.cage === 'locked',
        use: () => {
          audio.playAt('latch_rattle', [LOCK.x, LOCK.y, LOCK.z], { volume: 0.4, rate: 1.7 });
          this.say(p.weaponVersion < 2 ? 'locked_padlock_v1' : 'locked_padlock_v2');
        },
      },
      {
        id: 'evidence', kind: 'use', ...box(PROPS.evidence.x, PROPS.evidence.y + 0.84, PROPS.evidence.z, 0.55, 0.25, 0.45),
        enabled: () => walking() && p.cage === 'broken' && !p.hasFile, use: () => this.handle(p.takeFile()),
      },
      {
        id: 'tunnel', kind: 'use', min: [8.75, -3, PROPS.tunnel.z - 0.5], max: [9, -1, PROPS.tunnel.z + 0.5],
        enabled: () => walking() && p.cage === 'broken',
        use: () => {
          if (!p.hasFile) {
            this.say('tunnel_shut');
            return;
          }
          audio.playAt('hatch_creak', [8.8, -2, PROPS.tunnel.z], { volume: 0.8, reverb: 0.8 });
          this.game.leaveLevel();
        },
      },
    );
    const X = REXALL;
    let rounds = 0;
    this.items.push(
      {
        id: 'devin', kind: 'use', ...box(DEVIN.x, 1.2, 7.55, 0.66, 1.6, 0.66), through: ['devin'],
        enabled: () => walking() && !this.devin.busy, use: () => this.converse('devin', this.talks.devin, FACES.devin, { contact: this.devin }),
      },
      {
        id: 'trash_drum', kind: 'use', ...box(DRUM.x, CURB + 0.52, DRUM.z, 0.62, 0.98, 0.62), through: ['trash_drum'], enabled: walking,
        use: () => this.say(this.game.clue('hutch_drum') ? 'trash_drum' : 'trash_drum_again'),
      },
      {
        id: 'rexall_door', kind: 'use', ...box(11, 1.25, 8.02, 0.95, 2.1, 0.24), through: ['rex_door'],
        enabled: () => walking() && !this.rexOpen,
        use: () => {
          this.rexOpen = true;
          this.world.setEnabled('rex_door', false);
          this.card.visible = false;
          this.say('cross_card');
          this.game.clue('harlan_card');
          audio.playAt('hatch_creak', [11, 1.2, 8], { volume: 0.35, rate: 1.7 });
          audio.playAt('door_bell', [11, 2.2, 8.2], { volume: 0.35, ref: 2 });
          this.game.emitNoise(NOISE.latch_rattle * 0.5, [11, 1.2, 8]);
          this.game.refreshNotepad();
        },
      },
      {
        id: 'pub_door', kind: 'use', ...box(PUB.door, 1.25, 7.9, 1.1, 2.1, 0.3), enabled: walking,
        use: () => {
          audio.playAt('wrench_tap', [PUB.door, 1.3, 7.9], { volume: 0.2, rate: 0.5 });
          // The first try is the handle. After that he knocks, and she answers.
          if (rounds === 0) this.say('pub_door');
          else this.converse('maeve', this.talks.maeve, FACES.maeve, { asides: MAEVE_ASIDES });
          rounds += 1;
        },
      },
      { id: 'luther', kind: 'use', ...box(BUS_STOP.luther.x, 1.2, BUS_STOP.luther.z, 0.7, 1.6, 0.7), through: ['luther'], enabled: () => walking() && !this.driver.busy, use: () => this.converse('luther', this.talks.luther, FACES.luther, { contact: this.driver }) },
    );
    look('selectric', box(X.selectric.x, X.selectric.y + 0.18, X.selectric.z, 0.9, 0.45, 0.5), 'selectric');
    look('rexall_shelf', box(10.1, 1.5, X.wall - 0.3, 3.8, 1.4, 0.2), 'rexall_shelf', { through: ['rex_shelf_back'] });
    look('pipe_street', box(X.pipe[0], 1.5, X.pipe[1], 0.4, 1.8, 0.4), 'pipe_street');
    look('stockroom', box((X.stock[0] + X.stock[1]) / 2, 1.2, X.wall, 1, 2, 0.3), 'stockroom', { through: ['stockroom_door'], enabled: () => walking() && this.breakables.has('stockroom_door') });
    look('stock_boxes', box(11.75, 1.05, 14.4, 1.1, 0.4, 0.6), 'stockroom_box', { through: ['stock_boxes'] });
    look('rexall_window', box(6.1, 1.7, 7.95, 5, 1.8, 0.2), 'rexall_window');
    look('damp_lamp', box(30.05, 1.75, 7.95, 4, 1.9, 0.2), 'damp_lamp', { reach: 2.4 });
    look('bus17', box(BUS_STOP.bus.x, 1.4, BUS_STOP.bus.z, 9.8, 2, 2.44), 'bus17', { through: ['bus17'] });
    look('bus_stop', box(14.7, 1.75, BUS_STOP.shelter.z0 + 0.06, 0.8, 0.5, 0.2), 'bus_stop');
    look('liquor', box(-5, 1.35, 7.95, 1.4, 2.3, 0.2), 'liquor');
    look('payphone', box(PROPS.payphone.x, 1.55, PROPS.payphone.z + 0.1, 0.5, 0.7, 0.4), 'payphone', {
      through: ['payphone'],
      // If he let it ring, this is where he calls back.
      use: () => (this.game.phone.state === 'missed' ? this.game.phone.answer() : this.say('payphone')),
    });
    look('poster', box(PROPS.poster.x, PROPS.poster.y, -7.75, 0.8, 0.95, 0.4), 'poster');
  }

  #enterDumpster() {
    this.player.enterHide(DUMPSTER_SPOT);
    this.audio.playAt('dumpster_clang', [-1, 1.2, -14.3], { volume: 0.45 });
    this.game.emitNoise(NOISE.dumpster_clang, [-2.2, 1.2, -14.3]);
    if (!this.dumpsterVisited) this.say('dumpster_in');
    this.dumpsterVisited = true;
  }

  leaveHide() {
    this.player.leaveHide();
    this.audio.playAt('dumpster_clang', [-1, 1.2, -14.3], { volume: 0.3, rate: 1.15 });
    this.game.emitNoise(NOISE.dumpster_clang * 0.7, [-2.2, 1.2, -14.3]);
  }

  #openTrunk() {
    if (this.puzzle.weaponVersion >= 2) {
      this.say('trunk_done');
      return;
    }
    this.say('trunk');
    this.audio.play('cylinder_open', { volume: 0.5, rate: 0.6 });
    this.game.evolve('revolver', () => {
      this.handle(this.puzzle.evolve());
      // He got what he came down for. What it is for is still his to work out.
      this.say('trunk_after');
    }, 1.7);
  }

  onEvent(e) {
    const { audio, game } = this;
    const b = PROPS.breaker;
    const lock = [LOCK.x, LOCK.y, LOCK.z];
    switch (e) {
      case 'salt_pickup':
        audio.play('pickup', { volume: 0.5 });
        break;
      case 'hatch_frozen':
      case 'hatch_thawing':
        audio.playAt('latch_rattle', HATCH_NOISE_POS, { volume: 0.9, reverb: 0.6 });
        game.emitNoise(NOISE.latch_rattle, HATCH_NOISE_POS);
        break;
      case 'hatch_salted':
        audio.playAt('salt_pour', HATCH_NOISE_POS, { volume: 0.6 });
        break;
      case 'hatch_free':
        audio.playAt('ice_crack', HATCH_NOISE_POS, { volume: 1 });
        break;
      case 'hatch_open':
        this.world.setEnabled('bulkhead', false);
        audio.playAt('hatch_creak', HATCH_NOISE_POS, { volume: 0.8, reverb: 0.5 });
        game.emitNoise(NOISE.hatch_creak, HATCH_NOISE_POS);
        break;
      case 'breaker_on':
        audio.playAt('breaker_clunk', [b.x, b.y, b.z - 0.2], { volume: 1, reverb: 0.7 });
        audio.loopAt('mains_hum', [2.9, 1.4, -21], { volume: 0.3, ref: 1.2, rolloff: 1.9 });
        game.emitNoise(NOISE.breaker_clunk, [b.x, b.y, b.z - 0.3]);
        break;
      case 'padlock_ping_v1':
        audio.playAt('ricochet', lock, { volume: 0.7 });
        break;
      case 'padlock_broken':
        audio.playAt('lock_break', lock, { volume: 1, reverb: 0.6 });
        this.world.setEnabled('cage_gate', false);
        break;
      case 'evidence':
        audio.play('paper_flip', { volume: 0.6 });
        this.nudge = 6;
        break;
      default:
    }
  }

  onBreak(id) {
    if (id === 'stockroom_door') this.say('stockroom_open');
  }

  /** The phone, once, when he has been out in the open a while and nobody is after him. */
  #newJersey(dt) {
    const { phone } = this.game;
    if (phone.state !== 'idle' || this.driver.busy) return;
    const { x, z, y } = this.player.pos;
    if (y > -1 && z > -8 && z < 8 && Math.abs(x) < 40) this.callIn = (this.callIn ?? CALL_AFTER) - dt;
    if (!(this.callIn <= 0)) return;
    this.say('phone_ring');
    phone.ring(PHONE_CALL, {
      ring: () => this.game.emitNoise(NOISE.phone, this.player.eyePosition()),
      missed: () => this.say('phone_missed'),
      cut: () => this.say('phone_busy'),
    });
  }

  onShot(eye, dir, reach) {
    const lock = box(LOCK.x, LOCK.y + 0.03, LOCK.z, 0.3, 0.36, 0.2);
    if (this.puzzle.cage !== 'locked' || rayBox(eye, dir, lock.min, lock.max) >= reach) return false;
    // Two barrels have never met a padlock they had to discuss it with.
    this.handle(this.puzzle.shootPadlock(this.game.slot === 3 ? 2 : undefined));
    return true;
  }

  aimingAtCivilian(eye, dir) {
    const c = this.customer.bounds;
    return super.aimingAtCivilian(eye, dir) || (Boolean(c) && rayBox(eye, dir, c.min, c.max) < (this.world.raycast(eye, dir, 40)?.distance ?? 40));
  }

  notes() {
    const carrying = [];
    if (this.puzzle.hasSalt) carrying.push('forty pounds of rock salt');
    if (this.puzzle.hasFile) carrying.push('the deed');
    if (this.rexOpen) carrying.push("Harlan Cross's card");
    return { carrying, slip: this.puzzle.weaponVersion > 1 ? MILES_NOTE : JESS_NOTE };
  }

  simulate(dt, light) {
    if (this.player.pos.y < -2 && !this.puzzle.enteredCellar) {
      this.puzzle.enteredCellar = true;
      this.game.refreshNotepad();
    }
    this.#newJersey(dt);
    for (const who of ['luther', 'devin']) this.hail(who, this.talks[who], FACES[who]);
    if (!this.smelled && this.rexOpen && this.env.room?.id === 'rexall') {
      this.smelled = true;
      this.smellIn = 4.5;
    }
    if (this.smellIn > 0) {
      this.smellIn -= dt;
      if (this.smellIn <= 0) this.say('cross_smoke');
    }
    const events = this.puzzle.update(dt);
    if (events.length) this.handle(events);
    if (this.nudge > 0) {
      this.nudge -= dt;
      if (this.nudge <= 0) this.say('tunnel_file');
    }
    super.simulate(dt, light);
  }

  update(dt) {
    super.update(dt);
    const { puzzle, player } = this;
    this.rexSwing = ease(this.rexSwing ?? 0, this.rexOpen ? 1 : 0, dt, 4);
    this.rexDoor.rotation.y = 1.9 * this.rexSwing;
    // Cloves. It hangs around the doorway long after he has gone.
    this.smoke -= dt;
    if (this.smoke <= 0 && Math.hypot(player.pos.x - 11, player.pos.z - 8) < 16) {
      this.smoke = 0.9;
      this.puff([10.7 + Math.random() * 0.6, 1.5, 7.7 + (this.rexOpen ? Math.random() * 1.6 : 0)], { color: 0xc9a08c, size: 1.1, life: 2.8, rise: 0.22, opacity: 0.16 });
    }
    this.customer.update(dt, player.pos, this.audio);

    // The lid props open around Howard's head and drops when he does.
    this.lidAngle = ease(this.lidAngle, player.hiding ? (player.crouched ? 0.24 : 1.25) : 0.55, dt, 7);
    this.lid.rotation.z = -this.lidAngle;

    this.hatchOpen = ease(this.hatchOpen, puzzle.latch === 'open' ? 1 : 0, dt, 2.2);
    for (const { pivot, s } of this.doors) pivot.rotation.z = -s * 2.55 * this.hatchOpen;
    this.latch.visible = this.hatchOpen < 0.02;
    const left = 1 - puzzle.thaw;
    this.ice.visible = puzzle.thaw < 1 && puzzle.latch !== 'open';
    this.ice.scale.set(0.45 + 0.55 * left, Math.max(0.05, left), 0.45 + 0.55 * left);
    this.saltGrains.visible = Boolean(puzzle.saltUsed) && this.ice.visible;
    this.saltBag.visible = !puzzle.hasSalt && !puzzle.saltUsed;

    const on = puzzle.breakerOn;
    this.leverAngle = ease(this.leverAngle, on ? 2.5 : 0, dt, 14);
    this.lever.rotation.x = this.leverAngle;
    this.pilot.color.setHex(on ? 0x4dff6a : 0x3a0d0a);
    this.heatTape.color.setHex(on ? 0xb8401c : 0x1a1414);
    this.flood.power = on ? (Math.sin(this.time * 60) > 0.96 ? 0.75 : 1) : 0;

    this.trunkOpen = ease(this.trunkOpen, puzzle.weaponVersion > 1 ? 1 : 0, dt, 4);
    this.trunkLid.rotation.x = 1.75 * this.trunkOpen;
    const broken = puzzle.cage === 'broken';
    this.gateOpen = ease(this.gateOpen, broken ? 1 : 0, dt, 2.4);
    this.cageDoor.rotation.y = -1.75 * this.gateOpen;
    if (broken && this.lockFall < 1) {
      this.lockFall = Math.min(1, this.lockFall + dt * 2.4);
      this.padlock.position.y = LOCK.y - 1.08 * this.lockFall ** 2;
      this.padlock.position.z = LOCK.z - this.lockFall * 0.5;
      this.padlock.rotation.set(this.lockFall * 7, 0, this.lockFall * 4.5);
    }
    this.file.visible = !puzzle.hasFile;
  }
}
