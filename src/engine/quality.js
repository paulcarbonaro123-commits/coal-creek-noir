// What each graphics preset costs, and the tone curve every preset shares. Pure: numbers only.

export const EXPOSURE = 1.35;

/**
 * texture   pixels across a surface. Read once, when the page loads
 * keys      overhead lamps that throw shadows at the same time
 * shadow    their shadow map size, 0 for blob shadows only
 * sun       the same for the sun or moon, which covers far more ground
 * every     draw the shadow maps once in this many frames
 * bloom     how much of the half-size bloom chain to use, 0 for none
 * contact   shading where things meet: curbs, corners, boots
 * samples   anti-aliasing samples in the HDR target. Low uses the canvas's own
 * smaa      smooth edges after the fact instead. Four times cheaper on a chip that shares its memory
 * foliage   share of the grass, weeds and branches
 * layers    sheets of ground mist
 * wisps     drifting pieces of fog
 */
export const GRAPHICS = {
  low: { label: 'Low', texture: 256, keys: 0, shadow: 0, sun: 0, every: 1, bloom: 0, contact: false, samples: 0, smaa: false, foliage: 0.3, layers: 1, wisps: 0 },
  medium: { label: 'Medium', texture: 512, keys: 2, shadow: 512, sun: 1024, every: 3, bloom: 0.5, contact: false, samples: 0, smaa: true, foliage: 0.65, layers: 2, wisps: 14 },
  high: { label: 'High', texture: 512, keys: 3, shadow: 1024, sun: 2048, every: 1, bloom: 1, contact: true, samples: 4, smaa: false, foliage: 1, layers: 3, wisps: 30 },
};
export const DEFAULT_GRAPHICS = 'medium';

/** Whether a preset needs the HDR chain at all. */
export const usesPost = (preset) => preset.bloom > 0 || preset.contact;

/** A first guess from the name of the graphics chip. Anybody can change it. */
export function suggestGraphics(gpu = '') {
  if (/swiftshader|llvmpipe|software|basic render/i.test(gpu)) return 'low';
  if (/\b(RTX|RX\s?[5-9]\d{3}|GTX\s?(1[06]\d0)|Arc\(TM\)\s?[AB]\d|Apple M\d+ (Pro|Max|Ultra))/i.test(gpu)) return 'high';
  return DEFAULT_GRAPHICS;
}

// ------------------------------------------------------------ tone curve ----
// The same ACES fit three.js uses, so that a color can be sent back through it.

const IN = [[0.59719, 0.35458, 0.04823], [0.076, 0.90834, 0.01566], [0.0284, 0.13383, 0.83777]];
const OUT = [[1.60475, -0.53108, -0.07367], [-0.10208, 1.10813, -0.00605], [-0.00327, -0.07276, 1.07602]];
const times = (m, v) => m.map((row) => row[0] * v[0] + row[1] * v[1] + row[2] * v[2]);
function inverse(m) {
  const c = (r, k) => {
    const [r1, r2] = [(r + 1) % 3, (r + 2) % 3];
    const [k1, k2] = [(k + 1) % 3, (k + 2) % 3];
    return m[r1][k1] * m[r2][k2] - m[r1][k2] * m[r2][k1];
  };
  const det = m[0][0] * c(0, 0) + m[0][1] * c(0, 1) + m[0][2] * c(0, 2);
  return [0, 1, 2].map((r) => [0, 1, 2].map((k) => c(k, r) / det));
}
const IN_BACK = inverse(IN);
const OUT_BACK = inverse(OUT);

/** Linear light to linear screen color. */
export function toneMap(rgb, exposure = EXPOSURE) {
  const v = times(IN, rgb.map((c) => (c * exposure) / 0.6)).map((x) => (x * (x + 0.0245786) - 0.000090537) / (x * (0.983729 * x + 0.432951) + 0.238081));
  return times(OUT, v).map((c) => Math.min(1, Math.max(0, c)));
}

/**
 * The light that ends up as this color on screen. Fog is mixed in after tone mapping when a level is drawn straight to
 * the canvas and before it in the HDR chain, so the chain is given this instead and the two match.
 */
export function undoToneMap(rgb, exposure = EXPOSURE) {
  const v = times(OUT_BACK, rgb.map((c) => Math.min(0.96, Math.max(0, c)))).map((y) => {
    const a = 1 - 0.983729 * y;
    const b = 0.0245786 - 0.432951 * y;
    const c = -(0.000090537 + 0.238081 * y);
    return (-b + Math.sqrt(Math.max(0, b * b - 4 * a * c))) / (2 * a);
  });
  return times(IN_BACK, v).map((c) => Math.max(0, (c * 0.6) / exposure));
}
