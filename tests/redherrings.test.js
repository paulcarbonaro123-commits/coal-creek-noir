// v0.5: the snow on the title, the tape in the closet, the cook under the red sign, and three people who look guilty.
import test from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import * as D from '../src/data/dialogue.js';
import { DEVIN, DRUM } from '../data/map.js';
import { FOOTAGE } from '../src/data/vhsTapes.js';
import { CLUES, STAGE_ORDER, SUSPECTS } from '../src/data/suspects.js';
import { VOICE_PRESETS } from '../src/data/voices.js';
import { soundNames } from '../src/audio/synth.js';
import { DIALOGUE } from '../src/data/dialogueRegistry.js';
import { COLD_OPEN, ColdOpen, ColdOpenView, coldOpenPhase, SNOW_LAYERS, SnowField } from '../src/ui/coldOpen.js';
import { captionSeconds, counter, footageAt, VhsPlayer } from '../src/ui/vhsPlayer.js';
import { SuspectBoard } from '../src/world/suspects.js';
import { Bot, fakePage, route } from './harness.js';

const vault = (path) => readFileSync(fileURLToPath(new URL(`../vault/${path}`, import.meta.url)), 'utf8').replace(/\r\n/g, '\n');
/** Every line of a script in a note, in order: > **Name.** "What they say." */
const script = (path) => [...vault(path).matchAll(/^> \*\*(\w+)\.\*\* "(.+)"$/gm)].map(([, who, text]) => [who.toLowerCase(), text]);
const spoken = (lines) => lines.map(({ who, text }) => [D.VOICES[who].name.toLowerCase(), text]);

// ---------------------------------------------------------------- the title ----

test('the title opens black, then snow, then the lamp and the menu', () => {
  assert.equal(coldOpenPhase(0), 'black');
  const c = new ColdOpen();
  const seen = [];
  for (let t = 0; t < 5.2; t += 1 / 60) {
    if (seen.at(-1) !== c.phase) seen.push(c.phase);
    if (c.time < COLD_OPEN.black) assert.equal(c.snow, 0, 'nothing falls in the black');
    if (c.time < COLD_OPEN.title) assert.equal(c.title, 0, 'no menu before the snow has built');
    c.update(1 / 60);
  }
  assert.deepEqual(seen, ['black', 'snow', 'title']);
  assert.ok(Math.abs(COLD_OPEN.black - 1) < 0.01 && Math.abs(COLD_OPEN.title - 3.2) < 0.01);
  assert.equal(c.snow, 1);
  assert.equal(c.title, 1);
});

test('a slow level load stretches the black, never the snow; a key skips all of it', () => {
  const slow = new ColdOpen();
  slow.update(9);
  assert.equal(slow.time, COLD_OPEN.black);
  assert.equal(slow.skip(), true);
  assert.equal(slow.phase, 'title');
  assert.equal(slow.skip(), false, 'and a second key does nothing');
  slow.update(COLD_OPEN.skipFade);
  assert.equal(slow.title, 1, 'a skip fades up quicker');
});

test('snow falls in layers: the near flakes are bigger, faster and fewer, and they all drift', () => {
  assert.ok(SNOW_LAYERS.length >= 3);
  for (let i = 1; i < SNOW_LAYERS.length; i++) {
    const [far, near] = [SNOW_LAYERS[i - 1], SNOW_LAYERS[i]];
    assert.ok(near.size[0] > far.size[1] && near.fall > far.fall && near.wind > far.wind && near.count < far.count);
  }
  const field = new SnowField();
  const before = field.flakes.map(({ x, y }) => [x, y]);
  for (let i = 0; i < 30; i++) field.update(1 / 30);
  assert.ok(field.flakes.every(({ x, y }, i) => x !== before[i][0] && y !== before[i][1]));
  assert.ok(field.wind > 0, 'it leans one way');
  assert.doesNotThrow(() => new ColdOpenView(fakePage().getElementById('coldopen')).draw(new ColdOpen(), 0.1), 'and a page with no canvas still starts');
});

// ----------------------------------------------------------------- the tape ----

