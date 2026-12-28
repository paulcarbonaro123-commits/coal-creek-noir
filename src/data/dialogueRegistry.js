// Every spoken line in the game, tagged for a voice: scripts from dialogue.js, microcassettes from cassettes.js,
// found footage from vhsTapes.js. To change words, change them there: this file only gives them ids.
// Nothing is typed twice. A line's id comes from where it lives, so it is also the name of its recording:
//   { lineId, speaker, gender, voicePreset, text, audio: 'audio/vo/<lineId>.ogg', scene }
import * as D from './dialogue.js';
import { FOOTAGE } from './vhsTapes.js';
import { CALLBACKS, talkLines, TALKS } from './talks.js';
import { CAST_VOICES, VOICE_PRESETS } from './voices.js';
import { TAPE_ZERO, TAPES } from './cassettes.js';

const two = (n) => String(n).padStart(2, '0');

/** Scenes where every line says who is talking. */
const SCENES = [
  'PROLOGUE', 'ARGUMENT', 'GUNSHOT_REACTION', 'BUS_ARGUMENT', 'PLATFORM_GUNSHOT', 'TOW_ARGUMENT', 'TOW_GUNSHOT', 'PHONE_CALL',
  'HARLAN_EXIT', 'MERCER_BRIEFING', 'MERCER_CONFRONT', 'HUTCH_DOOR', 'WALT_GREETING', 'WALT_CONFRONT',
  'JESS_BRIEFING', 'MILES_BRIEFING', 'JESS_COVER', 'SAL_CUTSCENE',
];
/** Lists of loose lines that all belong to one person. */
const ASIDES = {
  DEVIN_ASIDES: 'devin', HUTCH_ASIDES: 'hutch', WALT_ASIDES: 'kowalczyk',
  LUTHER_ASIDES: 'luther', MAEVE_ASIDES: 'maeve', MERCER_ASIDES: 'mercer', HALVORSEN_LINES: 'halvorsen', JESS_ASIDES: 'jess', MILES_ASIDES: 'miles',
};

function build() {
  const lines = [];
  const add = (lineId, speaker, text, scene) => {
    const voicePreset = CAST_VOICES[speaker];
    lines.push({ lineId, speaker, gender: VOICE_PRESETS[voicePreset].gender, voicePreset, text, audio: `audio/vo/${lineId}.ogg`, scene });
  };
  for (const [key, said] of Object.entries(D.HOWARD)) {
    if (Array.isArray(said)) said.forEach((text, i) => add(`howard.${key}.${two(i + 1)}`, 'howard', text, 'thought'));
    else add(`howard.${key}`, 'howard', said, 'thought');
  }
  for (const name of SCENES) D[name].forEach(({ who, text }, i) => add(`${name.toLowerCase()}.${two(i + 1)}.${who}`, who, text, name === 'PHONE_CALL' ? 'phone' : 'scene'));
  for (const [name, who] of Object.entries(ASIDES)) D[name].forEach((text, i) => add(`${name.toLowerCase()}.${two(i + 1)}`, who, text, 'aside'));
  for (const name of Object.keys(TALKS)) for (const { id, who, text } of talkLines(name)) add(id, who, text, /\.(hail|left)$/.test(id) ? 'aside' : 'scene');
  CALLBACKS.forEach(({ level, who, text }, i) => add(`callback.${level}.${two(i + 1)}.${who}`, who, text, 'aside'));
  for (const [who, moods] of [...Object.entries(D.BARKS), ['sal', D.SAL_BARKS]]) {
    for (const [mood, said] of Object.entries(moods)) said.forEach((text, i) => add(`bark.${who}.${mood}.${two(i + 1)}`, who, text, 'bark'));
  }
  for (const tape of [...TAPES, TAPE_ZERO]) tape.lines.forEach(({ who, text }, i) => add(`${tape.id}.${two(i + 1)}`, who.toLowerCase(), text, 'tape'));
  for (const f of Object.values(FOOTAGE)) f.lines.forEach(({ text }, i) => add(`footage_${f.id}.${two(i + 1)}.${f.speaker}`, f.speaker, text, 'tape'));
  D.CHAPTER_END.monologue.forEach((text, i) => add(`chapter_end.${two(i + 1)}`, 'howard', text, 'monologue'));
  return lines;
}

export const DIALOGUE = build();

const byId = new Map(DIALOGUE.map((l) => [l.lineId, l]));
const byText = new Map();
for (const line of DIALOGUE) {
  for (const key of [`${line.speaker}|${line.text}`, line.text]) if (!byText.has(key)) byText.set(key, line);
}

export const lineById = (id) => byId.get(id);
/** The entry for a line on screen. `speaker` settles it when two people say the same thing. */
export const findLine = (text, speaker = '') => byText.get(`${speaker}|${text}`) ?? byText.get(text);
