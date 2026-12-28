// Draws a frame. Low goes straight to the canvas. Medium and High go through an HDR chain:
// the world, contact shading, bloom, then tone mapping. If the chain cannot start, everything still draws the plain way.
import * as THREE from 'three';
import { EffectComposer } from 'three/addons/postprocessing/EffectComposer.js';
import { OutputPass } from 'three/addons/postprocessing/OutputPass.js';
import { FullScreenQuad, Pass } from 'three/addons/postprocessing/Pass.js';
import { SMAAPass } from 'three/addons/postprocessing/SMAAPass.js';
import { UnrealBloomPass } from 'three/addons/postprocessing/UnrealBloomPass.js';
import { DEFAULT_GRAPHICS, EXPOSURE, GRAPHICS, undoToneMap, usesPost } from './quality.js';

/** Signs, bulbs and flames are drawn this much brighter in the chain, so that bloom finds them and nothing else. */
export const EMISSIVE = 2.4;
const BLOOM = { strength: 0.17, radius: 0.55, threshold: 0.82, knee: 0.5 };

/** The level, then whatever Howard is holding, in front of everything. Leaves its depth behind for the next pass. */
class WorldPass extends Pass {
  constructor() {
    super();
    this.needsSwap = false;
    this.fog = new THREE.Color();
  }

  render(renderer, writeBuffer, readBuffer) {
    const { scene, camera, overlay } = this;
    const { fog } = scene;
    renderer.setRenderTarget(readBuffer);
    renderer.clear();
    if (fog) {
      this.fog.copy(fog.color);
      fog.color.setRGB(...undoToneMap(this.fog.toArray()));
    }
    renderer.render(scene, camera);
    if (fog) fog.color.copy(this.fog);
    if (!overlay) return;
    // His hands get the front hundredth of the depth range. Clearing depth instead would leave nothing for the contact pass.
    const gl = renderer.getContext();
    gl.depthRange(0, 0.01);
    overlay(renderer);
    gl.depthRange(0, 1);
  }
}

const FULLSCREEN = 'varying vec2 vUv; void main() { vUv = uv; gl_Position = vec4(position.xy, 1.0, 1.0); }';
const DEPTH = `
  uniform sampler2D tDepth; uniform vec2 clip; uniform vec2 lens; varying vec2 vUv;
  float raw(vec2 uv) { return texture2D(tDepth, uv).x; }
  float dist(vec2 uv) { float z = raw(uv) * 2.0 - 1.0; return 2.0 * clip.x * clip.y / (clip.y + clip.x - z * (clip.y - clip.x)); }
  vec3 place(vec2 uv, float d) { return vec3((uv * 2.0 - 1.0) * lens * d, -d); }`;

/**
 * Soft shade where surfaces meet, from depth alone, at half size. Sits curbs, corners and boots down in the world.
 * It fades out with distance and with fog, or everything far off would get a dark outline.
 */
