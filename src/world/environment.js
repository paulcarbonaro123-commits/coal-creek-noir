// Sky, fog, snowfall and lighting shared by every level.
// Any number of lamps can exist; the few that matter most to the camera borrow real lights.
import * as THREE from 'three';
import { rng } from '../engine/random.js';
import { EMISSIVE } from '../engine/graphics.js';
import { GRAPHICS, undoToneMap } from '../engine/quality.js';
import { glowMaterial, material, RIM, spriteTexture } from '../engine/textures.js';
import { lightShaft, setDust, windowShaft } from './geometry.js';
import { shotCarries, Weather } from './weatherSystem.js';

const POOL = 7;
const CLEAR_BLUE = new THREE.Color(0x3f78b0);
// Of an overhead lamp's light, what a shadow-casting key takes over. Less in a room, where a bare bulb lights the walls above it too.
const KEY_SHARE = { outdoors: 0.8, indoors: 0.58 };
const SUN_REACH = 24; // meters around the camera that the sun's shadows cover
const inside = (b, x, y, z) => x > b.x0 && x < b.x1 && y > b.y0 && y < b.y1 && z > b.z0 && z < b.z1;

/**
 * A lamp, fire or sign. `level` 0..1 is its power, `blown` seconds until it recovers (Infinity: never).
 * `stealth` is how far it gives Howard away. `restrike` is how long an arc flash keeps it dark.
 * A junction box `feeds` a circuit; every lamp on that `circuit` dies with it.
 * `overhead` lamps shine down, so the ones that matter most can borrow a key light and throw shadows.
 */
export class Fixture {
  constructor({ id = '', pos, color = 0xffffff, intensity = 30, range = 14, decay = 1.4, stealth = range * 0.6, breakable = false, zone = null, flicker = 0, power = 1, glow = 0, sky = null, restrike = Infinity, feeds = null, circuit = null, overhead = false }) {
    Object.assign(this, { id, pos, color: new THREE.Color(color), intensity, range, decay, stealth, breakable, zone, flicker, power, sky, restrike, feeds, circuit, overhead });
    this.blown = 0;
    this.level = power;
    this.faces = []; // { material, on, off } emissive parts that follow the level
    this.glowSize = glow;
    this.phase = pos[0] * 7.3 + pos[2] * 3.1;
  }

  get lit() {
    return this.level > 0.05;
  }

  blow(seconds = Infinity) {
    const was = this.lit;
    this.blown = Math.max(this.blown, seconds);
    this.level = 0;
    return was;
  }

  update(dt, time, sky) {
    if (this.blown > 0) {
      this.blown -= dt;
      // A dying ballast strikes a few times before it holds.
      this.level = this.blown > 0 && this.blown < 0.7 && Math.sin(time * 60 + this.phase) > 0.5 ? 0.5 * this.power : 0;
      if (this.blown > 0) return;
    }
    let k = this.power * (this.sky ? sky[this.sky] : 1);
    if (this.flicker) {
      const n = Math.sin(time * 31 + this.phase) * Math.sin(time * 7.3 + this.phase) * Math.sin(time * 1.7 + this.phase);
      if (n > 0.5 - this.flicker * 0.4) k *= 0.14;
    }
    this.level = k;
  }
}

/** Brightness at a point, 0..1, from fixtures only. `reach` is how far outdoor lamps get tonight. Pure enough to test. */
export function lightAt(fixtures, x, y, z, reach = 1) {
  let sum = 0;
  for (const f of fixtures) {
    if (!f.lit || !f.stealth) continue;
    const d = Math.hypot(f.pos[0] - x, (f.pos[1] - y - 1) * 0.6, f.pos[2] - z);
    sum += Math.max(0, 1 - d / (f.stealth * (f.zone ? 1 : reach))) * f.level;
  }
  return Math.min(1, sum);
}

