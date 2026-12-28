// The opening scene, conversations with choices, and what people remember afterward.
import test from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { BUS_STOP, DEVIN, PUB } from '../data/map.js';
import { PROLOGUE_CARD, PROLOGUE_CAST, PROLOGUE_SHOTS } from '../data/prologue.js';
import * as D from '../src/data/dialogue.js';
import { DIALOGUE } from '../src/data/dialogueRegistry.js';
import { CLUES } from '../src/data/suspects.js';
import { CALLBACKS, callbacksFor, GIFTS, MEMORIES, talkLines, TALKS } from '../src/data/talks.js';
import { CAST_VOICES } from '../src/data/voices.js';
import { Settings } from '../src/engine/settings.js';
import { LEAVE_PROMPT } from '../src/ui/talk.js';
import { reachable, Talk } from '../src/world/talk.js';
import { Bot, fakeStorage, makeGame, route } from './harness.js';

const vault = (path) => readFileSync(fileURLToPath(new URL(`../vault/${path}`, import.meta.url)), 'utf8').replace(/\r\n/g, '\n');
const sentences = (s) => s.replace(/\b(St|Mr|Mrs|Det|No)\./g, '$1').replace(/\.\.\./g, '').split(/[.!?]+['"]?(?=\s|$)/).filter((k) => /\w/.test(k)).length;
const NAMES = Object.keys(TALKS);
const at = (b, x, z) => b.game.player.place({ x, y: b.level.world.support(x, z, 0.5).y, z, yaw: 0 });

// ------------------------------------------------------------- the trees ----

test('every conversation hangs together, and every one of them can be finished', () => {
  for (const name of NAMES) {
    const tree = TALKS[name];
    assert.ok(tree.beats[tree.start], `${name} starts somewhere`);
    assert.ok(D.VOICES[tree.who] && tree.left, `${name}: a voice, and something to say to his back`);
    assert.deepEqual(Object.keys(tree.beats).filter((b) => !reachable(tree).has(b)), [], `${name}: beats nobody can get to`);
    for (const [id, beat] of Object.entries(tree.beats)) {
      for (const to of [beat.next, beat.then, ...(beat.replies ?? []).map((r) => r.to)]) assert.ok(to === undefined || tree.beats[to], `${name}.${id} leads to ${to}`);
      if (beat.replies) assert.ok(beat.replies.length >= 2 && beat.replies.length <= 4, `${name}.${id} offers ${beat.replies.length}`);
      assert.ok(beat.say?.length || beat.replies?.length, `${name}.${id} is empty`);
      for (const part of [beat, ...(beat.replies ?? [])]) {
        if (part.keep) assert.equal(MEMORIES[part.keep]?.who, tree.who, `${name}.${id} keeps ${part.keep}`);
        if (part.gives) assert.ok(D.HOWARD[GIFTS[part.gives]?.thought], `${name}.${id} gives ${part.gives}`);
        for (const clue of part.clues ?? []) assert.ok(CLUES[clue], clue);
      }
    }
    // Always the first thing on the card gets to the end of it. Always the last may not (Devin can wait all night for a hello),
    // but every visit ends.
    for (const [pick, ends] of [[() => 0, true], [(n) => n - 1, name !== 'devin']]) {
      const talk = new Talk(tree);
      for (let visits = 0; visits < 4 && talk.begin(); visits++) {
        for (let steps = 0; talk.busy; steps++) {
          assert.ok(steps < 80, `${name} goes round in circles`);
          if (talk.phase === 'asking') talk.choose(pick(talk.options().length));
          else talk.next();
        }
      }
      if (ends) assert.equal(talk.done, true, `${name} never runs out`);
    }
  }
  for (const key of Object.keys(MEMORIES)) assert.ok(NAMES.some((n) => JSON.stringify(TALKS[n]).includes(`"keep":"${key}"`)), `nobody can earn ${key}`);
});

test('lines are short enough to say, and replies short enough to fit the card', () => {
  for (const name of NAMES) {
    for (const { id, text, reply } of talkLines(name)) {
      const [most, long] = reply ? [2, 90] : [3, 160];
      assert.ok(sentences(text) <= most && text.length <= long, `${id} (${sentences(text)} sentences, ${text.length}): ${text}`);
    }
  }
  for (const { text } of D.PROLOGUE) assert.ok(sentences(text) <= 3 && text.length <= 160, `(${text.length}) ${text}`);
  for (const { text } of CALLBACKS) assert.ok(sentences(text) <= 2 && text.length <= 125, text);
});

test('every line of it has a voice and a name for its recording', () => {
  const ids = new Map(DIALOGUE.map((l) => [l.lineId, l]));
  for (const name of NAMES) {
    for (const { id, who, text } of talkLines(name)) {
      assert.equal(ids.get(id)?.text, text, id);
      assert.equal(ids.get(id).voicePreset, CAST_VOICES[who], id);
    }
  }
  const scene = DIALOGUE.filter((l) => l.lineId.startsWith('prologue.'));
  assert.deepEqual(scene.map((l) => [l.speaker, l.text]), D.PROLOGUE.map((l) => [l.who, l.text]));
  assert.equal(DIALOGUE.filter((l) => l.lineId.startsWith('callback.')).length, CALLBACKS.length);
  assert.equal(new Set(DIALOGUE.map((l) => l.lineId)).size, DIALOGUE.length, 'no id twice');
});

test('the vault has the opening and the conversations, word for word', () => {
  const opening = [...vault('03_Cassettes_and_Episodes/Chapter_1_Opening.md').matchAll(/^> \*\*(\w+)(, over)?\.\*\* "(.+)"$/gm)].map(([, who, over, text]) => [who.toLowerCase(), Boolean(over), text]);
  assert.deepEqual(opening, D.PROLOGUE.map((l) => [l.who, Boolean(l.over), l.text]));
  const talks = vault('03_Cassettes_and_Episodes/Level_1_Conversations.md');
  for (const name of NAMES) for (const { id, text } of talkLines(name)) assert.ok(talks.includes(`"${text}"`), `${id}: ${text}`);
  for (const { text } of CALLBACKS) assert.ok(talks.includes(`"${text}"`), text);
});

// ---------------------------------------------------------- the machine ----

test('an answer is used up, a goodbye is not, and nobody is handed the same jar twice', () => {
  const got = [];
  const talk = new Talk(TALKS.maeve, { on: { keep: (f) => got.push(f), give: (w) => got.push(w) } });
  assert.equal(talk.begin(), true);
  assert.deepEqual(talk.line, { who: 'maeve', text: TALKS.maeve.beats.hello.say[0] });
  talk.next();
  talk.next();
  assert.equal(talk.phase, 'asking');
  assert.equal(talk.choose(0), true);
  assert.deepEqual(talk.line, { who: 'howard', text: 'Not since New Jersey.' }, 'he says what was on the card');
  talk.next();
  assert.deepEqual(got, ['maeve_fed', 'soup']);
  talk.next();
  talk.next();
  const hub = () => talk.options().map((o) => o.to);
  assert.deepEqual(hub(), ['seen', 'tab', 'pipe', 'night']);
  talk.choose(2);
  while (talk.phase === 'saying') talk.next();
  assert.deepEqual(hub(), ['seen', 'tab', 'night'], 'asked and answered');
  talk.choose(0);
  while (talk.phase === 'saying') talk.next();
  talk.choose(0);
  while (talk.phase === 'saying') talk.next();
  talk.choose(0);
  while (talk.phase === 'saying') talk.next();
  assert.deepEqual(hub(), ['night'], 'good night is always there');
  talk.choose(0);
  while (talk.phase === 'saying') talk.next();
  assert.equal(talk.done, true);
  assert.equal(talk.begin(), false, 'nothing left but asides');
  assert.deepEqual(got, ['maeve_fed', 'soup', 'maeve_tab']);
});

test('walking away in the middle of a question finds the same question waiting', () => {
  const ends = [];
  const talk = new Talk(TALKS.luther, { on: { end: (e) => ends.push(e.left) } });
  talk.begin();
  assert.equal(talk.leave(), TALKS.luther.left, 'in the middle of a sentence');
  assert.equal(talk.busy, false);
  talk.begin();
  assert.equal(talk.line.text, TALKS.luther.beats.hello.say[0], 'so he starts it again');
  talk.next();
  talk.next();
  assert.equal(talk.phase, 'asking');
  talk.choose(1);
  while (talk.phase === 'saying') talk.next();
  assert.equal(talk.beat, 'hannah');
  talk.leave();
  assert.equal(talk.done, false);
  talk.begin();
  assert.equal(talk.line.text, TALKS.luther.back);
  talk.next();
  assert.equal(talk.phase, 'asking');
  assert.equal(talk.beat, 'hannah', 'the question he walked away from');
  assert.deepEqual(ends, [true, true]);
  assert.equal(talk.leave() && talk.leave(), null, 'he can only leave once');
});

// -------------------------------------------------------------- in play ----

test('Luther: a hail, a card, an answer that costs something, and a promise in the notepad', () => {
  const b = new Bot('street');
  const { luther } = BUS_STOP;
  at(b, luther.x + 0.2, luther.z + 1.3);
  b.wait(0.3);
  assert.equal(b.game.hud.said.speech, TALKS.luther.hail, 'he calls out first');
  b.use('luther');
  assert.equal(b.game.mode, 'talk');
  assert.equal(b.doc.getElementById('replies').querySelector('span').textContent, LEAVE_PROMPT);
  const stood = { ...b.pos };
  b.input.down = new Set(['KeyW']);
  b.hear();
  b.input.down.clear();
  assert.deepEqual({ ...b.pos }, stood, 'he stands still for it');
  assert.equal(b.game.kept('luther_miles'), true);
  assert.deepEqual(b.doc.getElementById('replies').querySelector('ol').children.map((li) => li.textContent), TALKS.luther.beats.ask.replies.map((r) => r.text));
  b.game.health = 30;
  b.answer(2);
  assert.equal(b.level.talks.luther.beat, 'hannah');
  b.answer(1);
  assert.equal(b.game.kept('luther_daughter'), true);
  assert.equal(b.game.health, 95, 'coffee, and it was hot');
  b.answer(3);
  assert.equal(b.level.talks.luther.beat, 'hook');
  b.answer(1);
  assert.equal(b.game.mode, 'play', 'and then he is back on the street');
  assert.equal(b.game.camera.fov < 74, true);
  b.wait(1.5);
  assert.equal(b.game.camera.fov, 74, 'with his own eyes');
  assert.ok(b.log.includes(D.HOWARD.gift_thermos));
  for (const carry of ['four miles nobody drove', 'a promise about a brass hook']) assert.ok(b.game.notes().carrying.includes(carry), carry);
  assert.deepEqual(b.game.carried.said, ['luther_miles', 'luther_daughter', 'luther_hook']);
  b.use('luther');
  assert.equal(b.game.mode, 'play', 'after that he only has asides');
  assert.equal(b.level.driver.busy, true);
});

test('Space walks away from anybody, and they say so', () => {
  const b = new Bot('street');
  const { luther } = BUS_STOP;
  at(b, luther.x + 0.2, luther.z + 1.3);
  b.use('luther');
  b.hear();
  b.press('Space');
  assert.equal(b.game.mode, 'play');
  assert.equal(b.game.hud.said.speech, TALKS.luther.left);
  assert.equal(b.doc.getElementById('replies').classList.contains('on'), false);
  b.wait(0.5);
  b.use('luther');
  assert.equal(b.game.hud.said.speech, TALKS.luther.back);
  b.hear();
  assert.equal(b.game.talkView.asking, true);
  b.press('Space');
});

test('Devin tells a polite man two things and a busy man one, and takes an apology', () => {
  const kind = new Bot('street');
  at(kind, DEVIN.x, 6.2);
  kind.use('devin');
  kind.hear();
  kind.answer(1);
  assert.equal(kind.game.board.stage('harlan'), 'active');
  assert.equal(kind.game.board.stage('hutch'), 'active');
  kind.answer(2);
  assert.equal(kind.game.mode, 'play');
  assert.deepEqual(kind.game.carried.said, ['devin_kind', 'devin_watching']);

  const busy = new Bot('street');
  at(busy, DEVIN.x, 6.2);
  busy.use('devin');
  busy.hear();
  busy.answer(2);
  assert.equal(busy.game.mode, 'play');
  assert.equal(busy.game.board.stage('harlan'), 'active');
  assert.equal(busy.game.board.stage('hutch'), null, 'he keeps the other one');
  busy.use('devin');
  busy.hear();
  busy.answer(1);
  assert.equal(busy.game.board.stage('hutch'), 'active');
  assert.equal(busy.game.kept('devin_kind'), true);
});

test('Maeve, through the door: the handle first, then soup through the letter slot', () => {
  const b = new Bot('street');
  at(b, PUB.door, 6.9);
  b.use('pub_door');
  assert.equal(b.game.mode, 'play');
  assert.ok(b.log.includes(D.HOWARD.pub_door));
  b.use('pub_door');
  assert.equal(b.game.mode, 'talk');
  b.hear();
  b.game.health = 20;
  b.answer(1);
  assert.equal(b.game.health, 85);
  b.answer(2);
  b.answer(1);
  assert.equal(b.game.kept('maeve_tab'), true);
  b.press('Space');
  assert.equal(b.game.hud.said.speech, TALKS.maeve.left);
});

test('nobody stops for a chat with a man chasing him', () => {
  const b = new Bot('street');
  at(b, BUS_STOP.luther.x + 0.2, BUS_STOP.luther.z + 1.3);
  b.level.guards[0].brain.state = 'chase';
  b.level.converse('luther', b.level.talks.luther, [0, 0, 0]);
  assert.equal(b.game.mode, 'play');
  assert.ok(b.log.includes(D.HOWARD.talk_busy));
});

test('what he said on Coal Street has got to the depot and the tow-yard before him', () => {
  const kept = (...flags) => (f) => flags.includes(f);
  assert.deepEqual(callbacksFor('depot', 'jess', kept()), []);
  assert.equal(callbacksFor('depot', 'jess', kept('maeve_tab', 'devin_kind')).length, 2);
  const depot = new Bot('depot', { carried: { said: ['maeve_tab'] } });
  assert.equal(depot.level.jess.asides[0], CALLBACKS.find((c) => c.if === 'maeve_tab').text);
  assert.equal(new Bot('depot').level.jess.asides[0], D.JESS_ASIDES[0]);

  for (const promised of [true, false]) {
    const yard = new Bot('towyard', { carried: { said: promised ? ['luther_hook'] : [] } });
    const camera = yard.level.items.find((i) => i.id === 'dashcam');
    camera.use();
    camera.use();
    assert.ok(yard.log.includes(promised ? D.HOWARD.dashcam_hook : D.HOWARD.dashcam_done));
    assert.equal(yard.game.notes().carrying.includes("Luther's brass hook"), promised);
    assert.equal(yard.level.miles.asides[0] === D.MILES_ASIDES[0], !promised);
  }
  const carried = new Bot('street');
  carried.game.keep('devin_kind');
  carried.game.jumpTo('depot');
  assert.deepEqual(carried.game.carried.said, ['devin_kind'], 'it survives a change of level');
  assert.throws(() => carried.game.keep('made_up'), /Unknown memory/);
});

// ----------------------------------------------------------- the opening ----

const lights = (scene) => {
  let n = 0;
  scene.traverse((o) => { if (o.isLight) n += 1; });
  return n;
};

test('the opening scene knows where everybody stands for every line', () => {
  for (const { shot, who, over, text } of D.PROLOGUE) {
    assert.ok(PROLOGUE_SHOTS[shot], shot);
    if (over) assert.equal(who, 'howard', 'only Howard talks over the picture');
    else assert.ok(PROLOGUE_CAST[PROLOGUE_SHOTS[shot].cast][who], `${who} is not in the shot for: ${text}`);
  }
  for (const [id, s] of Object.entries(PROLOGUE_SHOTS)) {
    assert.ok(PROLOGUE_CAST[s.cast], id);
    assert.ok(D.PROLOGUE.some((l) => l.shot === id), `${id} is never used`);
    for (const p of [s.from, s.to ?? s.from, s.look, s.lookTo ?? s.look]) assert.ok(p.length === 3 && p.every(Number.isFinite), id);
  }
  assert.equal(PROLOGUE_CARD.length, 3);
  for (const who of ['howard', 'jess', 'miles']) assert.ok(D.PROLOGUE.some((l) => l.who === who && !l.over), `${who} never speaks`);
});

test('nobody skips the opening the first time, and it leaves him on the street as if it had never been', () => {
  const storage = fakeStorage();
  const { game, input, doc } = makeGame({ settings: new Settings(storage, { graphics: 'low' }) });
  const plain = makeGame();
  plain.game.begin();
  game.begin({ prologue: true });
  assert.equal(game.mode, 'prologue');
  const before = lights(game.level.scene);
  const tick = (key) => {
    if (key) input.hits.add(key);
    game.tick(1 / 30);
    input.endFrame();
  };
  tick();
  assert.equal(doc.getElementById('skip').classList.contains('on'), false, 'no prompt, because there is nothing to press');
  assert.equal(doc.getElementById('letterbox').classList.contains('on'), true);
  for (const key of ['Space', 'Enter', 'KeyE', 'Mouse0']) tick(key);
  assert.equal(game.mode, 'prologue');
  assert.equal(game.level.troupe.jess.root.visible, true);
  let seconds = 0;
  const said = new Set();
  while (game.mode === 'prologue') {
    tick();
    said.add(game.hud.said.speech).add(game.hud.said.thought);
    seconds += 1 / 30;
    assert.ok(seconds < 300, 'it ends by itself');
  }
  assert.ok(seconds > 100 && seconds < 190, `${seconds.toFixed(0)} seconds`);
  for (const { text } of D.PROLOGUE) assert.ok(said.has(text), text);
  assert.equal(game.mode, 'play');
  assert.equal(lights(game.level.scene), before, 'no light added or dropped');
  assert.equal(game.camera.fov, 74);
  for (const rig of Object.values(game.level.troupe)) assert.equal(rig.root.visible, false);
  assert.equal(doc.getElementById('letterbox').classList.contains('on'), false);
  assert.deepEqual({ ...game.player.pos }, { ...plain.game.player.pos });
  assert.deepEqual([game.gun.rounds, game.health, game.introduced, game.carried.said], [plain.game.gun.rounds, plain.game.health, true, []]);
  assert.equal(JSON.parse(storage.data['coal-street.settings']).seenPrologue, true);

  // The second time it is a cutscene like any other.
  const again = makeGame({ settings: new Settings(storage, { graphics: 'low' }) });
  again.game.begin({ prologue: true });
  assert.equal(again.doc.getElementById('skip').classList.contains('on'), true);
  again.input.hits.add('Space');
  again.game.tick(1 / 30);
  assert.equal(again.game.mode, 'play');
  assert.equal(again.game.hud.said.thought, D.HOWARD.start);
});

test('only the first walk onto Coal Street gets the opening', () => {
  const jumped = makeGame();
  jumped.game.jumpTo('street');
  jumped.game.begin();
  assert.equal(jumped.game.mode, 'play', 'not from the level list');
  const depot = makeGame();
  depot.game.loadLevel('depot');
  depot.game.begin({ prologue: true });
  assert.equal(depot.game.mode, 'play', 'and no other level has one');
  const { game } = makeGame();
  game.begin();
  game.begin({ prologue: true });
  assert.equal(game.mode, 'play', 'nor a street he is already standing on');
});