/** A page whose canvases take any drawing call, and a sound engine that writes down what it was asked for. */
function screeningRoom() {
  const calls = { draws: 0 };
  const context = () => new Proxy({}, {
    get: (at, key) => at[key] ?? ((...args) => {
      if (key === 'drawImage') calls.draws += 1;
      if (key === 'createImageData') return { data: new Uint8ClampedArray(args[0] * args[1] * 4) };
      return /^create/.test(key) ? { addColorStop() {} } : undefined;
    }),
    set: (at, key, value) => ((at[key] = value), true),
  });
  const doc = fakePage();
  const giveCanvas = (el) => Object.assign(el, { getContext: context });
  giveCanvas(doc.getElementById('vhs-screen'));
  const make = doc.createElement;
  doc.createElement = (tag) => giveCanvas(make(tag));
  const played = [];
  const live = new Set();
  const said = [];
  const audio = {
    play: (name, { loop = false } = {}) => {
      const handle = { name, stop: () => live.delete(handle) };
      played.push(name);
      if (loop) live.add(handle);
      return handle;
    },
    voice: { speaking: false, say: (text, o) => said.push([o.speaker, text, o.volume]), stop: () => said.push('stop') },
  };
  return { doc, audio, played, live, said, calls, player: new VhsPlayer(doc, audio) };
}

test('the tape plays: picture, clock, her lines and the cutlery, and then it ends by itself', () => {
  const r = screeningRoom();
  let done = 0;
  r.player.start(FOOTAGE.v01, () => (done += 1));
  assert.ok(r.doc.getElementById('vhs').classList.contains('on'));
  assert.equal(r.doc.getElementById('skip').textContent, '[SPACE] Skip Cutscene');
  assert.ok(r.calls.draws > 0, 'a picture on the first frame');
  assert.equal(r.live.size, 1, 'the machine hums');
  const captions = new Set();
  for (let t = 0; t < FOOTAGE.v01.seconds + 1 && !done; t += 1 / 30) {
    r.player.update(1 / 30);
    captions.add(r.doc.getElementById('vhs-caption').textContent);
  }
  assert.equal(done, 1);
  assert.deepEqual(r.said.filter((s) => s !== 'stop').map(([who, text]) => [who, text]), FOOTAGE.v01.lines.map(({ text }) => ['evelyn', text]));
  for (const { text } of FOOTAGE.v01.lines) assert.ok(captions.has(text), text);
  for (const { name } of FOOTAGE.v01.sounds) assert.ok(r.played.includes(name), name);
  assert.equal(r.live.size, 0, 'nothing left running');
  assert.equal(r.doc.getElementById('vhs').classList.contains('on'), false);
});

test('stopping the tape halfway leaves no sound, no caption and no overlay, and only counts once', () => {
  const r = screeningRoom();
  let done = 0;
  r.player.start(FOOTAGE.v01, () => (done += 1));
  for (let i = 0; i < 120; i++) r.player.update(1 / 30);
  r.player.close();
  r.player.close();
  r.player.update(5);
  assert.equal(done, 1);
  assert.equal(r.live.size, 0);
  assert.equal(r.said.at(-1), 'stop');
  assert.equal(r.doc.getElementById('vhs-caption').textContent, '');
  assert.equal(r.doc.getElementById('skip').classList.contains('on'), false);
  r.player.start(FOOTAGE.v01, () => (done += 1)); // and it rewinds
  assert.equal(r.player.time, 0);
  r.player.close();
  assert.equal(done, 2);
});