export class Environment {
  constructor(scene, { interiors = [], fogScale = 1, quality = 1, weather = 'ch1_hard_freeze' } = {}) {
    this.weather = new Weather(weather);
    this.scene = scene;
    this.interiors = interiors;
    this.fogScale = fogScale;
    this.fixtures = [];
    this.time = 0;
    this.indoors = 0;
    this.root = new THREE.Group();
    scene.add(this.root);
    this.#sky();
    this.#snowfall(Math.round(4000 * quality));

    this.slots = Array.from({ length: POOL }, () => {
      const light = new THREE.PointLight(0xffffff, 0, 10, 1.4);
      this.root.add(light);
      return { light, fixture: null, gain: 0 };
    });
    // Muzzle flashes and arc pulses share one light that decays on its own.
    this.burst = new THREE.PointLight(0xffb45a, 0, 22, 1.2);
    this.root.add(this.burst);
    // Howard's lamp and the two nearest flashlights. Always present: changing the light count recompiles shaders.
    this.spots = Array.from({ length: 3 }, () => {
      const light = new THREE.SpotLight(0xffffff, 0, 18, 0.42, 0.5, 1.2);
      this.root.add(light, light.target);
      return light;
    });
    this.keys = []; // { light, fixture, gain }: the lamps overhead that throw shadows
    Object.assign(this.sun.shadow, { bias: -0.0008, normalBias: 0.05, autoUpdate: false });
    Object.assign(this.sun.shadow.camera, { left: -SUN_REACH, right: SUN_REACH, top: SUN_REACH, bottom: -SUN_REACH, near: 1, far: 110 });
    this.root.add(this.sun.target);
    this.shafts = [];
    this.frame = 0;
    this.shine = 1;
    this.setGraphics(GRAPHICS.low, false);
  }

  /** `preset` from GRAPHICS. `post`: frames are going through the HDR chain, where a lit bulb can be brighter than white. */
  setGraphics(preset, post) {
    this.preset = preset;
    this.shine = post ? EMISSIVE : 1;
    // How many keys there are is part of the preset. While playing they only ever go dark.
    for (const { light } of this.keys) {
      this.root.remove(light, light.target);
      light.shadow.map?.dispose();
    }
    this.keys = Array.from({ length: preset.keys }, () => {
      const light = new THREE.SpotLight(0xffffff, 0, 20, 1.24, 0.42, 1.35);
      Object.assign(light.shadow, { bias: -0.0006, normalBias: 0.035, autoUpdate: false, needsUpdate: true });
      light.shadow.camera.near = 0.25;
      light.shadow.mapSize.set(preset.shadow, preset.shadow);
      light.castShadow = true;
      this.root.add(light, light.target);
      return { light, fixture: null, gain: 0 };
    });
    this.sun.castShadow = preset.sun > 0;
    this.sun.shadow.map?.dispose();
    this.sun.shadow.map = null;
    if (preset.sun) this.sun.shadow.mapSize.set(preset.sun, preset.sun);
    this.sun.shadow.needsUpdate = true;
  }

  add(options) {
    const f = options instanceof Fixture ? options : new Fixture(options);
    this.fixtures.push(f);
    if (f.glowSize) {
      f.glow = new THREE.Mesh(new THREE.PlaneGeometry(f.glowSize, f.glowSize), glowMaterial(f.color, 0.5));
      f.glow.position.set(...f.pos);
      this.root.add(f.glow);
    }
    return f;
  }

  flash(pos, color, intensity) {
    this.burst.position.set(...pos);
    this.burst.color.setHex(color);
    this.burst.intensity = intensity;
  }

  /** Arc flash: kills every breakable lamp ahead of `from` that it can see. Returns what went dark. */
  pulse(world, from, dir, range) {
    const reached = this.fixtures.filter((f) => {
      if (!f.breakable || !f.lit) return false;
      const d = f.pos.map((v, i) => v - from[i]);
      const len = Math.hypot(...d);
      const ahead = (d[0] * dir[0] + d[1] * dir[1] + d[2] * dir[2]) / (len || 1);
      return len <= range && ahead > 0.3 && world.lineOfSight(from, f.pos);
    });
    const circuits = new Set(reached.map((f) => f.feeds).filter(Boolean));
    const dark = this.fixtures.filter((f) => reached.includes(f) || (f.circuit && circuits.has(f.circuit) && f.lit));
    for (const f of dark) f.blow(f.restrike);
    return dark;
  }

