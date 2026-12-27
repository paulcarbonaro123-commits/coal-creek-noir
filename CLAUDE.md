# Coal Street: project rules

First-person neo-noir detective game that should look and feel like a 1998 GoldSrc title.
Three.js + Vite, vanilla JS ES modules, no framework, no binary assets: every texture and
sound is generated in code.

Read `GAME_SPEC.md` for story and design. Read `HANDOFF.md` for current status before starting work.

## 1. Visual target: 1998 GoldSrc / Half-Life 1

- Low-poly geometry only. Boxes, prisms, short cylinders (5 to 8 sides), flat shading.
- Textures are procedural and exactly `64x64`, built in `src/engine/textures.js`, with
  `THREE.NearestFilter` for both `magFilter` and `minFilter`. Never bilinear, never mipmap-blended.
- Distance fog is always on. Night lighting is sodium-vapor orange against cold blue ambient.
- No shadow maps, PBR materials, bloom, SSAO or other post-processing. Fake it the 1998 way:
  blob shadows, additive cones, painted glow quads.
- Retro low-res render scaling (`0.5x`, upscaled with `image-rendering: pixelated`) is optional and
  toggled with `P`. Both modes must look right.

## 2. Interaction: no hand-holding UI

- NO floating "[Press E]" popups. NO yellow tutorial paint. NO outlines or glows on usable props.
- The only affordance is the center crosshair dot, which shifts color/shape slightly, and only
  within physical reach of a prop, hiding spot or climbable ladder.
- Hints live in the world: a sound, a cable you can follow, a line of Howard's inner monologue.
  Howard may describe a problem. He never states the solution.
- The Case Notepad (`Tab`) and the subtle compass marker (`M`) are the only navigation aids, and
  the player can turn the marker off.

## 3. Progression: evolutions, not stats

- NO RPG skill trees, XP, perk points or stat percentages.
- Weapons and tools evolve V1 -> V2 -> V3, Ratchet & Clank / Pokemon style. Each step changes the
  silhouette, gets a spinning low-poly wireframe cutscene, and unlocks a new verb
  (V2 revolver: shatters heavy padlocks).
- The only loadout is two Trench-Coat Pocket slots for Keepsakes.

## 4. Quality gate

Before pushing any branch, run both and get zero build, syntax or runtime errors:

```
npm run build
npm test
```

Then update `HANDOFF.md`. Do not claim a feature works unless you have run it.

## Architecture rules

- `data/` holds plain data: map, dialogue, weapons, notepad text. No Three.js, no DOM.
- Game logic that can be pure must be pure (`collision`, `daynight`, `noise`, `puzzle`,
  `perception`, `synth`), so `npm test` can run it in Node with no browser.
- No module may touch `window`, `document` or `AudioContext` at import time. Only
  `src/main.js` boots the game, and only when `document` exists. The tests import every module.
- The visuals and the collision world are both built from `data/map.js`. Never hand-place a wall in
  the renderer that has no entry there.
- Every noise the player can make goes through `game.emitNoise()`, so the AI hears what the player hears.

## Content guardrails

- The missing-girls plot is handled the way a serious crime novel would: through absence, paperwork,
  posters and the people left behind. Never depict or describe abuse, and never sexualize anyone.
- No drug-making detail. Violence is brief and not gory.
- All names, businesses and towns are fictional.
