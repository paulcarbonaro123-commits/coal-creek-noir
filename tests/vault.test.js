// The Obsidian vault: every note is there, every link lands, and the game reads the same tapes the notes do.
import test from 'node:test';
import assert from 'node:assert/strict';
import { readdirSync, readFileSync } from 'node:fs';
import { basename, join, relative } from 'node:path';
import { fileURLToPath } from 'node:url';
import * as D from '../data/dialogue.js';
import { LEVELS } from '../data/levels.js';
import { RITUALS } from '../data/rituals.js';
import { parseTapes, TAPE_NOTE } from '../scripts/lore.mjs';
import { TAPE_ZERO, tapeById, TAPES } from '../src/data/loreData.js';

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

test('the vault has every note the brief asks for', () => {
  const paths = notes.map((n) => n.path);
  assert.ok(paths.includes('00_Index/Coal_Creek_Master_Bible.md'));
  assert.ok(paths.includes('03_Cassettes/Chapter_1_Tapes.md'));
  for (const who of ['Howard Roarke', 'Alexandra Suarez', "Jess O'Connell", 'Miles Novak', 'Mayor Elias Vance', 'The Collector']) assert.ok(paths.includes(`01_Characters/${who}.md`), who);
  for (const what of ['The Pit Charter and Brass Check-Tags', "The Nine O'Clock Curfew Whistle", 'Red Cloth and Rock Salt Wards']) assert.ok(paths.includes(`02_Lore_and_Rituals/${what}.md`), what);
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

test('loreData.js holds the nine tapes, word for word from the vault', () => {
  const parsed = parseTapes(readFileSync(TAPE_NOTE, 'utf8'));
  assert.deepEqual(parsed.filter((t) => t.number > 0), TAPES, 'run `npm run lore`');
  assert.deepEqual(parsed.find((t) => t.number === 0), TAPE_ZERO, 'run `npm run lore`');
  assert.deepEqual(TAPES.map((t) => t.number), [1, 2, 3, 4, 5, 6, 7, 8, 9]);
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

test('Howard, Jess and Miles never say more than two sentences at a time', () => {
  const said = [
    ...Object.entries(D.HOWARD).flatMap(([key, v]) => [v].flat().map((text) => [key, text])),
    ...[D.JESS_BRIEFING, D.MILES_BRIEFING, D.SAL_CUTSCENE].flat().map(({ who, text }) => [who, text]),
    ...[...D.JESS_ASIDES, ...D.MILES_ASIDES, ...D.CHAPTER_END.monologue].map((text) => ['aside', text]),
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
