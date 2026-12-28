// Web Audio, unlocked on the first click. Positional sources are THREE.PositionalAudio.
import * as THREE from 'three';
import { SAMPLE_RATE, FOOTSTEP_VARIANTS, MURMUR_VARIANTS, synthesize, soundNames, impulse, resample } from './synth.js';

const OPEN_AIR_HZ = 18000;
export const LANDS_LIKE = { asphalt: 'asphalt', concrete: 'asphalt', tile: 'asphalt', dirt: 'dirt', gravel: 'dirt', fresh_snow: 'fresh_snow', metal: 'metal', metal_grating: 'metal' };

export class AudioEngine {
  constructor(camera) {
    this.camera = camera;
    this.scene = null;
    this.world = null;
    this.handles = new Set();
    this.volume = 1;
    this.asleep = true; // on the title only the wind blows: the street's own loops wait for wake()
    this.samples = new Map(); // made ahead of time by prepare()
    this.voice = null; // the VoiceSystem, which borrows this engine for recordings
    this.ready = false;
    this.buffers = new Map();
    this.loops = [];
    this.pendingLoops = [];
    this.occlusionTimer = 0;
    this.lastStep = -1;
    this.ear = new THREE.Vector3();
  }

  /** Point the engine at a new level. Everything the old one was playing stops. */
  attach(scene, world) {
    this.stopAll();
    this.scene = scene;
    this.world = world;
  }

  stopAll() {
    this.voice?.stop();
    for (const h of [...this.handles]) h.stop();
    this.handles.clear();
    this.loops.length = 0;
    this.pendingLoops.length = 0;
  }

  setVolume(v) {
    this.volume = v;
    if (this.ready) this.listener.setMasterVolume(v);
  }

  /** Synthesize ahead for up to `ms`, so the first click does not have to wait for all of it. */
  prepare(ms) {
    if (this.ready) return;
    const start = performance.now();
    for (const name of soundNames()) {
      if (this.samples.has(name)) continue;
      this.samples.set(name, synthesize(name));
      if (performance.now() - start > ms) return;
    }
  }

  /** The level's own sounds start here, once there is somebody in it to hear them. */
  wake() {
    this.asleep = false;
    if (!this.ready) return;
    for (const args of this.pendingLoops) this.#startLoop(...args);
    this.pendingLoops.length = 0;
  }

  /** Must be called from a user gesture. Safe to call again to resume. */
  unlock() {
    if (this.ready) {
      this.ctx.resume();
      return;
    }
    this.listener = new THREE.AudioListener();
    this.ctx = this.listener.context;
    this.ctx.resume();
    this.camera.add(this.listener);
    this.listener.setMasterVolume(this.volume);
    for (const name of soundNames()) this.buffers.set(name, this.#toBuffer(this.samples.get(name) ?? synthesize(name)));
    this.samples.clear();

    this.reverb = this.ctx.createConvolver();
    this.reverb.buffer = this.#toBuffer(resample(impulse(1.9), this.ctx.sampleRate), this.ctx.sampleRate);
    this.reverbGain = this.ctx.createGain();
    this.reverbGain.gain.value = 0.35;
    this.reverb.connect(this.reverbGain).connect(this.listener.getInput());

    this.ready = true;
    this.wind = this.loop('wind_loop', 0); // update() brings it up
    if (!this.asleep) this.wake();
  }

  #toBuffer(samples, rate = SAMPLE_RATE) {
    const buffer = this.ctx.createBuffer(1, samples.length, rate);
    buffer.copyToChannel(samples, 0);
    return buffer;
  }

  setPaused(paused) {
    if (this.ready) paused ? this.ctx.suspend() : this.ctx.resume();
    this.voice?.pause(paused);
  }

  /** A sound file, by address, as an AudioBuffer. Only voice recordings come this way. */
  async decode(url) {
    const file = await fetch(url);
    if (!file.ok) throw new Error(`${url}: ${file.status}`);
    return this.ctx.decodeAudioData(await file.arrayBuffer());
  }

  /** Non-positional loop. */
  loop(name, volume) {
    const a = new THREE.Audio(this.listener);
    a.setBuffer(this.buffers.get(name)).setLoop(true).setVolume(volume);
    a.play();
    return a;
  }

  /** Howard's own sounds: hands, gun, boots. Returns a handle, so a skipped cutscene can hush. */
  play(name, options) {
    return this.playBuffer(this.buffers.get(name), options);
  }

  playBuffer(buffer, { volume = 0.6, rate = 1, reverb = 0, loop = false } = {}) {
    const handle = { stopped: false, stop() {}, setVolume() {} };
    if (!this.ready) return handle;
    const src = this.ctx.createBufferSource();
    src.buffer = buffer;
    src.playbackRate.value = rate;
    src.loop = loop;
    if (loop) this.handles.add(handle); // so a level change silences it
    const gain = this.ctx.createGain();
    gain.gain.value = volume;
    src.connect(gain).connect(this.listener.getInput());
    if (reverb > 0) {
      const send = this.ctx.createGain();
      send.gain.value = reverb;
      gain.connect(send).connect(this.reverb);
    }
    src.start();
    handle.setVolume = (v, over = 0.4) => gain.gain.setTargetAtTime(v, this.ctx.currentTime, over);
    handle.stop = (fade = 0.06) => {
      if (handle.stopped) return;
      handle.stopped = true;
      gain.gain.setTargetAtTime(0, this.ctx.currentTime, fade / 3);
      src.stop(this.ctx.currentTime + fade * 2);
    };
    return handle;
  }