  /** Visible shaft under a downlight. */
  cone(fixture, { radius = 2.6, height = 5, opacity = 0.13 } = {}) {
    const mesh = lightShaft(fixture.color, 0.16, radius, height);
    mesh.position.set(...fixture.pos);
    this.root.add(mesh);
    fixture.cone = { mesh, opacity, radius };
    fixture.overhead = true;
    return mesh;
  }

  /** Light coming out of a high window at `pos`, along the flat direction `n`. */
  shaft(pos, n, { w = 1, h = 1.3, reach = 2.6, color = 0xffb765, opacity = 0.2 } = {}) {
    const mesh = windowShaft(color, w, h, reach);
    mesh.position.set(...pos);
    mesh.rotation.y = Math.atan2(n[0], n[1]);
    this.root.add(mesh);
    this.shafts.push({ mesh, opacity });
    return mesh;
  }

  #sky() {
    this.hemi = new THREE.HemisphereLight(0xffffff, 0x000000, 1);
    this.sun = new THREE.DirectionalLight(0xffffff, 1);
    this.root.add(this.hemi, this.sun);
    this.scene.fog = new THREE.FogExp2(0x000000, 0.03);
    this.skyUniforms = { horizon: { value: new THREE.Color() }, zenith: { value: new THREE.Color() }, time: { value: 0 }, clear: { value: 0 }, murk: { value: 0 }, haze: { value: new THREE.Color() }, noise: { value: material('snow').map } };
    this.dome = new THREE.Mesh(
      new THREE.SphereGeometry(100, 32, 16),
      new THREE.ShaderMaterial({
        uniforms: this.skyUniforms,
        vertexShader: 'varying vec3 vDir; void main() { vDir = normalize(position); gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.0); }',
        fragmentShader: `uniform vec3 horizon; uniform vec3 zenith; uniform float time; uniform float clear; uniform float murk; uniform vec3 haze; uniform sampler2D noise; varying vec3 vDir;
          void main() {
            float h = clamp(vDir.y, 0.0, 1.0);
            vec2 p = vDir.xz / (h + 0.22);
            float c = texture2D(noise, p * 0.05 + time * 0.0012).r * 0.6 + texture2D(noise, p * 0.13 - time * 0.002).r * 0.4;
            float cloud = smoothstep(0.35, 0.85, c) * smoothstep(0.0, 0.25, h);
            vec3 col = mix(horizon, zenith, pow(h, 0.55));
            gl_FragColor = vec4(mix(col, horizon * 1.25, cloud * 0.55 * (1.0 - 0.72 * clear)), 1.0);
            #include <tonemapping_fragment>
            #include <colorspace_fragment>
            // Fog is not tone-mapped. In thick weather the sky has to be the fog, or roofs stand out against it.
            #ifdef TONE_MAPPING
            gl_FragColor.rgb = mix(gl_FragColor.rgb, sRGBTransferOETF(vec4(horizon, 1.0)).rgb, murk);
            #else
            gl_FragColor.rgb = mix(gl_FragColor.rgb, haze, murk);
            #endif
          }`,
        side: THREE.BackSide, depthWrite: false, fog: false,
      }),
    );
    this.dome.renderOrder = -1;
    this.root.add(this.dome);
  }

  #snowfall(count) {
    this.flakes = new Float32Array(count * 3);
    const random = rng(5);
    for (let i = 0; i < count; i++) this.flakes.set([random() * 30, random() * 12, random() * 30], i * 3);
    const g = new THREE.BufferGeometry();
    g.setAttribute('position', new THREE.BufferAttribute(new Float32Array(count * 3), 3));
    this.snow = new THREE.Points(g, new THREE.PointsMaterial({ map: spriteTexture('blob'), color: 0xe4ebf6, size: 0.075, sizeAttenuation: true, transparent: true, opacity: 0.7, depthWrite: false }));
    this.snow.frustumCulled = false;
    this.root.add(this.snow);
  }

  /** How much of a gunshot gets anywhere tonight. */
  get shotCarries() {
    return shotCarries(this.weather, this.indoors);
  }

  isIndoors(x, y, z) {
    return this.interiors.some((b) => inside(b, x, y, z));
  }

  /** `sky` comes from DayNight. */
  update(dt, sky, camera) {
    this.time += dt;
    const eye = camera.position;
    const room = this.interiors.find((b) => inside(b, eye.x, eye.y, eye.z));
    this.room = room ?? null;
    this.indoors += ((room ? 1 : 0) - this.indoors) * Math.min(1, dt * 4);
    const outside = 1 - this.indoors;

    const fog = this.scene.fog;
    const { weather } = this;
    weather.update(dt);
    // By day the same weather is lighter, so the tint follows the sky up.
    const lift = 1 + 1.6 * (1 - sky.streetlight);
    fog.color.setRGB(...sky.fog.map((v, i) => v + (weather.tint[i] * lift - v) * weather.mix), THREE.SRGBColorSpace);
    // The thicker the weather, the less sky there is to tell apart from it.
    this.skyUniforms.horizon.value.copy(fog.color).multiplyScalar(1.5 - 0.5 * weather.mix);
    // Low cloud over a town holds some of its sodium light.
    this.skyUniforms.horizon.value.r += 0.012 * sky.streetlight;
    this.skyUniforms.horizon.value.g += 0.005 * sky.streetlight;
    this.skyUniforms.haze.value.setRGB(...undoToneMap(this.skyUniforms.horizon.value.toArray()));
    this.skyUniforms.zenith.value.copy(fog.color).multiplyScalar(0.34 + 0.5 * weather.mix).lerp(CLEAR_BLUE, weather.dawn);
    this.skyUniforms.clear.value = weather.dawn;
    this.skyUniforms.murk.value = Math.min(1, Math.max(0, (weather.mix - 0.6) / 0.22));
    this.skyUniforms.time.value = this.time;
    fog.color.multiplyScalar(0.3 + 0.7 * outside);
    fog.density = sky.fogDensity * this.fogScale * (0.55 * (1 - outside) + outside * weather.fog);
    this.dome.position.copy(eye);

    this.hemi.color.setRGB(...sky.ambient, THREE.SRGBColorSpace);
    this.hemi.groundColor.setRGB(...sky.ground, THREE.SRGBColorSpace);
    this.hemi.intensity = sky.ambientIntensity * 2 * ((room?.ambient ?? 0.4) * this.indoors + outside * weather.ambient);
    this.sun.color.setRGB(...sky.sun, THREE.SRGBColorSpace);
    this.sun.intensity = sky.sunIntensity * 2 * outside;
    this.#aimSun(eye, sky.sunDir);
    setDust(this.time);

    for (const f of this.fixtures) this.#show(f, dt, sky, camera);
    this.#assign(dt, eye, camera);
    this.#rim(sky, outside);
    for (const { mesh, opacity } of this.shafts) {
      const d = mesh.position.distanceTo(eye);
      const strength = mesh.material.uniforms.opacity;
      strength.value = opacity * sky.streetlight * outside * Math.exp(-((d * fog.density * 0.8) ** 2)) * Math.min(1, d / 3);
      mesh.visible = strength.value > 0.004;
    }
    this.frame += 1;
    // One shadow map a frame at most, in turn, unless the preset can afford them all.
    this.keys.forEach(({ light }, i) => { if ((this.frame + i) % this.preset.every === 0) light.shadow.needsUpdate = light.intensity > 0.01; });
    if (this.preset.sun && (this.frame + this.keys.length) % this.preset.every === 0) this.sun.shadow.needsUpdate = this.sun.intensity > 0.02;
    this.burst.intensity *= Math.exp(-dt * 24);

    const flakes = this.snow.material;
    flakes.opacity = weather.opacity * (0.75 + 0.25 * sky.snowfall);
    flakes.size = weather.size * (weather.fall > 4 ? 6 : 1.35); // a needle is long, a flake is not
    const kind = weather.fall > 4 ? 'needle' : 'blob';
    if (this.flakeKind !== kind) {
      this.flakeKind = kind;
      flakes.map = spriteTexture(kind);
    }
    this.snow.geometry.setDrawRange(0, Math.round((this.flakes.length / 3) * Math.min(1, weather.amount)));
    this.#moveSnow(eye);
  }

  #show(f, dt, sky, camera) {
    f.update(dt, this.time, sky);
    // Lit parts go past white in the HDR chain. That is what bloom looks for.
    for (const face of f.faces) face.material.color.copy(face.off).lerp(face.on, f.level).multiplyScalar(1 + (this.shine - 1) * Math.min(1, f.level));
    if (f.glow) {
      f.glow.quaternion.copy(camera.quaternion);
      f.glow.material.opacity = 0.5 * f.level;
      f.glow.visible = f.level > 0.02;
    }
    if (f.cone) {
      const { mesh, opacity, radius } = f.cone;
      // Driven snow holds a beam in: narrower, and brighter for it.
      const reach = f.zone ? 1 : this.weather.reach;
      mesh.scale.set(reach, 1, reach);
      const d = Math.hypot(camera.position.x - mesh.position.x, camera.position.z - mesh.position.z);
      // Fade the shaft as the camera walks into it, or its edge cuts across the view.
      const near = Math.min(1, Math.max(0, (d - radius * 0.9) / 3));
      const strength = mesh.material.uniforms.opacity;
      strength.value = opacity * (1 + (1 - reach) * 1.6) * near * f.level * (f.sky ? sky.cone : 1) * Math.exp(-((d * this.scene.fog.density * 0.8) ** 2));
      mesh.visible = strength.value > 0.006;
    }
  }

  /** The sun's shadows follow the camera in whole texels, so edges do not crawl as Howard walks. */
  #aimSun(eye, dir) {
    const { sun, preset } = this;
    const grid = (SUN_REACH * 2) / Math.max(256, preset.sun);
    const [x, y, z] = [eye.x, eye.y, eye.z].map((v) => Math.round(v / grid / 8) * grid * 8);
    sun.target.position.set(x, y, z);
    sun.position.set(...dir).multiplyScalar(50).add(sun.target.position);
  }

  /** What catches on the edge of a shoulder: the sky, and the strongest lamp nearby. */
  #rim(sky, outside) {
    RIM.rimCool.value.copy(this.hemi.color).lerp(this.sun.color, 0.35).multiplyScalar(0.26 * sky.ambientIntensity * (0.3 + 0.7 * outside));
    const best = this.slots.reduce((a, b) => (b.light.intensity > (a?.light.intensity ?? 0) ? b : a), null);
    if (!best?.fixture) {
      RIM.rimWarm.value.setScalar(0);
      return;
    }
    RIM.rimWarm.value.copy(best.fixture.color).multiplyScalar(Math.min(2.2, best.fixture.intensity * best.fixture.level * best.gain * 0.045));
    RIM.rimLamp.value.copy(best.light.position);
  }

  /** The overhead lamps nearest what Howard is looking at lend most of their light to the keys, which can throw a shadow. */
  #lendKeys(dt, camera) {
    if (!this.keys.length) return;
    const look = camera.getWorldDirection(this.ahead ??= new THREE.Vector3()).multiplyScalar(4).add(camera.position);
    const zone = this.room?.id ?? null;
    const worth = ({ fixture: f }) => (f.intensity * f.level * (f.zone === zone ? 1 : 0.2)) / (4 + (f.pos[0] - look.x) ** 2 + (f.pos[2] - look.z) ** 2);
    const over = this.slots.filter((s) => s.fixture?.overhead && s.gain > 0.5).sort((a, b) => worth(b) - worth(a)).slice(0, this.keys.length);
    for (const k of this.keys) {
      const keep = k.fixture && over.some((s) => s.fixture === k.fixture);
      k.gain = Math.min(1, Math.max(0, k.gain + (keep ? dt * 3 : -dt * 4)));
      if (k.gain === 0) {
        k.fixture = over.find((s) => !this.keys.some((o) => o.fixture === s.fixture))?.fixture ?? null;
        if (k.fixture) k.light.shadow.needsUpdate = true;
      }
      const slot = k.fixture && this.slots.find((s) => s.fixture === k.fixture);
      const share = slot ? KEY_SHARE[k.fixture.zone ? 'indoors' : 'outdoors'] * k.gain : 0;
      const { light } = k;
      light.intensity = slot ? slot.light.intensity * share : 0;
      if (!slot) continue;
      slot.light.intensity *= 1 - share;
      light.color.copy(slot.light.color);
      light.distance = slot.light.distance;
      light.decay = slot.light.decay;
      light.position.copy(slot.light.position);
      light.target.position.copy(light.position).y -= 1;
    }
  }

  /** Hand the real lights to whichever fixtures light the most of what the camera can see. */
  #assign(dt, eye, camera) {
    const zone = this.room?.id ?? null;
    const score = (f) => {
      if (f.level < 0.02) return 0;
      const d = Math.hypot(f.pos[0] - eye.x, f.pos[1] - eye.y, f.pos[2] - eye.z);
      return (f.intensity * f.level * (f.zone === zone ? 1 : 0.35)) / (1 + (d / f.range) ** 2 * 3);
    };
    const wanted = this.fixtures.map((f) => [score(f), f]).filter(([s]) => s > 0.2).sort((a, b) => b[0] - a[0]).slice(0, POOL).map(([, f]) => f);
    for (const s of this.slots) {
      const keep = s.fixture && wanted.includes(s.fixture);
      if (keep) s.gain = Math.min(1, s.gain + dt * 3);
      else {
        s.gain -= dt * 4;
        if (s.gain <= 0 || !s.fixture) {
          s.gain = 0;
          s.fixture = wanted.find((f) => !this.slots.some((o) => o.fixture === f)) ?? null;
        }
      }
      const f = s.fixture;
      // A lamp left on in the morning is only a lamp left on.
      s.light.intensity = f ? f.intensity * f.level * s.gain * (f.zone ? 1 : 1 - 0.82 * this.weather.dawn) : 0;
      if (!f) continue;
      s.light.color.copy(f.color);
      s.light.distance = f.range * (f.zone ? 1 : 0.35 + 0.65 * this.weather.reach);
      s.light.decay = f.decay;
      s.light.position.set(...f.pos);
    }
    this.#lendKeys(dt, camera);
  }

  /** Lights reach full strength at once: after loading, not while playing. */
  settle(sky, camera) {
    for (let i = 0; i < 3; i++) this.update(1, sky, camera);
  }

  #moveSnow(eye) {
    const out = this.snow.geometry.attributes.position;
    const f = this.flakes;
    const t = this.time;
    const [dx, dy, dz] = this.weather.drift;
    const flutter = this.weather.fall > 4 ? 0 : 0.25;
    const near = this.interiors.filter((b) => eye.x > b.x0 - 16 && eye.x < b.x1 + 16 && eye.z > b.z0 - 16 && eye.z < b.z1 + 16);
    const wrap = (v, size) => ((v % size) + size) % size;
    for (let i = 0; i < f.length; i += 3) {
      const x = wrap(f[i] + dx + Math.sin(t + i) * flutter - eye.x, 30) - 15 + eye.x;
      const y = wrap(f[i + 1] - dy - eye.y, 12) - 5 + eye.y;
      const z = wrap(f[i + 2] + dz - eye.z, 30) - 15 + eye.z;
      const close = (x - eye.x) ** 2 + (y - eye.y) ** 2 + (z - eye.z) ** 2 < 1.2;
      const roofed = y < 0 || near.some((b) => x > b.x0 && x < b.x1 && z > b.z0 && z < b.z1 && y < b.y1);
      out.setXYZ(i / 3, x, close || roofed ? -500 : y, z);
    }
    out.needsUpdate = true;
  }
}
