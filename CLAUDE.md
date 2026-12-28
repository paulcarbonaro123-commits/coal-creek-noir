# Coal Street: project rules

First-person neo-noir detective game with early-2000s Valve grit (Half-Life 2, "Source-lite").
Three.js + Vite, vanilla JS ES modules, no framework, no binary assets: every texture and
sound is generated in code.

Read `GAME_SPEC.md` for story and design. Read `HANDOFF.md` for current status before starting work.
`vault/` is the lore, as an Obsidian vault. If the game and the vault disagree about a fact, the vault wins.

## 0. Folder lanes

Story and engine work both happen in this session. The lanes keep them apart in the files, not between people.

- **Engine lane: `src/`, `data/`, `public/`, `tests/`, `scripts/`, `.github/`.** (`public/` does not exist yet.)
- **Narrative vault lane: `vault/`.** Editable here. Change it when the user asks for story work or hands over a drop. Do not rewrite
  existing prose as a side effect of an engine task.
- Vault notes marked `status: blueprint` or `status: review` are proposals. "The vault wins" does not apply to them, and nothing in
  them gets built, or treated as settled, until the user says so. Open questions are listed in `HANDOFF.md`: ask before settling one.
- **The bridge: `src/data/`.** Every spoken line, tape, suspect, notepad page, chapter and level title. Plain data with clear ids, so a
  story drop is swapped in here without touching Three.js code. The schema is in `HANDOFF.md`.
- **`story_drops/`** holds engine data that arrived before its level was built. The game never imports it.
- Story text never goes in `src/levels/`, `src/world/` or `src/ui/`: put it in the bridge and import it. Maps, gear, weapon and weather
  numbers are engine tuning, and stay in `data/`.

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
- Distance fog is always on. Night lighting is sodium-vapor orange against cold blue ambient, with pools of
  the four colors in `PALETTE` (`data/rituals.js`): crimson, verdigris, amber, and violet for hidden ink only.
- The town's wards and the ring's marks (red cloth, salt, inverted lamps, hook boards, billboards) are placed
  in `data/rituals.js` and drawn by `src/world/symbols.js`.
- No shadow maps, bloom, SSAO or other post-processing: use blob shadows, additive light shafts, painted
  glow. Never add or hide a light at run time (it recompiles every shader); set its intensity to 0.
- Render scale is native by default, `devicePixelRatio` capped at 2. Lower scales, including the old
  `0.5x` pixel look, are a choice in Settings (`P` toggles it). All of them must look right.

## 2. Interaction: no hand-holding UI

- NO floating "[Press E]" popups. NO yellow tutorial paint. NO outlines or glows on usable props.
- Three exceptions, and no more: the small standpipe line and grip ring (`Hold [E] Climb Pipe`), the card
  that slides in when a tape, keepsake or piece of found footage is collected, and the card of a ringing phone (`[C] Answer`).
- The only affordance is the center crosshair dot, which shifts color/shape slightly, and only
  within physical reach of a prop, hiding spot or climbable ladder.
- Hints live in the world: a sound, a cable you can follow, a line of Howard's inner monologue.
  Howard may describe a problem. He never states the solution.
- The Case Notepad (`Tab`, suspects on `K`, tapes on `J`) and the subtle compass marker (`M`) are the only navigation aids, and
  the player can turn the marker off.

## 3. Progression: evolutions, not stats

- NO RPG skill trees, XP, perk points or stat percentages.
- Weapons and tools evolve V1 -> V2 -> V3, Ratchet & Clank / Pokemon style. Each step changes the
  silhouette, gets a spinning low-poly wireframe cutscene, and unlocks a new verb
  (V2 revolver: shatters heavy padlocks. V2 lamp: reads hidden ink, blows out lights).
- Every cutscene shows one quiet corner prompt, `[SPACE] Skip Cutscene`. `Space` or `Enter` ends it at
  once, stops its sound, and leaves the game exactly as if it had played through.
- The only loadout is two Trench-Coat Pocket slots for Keepsakes.
- Howard has weight. No double jump, no dash. He gets higher by climbing a standpipe with both hands
  (`src/engine/pipes.js`), and only once he owns the gloves. No main objective may need the gloves.
- Every level hides six tapes. All six teach one move for good: `V` Boot-Kick (Level 1), `Q` Collar-Hook
  (Level 2), slot `3` Coachman (Level 3). See `MOVES` in `data/gear.js`. No main objective and no tape may need one.
- Suspects are not stats either. `src/data/suspects.js` lists clues, and a name only moves forward: active suspect, cleared, new lead.
  A red herring is always optional, and each one ends by pointing at something true.
- Tapes also pay out at the trunk of Howard's car at 3, 9 and 18 (`MILESTONES` in `data/gear.js`).

- Found footage (`src/data/vhsTapes.js`, `src/ui/vhsPlayer.js`) counts as a cutscene, and `Esc` stops it too. The title's cold open skips on any key.

## 4. Quality gate

Before pushing any branch, run both and get zero build, syntax or runtime errors:

```
npm run build
npm test
```

Then update `HANDOFF.md`. Do not claim a feature works unless you have run it.

## Architecture rules

- `data/` (maps, gear, weather) and `src/data/` (story) hold plain data. No Three.js, no DOM.
- Tape text lives in `vault/03_Cassettes_and_Episodes/Chapter_1_Tapes.md`. Edit it there and run `npm run lore`, which
  rewrites `src/data/cassettes.js`. Never edit that file by hand: the tests compare the two.
- Game logic that can be pure must be pure (`physics`, `pipes`, `collision`, `daynight`, `noise`, `perception`, `settings`,
  `synth`, `surface`, `voiceSystem`, the `Weather` class and rules in `weatherSystem`, the four puzzle files, `GuardBrain`, `SalBrain`), so `npm test` can run it in Node with no browser.
- No module may touch `window`, `document` or `AudioContext` at import time. Only
  `src/main.js` boots the game, and only when `document` exists. The tests import every module.
- Social-media finds start as a copy of `vault/04_Social_Scrapbook/Scrapbook_Inbox_Template.md`. Red herrings live in `vault/05_Red_Herrings/`.
  The tests hold the scripts in both folders to the game's dialogue, word for word.
- A level is an entry in `src/data/episodes.js` (title, chapter, weather) and `data/levels.js` (geometry, guards, gear), a map file in `data/` and a script in `src/levels/`. Visuals
  and collision are both built from the map file. Never hand-place a wall that has no entry there.
- Every level must be finishable by the bot in `tests/campaign.test.js`, using real input.
- Every spoken line has an entry in `src/data/dialogueRegistry.js` (`lineId`, `speaker`, `gender`, `voicePreset`).
  A recording dropped in at `audio/vo/<lineId>.ogg` replaces the prototype voice, with no code change.
- Weather is data (`data/weather.js`). It changes fog, light, grip and how far footsteps and gunshots carry, never the route.
  Four seasons run the campaign: `ch1_hard_freeze`, `ch2_dirty_slush_thaw`, `ch3_ridge_blizzard`, `epilogue_spring_thaw`.
  `src/world/weatherSystem.js` dresses a level for them. A new level needs its eaves, boilers, ruts and nails in `SEASON_SPOTS`.
- Every noise the player can make goes through `game.emitNoise()`, so the AI hears what the player hears.

## Content guardrails

- The missing-girls plot is handled the way a serious crime novel would: through absence, paperwork,
  posters and the people left behind. Never depict or describe abuse, and never sexualize anyone.
- No drug-making detail. Violence is brief and not gory.
- All names, businesses and towns are fictional.
- Spoken lines are one or two sentences. Backstory goes in props, the notepad or the vault.
