# Coal Street: project rules

First-person neo-noir detective game in **stylized realism**: painterly surfaces, rounded shapes and soft light, over the bones of an early-2000s Valve level.
Three.js + Vite, vanilla JS ES modules, no framework, no binary assets: every texture and
sound is generated in code.

**There are two versions.** The browser one above, and the desktop one it is moving to: Godot 4.8 in `godot_project/`. Sections 1 and 4 and the
architecture rules are about the browser. Section 5 is about Godot. Sections 0, 2, 3, 3b and the content guardrails hold for both.

Read `GAME_SPEC.md` for story and design. Read `HANDOFF.md` for current status before starting work.
`vault/` is the lore, as an Obsidian vault. If the game and the vault disagree about a fact, the vault wins.

## 0. Folder lanes

One agent does everything: Claude Code manages both `vault/` and `src/`, when asked. There is no second story chat, and neither folder is read-only.
The lanes keep the two kinds of work apart in the files. Do an engine pass and a heavy prose pass separately, in separate commits.

- **Engine lane: `src/`, `data/`, `public/`, `tests/`, `scripts/`, `.github/`.** (`public/` does not exist yet.)
- **Narrative vault lane: `vault/`.** Editable here. Change it when the user asks for story work or hands over a drop. Do not rewrite
  existing prose as a side effect of an engine task.
- Vault notes marked `status: blueprint` or `status: review` are proposals. "The vault wins" does not apply to them, and nothing in
  them gets built, or treated as settled, until the user says so. Open questions are listed in `HANDOFF.md`: ask before settling one.
- **The bridge: `src/data/`.** Every spoken line, conversation, tape, suspect, notepad page, chapter and level title. Plain data with clear ids, so a
  story drop is swapped in here without touching Three.js code. The schema is in `HANDOFF.md`.
- **`story_drops/`** holds engine data that arrived before its level was built. The game never imports it.
- Story text never goes in `src/levels/`, `src/world/` or `src/ui/`: put it in the bridge and import it. Maps, gear, weapon and weather
  numbers are engine tuning, and stay in `data/`.

## 1. Visual target: stylized realism

- Surfaces are procedural and painterly, never photographic. A recipe in `src/engine/surface.js` paints color, height and roughness at `256x256`, then
  `bake()` brushes the noise out of it and brings it up to `512x512` with a normal map. `material(name)` in `src/engine/textures.js` turns that into a
  `MeshStandardMaterial` (`LinearMipmapLinearFilter`, `SRGBColorSpace` color, `NoColorSpace` data). Low keeps 256. Shapes and strokes, not grain.
- Lettering, posters and faces are canvas art in `src/engine/signage.js`.
- No bare boxes in view. `StaticBatch.box` rounds its edges by default: pass `bevel: 0` only for ground and for faces that must sit flush. Buildings use the
  trim kit in `src/world/architecture.js`: molded cornices, stone arches, layered shingles, recessed windows, drainpipes, chain-link, sagging wires.
- People come from `createHumanoidCharacter()` in `src/world/humanoid.js`: smooth normals with no seams, sculpted heads, painted faces, coats and scarves
  that lag behind the body. No box people. Their motion comes from the pose functions there.
- **Rim light** is one shared term, `rim` in `material()`. People wear it: friends, strangers and guards alike. It follows the moon and the nearest lamp, so it is
  light and not a highlight. Never put it on a prop to show that it can be used (section 2).
- Distance fog is always on. Night lighting is sodium-vapor orange against cold blue ambient, with pools of the four colors in `PALETTE`
  (`data/rituals.js`): crimson, verdigris, amber, and violet for hidden ink only. Alleys stay dark: bloom belongs to lamps, signs and fire.
- The town's wards and the ring's marks (red cloth, salt, inverted lamps, hook boards, billboards) are placed in `data/rituals.js` and drawn by `src/world/symbols.js`.
- Ground mist and drifting fog are in `src/world/mist.js`, grass, weeds and pine in `src/world/foliage.js` (instanced, placed from `data/foliage.js`).
  Both are for looking at. They never change collision, sight, noise or stealth.

