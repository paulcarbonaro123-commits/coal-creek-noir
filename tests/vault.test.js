// The Obsidian vault: every note is there, every link lands, and the game reads the same tapes the notes do.
import test from 'node:test';
import assert from 'node:assert/strict';
import { readdirSync, readFileSync } from 'node:fs';
import { basename, join, relative } from 'node:path';
import { fileURLToPath } from 'node:url';
import * as D from '../src/data/dialogue.js';
import { LEVELS } from '../data/levels.js';
import { RITUALS } from '../data/rituals.js';
import { parseTapes, TAPE_NOTE } from '../scripts/lore.mjs';
import { TAPE_ZERO, tapeById, TAPES } from '../src/data/cassettes.js';
import { DIALOGUE } from '../src/data/dialogueRegistry.js';
import * as DROP from '../story_drops/engine_sync_batch_2.js';

const vault = fileURLToPath(new URL('../vault', import.meta.url));
const notes = readdirSync(vault, { recursive: true, withFileTypes: true })
  .filter((f) => f.isFile() && f.name.endsWith('.md'))
  .map((f) => {
    const path = join(f.parentPath, f.name);
    const text = readFileSync(path, 'utf8').replace(/\r\n/g, '\n');
    const front = text.match(/^---\n([\s\S]*?)\n---\n/)?.[1] ?? '';
    const list = (key) => [...(front.match(new RegExp(`^${key}:\\n((?:  - .+\\n?)*)`, 'm'))?.[1] ?? '').matchAll(/^ {2}- (.+)$/gm)].map(([, v]) => v.replace(/^["']|["']$/g, ''));
    const body = text.slice(front.length + 9);
    return {
      name: basename(f.name, '.md'), path: relative(vault, path).replaceAll('\\', '/'), front, body,
      aliases: list('aliases'), tags: list('tags'), links: [...text.matchAll(/\[\[([^\]|#]+)/g)].map(([, to]) => to.trim().replace(/\\$/, '')),
    };
  });
const note = (name) => notes.find((n) => n.name === name) ?? notes.find((n) => n.aliases.includes(name));
const words = (s) => s.split(/\s+/).filter(Boolean).length;
const sentences = (s) => s.replace(/\b(St|Mr|Mrs|Det|No)\./g, '$1').replace(/\.\.\./g, '').split(/[.!?]+['"]?(?=\s|$)/).filter((k) => /\w/.test(k)).length;

const DOSSIERS = {
  '01_Characters/Task_Force_and_Family': ['Howard Roarke', 'Maya Roarke', 'Alexandra Suarez', "Jess O'Connell", "Declan O'Connell", "Claire O'Connell", 'Miles Novak', 'Babcia Halina Novak', 'Danny Novak', 'Harlan Cross'],
  '01_Characters/Schools_and_Missing_Students': ['Blackridge Valley High School', 'Coal Creek Junior High', 'The Keystone Horizon Cognitive Battery', 'Hannah Kowalski', 'Nora Delgado', 'Tessa Pritchard', 'Julian Mercer', 'Arthur Pendelton', 'Walt Kowalczyk', 'Ricky Halvorsen'],
  '02_Town_Ecosystem_and_Weather': ['Coal Creek Weather Patterns', 'The Leaky Copper Steam Pipe', 'The Damp Lamp Pub', 'Maeve Callahan', 'Route 17 Bus Driver Luther Gaines', 'First Anthracite Savings and Trust', 'Victor Hale', 'Gables Rexall Pharmacy', 'Dr Emmett Gable'],
  '03_Cassettes_and_Episodes': ['Chapter_1_Tapes', 'Chapter_1_Episodes'],
};
const IQ = {
  'Howard Roarke': 134, 'Alexandra Suarez': 138, "Jess O'Connell": 126, 'Miles Novak': 146, 'Harlan Cross': 136, 'Hannah Kowalski': 139, 'Nora Delgado': 134, 'Tessa Pritchard': 131,
  'Julian Mercer': 133, 'Arthur Pendelton': 114, 'Walt Kowalczyk': 119, 'Ricky Halvorsen': 98, 'Route 17 Bus Driver Luther Gaines': 118, 'Victor Hale': 131, 'Dr Emmett Gable': 137,
};

test('every dossier is in its folder, with all six fields filled in and the IQ the brief gave', () => {
  for (const [folder, names] of Object.entries(DOSSIERS)) {
    for (const name of names) {
      const n = notes.find((k) => k.path === `${folder}/${name}.md`);
      assert.ok(n, `${folder}/${name}.md`);
      if (folder.startsWith('03')) continue;
      for (const field of ['role', 'iq', 'testing_profile', 'ritual', 'faction', 'voice_profile']) assert.match(n.front, new RegExp(`^${field}: \\S`, 'm'), `${name}: ${field}`);
    }
  }
  for (const [name, iq] of Object.entries(IQ)) assert.match(note(name).front, new RegExp(`^iq: ${iq}$`, 'm'), name);
});

test('the vault has every note the brief asks for', () => {
  const paths = notes.map((n) => n.path);
  assert.ok(paths.includes('00_Index/Coal_Creek_Master_Bible.md'));
  assert.ok(paths.includes('03_Cassettes_and_Episodes/Chapter_1_Tapes.md'));
  for (const who of ['Mayor Elias Vance', 'The Collector']) assert.ok(paths.includes(`01_Characters/${who}.md`), who);
  for (const what of ['The Pit Charter and Brass Check-Tags', "The Nine O'Clock Curfew Whistle", 'Red Cloth and Rock Salt Wards']) assert.ok(paths.includes(`02_Lore_and_Rituals/${what}.md`), what);
});

test('the scrapbook and the red herrings are in the vault, each with what its kind needs', () => {
  const inFolder = (f) => notes.filter((n) => n.path.startsWith(`${f}/`)).map((n) => n.name);
  for (const name of ['Scrapbook_Inbox_Template', 'Tape_V01_Evelyn_Douglas_Christmas_Dinner', 'Encounter_Devin_Outside_Damp_Lamp']) assert.ok(inFolder('04_Social_Scrapbook').includes(name), name);
  for (const name of ['Red_Herring_Web', 'Travis Hutch Hutchins', 'Red_Herring_Julian_Mercer', 'Red_Herring_Walt_Kowalczyk']) assert.ok(inFolder('05_Red_Herrings').includes(name), name);
  for (const who of ['Evelyn Douglas', 'Devin Morales', 'Travis Hutch Hutchins']) assert.match(note(who).front, /^voice_profile: \S/m, who);
  for (const who of ['Travis Hutch Hutchins', 'Julian Mercer', 'Walt Kowalczyk', 'Harlan Cross']) assert.ok(note('Red_Herring_Web').links.includes(who), who);
  for (const name of ['Red_Herring_Julian_Mercer', 'Red_Herring_Walt_Kowalczyk', 'Travis Hutch Hutchins']) {
    for (const heading of ['What it looks like', 'What it is', 'The conversation', 'Where it leads']) assert.match(note(name).body, new RegExp(`^## ${heading}`, 'm'), `${name}: ${heading}`);
  }
  assert.match(note('Tape_V01_Evelyn_Douglas_Christmas_Dinner').body, /414 Mulberry/);
  const { colorGroups } = JSON.parse(readFileSync(join(vault, '.obsidian', 'graph.json'), 'utf8'));
  for (const folder of ['04_Social_Scrapbook', '05_Red_Herrings']) assert.ok(colorGroups.some((g) => g.query.includes(folder)), folder);
});

test('the deep files and the Chapter 2 blueprints are there, and marked as proposals', () => {
  for (const who of ['Howard Roarke', 'Alexandra Suarez', 'Maya Roarke', "Jess O'Connell", 'Miles Novak', 'Harlan Cross']) {
    const n = notes.find((k) => k.path === `01_Characters/Tranches/${who} Tranches.md`);
    assert.match(n?.front ?? '', /^status: review$/m, who);
    assert.ok(note(who).links.includes(n.name), `${who} links to the deep file`);
  }
  for (const name of ['Chapter_2_Episodes', 'Chapter_2_Tapes', 'The Anthracite Room', 'Ridge Road Slag Mill', 'St Barbara Sanatorium']) assert.match(note(name)?.front ?? '', /^status: blueprint$/m, name);
});

test('the Chapter 2 data that is waiting matches the vault, and is not in the game', () => {
  const rows = new Map(notes.flatMap((n) => [...n.body.matchAll(/^\| `([a-z0-9_.-]+)` \|.*\| "(.+)" \|$/gm)]).map(([, id, text]) => [id, text]));
  const live = new Set(DIALOGUE.map((l) => l.lineId));
  const ids = DROP.dialogueRegistry.map((l) => l.lineId);
  assert.equal(new Set(ids).size, ids.length);
  for (const { lineId, text } of DROP.dialogueRegistry) {
    assert.equal(rows.get(lineId), text, lineId);
    assert.ok(!live.has(lineId), `${lineId} is switched on`);
    assert.ok(sentences(text) <= 2 && text.length <= 125, lineId);
  }
  const tapes = note('Chapter_2_Tapes').body.split(/^### /m);
  for (const t of DROP.cassettes) {
    const part = tapes.find((p) => p.startsWith(`Tape ${t.number}: ${t.title}\n`)) ?? '';
    for (const want of [t.id, t.hint, ...t.lines.map((l) => `**${l.who}:** ${l.text}`)]) assert.ok(part.includes(want), `tape ${t.number}: ${want}`);
    assert.equal(tapeById(t.id), undefined, t.id);
  }
});

test('every note has frontmatter, and every wikilink lands on a note', () => {
  assert.ok(notes.length >= 12);
  for (const n of notes) {
    assert.match(n.front, /^type: \w+/m, `${n.path} has a type`);
    assert.ok(n.tags.length, `${n.path} has tags`);
    assert.ok(n.links.length, `${n.path} links somewhere`);
    for (const to of n.links) assert.ok(note(to), `${n.path} links to [[${to}]], which does not exist`);
  }
});

test('every wiki article is filed, described, linked up and on the front page', () => {
  const front = note('Coal Street Wiki');
  const articles = notes.filter((n) => /^type: article$/m.test(n.front));
  assert.ok(articles.length >= 69);
  for (const n of articles) {
    assert.ok(n.path.startsWith('06_Wiki/'), n.path);
    for (const field of ['category', 'role', 'status']) assert.match(n.front, new RegExp(`^${field}: \\S`, 'm'), `${n.name}: ${field}`);
    assert.ok(n.tags.includes('encyclopedia'), n.name);
    assert.ok(front.links.includes(n.name), `${n.name} is on the front page`);
    assert.ok(new Set(n.links.filter((to) => to !== front.name)).size >= 1, `${n.name} links to another page`);
  }
  const names = notes.flatMap((n) => [n.name, ...n.aliases]).map((s) => s.toLowerCase());
  assert.deepEqual(names.filter((s, i) => names.indexOf(s) !== i), [], 'no two notes answer to the same name');
});

test('the graph is one piece: every note can be reached from the bible', () => {
  const seen = new Set(['Coal_Creek_Master_Bible']);
  const queue = [...seen];
  while (queue.length) {
    for (const to of note(queue.pop()).links) {
      const { name } = note(to);
      if (!seen.has(name)) queue.push(name);
      seen.add(name);
    }
  }
  assert.deepEqual(notes.map((n) => n.name).filter((n) => !seen.has(n)), []);
});

test('the main cast get 400 to 600 words, a tell, a pocket and an iceberg', () => {
  for (const n of notes.filter((k) => ['Howard Roarke', 'Alexandra Suarez', "Jess O'Connell", 'Miles Novak', 'Mayor Elias Vance', 'The Collector'].includes(k.name))) {
    const count = words(n.body);
    assert.ok(count >= 400 && count <= 600, `${n.name}: ${count} words`);
    assert.match(n.body, /iceberg/i, n.name);
    assert.match(n.body, /pocket/i, n.name);
    assert.match(n.body, /tell/i, n.name);
  }
});

test('the Obsidian graph colors characters, rituals, locations and cassettes', () => {
  const { colorGroups } = JSON.parse(readFileSync(join(vault, '.obsidian', 'graph.json'), 'utf8'));
  assert.ok(colorGroups.length >= 4);
  assert.equal(new Set(colorGroups.map((g) => g.color.rgb)).size, colorGroups.length, 'no two groups share a color');
  for (const folder of ['01_Characters', '02_Lore_and_Rituals', '03_Cassettes', '04_Locations']) assert.ok(colorGroups.some((g) => g.query.includes(folder)), folder);
});

test('cassettes.js holds the eighteen tapes, word for word from the vault', () => {
  const parsed = parseTapes(readFileSync(TAPE_NOTE, 'utf8'));
  assert.deepEqual(parsed.filter((t) => t.number > 0), TAPES, 'run `npm run lore`');
  assert.deepEqual(parsed.find((t) => t.number === 0), TAPE_ZERO, 'run `npm run lore`');
  assert.deepEqual(TAPES.map((t) => t.number), Array.from({ length: 18 }, (_, i) => i + 1));
  for (const t of TAPES) {
    assert.ok(['crimson', 'amber', 'verdigris'].includes(t.ribbon), t.id);
    assert.ok(t.lines.length >= 2 && t.lines.length <= 3, `${t.id} has ${t.lines.length} lines`);
    assert.ok(t.title && t.hint);
    assert.equal(tapeById(t.id), t);
  }
});

test('every tape in the lore is lying in the level the lore says', () => {
  for (const level of LEVELS) {
    assert.deepEqual(level.cassettes.map((c) => c.id).sort(), TAPES.filter((t) => t.level === level.id).map((t) => t.id).sort(), level.id);
    for (const c of level.cassettes) assert.equal(c.label, `LEDGER ${tapeById(c.id).ledger}`);
  }
});

// Scenes and conversations written since may run to three: tests/talk.test.js holds those to their own length.
test('Howard, Jess and Miles never say more than two sentences at a time', () => {
  const said = [
    ...Object.entries(D.HOWARD).flatMap(([key, v]) => [v].flat().map((text) => [key, text])),
    ...[D.JESS_BRIEFING, D.MILES_BRIEFING, D.SAL_CUTSCENE, D.PHONE_CALL, D.HARLAN_EXIT, D.MERCER_BRIEFING, D.JESS_COVER, D.MERCER_CONFRONT, D.HUTCH_DOOR, D.WALT_GREETING, D.WALT_CONFRONT].flat().map(({ who, text }) => [who, text]),
    ...[...D.JESS_ASIDES, ...D.MILES_ASIDES, ...D.LUTHER_ASIDES, ...D.MERCER_ASIDES, ...D.MAEVE_ASIDES, ...D.HALVORSEN_LINES, ...D.DEVIN_ASIDES, ...D.HUTCH_ASIDES, ...D.WALT_ASIDES, ...D.CHAPTER_END.monologue].map((text) => ['aside', text]),
  ];
  for (const [who, text] of said) {
    assert.ok(sentences(text) <= 2, `${who}: ${text}`);
    assert.ok(text.length <= 125, `${who} (${text.length}): ${text}`);
  }
});

test('every level has cloth, salt, a stencil, a hook board, a billboard and a whistle', () => {
  for (const level of LEVELS) {
    const r = RITUALS[level.id];
    for (const kind of ['ribbons', 'salt', 'stencils', 'boards', 'billboards', 'pools']) assert.ok(r[kind].length, `${level.id} ${kind}`);
    assert.ok(r.boards.every((b) => b.brass.length), 'with a brass tag still up');
    assert.ok(level.ciphers.some((c) => c.kind === 'lamp'), `${level.id} hides a lamp`);
    assert.ok(D.HOWARD[`whistle_${level.id}`]);
  }
});
