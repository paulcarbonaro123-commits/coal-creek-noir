// npm run godot:assets: fetches starter CC0 art from Poly Haven into godot_project/assets/, under the names the Godot loaders look for.
// Files already there are kept: add --force to fetch them again. The API is free to use and the assets are CC0 (https://polyhaven.com/license).
import { createHash } from 'node:crypto';
import { existsSync, mkdirSync, readFileSync, readdirSync, writeFileSync } from 'node:fs';
import { basename, dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

const API = 'https://api.polyhaven.com';
const FILES = 'https://dl.polyhaven.org/';
const HEADERS = { 'User-Agent': 'cc0-asset-fetch/1.0' };
const LIMIT = 25 * 1024 * 1024; // GitHub refuses 100 MB. Nothing here should come near it.
const AT_ONCE = 6;
const ASSETS = fileURLToPath(new URL('../godot_project/assets', import.meta.url));
const FORCE = process.argv.includes('--force');

// Urban, but with a low, dark horizon: anything with tower blocks in it looms over a town of 4,100.
const SKY = 'preller_drive';
/** Slot in PBRMaterialLibrary.SLOTS: Poly Haven texture. `size` over there is how many meters each one covers. */
const SURFACES = {
  asphalt: 'asphalt_02', brick_red: 'red_brick_03', brick_dark: 'factory_brick', snow: 'snow_03', rust: 'rusty_metal_04',
  concrete: 'concrete_floor_worn_001', dirt: 'brown_mud_03', stucco: 'grey_plaster_03', clapboard: 'weathered_plank_siding',
  shingle: 'roof_slates_02', wood: 'old_planks_02', tile: 'worn_tile_floor', plaster: 'damaged_plaster', forest: 'brown_mud_leaves_01', bark: 'pine_bark',
};
/**
 * Slot in AssetManifest.PROP_SLOTS: Poly Haven model, and how to stand it up. `turn` is degrees about X, Y, Z. `height` or `length` (along X) sets the
 * size in meters. `only` keeps the parts whose name matches. `origin` is 'floor' (default), or 'center' for something held or hung.
 */
const PROPS = {
  street_lamp: { id: 'street_lamp_01', height: 5.4 },
  burn_barrel: { id: 'barrel_stove', height: 0.9 },
  oil_drum_table: { id: 'barrel_03', height: 0.975 },
  trash_drum: { id: 'metal_trash_can', only: /rust/, height: 0.86 },
  tire: { id: 'old_tyre', turn: [90, 0, 0], length: 0.64 },
  crate: { id: 'wooden_crate_02', height: 0.5 },
  bench: { id: 'painted_wooden_bench', length: 1.5 },
  covered_car: { id: 'covered_car', turn: [0, 90, 0], length: 4.4 },
  trash_bag: { id: 'trashbag' },
  drill_press: { id: 'old_drill_press' },
  wall_lamp: { id: 'industrial_wall_lamp', height: 0.34, origin: 'center' },
  lamp_v1: { id: 'small_plastic_torch', origin: 'center' },
  hatchet: { id: 'hatchet', origin: 'center' },
  oil_lamp: { id: 'vintage_oil_lamp', height: 0.34 },
  toolbox: { id: 'metal_toolbox', length: 0.52 },
  jerrycan: { id: 'metal_jerrycan_green', height: 0.47 },
  picnic_table: { id: 'wooden_picnic_table', height: 0.76 },
  welding_cart: { id: 'portable_welding_cart', height: 1.05 },
  generator: { id: 'portable_generator', height: 0.62 },
  radio_set: { id: 'vintage_radio_transceiver', length: 0.5 },
  stump: { id: 'tree_stump_01', height: 0.5 },
  rock_a: { id: 'rock_07', height: 0.9 },
  rock_b: { id: 'rock_09', height: 0.6 },
  can: { id: 'can_rusted', height: 0.11 },
  clipboard: { id: 'clipboard', height: 0.03 },
  broom: { id: 'wooden_broom', height: 1.4 },
  doctor_desk: { id: 'metal_office_desk', length: 1.55 },
  doctor_stool: { id: 'metal_stool_01', height: 0.62 },
  waiting_chair: { id: 'painted_wooden_chair_01', height: 0.92 },
  microscope: { id: 'vintage_microscope', height: 0.36 },
  book_set: { id: 'book_encyclopedia_set_01' },
  bottle: { id: 'wine_bottles_01', only: /bordeaux/, height: 0.24 },
};
const MAPS = { Diffuse: 'diff', nor_gl: 'nor_gl', Rough: 'rough' };

const credits = [];
let bytes = 0;

async function api(path) {
  const r = await fetch(`${API}/${path}`, { headers: HEADERS });
  if (!r.ok) throw new Error(`${path}: ${r.status}`);
  return r.json();
}
/** One file, checked against the size and checksum the API gave for it. */
async function download({ url, md5, size }) {
  if (!url.startsWith(FILES)) throw new Error(`Not a Poly Haven file: ${url}`);
  if (size > LIMIT) throw new Error(`${url} is ${(size / 1e6).toFixed(0)} MB, over the limit`);
  const r = await fetch(url, { headers: HEADERS });
  if (!r.ok) throw new Error(`${url}: ${r.status}`);
  const data = Buffer.from(await r.arrayBuffer());
  if (data.length > LIMIT) throw new Error(`${url} is over the limit`);
  if (createHash('md5').update(data).digest('hex') !== md5) throw new Error(`${url}: checksum does not match`);
  bytes += data.length;
  return data;
}
function save(path, data) {
  mkdirSync(dirname(path), { recursive: true });
  writeFileSync(path, data);
}

async function sky() {
  const folder = join(ASSETS, 'hdr');
  credits.push(['hdr', SKY]);
  if (!FORCE && existsSync(folder) && readdirSync(folder).some((f) => /\.(hdr|exr)$/.test(f))) return 'kept';
  save(join(folder, `${SKY}_2k.hdr`), await download((await api(`files/${SKY}`)).hdri['2k'].hdr));
  return SKY;
}

async function surface(slot) {
  const id = SURFACES[slot];
  const folder = join(ASSETS, 'textures', slot);
  credits.push([`textures/${slot}`, id]);
  if (!FORCE && existsSync(folder) && readdirSync(folder).some((f) => /\.(jpe?g|png|webp)$/.test(f))) return 'kept';
  const files = await api(`files/${id}`);
  for (const [map, short] of Object.entries(MAPS)) save(join(folder, `${id}_${short}_1k.jpg`), await download(files[map]['1k'].jpg));
  return id;
}

// ------------------------------------------------------------------ matrices, column by column, as glTF writes them
const mul = (a, b) => Array.from({ length: 16 }, (_, i) => [0, 1, 2, 3].reduce((s, k) => s + a[k * 4 + (i % 4)] * b[Math.floor(i / 4) * 4 + k], 0));
const move = ([x, y, z]) => [1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, x, y, z, 1];
const grow = ([x, y, z]) => [x, 0, 0, 0, 0, y, 0, 0, 0, 0, z, 0, 0, 0, 0, 1];
const spin = ([x, y, z, w]) => [
  1 - 2 * (y * y + z * z), 2 * (x * y + z * w), 2 * (x * z - y * w), 0, 2 * (x * y - z * w), 1 - 2 * (x * x + z * z), 2 * (y * z + x * w), 0,
  2 * (x * z + y * w), 2 * (y * z - x * w), 1 - 2 * (x * x + y * y), 0, 0, 0, 0, 1];
const about = (axis, degrees) => { const h = (degrees * Math.PI) / 360; return spin([0, 1, 2].map((i) => (i === axis ? Math.sin(h) : 0)).concat(Math.cos(h))); };
const point = (m, [x, y, z]) => [0, 1, 2].map((i) => m[i] * x + m[4 + i] * y + m[8 + i] * z + m[12 + i]);
const local = (n) => n.matrix ?? mul(mul(move(n.translation ?? [0, 0, 0]), spin(n.rotation ?? [0, 0, 0, 1])), grow(n.scale ?? [1, 1, 1]));

/** The box round everything in the scene, from the bounds glTF keeps for each mesh. */
function bounds(gltf, roots, start) {
  const low = [Infinity, Infinity, Infinity];
  const high = [-Infinity, -Infinity, -Infinity];
  const visit = (index, above) => {
    const node = gltf.nodes[index];
    const here = mul(above, local(node));
    for (const { attributes } of gltf.meshes[node.mesh]?.primitives ?? []) {
      const { min, max } = gltf.accessors[attributes.POSITION];
      for (let c = 0; c < 8; c++) {
        point(here, [0, 1, 2].map((i) => (c & (1 << i) ? max[i] : min[i]))).forEach((v, i) => { low[i] = Math.min(low[i], v); high[i] = Math.max(high[i], v); });
      }
    }
    for (const child of node.children ?? []) visit(child, here);
  };
  for (const root of roots) visit(root, start);
  return { low, high };
}

/** Wraps a model in one more node, so that it arrives the right size, the right way round and with its origin where the game wants it. */
export function standUp(gltf, slot, { turn = [0, 0, 0], height, length, only, origin = 'floor' }) {
  const scene = gltf.scenes[gltf.scene ?? 0];
  let roots = scene.nodes;
  if (only) roots = roots.filter((i) => only.test(gltf.nodes[i].name));
  if (!roots.length) throw new Error(`${slot}: no parts left`);
  let m = mul(about(2, turn[2]), mul(about(1, turn[1]), about(0, turn[0])));
  const first = bounds(gltf, roots, m);
  const scale = height ? height / (first.high[1] - first.low[1]) : length ? length / (first.high[0] - first.low[0]) : 1;
  m = mul(grow([scale, scale, scale]), m);
  const { low, high } = bounds(gltf, roots, m);
  const middle = low.map((v, i) => (v + high[i]) / 2);
  m = mul(move([-middle[0], origin === 'floor' ? -low[1] : -middle[1], -middle[2]]), m);
  gltf.nodes.push({ name: slot, children: roots, matrix: m });
  scene.nodes = [gltf.nodes.length - 1];
  return high.map((v, i) => v - low[i]);
}

async function prop(slot) {
  const spec = PROPS[slot];
  const folder = join(ASSETS, 'models', 'props');
  credits.push([`models/props/${slot}`, spec.id]);
  if (!FORCE && ['glb', 'gltf', 'fbx', 'tscn'].some((e) => existsSync(join(folder, `${slot}.${e}`)))) return 'kept';
  const entry = (await api(`files/${spec.id}`)).gltf['1k'].gltf;
  const gltf = JSON.parse((await download(entry)).toString('utf8'));
  for (const [name, file] of Object.entries(entry.include)) {
    if (name.endsWith('.bin')) {
      gltf.buffers[0].uri = `${slot}.bin`;
      save(join(folder, `${slot}.bin`), await download(file));
    } else {
      save(join(folder, 'textures', basename(name)), await download(file));
    }
  }
  const size = standUp(gltf, slot, spec);
  save(join(folder, `${slot}.gltf`), JSON.stringify(gltf));
  return `${spec.id}, ${size.map((v) => v.toFixed(2)).join(' x ')} m`;
}

if (process.argv[1] === fileURLToPath(import.meta.url)) {
  const jobs = [['sky', sky], ...Object.keys(SURFACES).map((s) => [`surface ${s}`, () => surface(s)]), ...Object.keys(PROPS).map((s) => [`prop ${s}`, () => prop(s)])];
  let failed = 0;
  await Promise.all(Array.from({ length: AT_ONCE }, async () => {
    while (jobs.length) {
      const [label, run] = jobs.shift();
      try { console.log(`ok   ${label}: ${await run()}`); } catch (e) { failed++; console.log(`FAIL ${label}: ${e.message}`); }
    }
  }));
  save(join(ASSETS, 'CREDITS.md'), [
    '# Where the art came from', '', 'Written by `npm run godot:assets`. Everything listed is CC0, from [Poly Haven](https://polyhaven.com). No credit is required. They get one anyway.', '',
    '| In `assets/` | Asset |', '| --- | --- |', ...credits.sort((a, b) => (a[0] < b[0] ? -1 : 1)).map(([where, id]) => `| \`${where}\` | [${id}](https://polyhaven.com/a/${id}) |`), ''].join('\n'));
  console.log(`${(bytes / 1048576).toFixed(1)} MB fetched, ${failed} failed`);
  process.exit(failed ? 1 : 0);
}