test("the tape is wrong in the ways the vault says, and the clock in the corner never moves", () => {
  const f = FOOTAGE.v01;
  assert.equal(f.osd, 'DEC 25 2022  06:47 PM');
  assert.notEqual(counter(5), counter(65), 'the machine counts');
  for (let t = 0; t < f.seconds; t += 0.25) {
    const { view: [x, y, w, h] } = footageAt(f, t);
    assert.ok(x >= 0 && y >= 0 && x + w <= 960.01 && y + h <= 720.01, `the camera stays in the room at ${t}`);
    assert.ok(Math.abs(w / h - 4 / 3) < 0.001, '4:3');
  }
  assert.equal(footageAt(f, f.chair - 1).pulled, false);
  assert.equal(footageAt(f, f.chair + 1).pulled, true, 'a chair is out');
  assert.ok(footageAt(f, f.chair).glitch > 0.3, 'and nobody sees it move');
  assert.ok(f.empty[1] - f.empty[0] < 1 && footageAt(f, (f.empty[0] + f.empty[1]) / 2).empty);
  const gaps = f.lines.slice(1).map((l, i) => l.at - f.lines[i].at - captionSeconds(f.lines[i].text));
  assert.ok(gaps.filter((g) => g > 6).length >= 2, 'long silences');
  assert.ok(f.volume <= 0.6, 'a little too quiet');
  for (const { name } of f.sounds) assert.ok(soundNames().includes(name), name);
  for (const name of ['vcr_load', 'vcr_hum', 'vcr_eject', 'stamp', 'pencil']) assert.ok(soundNames().includes(name), name);
});

test('her words are the ones in the vault, and they have ids for a recording', () => {
  const lines = [...vault('04_Social_Scrapbook/Tape_V01_Evelyn_Douglas_Christmas_Dinner.md').matchAll(/^> "(.+)"$/gm)].map(([, t]) => t);
  assert.deepEqual(FOOTAGE.v01.lines.map((l) => l.text), lines);
  const registered = DIALOGUE.filter((l) => l.speaker === 'evelyn');
  assert.deepEqual(registered.map((l) => l.text), lines);
  assert.ok(registered.every((l) => l.voicePreset === 'evelyn_cheer_female' && l.gender === 'female'));
});

// ---------------------------------------------------------------- the words ----

test('Devin, Hutch, Mercer and Walt say what the vault says they say', () => {
  // The conversation as a polite man has it: thank him, then send him in out of the cold.
  assert.deepEqual(route('devin', [1, 1]), script('04_Social_Scrapbook/Encounter_Devin_Outside_Damp_Lamp.md'));
  assert.deepEqual(spoken(D.HUTCH_DOOR), script('05_Red_Herrings/Travis Hutch Hutchins.md'));
  assert.deepEqual(spoken(D.MERCER_CONFRONT), script('05_Red_Herrings/Red_Herring_Julian_Mercer.md').map(([who, t]) => [who, t]));
  assert.deepEqual(spoken([...D.WALT_GREETING, ...D.WALT_CONFRONT]), script('05_Red_Herrings/Red_Herring_Walt_Kowalczyk.md'));
});

test('Devin is in the registry as a man with a bright voice, and Howard answers in his own', () => {
  const scene = DIALOGUE.filter((l) => l.lineId.startsWith('talk.devin.'));
  assert.ok(scene.length >= 10);
  for (const l of scene) {
    assert.equal(l.gender, 'male');
    assert.equal(l.voicePreset, l.speaker === 'devin' ? 'devin_bright_male' : 'howard_suave_baritone');
  }
  for (const [who, preset] of [['hutch', 'hutch_cracked_male'], ['kowalczyk', 'walt_steam_male']]) {
    assert.ok(DIALOGUE.some((l) => l.speaker === who && l.voicePreset === preset), who);
    assert.equal(VOICE_PRESETS[preset].gender, 'male');
  }
});

// ---------------------------------------------------------------- the board ----

test('a suspect goes active, cleared, new lead, in that order and never back', () => {
  for (const suspect of Object.keys(SUSPECTS)) {
    const ids = Object.keys(CLUES).filter((id) => CLUES[id].suspect === suspect);
    const one = (to) => ids.find((id) => CLUES[id].to === to);
    const b = new SuspectBoard();
    assert.equal(b.stage(suspect), null);
    assert.deepEqual(b.rows(), []);
    for (const [i, to] of STAGE_ORDER.entries()) {
      assert.deepEqual(b.add(one(to)), { suspect, from: STAGE_ORDER[i - 1] ?? null, to });
      assert.equal(b.add(one(to)), null, 'once is enough');
    }
    for (const id of ids) b.add(id);
    assert.equal(b.stage(suspect), 'lead', 'finding more to dislike does not make him guilty again');
    assert.deepEqual(new SuspectBoard(b.found).rows(), b.rows(), 'the clues are all there is to save');
  }
});

