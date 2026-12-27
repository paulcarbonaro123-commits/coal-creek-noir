# Coal Street: project rules

First-person neo-noir detective game with early-2000s Valve grit (Half-Life 2, "Source-lite").
Three.js + Vite, vanilla JS ES modules, no framework, no binary assets: every texture and
sound is generated in code.

Read `GAME_SPEC.md` for story and design. Read `HANDOFF.md` for current status before starting work.

## 1. Visual target: Source-lite grit, 2004

- Surfaces are procedural, weathered and `256x256`, painted in `src/engine/surface.js` and turned into
  materials by `material(name)` in `src/engine/textures.js`: `THREE.LinearMipmapLinearFilter`,
  `SRGBColorSpace` color, plus a grayscale `bumpMap` (`bumpScale` 0.03 to 0.08) and a `roughnessMap`
  (`NoColorSpace`) on `MeshStandardMaterial`. Wet asphalt must catch neon and sodium light, brick must
  show mortar depth, metal must look rusted and oily.
- Lettering, posters and faces are canvas art in `src/engine/signage.js`.
- No bare boxes in view. Buildings use the trim kit in `src/world/architecture.js`: cornices, plinths,
  recessed windows, gabled roofs, drainpipes, AC units, chain-link and sagging power lines.
- People come from `createHumanoidCharacter()` in `src/world/humanoid.js`: elbows, knees, layered coats,
  sculpted heads. No box people. Their motion comes from the pose functions there.
- Distance fog is always on. Night lighting is sodium-vapor orange against cold blue ambient.
- No shadow maps, bloom, SSAO or other post-processing: use blob shadows, additive light shafts, painted
  glow. Never add or hide a light at run time (it recompiles every shader); set its intensity to 0.
- Render scale is native by default, `devicePixelRatio` capped at 2. Lower scales, including the old
  `0.5x` pixel look, are a choice in Settings (`P` toggles it). All of them must look right.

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
  (V2 revolver: shatters heavy padlocks. V2 lamp: reads hidden ink, blows out lights).
- Every cutscene shows one quiet corner prompt, `[SPACE] Skip Cutscene`. `Space` or `Enter` ends it at
  once, stops its sound, and leaves the game exactly as if it had played through.
- The only loadout is two Trench-Coat Pocket slots for Keepsakes.

## 4. Quality gate

Before pushing any branch, run both and get zero build, syntax or runtime errors:

```
npm run build
npm test
```

Then update `HANDOFF.md`. Do not claim a feature works unless you have run it.

## Architecture rules

- `data/` holds plain data: maps, levels, dialogue, weapons, notepad text. No Three.js, no DOM.
- Game logic that can be pure must be pure (`collision`, `daynight`, `noise`, `perception`, `settings`,
  `synth`, `surface`, the three puzzle files, `GuardBrain`, `SalBrain`), so `npm test` can run it in Node with no browser.
- No module may touch `window`, `document` or `AudioContext` at import time. Only
  `src/main.js` boots the game, and only when `document` exists. The tests import every module.
- A level is an entry in `data/levels.js`, a map file in `data/` and a script in `src/levels/`. Visuals
  and collision are both built from the map file. Never hand-place a wall that has no entry there.
- Every level must be finishable by the bot in `tests/campaign.test.js`, using real input.
- Every noise the player can make goes through `game.emitNoise()`, so the AI hears what the player hears.

## Content guardrails

- The missing-girls plot is handled the way a serious crime novel would: through absence, paperwork,
  posters and the people left behind. Never depict or describe abuse, and never sexualize anyone.
- No drug-making detail. Violence is brief and not gory.
- All names, businesses and towns are fictional.
