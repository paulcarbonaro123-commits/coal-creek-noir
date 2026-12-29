// npm run godot:sketchfab: fetches the CC-BY and CC0 models in PICKS from Sketchfab into godot_project/assets/models/props/, and writes who made them into
// CREDITS_OTHERS.md. Needs SKETCHFAB_TOKEN in .env, which is never in git. Files already there are kept: add --force to fetch them again.
//
//   npm run godot:sketchfab -- --search "rusty dumpster" --out some/folder    lists what the rules allow, and saves a thumbnail of each to look at first
//
// The rules: free to pass on (CC0 or CC-BY, nothing else), textured, under 35,000 triangles and 35 MB, and not made to look like a toy.
import { existsSync, mkdirSync, readFileSync, writeFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { inflateRawSync } from 'node:zlib';

const API = 'https://api.sketchfab.com/v3';
const HEADERS = { 'User-Agent': 'cc-asset-fetch/1.0' };
const ROOT = fileURLToPath(new URL('..', import.meta.url));
const ASSETS = join(ROOT, 'godot_project/assets');
const FORCE = process.argv.includes('--force');
export const LICENSES = { cc0: 'CC0 1.0', by: 'CC BY 4.0' };
const LICENSE_URL = { cc0: 'https://creativecommons.org/publicdomain/zero/1.0/', by: 'https://creativecommons.org/licenses/by/4.0/' };
const MOST_TRIANGLES = 35_000;
const MOST_BYTES = 35 * 1024 * 1024;
const NOT_THESE = /low[- _]?poly|cartoon|styli[sz]ed|voxel|anime|\btoy\b|minecraft|roblox|psx|ps1|hand-?painted/i;

/** Slot in AssetManifest: the model's id on Sketchfab. Each one was looked at before it was put here. */
export const PICKS = {
  sedan_howard: '54df31d432c040849ee98d1c505292d5', sedan: '000b76f2b03e44e8ab44e1a1614be0f4', sedan_b: 'eadf0e3171d74e4999e37898f95578c8',
  dumpster: '5e5dbdc9bc25410792f8d25904ba674d', payphone: '69d575b1beb04b13ac4208a715319a9c', machinist_bench: '30c3115341f342718e8245ea0b941348',
  pine: 'fbd656918d5e4126b82c7b41432aff5f', brazier: '0ca02f79407448a5b37bf7983927390e', snowblower: '9cd0755017a84d4d81cb729944f7d26c',
  cassette: '21e23f5fe0714a98a1b76b4f6ae4eb9c', radio: 'df04a7c17b374a50b5290e64d8a12022', cinderblock: '2358b37cb7d142dca00aff66c678f5cd',
  // New Marrow Creek
  pallet: '8438e579f94a4ffb820ebdcec418b98e', log_pile: '0bad9fd158ab4cc187857609f710a440', firewood: '393e8b83dfdc455fa4f03dbd4f116e0c',
  fallen_log: 'c65a00ca4a174653beb4c59cb42b9143', shack: '4698d6d9b2c444dca5cc78637e0dfd90', tarp_pallets: 'f0eb9522edf14d94baf9f748f3a2e843',
  tarp_box: '3d6db5ba7bb54b358e2e13f4ce6334af', tent: 'd401552b1f414652a6220f18cc35217f', bogie: '9d446fa31b4b4b7886b9f7383c928c7f',
  lathe: 'eb9675abf3594d17b9a3d3729844c3c1', howard_arm: 'a34b6d0ddc774744bc3567d6afc0878f',
  // Milestone 2.5
  raven: 'acd1ecb2ea1c4dabb870be5811dacb16', turntable: 'f6a2118819ba43d5a2085481b6d09e01', safe: '196cf0d3d5094b50874dbf51064a7d3e',
  briar_pipe: '03dbb50a9b4941f1a415216705aacb6c', whiskey_barrel: 'cf0b102f7e7d4aa0a0e41f6aae2361f7',
};

const wait = (ms) => new Promise((r) => setTimeout(r, ms));
async function get(url, headers = {}) {
  for (let go = 0; ; go++) {
    const r = await fetch(url, { headers: { ...HEADERS, ...headers } });
    if (r.ok) return r;
    // The message never carries the address: a signed link is as good as a key.
    if (r.status !== 429 || go > 4) throw new Error(`${new URL(url).host} said ${r.status}`);
    await wait(4000 * (go + 1));
  }
}

function token() {
  const file = join(ROOT, '.env');
  const found = process.env.SKETCHFAB_TOKEN ?? (existsSync(file) ? readFileSync(file, 'utf8').match(/^SKETCHFAB_TOKEN=(\S+)/m)?.[1] : undefined);
  if (!found) throw new Error('No SKETCHFAB_TOKEN. Put it in .env at the top of the project');
  return found;
}

/** Why a model can't be used, or '' if it can. */
export function refusal(m) {
  const license = m.license?.slug ?? (/zero|cc0/i.test(m.license?.label ?? '') ? 'cc0' : /^CC Attribution$/i.test(m.license?.label ?? '') ? 'by' : m.license?.label);
  if (!LICENSES[license]) return `license: ${license}`;
  if (!m.isDownloadable) return 'not downloadable';
  if (m.faceCount > MOST_TRIANGLES) return `${m.faceCount} triangles`;
  if ((m.archives?.glb?.textureCount ?? m.archives?.gltf?.textureCount ?? 1) === 0) return 'no textures';
  if ((m.archives?.glb?.size ?? m.archives?.gltf?.size ?? 0) > MOST_BYTES) return 'too big';
  const words = [m.name, ...(m.tags ?? []).map((t) => t.name)].join(' ');
  return NOT_THESE.test(words) ? `style: ${words.match(NOT_THESE)[0]}` : '';
}

async function search(q, out) {
  mkdirSync(out, { recursive: true });
  const seen = new Map();
  for (const license of Object.keys(LICENSES)) {
    let next = `${API}/search?${new URLSearchParams({ type: 'models', downloadable: 'true', q, licenses: license, max_face_count: String(MOST_TRIANGLES), count: '24' })}`;
    for (let page = 0; next && page < 2; page++) {
      const found = await (await get(next)).json();
      for (const m of found.results) if (!refusal({ license: { slug: license }, ...m, ...{ license: { slug: license } } })) seen.set(m.uid, { ...m, slug: license });
      next = found.next;
    }
  }
  const best = [...seen.values()].slice(0, 24);
  const list = await Promise.all(best.map(async (m) => {
    const small = m.thumbnails.images.filter((i) => i.width >= 256).sort((a, b) => a.width - b.width)[0];
    writeFileSync(join(out, `${m.uid}.jpg`), Buffer.from(await (await get(small.url)).arrayBuffer()));
    return { uid: m.uid, name: m.name, by: m.user.displayName, license: m.slug, faces: m.faceCount, mb: +((m.archives?.glb?.size ?? 0) / 1048576).toFixed(1), textures: m.archives?.glb?.textureCount, textureSize: m.archives?.glb?.textureMaxResolution };
  }));
  writeFileSync(join(out, 'list.json'), JSON.stringify(list, null, 1));
  console.log(`${q}: ${list.length} left to look at`);
}

/** One file out of a zip, or all of them: name to bytes. Enough for what Sketchfab packs. */
export function unzip(data) {
  const out = new Map();
  let end = data.length - 22;
  while (end >= 0 && data.readUInt32LE(end) !== 0x06054b50) end--;
  if (end < 0) throw new Error('not a zip');
  let at = data.readUInt32LE(end + 16);
  for (let i = data.readUInt16LE(end + 10); i > 0; i--) {
    const [method, size, name, extra, note, from] = [data.readUInt16LE(at + 10), data.readUInt32LE(at + 20), data.readUInt16LE(at + 28), data.readUInt16LE(at + 30), data.readUInt16LE(at + 32), data.readUInt32LE(at + 42)];
    const path = data.toString('utf8', at + 46, at + 46 + name);
    const body = from + 30 + data.readUInt16LE(from + 26) + data.readUInt16LE(from + 28);
    const raw = data.subarray(body, body + size);
    if (!path.endsWith('/')) out.set(path, method === 8 ? inflateRawSync(raw) : raw);
    at += 46 + name + extra + note;
  }
  return out;
}

/** A glTF and its files, as one .glb. Nothing in a zip decides where anything is written. */
export function pack(files) {
  const main = [...files.keys()].find((f) => f.endsWith('.gltf'));
  const base = main.slice(0, main.lastIndexOf('/') + 1);
  const gltf = JSON.parse(files.get(main).toString('utf8'));
  const parts = [];
  let length = 0;
  const add = (bytes) => { const at = length; const pad = (4 - (bytes.length % 4)) % 4; parts.push(bytes, Buffer.alloc(pad)); length += bytes.length + pad; return at; };
  const starts = gltf.buffers.map((b) => add(files.get(base + decodeURIComponent(b.uri))));
  for (const view of gltf.bufferViews) { view.byteOffset = (view.byteOffset ?? 0) + starts[view.buffer]; view.buffer = 0; }
  for (const image of gltf.images ?? []) {
    if (!image.uri) continue;
    const bytes = files.get(base + decodeURIComponent(image.uri));
    image.bufferView = gltf.bufferViews.push({ buffer: 0, byteOffset: add(bytes), byteLength: bytes.length }) - 1;
    image.mimeType = bytes[0] === 0x89 ? 'image/png' : 'image/jpeg';
    delete image.uri;
  }
  gltf.buffers = [{ byteLength: length }];
  const text = Buffer.from(JSON.stringify(gltf));
  const json = Buffer.concat([text, Buffer.alloc((4 - (text.length % 4)) % 4, 0x20)]);
  const head = Buffer.alloc(20);
  head.writeUInt32LE(0x46546c67, 0); head.writeUInt32LE(2, 4); head.writeUInt32LE(28 + json.length + length, 8); head.writeUInt32LE(json.length, 12); head.writeUInt32LE(0x4e4f534a, 16);
  const mid = Buffer.alloc(8);
  mid.writeUInt32LE(length, 0); mid.writeUInt32LE(0x004e4942, 4);
  return Buffer.concat([head, json, mid, ...parts]);
}

async function fetchPick(slot) {
  const uid = PICKS[slot];
  const about = await (await get(`${API}/models/${uid}`)).json();
  const no = refusal(about);
  if (no) throw new Error(no);
  const license = about.license.slug ?? (/zero|cc0/i.test(about.license.label) ? 'cc0' : 'by');
  const credit = { slot, name: about.name, url: `https://sketchfab.com/3d-models/${uid}`, by: about.user.displayName, page: about.user.profileUrl, license };
  const path = join(ASSETS, 'models/props', `${slot}.glb`);
  if (!FORCE && existsSync(path)) return { credit, said: 'kept' };
  const links = await (await get(`${API}/models/${uid}/download`, { Authorization: `Token ${token()}` })).json();
  const link = links.glb ?? links.gltf;
  if (!link) throw new Error('no glb or gltf offered');
  if (link.size > MOST_BYTES) throw new Error(`${(link.size / 1048576).toFixed(0)} MB`);
  let data = Buffer.from(await (await get(link.url)).arrayBuffer());
  if (data.length > MOST_BYTES) throw new Error('bigger than it said');
  if (!links.glb) data = pack(unzip(data));
  if (data.readUInt32LE(0) !== 0x46546c67) throw new Error('not a .glb');
  mkdirSync(dirname(path), { recursive: true });
  writeFileSync(path, data);
  return { credit, said: `${about.name}, ${about.faceCount} triangles, ${(data.length / 1048576).toFixed(1)} MB` };
}

const clean = (s) => s.replace(/[|\[\]\n\r<>]/g, ' ').replace(/\s+/g, ' ').trim();
const row = (c) => `| \`models/props/${c.slot}.glb\` | [${clean(c.name)}](${c.url}) | [${clean(c.by)}](${c.page}) | [${LICENSES[c.license]}](${LICENSE_URL[c.license]}) |`;

if (process.argv[1] === fileURLToPath(import.meta.url)) {
  const asked = process.argv.indexOf('--search');
  if (asked > 0) {
    const out = process.argv.indexOf('--out');
    await search(process.argv[asked + 1], out > 0 ? process.argv[out + 1] : 'sketchfab-search');
  } else {
    let failed = 0;
    const credits = [];
    for (const slot of Object.keys(PICKS)) {
      try { const { credit, said } = await fetchPick(slot); credits.push(credit); console.log(`ok   ${slot}: ${said}`); } catch (e) { failed++; console.log(`FAIL ${slot}: ${e.message}`); }
    }
    // Only the table between the two marks belongs to this script. The rest of the file is written by hand.
    const path = join(ASSETS, 'CREDITS_OTHERS.md');
    const text = readFileSync(path, 'utf8').replace(/\r\n/g, '\n');
    const kept = new Map([...text.matchAll(/^\| `models\/props\/(\w+)\.glb` .*$/gm)].map(([line, slot]) => [slot, line]));
    for (const c of credits) kept.set(c.slot, row(c));
    const lines = Object.keys(PICKS).filter((s) => kept.has(s)).sort().map((s) => kept.get(s));
    writeFileSync(path, text.replace(/(<!-- sketchfab -->\n)[\s\S]*?(<!-- \/sketchfab -->)/, `$1| In \`assets/\` | Asset | By | License |\n| --- | --- | --- | --- |\n${lines.join('\n')}\n$2`));
    process.exit(failed ? 1 : 0);
  }
}