class ContactPass extends Pass {
  constructor() {
    super();
    const target = () => new THREE.WebGLRenderTarget(1, 1, { format: THREE.RedFormat, depthBuffer: false });
    this.shade = [target(), target()];
    const make = (uniforms, fragmentShader) => new THREE.ShaderMaterial({
      uniforms: { tDepth: { value: null }, clip: { value: new THREE.Vector2(0.05, 160) }, lens: { value: new THREE.Vector2(1, 1) }, texel: { value: new THREE.Vector2() }, ...uniforms },
      vertexShader: FULLSCREEN, fragmentShader: DEPTH + fragmentShader, depthTest: false, depthWrite: false,
    });
    this.gather = make({ fog: { value: 0 } }, `
      uniform vec2 texel; uniform float fog;
      const float REACH = 0.62;
      float noise(vec2 p) { return fract(52.9829189 * fract(dot(p, vec2(0.06711056, 0.00583715)))); }
      void main() {
        float z = raw(vUv);
        if (z < 0.011 || z > 0.99999) { gl_FragColor = vec4(1.0); return; }
        float d = dist(vUv);
        float fade = exp(-fog * fog * d * d * 1.6) * smoothstep(34.0, 14.0, d);
        if (fade < 0.02) { gl_FragColor = vec4(1.0); return; }
        vec3 p = place(vUv, d);
        // The flatter of the two neighbors on each axis, so a normal never leans across an edge.
        vec2 dx = vec2(texel.x, 0.0); vec2 dy = vec2(0.0, texel.y);
        vec3 r = place(vUv + dx, dist(vUv + dx)) - p; vec3 l = p - place(vUv - dx, dist(vUv - dx));
        vec3 u = place(vUv + dy, dist(vUv + dy)) - p; vec3 b = p - place(vUv - dy, dist(vUv - dy));
        vec3 n = normalize(cross(abs(r.z) < abs(l.z) ? r : l, abs(u.z) < abs(b.z) ? u : b));
        float spin = noise(gl_FragCoord.xy) * 6.2832;
        vec2 span = min(vec2(0.16), REACH / (d * lens * 2.0));
        float sum = 0.0;
        for (int i = 0; i < 12; i++) {
          float k = (float(i) + 0.5) / 12.0;
          float a = spin + float(i) * 2.399963;
          vec2 uv = vUv + vec2(cos(a), sin(a)) * span * k;
          float zi = raw(uv);
          if (zi < 0.011) continue;
          vec3 v = place(uv, dist(uv)) - p;
          float vv = dot(v, v);
          float near = max(0.0, 1.0 - vv / (REACH * REACH));
          sum += near * max(0.0, dot(v, n) / sqrt(vv + 1e-5) - 0.12);
        }
        gl_FragColor = vec4(1.0 - fade * min(1.0, sum / 12.0 * 2.6));
      }`);
    this.blur = make({ tShade: { value: null }, along: { value: new THREE.Vector2() } }, `
      uniform sampler2D tShade; uniform vec2 along;
      void main() {
        float d = dist(vUv); float sum = texture2D(tShade, vUv).r; float all = 1.0;
        for (int i = -3; i <= 3; i++) {
          if (i == 0) continue;
          vec2 uv = vUv + along * float(i);
          float w = exp(-float(i * i) * 0.16) * max(0.0, 1.0 - abs(dist(uv) - d) / (0.06 + d * 0.03));
          sum += texture2D(tShade, uv).r * w; all += w;
        }
        gl_FragColor = vec4(sum / all);
      }`);
    this.mix = new THREE.ShaderMaterial({
      uniforms: { tDiffuse: { value: null }, tShade: { value: null } }, vertexShader: FULLSCREEN, depthTest: false, depthWrite: false,
      // Light that is its own source is not in anybody's shade. What is left goes blue, not black.
      fragmentShader: `uniform sampler2D tDiffuse; uniform sampler2D tShade; varying vec2 vUv;
        void main() {
          vec4 c = texture2D(tDiffuse, vUv); float s = texture2D(tShade, vUv).r;
          s = mix(s, 1.0, smoothstep(0.7, 1.6, max(c.r, max(c.g, c.b))));
          gl_FragColor = vec4(c.rgb * mix(vec3(0.16, 0.18, 0.24), vec3(1.0), s), 1.0);
        }`,
    });
    this.quad = new FullScreenQuad(null);
  }

  setSize(w, h) {
    this.half = [Math.max(1, Math.round(w / 2)), Math.max(1, Math.round(h / 2))];
    for (const t of this.shade) t.setSize(...this.half);
  }

  #draw(renderer, material, target) {
    this.quad.material = material;
    renderer.setRenderTarget(target);
    this.quad.render(renderer);
  }

  render(renderer, writeBuffer, readBuffer) {
    const { camera, scene } = this;
    const [w, h] = this.half;
    const tall = Math.tan(THREE.MathUtils.degToRad(camera.fov) / 2);
    for (const { uniforms: u } of [this.gather, this.blur]) {
      u.tDepth.value = this.depth;
      u.clip.value.set(camera.near, camera.far);
      u.lens.value.set(tall * camera.aspect, tall);
      u.texel.value.set(1 / w, 1 / h);
    }
    this.gather.uniforms.fog.value = scene.fog?.density ?? 0;
    this.#draw(renderer, this.gather, this.shade[0]);
    for (const [from, to, x, y] of [[0, 1, 1 / w, 0], [1, 0, 0, 1 / h]]) {
      this.blur.uniforms.tShade.value = this.shade[from].texture;
      this.blur.uniforms.along.value.set(x, y);
      this.#draw(renderer, this.blur, this.shade[to]);
    }
    this.mix.uniforms.tDiffuse.value = readBuffer.texture;
    this.mix.uniforms.tShade.value = this.shade[0].texture;
    this.#draw(renderer, this.mix, this.renderToScreen ? null : writeBuffer);
  }

  dispose() {
    for (const x of [...this.shade, this.gather, this.blur, this.mix, this.quad]) x.dispose();
  }
}

export class Graphics {
  constructor(renderer, name = DEFAULT_GRAPHICS) {
    this.renderer = renderer;
    this.composer = null;
    this.broken = false;
    this.size = [1, 1, 1];
    // The harness and very old browsers have no WebGL 2 to ask. They get the plain path.
    this.able = Boolean(renderer.capabilities?.isWebGL2 ?? renderer.capabilities) && typeof renderer.setRenderTarget === 'function';
    this.setPreset(name);
  }