  /** One-shot at a point in the world, dulled by any walls in the way. */
  playAt(name, pos, { volume = 0.8, rate = 1, ref = 2, rolloff = 1.2, reverb = 0.25 } = {}) {
    if (!this.ready || !this.scene) return;
    const scene = this.scene;
    const a = new THREE.PositionalAudio(this.listener);
    a.setBuffer(this.buffers.get(name)).setRefDistance(ref).setRolloffFactor(rolloff);
    const walls = this.#walls(pos);
    a.setVolume(volume * 0.6 ** walls).setPlaybackRate(rate);
    if (walls) a.setFilter(this.#lowpass(walls));
    a.position.set(...pos);
    scene.add(a);
    a.updateMatrixWorld(true);
    const send = this.ctx.createGain();
    send.gain.value = reverb;
    a.gain.connect(send).connect(this.reverb);
    a.onEnded = () => {
      a.isPlaying = false;
      a.disconnect();
      a.gain.disconnect();
      scene.remove(a);
    };
    a.play();
  }

  /**
   * Looping source fixed at a point. Returns a handle with setVolume/stop that works
   * even before audio is unlocked.
   */
  loopAt(name, pos, opts = {}) {
    const handle = {
      volume: opts.volume ?? 0.8,
      stopped: false,
      audio: null,
      setVolume(v) {
        this.volume = v;
        this.audio?.setVolume(v);
      },
      stop() {
        this.stopped = true;
        if (this.audio?.isPlaying) this.audio.stop();
        this.audio?.removeFromParent();
      },
    };
    this.handles.add(handle);
    if (this.ready && !this.asleep) this.#startLoop(name, pos, opts, handle);
    else this.pendingLoops.push([name, pos, opts, handle]);
    return handle;
  }

  #startLoop(name, pos, { ref = 1.5, rolloff = 1.2, maxDistance = null, occlude = true }, handle) {
    if (handle.stopped) return;
    const a = new THREE.PositionalAudio(this.listener);
    a.setBuffer(this.buffers.get(name)).setLoop(true).setRefDistance(ref).setRolloffFactor(rolloff);
    // A max distance means a hard edge: silent beyond it, not merely quiet.
    if (maxDistance) a.setDistanceModel('linear').setMaxDistance(maxDistance).setRolloffFactor(1);
    a.setVolume(handle.volume);
    const filter = this.#lowpass(0);
    a.setFilter(filter);
    a.position.set(...pos);
    this.scene.add(a);
    a.updateMatrixWorld(true);
    a.play();
    handle.audio = a;
    if (occlude) this.loops.push({ handle, filter, pos });
  }

  #lowpass(walls) {
    const f = this.ctx.createBiquadFilter();
    f.type = 'lowpass';
    f.frequency.value = OPEN_AIR_HZ / 6 ** Math.min(walls, 3);
    return f;
  }

  #walls(pos) {
    this.camera.getWorldPosition(this.ear);
    return Math.min(3, this.world.occluders(this.ear.toArray(), pos).length);
  }

  /** `sound` is what the ground sounds like in this weather, when that is not its own name. */
  footstep(surface, gait, sound = surface) {
    let v = Math.floor(Math.random() * FOOTSTEP_VARIANTS);
    if (v === this.lastStep) v = (v + 1) % FOOTSTEP_VARIANTS;
    this.lastStep = v;
    const volume = { crouch: 0.12, walk: 0.34, sprint: 0.52 }[gait];
    this.play(`step_${sound}_${v}`, { volume, rate: 0.94 + Math.random() * 0.12, reverb: { metal: 0.3, metal_grating: 0.35, tile: 0.45 }[surface] ?? 0.08 });
  }

  /** Howard coming down. `impact` is meters a second. */
  landing(surface, impact) {
    this.play(`land_${LANDS_LIKE[surface] ?? 'asphalt'}`, { volume: Math.min(0.85, 0.12 + impact * 0.06), rate: 0.95 + Math.random() * 0.1, reverb: LANDS_LIKE[surface] === 'metal' ? 0.35 : 0.1 });
  }

  /** One muffled syllable. `pitch` is in Hz. */
  syllable(pos, pitch) {
    if (this.voice?.speaking) return; // somebody is using real words
    const v = Math.floor(Math.random() * MURMUR_VARIANTS);
    this.playAt(`murmur_${v}`, pos, { volume: 0.5, rate: (pitch / 110) * (0.92 + Math.random() * 0.2), ref: 2, rolloff: 1.6, reverb: 0.1 });
  }

  update(dt, { indoors = false, wind = 0.22 } = {}) {
    if (!this.ready) return;
    this.occlusionTimer -= dt;
    if (this.occlusionTimer > 0) return;
    this.occlusionTimer = 0.2;
    const now = this.ctx.currentTime;
    this.wind.gain.gain.setTargetAtTime(this.asleep ? 0.3 : indoors ? wind * 0.23 : wind, now, this.asleep ? 1.4 : 0.4);
    this.reverbGain.gain.setTargetAtTime(indoors ? 0.7 : 0.35, now, 0.3);
    for (const { handle, filter, pos } of this.loops) {
      if (handle.stopped) continue;
      filter.frequency.setTargetAtTime(OPEN_AIR_HZ / 5 ** this.#walls(pos), now, 0.12);
    }
  }
}
