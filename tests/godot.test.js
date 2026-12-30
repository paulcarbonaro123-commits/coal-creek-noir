// The desktop version: its copy of the lore agrees with the vault, its lines keep the house rules, and nobody is built out of boxes. Needs no Godot.
import test from 'node:test';
import assert from 'node:assert/strict';
import { execFileSync } from 'node:child_process';
import { existsSync, readdirSync, readFileSync, statSync } from 'node:fs';
import { join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { ARGUMENT, BARKS, DEVIN_ASIDES, LUTHER_ASIDES, PHONE_CALL } from '../src/data/dialogue.js';
import { TALKS } from '../src/data/talks.js';
import { TAPES } from '../src/data/cassettes.js';
import { MIRROR, mirrorText, sentences } from '../scripts/godot-lore.mjs';
import { key, spokenLines } from '../scripts/godot-voices.mjs';
import { PACKS } from '../scripts/fetch-audio-cc0.mjs';
import { LICENSES, PICKS, pack, refusal, unzip } from '../scripts/fetch-sketchfab.mjs';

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
  const places = { marrow_creek: text('scenes/marrow_creek_hub.tscn'), new_marrow_creek: text('scenes/new_marrow_creek.tscn') };
  assert.ok(lore.favors.length >= 9);
  for (const { id, title, who, zone, asked, ready } of lore.favors) {
    for (const words of [title, who, asked, ready]) assert.ok(words, id);
    assert.ok(asked.length <= 125 && ready.length <= 125, id);
    assert.match(book, new RegExp(`"${id}": \\d+`));
    assert.ok(places[zone].includes(`favor = "${id}"`), `${id} is in ${zone}`);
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
  assert.ok(new Set(tunes).size === tunes.length && tunes.length >= 9);
  for (const t of tunes) assert.ok(existsSync(join(project, `assets/audio/${t}.wav`)), t);
});

test('climbing is quiet and nothing glitters', () => {
  assert.ok(!existsSync(join(project, 'scripts/world/climb_sparkle.gd')));
  assert.ok(existsSync(join(project, 'shaders/climb_sheen.gdshader')));
  assert.ok(!text('scripts/player/high_moves.gd').includes('step_metal'));
  assert.match(text('scripts/player/howard.gd'), /cast_shadow = GeometryInstance3D\.SHADOW_CASTING_SETTING_OFF/);
});

test('the token stays on this computer', () => {
  const root = join(project, '..');
  const git = (...args) => execFileSync('git', args, { cwd: root, encoding: 'utf8' });
  assert.equal(git('check-ignore', '.env').trim(), '.env');
  assert.equal(git('ls-files', '.env', '.env.*'), '');
  assert.match(text('../scripts/fetch-sketchfab.mjs'), /process\.env\.SKETCHFAB_TOKEN/);
  const files = git('ls-files', '-co', '--exclude-standard').split('\n').filter((f) => /\.(m?js|json|md|gd|tscn|yml|godot)$/.test(f) && existsSync(join(root, f)));
  const secret = existsSync(join(root, '.env')) ? readFileSync(join(root, '.env'), 'utf8').match(/^SKETCHFAB_TOKEN=(\S+)/m)?.[1] : undefined;
  for (const f of files) {
    const body = readFileSync(join(root, f), 'utf8');
    assert.ok(!/SKETCHFAB_TOKEN=[0-9a-f]{16}/.test(body), f);
    if (secret) assert.ok(!body.includes(secret), f);
  }
});

test('Sketchfab: only what we may pass on, and nothing that looks like a toy', () => {
  const fine = { name: 'Old Dumpster', license: { slug: 'by' }, isDownloadable: true, faceCount: 1400, tags: [{ name: 'dirty' }], archives: { glb: { size: 4e6, textureCount: 3 } } };
  assert.equal(refusal(fine), '');
  assert.equal(refusal({ ...fine, license: { slug: 'cc0' } }), '');
  assert.equal(refusal({ ...fine, license: { label: 'CC Attribution' } }), '');
  for (const slug of ['by-nc', 'by-nd', 'by-sa', 'by-nc-sa', 'ed', 'st', undefined]) assert.match(refusal({ ...fine, license: { slug } }), /^license/, String(slug));
  assert.match(refusal({ ...fine, license: { label: 'CC Attribution-NonCommercial' } }), /^license/);
  assert.match(refusal({ ...fine, faceCount: 90000 }), /triangles/);
  assert.match(refusal({ ...fine, archives: { glb: { size: 60e6, textureCount: 3 } } }), /too big/);
  for (const name of ['lowpoly', 'Low Poly', 'cartoon', 'stylized', 'voxel', 'anime', 'toy']) assert.match(refusal({ ...fine, tags: [{ name }] }), /^style/, name);
});

test('Sketchfab: a zipped glTF comes out as one .glb with the same bytes in it', () => {
  const image = Buffer.from([0x89, 0x50, 0x4e, 0x47, 1, 2, 3]);
  const files = new Map([['a/scene.gltf', Buffer.from(JSON.stringify({ buffers: [{ uri: 'scene.bin', byteLength: 5 }], bufferViews: [{ buffer: 0, byteLength: 5 }], images: [{ uri: 'textures/x%20y.png' }] }))], ['a/scene.bin', Buffer.from([9, 8, 7, 6, 5])], ['a/textures/x y.png', image]]);
  const glb = pack(files);
  assert.equal(glb.readUInt32LE(0), 0x46546c67);
  assert.equal(glb.readUInt32LE(8), glb.length);
  const length = glb.readUInt32LE(12);
  const gltf = JSON.parse(glb.toString('utf8', 20, 20 + length));
  const view = gltf.bufferViews[gltf.images[0].bufferView];
  assert.deepEqual(glb.subarray(28 + length + view.byteOffset, 28 + length + view.byteOffset + view.byteLength), image);
  assert.equal(gltf.images[0].mimeType, 'image/png');
  assert.throws(() => unzip(Buffer.alloc(40)));
});

test('every model from Sketchfab is here, fitted, and credited by name, author, link and license', () => {
  const credits = text('assets/CREDITS_OTHERS.md');
  const manifest = text('scripts/assets/asset_manifest.gd');
  for (const [slot, uid] of Object.entries(PICKS)) {
    assert.ok(existsSync(join(project, `assets/models/props/${slot}.glb`)), slot);
    assert.match(manifest, new RegExp(`^\t"${slot}": "`, 'm'), `${slot} has a slot`);
    // FirstPersonArm fits the arm itself.
    if (slot !== 'howard_arm') assert.match(manifest, new RegExp(`^\t"${slot}\\.glb": \\{"turn"`, 'm'), `${slot} is fitted`);
    const line = credits.split('\n').find((l) => l.startsWith(`| \`models/props/${slot}.glb\` |`));
    assert.ok(line, `${slot} is credited`);
    assert.match(line, new RegExp(`\\[[^\\]]+\\]\\(https://sketchfab\\.com/3d-models/${uid}\\) \\| \\[[^\\]]+\\]\\(https://sketchfab\\.com/[^)]+\\) \\| \\[(${Object.values(LICENSES).join('|')})\\]`), slot);
  }
});

