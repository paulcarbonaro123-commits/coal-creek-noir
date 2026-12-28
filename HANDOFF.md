# Handoff

## Status: Milestone v0.5. A snowfall cold open, a found-footage tape, Devin, and three red herrings on a suspect board

Chapters 2 and 3 are written in `GAME_SPEC.md` but not built.

```
npm install
npm run dev      # play at the printed URL
npm test         # under 20 seconds
npm run build    # writes dist/
npm run lore     # after editing the tape note in vault/, rewrites src/data/loreData.js
```

## Controls

| Key | Action |
| --- | --- |
| `W A S D`, mouse | Move, look |
| `Shift` | Run |
| `C` (toggle) or `Ctrl` (hold) | Crouch. While the phone rings, `C` answers it instead |
| `Space` | Jump, let go of a ladder, leave a hiding spot. In a cutscene: skip (`Enter` too) |
| `E` | Hands: pick up, use, hide, talk, pull the cart |
| Hold `E` at a standpipe | Climb it (gloves needed). Let go to slide down. Hold at the top to go back down |
| Left mouse, `R` | Fire, reload |
| `1`, `3` | Revolver, Coachman shotgun (after 6/6 in Level 3) |
| `V` | Boot-Kick (after 6/6 in Level 1) |
| `Q` | Collar-Hook & Disarm (after 6/6 in Level 2) |
| `F` or right mouse | Lamp. V1: beam on/off. V2: arc flash (2.6 s to recharge) |
| `L` | Lamp beam on/off |
| `Tab` | Case Notepad (the world keeps running) |
| `J` | Notepad, tape page. One shelf per level: `<` `>` turn, `1` to `6` (and `0` for Tape 00) play or stop, `Z` and `X` change the two pockets |
| `K` | Notepad, suspect page |
| `B` | Replay found footage, once a tape has been found |
| `M` | Compass marker on/off |
| `N` | Time-lapse to the next phase: night, morning, dusk |
| `P` | Retro 0.5x pixels on/off |
| `W` on the pause screen, `Alt`+`W` in play | Playtest: next weather |
| `Esc` | Pause: settings and level select. Over found footage: stop the tape |

**Title:** black, snow, then the lamp and menu at 3.2 s. Any key or click skips to the menu.

**Menu (start and pause):** mouse sensitivity 0.15 to 2.50, volume, render scale, invert Y, and a button for
each level. Settings persist in `localStorage`. Jumping to a level grants the tools the story would have
given by then: Level 2 has the .357, Level 3 has the .357 and the arc lamp, both have the climbing gloves, and
each has the moves of the levels before it. "Debug: climbing gloves on" and "Grant 6/6 Moves" hand those over
anywhere. "Prototype Voice Readout" is on by default.

`W` alone could not cycle the weather in play, because it walks. That is why it takes `Alt` there.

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

On the way: the phone rings about 16 s in (`C`; the payphone rings back if missed). Luther is by Bus 17. Harlan's
card is wedged in the jimmied door of Gable's Rexall. The stockroom behind it is nailed shut: Boot-Kick.

Devin leans under the ON TAP sign at the Damp Lamp. Walking up starts the talk, and it puts Harlan and Hutch on the suspect page (`K`).
The trash drum by the bus stop has the feathers.

Tapes: fire-escape catwalk, the Rexall shop, inside the dumpster, by the Damp Lamp's front, by Bus 17, tire
stack at the end of the dirt road.
Pipes: west side of the union hall (roof hut with a hook board), back of the breaker cage (fire-escape catwalk).

### Level 2: Bus Depot & Railyard
1. Jess is by the sedan in the forecourt. Inside, the dispatcher's gate and keypad are dead.
2. Either follow the yellow conduit over the tracks to the shed, open the fuel valve, press the starter, read
   the charter number off the departure board and key it in (**4417**). Or push the luggage cart along the
   wall until it sits under the open transom, climb through, and hit the push bar.
3. Locker (lamp V1), workbench (lamp V2). Hidden ink points to the boxcar. Take the manifest.
4. Leave by the service road at the east end of the yard.

Off the yard, the school annex ("Steam Tunnel B"): Harlan walks out as Howard walks in, and Mercer has the
roster. In the boiler room, listen to the pipe and read Walt's note. Tapping the risers in the right order drops
the gauge and opens a panel to the room that is not on the plan. A wrong tap only resets the pressure.

