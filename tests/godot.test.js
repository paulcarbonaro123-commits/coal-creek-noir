// The desktop version: its copy of the lore agrees with the vault, its lines keep the house rules, and nobody is built out of boxes. Needs no Godot.
import test from 'node:test';
import assert from 'node:assert/strict';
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

test('people the vault already knows only say what they already say', () => {
  const known = new Set([...LUTHER_ASIDES, ...DEVIN_ASIDES, ...ARGUMENT.map((l) => l.text), ...Object.values(BARKS.lookout).flat(), ...lore.characters.flatMap((c) => c.sayings)]);
  for (const { who, text: said } of Object.values(lore.lines).flat()) {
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
