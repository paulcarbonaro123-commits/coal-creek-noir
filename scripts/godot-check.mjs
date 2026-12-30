// npm run godot:check: the headless gate for godot_project/. Needs Godot 4.8 as `godot` on the PATH, or its console exe in the GODOT variable.
// Import, load every file, then play the smoke parts side by side. Any engine or script error in the output is a failure, whatever the exit code says.
import { spawn } from 'node:child_process';
import { availableParallelism } from 'node:os';
import { fileURLToPath } from 'node:url';

const GODOT = process.env.GODOT ?? 'godot';
const project = fileURLToPath(new URL('../godot_project', import.meta.url));
const PARTS = ['own_business', 'opening', 'spine_and_gus', 'stamina_and_physics', 'grip_and_coffee', 'bricks_and_glass', 'visions', 'tiers_and_ledgers', 'bar_and_locks', 'camp_crew', 'travel', 'poker', 'camp_walk', 'camp_tapes', 'camp_favors', 'camp_bench', 'chase', 'hints', 'favors', 'locals', 'arm', 'save', 'detective_kit', 'weather', 'goon', 'climbing', 'wires', 'gunfire', 'bench', 'dice', 'voices', 'foley', 'precinct_and_heat', 'health_and_tools', 'falls_and_pipe', 'town_life', 'outer_districts', 'syndicate', 'movement', 'clinic', 'gate', 'clutter', 'tapes', 'kick', 'table', 'menus', 'art'];
const AT_ONCE = Math.max(2, Math.min(8, Math.floor(availableParallelism() / 2)));
const LIMIT = 120_000;

function godot(label, args) {
  return new Promise((done) => {
    const run = spawn(GODOT, ['--headless', '--path', project, ...args], { stdio: ['ignore', 'pipe', 'pipe'] });
    let out = '';
    const clock = setTimeout(() => { out += '\nERROR: took too long'; run.kill(); }, LIMIT);
    for (const pipe of [run.stdout, run.stderr]) pipe.on('data', (d) => { out += d; });
    run.on('error', (e) => { clearTimeout(clock); done({ label, ok: false, out: `ERROR: could not start "${GODOT}": ${e.message}. Set GODOT to the console exe.` }); });
    run.on('close', (code) => { clearTimeout(clock); done({ label, ok: code === 0 && !/^(SCRIPT |SHADER |USER )?ERROR|^FAIL|^BROKEN/m.test(out), out }); });
  });
}
function report({ label, ok, out }) {
  const said = out.split('\n').filter((l) => /smoke \[|load_all:/.test(l)).join(' ').trim();
  console.log(`${ok ? 'ok  ' : 'FAIL'} ${label}${said ? `   ${said}` : ''}`);
  if (!ok) console.log(out.split('\n').filter((l) => /ERROR|FAIL|BROKEN|at:|\[\d\]/.test(l)).slice(0, 20).join('\n'));
  return ok;
}

let good = report(await godot('import', ['--import']));
good = report(await godot('load every file', ['res://tests/load_all.tscn', '--', '--fresh'])) && good;
if (!good) {
  console.log('Not playing it until every file loads.');
  process.exit(1);
}
const waiting = [...PARTS];
await Promise.all(Array.from({ length: AT_ONCE }, async () => {
  while (waiting.length) {
    const part = waiting.shift();
    good = report(await godot(`play: ${part}`, ['--fixed-fps', '60', 'res://tests/smoke.tscn', '--', part, '--fresh'])) && good;
  }
}));
process.exit(good ? 0 : 1);