The three red herrings, all optional and in any order:
- **Hutch:** the dented locker in the gym lobby, then the voice behind the chained gym doors, then the slip he pushes under them.
- **Mercer:** the key is in the *The Third Man* film can in the A.V. closet. In the darkroom, the pictures on the wire and the wall of tunnel
  prints. Ask Mercer, then turn over the print under the enlarger.
- **Walt:** the cot, the jars and the still in the boiler room. Ask Walt, then read the pressure chart.

Tape V-01 is in the VCR on the cart in the A.V. closet.

Tapes: newsstand in the hall, the annex behind Cinder, the hidden room, beside Halvorsen's cruiser, west end of
the railyard by the buffer, the terminal roof (pipe).
Pipes: front of the terminal (roof), warehouse wall at the west edge (balcony with a hook board).

### Level 3: Renewal Tow-Yard
1. Miles is behind the fence on the left. His deed notes go in the notepad.
2. Arc-flash the junction box by the garage. The guard walks out to look at it.
3. In the garage, throw the lift switch. The sedan rises off a drain: crouch through, under the fence.
4. West around the barn, shoot the lock on the counterweight, climb.
5. Sal. Flash a worklight near him (blind for 4 s, double damage), or flash him directly (1.5 s). Blown
   worklights come back after 14 s. Losing restarts the fight, not the level.
6. Down the loft stairs, his office, the safe.

The tire tracks by the gate are Harlan's, and finish his entry on the suspect page.

Jess rings after Miles. Bus 17 is under Sal's hoist with its dashcam still in it. Hale's escrow boxes are by the
fence. The tool crib is nailed shut: Boot-Kick.

Tapes: the garage roof (pipe), the door of Bus 17, the escrow boxes, the tire tracks by the gate, north-west
corner of the yard, the loft walkway.
Pipes: front of the garage (roof), east wall of the barn (hoist platform with a hook board).

### Howard's trunk (his dark sedan, by the start of every level)
3 tapes: Lineman's Pipe-Grip Gloves. 9: Jess's Shaved Brass Die. 18: Tape 00 and the Ported Subsonic Cylinder (revolver V3).
Tapes and gear carry between levels and survive level select, but not a page reload.

## Architecture

