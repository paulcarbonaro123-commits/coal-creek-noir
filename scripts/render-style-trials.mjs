// npm run godot:style-trials: photographs tools/style_lineup.tscn on the graphics card under each of VisionDirector's visions, and lays the pictures side by side, 1920x1080 each, on
// style_trials/VISION_SHEET_WIDE.jpg and VISION_SHEET_CLOSEUP.jpg. Under a minute. It changes nothing: a vision is worked out as it's drawn, and the art isn't touched.
// Names after `--` for only some of them: npm run godot:style-trials -- 0_RAW_STOCK CUSTOM
// (The older trials, of what scripts/style_lab.py does to the textures themselves, are npm run godot:texture-trials.)
// Needs Godot 4.8 (GODOT, or `godot` on the PATH), a screen, and a Python with Pillow (PYTHON, or `python`).
import { spawnSync } from 'node:child_process';
import { existsSync, mkdirSync, rmSync, statSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';
import { fileURLToPath } from 'node:url';

export const VISIONS = ['0_RAW_STOCK', '1_CHADEISSON_MONOLITH', '2_BENZAL_CHIAROSCURO', '3_CHISELED_EXPRESSIONIST', '4_STARK_GRAPHIC_CUTOUT'];
export const VIEWS = ['wide', 'closeup'];
const ROOT = fileURLToPath(new URL('..', import.meta.url));
const OUT = join(ROOT, 'style_trials');
const GODOT = process.env.GODOT ?? 'godot';
const PYTHON = process.env.PYTHON ?? 'python';

/** What went wrong in Godot's output. Leftovers at exit are its own business. */
export const troubles = (said) => said.split('\n').filter((l) => /^(SCRIPT |SHADER |USER )?ERROR|^WARNING: VisionDirector|could not take/.test(l) && !/BUG: Unreferenced|PagedAllocator|at exit/.test(l));

function run(command, args) {
  const done = spawnSync(command, args, { cwd: ROOT, encoding: 'utf8', timeout: 180_000, maxBuffer: 1 << 28 });
  const said = `${done.stdout ?? ''}${done.stderr ?? ''}`;
  if (done.error || done.status !== 0) throw new Error(`${command}: ${done.error?.message ?? `exit ${done.status}`}\n${said.split('\n').slice(-15).join('\n')}`);
  return said;
}

function main(wanted) {
  mkdirSync(OUT, { recursive: true });
  const pictures = wanted.flatMap((vision) => VIEWS.map((view) => join(OUT, `${vision}_${view}.png`)));
  // Last time's pictures can't be taken for this time's.
  for (const picture of pictures) rmSync(picture, { force: true });
  const said = run(GODOT, ['--path', join(ROOT, 'godot_project'), 'res://tools/style_lineup.tscn', '--', OUT, ...wanted, '--fresh']);
  const wrong = troubles(said);
  if (wrong.length) throw new Error(wrong.slice(0, 8).join('\n'));
  const missing = pictures.filter((picture) => !existsSync(picture) || statSync(picture).size < 50_000);
  if (missing.length) throw new Error(`no picture:\n${missing.join('\n')}`);
  const knobs = Object.fromEntries([...said.matchAll(/^KNOBS (\{.*\})\s*$/gm)].map(([, json]) => JSON.parse(json)).map(({ vision, knobs: k }) => [vision, k]));
  writeFileSync(join(OUT, 'vision_knobs.json'), JSON.stringify(knobs, null, 2));
  console.log(run(PYTHON, ['scripts/vision-sheets.py', OUT, ...wanted]).trim());
}

if (process.argv[1] && fileURLToPath(import.meta.url) === process.argv[1]) {
  try { main(process.argv.length > 2 ? process.argv.slice(2) : VISIONS); } catch (e) { console.error(e.message); process.exitCode = 1; }
}
