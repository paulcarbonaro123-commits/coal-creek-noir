// The desktop version: its copy of the lore agrees with the vault, its lines keep the house rules, and nobody is built out of boxes. Needs no Godot.
import test from 'node:test';
import assert from 'node:assert/strict';
import { execFileSync } from 'node:child_process';
import { existsSync, readdirSync, readFileSync, statSync } from 'node:fs';
import { join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { ARGUMENT, BARKS, DEVIN_ASIDES, LUTHER_ASIDES } from '../src/data/dialogue.js';
import { TAPES } from '../src/data/cassettes.js';
import { MIRROR, mirrorText, sentences } from '../scripts/godot-lore.mjs';

const project = fileURLToPath(new URL('../godot_project', import.meta.url));
const text = (path) => readFileSync(join(project, path), 'utf8').replace(/\r\n/g, '\n');
const lore = JSON.parse(readFileSync(MIRROR, 'utf8'));

test('lore.json is the vault, word for word', () => {
  assert.equal(readFileSync(MIRROR, 'utf8').replace(/\r\n/g, '\n'), mirrorText(), 'run `npm run lore:godot`');
  assert.deepEqual(lore.tapes, TAPES);
  assert.equal(lore.characters.length, 17);
  assert.equal(lore.characters.find((c) => c.id === 'howard_roarke').status, 'canon');
  assert.equal(lore.regions.length, 4);
});

test('every hub line is one or two sentences, and short', () => {
  for (const [loop, lines] of Object.entries(lore.lines)) {
    for (const { who, text: said } of lines) {
      assert.match(who, /^[A-Z]+$/, loop);
      assert.ok(sentences(said) >= 1 && sentences(said) <= 2, `${loop}: ${said}`);
      assert.ok(said.length <= 125, `${loop} (${said.length}): ${said}`);
    }
  }
});

test('people the vault already knows only say what they already say, outside of what is under review', () => {
  assert.match(readFileSync(fileURLToPath(new URL('../vault/03_Cassettes_and_Episodes/Hub_Street_Lines.md', import.meta.url)), 'utf8'), /^status: review$/m);
  const known = new Set([...LUTHER_ASIDES, ...DEVIN_ASIDES, ...ARGUMENT.map((l) => l.text), ...Object.values(BARKS.lookout).flat(), ...lore.characters.flatMap((c) => c.sayings)]);
  for (const { who, text: said } of Object.entries(lore.lines).filter(([loop]) => !/^(favor|grunt|shot|heat)_/.test(loop)).flatMap(([, lines]) => lines)) {
    if (['LUTHER', 'DEVIN', 'WES', 'STAN', 'DENNY', 'LOOKOUT'].includes(who)) assert.ok([...known].some((k) => k.includes(said)) || lore.characters.some((c) => readVault(c.name).includes(said)), `${who}: ${said}`);
  }
});
const readVault = (name) => {
  const path = fileURLToPath(new URL(`../vault/01_Characters/Wiki/${name} Wiki.md`, import.meta.url));
  return existsSync(path) ? readFileSync(path, 'utf8') : '';
};

test('the missing are never cast, scripted or modeled', () => {
  const everything = JSON.stringify([lore.lines, lore.characters.map((c) => c.id), lore.regions]) + text('scripts/assets/asset_manifest.gd');
  for (const name of ['Hannah', 'Nora', 'Tessa', 'Kowalski', 'Delgado', 'Pritchard']) assert.ok(!everything.includes(name), name);
});

test('every favor has its words, its price and somebody to ask it', () => {
  const book = text('scripts/play/favor_book.gd');
  const hub = text('scenes/marrow_creek_hub.tscn');
  assert.equal(lore.favors.length, 5);
  for (const { id, title, who, asked, ready } of lore.favors) {
    for (const words of [title, who, asked, ready]) assert.ok(words, id);
    assert.ok(asked.length <= 125 && ready.length <= 125, id);
    assert.match(book, new RegExp(`"${id}": \\d+`));
    assert.ok(hub.includes(`favor = "${id}"`), `${id} is on the street`);
    const loops = id === 'riddles' ? ['watcher_ask', 'watcher_wait', 'watcher_done', 'riddle_1', 'riddle_2', 'riddle_3', 'stash_1', 'stash_2', 'stash_3'] : [`favor_${id}_ask`, `favor_${id}_wait`, `favor_${id}_done`, `found_${id}`];
    for (const loop of loops) assert.ok(lore.lines[loop], loop);
  }
});

test('the bench has its four trays, and a line for everything it says', () => {
  const bench = text('scripts/play/machinist_bench.gd');
  for (const tab of ['SIDEARM', 'OPTICS', 'FIELD RIG', 'POCKET']) assert.ok(bench.includes(`"${tab}"`), tab);
  assert.ok([...bench.matchAll(/"tab": \d/g)].length >= 8);
  for (const [, loop] of bench.matchAll(/"says": "(\w+)"/g)) assert.ok(lore.lines[loop], loop);
});

test('both grunts have words for every mood, and everybody on the street has some about guns', () => {
  const goon = text('scripts/world/street_goon.gd');
  const settled = goon.match(/"lookout": \{([\s\S]*?)\}\}/)[1];
  const moods = new Set([...goon.matchAll(/_(?:say|mutter)\("(\w+)"/g)].map(([, m]) => m).filter((m) => m !== 'warn').concat('warn1', 'warn2', 'hush', 'shot'));
  for (const mood of ['mutter', 'warn1', 'warn2', 'aggro', 'hunt', 'shot', 'hush', 'lost']) assert.ok(moods.has(mood), mood);
  for (const mood of moods) {
    assert.ok(lore.lines[`grunt_lookout_${mood}`] || settled.includes(`"${mood}":`), `lookout ${mood}`);
    assert.ok(lore.lines[`grunt_enforcer_${mood}`], `enforcer ${mood}`);
  }
  for (const [, loop] of settled.matchAll(/: "(\w+)"/g)) assert.ok(lore.lines[loop], loop);
  for (const who of ['lookout', 'enforcer']) assert.ok(Object.entries(lore.lines).filter(([k]) => k.startsWith(`grunt_${who}_`)).flatMap(([, l]) => l).length >= 8, who);
  for (const who of ['luther', 'devin', 'wes', 'stan', 'denny', 'hustler', 'shooter', 'watcher']) for (const kind of ['shot', 'heat']) assert.ok(lore.lines[`${kind}_${who}`], `${kind}_${who}`);
});

test('everything painted, shelved or left playing has its words and its file', () => {
  const hub = text('scenes/marrow_creek_hub.tscn');
  const painter = text('scripts/world/wall_painter.gd');
  const arts = [...hub.matchAll(/^art = "(\w+)"/gm)].map(([, a]) => a);
  assert.deepEqual(arts, ['ghost_sign', 'stencil', 'tallies', 'crown', 'shaft', 'thaw']);
  for (const a of arts) assert.ok(painter.includes(`"${a}": _`), a);
  for (const [, line] of hub.matchAll(/^line = "(\w+)"/gm)) assert.ok(lore.lines[line], line);
  const books = [...text('scripts/world/doctors_bookshelf.gd').matchAll(/\["(book_\w+)"/g)].map(([, b]) => b);
  assert.deepEqual(books, ['book_milton', 'book_dante', 'book_atlas', 'book_ledger']);
  for (const b of books) assert.ok(lore.lines[b].every((l) => l.who === 'HOWARD'), b);
  const tunes = [...hub.matchAll(/^tune = "(\w+)"/gm)].map(([, t]) => t);
  assert.equal(new Set(tunes).size, 4);
  for (const t of tunes) assert.ok(existsSync(join(project, `assets/audio/${t}.wav`)), t);
});

test('climbing is quiet and nothing glitters', () => {
  assert.ok(!existsSync(join(project, 'scripts/world/climb_sparkle.gd')));
  assert.ok(existsSync(join(project, 'shaders/climb_sheen.gdshader')));
  assert.ok(!text('scripts/player/high_moves.gd').includes('step_metal'));
  assert.match(text('scripts/player/howard.gd'), /cast_shadow = GeometryInstance3D\.SHADOW_CASTING_SETTING_OFF/);
});

test('git holds no model we may not pass on, and credits the ones we may', () => {
  const tracked = execFileSync('git', ['ls-files', 'godot_project'], { cwd: join(project, '..'), encoding: 'utf8' }).split('\n').filter(Boolean);
  assert.ok(tracked.length > 100);
  assert.deepEqual(tracked.filter((f) => /\.fbx|transit_bus|\/\.godot\/|models\/(characters|animations)\/(?!\.gitkeep)/.test(f)), []);
  const credits = text('assets/CREDITS_OTHERS.md');
  for (const f of tracked) {
    const path = join(project, '..', f);
    if (existsSync(path)) assert.ok(statSync(path).size < 50 * 1024 * 1024, f);
    if (f.endsWith('.glb')) assert.ok(credits.includes(f.replace('godot_project/assets/', '')), f);
  }
});

test('no asset is anywhere near GitHub\'s 100 MB limit, and every fetched one is credited', () => {
  const files = readdirSync(join(project, 'assets'), { recursive: true, withFileTypes: true }).filter((f) => f.isFile());
  for (const f of files) assert.ok(statSync(join(f.parentPath, f.name)).size < 50 * 1024 * 1024, f.name);
  const credits = text('assets/CREDITS.md');
  for (const f of files.filter((k) => k.name.endsWith('.gltf'))) assert.ok(credits.includes(`models/props/${f.name.replace('.gltf', '')}`), f.name);
});

test('the project keeps its settings, and every tape on the street is placed', () => {
  const settings = text('project.godot');
  for (const line of ['textures/streaming/enabled=true', 'textures/streaming/memory_budget_enabled=true', 'lights_and_shadows/contact_shadow/enabled=true', '3d/physics_engine="Jolt Physics"', 'gdscript/warnings/untyped_declaration=2', 'addons/streamed_textures/plugin.cfg']) assert.ok(settings.includes(line), line);
  assert.match(text('environments/marrow_creek_night.tres'), /^tonemap_mode = 4$/m);
  const hub = text('scenes/marrow_creek_hub.tscn');
  for (const tape of TAPES.filter((t) => t.level === 'street')) assert.ok(hub.includes(`tape_id = "${tape.id}"`), tape.id);
});

test('nobody types dialogue into a script, or builds a person from a primitive', () => {
  const lines = Object.values(lore.lines).flat().map((l) => l.text);
  const scripts = readdirSync(join(project, 'scripts'), { recursive: true }).filter((f) => f.endsWith('.gd')).map((f) => join('scripts', f));
  assert.ok(scripts.length > 30);
  for (const file of scripts) {
    const code = text(file);
    for (const line of lines.filter((l) => l.length > 12)) assert.ok(!code.includes(line), `${file}: ${line}`);
    assert.ok(!/\b(CapsuleMesh|BoxMesh)\b/.test(code), `${file} uses a bare primitive`);
  }
});