| Path | What lives there |
| --- | --- |
| `vault/` | The lore, as an Obsidian vault. Open the folder in Obsidian for the graph |
| `data/` | `levels` (the campaign list), `map`, `depot`, `towyard`, `build` (helpers), `rituals` (wards, marks, color pools), `gear` (milestones, moves, keepsakes), `weather`, `voices` (presets), `suspects` (names and clues), `footage` (tapes with a picture), dialogue, weapons, notepad. Plain data. |
| `src/data/loreData.js` | The tapes. Generated from the vault by `scripts/lore.mjs` |
| `src/data/dialogueRegistry.js` | Every spoken line with its id, speaker, gender and voice preset |
| `src/game.js` | Modes (title, play, paused, evolve, cutscene, footage, ending), level changes, damage, `tick` and `render` |
| `src/levels/` | `level` (shared: guards, tapes, pickups, ink, lights), `coalStreet`, `depot`, `towyard`, `props`, `redHerrings` (lockers, A.V. closet, darkroom, Walt's corner) |
| `src/engine/` | `surface` (paints color, height, roughness), `textures` (materials), `signage` (canvas art, live displays), `settings`, `physics` (acceleration, friction, wall slide, step-up), `pipes` (climb state), `collision`, `player`, `input`, `interaction`, `daynight`, `weather` |
| `src/world/` | `architecture` (trim kit), `symbols` (wards, stencils, hook boards, billboards), `environment` (lights, sky, fog), `humanoid`, `guard`, `boss`, `people` (and `Rival`), `suspects` (the board), `vehicles`, puzzles (`steampipe` is the new one), `perception`, `noise` |
| `src/weapons/` | `revolver`, `lamp`, `coachman`, `moves` (kick and hook): models shared by the viewmodel and the evolution cutscene |
| `src/audio/` | `synth` (every sound as sample math), `engine` (Web Audio, positional, muffling, reverb), `voiceSystem` (recorded line, else browser speech) |
| `src/ui/` | `coldOpen` (title snow and timing), `vhsPlayer` (the tube, the tape, the captions), `diningRoom` (what is on V-01), `menu`, `hud`, `phone`, `notepad`, `deck` (tape playback), `icons`, `evolution`, `cutscene` (scenes and the ending) |
| `tests/` | `campaign` (a bot plays every level through real input), `map-*` (one per level, so they run side by side), `movement` (physics and pipes), `progression` (tapes, trunk, pockets), `vault` (dossiers, links, tape text), `moves`, `town` (weather, pipe, phone, cast), `redherrings` (cold open, tape, scripts, suspect board, the three trails), `voice`, `world`, `systems`, `modules`, `build`, `harness` |

## Verification

- `npm test`: 156 of 156 pass. New in v0.5: the scrapbook and red herring notes, black to snow to title and the skip, the tape's
  picture, captions and sounds with nothing left running after `Space`, `Enter`, `Esc` or the end, all new scripts matching the vault, Devin's
  male voice preset, and suspects moving forward only. The bot walks to Devin, the drum and all three school trails, to NEW LEAD.
- From v0.4, still covered: every dossier with its IQ and ritual, 18 tapes (six per level) matching
  the vault word for word, each move locked at 5/6 and learned at 6/6, level select handing over earlier moves, doors
  and crates breaking, shove and disarm, the shotgun and its padlocks, all four weathers, the steam pipe, the phone,
  Harlan leaving, every line in the registry, and a recorded file winning over browser speech. The bot still finishes
  all three levels without any of the new moves.
- `npm run build`: no errors. 1,109 kB of JS (336 kB gzipped), most of it Three.js. Vite warns that this passed 1,000 kB.
- Checked by eye in a Chromium browser with scripted input, no console errors: the new fronts, bus, annex, boiler
  room, hidden room, cruiser, escrow boxes and crib, the weather of all three levels, the phone card, kick, hook and
  shotgun in hand, all three unlock cutscenes and the tape shelves. The New Jersey call was run live: Howard and
  Alexandra were given different voices.
- v0.5 by eye in the same browser, no console errors: the title, Devin and the sign, the drum, lockers, A.V. closet, darkroom, boiler room, the
  suspect page, and stills from the whole tape. Playing, stopping (`Esc`, `Space`) and replaying (`B`) the tape used real key presses.
- Measured for v0.4, not repeated for v0.5: 9 to 10 ms per frame (game step, draw and GPU wait) in all three levels at 1280x960 on integrated AMD graphics,
  measured from each level's start point.

**Not yet checked:**
- Frame rate with the new rooms and lights, and the title's timing at full speed. The test browser was in the background, which slows it down.
- Evelyn's voice and the tape's sounds by ear. "Slightly too quiet" is a number (0.5) until somebody listens.
- The vault in Obsidian itself. Its files and links are tested, but nobody has opened the graph.
- How the new movement feels to a person. The numbers are tested, the feel is not.
- Difficulty, by a person. The bot that finishes the levels ignores damage. Guards hurting Howard, guards going
  down, and losing to Sal are tested separately, but nobody has fought through fairly.
- Real pointer lock. The test browser refuses it, so mouse look only ran through drag-to-look.
- The voices by ear. The right voice, pitch and rate are requested, but nobody has judged how they sound.
- The sound mix. Every sound is synthesized and checked for errors, not listened to.
- High-density displays at full resolution. If it is slow, use Settings > Render scale > Performance.
- Firefox and Safari, and the deploy workflow, which has never run on GitHub.

## First deploy

In the GitHub repo, set **Settings > Pages > Source** to **GitHub Actions**. A push to `main` then tests,
builds and deploys. Pull requests run the same checks without deploying.

## Known gaps

- No save. Tapes and gear are lost on a page reload.
- No recorded voices yet: `audio/vo/` is empty, so every line uses the browser's speech. Which voices exist depends
  on the player's system. This one has two male and one female, told apart by pitch and rate.
- Lines written before v0.4 (the arguments, Sal's barks, the Collector's letter) may run past two sentences.
- Keepsakes: three exist. More are meant for Chapters 2 and 3.
- Chapters 2 and 3 are outlined in `GAME_SPEC.md`, not built.
- Keyboard and mouse only.

## Next milestones

1. **v0.6 Playtest pass:** saves, difficulty and movement tuning from real play, a sound mix by ear.
2. **v0.7 Chapter 2, "Bad Odds & Burn Barrels":** the courthouse square and the records annex.