### Rendering and presets

- **Every cost has a preset.** `GRAPHICS` in `src/engine/quality.js` is the only place that says what Low, Medium and High do. New effects get a number there.
- `src/engine/graphics.js` draws the frame. Medium and High go through an `EffectComposer` (HDR target, contact shading on High, bloom, output). Low draws straight to
  the canvas, and so does everything if the composer cannot start. All three must look right, and the fog must match between them.
- ACES tone mapping, exposure in `quality.js`. Two lights cast shadows: the sun or moon, and one key lamp overhead. Point lights never do.
- Never add or hide a light at run time (it recompiles every shader); set its intensity to 0. Changing the preset in the menu may recompile.
- Three.js here has no `GTAOPass` or `SAOPass` for WebGL, and `PCFSoftShadowMap` was removed (`PCFShadowMap` is the soft one). Use what is in `graphics.js`.
- Render scale is native by default, `devicePixelRatio` capped at 2. Lower scales, including the old `0.5x` pixel look, are a choice in Settings (`P` toggles it).

## 2. Interaction: no hand-holding UI

- NO floating "[Press E]" popups. NO yellow tutorial paint. NO outlines or glows on usable props.
- Four exceptions, and no more: the small standpipe line and grip ring (`Hold [E] Climb Pipe`), the card
  that slides in when a tape, keepsake or piece of found footage is collected, the card of a ringing phone (`[C] Answer`), and the
  reply card while Howard is in a conversation (`1` to `4`, `[SPACE] Walk away`).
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
- The one exception is the opening scene (`PROLOGUE`, `src/ui/prologue.js`): it cannot be skipped until it has been seen once. After that it skips
  like the rest, and the level list never plays it.
- The only loadout is two Trench-Coat Pocket slots for Keepsakes.
- Howard has weight. No double jump, no dash. He gets higher by climbing a standpipe with both hands
  (`src/engine/pipes.js`), and only once he owns the gloves. No main objective may need the gloves.
- Every level hides six tapes. All six teach one move for good: `V` Boot-Kick (Level 1), `Q` Collar-Hook
  (Level 2), slot `3` Coachman (Level 3). See `MOVES` in `data/gear.js`. No main objective and no tape may need one.
- Suspects are not stats either. `src/data/suspects.js` lists clues, and a name only moves forward: active suspect, cleared, new lead.
  A red herring is always optional, and each one ends by pointing at something true.
- Tapes also pay out at the trunk of Howard's car at 3, 9 and 18 (`MILESTONES` in `data/gear.js`).

- Found footage (`src/data/vhsTapes.js`, `src/ui/vhsPlayer.js`) counts as a cutscene, and `Esc` stops it too. The title's cold open skips on any key.

## 3b. Conversations: people with a job remember

- Somebody with a job (a driver, a cook, a landlady, a pharmacist) gets a conversation with choices: a tree in `src/data/talks.js`, run by `Talk` in
  `src/world/talk.js`. Everybody else gets loops and asides, and is allowed to be funny.
- Howard is offered two to four replies. What is on the card is what he says, word for word. `[SPACE]` walks away, from anybody, at any point.
- What somebody remembers is a key of `MEMORIES`, and memories are only ever added. No meters, no reputation numbers, no "+5".
- A choice may change what he is told, what he is handed (`GIFTS`), or what is said about him in a later level (`CALLBACKS`). It may never close off
  a main objective or a tape.
- Every reply is something Howard would say. He can be warm, dry or guarded. He is never cruel.
- Other people may hint. Howard still never states a solution.

## 4. Quality gate

Before pushing any branch, run both and get zero build, syntax or runtime errors:

```
npm run build
npm test
```

If `godot_project/` changed, run `npm run godot:check` as well.

Then update `HANDOFF.md`. Do not claim a feature works unless you have run it.

## 5. The desktop version (`godot_project/`)

Godot 4.8, Forward+, Direct3D 12, Jolt. The target is a 4 GB RTX 3050 laptop at 1080p.