test('paper before the talk is only another reason to look at him', () => {
  const b = new SuspectBoard(['walt_log']);
  assert.equal(b.stage('walt'), 'active');
  b.add('walt_talk');
  assert.equal(b.stage('walt'), 'lead');
  assert.throws(() => b.add('nobody'), /Unknown clue/);
  assert.deepEqual(new SuspectBoard(['nobody', 'walt_cot', 'walt_cot']).found, ['walt_cot']);
});

// ----------------------------------------------------------------- in play ----

const at = (b, x, z) => b.game.player.place({ x, y: b.level.world.support(x, z, 0.5).y, z, yaw: 0 });
/** What is written on the page that is up, or on the case page if the notepad is in his coat. */
const page = (b) => {
  const shut = !b.game.notepad.open;
  if (shut) b.game.toggleNotepad();
  b.game.refreshNotepad();
  const { text } = b.doc.getElementById('notepad');
  if (shut) b.game.toggleNotepad();
  return text;
};

test('Devin, on foot: a compliment, an answer, and two names on the board', () => {
  const b = new Bot('street');
  at(b, 35.2, 4.2);
  b.walk(35.3, 5.6);
  b.use('devin');
  b.hear();
  b.answer(1);
  b.answer(1);
  b.wait(0.5);
  assert.equal(b.game.board.stage('harlan'), 'active');
  assert.equal(b.game.board.stage('hutch'), 'active');
  b.use('devin');
  assert.equal(b.level.devin.busy, true, 'and he will still talk');
  b.press('KeyK');
  assert.equal(b.game.notepad.page, 'suspects');
  for (const text of ['ACTIVE SUSPECT', 'CLEARED / RED HERRING', 'NEW LEAD', 'Hutch', 'Harlan Cross', 'Devin has good eyes']) assert.ok(page(b).includes(text), text);
  b.press('KeyK');
  at(b, DRUM.x, DRUM.z + 1.3);
  b.use('trash_drum');
  assert.ok(b.game.board.has('hutch_drum'));
  assert.ok(DEVIN.z < 8, 'outside, under the sign');
  assert.deepEqual(b.game.carried.clues, b.game.board.found, 'and it all goes with him');
});

