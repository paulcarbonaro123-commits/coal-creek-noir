// npm run lore:godot: mirrors the Obsidian vault into godot_project/data/lore.json, which LoreDB (lore_db.gd) reads.
// An exported desktop build has no vault beside it, so the mirror ships instead. tests/godot.test.js proves the two agree.
import { existsSync, readdirSync, readFileSync, mkdirSync, writeFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { parseTapes, TAPE_NOTE } from './lore.mjs';
import { TALKS } from '../src/data/talks.js';
import { CLUES, SUSPECTS } from '../src/data/suspects.js';
import { PHONE_CALL } from '../src/data/dialogue.js';

const at = (path) => fileURLToPath(new URL(`../${path}`, import.meta.url));
const read = (path) => readFileSync(at(path), 'utf8').replace(/\r\n/g, '\n');
export const MIRROR = at('godot_project/data/lore.json');
const WIKI = 'vault/01_Characters/Wiki';
const KEEPSAKES = { token: "Maya's Turnpike Token", medal: 'Chipped St Christopher', die: "Jess's Shaved Brass Die" };
const ALLIES = ['howard_roarke', 'jess_oconnell', 'miles_novak', 'alexandra_suarez', 'maya_roarke'];

/** "[[Name|shown]]" and "[[Name]]" to plain words, and the emphasis off. */
const plain = (s) => s.replace(/\[\[(?:[^\]|]+\\?\|)?([^\]]+)\]\]/g, '$1').replace(/[*_]/g, '').trim();
const unquote = (s) => s.trim().replace(/^"(.*)"$/, '$1').replace(/\\"/g, '"');
export const slug = (s) => s.toLowerCase().replace(/^dr\.? |^mayor /, '').replace(/['".]/g, '').replace(/[^a-z0-9]+/g, '_');
export const sentences = (s) => s.replace(/\b(St|Mr|Mrs|Det|No)\./g, '$1').replace(/\.\.\./g, '').replace(/\.(?=\d)/g, '').split(/[.!?]+['"]?(?=\s|$)/).filter((k) => /\w/.test(k)).length;

const front = (text) => Object.fromEntries([...text.match(/^---\n([\s\S]*?)\n---/)[1].matchAll(/^(\w+): (.+)$/gm)].map(([, k, v]) => [k, plain(unquote(v))]));
const section = (text, heading) => text.split(new RegExp(`^## ${heading}.*$`, 'm'))[1]?.split(/^## /m)[0] ?? '';
const rows = (text) => [...text.matchAll(/^\| (.+) \|$/gm)].map(([, r]) => r.split(/(?<!\\) \| /).map((c) => c.trim())).filter((r) => !/^-+$/.test(r[0]));
/** 6'1" and 4'8½" to meters. */
export function meters(height = '') {
  const m = height.match(/(\d)'(\d+)(½?)/);
  return m ? Math.round((Number(m[1]) * 12 + Number(m[2]) + (m[3] ? 0.5 : 0)) * 2.54) / 100 : 0;
}

function characters() {
  return readdirSync(at(WIKI)).filter((f) => f.endsWith(' Wiki.md')).sort().map((file) => {
    const text = read(`${WIKI}/${file}`);
    const f = front(text);
    const name = file.replace(/ Wiki\.md$/, '');
    // Said aloud, so the house rule holds: a quote that runs past two sentences stays in the vault.
    const sayings = [...section(text, 'Things (?:he|she|they)').matchAll(/^- "(.+?)"/gm)].map(([, s]) => plain(s)).filter((s) => sentences(s) <= 2 && s.length <= 125);
    return {
      id: slug(name), name, status: f.status, born: f.born, sign: f.sign, age: f.age, height: f.height, height_m: meters(f.height),
      job: f.job, lives: f.lives, catchphrase: f.catchphrase, sayings,
    };
  });
}

const KIT = 'vault/03_Cassettes_and_Episodes/Desktop_Case_Kit.md';
const CAMP = 'vault/03_Cassettes_and_Episodes/New_Marrow_Creek.md';
const BOTTLE = 'vault/03_Cassettes_and_Episodes/World_1_The_Bottle.md';
const BOTTLE_LINES = ['Gus', 'Coffee, and the honor box', 'The door with a light on', 'Keeping body and soul together', 'The men in the maroon jackets', 'Vera, in the back room', 'What home sounds like', 'The slot in the door', 'The shelf', 'Locks'];
/** The syndicate. Only the tables named in buildLore() come out of it: the end of the story is in that note too, and stays there. */
const SPINE = 'vault/01_Characters/Villain_Hierarchy_and_Syndicate_Spine.md';
const ACT_1 = 'vault/03_Cassettes_and_Episodes/Act1_Focused_Pacing_and_Precinct_Script.md';
const CAMP_LINES = ['Around the camp', 'The supply crew', 'The tailgate', 'The welder', 'Camp favors', 'The night desk', 'What Howard thinks'];
/** Milestone 3's notes. In these, any three-cell row with a speaker in the middle is a line, whatever heading it's under. */
export const LATER = ['Act1_Focused_Pacing_and_Precinct_Script', 'Precinct_and_Heat', 'Tools_and_Medicine', 'Town_Life', 'Mulberry_and_the_River'].map((name) => `vault/03_Cassettes_and_Episodes/${name}.md`).filter((path) => existsSync(at(path)));
/** Everybody on the street who might say something odd, once in twenty: the tag StreetNPC gives them. */
const ODD = ['LUTHER', 'DEVIN', 'WES', 'STAN', 'DENNY', 'REGULAR', 'SMOKER', 'COMMUTER', 'SWEEPER', 'SHOPPER', 'CARETAKER', 'COOK', 'SAWYER', 'NANA', 'FISHER', 'HAM', 'VERA'];
const known = (cell) => (cell === '-' ? [] : cell.split(', '));
/** Every table under a heading, without the row of names on top. `first` is what that row starts with. */
const table = (text, heading, first) => rows(section(text, heading)).filter((row) => row[0] !== first);

/** The questions Howard can ask, one entry each: { id, needs, ask, say, lead }. Rows with the same person and id are one answer. */
function questions(notes) {
  const out = {};
  for (const text of notes) {
    for (const [who, id, needs, ask, say, lead] of rows(text).filter((row) => row.length === 6 && /^[a-z]+$/.test(row[0]))) {
      const all = (out[who] ??= []);
      let one = all.find((q) => q.id === id);
      if (!one) all.push((one = { id, needs: known(needs), ask: unquote(ask), say: [], lead: '' }));
      one.say.push(unquote(say));
      if (lead !== '-') one.lead = unquote(lead);
    }
  }
  return out;
}

/** Somebody with questions and no written conversation gets a plain one: hello, then whatever he can ask from the start, in any order. */
function talks(notes, asked) {
  const out = structuredClone(TALKS);
  const lines = {};
  for (const text of notes) for (const [who, when, line] of rows(text).filter((row) => row.length === 3 && ['hello', 'back', 'left'].includes(row[1]))) (lines[who] ??= {})[when] = unquote(line);
  for (const [who, said] of Object.entries(lines)) {
    const open = asked[who].filter((q) => !q.needs.length);
    const beats = { hello: { say: [said.hello], next: 'ask' }, ask: { replies: [], next: 'bye' } };
    for (const q of open) {
      beats.ask.replies.push({ text: q.ask, to: q.id, ...(q.id === 'bye' ? { again: true } : {}) });
      beats[q.id] = { say: q.say, ...(q.lead ? { lead: `${who}_${q.id}` } : {}), ...(q.id === 'bye' ? {} : { next: 'ask' }) };
    }
    out[who] = { who, back: said.back, left: said.left, start: 'hello', beats };
  }
  return out;
}

export function buildLore() {
  const hub = read('vault/03_Cassettes_and_Episodes/Hub_Street_Lines.md');
  const people = characters();
  const lines = {};
  for (const heading of ['Street loops', 'The hustler', 'The machinist', 'Street favors', 'The watcher on the roof', 'The dice', 'The grunts', 'When the gun goes off', 'The painted walls', "The doctor's office", 'Out late', 'One time in twenty', 'The night desk', 'What Howard thinks']) {
    for (const [loop, who, text] of rows(section(hub, heading)).filter((row) => row[0] !== 'Loop')) (lines[loop] ??= []).push({ who, text: unquote(text) });
  }
  const camp = read(CAMP);
  for (const heading of CAMP_LINES) for (const [loop, who, text] of table(camp, heading, 'Loop')) (lines[loop] ??= []).push({ who, text: unquote(text) });
  const bottle = read(BOTTLE);
  for (const heading of BOTTLE_LINES) for (const [loop, who, text] of table(bottle, heading, 'Loop').filter((row) => row.length === 3 && /^[A-Z]+$/.test(row[1]))) (lines[loop] ??= []).push({ who, text: unquote(text) });
  const later = LATER.map(read);
  for (const text of later) for (const [loop, who, said] of rows(text).filter((row) => row.length === 3 && /^[A-Z]+$/.test(row[1]))) (lines[loop] ??= []).push({ who, text: unquote(said) });
  const old = [read(KIT), camp, bottle];
  const kit = [...old, ...later];
  for (const text of old) {
    for (const heading of ['Phone calls', 'Ringing them', 'Small things']) {
      for (const [loop, who, said] of rows(section(text, heading)).filter((row) => row.length === 3 && /^[A-Z]+$/.test(row[1]))) (lines[loop] ??= []).push({ who, text: unquote(said) });
    }
  }
  lines.call_canberra = PHONE_CALL.map(({ who, text }) => ({ who: who.toUpperCase(), text }));
  const asked = questions(kit);
  const syndicate = read(SPINE);
  const captain = asked.captain.find((q) => q.id === 'file');
  const web = read('vault/05_Red_Herrings/Red_Herring_Web.md').split(/^## /m)[0];
  return {
    source: 'Generated by `npm run lore:godot` from vault/. Edit the notes, not this file.',
    setting: { town: 'Marrow Creek, Pennsylvania', case_begins: '2026-03-03', time: '8:52 PM' },
    characters: people,
    allies: ALLIES,
    suspects: rows(web).slice(1).map(([name, looks, is, lead]) => ({ name: plain(name.split(/\\\|/)[0]), looks_like: plain(looks), really: plain(is), turns_into: plain(lead) })),
    tapes: parseTapes(read(TAPE_NOTE.replace(/\\/g, '/').split('/vault/').pop().replace(/^/, 'vault/'))).filter((t) => t.number > 0),
    pocket_items: Object.entries(KEEPSAKES).map(([id, file]) => {
      const f = read(`vault/06_Wiki/Gear_and_Keepsakes/${file}.md`);
      return { id, name: file.replace('St C', 'St. C'), about: front(f).role, does: plain(section(f, 'In the game').trim().split('\n')[0]) };
    }),
    lines,
    talks: talks(kit, asked),
    evidence: Object.fromEntries(Object.entries(asked).map(([who, all]) => [who, all.filter((q) => q.needs.length)])),
    leads: Object.fromEntries(Object.entries(asked).flatMap(([who, all]) => all.filter((q) => q.lead).map((q) => [`${who}_${q.id}`, q.lead]))),
    board: { suspects: SUSPECTS, clues: CLUES },
    calls: [...old.map((text) => section(text, 'Phone calls')), ...later].flatMap((text) => rows(text).filter((row) => row.length === 3 && /^(start|asked|\w+:\S+)$/.test(row[2])).map(([id, from, when]) => ({ id, from, when }))),
    pockets: kit.flatMap((text) => table(text, 'What is in his pockets', 'Id').map(([id, name, when, line]) => ({ id, name, when, line: unquote(line) }))),
    field_notes: Object.fromEntries(kit.flatMap((text) => table(text, 'Field notes', 'Id').map(([id, line]) => [id, unquote(line)]))),
    territory: Object.fromEntries(table(bottle, 'The territory', 'Key').map(([key, words]) => [key, words])),
    spine: [bottle, ...later].flatMap((text) => table(text, 'The case, step by step', 'Id')).sort((a, b) => a[1] - b[1]).map(([id, act, title, step]) => ({ id, act: Number(act), title, step })),
    villains: table(syndicate, 'The ladder', 'Rung').map(([rung, id, tier, name, world, wants, weak, knows]) => ({ id, rung: Number(rung), tier: tier === '-' ? -1 : Number(tier), name: plain(name), world: Number(world), wants, weak, knows })),
    territories: table(syndicate, 'Seven towns, seven habits', 'World').map(([world, vice, place, boss, alias, trade, habit, blurb, built]) => ({ world: Number(world), vice, place, boss, alias, trade, habit, blurb, built: built === 'yes' })),
    ledgers: Object.fromEntries(table(syndicate, 'Ledgers, and what they turn on', 'Id').filter(([, value]) => /^\d+$/.test(value)).map(([id, value]) => [id, Number(value)])),
    briefing: { ...Object.fromEntries(table(read(ACT_1), 'Scene 2: the desk', 'Key').filter((row) => row.length === 2)), lines: captain.say },
    password: table(bottle, 'The slot in the door', 'Say').filter((row) => row.length === 2).map(([say, right]) => ({ say: unquote(say), right: right === 'yes' })),
    records: table(bottle, 'The shelf', 'Id').filter(([id]) => id.startsWith('record_')).filter((row) => row.length === 4).map(([id, title, by, hers]) => ({ id, title, by, hers: hers === 'yes' })),
    odd_voices: ODD,
    regions: rows(section(hub, 'The folding map')).slice(1).map(([id, name, kind, note]) => ({ id, name, kind, note: unquote(note) })),
    favors: [['marrow_creek', rows(section(hub, 'In the margin of the map'))], ['new_marrow_creek', rows(section(camp, 'In the margin of the map'))], ...later.map((text) => ['marrow_creek', rows(text)])].flatMap(([zone, all]) => all.filter((row) => row.length === 5 && /^"/.test(row[3])).map(([id, title, who, asked, ready]) => ({ id, title, who, zone, asked: unquote(asked), ready: unquote(ready) }))),
  };
}
export const mirrorText = () => `${JSON.stringify(buildLore(), null, 1)}\n`;

if (process.argv[1] === fileURLToPath(import.meta.url)) {
  mkdirSync(at('godot_project/data'), { recursive: true });
  writeFileSync(MIRROR, mirrorText());
  const lore = buildLore();
  console.log(`${lore.characters.length} people, ${lore.tapes.length} tapes, ${Object.keys(lore.lines).length} sets of lines written to godot_project/data/lore.json`);
}
