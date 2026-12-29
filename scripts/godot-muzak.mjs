// npm run godot:muzak: writes the four shop radios, the four records on the shelf in the snug and three station jingles to godot_project/assets/audio/. Original tunes, played by
// arithmetic, so there is nothing to credit.
// Elevator music, a little too slow, off a tape that has been round too often. Every note wraps past the end, so each one loops with no seam.
import { mkdirSync, writeFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';

const RATE = 16000;
const OUT = fileURLToPath(new URL('../godot_project/assets/audio/', import.meta.url));
const hz = (midi) => 440 * 2 ** ((midi - 69) / 12);
/** Chords as MIDI notes, one a bar, low note first. `tune` is [beat, midi, beats] across the whole loop. */
const TRACKS = {
  // Gable's: a polite bossa.
  muzak_rexall: {
    bpm: 92, beats: 4, wow: 0.0016, swing: 'bossa', seed: 5,
    chords: [[41, 57, 60, 64, 67], [38, 57, 60, 65, 69], [43, 58, 62, 65, 69], [36, 58, 62, 64, 69], [45, 55, 60, 64, 71], [38, 54, 60, 64, 69], [43, 58, 62, 65, 70], [36, 58, 61, 64, 67]],
    tune: [[0, 76, 1.5], [1.5, 72, 1], [3, 74, 1], [4, 77, 2.5], [7, 76, 0.5], [7.5, 74, 0.5], [8, 74, 1.5], [10, 70, 1.5], [12, 69, 3], [16, 76, 1.5], [17.5, 79, 1], [19, 76, 1], [20, 78, 1.5], [22, 74, 1.5], [24, 74, 1], [25.5, 77, 1], [27, 74, 1], [28, 73, 1.5], [30, 70, 1.5]],
  },
  // The liquor store: slower, and nobody is dancing.
  muzak_liquor: {
    bpm: 76, beats: 4, wow: 0.0024, swing: 'brush', seed: 9,
    chords: [[46, 57, 62, 65], [43, 58, 62, 65], [36, 58, 63, 67], [41, 57, 63, 67], [39, 58, 62, 67], [40, 58, 61, 67], [41, 57, 62, 65], [41, 57, 63, 66]],
    tune: [[1, 74, 1], [2, 77, 1.5], [4, 74, 2], [9, 75, 1], [10, 72, 1.5], [12, 69, 3], [16.5, 70, 1], [18, 74, 1], [20, 73, 2.5], [24, 72, 2], [28, 70, 1.5], [30, 69, 1.5]],
  },
  // The union hall: a waltz for people who have gone home.
  muzak_hall: {
    bpm: 84, beats: 3, wow: 0.003, swing: 'waltz', seed: 14,
    chords: [[43, 59, 62, 66], [40, 59, 62, 67], [45, 60, 64, 67], [38, 60, 62, 66], [47, 57, 62, 66], [40, 56, 62, 65], [45, 60, 64, 67], [38, 57, 60, 66]],
    tune: [[0, 74, 2], [2, 71, 1], [3, 74, 2.5], [6, 76, 2], [8, 72, 1], [9, 69, 2.5], [12, 74, 2], [14, 78, 1], [15, 76, 2.5], [18, 72, 1], [19, 71, 1], [20, 69, 1], [21, 66, 2.5]],
  },
  // The doctor's: almost nothing, and it doesn't quite resolve.
  muzak_doctor: {
    bpm: 66, beats: 4, wow: 0.0034, swing: 'none', seed: 21,
    chords: [[41, 56, 60, 63], [37, 56, 60, 65], [46, 56, 61, 65], [36, 55, 58, 64], [41, 56, 60, 67], [37, 53, 60, 63], [43, 58, 61, 65], [36, 55, 61, 64]],
    tune: [[0, 72, 3], [5, 75, 2], [8, 73, 2.5], [13, 70, 2.5], [16, 72, 2], [19, 79, 1], [20, 77, 3], [25, 73, 2], [28, 70, 3.5]],
  },  // Four records on a shelf. Vera's is the first: it comes down the stairs, gets to the bottom, and dances anyway.
  record_cellar: {
    bpm: 104, beats: 4, wow: 0.0026, swing: 'brush', seed: 31,
    chords: [[41, 57, 60, 64], [38, 57, 60, 65], [43, 58, 62, 65], [36, 55, 60, 64]],
    tune: [[0, 84, 0.9], [1, 81, 0.9], [2, 79, 0.9], [3, 76, 0.9], [4, 74, 0.9], [5, 72, 0.9], [6, 69, 0.9], [7, 67, 0.9], [8, 65, 1.6], [10, 70, 0.4], [10.5, 72, 0.4], [11, 74, 0.8], [12, 76, 0.4], [12.5, 79, 0.4], [13, 76, 0.8], [14, 72, 1.6]],
  },
  record_tram: {
    bpm: 142, beats: 4, wow: 0.0018, swing: 'bossa', seed: 37,
    chords: [[43, 59, 62, 67], [48, 60, 64, 67], [43, 59, 62, 67], [50, 60, 66, 69], [43, 59, 62, 67], [48, 60, 64, 67]],
    tune: [[0, 79, 0.4], [0.5, 79, 0.4], [1, 83, 0.4], [1.5, 79, 0.4], [2, 86, 0.8], [4, 84, 0.4], [4.5, 84, 0.4], [5, 88, 0.4], [5.5, 84, 0.4], [6, 91, 0.8], [8, 79, 0.4], [8.5, 79, 0.4], [9, 83, 0.4], [10, 86, 0.8], [12, 81, 0.4], [12.5, 84, 0.4], [13, 86, 0.8], [16, 79, 0.4], [17, 83, 0.4], [18, 86, 0.8], [20, 84, 1.6]],
  },
  record_snow: {
    bpm: 60, beats: 4, wow: 0.004, swing: 'none', seed: 41,
    chords: [[45, 60, 64, 71], [41, 60, 64, 69], [38, 57, 65, 69]],
    tune: [[0, 88, 2.4], [3, 88, 0.8], [4, 91, 2.6], [8, 86, 1.4], [10, 88, 1.8]],
  },
  record_stools: {
    bpm: 126, beats: 3, wow: 0.0022, swing: 'waltz', seed: 43,
    chords: [[43, 59, 62, 67], [38, 60, 62, 66], [43, 59, 62, 67], [48, 60, 64, 67], [38, 60, 62, 66], [43, 59, 62, 67]],
    tune: [[0, 74, 0.9], [1, 74, 0.9], [2, 74, 0.9], [3, 78, 1.8], [5, 76, 0.9], [6, 74, 0.9], [7, 74, 0.9], [8, 74, 0.9], [9, 79, 1.8], [11, 76, 0.9], [12, 78, 0.9], [13, 76, 0.9], [14, 72, 0.9], [15, 71, 2.4]],
  },
  // What a small station plays between one thing and the next.
  jingle_wmcp: { bpm: 132, beats: 4, wow: 0.001, swing: 'none', seed: 51, chords: [[43, 59, 62, 67], [48, 60, 64, 72]], tune: [[0, 79, 0.4], [0.5, 83, 0.4], [1, 86, 0.8], [2, 83, 0.4], [2.5, 86, 0.4], [3, 91, 2.6]] },
  jingle_savings: { bpm: 104, beats: 4, wow: 0.0016, swing: 'none', seed: 53, chords: [[41, 57, 60, 65], [36, 58, 60, 64]], tune: [[0, 77, 0.9], [1, 81, 0.4], [1.5, 84, 0.9], [3, 82, 0.8], [4, 81, 0.4], [4.5, 79, 0.4], [5, 84, 2]] },
  jingle_weather: { bpm: 88, beats: 4, wow: 0.003, swing: 'none', seed: 57, chords: [[45, 57, 60, 64]], tune: [[0, 81, 0.4], [0.5, 80, 0.4], [1, 81, 0.4], [1.5, 88, 2]] },
};

function render({ bpm, beats, wow, swing, seed, chords, tune }) {
  const beat = 60 / bpm;
  const size = Math.round(chords.length * beats * beat * RATE);
  const dry = new Float64Array(size);
  let state = seed * 7919;
  const noise = () => { state = (state * 1103515245 + 12345) % 2147483648; return state / 1073741824 - 1; };
  /** `voice(t, f)` for `seconds`, added in at `at` seconds and round past the end. */
  const play = (at, seconds, midi, level, voice) => {
    const f = hz(midi);
    const from = Math.round(at * RATE);
    for (let i = 0; i < seconds * RATE; i++) {
      const t = i / RATE;
      dry[(from + i) % size] += voice(t, f) * level * Math.min(1, t * 180) * Math.min(1, (seconds - t) * 12);
    }
  };
  const keys = (t, f) => Math.sin(2 * Math.PI * f * t + 1.1 * Math.exp(-t * 5) * Math.sin(2 * Math.PI * f * t)) * Math.exp(-t * 1.5) * (1 + 0.16 * Math.sin(2 * Math.PI * 4.6 * t));
  const vibes = (t, f) => (Math.sin(2 * Math.PI * f * t) + 0.22 * Math.sin(2 * Math.PI * f * 4 * t) * Math.exp(-t * 7)) * Math.exp(-t * 1.1) * (1 + 0.28 * Math.sin(2 * Math.PI * 5.2 * t));
  const bass = (t, f) => (Math.sin(2 * Math.PI * f * t) + 0.3 * Math.sin(4 * Math.PI * f * t)) * Math.exp(-t * 2.2);
  const hits = { bossa: [0, 1.5, 3], brush: [0, 2], waltz: [1, 2], none: [0] }[swing];
  chords.forEach(([low, ...upper], bar) => {
    const at = bar * beats * beat;
    play(at, beat * 1.6, low, 0.2, bass);
    if (beats === 4) play(at + 2 * beat, beat * 1.5, low + (bar % 2 ? 7 : -5) + (low < 40 ? 12 : 0), 0.15, bass);
    for (const hit of hits) upper.forEach((note, i) => play(at + (hit + i * 0.02) * beat, swing === 'none' ? beat * 3.8 : beat * 1.7, note, 0.062, keys));
  });
  for (const [at, midi, long] of tune) play(at * beat, long * beat + 0.8, midi, 0.115, vibes);
  if (swing !== 'none') {
    for (let k = 0; k < chords.length * beats * 2; k++) {
      let last = 0;
      const loud = k % 2 ? 0.02 : 0.034;
      play(k * beat * 0.5, 0.16, 60, loud, (t) => { const n = noise(); const high = n - last; last = n; return high * Math.exp(-t * 26); });
    }
  }
  // The tape: it drags and hurries a whole number of times a loop, hisses, and has lost its top and its bottom.
  const out = new Float64Array(size);
  const turns = Math.round((size / RATE) * 0.55);
  let low = 0;
  let floor = 0;
  for (let pass = 0; pass < 2; pass++) {
    for (let i = 0; i < size; i++) {
      const angle = (2 * Math.PI * i) / size;
      const drift = (wow * RATE * (size / RATE)) / (2 * Math.PI * turns) * Math.sin(turns * angle) + 0.9 * Math.sin(turns * 11 * angle);
      const at = i + drift + size;
      const k = Math.floor(at);
      const mix = at - k;
      const v = dry[k % size] * (1 - mix) + dry[(k + 1) % size] * mix + noise() * 0.004;
      low += (v - low) * 0.62;
      floor += (low - floor) * 0.035;
      out[i] = Math.tanh((low - floor * 0.7) * 1.7);
    }
  }
  const peak = out.reduce((m, v) => Math.max(m, Math.abs(v)), 0);
  return out.map((v) => (v / peak) * 0.72);
}

function wav(samples) {
  const out = Buffer.alloc(44 + samples.length * 2);
  out.write('RIFF', 0); out.writeUInt32LE(36 + samples.length * 2, 4); out.write('WAVEfmt ', 8);
  out.writeUInt32LE(16, 16); out.writeUInt16LE(1, 20); out.writeUInt16LE(1, 22); out.writeUInt32LE(RATE, 24);
  out.writeUInt32LE(RATE * 2, 28); out.writeUInt16LE(2, 32); out.writeUInt16LE(16, 34); out.write('data', 36); out.writeUInt32LE(samples.length * 2, 40);
  samples.forEach((v, i) => out.writeInt16LE(Math.round(v * 32767), 44 + i * 2));
  return out;
}

mkdirSync(OUT, { recursive: true });
for (const [name, track] of Object.entries(TRACKS)) {
  const samples = render(track);
  const rms = Math.sqrt(samples.reduce((s, v) => s + v * v, 0) / samples.length);
  // The step from the last sample to the first, next to the usual step. Anything like the usual means no click.
  let usual = 0;
  for (let i = 1; i < samples.length; i++) usual = Math.max(usual, Math.abs(samples[i] - samples[i - 1]));
  writeFileSync(`${OUT}${name}.wav`, wav(samples));
  console.log(`${name}.wav  ${(samples.length / RATE).toFixed(1)} s  rms ${rms.toFixed(3)}  seam ${Math.abs(samples[0] - samples.at(-1)).toFixed(3)} of ${usual.toFixed(3)}`);
}
