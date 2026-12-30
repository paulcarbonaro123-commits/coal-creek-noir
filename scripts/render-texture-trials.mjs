// npm run godot:texture-trials: puts each Style Lab preset on the real art, photographs tools/style_lineup.tscn on the graphics card, and lays the pictures side by side in style_trials/.
// The art is put back at the end whatever happens, and every file is checked against the fingerprint it had at the start.
// Needs Godot 4.8 (GODOT, or `godot` on the PATH), a screen, and a Python with numpy and Pillow (PYTHON, or `python`).
import { execFileSync, spawnSync } from 'node:child_process';
import { createHash } from 'node:crypto';
import { cpSync, existsSync, mkdirSync, readFileSync, readdirSync, rmSync } from 'node:fs';
import { dirname, join, relative } from 'node:path';
import { fileURLToPath } from 'node:url';

export const PRESETS = ['0_raw', 'A_bleach_grit', 'B_sculpted_planes', 'C_inked_cavity', 'D_ps2_crunch'];
const ROOT = fileURLToPath(new URL('..', import.meta.url));
const PROJECT = join(ROOT, 'godot_project');
const ASSETS = join(PROJECT, 'assets');
const BACKUP = join(ASSETS, '.raw_backup');
const OUT = join(ROOT, 'style_trials');
const GODOT = process.env.GODOT ?? 'godot';
const PYTHON = process.env.PYTHON ?? 'python';

/** Every file under `folder`, as path to SHA-256. The recordings are left out: nothing here goes near them. */
export function fingerprints(folder, skip = ['.raw_backup', 'audio']) {
  const out = new Map();
  if (!existsSync(folder)) return out;
  for (const entry of readdirSync(folder, { recursive: true, withFileTypes: true })) {
    const path = join(entry.parentPath, entry.name);
    const name = relative(folder, path).replaceAll('\\', '/');
    if (entry.isFile() && !skip.some((s) => name.startsWith(`${s}/`))) out.set(name, createHash('sha256').update(readFileSync(path)).digest('hex'));
  }
  return out;
}

/** What is different: changed, gone or new. */
export function differences(before, after) {
  return [...new Set([...before.keys(), ...after.keys()])].filter((name) => before.get(name) !== after.get(name)).sort();
}

function run(command, args, limit = 600_000) {
  const done = spawnSync(command, args, { cwd: ROOT, encoding: 'utf8', timeout: limit, maxBuffer: 1 << 28 });
  const said = `${done.stdout ?? ''}${done.stderr ?? ''}`;
  if (done.error || done.status !== 0) throw new Error(`${command} ${args.join(' ')}: ${done.error?.message ?? `exit ${done.status}`}\n${said.split('\n').slice(-15).join('\n')}`);
  return said;
}
const lab = (...args) => console.log(run(PYTHON, ['scripts/style_lab.py', ...args]).trim());
const bringIn = () => run(GODOT, ['--headless', '--path', PROJECT, '--import']);
const git = (...args) => execFileSync('git', args, { cwd: ROOT, encoding: 'utf8' }).trim();

/** An old backup would put old art back over new. Tracked art that git calls clean is the truth, so the backup follows it. */
function freshenBackup(now) {
  const tracked = new Set(git('ls-files', 'godot_project/assets').split('\n').map((f) => f.replace('godot_project/assets/', '')));
  for (const [name, print] of fingerprints(BACKUP, [])) {
    if (now.get(name) === print) continue;
    if (now.has(name) && !tracked.has(name)) throw new Error(`${name} isn't in git and doesn't match its copy in .raw_backup. If the one in assets/ is right, delete the copy. If it isn't, run: python scripts/style_lab.py --restore`);
    if (now.has(name)) cpSync(join(ASSETS, name), join(BACKUP, name), { preserveTimestamps: true });
    else rmSync(join(BACKUP, name));
    console.log(`backup brought up to date: ${name}`);
  }
}

function main() {
  const dirty = git('status', '--porcelain', '--', 'godot_project/assets');
  if (dirty) throw new Error(`godot_project/assets has changes in it. Commit them, or put the art back with: python scripts/style_lab.py --restore\n${dirty}`);
  const before = fingerprints(ASSETS);
  freshenBackup(before);
  mkdirSync(OUT, { recursive: true });
  let trouble = null;
  try {
    for (const preset of PRESETS) {
      const began = Date.now();
      lab('--preset', preset);
      bringIn();
      const said = run(GODOT, ['--path', PROJECT, 'res://tools/style_lineup.tscn', '--', OUT, preset, '--fresh'], 120_000);
      const wrong = said.split('\n').filter((l) => /^(SCRIPT |SHADER |USER )?ERROR|could not take/.test(l));
      if (wrong.length) throw new Error(wrong.slice(0, 8).join('\n'));
      console.log(`${preset}: ${Math.round((Date.now() - began) / 1000)} s`);
    }
    console.log(run(PYTHON, ['scripts/style-sheets.py', OUT, ...PRESETS]).trim());
  } catch (e) {
    trouble = e;
  } finally {
    lab('--restore');
    bringIn();
  }
  const left = differences(before, fingerprints(ASSETS));
  if (left.length) throw new Error(`the art did not come back as it was:\n${left.slice(0, 20).join('\n')}${trouble ? `\n\nand before that: ${trouble.message}` : ''}`);
  console.log(`all ${before.size} files are as they were`);
  if (trouble) throw trouble;
}

if (process.argv[1] && fileURLToPath(import.meta.url) === process.argv[1]) {
  // Ctrl+C reaches the children too. They stop, the loop falls into `finally`, and the art goes back.
  process.on('SIGINT', () => {});
  try { main(); } catch (e) { console.error(e.message); process.exitCode = 1; }
}