- **The vault is still the source.** `npm run lore:godot` mirrors it into `godot_project/data/lore.json`, which the `LoreDB` autoload reads. Never edit the
  JSON. New hub lines go in `vault/03_Cassettes_and_Episodes/Hub_Street_Lines.md`. No spoken line is ever typed into a script or a scene.
- **Never build a person out of primitives.** No stick figures, no capsule, box or sphere bodies, not even for a test. People come from
  `CharacterVisualLoader`, which loads a rigged `.glb` or `.fbx` and its `AnimationPlayer` or `AnimationTree` from `assets/models/characters/`. An empty slot
  shows the one flat silhouette marker and nothing else.
- **Surfaces** come from `PBRMaterialLibrary`: a `StandardMaterial3D` wired from `assets/textures/<slot>/` (Color, NormalGL, Roughness, AO, or a packed ARM map).
  Wet ground is the one shader, and it takes the same maps. Never load a texture by path anywhere else.
- **Props** go through `PropLoader.spawn(slot, parent, stand_in)`. A new slot gets a line in `scripts/assets/asset_manifest.gd`. `ASSETS_NEEDED.md` is written from
  that file, so never edit it by hand. Binary assets are allowed here, in `assets/` only.
- **Starter art** is fetched by `npm run godot:assets` from Poly Haven, CC0 only, and credited in `assets/CREDITS.md`. Look at a new asset in the scene before keeping it.
- **Strictly typed GDScript.** Every variable, parameter, loop variable and return has a type. `untyped_declaration` is set to Error in `project.godot`: leave it there.
- **Every cost has a preset:** `scripts/autoload/graphics_settings.gd`, Low, Medium and High. A shadow-casting lamp joins one of its two groups.
- Texture streaming only applies to the *Streamed Texture* importer. The `streamed_textures` addon moves everything in `assets/textures/` onto it. Keep it enabled.
- Things that do something are nodes in `scenes/marrow_creek_hub.tscn` and `scenes/new_marrow_creek.tscn`, to be moved by hand in the editor. The ground and buildings are numbers, in `street_layout.gd` and `camp_layout.gd`.
- On-screen exceptions, on top of the four in section 2: the story line, the health bars and enemy bars, the stamina bar, the gold cup (`CAFFEINATED`), the name of a vision for two seconds after `F9`, Gus's face, the Foreman's line, the safe dial, the mirror lock, the territory card, the bars on an evolution card (this version's one exception to "no stats"), Sal's pizza ticket, the wager cards at the shell game and the dice, the machinist's bench (`WorkbenchPanel`), the folding map on `M`, and the matchbook
  in the corner while the payphone rings (`[T]`).
- **What can be climbed has chalk and moonlight on it**, and nothing floats, glitters or blinks. `ClimbSheen` goes on pipes, ladders, poles, perches and wires, and shows within about 12 m or along
  his line of sight. Keep it faint. This is the desktop version's one exception to "no glows on usable props".
- **Climbing is silent.** No sound for each pull, and nothing for a grunt to hear. One soft settle of the boots at the top.
- **Climbing is one tap of `E`**, with no hold. Then 0.28 seconds of getting hold of it (`LATCH`), when his eyes come round to the iron, and `W` waits. His gloves are `ClimbingHands`: each has hold of a real spot on the pipe, rung or peg. `W` and `S` climb, `Space` leaps, `E` lets go. It all lives in `scripts/player/high_moves.gd`, and Howard's own walking waits while it runs.
- **Nothing may pin him.** Anything that swings, falls or rolls opens away from him, or is on a layer he can push through. Small clutter never blocks. `smoke.gd` part `gate` is the example.
- **Grunts** are `StreetGoon`: two warnings for standing in his space, then he runs. Every grunt can be outrun, lost and ducked past. His lines are `grunt_<id>_<mood>` in `Hub_Street_Lines.md`.
- **Gunfire** goes through `CaseState.make_gunfire()`. A loud shot rattles everybody in earshot (`StreetHeat`): they duck, and favors and tables shut for a while. The suppressed one never does.
- **Dossier before dialogue** (see above) goes for every speaker tag. `godot.test.js` fails if anybody in `lore.json` has no row in `Character_Voice_Guardrails`. Write the dossier, then the row, then the lines, then the voice in `voice-cast.json`.
- **Voices are recorded, or silent.** `npm run godot:voices` speaks every line in `lore.json` on this computer into `assets/audio/vo/` (not in git), with the cast in `scripts/voice-cast.json`. `VoiceBank` plays them, one at a time.
  A new speaker needs a line in the cast. Nothing ever hums, beeps or mumbles in place of a voice: with no recording there is only the subtitle. How long a line lasts is always `VoiceBank.seconds()`.
- **Anybody who talks has a `VoiceBox`.** The subtitle fades with the distance to it. Howard's thoughts and tapes don't fade. The voice comes from his head (`CharacterVisualLoader.mouth()`), and a phone's is `at_the_ear()`. A man who is hit groans first (`SoundBank.GROANS`) and talks after.
- **Anything alive is a recording.** Groans, breath, punches, ravens, songbirds, bites and sips are CC0 files in `assets/audio/foley/`, and never synthesized: with no file there is silence. `SoundBank.TAKES` gives one name several takes.
  `npm run godot:foley` fetches the packs, checks their fingerprints and cuts them (`scripts/cut-foley.py`). A new one needs a pack in `fetch-audio-cc0.mjs`, a cut, and a line in `CREDITS_OTHERS.md`.
- **Birds** go out through `SoundBank.call_out()`, on the `Valley` bus. `ValleyRavens` are far off and everywhere there's a sky (`Zone.has_sky()`). `Songbirds` are placed by hand near trees and gardens, and stop for sleet and gunfire.
- **A blow shows as dust** (`HitPuff`), with sparks if he's wearing lead. Never blood.
- **The opening** is `BrollIntro`: six shots with nobody in them, 25 to 35 seconds in all (a test adds it up), with `intro` over the top. It plays from anywhere through `SceneTravel.show_opening()`, which puts him back where he was.
- **The game starts at the station** (`scenes/precinct.tscn`): the maroon file on the assignment desk, one name, and nobody in the room but the Captain and Miles. Talking to her is optional. The territory card comes up on Coal Street, once (`card_due_1`, `card_1`), with `territory_1` read over it. Nobody hands Howard a second name before Coal Street. `Act1_Focused_Pacing_and_Precinct_Script` is the source for the opening, the desk and the boy at the lab, and says who learns what, and when.
- **The syndicate** is `Villain_Hierarchy_and_Syndicate_Spine`: `LoreDB.villains`, `territories`, `briefing` and `ledgers`. Where a ledger turns is a number in that note, read with `LoreDB.ledger()`, and never a constant in a script.
  **How the story ends is in there too, and never goes in `lore.json`, a script or a test's output.**
- **Loud shots in public cost scrip.** `PublicPeace` rings, ten a call (`FINE`, and the vault says so too), and `Zone.is_public()` says where that is. `CaseState.public_shots_fired` only goes up. The suppressed one never does.
- **Things to look at** are a `CloseLook` with a set of lines. Howard says what he sees, never what to do about it.
- **Nothing held in his hands casts a shadow**, or goes through a wall: everything in them goes through `FirstPersonArm.hold_close()`. Nothing he holds floats: it is in a glove.
- **Nobody stares.** People face what they are doing, and never the door he comes in by. If he speaks to them a head turns (`CharacterVisualLoader.glance`, sixty degrees at most) for four seconds, and the body never does. One time in twenty, being bothered gets a line from `rare_bother`,
  and never while there is a favor to ask or pay.
- **Help is optional and has to be asked for.** `HintGuide` rings the payphone after four knockouts or 210 seconds stuck. A new favor, riddle or tape needs a `hint_<id>` line, and a place in `where()`.
- **Conversations** are data in `LoreDB.talks`, copied from `src/data/talks.js`, and run by `Conversation` (the rules) and `DialogueDirector` (the timing). Questions that need a tape, a clue or a thing in his pocket
  are in `Desktop_Case_Kit.md`. The order is always: pay a favor, have the conversation, ask the favor, then what he has found out, then small talk.
- **The notepad** (`N`, `Tab`), **the phone** (`C`) and the choices in a conversation are on-screen exceptions too. Crouch is `Ctrl` (hold) or `X` (toggle).
- **Weather** is four rows of numbers, `KINDS` in `EnvironmentRig`. Anything that cares asks `EnvironmentRig.value()`. It always blends, and it changes light, ground, sound and how far a footstep carries, never the route.
- **The case is saved** by `SaveManager`, in one versioned JSON file, whenever a tape, a mod, a move or a favor changes. New state goes in `CaseState.to_save()` and `from_save()`, with a starting value for old saves.
  Anything that can only be taken, broken or opened once calls `CaseState.use_up(self)` and looks at `is_used_up(self)` in `_ready`. Never rename a placed node without thinking about saves.
- **A place is a `Zone`.** Shared things (hud, map, phone, knockouts) are in `scripts/zone.gd`. The game starts at `scenes/boot.tscn`. Tests and tools run with `-- --fresh`, which never touches the player's save.
- **A new place** of its own needs a scene with a `Zone` script, a line in `SceneTravel.SCENES`, a `WayOut` by the car, its own `ground()` for `StreetNav`, a vault note marked `review`, and parts in `smoke.gd`.
  A favor belongs to the place whose note it is in, and `HintGuide` only talks about the place he's standing in.
- **Tapes teach by level:** `CaseState.MOVES`. Six from `street` is the kick, six from `depot` is the hook. The depot's six are at the creek in this version.
- **Dice are real.** `DiceCrate` has the crate, the cup and the Jolt dice. The rules of a game on it are in a separate file with no nodes, and a test works out what the house keeps.
- **Going down** is `KnockoutRig`, 2.2 seconds: a hand up toward the nearest neon, or the moon, and it doesn't get dark until he's had a look. It muffles the `Street` bus and has to put it back.
- **Being beaten costs nothing but the walk back.** At nothing he wakes by his car with everything he had.
- **Health is three bars** (`CaseState.BAR` each, `HealthBars` on the hud), and never a number. The vest is a fourth, `CaseState.armor`, and it goes first, except for falls. Everything that hurts goes through `Howard.hurt()`.
  He gets back the rest of the bar he's in by himself. Whole ones come from the pipe (`P`, 4.5 seconds a bar, standing still and not hunted) or a first-aid packet (`H`, any time, two in a pocket). A drop from 3.8 m costs one bar and from 6.5 m two: `Howard.falling_costs()`, and the same numbers in `Tools_and_Medicine`. The insoles make that nothing.
- **A man in a fight has a bar over his hat** (`EnemyBar`). Nobody else ever has anything over his head. Tunn uses the hud's own line.
- **Shops** are a `room` on a building in `TownLayout` or `StreetLayout` (walls: `StreetBuilder._hollow`), furniture in `ShopFittings`, and a `ShopRoom` node that only draws it when he's near. Words on walls are in `TownSigns`.
  Each shop has a `StoreRadio` with a tune nobody else has. **The library has none**, ever: a clock, a page, and the weather (`LibraryHush`).
- **The outer districts** are `TownSector`s, built by `DistrictBuilder` from `TownLayout`: Mulberry Row, the Keystone, the river. Each is drawn only from within `SEEN`. What shuts a way is a node under `Gates`, and says so in the vault.
  Big new walls get an occluder. A new district gets a `TownSector`, never more on Coal Street itself.
- **Children and teenagers** (`KidPack`) are never near a grunt, never hurt, and never threatened. A loud shot sends them indoors, and Howard's gun goes back in his coat within 18 m of any who can see him. Keep it that way.
- **Small shapes stay off the graphics card.** `StaticBatch` takes mesh arrays (`MeshKit.box_arrays`, `lathe_arrays`): on Direct3D every separate mesh costs 64 KB a buffer. Never cache an `ArrayMesh` in a static. A stand-in made of many small pieces that don't move goes in `PropLoader.GATHERED`.
- **Things to throw** are `StreetClutter` kinds in `IN_HAND`: half-bricks, sticks and cobbles. `ThrowHand` holds and throws them (left mouse, or `G`). A thrown thing lures, staggers and breaks glass, and never costs a fine.
- **Glass** is a `BreakableWindow`: a case on a wall, or with `through` a way in. One lying on its back is a skylight, and holds him until he jumps on it. Holes in a building are boxes in the layout, cut by `StreetBuilder._carve`.
- **Crumbling ledges** hold for 0.9 s and are back after 12. A run of them has to be possible at a sprint: a running jump is about 3 m. Nothing on the main line may need one.
- **Hide spots** are `HideSpot`, with a `look`. `NONE` is only the shadow, for somewhere that's already built.
- **A locked door** is a `LockedDoor`: one sound (`door_double`), the handle down twice, and a line. If the lamp's on and he knows who it is, it has a `knock` in the layout. He leaves the door on Mulberry Row with salt on the step alone.
- **Number 29** (`SealedDoor`) opens to nothing until the last act. What's in the glass and on the radio is fair, and whose door it is never goes in `lore.json`, a script or a test's output.
- **Three tools** open the town: `prybar`, `bolt_cutters`, `bypass_pick` in `CaseState.gear` (*Tempered Crowbar*, *Heavy Insulated Bolt-Cutters* and *Precision Rotary Lockpick* on the bench). Anything that needs one has a `ToolLock` on it, and says what's wrong in a `needs_<tool>` line. Nothing on the main line may need one.
- **Stamina** is in `HighMoves`, and `StaminaBar` draws it, only while it's going down or coming back. Every wire and pipe has to be possible on a full one, except the iced wire, which is a coffee puzzle: not on nothing, not with grip liners, and yes on a coffee. `godot.test.js` works that out from `StreetLayout`.
- **Coffee** is a `CoffeePickup`, wherever it is, and goes through `HighMoves.warm_up()`: sixty seconds, `pool()` at 1.75, quicker hands. It's kept in `CaseState.surge_left`, so it goes with him from place to place, and it's never saved. Nothing on the main line may need one.
- **The case** is `CaseSpine`: steps in the vault note `World_1_The_Bottle`, done by `CaseState.mark(id)`. A new step needs a row there, something that marks it, and a place in `CaseSpine.where()`.
- **The objective** is one line at the top (`SpineStrip`), and the only signpost: what's next, and never where. It fades after nine seconds. `N` brings it back, and `Esc` shows it and turns it off. Nothing on the ground points anywhere. Ask `CaseState.bumpers()`.
- **Tunn's men** have a `tier`, 1 to 4, in `StreetGoon.TIERS`, and an outfit in `CharacterVisualLoader.OUTFITS`. Maroon means trouble, so nobody friendly wears it. A named one gets a `parley` set, and a `tell` for hearing him out.
- **Ledgers:** scrip off a table is `CaseState.win()`, and everything else is `CaseState.earn()`. What a reply costs him at home is in `CaseState.answered()`. He is never told a ledger moved.
- **Nobody faces Howard.** `CharacterVisualLoader.face()` turns a whole man, and only `StreetGoon` may call it. `nightmare_stare_mode` turns every head, and nothing sets it yet.
- **Gus is an animal, so he may be made in code.** People still may not.
- **Tunes** (radios, records, jingles) are made by `scripts/godot-muzak.mjs` and committed as `.wav`. Nothing long is worked out at load.
- **Side characters' favors** are ids in `FavorBook`, with their words in `Hub_Street_Lines.md`. Optional, always, and each pays once.
- **A model that doesn't fit its slot** gets a line in `AssetManifest.FITS`. The file itself is never edited.
- **Sketchfab models** go through `scripts/fetch-sketchfab.mjs`: search, **look at the thumbnails**, read the author's description, then add the id to `PICKS`. CC0 and CC-BY only, under 35,000 triangles, realistic.
  Skip anything ripped from a commercial game, whatever license the uploader ticked. The token is in `.env`, which is never in git.
- **The Style Lab** is `scripts/style_lab.py`: a deterministic, offline stylizer for textures and the pictures inside `.glb` files. Numbers in, pixels out, no generative AI. Keep it, and keep new props and surfaces coming through `PropLoader` and `PBRMaterialLibrary`,
  because it can only reach art in `assets/`. It writes over the art and keeps the originals in `assets/.raw_backup/` (not in git). Put them back with `--restore` before committing or adding art: git should only ever hold `0_raw`, until the user picks a look.
  `npm run godot:texture-trials` photographs every preset on `tools/style_lineup.tscn` into `style_trials/`, and puts the art back itself.
- **Visions** are `VisionDirector` (`scripts/visual/`): the whole street through somebody else's eyes, twelve knobs and a mood each, no generative AI. `F9` goes round them in the game, and `CUSTOM` is read from `vision_recipe.json` each time it's saved.
  **`0_RAW_STOCK` is the default, until the user picks one.** In raw nothing is swapped and nothing is drawn: a shader of ours only learns about visions through `#ifdef VISION`, and the ones that need it are in `HOOKED`.
  A vision changes how things look and never where they are. Collision doesn't move, so nothing changes shape under head height, and the street goes back to its real size as he climbs. Lettering is moved by `street_warp()`, which has to agree with `vision_warp.gdshaderinc`.
  Anything a vision builds is in `VisionSet`, and goes on a `VisionMark` in the scene. A new surface needs nothing, as long as it's a `StandardMaterial3D`. `npm run godot:style-trials` photographs them all in under a minute.
- **Licenses:** only CC0 and CC-BY models go in git, and a CC-BY one is credited in `assets/CREDITS_OTHERS.md`. Mixamo and non-commercial files stay local (`.gitignore`).
- **The gate:** `npm run godot:check` (set `GODOT` to the console exe). It imports, loads every file, and plays the hub with real input. It must end with no
  failures. `--check-only` is no use here: it can't see autoloads.

## Architecture rules

- `data/` (maps, gear, weather) and `src/data/` (story) hold plain data. No Three.js, no DOM.
- Tape text lives in `vault/03_Cassettes_and_Episodes/Chapter_1_Tapes.md`. Edit it there and run `npm run lore`, which
  rewrites `src/data/cassettes.js`. Never edit that file by hand: the tests compare the two.
- Game logic that can be pure must be pure (`physics`, `pipes`, `collision`, `daynight`, `noise`, `perception`, `settings`, `quality`,
  `synth`, `surface`, `MistField`, `Talk`, `voiceSystem`, the `Weather` class and rules in `weatherSystem`, the four puzzle files, `GuardBrain`, `SalBrain`), so `npm test` can run it in Node with no browser.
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

## Dossier before dialogue

Holds for both versions, and for every prompt.

- **An existing character.** Before writing or editing a line, read their dossier in `vault/01_Characters/` and their row in `vault/00_Index/Character_Voice_Guardrails.md`, **in that turn**. Not from memory, and not from a summary.
- **A new speaking character** (a librarian, a pizzaiolo, a fortune teller, a night clerk, a rail master, a bog guide, a street racer, anybody). First a `status: review` dossier in `vault/01_Characters/`, from `Wiki_Dossier_Template.md`. Then a row in the
  guardrails. Then the scene. Some of those already have a loop and a row, but no dossier: they get one before they get another scene.
- The dossier wins over the row, and canon wins over both. The missing girls and Danny Novak never get a line.
- After writing, check each line against the *Never* column. If somebody else on the page could say it, it isn't theirs yet.

## Content guardrails

- The missing-girls plot is handled the way a serious crime novel would: through absence, paperwork,
  posters and the people left behind. Never depict or describe abuse, and never sexualize anyone.
- No drug-making detail. Violence is brief and not gory.
- All names, businesses and towns are fictional.
- Spoken lines are short. Thoughts, barks and asides: one or two sentences, 125 characters. Lines in the opening scene or a conversation: up to three
  sentences, 160 characters. Howard's replies: two sentences and 90 characters, so they fit the card. Backstory goes in props, the notepad or the vault.
