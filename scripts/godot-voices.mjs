// npm run godot:voices: speaks every line in lore.json, on this computer, with an open-source neural voice. Nothing is sent anywhere.
// The first run makes .voices/ (a Python venv and the voice model, about 700 MB) and takes a while. After that only new or changed lines are spoken.
// The recordings go in godot_project/assets/audio/vo/, which is not in git. Without them the game is the same game with subtitles.
//   npm run godot:voices                    everything that's missing
//   npm run godot:voices -- --only CAPTAIN  one person, or several: CAPTAIN,STAN
//   npm run godot:voices -- --force         all of it again, after changing scripts/voice-cast.json
//   npm run godot:voices -- --engine piper  the fallback, on purpose
import { createHash } from 'node:crypto';
import { execFileSync, spawnSync } from 'node:child_process';
import { existsSync, mkdirSync, readFileSync, readdirSync, rmSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';
import { fileURLToPath } from 'node:url';

const root = fileURLToPath(new URL('..', import.meta.url));
export const VOICES = join(root, 'godot_project', 'assets', 'audio', 'vo');
const HOME = join(root, '.voices');
/** The name of a recording. VoiceBank.key() in voice_bank.gd works out the same one. */
export const key = (who, text) => createHash('sha1').update(`${who}|${text}`).digest('hex').slice(0, 16);

/** Everything anybody in the desktop version can say out loud, once each: { who, text }. */
export function spokenLines(lore) {
  const out = new Map();
  const add = (who, text) => { if (text) out.set(key(who, text), { who, text }); };
  for (const set of Object.values(lore.lines)) for (const { who, text } of set) if (who !== 'LOCAL') add(who, text);
  for (const tape of lore.tapes) for (const { who, text } of tape.lines ?? []) add(who, text);
  for (const [person, talk] of Object.entries(lore.talks)) {
    const who = person.toUpperCase();
    add(who, talk.back);
    add(who, talk.left);
    for (const beat of Object.values(talk.beats)) {
      for (const said of beat.say ?? []) typeof said === 'string' ? add(who, said) : add(said.who.toUpperCase(), said.text);
      for (const reply of beat.replies ?? []) add('HOWARD', reply.text);
    }
  }
  for (const [person, all] of Object.entries(lore.evidence)) for (const q of all) { add('HOWARD', q.ask); q.say.forEach((said) => add(person.toUpperCase(), said)); }
  for (const { line } of lore.pockets) add('HOWARD', line);
  for (const { say } of lore.password) add('HOWARD', say);
  // The odd things anybody might say, in the mouth of whoever might say them: see StreetNPC.
  for (const who of lore.odd_voices ?? []) for (const { text } of lore.lines.rare_bother) add(who, text);
  return out;
}

export function python() {
  const exe = join(HOME, 'venv', process.platform === 'win32' ? 'Scripts/python.exe' : 'bin/python');
  if (!existsSync(exe)) {
    console.log('Making .voices/venv ...');
    mkdirSync(HOME, { recursive: true });
    const system = [process.env.PYTHON, 'python3', 'python'].filter(Boolean).find((p) => spawnSync(p, ['--version']).status === 0);
    if (!system) throw new Error('Needs Python 3.10 to 3.13. Put it on the PATH, or set PYTHON.');
    execFileSync(system, ['-m', 'venv', join(HOME, 'venv')], { stdio: 'inherit' });
    execFileSync(exe, ['-m', 'pip', 'install', '-q', 'kokoro-onnx==0.7.0', 'soundfile==0.14.0'], { stdio: 'inherit' });
  }
  return exe;
}

if (process.argv[1] === fileURLToPath(import.meta.url)) {
  const args = process.argv.slice(2);
  const lines = spokenLines(JSON.parse(readFileSync(join(root, 'godot_project/data/lore.json'), 'utf8')));
  mkdirSync(VOICES, { recursive: true });
  mkdirSync(HOME, { recursive: true });
  // A line that has been rewritten leaves its old recording behind.
  for (const file of readdirSync(VOICES)) if (/^[0-9a-f]{16}\.ogg(\.import)?$/.test(file) && !lines.has(file.slice(0, 16))) rmSync(join(VOICES, file));
  const list = join(HOME, 'lines.json');
  writeFileSync(list, JSON.stringify([...lines].map(([id, line]) => ({ id, ...line }))));
  const run = spawnSync(python(), [join(root, 'scripts/generate-voices.py'), '--lines', list, '--cast', join(root, 'scripts/voice-cast.json'), '--models', HOME, '--out', VOICES, ...args], { stdio: 'inherit' });
  process.exit(run.status ?? 1);
}
