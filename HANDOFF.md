# Handoff

## Status: Milestone v0.2. Chapter 1 is playable start to finish: three levels and a boss

Chapters 2 and 3 are written in `GAME_SPEC.md` but not built.

```
npm install
npm run dev      # play at the printed URL
npm test         # about 11 seconds
npm run build    # writes dist/
```

## Controls

| Key | Action |
| --- | --- |
| `W A S D`, mouse | Move, look |
| `Shift` | Run |
| `C` (toggle) or `Ctrl` (hold) | Crouch |
| `Space` | Jump, let go of a ladder, leave a hiding spot. In a cutscene: skip (`Enter` too) |
| `E` | Hands: pick up, use, hide, talk, pull the cart |
| Left mouse, `R` | Fire, reload |
| `F` or right mouse | Lamp. V1: beam on/off. V2: arc flash (2.6 s to recharge) |
| `L` | Lamp beam on/off |
| `Tab` | Case Notepad (the world keeps running) |
| `M` | Compass marker on/off |
| `N` | Time-lapse to the next phase: night, morning, dusk |
| `P` | Retro 0.5x pixels on/off |
| `Esc` | Pause: settings and level select |

Changed since v0.1: `F` is the lamp now. Full screen moved to a button in the menu.

**Menu (start and pause):** mouse sensitivity 0.15 to 2.50, volume, render scale, invert Y, and a button for
each level. Settings persist in `localStorage`. Jumping to a level grants the tools the story would have
given by then: Level 2 has the .357, Level 3 has the .357 and the arc lamp.

Ladders work the Half-Life way: walk into one to grab it, forward climbs, look down to descend.

**Ctrl+W closes a browser tab** and a page cannot cancel that. `C` is the safe crouch. Full screen captures
Ctrl+W in Chromium browsers, and elsewhere the page asks before closing.

With `npm run dev`, or `?debug` on a built page, the console has `coal.game`, `coal.input`, `coal.settings`.

## Walkthrough (spoilers)

### Level 1: Coal Street
1. Take the unlabeled bag by the closed Kessler Hardware window.
2. Down the alley, past the lookout, to the storm hatch behind Valley Savings. Salt thaws it in 7 s.
   Loud alternative: fire escape, follow the cable, throw the breaker (16 s, and the lookout comes).
3. In the cellar: trunk (revolver V2), shoot the padlock, read the deed, leave by the coal tunnel.

Tapes: fire-escape catwalk, inside the dumpster, tire stack at the end of the dirt road.

### Level 2: Bus Depot & Railyard
1. Jess is by the sedan in the forecourt. Inside, the dispatcher's gate and keypad are dead.
2. Either follow the yellow conduit over the tracks to the shed, open the fuel valve, press the starter, read
   the charter number off the departure board and key it in (**4417**). Or push the luggage cart along the
   wall until it sits under the open transom, climb through, and hit the push bar.
3. Locker (lamp V1), workbench (lamp V2). Hidden ink points to the boxcar. Take the manifest.
4. Leave by the service road at the east end of the yard.

Tapes: newsstand in the hall, west end of the railyard by the buffer, behind the parked vans.

### Level 3: Renewal Tow-Yard
1. Miles is behind the fence on the left. His deed notes go in the notepad.
2. Arc-flash the junction box by the garage. The guard walks out to look at it.
3. In the garage, throw the lift switch. The sedan rises off a drain: crouch through, under the fence.
4. West around the barn, shoot the lock on the counterweight, climb.
5. Sal. Flash a worklight near him (blind for 4 s, double damage), or flash him directly (1.5 s). Blown
   worklights come back after 14 s. Losing restarts the fight, not the level.
6. Down the loft stairs, his office, the safe.

Tapes: garage bench, north-west corner of the yard, the loft walkway.

## Architecture

| Path | What lives there |
| --- | --- |
| `data/` | `levels` (the campaign list), `map`, `depot`, `towyard`, `build` (helpers), dialogue, weapons, notepad. Plain data. |
| `src/game.js` | Modes (title, play, paused, evolve, cutscene, ending), level changes, damage, `tick` and `render` |
| `src/levels/` | `level` (shared: guards, tapes, pickups, ink, lights), `coalStreet`, `depot`, `towyard`, `props` |
| `src/engine/` | `surface` (paints color, height, roughness), `textures` (materials), `signage` (canvas art, live displays), `settings`, `collision`, `player`, `input`, `interaction`, `daynight` |
| `src/world/` | `architecture` (trim kit), `environment` (lights, sky, fog), `humanoid`, `guard`, `boss`, `people`, `vehicles`, puzzles, `perception`, `noise` |
| `src/weapons/` | `revolver`, `lamp`: models shared by the viewmodel and the evolution cutscene |
| `src/audio/` | `synth` (every sound as sample math), `engine` (Web Audio, positional, muffling, reverb) |
| `src/ui/` | `menu`, `hud`, `notepad`, `evolution`, `cutscene` (scenes and the ending) |
| `tests/` | `campaign` (a bot plays every level through real input), `maps`, `world`, `systems`, `modules`, `build`, `harness` |

## Verification

- `npm test`: 80 of 80 pass. Three level loaders, humanoid rig and the whole cast, settings persistence, menu,
  cutscene skipping, all puzzle states, guard and Sal behavior, sealed maps, patrols, every tape and pickup
  reachable, the production bundle, and a bot that finishes all three levels by both Level 1 and Level 2 routes.
- `npm run build`: clean. 905 kB of JS (261 kB gzipped), most of it Three.js.
- Checked by eye in a Chromium browser with scripted input: menu, level select, pause, resume, sensitivity
  surviving a reload, the lamp evolution, hidden ink, notepad, Sal's scene, fight and blinding, the ending.
- 9 to 10 ms per frame on average, 15 ms at worst, at 1600x900 on integrated AMD graphics.

**Not yet checked:**
- Difficulty, by a person. The bot that finishes the levels ignores damage. Guards hurting Howard, guards going
  down, and losing to Sal are tested separately, but nobody has fought through fairly.
- Real pointer lock. The test browser refuses it, so mouse look only ran through drag-to-look.
- The sound mix. Every sound is synthesized and checked for errors, not listened to.
- High-density displays at full resolution. If it is slow, use Settings > Render scale > Performance.
- Firefox and Safari, and the deploy workflow, which has never run on GitHub.

## First deploy

In the GitHub repo, set **Settings > Pages > Source** to **GitHub Actions**. A push to `main` then tests,
builds and deploys. Pull requests run the same checks without deploying.

## Known gaps

- No save. Level select stands in for it.
- Keepsake pockets are specified but not built.
- Tapes are counted, not playable.
- Keyboard and mouse only.

## Next milestones

1. **v0.3 Pockets:** Keepsake loadout, saves, tape playback in the notepad, difficulty pass from playtests.
2. **v0.4 Chapter 2, "Bad Odds & Burn Barrels":** the courthouse square and the records annex.