test('nobody stares, the odd line is one in twenty, and every hint has words', () => {
  const npc = text('scripts/world/street_npc.gd');
  assert.ok(!npc.includes('turns_to_look'));
  assert.match(npc, /const GLANCE: float = 1\.05\n/);
  assert.match(text('scripts/autoload/case_state.gd'), /var nightmare_stare_mode: bool = false/);
  assert.match(npc, /const RARE: float = 0\.05/);
  const hub = text('scenes/marrow_creek_hub.tscn');
  assert.ok(!hub.includes('turns_to_look = true'));
  assert.ok(lore.lines.rare_bother.length >= 10);
  for (const who of ['regular', 'smoker', 'commuter', 'sweeper', 'shopper', 'caretaker']) {
    assert.ok(hub.includes(`loop = "local_${who}"`), who);
    assert.ok(lore.lines[`local_${who}`].length >= 3 && lore.lines[`local_${who}`].every((l) => l.who === who.toUpperCase()), who);
  }
  const guide = text('scripts/world/hint_guide.gd');
  assert.match(guide, /const KNOCKOUTS: int = 4/);
  assert.match(guide, /const STALL: float = 210\.0/);
  const wanted = [...lore.favors.filter((f) => f.id !== 'riddles').flatMap((f) => [`${f.id}_asked`, `${f.id}_ready`]), 'riddles_ready', 'riddle_1', 'riddle_2', 'riddle_3', 'trunk', ...TAPES.filter((t) => t.level === 'street' || t.level === 'depot').map((t) => t.id)];
  for (const id of wanted) assert.ok(lore.lines[`hint_${id}`]?.every((l) => l.who === 'OPERATOR'), id);
  assert.match(text('project.godot'), /^hint=\{/m);
});

test('the case is saved: every list and number CaseState keeps is written and read back', () => {
  const state = text('scripts/autoload/case_state.gd');
  const [, out] = state.match(/func to_save\(\)[^{]*\{([\s\S]*?)\n\t\}/);
  const [, back] = state.match(/func from_save\([\s\S]*?\n([\s\S]*?)\n\nfunc _words/);
  const keys = [...out.matchAll(/"(\w+)":/g)].map(([, k]) => k);
  for (const key of ['scrip', 'tapes', 'moves', 'gear', 'gloves', 'decoys', 'knockouts', 'favors', 'found', 'riddle', 'thoughts_had', 'zone', 'road', 'weather', 'spots', 'gone']) assert.ok(keys.includes(key), key);
  for (const key of keys) assert.ok(back.includes(`"${key}"`), `${key} is read back`);
  assert.match(text('scripts/autoload/save_manager.gd'), /const VERSION: int = \d+/);
  assert.match(text('project.godot'), /SaveManager="\*res:/);
  assert.match(text('../scripts/godot-check.mjs'), /'--fresh'/);
});

test('the case kit: conversations are the vault\'s, questions are short, and everything it names exists', () => {
  for (const who of ['luther', 'devin', 'maeve']) assert.deepEqual(lore.talks[who], TALKS[who], who);
  const note = readFileSync(fileURLToPath(new URL('../vault/03_Cassettes_and_Episodes/Desktop_Case_Kit.md', import.meta.url)), 'utf8');
  assert.match(note, /^status: review$/m);
  const short = (said, most = 125) => assert.ok(sentences(said) >= 1 && sentences(said) <= 2 && said.length <= most, `(${said.length}) ${said}`);
  for (const [who, all] of Object.entries(lore.evidence)) {
    assert.ok(lore.talks[who], who);
    for (const q of all) {
      short(q.ask, 90);
      q.say.forEach((said) => short(said));
      for (const need of q.needs) {
        const [kind, id] = need.split(':');
        assert.ok({ tape: TAPES.some((t) => t.id === id), item: lore.pockets.some((p) => p.id === id), clue: lore.board.clues[id], favor: lore.favors.some((f) => f.id === id) }[kind], need);
      }
    }
  }
  for (const beat of Object.values(lore.talks.wes.beats)) { (beat.say ?? []).forEach((said) => short(said)); (beat.replies ?? []).forEach((r) => short(r.text, 90)); }
  for (const said of [...Object.values(lore.leads), ...lore.pockets.map((p) => p.line), ...Object.values(lore.field_notes)]) short(said);
  for (const call of lore.calls) assert.ok(lore.lines[`call_${call.id}`], call.id);
  assert.deepEqual(lore.lines.call_canberra.map((l) => l.text), PHONE_CALL.map((l) => l.text));
  for (const id of ['token', 'medal', 'die', 'mitten']) assert.ok(lore.pockets.some((p) => p.id === id), id);
  for (const id of Object.keys(lore.field_notes)) assert.ok(lore.characters.some((c) => c.id === id), id);
  for (const action of ['notepad', 'phone']) assert.match(text('project.godot'), new RegExp(`^${action}=\\{`, 'm'));
});

test('four kinds of weather, each with every number, and sleet covers a third of a footstep', () => {
  const rig = text('scripts/world/environment_rig.gd');
  const [, kinds] = rig.match(/const KINDS: Array\[Dictionary\] = \[\n([\s\S]*?)\n\]/);
  const each = kinds.split(/\n(?=\t\{)/);
  assert.equal(each.length, 4);
  const keys = each.map((k) => [...k.matchAll(/"(\w+)":/g)].map(([, n]) => n).sort().join());
  assert.equal(new Set(keys).size, 1);
  assert.match(each[1], /"steps": 0\.65/);
  for (const i of [0, 2, 3]) assert.match(each[i], /"steps": 1\.0/);
  const patterns = readFileSync(fileURLToPath(new URL('../vault/02_Town_Ecosystem_and_Weather/Coal Creek Weather Patterns.md', import.meta.url)), 'utf8');
  for (const name of ['Anthracite Freezing Fog', 'Sleet-Needle Squall', 'Black-Ice Thaw']) assert.ok(rig.includes(name) && patterns.includes(name), name);
  for (const id of ['sleet', 'thaw', 'flurry']) assert.ok(lore.lines[`weather_${id}`], id);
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

test('the camp: tapes 07 to 12, the crew, the tailgate and the welder, all under review, and a road both ways', () => {
  const note = readFileSync(fileURLToPath(new URL('../vault/03_Cassettes_and_Episodes/New_Marrow_Creek.md', import.meta.url)), 'utf8');
  assert.match(note, /^status: review$/m);
  const camp = text('scenes/new_marrow_creek.tscn');
  const placed = [...camp.matchAll(/tape_id = "(\w+)"/g)].map(([, id]) => id).sort();
  assert.deepEqual(placed, TAPES.filter((t) => t.level === 'depot').map((t) => t.id).sort());
  for (const who of ['hauler', 'checker']) {
    assert.ok(camp.includes(`character_id = "${who}"`), who);
    for (const mood of ['mutter', 'suspicious', 'warn1', 'warn2', 'aggro', 'hunt', 'shot', 'hush', 'lost', 'dark', 'hit', 'down']) assert.ok(lore.lines[`grunt_${who}_${mood}`], `${who} ${mood}`);
  }
  for (const loop of ['tailgate', 'tailgate_broke', 'tailgate_hold', 'welder', 'welder_poor', 'welder_fit', 'welder_done', 'hook', 'hook_done', 'car_shut', 'camp_start']) assert.ok(lore.lines[loop], loop);
  assert.ok(!camp.includes('turns_to_look = true'));
  assert.match(text('scripts/scene_travel.gd'), /"new_marrow_creek": "res:/);
  for (const scene of ['marrow_creek_hub', 'new_marrow_creek']) assert.ok(text(`scenes/${scene}.tscn`).includes('scripts/world/way_out.gd'), scene);
  assert.match(text('project.godot'), /^disarm=\{/m);
});

test('World 1: the opening, the card and the steps are the vault\'s, all of it under review', () => {
  const note = readFileSync(fileURLToPath(new URL('../vault/03_Cassettes_and_Episodes/World_1_The_Bottle.md', import.meta.url)), 'utf8');
  assert.match(note, /^status: review$/m);
  const shots = text('scripts/ui/broll_intro.gd').match(/const SHOTS[^=]*= \[\n([\s\S]*?)\n\]/)[1].split('\n').length;
  assert.equal(lore.lines.intro.length, shots);
  assert.ok(lore.lines.intro.every((l) => l.who === 'HOWARD'));
  for (const key of ['world', 'place', 'vice', 'boss', 'alias', 'trade', 'habit', 'step1', 'step2', 'step3', 'step4']) assert.ok(lore.territory[key], key);
  assert.deepEqual([...lore.spine].sort((a, b) => a.act - b.act), lore.spine, 'the acts are in order');
  const code = readdirSync(join(project, 'scripts'), { recursive: true }).filter((f) => f.endsWith('.gd')).map((f) => text(join('scripts', f))).join('\n');
  for (const { id, step } of lore.spine) { assert.ok(step.length <= 90, id); assert.ok(id === 'canvass' || new RegExp(`(mark\\([^)]*|step = )"${id}"`).test(code), `${id} can be done`); }
  assert.ok(!Object.values(lore.lines).flat().some((l) => l.who === 'GUS'), 'he is a hamster');
});

test('arms and knees: every wire but the iced one can be walked on nothing, and that one only on coffee', () => {
  const tools = readFileSync(fileURLToPath(new URL('../vault/03_Cassettes_and_Episodes/Tools_and_Medicine.md', import.meta.url)), 'utf8');
  const high = text('scripts/player/high_moves.gd');
  const n = (name) => Number(high.match(new RegExp(`const ${name}: float = ([\\d.]+)`))[1]);
  const plan = text('scripts/world/street_layout.gd');
  const poles = plan.match(/const POLES[^=]*= \[([^\]]+)\]/)[1].split(',').map(Number);
  const perch = (i) => [poles[i], Number(plan.match(/const PERCH_Y: float = ([\d.]+)/)[1]), Number(plan.match(/const POLE_Z: float = ([\d.]+)/)[1])];
  const anchors = Object.fromEntries([...plan.matchAll(/^\t"(\w+)": \[Vector3\(([^)]+)\), Vector3/gm)].map(([, k, v]) => [k, v.split(',').map(Number)]));
  const cables = JSON.parse(plan.match(/const CABLES: Array\[Array\] = (\[\[.*\]\])/)[1]);
  const end = (e) => (typeof e === 'number' ? perch(e) : anchors[e]);
  const cost = ([a, b, , strain = 1]) => (Math.hypot(...end(a).map((v, i) => v - end(b)[i])) / n('WIRE_SPEED')) * n('BALANCE') * strain;
  const iced = cables.filter((c) => c[3] > 1);
  assert.equal(iced.length, 1);
  for (const c of cables.filter((k) => !(k[3] > 1))) assert.ok(cost(c) < 0.8, `${c}: ${cost(c)}`);
  // Not with resin on his gloves either: that's something he can buy, and this is something he has to work out.
  assert.ok(cost(iced[0]) * n('LINERS') > 1.1 && cost(iced[0]) < 1 + n('WARM_POOL') - 0.15, String(cost(iced[0])));
  // Out of breath, he can still get back to the pole.
  assert.ok(n('WINDED') >= 0.5 && n('PERCHED') > 1 && n('GROUNDED') > 0.3);
  assert.equal(n('LATCH'), 0.28);
  assert.equal(n('WARM_POOL'), 0.75);
  assert.equal(n('WARM_FOR'), 60);
  assert.ok(n('WARM_PACE') > 1);
  assert.equal(n('LINERS'), 0.75);
  assert.ok(n('HAUL') > n('LOWER') && n('LOWER') > n('HANG'));
  assert.ok((8.2 / n('CLIMB_SPEED')) * n('HAUL') < 0.6, 'the tallest pipe in town leaves him something');
  assert.match(tools, /\*\*A black coffee, hot\*\* \| Sixty seconds/);
  const cups = ['scenes/marrow_creek_hub.tscn', 'scenes/precinct.tscn'].map((f) => (text(f).match(/coffee_pickup\.gd/g) ?? []).length);
  assert.deepEqual(cups, [1, 1]);
  assert.match(text('scripts/world/honor_box.gd'), /CoffeePickup\.new\(\)/);
  for (const loop of ['coffee', 'marrow', 'coffee_precinct', 'wire_long', 'grip_going']) assert.ok(lore.lines[loop].every((l) => l.who === 'HOWARD' && l.text.length <= 125), loop);
  assert.match(text('project.godot'), /^smoke_pipe=\{/m);
  for (const loop of ['briar', 'briar_not_now', 'grip_gone', 'fall_hard', 'door_locked', 'door_lit']) assert.ok(lore.lines[loop].every((l) => l.who === 'HOWARD'), loop);
});

test('four tiers in maroon, each with something to say, and ledgers that go in the save', () => {
  const goon = text('scripts/world/street_goon.gd');
  const tiers = [...goon.match(/const TIERS[^=]*= \[([\s\S]*?)\n\]/)[1].matchAll(/"hp": ([\d.]+), "chase": ([\d.]+), "hurts": ([\d.]+)/g)].map((m) => m.slice(1).map(Number));
  assert.equal(tiers.length, 5);
  for (let i = 2; i < 5; i++) assert.ok(tiers[i][0] > tiers[i - 1][0], `tier ${i} takes more`);
  for (const [, chase] of tiers) assert.ok(chase < 5, 'everybody can be outrun');
  for (const who of ['spotter', 'bruiser', 'foreman']) for (const mood of ['mutter', 'suspicious', 'warn1', 'warn2', 'aggro', 'hunt', 'shot', 'hush', 'lost', 'dark', 'hit', 'down']) assert.ok(lore.lines[`grunt_${who}_${mood}`], `${who} ${mood}`);
  for (const loop of ['foreman_parley', 'foreman_tell', 'foreman_shot_first', 'foreman_bottles', 'foreman_last', 'foreman_fed', 'foreman_after', 'bruiser_parley', 'bruiser_tell', 'dial_alexandra_cold', 'dial_alexandra_warm']) assert.ok(lore.lines[loop], loop);
  const looks = text('scripts/assets/character_visual_loader.gd');
  for (const who of ['spotter', 'enforcer', 'bruiser', 'foreman']) assert.match(looks, new RegExp(`"${who}": \\{"jacket": 1\\.0`), who);
  const saved = text('scripts/autoload/case_state.gd').match(/func to_save\(\)[^{]*\{([\s\S]*?)\n\t\}/)[1];
  for (const key of ['gambling_scrip_earned', 'honest_scrip_earned', 'shot_first_ledger', 'family_loyalty', 'lust_boss_advantage', 'health', 'composure', 'gus_hunger', 'marks']) assert.ok(saved.includes(`"${key}"`), key);
  const cut = text('scripts/play/evolution_cutscene.gd');
  for (const move of ['Deadbolt Buster', 'Whisper Tap', 'Arc Overload']) assert.ok(cut.includes(move), move);
});

test('bricks, glass, ledges, doors and three tools: the numbers, the names, and a door that gives nothing away', () => {
  const ledge = text('scripts/world/crumbling_ledge.gd');
  assert.match(ledge, /const HOLDS: float = 0\.9$/m);
  assert.match(ledge, /const GONE: float = 12\.0$/m);
  const bench = text('scripts/play/machinist_bench.gd');
  const tools = readFileSync(fileURLToPath(new URL('../vault/03_Cassettes_and_Episodes/Tools_and_Medicine.md', import.meta.url)), 'utf8');
  for (const name of ['Tempered Crowbar', 'Heavy Insulated Bolt-Cutters', 'Precision Rotary Lockpick']) { assert.ok(bench.includes(`"${name}"`), name); assert.ok(tools.includes(`| ${name} |`), name); }
  assert.match(text('scripts/player/throw_hand.gd'), /class_name ThrowHand/);
  assert.match(tools, /^status: review$/m);
  const knocks = [...(text('scripts/world/street_layout.gd') + text('scripts/world/town_layout.gd')).matchAll(/"knock": "(\w+)"/g)].map((m) => m[1]);
  assert.ok(knocks.length >= 9);
  for (const loop of [...new Set(knocks), 'window_in', 'look_foreclosures', 'needs_pick_bank', 'sealed_door']) assert.ok(lore.lines[loop].every((l) => l.who === 'HOWARD' && l.text.length <= 125), loop);
  assert.ok(!/"house_7"[^}]*knock/.test(text('scripts/world/town_layout.gd')), 'he leaves the door with salt on the step alone');
  // Six things to notice, and none of them is a name.
  assert.equal(lore.lines.sealed_door.length, 6);
  assert.ok(!/stokes|captain|precinct|station|harlan/i.test(lore.lines.sealed_door.map((l) => l.text).join(' ') + text('scripts/world/sealed_door.gd')));
  assert.ok(readFileSync(join(project, 'assets/audio/muzak_sealed.wav')).length > 300_000);
  // Every hole is inside the bank, and big enough for him.
  const holes = JSON.parse(`{${text('scripts/world/street_layout.gd').match(/"holes": \{([\s\S]*?)\}\}/)[1]}}`);
  for (const [name, [x0, x1, y0, y1, z0, z1]] of Object.entries(holes)) { assert.ok(x0 >= 0 && x1 <= 14 && z0 >= -20.2 && z1 <= -8 && y0 > 0 && y1 <= 8.6, name); assert.ok(x1 - x0 > 0.7, name); }
});

test('voices: everybody who speaks has been cast, both sides name a recording the same way, and nothing beeps', () => {
  const cast = JSON.parse(readFileSync(fileURLToPath(new URL('../scripts/voice-cast.json', import.meta.url)), 'utf8'));
  const lines = [...spokenLines(lore).values()];
  assert.ok(lines.length > 700, String(lines.length));
  for (const who of new Set(lines.map((l) => l.who))) assert.ok(cast[who], `${who} has a voice`);
  for (const [who, how] of Object.entries(cast).filter(([k]) => k !== '_')) {
    assert.match(how.voice, /^[a-z]{2}_\w+(:[\d.]+)?(\+[a-z]{2}_\w+:[\d.]+)*$/, who);
    assert.ok(how.speed >= 0.7 && how.speed <= 1.3 && how.pitch >= 0.7 && how.pitch <= 1.3 && how.gravel >= 0 && how.gravel <= 1 && how.piper < 904, who);
  }
  assert.ok(cast.HOWARD.pitch < 1 && cast.BRUISER.pitch < cast.ENFORCER.pitch && cast.GAMER.speed > 1.15, 'a baritone, two big men and a fast talker');
  assert.match(key('HOWARD', 'Mind the ice.'), /^[0-9a-f]{16}$/);
  assert.match(text('scripts/autoload/voice_bank.gd'), /\("%s\|%s" % \[who, text\]\)\.sha1_text\(\)\.left\(16\)/);
  for (const file of ['scripts/autoload/sound_bank.gd', 'scripts/world/voice_box.gd']) assert.ok(!/murmur|const SYLLABLE/i.test(text(file)), `${file} has no blips left in it`);
  const root = join(project, '..');
  assert.equal(execFileSync('git', ['ls-files', 'godot_project/assets/audio/vo'], { cwd: root, encoding: 'utf8' }).trim(), 'godot_project/assets/audio/vo/.gitkeep', 'the recordings stay on this computer');
  assert.ok(existsSync(join(root, 'scripts/generate-voices.py')));
  // Nobody is anybody's double.
  const all = Object.entries(cast).filter(([k]) => k !== '_');
  for (const [i, [a, x]] of all.entries()) for (const [b, y] of all.slice(i + 1)) assert.ok(x.voice !== y.voice || Math.abs(x.pitch - y.pitch) >= 0.05 || Math.abs(x.gravel - y.gravel) >= 0.2, `${a} and ${b} would sound alike`);
  for (const who of ['SPOTTER', 'ENFORCER', 'BRUISER', 'FOREMAN']) assert.ok(cast[who].pitch < 0.9 && cast[who].gravel >= 0.3, `${who} is one of Tunn's`);
});

test('foley: every groan, punch, raven and mouthful is a CC0 recording, small, credited, and cut from a pack with a fingerprint', () => {
  const bank = text('scripts/autoload/sound_bank.gd');
  const names = [...bank.match(/const GROANS[\s\S]*?\n\}/)[0].matchAll(/"(groan_\w+)"/g)].map((m) => m[1]);
  for (const [, name, count] of bank.match(/const TAKES[\s\S]*?\n\}/)[0].matchAll(/"(\w+)": (\d+)/g)) for (let i = 1; i <= Number(count); i += 1) names.push(`${name}_${i}`);
  const folder = join(project, 'assets/audio/foley');
  const files = readdirSync(folder).filter((f) => f.endsWith('.ogg')).map((f) => f.slice(0, -4));
  assert.deepEqual(files.sort(), [...names].sort(), 'what is in the folder is what the game asks for');
  const cutter = readFileSync(fileURLToPath(new URL('../scripts/cut-foley.py', import.meta.url)), 'utf8');
  for (const name of names) {
    assert.ok(cutter.includes(`"${name}": (`), `${name} can be cut again`);
    assert.ok(statSync(join(folder, `${name}.ogg`)).size < 80_000, `${name} is small`);
  }
  // A crow slowed past 0.88 sounds like a person screaming. Not here.
  for (const file of ['raven', 'valley_ravens']) {
    const slowest = Number(text(`scripts/world/${file}.gd`).match(/call_out\("raven".*randf_range\(([\d.]+)/)[1]);
    for (const [, pitch] of cutter.matchAll(/"raven_\d": \(\w+, [\d.]+, [\d.]+, ([\d.]+)/g)) assert.ok(Number(pitch) * slowest >= 0.87, `${file} at ${pitch} x ${slowest}`);
  }
  // Nothing alive is worked out sample by sample any more.
  for (const old of ['_caw', '_punch', 'func _breath', 'fmod(phase, 1.0) * 2.0 - 1.0\n\t\tout[i] = (saw * 0.42']) assert.ok(!bank.includes(old), old);
  const credits = text('assets/CREDITS_OTHERS.md');
  for (const [name, { page, by, files: parts }] of Object.entries(PACKS)) {
    assert.ok(credits.includes(`https://opengameart.org/content/${page}`), `${name} is credited`);
    assert.ok(credits.includes(by.replace(/ \(.*/, '')), by);
    for (const print of Object.values(parts)) assert.match(print, /^[0-9a-f]{64}$/, name);
  }
  assert.equal(JSON.parse(readFileSync(fileURLToPath(new URL('../package.json', import.meta.url)), 'utf8')).scripts['godot:foley'], 'node scripts/fetch-audio-cc0.mjs');
  for (const scene of ['marrow_creek_hub', 'new_marrow_creek']) assert.ok((text(`scenes/${scene}.tscn`).match(/parent="Songbirds"/g) ?? []).length >= 3, scene);
});

test('nobody on the street is ever turned to face Howard, by a script or by a scene', () => {
  const npc = text('scripts/world/street_npc.gd');
  assert.ok(!/look_at|\.face\(|rotation/.test(npc.replace(/^\s*##.*$/gm, '')), 'a head, and nothing else');
  assert.match(npc, /_visual\.glance = _glance_at\(howard\) if _attending > 0\.0 else 0\.0/);
  // Whoever asks for a whole man to be turned is walking him, or guarding something.
  const askers = readdirSync(join(project, 'scripts'), { recursive: true }).filter((f) => f.endsWith('.gd') && /_visual\.face\(|visual\.look_at/.test(text(join('scripts', f)))).map((f) => f.replace(/.*[\\/]/, ''));
  assert.deepEqual(askers, ['street_goon.gd']);
  for (const scene of ['marrow_creek_hub', 'new_marrow_creek', 'precinct']) assert.ok(!/turns_to_look|nightmare/.test(text(`scenes/${scene}.tscn`)), scene);
  assert.match(text('scripts/autoload/case_state.gd'), /^var nightmare_stare_mode: bool = false$/m);
  const setters = readdirSync(join(project, 'scripts'), { recursive: true }).filter((f) => f.endsWith('.gd') && /nightmare_stare_mode = true/.test(text(join('scripts', f))));
  assert.deepEqual(setters, [], 'nothing switches the dream on yet');
});

test('the opening: a car in every drive, New Jersey, an ex-wife and a rock, and nobody in the picture', () => {
  const said = lore.lines.intro.map((l) => l.text).join(' ');
  for (const word of ['drive', 'liquor', 'New Jersey', 'ex-wife', 'rock', 'hill']) assert.ok(said.includes(word), word);
  for (const { text: line } of lore.lines.intro) assert.ok(line.length <= 125 && sentences(line) <= 2, line);
  assert.match(text('scripts/ui/broll_intro.gd'), /get_node\("People"\) as Node3D\)\.visible = false/);
  assert.match(text('scripts/ui/pause_menu.gd'), /SceneTravel\.show_opening/);
});

test('the station: one name in the first ten minutes, a villain page under review, and a bill for the glass', () => {
  const note = (path) => readFileSync(fileURLToPath(new URL(`../vault/${path}`, import.meta.url)), 'utf8');
  for (const path of ['01_Characters/Villain_Hierarchy_and_Syndicate_Spine.md', '03_Cassettes_and_Episodes/Act1_Focused_Pacing_and_Precinct_Script.md', '03_Cassettes_and_Episodes/Precinct_and_Heat.md']) assert.match(note(path), /^status: review$/m, path);
  const first = JSON.stringify([lore.talks.captain, ...['captain', 'captain_desk', 'captain_rules', 'precinct_start', 'precinct_miles', 'dossier', 'look_board', 'look_statements', 'territory_1'].map((l) => lore.lines[l])]);
  for (const name of ['Vance', 'Pike', 'Lackawan', 'Collector', 'Cross', 'Crane', 'Gable', 'Luther', 'Vera']) assert.ok(!first.includes(name), `${name} can wait`);
  assert.ok(first.includes('Tunn'));
  assert.deepEqual(lore.spine.slice(0, 4).map((s) => s.id), ['dossier', 'signed_out', 'canvass', 'coffee']);
  const room = text('scenes/precinct.tscn');
  assert.deepEqual([...room.matchAll(/character_id = "(\w+)"/g)].map(([, id]) => id), ['captain', 'miles_novak'], 'the Captain, and one man at a desk');
  assert.match(lore.spine[0].step, /maroon file/);
  // What the vault says it costs is what it costs.
  assert.match(text('scripts/play/public_peace.gd'), /const FINE: int = 10\n/);
  assert.match(lore.lines.captain_rules[0].text, /ten scrip/);
  assert.ok(lore.lines.captain_desk[0].who === 'CAPTAIN' && lore.lines.captain_desk[0].text.includes('maroon'));
  assert.ok(lore.lines.territory_1.length === 3 && lore.lines.territory_1.every((l) => l.who === 'HOWARD' && l.text.length <= 125 && sentences(l.text) <= 2));
  for (const n of [1, 2, 3]) assert.ok(lore.lines[`call_reprimand_${n}`] && lore.calls.some((c) => c.id === `reprimand_${n}` && c.when === 'asked'), String(n));
  assert.ok(lore.lines.call_reprimand_1[0].text.startsWith("This isn't a shooting gallery, Roarke."));
  assert.match(text('scripts/scene_travel.gd'), /"precinct": "res:/);
  assert.match(text('scripts/marrow_creek_hub.gd'), /func is_public/);
});

test('three bars, a doctor, and three tools: priced, spoken for and nowhere pointed at', () => {
  assert.match(readFileSync(fileURLToPath(new URL('../vault/03_Cassettes_and_Episodes/Tools_and_Medicine.md', import.meta.url)), 'utf8'), /^status: review$/m);
  const bench = text('scripts/play/machinist_bench.gd');
  for (const gear of ['prybar', 'bolt_cutters', 'bypass_pick', 'medkit', 'insoles', 'vest']) {
    assert.match(bench, new RegExp(`"gear": "${gear}", "to": \\d, "price": \\d+`), gear);
    assert.match(text('scripts/play/evolution_cutscene.gd'), new RegExp(`"${gear}": return ToolModels`), gear);
  }
  for (const loop of ['needs_prybar', 'needs_prybar_crate', 'needs_prybar_grate', 'needs_bolt_cutters', 'needs_bypass_pick', 'roof_drop', 'insoles_land', 'medkit', 'medkit_none']) assert.ok(lore.lines[loop].every((l) => l.who === 'HOWARD'), loop);
  assert.match(text('project.godot'), /^medkit=\{/m);
  assert.ok(!existsSync(join(project, 'scripts/world/bottle_caps.gd')), 'nothing on the ground points anywhere');
  assert.ok(!text('scripts/world/hide_spot.gd').includes('chalk'));
  assert.ok(!/where\(\)/.test(text('scripts/ui/spine_strip.gd')), 'and neither does the line along the top');
  const [, plain3] = text('scripts/world/street_goon.gd').match(/"hp": 10\.0[^}]*"plain": ([\d.]+)/);
  assert.ok(Number(plain3) <= 0.35, 'a plain round only chips the big one');
});

test('Breaker Street: shops with their own tunes, a quiet library, and kids nowhere near trouble', () => {
  assert.match(readFileSync(fileURLToPath(new URL('../vault/03_Cassettes_and_Episodes/Town_Life.md', import.meta.url)), 'utf8'), /^status: review$/m);
  const hub = text('scenes/marrow_creek_hub.tscn');
  const tunes = [...hub.matchAll(/^tune = "(\w+)"/gm)].map(([, t]) => t);
  for (const shop of ['rexall', 'doctor', 'diner', 'pizza', 'cone', 'byte', 'zora']) assert.equal(tunes.filter((t) => t === `muzak_${shop}`).length, 1, shop);
  assert.ok(!tunes.some((t) => t.includes('library')));
  const layout = text('scripts/world/town_layout.gd');
  const shops = [...layout.match(/const SHOPS[^=]*= \[([^\]]+)\]/)[1].matchAll(/"(\w+)"/g)].map(([, s]) => s);
  for (const shop of shops) {
    assert.ok(hub.includes(`shop = "${shop}"`), shop);
    assert.ok(text('scripts/world/shop_fittings.gd').includes(`"${shop}": _${shop}()`), shop);
  }
  const titles = [...text('scripts/world/town_signs.gd').match(/const TITLES[\s\S]*?\n\]/)[0].matchAll(/"([^"]+)"/g)].map(([, t]) => t);
  assert.ok(titles.length >= 60 && titles.length <= 72 && new Set(titles).size === titles.length, `${titles.length} titles, all different, on one sheet`);
  assert.ok(text('scripts/world/town_dressing.gd').includes('PEELED EEL'));
  for (const loop of ['kids_run', 'kids_gun', 'gamer', 'ansel', 'sal', 'scooper', 'usher', 'zora', 'card_wheel', 'card_moon', 'card_tower', 'read_nothing', 'look_eel', 'pigeons_fed']) assert.ok(lore.lines[loop], loop);
  assert.match(text('scripts/player/howard.gd'), /if children_about\(\) or/);
  assert.ok(lore.leads.gamer_chat.includes('8:41'));
  assert.ok(!/static var \w+: Dictionary\[[^\]]*ArrayMesh\]/.test(text('scripts/world/mesh_kit.gd') + text('scripts/world/room_kit.gd') + text('scripts/world/spine_atlas.gd')), 'no small meshes kept on the card');
});

test('every business has a tune of its own, and the library has none', () => {
  const hub = text('scenes/marrow_creek_hub.tscn');
  const radios = [...hub.matchAll(/^tune = "(\w+)"\n(?:room = AABB\(([^)]+)\)\n)?/gm)].map(([, tune, room]) => ({ tune, room: room?.split(',').map(Number) }));
  const wanted = { diner: 'muzak_diner', rexall: 'muzak_rexall', doctor: 'muzak_doctor', pizza: 'muzak_pizza', cone: 'muzak_cone', byte: 'muzak_byte', zora: 'muzak_zora', gas: 'muzak_gas' };
  const sums = new Set();
  for (const [shop, tune] of Object.entries(wanted)) {
    const mine = radios.filter((r) => r.tune === tune);
    assert.equal(mine.length, 1, shop);
    assert.ok(mine[0].room, `${shop}'s set knows what room it's in, so walls muffle it`);
    const wav = readFileSync(join(project, `assets/audio/${tune}.wav`));
    assert.ok(wav.length > 300_000, `${tune} is a real loop`);
    sums.add(wav.subarray(44, 40_000).toString('base64'));
  }
  assert.equal(sums.size, 8, 'eight different recordings');
  assert.equal(new Set(radios.map((r) => r.tune)).size, radios.length, 'and nobody shares');
  // The library runs from x 28.4 to 44.6 and z 37.5 to 46.5. No set is in it.
  for (const { tune, room } of radios.filter((r) => r.room)) assert.ok(room[0] >= 44.6 || room[0] + room[3] <= 28.4 || room[2] >= 46.5 || room[2] + room[5] <= 37.5, tune);
  assert.match(text('scripts/world/store_radio.gd'), /muffled_bus/);
  assert.ok(!/muzak|record_|jingle/.test(text('scripts/world/library_hush.gd')));
});

test('past the ends of the street: what shuts each way, what opens it, and nothing on the main line behind a tool', () => {
  assert.match(readFileSync(fileURLToPath(new URL('../vault/03_Cassettes_and_Episodes/Mulberry_and_the_River.md', import.meta.url)), 'utf8'), /^status: review$/m);
  const hub = text('scenes/marrow_creek_hub.tscn');
  for (const gate of ['MulberryBarrier', 'CrossingArm', 'BridgeGate', 'YardGate']) assert.ok(hub.includes(`[node name="${gate}" type="StaticBody3D" parent="Gates"]`), gate);
  assert.match(text('scripts/world/road_barrier.gd'), /after: String = "chat"/);
  assert.match(text('scripts/world/crossing_arm.gd'), /"prybar"/);
  const places = text('scripts/play/case_spine.gd').match(/const PLACES[^=]*= \{([^}]+)\}/)[1];
  for (const locked of ['Gates/', 'ArchiveDoor', 'VacantDoor', 'DinerBoards', 'Tools/']) assert.ok(!places.includes(locked), locked);
  const layout = text('scripts/world/town_layout.gd');
  for (const sector of ['mulberry', 'keystone', 'river']) assert.match(layout, new RegExp(`"${sector}": AABB`), sector);
  assert.ok(text('project.godot').includes('occlusion_culling/use_occlusion_culling=true'));
  for (const house of ['house_1', 'house_2', 'house_3', 'house_414', 'house_5', 'house_6', 'house_7']) assert.ok(lore.lines[house].every((l) => l.who === 'HOWARD') && hub.includes(`line = "${house}"`), house);
  assert.ok(lore.favors.length >= 10);
});

const spineNote = () => readFileSync(fileURLToPath(new URL('../vault/01_Characters/Villain_Hierarchy_and_Syndicate_Spine.md', import.meta.url)), 'utf8').replace(/\r\n/g, '\n');

test('what a fall costs, what mends it, and the doctor\'s small print are the same in the vault and the game', () => {
  const howard = text('scripts/player/howard.gd');
  const n = (name) => Number(howard.match(new RegExp(`const ${name}: float = ([\\d.]+)`))[1]);
  assert.ok(n('DROP') === 3.8 && n('ROOF') > 6.4 && n('ROOF') <= 6.5 && n('PIPE_BAR') === 4.5);
  const state = text('scripts/autoload/case_state.gd');
  assert.match(state, /const MAX_HEALTH_BARS: int = 3\n/);
  const kits = Number(state.match(/const KITS: int = (\d)/)[1]);
  assert.equal(kits, 2);
  const bench = text('scripts/play/machinist_bench.gd');
  assert.match(bench, new RegExp(`"gear": "medkit", "to": ${kits},`));
  const note = readFileSync(fileURLToPath(new URL('../vault/03_Cassettes_and_Episodes/Tools_and_Medicine.md', import.meta.url)), 'utf8');
  for (const words of ['Field First-Aid Packet', "Dr. Squip's Miracle Gel Insoles", 'Stitched Kevlar Under-Vest', 'Clinically cushioned for detectives who leave buildings the wrong way']) assert.ok(bench.includes(words) && note.includes(words), words);
  assert.ok(note.includes('He can carry two') && note.includes('from 3.8 meters') && note.includes('from 6.5 meters'));
  const rig = text('scripts/player/knockout_rig.gd');
  assert.match(rig, /const TAKES: float = 2\.2\n/);
  assert.ok(!/CapsuleMesh|BoxMesh|SphereMesh/.test(rig), 'the hand is the one he has');
  // No two things on one key, bar the ones that are never listening together.
  const input = text('project.godot');
  const key = (action) => [...input.match(new RegExp(`^${action}=\\{[\\s\\S]*?^\\}`, 'm'))[0].matchAll(/"physical_keycode": (\d+)/g)].map(([, k]) => Number(k));
  assert.deepEqual([key('medkit'), key('hint'), key('smoke_pipe')], [[72, 66], [84], [80]]);
});

test('the Style Lab: five presets, one wall to try them on, and the originals never far away', async () => {
  const root = (path) => readFileSync(fileURLToPath(new URL(`../${path}`, import.meta.url)), 'utf8').replace(/\r\n/g, '\n');
  const { PRESETS, differences } = await import('../scripts/render-texture-trials.mjs');
  assert.deepEqual(PRESETS, ['0_raw', 'A_bleach_grit', 'B_sculpted_planes', 'C_inked_cavity', 'D_ps2_crunch']);
  const lab = root('scripts/style_lab.py');
  for (const name of [...PRESETS, 'CUSTOM']) assert.ok(lab.includes(`"${name}"`), name);
  for (const line of ['godot_project/assets/.raw_backup/', 'style_trials/']) assert.ok(root('.gitignore').split('\n').includes(line), line);
  assert.equal(JSON.parse(root('package.json')).scripts['godot:texture-trials'], 'node scripts/render-texture-trials.mjs');
  assert.match(root('CLAUDE.md'), /scripts\/style_lab\.py/);
  const wall = text('tools/style_lineup.gd');
  for (const slot of ['sedan', 'covered_car', 'crate', 'revolver_v1', 'lamp_v1']) assert.ok(wall.includes(`PropLoader.spawn("${slot}"`), slot);
  for (const piece of ['LineupStreet.new()', 'StreetLamp.new()', 'BurnBarrel.new()', 'driver.character_id = "luther_gaines"']) assert.ok(wall.includes(piece), piece);
  assert.match(text('tools/style_lineup.tscn'), /marrow_creek_night\.tres/);
  assert.deepEqual(differences(new Map([['a', '1'], ['b', '1'], ['c', '1']]), new Map([['a', '1'], ['b', '2'], ['d', '1']])), ['b', 'c', 'd']);
});

test('visions: raw to start with, four with twelve knobs each, a file that agrees, and nothing in raw but the game', async () => {
  const root = (path) => readFileSync(fileURLToPath(new URL(`../${path}`, import.meta.url)), 'utf8').replace(/\r\n/g, '\n');
  const { VISIONS, VIEWS, troubles } = await import('../scripts/render-style-trials.mjs');
  const director = text('scripts/visual/vision_director.gd');
  assert.match(director, /^const RAW: String = "0_RAW_STOCK"$/m);
  assert.match(director, /^var current: String = RAW$/m);
  const knobs = [...director.match(/const KNOBS[^=]*= \{\n([\s\S]*?)\n\}/)[1].matchAll(/^\t"(\w+)": \[/gm)].map((m) => m[1]);
  assert.deepEqual(knobs, ['lens_fov', 'arch_massing', 'arch_lean_skew', 'chassis_widen_chop', 'planar_faceting', 'shadow_detail_erasure', 'focal_pool_falloff', 'light_terminator_hardness', 'rim_razor_emphasis', 'hatch_midtone', 'calligraphic_ink_weight', 'haze_slab_stepping']);
  const table = director.match(/const VISIONS[^=]*= \{\n([\s\S]*?)\n\}/)[1];
  const of = (name) => Object.fromEntries([...table.slice(table.indexOf(name)).split('"mood"')[0].matchAll(/"(\w+)": ([\d.]+)/g)].map(([, k, v]) => [k, Number(v)]));
  for (const name of [...VISIONS.slice(1).map((v) => `"${v}"`), 'CUSTOM:']) assert.deepEqual(Object.keys(of(name)).sort(), [...knobs].sort(), name);
  // What was asked for, by name.
  assert.equal(of('"1_CHADEISSON').lens_fov, 44); assert.equal(of('"1_CHADEISSON').arch_massing, 2.4);
  assert.equal(of('"2_BENZAL').lens_fov, 56); assert.equal(of('"2_BENZAL').shadow_detail_erasure, 0.95);
  assert.equal(of('"3_CHISELED').lens_fov, 68); assert.equal(of('"3_CHISELED').planar_faceting, 0.88); assert.equal(of('"3_CHISELED').arch_lean_skew, 0.14);
  assert.equal(of('"4_STARK').hatch_midtone, 1); assert.equal(of('"4_STARK').light_terminator_hardness, 1);
  const recipe = JSON.parse(root('godot_project/vision_recipe.json'));
  for (const knob of knobs) assert.equal(recipe[knob], of('CUSTOM:')[knob], knob);
  // Our own shaders say nothing about any of it until the word is put in.
  for (const name of [...director.match(/const HOOKED[^=]*= \[([^\]]+)\]/)[1].matchAll(/"(\w+)"/g)].map((m) => m[1])) {
    const code = text(`shaders/${name}.gdshader`);
    const bare = code.replace(/#ifdef VISION[\s\S]*?#endif/g, '');
    assert.ok(code !== bare && !/vision_|v_plane|#include/.test(bare), name);
  }
  const globals = text('project.godot').split('[shader_globals]')[1];
  for (const g of ['arch', 'shape', 'light']) assert.match(globals, new RegExp(`vision_${g}=\\{\n"type": "vec4",\n"value": Vector4\\(0, 0, 0, 0\\)`));
  // The two copies of what the street does have to agree.
  const warp = text('shaders/vision_warp.gdshaderinc');
  for (const n of ['0.27 + 1.1', '0.11 - 0.6', '0.62 + 0.4', '53.5', '0.75', '0.22']) { assert.ok(warp.includes(n), n); assert.ok(director.includes(n), n); }
  assert.deepEqual(VIEWS, ['wide', 'closeup']);
  assert.equal(JSON.parse(root('package.json')).scripts['godot:style-trials'], 'node scripts/render-style-trials.mjs');
  assert.deepEqual(troubles('SHADER ERROR: no\nERROR: BUG: Unreferenced static string\nfine'), ['SHADER ERROR: no']);
});

test('the syndicate: a ladder, seven cards and the ledgers go to the game, and the ending stays in the vault', () => {
  const fields = { villains: ['id', 'rung', 'tier', 'name', 'world', 'wants', 'weak', 'knows'], territories: ['world', 'vice', 'place', 'boss', 'alias', 'trade', 'habit', 'blurb', 'built'] };
  for (const [list, keys] of Object.entries(fields)) for (const one of lore[list]) for (const key of keys) assert.ok(one[key] !== undefined && one[key] !== '' && !Number.isNaN(one[key]), `${list} ${one.id ?? one.world}: ${key}`);
  assert.equal(new Set(lore.villains.map((v) => v.id)).size, lore.villains.length);
  assert.deepEqual(['lookout', 'spotter', 'enforcer', 'bruiser', 'foreman'].map((id) => lore.villains.find((v) => v.id === id).tier), [1, 1, 2, 3, 4]);
  assert.deepEqual(lore.territories.map((t) => t.world), [1, 2, 3, 4, 5, 6, 7]);
  assert.deepEqual(lore.territories.map((t) => t.vice).sort(), ['Envy', 'Gluttony', 'Greed', 'Lust', 'Pride', 'Sloth', 'Wrath']);
  assert.deepEqual(lore.territories.filter((t) => t.built).map((t) => t.world), [1]);
  for (const { world, blurb } of lore.territories) assert.ok(blurb.length <= 80 && sentences(blurb) <= 2, `card ${world}`);
  for (const key of ['boss', 'alias', 'trade', 'habit']) assert.equal(lore.territories[0][key], lore.territory[key], key);
  // The road map and the spine name the same vice for the same world.
  const roadmap = readFileSync(fileURLToPath(new URL('../vault/03_Cassettes_and_Episodes/Campaign_Vice_Roadmap.md', import.meta.url)), 'utf8');
  for (const { world, vice } of lore.territories) assert.ok(roadmap.includes(`| ${world} | ${vice} |`), `${world} ${vice}`);
  // Every mark is a number the code asks for by name, and every one it asks for is there.
  const code = readdirSync(join(project, 'scripts'), { recursive: true }).filter((f) => f.endsWith('.gd')).map((f) => text(join('scripts', f))).join('\n');
  const asked = new Set([...code.matchAll(/LoreDB\.ledger\("(\w+)"\)/g)].map(([, id]) => id));
  assert.deepEqual([...asked].sort(), Object.keys(lore.ledgers).sort());
  assert.ok(lore.ledgers.family_cold < lore.ledgers.family_start && lore.ledgers.family_start < lore.ledgers.family_warm);
  // Who is behind the door is in the note, and nowhere a player could find it.
  const ending = spineNote().split('## The door by the hardware store')[1].split('\n## ')[0];
  assert.match(ending, /Captain Lorraine Stokes/);
  const shipped = readFileSync(MIRROR, 'utf8');
  for (const line of ending.split('\n').filter((l) => l.length > 60 && !l.startsWith('|'))) assert.ok(!shipped.includes(line.slice(0, 50)), line.slice(0, 50));
  assert.ok(!/Stokes/.test(JSON.stringify([lore.villains, lore.territories, lore.briefing])));
});

test('Act 1 hands him one name at a time, and the van is on the wrong corner on the wrong night', () => {
  const told = (value) => JSON.stringify(value);
  const known = lore.characters.flatMap((c) => c.name.split(' ')).filter((n) => !['The', 'Big', 'Dr', 'Mayor'].includes(n)).concat('Tunn', 'Lackawan', 'Collector', 'syndicate', 'Noon');
  const saysAny = (value) => [...new Set(known.filter((n) => new RegExp(`\\b${n}\\b`).test(told(value))))];
  assert.deepEqual(saysAny(lore.lines.intro), [], 'nobody is named in the opening');
  const spoken = (talk) => Object.values(talk.beats).flatMap((b) => [...(b.say ?? []), ...(b.replies ?? []).map((r) => r.text)]);
  assert.deepEqual(saysAny(spoken(lore.talks.captain).filter((l) => !l.startsWith('Roarke.'))), ['Tunn']);
  assert.deepEqual(saysAny(spoken(lore.talks.gamer)), []);
  assert.ok(lore.briefing.lines.length === 3 && lore.briefing.who === 'Ambrose Tunn');
  for (const key of ['job', 'where', 'when']) assert.ok(lore.briefing[key], key);
  const chat = lore.talks.gamer.beats.chat.say.join(' ');
  for (const word of ['8:41', 'corner', 'Maroon', 'Tuesday']) assert.ok(chat.includes(word), word);
  assert.ok(lore.leads.gamer_chat.includes('8:41') && lore.leads.gamer_chat.includes("Tunn's van"));
  // It can't have been a Tuesday: none of the three dates is.
  const calendar = readFileSync(fileURLToPath(new URL('../vault/00_Index/Marrow Creek 2026.md', import.meta.url)), 'utf8');
  const nights = [...calendar.matchAll(/^\| ((?:September|October|November) \d+, 2025) \| \[\[(?:Hannah|Nora|Tessa)/gm)].map(([, d]) => new Date(`${d} 12:00 UTC`).getUTCDay());
  assert.equal(nights.length, 3);
  assert.ok(nights.every((d) => d !== 2));
  // Each of those scenes is written down in one place only.
  for (const loop of ['intro']) assert.equal(lore.lines[loop].length, 6);
  const bible = readFileSync(fileURLToPath(new URL('../vault/00_Index/Coal_Creek_Master_Bible.md', import.meta.url)), 'utf8');
  for (const name of ['Villain_Hierarchy_and_Syndicate_Spine', 'Act1_Focused_Pacing_and_Precinct_Script']) assert.match(bible, new RegExp(`\\[\\[${name}[^\\n]*\\(review`), name);
});

test('everybody who speaks has a row in the voice guardrails, and the new ones have a dossier', () => {
  const vault = (path) => readFileSync(fileURLToPath(new URL(`../vault/${path}`, import.meta.url)), 'utf8').replace(/\r\n/g, '\n');
  const page = vault('00_Index/Character_Voice_Guardrails.md');
  assert.match(page, /^status: review$/m);
  // | TAG | Who | Wants | Rhythm | Habit | Never |. A wikilink's own bar is written \\|, and doesn't count.
  const rows = [...page.matchAll(/^\| ([A-Z]+) \| (.+) \|$/gm)].map(([, tag, rest]) => ({ tag, cells: rest.split(/(?<!\\) \| /) }));
  const tags = rows.map((r) => r.tag);
  assert.equal(new Set(tags).size, tags.length, 'one row each');
  for (const { tag, cells } of rows) { assert.equal(cells.length, 5, tag); for (const cell of cells) assert.ok(cell.trim().length > 3, `${tag} has an empty cell`); }
  const speakers = new Set();
  const listen = (value) => {
    if (Array.isArray(value)) value.forEach(listen);
    else if (value && typeof value === 'object') { if (typeof value.who === 'string' && /^[A-Z]+$/.test(value.who)) speakers.add(value.who); Object.values(value).forEach(listen); }
  };
  listen(lore);
  for (const person of Object.keys(lore.talks)) speakers.add(person.toUpperCase());
  assert.ok(speakers.size > 55, String(speakers.size));
  assert.deepEqual([...speakers].filter((who) => !tags.includes(who)).sort(), [], 'each of these needs a dossier, and then a row in Character_Voice_Guardrails');
  for (const [tag, name] of Object.entries({ CAPTAIN: 'Captain Lorraine Stokes', FOREMAN: 'Ambrose Tunn', GAMER: 'Theo Lindqvist', SQUIP: 'Dr Lionel Squip' })) {
    const dossier = vault(`01_Characters/${name}.md`);
    assert.match(dossier, /^status: review$/m, name);
    for (const part of ['Quick facts', 'Early life', 'Working life', 'Things (she|he) says', 'Trivia']) assert.match(dossier, new RegExp(`^## ${part}`, 'm'), `${name}: ${part}`);
    assert.ok(rows.find((r) => r.tag === tag).cells[0].includes(`[[${name}]]`), tag);
  }
  for (const name of ['Hannah', 'Nora', 'Tessa']) assert.ok(!tags.includes(name.toUpperCase()), `nobody writes ${name} a line`);
  assert.match(vault('00_Index/Coal_Creek_Master_Bible.md'), /\[\[Character_Voice_Guardrails\]\] \(review\)/);
});

test('the snug: one password, one right record, and a safe that opens to what Vera says', () => {
  assert.equal(lore.password.length, 3);
  assert.equal(lore.password.filter((p) => p.right).length, 1);
  assert.ok(lore.lines.plate_motto[0].text.includes('No tag overnight'), 'the plate has the password on it');
  assert.equal(lore.records.length, 4);
  assert.equal(lore.records.filter((r) => r.hers).length, 1);
  for (const { id } of lore.records) assert.ok(existsSync(join(project, `assets/audio/${id}.wav`)), id);
  for (const id of ['jingle_wmcp', 'jingle_savings', 'jingle_weather']) assert.ok(existsSync(join(project, `assets/audio/${id}.wav`)), id);
  const words = ['zero', 'one', 'two', 'three', 'four', 'five', 'six', 'seven', 'eight', 'nine', 'ten', 'eleven', 'twelve', 'thirteen', 'fourteen', 'fifteen', 'sixteen', 'seventeen', 'eighteen', 'nineteen'];
  const numbers = text('scripts/world/floor_safe.gd').match(/COMBINATION: Array\[int\] = \[([^\]]+)\]/)[1].split(',').map((n) => words[Number(n)]);
  assert.ok(lore.lines.vera_right.some((l) => l.who === 'VERA' && l.text.toLowerCase().includes(numbers.join(', '))), numbers.join());
  for (const id of ['flirt', 'home']) assert.ok(lore.talks.vera.beats[id], id);
  assert.match(text('scripts/autoload/case_state.gd'), /"vera:flirt":[\s\S]*lust_boss_advantage = true/);
});

test('the road map is a plan: seven vices, five set pieces, all of it under review', () => {
  const note = readFileSync(fileURLToPath(new URL('../vault/03_Cassettes_and_Episodes/Campaign_Vice_Roadmap.md', import.meta.url)), 'utf8');
  assert.match(note, /^status: review$/m);
  for (const vice of ['Gluttony', 'Sloth', 'Greed', 'Pride', 'Lust', 'Envy', 'Wrath']) assert.ok(note.includes(`| ${vice} |`), vice);
  assert.equal([...note.matchAll(/^### \d\. /gm)].length, 5);
  assert.ok(!/hannah|nora|tessa/i.test(note));
});

test('poker dice: played perfectly, the card on the tailgate keeps two or three in the hundred', () => {
  const pays = text('scripts/play/poker_dice_logic.gd').match(/const PAYS: Array\[float\] = \[([^\]]+)\]/)[1].split(',').map(Number);
  assert.equal(pays.length, 7);
  const hand = (dice) => {
    const c = [0, 0, 0, 0, 0, 0];
    for (const d of dice) c[d] += 1;
    c.sort((a, b) => b - a);
    return c[0] === 5 ? 6 : c[0] === 4 ? 5 : c[0] === 3 ? (c[1] === 2 ? 4 : 3) : c[0] === 2 ? (c[1] === 2 ? 2 : 1) : 0;
  };
  const every = (n) => (n ? every(n - 1).flatMap((d) => [0, 1, 2, 3, 4, 5].map((f) => [...d, f])) : [[]]);
  const rest = [0, 1, 2, 3, 4, 5].map(every);
  const known = new Map();
  const worth = (kept) => {
    const key = [...kept].sort().join('');
    if (!known.has(key)) known.set(key, rest[5 - kept.length].reduce((sum, d) => sum + pays[hand([...kept, ...d])], 0) / rest[5 - kept.length].length);
    return known.get(key);
  };
  let back = 0;
  for (const dice of rest[5]) back += Math.max(...Array.from({ length: 32 }, (_, m) => worth(dice.filter((_d, i) => (m >> i) & 1))));
  back /= rest[5].length;
  assert.ok(back > 0.95 && back < 1, String(back));
});
