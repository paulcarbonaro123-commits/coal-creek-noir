# Handoff

## Status: Milestone v0.1 "Coal Street Night Block" is playable start to finish

```
npm install
npm run dev      # play at the printed URL
npm test
npm run build    # writes dist/
```

## Controls

| Key | Action |
| --- | --- |
| `W A S D`, mouse | Move, look |
| `Shift` | Run |
| `C` (toggle) or `Ctrl` (hold) | Crouch |
| `Space` | Jump, let go of a ladder, climb out of the dumpster |
| `E` | Hands: pick up, use, climb, hide |
| Left mouse, `R` | Fire, reload |
| `Tab` | Case Notepad (the world keeps running) |
| `M` | Compass marker on/off |
| `N` | Time-lapse to the next phase: night, morning, dusk |
| `P` | Pixel scale 0.5x / 1x |
| `F` | Full screen |
| `Esc` | Pause |
| `U` | **Debug:** play the V1 -> V2 evolution now |

Ladders work the Half-Life way: walk into one to grab it, forward climbs, look down to descend.

**Ctrl+W closes a browser tab** and a page cannot cancel that. `C` is the safe crouch. Full screen (`F`)
captures Ctrl+W in Chromium browsers, and elsewhere the page asks before closing.

With `npm run dev`, or `?debug` on a built page, the console has `coal.game` and `coal.input`.

## Walkthrough (spoilers)

1. Take the unlabeled bag by the closed Kessler Hardware window (north side, west of the theater).
2. Go into the alley past the burn barrel. The lookout warms up there for a few seconds, then patrols to
   the back lot. The dumpster hides you if you crouch inside it.
3. Use the storm hatch behind Valley Savings. Without salt it rattles loudly. With salt it thaws in 7 s.
   - Loud alternative: climb the fire escape, follow the humming cable along the catwalk, drop into the
     fenced enclosure and throw the breaker. The hatch thaws in 16 s, the floodlight comes on and the
     lookout comes to look. The crates get you back over the fence.
4. In the cellar, open the trunk (revolver V2), shoot the padlock, read the file.

Cassettes: west end of the fire-escape catwalk, inside the dumpster, on the tire stack at the end of
the dirt road.

## Architecture

| Path | What lives there |
| --- | --- |
| `data/` | Map, colliders, dialogue, weapons, notepad text. Plain data. |
| `src/game.js` | Wires simulation to pictures and sound. The frame loop's `tick` and `render`. |
| `src/engine/` | `collision`, `player`, `input`, `interaction`, `daynight`, `pixels` (64x64 canvas and bitmap font), `textures` |
| `src/audio/` | `synth` (every sound, as pure sample math), `engine` (Web Audio, `THREE.PositionalAudio`, wall muffling, reverb) |
| `src/world/` | `street` (static geometry, lights, sky), `props` (things that move), `people`, `lookout`, `perception`, `noise`, `puzzle` |
| `src/weapons/` | `revolver`: model shared by the viewmodel and the cutscene |
| `src/ui/` | `hud`, `notepad`, `evolution`, `style.css` |
| `tests/` | `modules`, `world`, `playthrough` (a bot walks both routes), `build` |

## Verification

- `npm test`: 36 of 36 pass. Covers imports, textures, every sound, map and colliders, puzzle states,
  hearing, sight, lookout patrol, both routes walked with real player physics, and the production bundle.
- `npm run build`: clean. 714 kB of JS (191 kB gzipped), most of it Three.js.
- Checked in a Chromium browser with no console errors, by scripted input at each location: both hatch
  solutions, all three cassettes, dumpster, catwalk, padlock with V1 and V2, all three phases, pause and
  resume. The production build was checked for start-up, being caught, the cutscene and 1x pixel scale. Measured output confirms the fire gets louder with proximity and the
  cassettes are silent beyond 5 m.
- About 4 ms per frame on integrated AMD graphics (231 draw calls, 11k triangles).

**Not yet checked:**
- Real pointer lock. The test browser refuses it, so mouse look was only exercised through the
  drag-to-look fallback.
- How the mix sounds to a person. Levels were measured, not listened to.
- Firefox and Safari.
- The deploy workflow, which has never run on GitHub.

## First deploy

In the GitHub repo, set **Settings > Pages > Source** to **GitHub Actions**. A push to `main` then tests,
builds and deploys. Pull requests run the same checks without deploying.

## Known gaps

- No save. Reloading the page restarts the block.
- Keepsake pockets are specified in `GAME_SPEC.md` but not built.
- The lookout is the only enemy and cannot hurt Howard, only walk him back to the street.
- Keyboard and mouse only.

## Next milestones

1. **v0.2 The Majestic:** the first puzzle interior and the Projectionist boss.
2. **v0.3 Pockets:** two-slot Keepsake loadout, saves, cassette playback in the notepad.
3. **v0.4 Task force:** Jess and Miles in person, and the coded letters as a readable puzzle.
4. **v0.5 Chapter 2 street block:** the courthouse square in bleak morning, flashlight V1 -> V2.