  get preset() {
    return GRAPHICS[this.name];
  }

  /** True while frames go through the HDR chain. */
  get post() {
    return Boolean(this.composer);
  }

  setPreset(name) {
    this.name = Object.hasOwn(GRAPHICS, name) ? name : DEFAULT_GRAPHICS;
    const { renderer, preset } = this;
    this.composer?.passes.forEach((p) => p.dispose?.());
    this.composer?.dispose();
    this.composer = null;
    if (renderer.shadowMap) {
      renderer.shadowMap.enabled = preset.shadow > 0;
      renderer.shadowMap.type = THREE.PCFShadowMap;
    }
    if (this.able && !this.broken && usesPost(preset)) {
      try {
        this.#chain(preset);
        this.setSize(...this.size);
      } catch (error) {
        this.#giveUp(error);
      }
    }
    return this.name;
  }

  #giveUp(error) {
    console.warn('Drawing without effects:', error);
    this.broken = true;
    this.composer = null;
    this.renderer.setRenderTarget?.(null);
  }

  #chain(preset) {
    const { renderer } = this;
    // Half the memory of half floats, which matters when the graphics chip shares it with everything else.
    const packed = renderer.extensions?.has('EXT_color_buffer_float');
    const target = new THREE.WebGLRenderTarget(1, 1, packed ? { format: THREE.RGBFormat, type: THREE.UnsignedInt101111Type } : { type: THREE.HalfFloatType });
    const composer = new EffectComposer(renderer, target);
    composer.setPixelRatio(1); // sizes come in as real pixels
    // The world always lands on the second target, so only that one pays for samples and depth.
    composer.renderTarget1.depthBuffer = false;
    composer.renderTarget2.samples = preset.samples;
    this.world = new WorldPass();
    composer.addPass(this.world);
    this.contact = null;
    if (preset.contact) {
      composer.renderTarget2.depthTexture = new THREE.DepthTexture(1, 1, THREE.UnsignedIntType);
      this.contact = new ContactPass();
      this.contact.depth = composer.renderTarget2.depthTexture;
      composer.addPass(this.contact);
    }
    if (preset.bloom) {
      const bloom = new UnrealBloomPass(new THREE.Vector2(1, 1), BLOOM.strength, BLOOM.radius, BLOOM.threshold);
      bloom.highPassUniforms.smoothWidth.value = BLOOM.knee;
      // One glint off a windshield can be a hundred times brighter than a lamp. It gets to be a glint, not a searchlight.
      const high = bloom.materialHighPassFilter;
      high.fragmentShader = high.fragmentShader.replace('texture2D( tDiffuse, vUv )', 'min( texture2D( tDiffuse, vUv ), vec4( 2.6 ) )');
      const resize = bloom.setSize.bind(bloom);
      bloom.setSize = (w, h) => resize(w * preset.bloom, h * preset.bloom);
      composer.addPass(bloom);
    }
    composer.addPass(new OutputPass());
    if (preset.smaa) composer.addPass(new SMAAPass()); // on finished color, where an edge looks like one
    this.composer = composer;
  }

  /** Canvas size in CSS pixels, and how many real ones go in each. */
  setSize(w, h, ratio = 1) {
    this.size = [w, h, ratio];
    this.composer?.setSize(Math.max(1, Math.round(w * ratio)), Math.max(1, Math.round(h * ratio)));
  }

  /** `overlay(renderer)` draws on top of the world with its depth still in place. */
  render(scene, camera, overlay = null) {
    const { renderer, composer } = this;
    if (composer) {
      try {
        Object.assign(this.world, { scene, camera, overlay });
        if (this.contact) Object.assign(this.contact, { scene, camera });
        composer.readBuffer = composer.renderTarget2;
        composer.writeBuffer = composer.renderTarget1;
        composer.render(0);
        renderer.setRenderTarget(null);
        return;
      } catch (error) {
        this.#giveUp(error);
      }
    }
    renderer.render(scene, camera);
    if (overlay) {
      renderer.clearDepth();
      overlay(renderer);
    }
  }

  /** Build the shaders this preset will use, now rather than on the first frame. */
  compile(scene, camera) {
    const { renderer } = this;
    if (!renderer.compile) return;
    if (this.composer) renderer.setRenderTarget(this.composer.renderTarget2);
    renderer.compile(scene, camera);
    if (this.composer) renderer.setRenderTarget(null);
  }
}

export { EXPOSURE };