test('the school, on foot: three of them look guilty, and then they do not', () => {
  const b = new Bot('depot');
  const { board, player } = b.game;
  b.level.guards.forEach(({ brain }) => brain.takeHit(9));
  const { harlan, mercer, herrings } = b.level;
  at(b, 20.9, -7.5);
  b.path([[20.9, -3.9], [21.2, -0.2]]);
  b.until('Harlan to go', () => harlan.state === 'gone', 60);
  assert.equal(board.stage('harlan'), 'cleared');
  b.until('Mercer to finish', () => mercer.briefed && !mercer.busy, 90);

  // One: Hutch. The doors are only doors until there is a reason to knock.
  b.walk(19.4, 0.1);
  b.use('hutch_locker');
  assert.equal(board.stage('hutch'), 'active');
  b.wait(6);
  assert.ok(b.log.some((l) => /Sneakers/.test(l)));
  b.path([[21.2, 0.4], [22.9, 1], [23.2, 2.5]]);
  b.use('gym_voice');
  b.until('Hutch to finish', () => !herrings.hutch.busy, 90);
  assert.equal(board.stage('hutch'), 'cleared');
  assert.equal(board.stage('mercer'), 'active', 'he points at the next one');
  b.use('hutch_slip');
  assert.equal(board.stage('hutch'), 'lead');

  // Two: Mercer. The key is in a film can, and the door is shut until then.
  b.path([[22.4, 3.2], [21.5, 3.5], [21.4, 5.4]]);
  b.use('darkroom_door');
  assert.equal(herrings.open, false);
  b.use('film_can');
  b.use('darkroom_door');
  assert.equal(herrings.open, true);
  b.path([[20.9, 5.45], [19.2, 5.7]]);
  b.use('enlarger');
  assert.equal(board.has('mercer_print'), false, 'a back is only a back');
  b.use('school_pictures');
  b.use('tunnel_prints');
  assert.equal(board.stage('mercer'), 'active');
  b.path([[20.9, 5.45], [21.5, 4.6], [21.5, 3.5], [22.4, 2.4]]);
  b.use('mercer');
  b.until('Mercer to explain', () => !mercer.busy, 90);
  assert.equal(board.stage('mercer'), 'cleared');
  b.path([[21.5, 3.5], [21.4, 5.4], [20.9, 5.45], [19.2, 5.7]]);
  b.use('enlarger');
  assert.equal(board.stage('mercer'), 'lead');

  // Three: Walt, who has nothing to hide except all of it.
  b.path([[20.9, 5.45], [21.5, 4.6], [21.5, 3.5], [22.8, 1.2], [25.4, 1.2], [28.3, 0.4]]);
  b.until('him to say the room is closed', () => herrings.walt.briefed && !herrings.walt.busy, 30);
  b.use('kowalczyk');
  b.until('him to say it again', () => !herrings.walt.busy, 30);
  assert.equal(board.stage('walt'), null, 'Howard has nothing to ask him yet');
  b.use('walt_jars');
  b.walk(28.4, -1.7);
  b.use('walt_cot');
  assert.equal(board.stage('walt'), 'active');
  b.path([[28.3, 0.4], [28.6, 1.9]]);
  b.use('walt_still');
  b.walk(29.3, 2.9);
  b.use('walt_log');
  assert.equal(board.stage('walt'), 'active', 'and the chart means nothing without him');
  b.walk(28.3, 0.5);
  b.use('kowalczyk');
  b.until('Walt to finish', () => !herrings.walt.busy, 90);
  assert.equal(board.stage('walt'), 'cleared');
  b.path([[28.6, 1.9], [29.3, 2.9]]);
  b.use('walt_log');
  assert.equal(board.stage('walt'), 'lead');
  b.press('KeyK');
  assert.match(page(b), /Mayor's tow-yard/);
  assert.equal(player.mode, 'walk');
});

test('the AV cart: the set takes over, Space or Esc gives the room back, and B plays it again', () => {
  const b = new Bot('depot');
  b.level.guards.forEach(({ brain }) => brain.takeHit(9));
  at(b, 21.5, 5.4);
  b.press('KeyB');
  assert.equal(b.game.mode, 'play', 'nothing to replay yet');
  assert.doesNotMatch(page(b), /Replay Found Footage/);
  b.use('vhs');
  assert.equal(b.game.mode, 'footage');
  assert.equal(b.game.vhs.running, true);
  const stood = { ...b.pos };
  b.input.down.add('KeyW');
  b.wait(2);
  b.input.down.clear();
  assert.deepEqual({ ...b.pos }, stood, 'he is watching, not walking');
  b.press('Escape');
  assert.equal(b.game.mode, 'play');
  assert.equal(b.game.vhs.running, false);
  assert.deepEqual(b.game.gear.footage, ['v01']);
  assert.ok(b.log.some((l) => /alone in that house/.test(l)));
  assert.match(page(b), /\[Replay Found Footage\]/);
  b.press('KeyB');
  assert.equal(b.game.mode, 'footage');
  b.press('Space');
  assert.equal(b.game.mode, 'play');
  assert.deepEqual(b.game.gear.footage, ['v01'], 'one tape, however often he watches it');
  b.press('KeyB');
  b.until('the tape to run out', () => b.game.mode === 'play', 90);
  b.press('KeyB');
  b.game.loadLevel('towyard', b.game.carried);
  assert.equal(b.game.vhs.running, false, 'a new level finds the set switched off');
  assert.deepEqual(b.game.gear.footage, ['v01'], 'and the tape still in his coat');
});

test("the tow-yard: his tires, and a second client", () => {
  const b = new Bot('towyard', { carried: { clues: ['harlan_devin', 'harlan_school'] } });
  assert.equal(b.game.board.stage('harlan'), 'cleared');
  const item = b.level.items.find((i) => i.id === 'coupe_tracks');
  item.use();
  assert.equal(b.game.board.stage('harlan'), 'lead');
});
