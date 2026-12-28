// Who says what, in whose voice, and what happens when there is a recording.
import test from 'node:test';
import assert from 'node:assert/strict';
import { VOICE_PRESETS } from '../src/data/voices.js';
import { castVoice, genderOf, recordedLines, VoiceSystem } from '../src/audio/voiceSystem.js';
import { DIALOGUE, findLine, lineById } from '../src/data/dialogueRegistry.js';
import { TAPES } from '../src/data/cassettes.js';

const VOICES = ['Microsoft David - English (United States)', 'Microsoft Mark - English (United States)', 'Microsoft Zira - English (United States)', 'Google UK English Female', 'Google UK English Male']
  .map((name) => ({ name, lang: 'en-US' }));

test('every line has an id, a speaker, a gender, a preset and a place for its recording', () => {
  assert.equal(new Set(DIALOGUE.map((l) => l.lineId)).size, DIALOGUE.length);
  for (const l of DIALOGUE) {
    assert.match(l.lineId, /^[a-z0-9_.-]+$/, l.lineId);
    assert.ok(['male', 'female'].includes(l.gender), l.lineId);
    assert.ok(VOICE_PRESETS[l.voicePreset], `${l.lineId}: ${l.voicePreset}`);
    assert.equal(VOICE_PRESETS[l.voicePreset].gender, l.gender, l.lineId);
    assert.equal(l.audio, `audio/vo/${l.lineId}.ogg`);
    assert.equal(lineById(l.lineId), l);
  }
  for (const t of TAPES) for (const { text } of t.lines) assert.ok(findLine(text), `${t.id}: ${text}`);
});

test('the presets the brief names exist, and belong to the right people', () => {
  const want = { howard_suave_baritone: 'male', alexandra_sharp_female: 'female', maya_young_female: 'female', jess_raspy_female: 'female', miles_nerdy_tenor: 'male', harlan_velvet_male: 'male' };
  for (const [id, gender] of Object.entries(want)) {
    assert.equal(VOICE_PRESETS[id].gender, gender);
    assert.ok(DIALOGUE.some((l) => l.voicePreset === id), `${id} says something`);
  }
  const sound = Object.keys(want).map((id) => `${VOICE_PRESETS[id].pitch}/${VOICE_PRESETS[id].rate}`);
  assert.equal(new Set(sound).size, sound.length, 'no two of them sound alike');
});

test('women get women, men get men, whatever the machine has installed', () => {
  assert.equal(genderOf({ name: 'Microsoft Zira' }), 'female');
  assert.equal(genderOf({ name: 'Microsoft David' }), 'male');
  for (const [id, { gender }] of Object.entries(VOICE_PRESETS)) assert.equal(genderOf(castVoice(id, VOICES).voice), gender, id);
  assert.ok(castVoice('howard_suave_baritone', [{ name: 'Something Else', lang: 'en-US' }]).voice, 'one voice is better than none');
});

/** A machine that writes down what it was asked to say. */
function rig({ files = {}, readout = true } = {}) {
  const spoken = [];
  const played = [];
  class Utterance {
    constructor(text) {
      this.text = text;
    }
  }
  const synth = { getVoices: () => VOICES, speak: (u) => spoken.push(u), cancel() {}, pause() {}, resume() {}, addEventListener() {} };
  const audio = { ready: true, decode: async (url) => ({ url, duration: 1 }), playBuffer: (buffer) => (played.push(buffer.url), { stop() {}, setVolume() {} }) };
  return { spoken, played, voice: new VoiceSystem(audio, { synth, Utterance, files: recordedLines(files), readout }) };
}

test('no recording: the machine reads it. Switched off: silence', async () => {
  const line = DIALOGUE.find((l) => l.speaker === 'alexandra');
  const on = rig();
  on.voice.say(line.text, { speaker: 'alexandra' });
  on.voice.update(0.1);
  await new Promise((r) => setTimeout(r, 5));
  assert.equal(on.spoken.length, 1);
  assert.equal(on.spoken[0].text, line.text);
  assert.equal(genderOf(on.spoken[0].voice), 'female');
  const off = rig({ readout: false });
  off.voice.say(line.text, { speaker: 'alexandra' });
  off.voice.update(0.1);
  assert.equal(off.spoken.length, 0);
});

test('with a recording, the recording plays, even with the readout off', async () => {
  const line = DIALOGUE.find((l) => l.speaker === 'harlan');
  const r = rig({ files: { [`../../audio/vo/${line.lineId}.ogg`]: '/vo.ogg' }, readout: false });
  r.voice.say(line.text, { speaker: 'harlan' });
  r.voice.update(0.1);
  await new Promise((done) => setTimeout(done, 10));
  assert.deepEqual(r.played, ['/vo.ogg']);
  assert.equal(r.spoken.length, 0);
});
