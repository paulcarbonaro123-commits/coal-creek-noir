// npm run godot:foley: fetches the CC0 recordings that the game's groans, punches, ravens, songbirds and suppers are cut from, and cuts them.
// The cuts are in git, in godot_project/assets/audio/foley/. This is only needed again to change one: the numbers are in scripts/cut-foley.py.
// Every pack is from OpenGameArt and marked CC0. Each is checked against the fingerprint below before it's opened, so it can't have turned into something else.
// The packs go in .voices/foley/, which is not in git, and it borrows the Python that `npm run godot:voices` sets up.
import { createHash } from 'node:crypto';
import { execFileSync, spawnSync } from 'node:child_process';
import { existsSync, mkdirSync, readFileSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { python } from './godot-voices.mjs';

const FROM = 'https://opengameart.org/sites/default/files/';
/** Folder: its page on OpenGameArt, who recorded it, and its files with their SHA-256. */
export const PACKS = {
  pain: { page: 'pain-sounds-by-emopreben', by: 'EmoPreben', files: { 'painsounds.zip': '4b7b0567901ee8dc8c44ed0b595bf3ac2ce761eb153e730e0244d482e8830352' } },
  strain: { page: '15-vocal-male-strainhurtpainjump-sounds', by: 'qubodup', files: { 'slightscreams.7z': '3220b234efed17305bef05fe82c5d2e2b38302ae02b0d188021af9b045499a1e' } },
  grunts: { page: 'grunts-male-death-and-pain', by: 'thebardofblasphemy', files: { 'death%20pain%20grunts.wav': '3f00fba827f20ff9ccea1bc07d2c21ab8d3a36e81b48a6005cf8459f02779586' } },
  hits: { page: '37-hitspunches', by: 'qubodup (Independent.nu)', files: { 'independent_nu_ljudbank-hits_and_punches.7z': '641c65d2e1a00002171c23e2c6fa14e925ae4c12db09d3f79d130a4538916032' } },
  caw: { page: 'crow-caw', by: 'zeroisnotnull', files: { 'crow_caw.wav': 'bba22883209b435905471d057160f1badae59b89a62e9a8b3199d7e327b17339' } },
  crows: { page: 'crows-singing', by: 'IgnasD', files: { 'Crows.ogg': 'c2ac86edfe858402a5440488ad8bfa17921e2f4831b58facb544a928f20c3cad' } },
  birds: { page: 'ambient-bird-sounds', by: 'isaiah658', files: { 'birds-isaiah658_0.ogg': '359e4e3f9da9d75aac64cede511c7e3ef8b461f9d9f8c230f8f80e44c4b3e35f' } },
  yard: { page: 'bird-chirping-sounds', by: 'syncopika', files: { 'birdchirping071414.wav': 'bc6e28bd823b653b2abf3384d4147718603af6bcd98e26166345df71a61eeb08' } },
  tito: { page: '7-eating-crunches', by: 'StarNinjas', files: { 'crunch_-_tito.zip': '92017d0e4130d5b3fb4622ae9c17f4b4c099f5fdd08ea7c3322cea9e0b81f85f' } },
  cucumber: { page: 'crunch-sounds-cucumber', by: 'cogitollc', files: {
    'crunch_1_0.ogg': '46db1080f2c53217a2e7e88e3b886a1ff5df935d3a511922cfcb6748eb1e3340',
    'crunch_3_0.ogg': '53f17609f58ec91b610cb8815bc79fd26f9f129ae33fb7f7756cfc6392ef4cef',
    'crunch_4_0.ogg': '4ba4aa6df1b73658dbe5f650971e0581fa7299c055b927153e3e90115a1d7cd5',
    'crunch_5_0.ogg': '388541f8bbc54e63bc577810e2d617da5f8c3a9c5b86ed695454b32d265e6e5d',
    'crunch_6_0.ogg': 'c27034306379dc46327e7a131829b051c7ed7400dbbf5cacd853eba5ca89fdf8',
  } },
  drink: { page: 'liquid-bottle-drink-set', by: 'qubodup', files: { 'qubodup-bottle-and-drink-sounds.7z': '6d2b9dade6ff4c20cbe2b2a7c405cd219b901bfce7045b28f5ba8b8683c7a5e7' } },
  // 142 MB, for two files in it. Only that folder is unpacked.
  owlish: { page: 'sound-effects-pack', by: 'OwlishMedia', only: 'Human', files: { 'Owlish%20Media%20Sound%20Effects.zip': '57d7059fe2c0ea5f47c7554ace22a538ea22ab40bfc0906b71aa259afffd3d18' } },
  cutlery: { page: 'cutlery-sounds', by: 'TinyWorlds', files: {
    'cup_on_table_01.ogg': '1c57e37924e85a24ef7722f553522b32027142013afcb7e87f5f01bfed31d3c3',
    'fork_on_dish_01.ogg': '6d0015a87360bab3c2374922bc68b92786e5ef24941b25e32627645657c62286',
    'fork_on_dish_03.ogg': 'd475aa496db167beb24a2373c9d4d0d4bbc352852e67838835652145899621af',
    'pick_cutlery_01.ogg': '91b4b1331b1e1a26a1766e4b6ae443259d084db14ce33cbd78b5905a80e0d305',
  } },
};

const root = fileURLToPath(new URL('..', import.meta.url));
const HOME = join(root, '.voices', 'foley');

async function fetchPack(name, { files, only }) {
  const folder = join(HOME, name);
  mkdirSync(folder, { recursive: true });
  for (const [file, print] of Object.entries(files)) {
    const path = join(folder, decodeURIComponent(file).replaceAll(' ', '_'));
    if (!existsSync(path)) {
      const answer = await fetch(FROM + file, { headers: { 'User-Agent': 'cc0-asset-fetch/1.0' } });
      if (!answer.ok) throw new Error(`${file}: ${answer.status}`);
      const bytes = Buffer.from(await answer.arrayBuffer());
      const got = createHash('sha256').update(bytes).digest('hex');
      if (got !== print) throw new Error(`${file} isn't the file it used to be (${got}). Look at it, and its license, before changing the fingerprint.`);
      writeFileSync(path, bytes);
    } else if (createHash('sha256').update(readFileSync(path)).digest('hex') !== print) throw new Error(`${path} has been changed. Delete it and run this again.`);
    // Windows and macOS have a tar that opens zip and 7z. Linux needs bsdtar.
    if (/\.(zip|7z)$/.test(file)) execFileSync(process.platform === 'win32' ? join(process.env.SystemRoot ?? 'C:/Windows', 'System32/tar.exe') : process.platform === 'darwin' ? 'tar' : 'bsdtar', ['-xf', path, '-C', folder, ...(only ? [only] : [])]);
  }
}

if (process.argv[1] === fileURLToPath(import.meta.url)) {
  await Promise.all(Object.entries(PACKS).map(([name, pack]) => fetchPack(name, pack)));
  const run = spawnSync(python(), ['-I', join(root, 'scripts/cut-foley.py'), HOME, join(root, 'godot_project/assets/audio/foley')], { stdio: 'inherit' });
  process.exit(run.status ?? 1);
}
