# Handoff

## The Vision Lab: four ways of seeing Coal Street

```
npm run godot:style-trials     # style_trials/VISION_SHEET_WIDE.jpg and VISION_SHEET_CLOSEUP.jpg, 1920x1080 a panel, in under a minute
```

**`F9` goes round them in the game:** `0_RAW_STOCK`, `1_CHADEISSON_MONOLITH`, `2_BENZAL_CHIAROSCURO`, `3_CHISELED_EXPRESSIONIST`, `4_STARK_GRAPHIC_CUTOUT` and `CUSTOM`. Every session starts raw, and none of it is saved. `-- --vision=NAME` starts with one.

- **`CUSTOM`** is `godot_project/vision_recipe.json`. Change a number with the game running, save, and it's on the street in half a second. A mistake in the file changes nothing, and is shown on the screen at the next `F9`.
  It's now **the monolith's skyline in Benzal's light**, which is what the user asked for: the first one's lens, height, mist and breaker, and the second one's lamps, shadows and warm edges, with no eaves and hardly any ink. The fill light is up from Benzal's (`ambient` 0.55 and not 0.32, `moon` 0.9, `exposure` 1.15), because the open road went black.
- **Going from place to place with a vision on** works: the skyline, the signs and the light go up in a place that loads late, and what was made for the last one is let go of (`_on_node_added`, `_on_node_removed`).
- **Two things a vision changes about the view:** the moon has one shadow map and not two, because stretched buildings were missing from the nearer one and it drew a line across the road, and he sees 240 m and not 160 when there's a breaker, or the viaduct blinks out.
- **Twelve knobs**, with what each one does, in `KNOBS` in `scripts/visual/vision_director.gd`. A `mood` beside them has the ambient, the exposure, the mist's colors, and what's been built: a coal breaker with a viaduct behind it, eaves and wires, a pool of warm light.
- **How:** `vision_surface.gdshader` stands in for every `StandardMaterial3D`, with the same maps. It cuts planes, moves corners, and works the light out itself, one lamp at a time, so what a lamp doesn't find loses its grain. `vision_ink_post.gdshader` is the pen and the
  sheets of mist. `vision_grade.gdshader` is the last step, for the woodcut's four inks.
- **It's only looks.** Nothing he can touch has moved. Nothing changes shape under head height, and as he climbs the street goes back to its real size, so a roof is under his feet when he gets there. From the road, in the monolith, a pipe looks a good deal longer than it is.
- **The texture trials** from before are `npm run godot:texture-trials`.

**Measured** on the RTX 3050 laptop at 1080p High, one run, two places:

| | Street | Alley | Video memory |
| --- | --- | --- | --- |
| Raw | 10.7 ms | 11.3 ms | 1.62 to 1.63 GB |
| Any vision | 14 to 15 ms | 13 to 14 ms | 1.69 to 1.70 GB, which is all there is. If one is picked, that's the first thing to bring down |

- **Checks:** smoke part `visions`, which goes all the way round and looks at every surface on the street to see that it got its own material back, and a test in `godot.test.js`.
- **Left alone by a vision:** glass, smoke, lettering, the pines, and the flat silhouettes, which are already drawn.
- **Not checked by a person:** walking about in any of them, fights least of all. The camp and the station have no `VisionMark`s, so nothing is built there.

**For the user to decide**

- Which one, if any. Two can be mixed in `CUSTOM`.
- Two of the names look like real artists' names. That's fine for a trial. They should be changed before anything is released.

---

## Prompt 06: things to throw, glass, ledges, doors and three tools

One new key: with something in his hand, `G` throws it, the same as the left mouse button. Otherwise `G` is still a brass slug.

First versions of nearly all of this were in 2.5 and 3.0. What changed:

- **Throwing** (`scripts/player/throw_hand.gd`): bricks are half-bricks now, and there are cobbles. Eighteen more things lying about, on Coal Street, Breaker Street and Mulberry Row. A stick snaps in two on whatever it hits. **A bug from before:** anything thrown was silent for its first
  second, so a short throw didn't clatter. It does now.
- **Glass you can go through:** the back of the bank has a tall window, a skylight and a deadbolted door, and behind them a stockroom with a loft over it.
- **Ledges** hold for 0.9 s (it was 0.85) and are back after 12 (it was 7). They grind, and the joints open. Three more make a way over the side road, from the union hall's roof to the drug store's, on what's left of a footbridge.
- **Hide spots:** four new ones. Each was tried with a man hunting for him right in front of it.
- **Locked doors** all make one sound, twice, and the handle goes down twice. Nine of them have a lamp on and somebody he has a remark about, Jess's among them.
- **Number 29**, by the hardware store, has its number, a radio that plays the first half of a tune, and a coat on a hook behind the glass. Three new lines.
- **The tools** have the names that were asked for, and each moves differently in his hands. An old save keeps its tools.

| Where (spoilers) | What |
| --- | --- |
| Behind the bank, x 9.6 | The window. Anything thrown, a boot or a round |
| The bank's roof, x 9.7 | The skylight. Jump on it. The drop is free |
| Behind the bank, x 12.2 | The back door. The lockpick |
| In there | 14 scrip, a nailed crate with 12 in it, and boxes with street names on |
| The union hall's roof, west edge | The slabs. 10 scrip on the drug store's ridge |
| Out of sight | The dumpster in the alley, the back stairs in the lot, a loading table and a duct on the side road |

- **Vault:** new sections in `Tools_and_Medicine`, the door in `World_1`, and three rows in the syndicate note's *What's fair* table. All `review`.
- **New slot:** `cobble`. `brick` is a half now. **New tune:** `muzak_sealed`.
- **Checks:** smoke part `bricks_and_glass` (63), and a test in `godot.test.js`.
- **Measured** on the RTX 3050 laptop at 1080p High, one run, six places: 8 to 11 ms, and 1.61 to 1.65 GB. That's close to the 1.7 GB limit.
- **Not checked by a person:** the new sounds, how far throws feel, and whether 0.9 seconds is fair.

**Where the request and the vault disagreed**

- *A cigar brand* behind number 29 is his father's **pipe tobacco**. The only cigars in the vault are Harlan Cross's, and that would have pointed at him.
- *Residential back doors:* he doesn't break into anybody's house. The lockpick's doors are the bank, the archive and the empty house at 410.

---

## Prompt 05: a hand on the iron, what it costs him, and a coffee

No new keys. The stamina, the urn and the iced wire were in 2.5 already. What changed:

- **Taking hold** is 0.28 seconds. He goes in against the pipe in an arc, his eyes come round to it, and both gloves close on it with one creak of leather. `W` waits until then. While he climbs, each glove stays on the spot it has hold of and then
  reaches for the next (`scripts/player/climbing_hands.gd`). Over the top he looks down at where he's putting his feet, and lands on his knees.
- **The stamina bar** (`scripts/ui/stamina_bar.gd`) replaces the ring round the dot. It's under the dot, only while it's going down or coming back. Going up costs about five times what holding still does. Resin-Treated Grip Liners take a quarter off everything.
- **Breath:** nothing until half. Then breathing, then panting under a fifth, with his hands and the picture shaking a little. At nothing there's a gasp and he's falling, at the usual price. These are recordings of a man (CC0). The old panting was synthesized, and is gone.
- **Coffee** (`scripts/world/coffee_pickup.gd`) is sixty seconds of `CAFFEINATED`: three quarters more on the bar, in gold, and quicker hands. It used to be 45 seconds of doing everything for less.

| Where | Price |
| --- | --- |
| The trolley at Dottie's window, x -18 | Free. This is the one the case asks for |
| Miles's thermos, on his desk at the station | Free. It goes with him to Coal Street, if he's quick |
| The counter at Bean and Byte | 3 |

- **The puzzle (spoiler)** is the iced wire from the pole at x -36 to the water tank, and 25 scrip. Rested, he's done two thirds of the way along. It's harder than it was, because a quarter off from the grip liners would have been enough: now it takes a coffee or a slice of Sal's. If he turns
  round when he first hears himself breathing, he gets back to the pole.
- **A slice at Sal's** does the same for ninety seconds, and says `WELL FED`.
- **Vault:** a table of what tires him in `Tools_and_Medicine`, and two new lines, `wire_long` and `coffee_precinct`. Everything is `review`.
- **New slots:** `coffee_cup` and `coffee_flask`. Both have stand-ins.
- **Checks:** smoke part `grip_and_coffee` (39), which goes out on that wire four times, and changes to the stamina test in `godot.test.js`.
- **Measured** on the RTX 3050 laptop at 1080p High, one run: 8 to 11 ms and 1.59 to 1.63 GB.
- **`npm run godot:foley`** now fetches a 142 MB pack for one folder in it. That's only for changing a cut.
- **Not checked by a person:** how any of the breathing sounds, how loud it is, and whether the shaking is too much or too little.

**Decided:** the iced wire stays where it is. Falling off it mostly lands him on somebody's roof, three meters down, which is free. The two bars are for getting off the roof.

---

## The Style Lab: five looks, side by side

```
python scripts/style_lab.py --list          # the presets, and every number in them
npm run godot:texture-trials                # all five on the real art, into style_trials/CONTACT_SHEET_WIDE.jpg and CONTACT_SHEET_CLOSEUP.jpg
python scripts/style_lab.py --preset CUSTOM # put one on. Then open the project, or run --import
python scripts/style_lab.py --restore       # take it off again
```

- **`scripts/style_lab.py`** is the user's: our deterministic offline PBR and GLB texture stylizer, with no generative AI in it. It writes over `godot_project/assets/` and keeps the originals in `assets/.raw_backup/`. Restore before committing or adding any art.
- **Three small fixes to it**, none of them to a preset or an operator: each texture's cavities now come from its own normal map (every loose prop picture used to get the first one in the folder, which was a barrel's), and a normal map with no name for it, like
  Luther's, is known by its color.
- **`godot_project/tools/style_lineup.tscn`** is the test wall. F6 opens it, `Space` changes camera.
- **`scripts/render-texture-trials.mjs`** won't start if the art has uncommitted changes, brings an old backup up to date, and checks every file's fingerprint at the end.
- **OpenCV** isn't installed here, so the despeckling is the script's own simpler fallback. With `pip install opencv-python` B and C would come out a little smoother, and all five would need shooting again.
- **For the user to decide:** which look, if any. Nothing in the game has changed.

---

## Prompt 04: what a fall costs, going down, the counter and the pipe

**Two keys moved.** `H` is first aid now (`B` still works). The night desk, when the payphone rings, is `T`.

Bars, the vest, the insoles, the doctor and the pipe were all in 3.0. What changed:

- **Falls:** one bar from 3.8 m (it was 4.5), two from 6.5 m (it was 5.4), three from 12.5 m. A crunch, his knees, a groan, and a remark once he's got his wind back.
- **Going down** (`scripts/player/knockout_rig.gd`) is 2.2 seconds instead of 1.7. He tips back, turns toward the nearest neon sign if there's one within 30 m, and reaches for it with the light on his glove. Otherwise it's moonlight. The street
  goes muffled, there's a raven, and it only gets dark for the last 0.7 seconds.
- **The doctor** has a counter with one of everything on it. *Dr. Squip's Miracle Gel Insoles* land with a rubber thump and not a squeak. He can carry two first-aid packets and not three, and an old save with three comes back with two.
- **The pipe** gives back a bar for each 4.5 seconds. His eyes wander while it's lit. A step, the gun or a knock puts it out at once. The smoke is a shader now (`pipe_smoke.gdshader`), in threads.
- **The bars** have some wear on them, and the one he's on has a pulse.
- **Vault:** a dossier for Dr. Lionel Squip (review), and a table of what hurts and what mends in `Tools_and_Medicine`. No new spoken lines.
- **Checks:** smoke part `falls_and_pipe` (33), and a test that holds the vault, the bench and the code to the same numbers.
- **Not checked by a person:** the new sounds (the gel, the gauze, the landing), and whether 2.2 seconds is still welcome the tenth time.

**For the user to decide:** the lower roofs in town (the liquor store at 6.0 m, Skateland, the 5 and 10) are under 6.5 once the curb is taken off. Stepping off one costs a bar, and jumping off one costs two. Lowering `ROOF` to 5.4 makes every roof two bars again.

---

## Prompt 03: nobody stares, a film, a station, a bill and one line

No new keys. Much of this was in 3.0 already. What changed:

- **Staring:** being spoken to used to turn a person's whole body, like a turntable. Now only a head turns, sixty degrees at most, and only while Howard's talking to them. It's a real neck on a model (`HeadTurn`), and the same thing on a silhouette. Eight people behind counters
  and desks were parked facing the door: they face their work now. `CaseState.nightmare_stare_mode` turns heads, not bodies, and nothing switches it on yet.
- **The opening** (`scripts/ui/broll_intro.gd`) is about 34 seconds. It was 38. Four of the six lines are new: two cars in every drive, New Jersey plates, an ex-wife with a point, and a rock to get up a hill. The neon shot is over a puddle now.
  *Watch the Opening Again* in `Esc` works from the station and the creek too, and puts him back where he was.
- **The station** has wooden desks, cork, wood paneling, a radiator that hums, a rug and a lot of paper. The first objective is the maroon file on the middle desk, and the Captain says so. Talking to her is optional: the hours are in the file. Jess has gone from the room.
- **The territory card** moved from the desk to Coal Street. The street freezes behind it, and Howard reads three lines over it. It comes up once.
- **Gunfire:** ten scrip a call, whatever the number of shots, or all he has if that's less. It used to be 2 a shot and rising. `CaseState.public_shots_fired` counts them, and is saved. The Captain tells him the price before he leaves the station.
- **The objective** is one line now, with no title over it. It goes after nine seconds, `N` brings it back, and `Esc` shows it.
- **Checks:** smoke parts `own_business` and `opening`, changes to `precinct_and_heat`, `spine_and_gus` and `syndicate`, and two tests in `godot.test.js`.
- **New slot:** `precinct_desk`.
- **Not checked by a person:** how the new lines sound, the radiator, and whether ten scrip is the right price when he starts with six.

**For the user to decide**

- The commanding officer is still Captain Lorraine Stokes. The door to Coal Street is still a drive, and not a step: the station isn't on the street's map.
- Miles is the one other man in the room, since he's canon and it saves inventing a clerk.

---

## Prompt 02: voices, blows and birds

No new keys. Most of the voice work was already in 3.0 (the beeps went then, and Kokoro came in). This is what was added:

```
npm run godot:voices   # any new or changed line. -- --force --only SPOTTER,FOREMAN does those two again
npm run godot:foley    # only to change a cut. The 54 recordings are in git, 0.7 MB
```

- **Recorded, not synthesized:** groans, punches, ravens, songbirds, bites, chewing, sips, forks and cups. All CC0, in `assets/audio/foley/`, credited in `CREDITS_OTHERS.md`. The made-up raven, punch and chewing are gone. A missing file is silence.
- **What a man does when he's hit:** a boot knocks the wind out of him, a brick is a thunk and a breath, a round is a groan. The last blow has its own. A boot that finished somebody used to land without a thud or any dust. It doesn't now.
- **Ravens:** a far one every forty seconds or so wherever there's a sky, sometimes answered, with an echo off the ridges. The five that can be walked up to are still there.
- **Songbirds:** Mulberry Row (two), the pines under the ridge (two), and three at the camp. Faint. They stop for sleet, for running, and for 45 seconds after a loud shot.
- **Eating:** a slice at Sal's, coffee from the trolley and the urn, supper through the windows, and Gus.
- **Voices** come from the speaker's head, wherever it's got to, and from the ground if that's where he is. The phone is the same in both ears.
- **Recast**, because each sounded like somebody else: the hauler, the camp cook, Hale, the checker, Gable and the yard man. The spotters and the Foreman are rougher. A test stops two people from being cast alike.
- **Checks:** smoke part `foley` (78), and a test in `godot.test.js`.
- **Not checked by a person:** any of it, by ear. A sound classifier was used to choose the takes. Volumes are a guess. They're the last number in each `play_at` or `call_out`, and `volume_db` on `Songbirds`.
- **For the user to decide:** the request had a commanding officer with a baritone (`CO` / `PIKE`). Pike has one. The Captain is Stokes, and she's cast as a dry, clipped woman.

---

## Prompt 01.5: how everybody talks

- **`vault/00_Index/Character_Voice_Guardrails`** (review): a row for every speaker in the game and for the canon people who haven't spoken yet. What they want, how it sounds, what they fidget with, and what they'd never say.
- **Dossiers** for the Captain (Lorraine Stokes), the Bottle Foreman (Ambrose Tunn) and the boy at the lab (Theo Lindqvist), all `review`.
- **Nine lines and the job card** in Act 1 were rewritten or tightened. The list, with reasons, is at the end of the guardrails.
- **New rule** in `CLAUDE.md`: dossier, then row, then dialogue. A test fails if a speaker has no row.
- **For the user to decide:** Ricky Halvorsen's canon dossier has an unnamed captain who told him that he looked tired. Stokes's dossier says that it was her. The librarian, Sal, Zora, Dale, the yard man and Dr. Squip already speak, and don't have dossiers yet.

---

## Prompt 01: the syndicate on paper, and Act 1 one name at a time

Story structure, and the small amount of code that reads it. No new keys, places or model slots, so `ASSETS_NEEDED.md` hasn't changed.

- **`Villain_Hierarchy_and_Syndicate_Spine`** (review): the ladder, seven vices with a boss each, how Tunn's van ended up on the wrong corner, and who is behind the door by the hardware store. It replaces the shorter page from 3.0. **It has the ending in it.** That part
  isn't copied into the game, and a test checks.
- **`Act1_Focused_Pacing_and_Precinct_Script`** (review): the source for the opening, the Captain's briefing and the boy at the lab. Those lines were moved there from three other notes, so each is written once.
- **In `lore.json` now:** `villains`, `territories`, `briefing` and `ledgers`, all read by `LoreDB`. Changing 60 in the note's ledger table changes when Tunn has been living off Howard. `CaseState` and `PublicPeace` have no numbers of their own for that any more.
- **On screen:** the job is at the top of *Leads* in the notepad (`N`) until World 1 is closed, and the territory card has a line along the bottom and a stamp from the vault.
- **The clue changed:** the van was at the corner of Breaker Street and the side road at 8:41 PM, with two men in maroon, on a night that wasn't a Tuesday. Tunn only runs Tuesdays, at two.
- **Checks:** smoke part `syndicate`, and two tests in `godot.test.js`.

**Where the request and the vault disagreed.** The vault won, and the user can overrule it:

- The World 1 boss was asked for as *Big Sal / the Bottle Foreman*. Big Sal Vance is canon, runs the tow-yard, and is the Chapter 1 boss. The Foreman is still Ambrose Tunn.
- The commanding officer was asked for as *Capt. Pike*. Harmon Pike is a donor on the canon tapes. She's still Captain Stokes.

**For the user to decide:** the five questions at the end of the syndicate note. The first is whether it's Stokes behind the door.

---

## Desktop version: Godot 4.8 milestone 3.0. Recorded voices, a station to start from, three bars of health, and a town past the end of the side road

**Status:** `npm test` and `npm run godot:check` pass. Nobody has played 1.7, 2.0, 2.5 or 3.0 by hand yet. A new case has been run by script from the first screen through the opening and the station to Coal Street.

```
npm run godot:voices   # speaks every line on this computer, into assets/audio/vo/ (not in git). Do this first on a new machine: about fifteen minutes, and then only what's new
```

Without the recordings the game is the same with subtitles. Nothing beeps in their place any more.

### Where to go (spoilers)

| Where | How | What |
| --- | --- | --- |
| The station | *New Case*, after the opening | The maroon file on the middle desk, the Captain if he likes, the door. One name |
| Dr. Squip | Next to Hollis Shoes, behind the frosted glass | First-aid packets (8), gel insoles (35), padded vest (30) |
| The machinist's fifth tray | Behind the picture house | Prybar (16), bolt cutters (22), bypass pick (26) |
| Breaker Street | Down the side road, past the lockup | Library, computer lab, Sal's, the Frosty Cone, Madame Zora |
| Theo, at the back of Bean and Byte | Ask who the gray dot is, and then what she typed | The step after Gus. It opens Mulberry Row |
| Miss Ansel | The library desk | Volume Two is under Zora's table. She pays with a bypass pick |
| Sal's counter | Floury end | `E` three times to throw, hold `E` for sauce, two keys for toppings, `E` when it's gold. Five tickets |
| Madame Zora | The ball | 5 scrip: a hint at something unfound, and a card that changes his next hand at a table |
| The Majestic's lobby | Coal Street, under the marquee | Tickets to nothing |
| Dottie's | Behind the boards. Prybar | The jukebox, the pie, the eel |
| Pigeons | The picture house roof, behind the watcher | `E` at the coop |
| Mulberry Row | West end of Breaker Street | Eight houses to look into, one to pick open (410), and a hubcap on the last porch on the south side |
| The Keystone | East end. Prybar for the crossing arm | Dale wants the hubcap. He pays with bolt cutters |
| The bridge and the siding | Past the Keystone. Bolt cutters, twice | The two-ten doesn't stop here |
| Storm grates | The alley, and the side road by the lockup. Prybar | They're the same drain |

`H` uses a first-aid packet. `P` still smokes the pipe.

### How it works now

- **Voices** are Kokoro, run locally by `scripts/generate-voices.py`, with Piper as the fallback. Who sounds like whom is `scripts/voice-cast.json`. `VoiceBank` plays one at a time, from where the person is standing.
- **Health** is three bars, and a vest is a fourth. A roof costs two. He gets back the rest of the bar he's in, and no more, without a pipe or a pack.
- **Every enemy takes more**, plain rounds barely chip a bruiser, and anybody in a fight has a bar over his hat.
- **A loud shot in public** brings the Captain: ten scrip a call (since Prompt 03). Quiet rounds, the lockup, the cellar and the camp are free.
- **Kids** go indoors at a loud shot and come out after 40 seconds. Howard's gun goes back in his coat within 18 m of any who can see him.
- **Shops and districts** are only drawn when he's near. See `ShopRoom.OPENS` and `TownSector.SEEN`.
- **Video memory** went down, not up: the builder used to leave thousands of tiny meshes on the graphics card, at 64 KB a buffer. `StaticBatch` now works in ordinary memory.

**Measured in 3.0** on the RTX 3050 laptop at 1920x1080, fourteen places, one run each. High: 7 to 12 ms a frame and 1.60 to 1.62 GB by Godot's count (Windows says 1.74). Low: 4 to 6 ms and 1.40 to 1.43 GB.

**For the user to decide**

- **Captain Lorraine Stokes** is new. The wiki says that nobody is in charge of the task force. Somebody has now filled in the form.
- **How the bootlegger ties in** is in `Villain_Hierarchy_and_Syndicate_Spine`: Tunn's vans make a white van at two in the morning look ordinary, and he doesn't know it. It ends with three questions.
- **Whose last message it was** isn't said. It's one of the three, and the game never names her.
- **The doctor** has a name now, Lionel Squip. The vault had left that open.
- **Miss Ansel** is canon, and has lines for the first time.
- Dottie closed "in the fall" in one line and "six years" ago in another. Both were there already. The diner could settle it either way.
- Howard's bars of health are always on screen, which is a change from 2.5.

**Not checked by a person in 3.0:** how the voices sound. A speech recognizer understood about 95 words in 100, and it can't tell good acting from bad. Also the groans, the six new shop tunes, whether the pizza is fun, whether prices still make sense, and
how the fights feel now that everybody takes more.

**Not in 3.0:** models. Everybody new is a flat silhouette. There's a slot for each in `ASSETS_NEEDED.md`.

---

## Desktop version: Godot 4.8 milestone 2.5. World 1 from the opening to the last page: Gus, the Foreman, and what Howard does to himself on the way

The game is moving to Godot 4.8, in `godot_project/`. The browser version below still works and is still what gets published. The rules are in `CLAUDE.md` section 5.

```
# open godot_project/project.godot in Godot 4.8, press F5
npm run lore:godot     # after editing the vault: rewrites godot_project/data/lore.json
npm run godot:assets   # fetches the starter CC0 art. Keeps what is already there. --force to fetch it all again
npm run godot:sketchfab # fetches the CC-BY models in PICKS. Needs SKETCHFAB_TOKEN in .env. -- --search "words" --out folder to look for more
npm run godot:muzak    # only after changing a tune in scripts/godot-muzak.mjs: rewrites the ten radio loops, the records and the jingles
npm run godot:check    # headless gate, one to two minutes. Set GODOT to Godot_v4.8-stable_win64_console.exe first
```

### World 1, start to finish (spoilers)

*New Case* in `Esc` starts it, or *Watch the Opening Again*. An older save picks up where it was, without the opening. The strip along the top says what's next. (It used to say which way, too. 3.0 took the arrow and the bottle caps away.)

| Step | Where | What |
| --- | --- | --- |
| Canvas and Coffee | Anywhere | Talk to two people |
| | Trolley outside Dottie's, x -18 | `E` on the urn. Free. Apple slices are 1 scrip in the tin |
| | Howard's car, passenger window | Read Maya's note, then feed Gus. Seeds and apple are lying about in six places |
| The Right Record | Plate by the union hall's front door | The password: *No tag overnight* |
| | Slot door on the side road, just past the leaky pipe | `E`, then `2` |
| | The snug | Ask Vera for her song. *The Cellar Stairs* is the first sleeve on the shelf. `E` on it, `E` at the turntable |
| | Safe, far corner of the snug | 19, 9, 14. `A` `D` turn, `E` tries. The right number clicks heavier, so it can be done by ear |
| Small Hands | The car | Gus gets in the inside pocket |
| | Vent by the lockup door, side road | About a minute as Gus: red is at the south end of the first lane, green halfway along the second, blue at the south end of the fourth. `E` bites, four to a wire. Wait for the steam |
| The Bottle Foreman | Valley Bottle and Bond | A spotter, a bruiser, then Ambrose Tunn. Let him finish talking and Howard sees the bad knee: kicks count triple |
| | Cage at the back | The mirror lock. `W` `S` pick a ring, `A` `D` turn it |
| | His desk | The ledger, and the card comes back stamped |

*Open the lockup* in the *Playtest* rows skips to the last act.

**Optional, off the path**

- **The water tank** on the liquor store's roof: 25 scrip. The wire from the west pole is iced and longer than a rested man can manage. Get a coffee first (45 seconds), climb the pole at x -36, and go. The ladder is only for coming down.
- **The night deposit** on First Anthracite: a three-beam lock with geared rings, 20 scrip.
- **Glass cases** on the 5 and 10 and the bakery: a brick, a boot or a bullet, 5 scrip in each. One in the alley is only a poster, and a good way to move the lookout.
- **Two crumbling ledges** over the alley, from the bank's roof back up to the picture house. They hold for 0.85 s, and mend after seven.
- **Three tarps** to crouch under: behind the bank, by the lockup, and inside it.
- **The door by the hardware store.** It doesn't open. It's for the end.

### New keys

| Key | |
| --- | --- |
| `P` | Smoke the pipe: standing still, with nobody after him. Health and nerves come back. Moving puts it away |
| Left mouse, with a brick or stick in hand | Throw it. `E` picks one up |
| `A` `D` `E` | Safe dial, and rings on a mirror lock (`W` `S` to change ring) |
| `Shift`, `E`, `Space` as Gus | Hurry, chew, whistle him back |

### How it works now

- **Health and composure**, out of 100, with no number on screen: the edges go dark red, and under a third there's a heartbeat. He gets his breath back to half by himself. The pipe does the rest. Composure is how steady his hands are.
- **Falls** are free to 4.5 m and then cost 9 a meter. Grip liners halve that. At nothing, a hand reaches out, and he wakes by the car.
- **Stamina** is the ring round the dot while he climbs or walks a wire. Perches give it all back in under a second.
- **Gus** gets hungry in about ten minutes. Then Howard recovers at a third of the speed, and says so. His face is bottom left.
- **Tunn's men** wear maroon. A whistle from a spotter brings every bigger one within 26 m. A plain round does next to nothing to a bruiser: V2, a boot, or a brick. Numbers are `TIERS` in `street_goon.gd`.
- **Three ledgers** in the save that he never sees. Over 60 scrip off the tables, and more than he has earned, gives Tunn 40% more health, faster hands and an extra spotter. Shooting a man mid-sentence is counted for World 7, and costs
  him the weakness now. Flirting with Vera makes Alexandra and Maya short with him on the phone, and being straight with her makes them warmer.
- **Evolutions** have a calibration beam, a jingle, bars for what got better, and a named move: *Deadbolt Buster* (V2: armor and padlocks), *Whisper Tap* (V3: triple on a man who hasn't noticed), *Arc Overload* (double on a dazzled one).
- **Nobody turns to look at him.** People answer over a shoulder, forty degrees at most. `CaseState.nightmare_stare_mode = true` makes everybody do it, for later. Flat markers used to look like staring too, because the card always faces
  the camera: they now have a front, a side and a back.

**Measured in 2.5** on the RTX 3050 laptop at 1920x1080, one run, GPU at 42 to 58 C. High: 9 to 10 ms a frame in seven places, and 1.47 to 1.50 GB of video memory. Low: 5 to 7 ms and 1.3 GB. The ceiling is about 1.6 GB, so the next big model on
Coal Street needs something else to go.

**For the user to decide**

- **Who is behind the door with the light on.** The vault hasn't said, and `Campaign_Vice_Roadmap` leaves it open.
- `Desktop_Case_Kit` says Howard quit the day Maya was born. The pipe was his father's, and he says it's a different thing. Is it?
- Section 3 of `CLAUDE.md` says no stats. The evolution card has bars on it now, because this milestone asked for them. They are only a picture: nothing else in the game shows a number like that.
- Kyle, the twelve-dollar lookout, has the maroon jacket under his hood, so every enemy reads the same way. The wiki doesn't say so.
- The snug uses the Damp Lamp's back room. In canon the pub is shut at that hour. Maeve isn't in it.
- Gus shares a name with Gus Laskaris in `Earl and Gus`.
- The only good hamster on Sketchfab looked like it came out of a commercial game, so Gus is made in code. The `hamster` slot is there for a better one.
- Howard's Impala was parked back to front, with the trunk lockbox in the hood. It has been turned round.

**Not in 2.5:** recorded voices, and models for the new people: `spotter`, `bruiser`, `foreman` and `vera` are markers, and so are most of the others. The five set pieces in `Campaign_Vice_Roadmap` are a plan and nothing more.

**Not checked by a person in 2.5:** how the boss fight feels, whether four bites is too many, how any of the new sounds and records sound, and whether the prices still make sense with about 120 more scrip in World 1.

---

**From milestone 1:** the block with its back lot, Gable's shop, the union hall roof and a cellar. Tapes 01 to 06, the gloves at three, the Boot-Kick at six. The shell game, the folding
map, the pause menu.

**Playtest of 2.0, about half an hour**

1. F5. It starts on Coal Street, or wherever the last save left him. `Esc` has *New Case*, which asks twice.
2. Talk to Luther, Devin or Maeve (through the pub door) with `E`. Answer with `1` to `4`, and `Space` walks away. Then `N` for the notepad and `C` for the phone.
3. In `Esc`, step the weather through its four kinds. Listen to your own feet in the sleet: grunts hear them a third less.
4. Finish one favor or find two tapes, and the road to New Marrow Creek opens. Or press anything in the *Playtest* rows. Go by `M` then `2`, by clicking the map, at the car door, or at the bus stop.
5. At the creek: cross the bridge, go under it, climb the ladder on the big pine and walk the wire. Play the tailgate. See the welder in the boxcar.
6. Get the Collar-Hook (`Esc`, *Collar-Hook*, or all six tapes out there) and use `Q` on a crewman from behind. Then try it from the front.
7. Drive home with `M` then `1`. Quit, start again, and check that everything is where it was.

**Worth an opinion:** whether 1.7 m is the right reach for `Q`, whether poker dice are worth the time, how dark the far bank is, and how the creek and the sleet sound.

| Key | |
| --- | --- |
| `N` or `Tab` | Notepad: tapes, people, leads, pockets |
| `C` | Phone |
| `P` | Pipe |
| `Q` | Collar-Hook, once it's learned |
| `M` | Map. `1` drives to Coal Street, `2` to the creek, or click |
| `Ctrl` / `X` | Crouch, held / toggled. It used to be on `C` |
| `1` to `5` | Replies, trays at the bench, dice to keep |
| `T`, `G`, `V`, `F`, right mouse | Night desk, decoy, kick, lamp, Arc-Flash |

**New in 2.0**

- **The case is saved** by itself at every tape, piece, move and favor, and from `Esc`. One file, with the one before it kept as a backup.
- **Conversations with choices** for Luther, Devin and Maeve (the browser's, word for word) and Wes. Tapes, clues and things in his pocket open more questions. The notepad plays tapes, and the phone rings.
- **Four kinds of night:** freezing fog, sleet, a thaw and a ridge flurry. They change by themselves every seven minutes, or stay put if picked in `Esc`.
- **New Marrow Creek** (`scenes/new_marrow_creek.tscn`): a muddy road, a creek with a footbridge, tarp shelters round burn barrels, two pines with a wire between them, and a boxcar on a dead spur. The ground, creek and
  boxcar are numbers in `camp_layout.gd`. What does something is a node in the scene.
- **Tapes 07 to 12** are hidden there. All six teach the **Collar-Hook**: quiet, arm's length, sits a man down for nine seconds, and four scrip fall out of his pocket the first time.
- **Poker dice** on a crate by the bridge: five dice, keep what you like, throw the rest once more. Played perfectly, about 98 of every 100 scrip comes back. A test works that out from every throw there is.
- **The welder** in the boxcar sells everything the machinist does, and three more: lock-slugs (18), a battery heater (22) and a cuff for the hook (20).
- **Three favors** (a lamp for the bridge, a hatchet, a valve for the radio), five locals, a two-man supply crew, and the night desk on the camp's radio set.

**Measured in 2.0** on the RTX 3050 laptop at 1920x1080. High: 9 to 14 ms a frame and 1.07 GB of video memory at the creek, 7 to 11 ms and 1.34 GB on Coal Street. Low at the creek: about 6 ms.

**For the user to decide**

- Canon puts tapes 07 to 12 at the bus depot, and their hints in `Chapter_1_Tapes` describe it. The desktop hides the same tapes at the creek for now. Nothing in that note was changed.
- One creek tape is behind a padlock, which bends the rule that no tape may need a piece of gear. The welder's slugs, ten feet away, open it for 18 scrip.
- *Dirty Snow Thaw* and *Ridge Flurry* are the light ends of two canon seasons, out of order.
- In Wes's conversation he hands over the mitten. That is in `Desktop_Case_Kit`, for review.

**New in 1.7**

- **Real models** for the blockiest stand-ins: Howard's car, two parked cars, dumpster, payphone, workbench, a lathe, pines, the watcher's fire basket, a snowblower, tapes, radios and cinderblocks from Sketchfab (CC-BY),
  and cans, bottles, a clipboard, a broom, an encyclopedia and the doctor's furniture from Poly Haven (CC0). **The game must credit everybody in `CREDITS_OTHERS.md`.**
- **His arm.** The .357 is in a gloved hand, on the end of a dark coat sleeve with some cuff showing. It breathes, sways, kicks and comes up from below when drawn (`1`). The lamp is in his other hand while it's lit (`F`).
- **Nobody stares.** People face what they're doing. Six new locals with four dull lines each, and one time in twenty (`E`) anybody says something odd instead.
- **Being beaten.** Three shoves close together and Howard goes down, and wakes beside his car with everything he had. (2.5 has health behind that.)
- **The night desk.** After four knockouts, or 210 seconds without getting anywhere, the payphone outside Gable's rings and a matchbook comes up in the corner. `E` at the phone, or `T` anywhere (it was `H`), gets one line about what he's
  stuck on and an amber circle on a sketch of the street on the map (`M`). Leaving it costs nothing.

**From 1.6**

- **Grunts with patience.** Stand in the lookout's space (2.6 m) and he warns once. Stay 3.5 s, or come back within 18 s, and he warns again with a hand in his coat. The third time, or a gun held on him, or a loud
  shot near him, and he chases: faster than a walk, slower than a run, round corners, to wherever he last saw Howard. He gives up once Howard is out of sight and 13 m off, walks home, and remembers for a while.
  A second man, the enforcer, walks the side road. There is no health bar: see being beaten, above.
- **Gunfire matters.** A loud .357 makes everybody in earshot duck, and somebody complains. Favors, the drum and the dice are shut for 14 s.
- **V3 is a threaded suppressor** now: 3.5 m of noise, no flash, no panic. It still breaks padlocks. The browser version keeps its ported cylinder.
- **Voices** come from where people stand, as a murmur in the rhythm of the line, and fade out by 24 m. The subtitle fades and shrinks with them.
- **Radios** in Gable's and the doctor's, and behind the liquor store and union hall windows. Muffled through walls, clear in the room, and the wind drops indoors. The tunes are original, made by `scripts/godot-muzak.mjs`.
- **Painted walls.** The bank's old sign with a stencil over it (alley mouth), flood tallies (down the alley), and three murals on the back lot's west wall. `E`, close up.
- **The doctor's office,** next to Hollis Shoes. A waiting room, a surgery, and a bookshelf with four books to look at.
- **Quieter to look at and listen to.** Climbable things have faint chalk and moonlight on them and no sparks, climbing makes no sound, and the gun in his hand casts no shadow.

**From 1.5**

- **Climbing.** One tap of `E` takes hold, `W` and `S` climb, letting go holds still, `Space` leaps, `E` lets go. `Space` into anything knee to chest high gets over it.
- **The high road.** Every utility pole has a perch, and heavy cables join the union hall, the bank and the picture house. Both catch him if he comes down near them. All of it needs the gloves.
- **Favors.** `E` asks, waits and pays: Stan and Denny (15 scrip, and 5 off everything at the bench), Luther (12, and a count of loose scrip on the map), Devin (12, and the dice
  pay on ties), Wes (15, and a spare battery: the lamp holds two flashes). The watcher on the picture house roof has three riddles (8 at each place, 20 at the end, and the Usher's Loupe). Open ones are in the margin of the map, `M`.
- **Dice.** Four-five-six by the side road fence, 5, 15 or 30. Three real Jolt dice, and what comes up is what is paid.
- **The bench** is a full panel: four trays, nine pieces, each one turning under a lamp. A full set is 205 scrip.
- **Loose things** in the alley and the lot. They clatter when kicked, shot or walked into, and the lookout hears it. `G` throws a decoy token, and he walks over to look.
- **Fixed: the breaker gate** could swing into Howard and wedge him. It opens away from him, stops short of walls, and isn't solid to him until he is clear. `smoke.gd` part `gate` fails on the old code.

**Keys that differ from the browser:** `M` map, `1` draw the revolver, right mouse Arc-Flash, `G` decoy, `E` climb (tap). In the pause menu, *Playtest* hands over scrip, gloves and the kick.

**Measured in 1.7** on the RTX 3050 laptop at 1920x1080, High, GPU at 51 to 61 C: 7 to 11 ms a frame, 1.34 GB of video memory.

**Measured in 1.6** at 1920x1080, High, GPU at about 60 C: 8 to 10 ms of GPU time a frame, 1.24 GB of video memory. Whole frames were 9 to 14 ms, with a build and the tests running at the same time.

**Measured in 1.5** on the RTX 3050 laptop at 1920x1080, High: 8 to 10 ms a frame, 1.2 GB of video memory, with the GPU cool. Milestone 1 took about twice as long once the laptop was hot, so expect the same here.

**The user's models.** `revolver_v1.glb` is in Howard's hand, and V2 and V3 are built onto it. `transit_bus.glb` is Bus 17 (the slot used to be called `bus`). `Idle.fbx` moves Luther. `AssetManifest.FITS` places them.

- **In git:** the revolver (CC-BY, so **the released game must credit ShutUL**). See `assets/CREDITS_OTHERS.md`.
- **On this computer only:** the bus (CC-BY-NC, so **it can't be in a game that is sold**), Luther and every Mixamo file. A fresh clone shows stand-ins for them. `luther_gaines.fbx` was taken out of this branch's
  history too, so commit ids from `758b879` on have changed. Local copies are backed up in `C:\Projects\coal-street-local-backup`.

**People still missing a model:** `devin_morales`, `wes_trimble`, `stan_wojcik`, `denny_rourke`, `lookout`, `enforcer`, `hustler`, `machinist`, `rooftop_watcher`, `dice_shooter`, the nine at the creek (`hauler`, `checker`, `camp_cook`, `camp_sawyer`, `camp_nana`, `camp_fisher`, `camp_ham`, `tailgate_dealer`, `field_welder`), and the six locals (`diner_regular`, `union_smoker`, `bus_commuter`, `theater_sweeper`, `window_shopper`, `rink_caretaker`). They are flat markers until then. Luther's model is a young man in sunglasses,
and the dossier says 62 and white-haired. What each slot wants is in `godot_project/ASSETS_NEEDED.md`.

**Still `review`, until it has been playtested:** everything in `New_Marrow_Creek` and `Desktop_Case_Kit`, and everything in `Hub_Street_Lines`: the three new places, brass scrip, the hustler, the machinist, the watcher, the shooter, the enforcer, everything either grunt says, the gunfire lines, the painted walls, the doctor's office, the six locals, the odd lines, the night-desk operator, waking up by the car, and the new favor lines for people who are otherwise canon. No dossier was changed.

**Worth knowing**
- Howard's car is a dark 2001 Chevrolet Impala. The vault says a dark 2009 sedan and names no make. One parked car is a recognizable Mercedes. Real makes may be worth a second look before anything is sold.
- The snowblower by the hardware store is a black one, for sale. The red one is clearing the Pruitt driveway, as the vault says.
- Models were picked from thumbnails and their authors' descriptions. Several nicer cars were left alone because they looked taken from commercial games.
- The bus is a city bus, and the vault calls Bus 17 a school bus. A board with the route on it covers the old destination sign. The small Japanese lettering is still on the sides.
- `The Red Snowblower` says the machine works and clears a driveway, so the favor is about the old carburetor and not the machine.
- From the roofs you can see modern street lights in the sky photograph.
- Falling off the edge of the block puts Howard back where he last stood.

**Not in it yet:** Levels 1 to 3 as missions, any recorded voice, and the other two places on the map (Sovereign Ridge, and City Hall and the estate).

**Not checked by a person:** how the climbing, the wires and being chased feel, how anything sounds (the radio tunes and the murmured voices have only been checked by numbers), and whether the prices are right.

---

# The browser version

## Status: v0.8, an opening scene and conversations with choices. The Chapter 2 story is in the vault and is not built

- Play it: https://paulcarbonaro123-commits.github.io/coal-creek-noir/. Every merge to `main` is tested and published by itself.
- **v0.8 is about voice.** The game now opens with a two-and-a-half-minute scene that introduces Howard, Jess and Miles and cannot be skipped the first
  time. On Coal Street, Luther, Devin and Maeve have conversations with choices, and they remember what Howard said. See "Opening scene and
  conversations" below. Both scripts are in the vault, marked `review`: `Chapter_1_Opening` and `Level_1_Conversations`.
- Levels 2 and 3 have not had this pass. Jess and Miles still brief Howard in one go.
- **v0.7 changed how the game looks and nothing about how it plays:** painterly surfaces, soft shadows, bloom, rounded architecture, sculpted people,
  moving grass and ground mist, with Low, Medium and High presets. See "Graphics" below. The old "Source-lite" rules in `CLAUDE.md` are gone.
- Story Batch 2 is imported: six deep character files, two new characters, three level blueprints and 18 tapes. It changes nothing in the game.
- **Do not build Chapter 2 until the user says so.** See "Chapter 2: waiting" below.
- **The story is set in 2026.** March 3, a Tuesday, to March 20, the first day of spring. The calendar, the birthdays and the reasons for the old
  technology are in `vault/00_Index/Marrow Creek 2026.md`, and it wins on any year. The mine closed in 2004, not 1983.
- **The town wiki** is in `vault/01_Characters/Wiki/`: Howard and the main cast, Maeve, Devin, Luther, Walt, Evelyn, Gable, Mercer, and Wes Trimble, a new
  livestreamer. Devin, Luther, Walt, Evelyn, Gable and Mercer are approved. Eight pages are still marked `review` until the user has read them. The rest of the town is still to do. None of it is in the game yet.
- **The wiki** is in `vault/06_Wiki/`, modeled on a big game wiki. Front page: `Coal Street Wiki`. It has 69 articles on gear, evidence, vehicles, places,
  minor people, animals, groups, customs and jobs, all marked `review`. `All Pages.base` lists every note in the vault, and `Wanted_Pages` is what to write
  next. A new article must go on the front page (tested). None of its new lore is in the game yet.
- **Settled:** the bank, First Anthracite, failed in spring 2024, two years before the case. Howard's notepad was right.
- Ignore any "Batch 1" vault files. They contradict the current game.

```
npm install
npm run dev      # play at the printed URL
npm test         # about 20 seconds. The files are independent, so they can also be run in groups side by side
npm run build    # writes dist/
npm run lore     # after editing the tape note in vault/, rewrites src/data/cassettes.js
```

## Folder lanes

Story and engine work both happen in the same session.

| Lane | Folders | Notes |
| --- | --- | --- |
| Engine | `src/`, `data/`, `public/` (not created yet), `tests/`, `scripts/`, `.github/` | Code, maps and tuning |
| Narrative vault | `vault/` | Editable for story work. Notes marked `blueprint` or `review` are proposals, not canon |
| Data bridge | `src/data/` | Story drops land here, in the shapes under "Data bridge" below |

## Controls

| Key | Action |
| --- | --- |
| `W A S D`, mouse | Move, look |
| `Shift` | Run |
| `C` (toggle) or `Ctrl` (hold) | Crouch. While the phone rings, `C` answers it instead |
| `Space` | Jump, let go of a ladder, leave a hiding spot. In a cutscene: skip (`Enter` too). In a conversation: walk away |
| `E` | Hands: pick up, use, hide, talk, pull the cart |
| Hold `E` at a standpipe | Climb it (gloves needed). Let go to slide down. Hold at the top to go back down |
| Left mouse, `R` | Fire, reload |
| `1`, `3` | Revolver, Coachman shotgun (after 6/6 in Level 3) |
| `1` to `4`, in a conversation | Say that reply. `E`, `Enter` or a click hurries the other person along |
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
| `Esc` | Pause: settings and level select. Over found footage: stop the tape |

### Debug and playtest keys

| Key or setting | What it does |
| --- | --- |
| `W` on the pause screen, `Alt`+`W` in play | Next season: hard freeze, slush thaw, blizzard, spring |
| `U` in play | Watch the next evolution: .357, arc lamp, gloves, boot, hook, Coachman, subsonic cylinder. `Space` skips. It changes nothing he owns |
| `N` in play | Time-lapse: night, morning, dusk |
| `Esc` > Settings > Playtest: season | Pick a season, or "The level's own" to give the weather back. A pick stays up across levels until then |
| `Esc` > Settings > Playtest: grant 6/6 moves | Kick, hook and shotgun, anywhere |
| `Esc` > Settings > Debug: climbing gloves on | Pipe climbing, anywhere |
| `Esc` > Settings > Graphics preset | Low, Medium or High. Applies at once, except how finely surfaces are painted, which waits for a reload |
| `Esc` > Settings > Prototype voice readout | Browser speech for lines with no recording. On by default |
| `Esc` > Playtest Episode Select | Jump to any level |

**Title:** black, snow, then the lamp and menu at 3.2 s. Any key or click skips to the menu.

**Menu (start and pause):** mouse sensitivity 0.15 to 2.50, volume, graphics preset, render scale, invert Y, and a button for
each level. Settings persist in `localStorage`. Jumping to a level grants the tools the story would have
given by then: Level 2 has the .357, Level 3 has the .357 and the arc lamp, both have the climbing gloves, and
each has the moves of the levels before it. The playtest settings above hand those over anywhere.

`W` alone could not cycle the weather in play, because it walks. That is why it takes `Alt` there.

Ladders work the Half-Life way: walk into one to grab it, forward climbs, look down to descend.

**Ctrl+W closes a browser tab** and a page cannot cancel that. `C` is the safe crouch. Full screen captures
Ctrl+W in Chromium browsers, and elsewhere the page asks before closing.

With `npm run dev`, or `?debug` on a built page, the console has `coal.game`, `coal.input`, `coal.settings`.

## Walkthrough (spoilers)

### Level 1: Coal Street
1. Take the unlabeled bag by the closed Kessler Hardware window.
2. Down the alley, past the lookout, to the storm hatch behind First Anthracite. Salt thaws it in 7 s.
   Loud alternative: fire escape, follow the cable, throw the breaker (16 s, and the lookout comes).
3. In the cellar: trunk (revolver V2), shoot the padlock, read the deed, leave by the coal tunnel.

On the way: the phone rings about 16 s in (`C`; the payphone rings back if missed). Luther is by the late bus: he calls out, and `E` starts the
conversation. Telling him about Maya gets his thermos (65 health), and promising to bring back his brass hook pays off at Bus 17 in Level 3. Harlan's
card is wedged in the jimmied door of Gable's Rexall. The stockroom behind it is nailed shut: Boot-Kick.

Devin leans under the ON TAP sign at the Damp Lamp. He calls out, and `E` starts the talk. A civil answer puts Harlan and Hutch on the suspect page
(`K`). A brisk one gets Harlan only, until Howard comes back and says hello. The pub door is bolted: try it once, then again, and Maeve talks through it.
She passes soup through the letter slot (65 health), and "Put tonight's on mine" is remembered by Jess in Level 2.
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

## Opening scene and conversations

**The opening** (`PROLOGUE` in `src/data/dialogue.js`, cameras and marks in `data/prologue.js`, player in `src/ui/prologue.js`). Begin Investigation
plays it: about 154 seconds, 24 lines, nine camera set-ups over the real street. Howard talks over the picture, then Jess and Miles talk by his car.
It cannot be skipped until it has run once (`seenPrologue` in the saved settings). After that it shows `[SPACE] Skip Cutscene`. Episode Select never
plays it. It leaves the game exactly as a plain start does (tested).

**Conversations** (`src/data/talks.js`, run by `Talk` in `src/world/talk.js`, drawn by `src/ui/talk.js`). The rules are in `CLAUDE.md` section 3b.

- Somebody with a conversation calls out once when Howard comes within 6.5 m. `E` starts it. Howard stands still and the picture moves a step closer.
- Replies are on a numbered card. `Space` walks away, and they say something to his back. Leaving in the middle of a question finds the same question
  waiting. Leaving in the middle of a sentence starts that part again.
- An answer he has used is gone from the card. A goodbye stays.
- What people remember is a list of plain facts, `game.gear.said`, carried from level to level like tapes are. It shows in the notepad as things he is
  carrying ("a promise about a brass hook"). No guard will let a conversation start while he is being chased.
- So far it pays off four ways: Luther's thermos and Maeve's soup, Devin's second tip, three lines from Jess and Miles in Levels 2 and 3, and
  Luther's hook at Bus 17.
- Stan and Denny by the liquor store are still a loop. They are allowed to be funny and nothing else.

## Seasons

Numbers are in `data/weather.js`. `src/world/weatherSystem.js` blends them and dresses the level.

| Id | When | What it does |
| --- | --- | --- |
| `ch1_hard_freeze` | Early March. Level 1 | Freezing fog, long icicles, dry snow crunch, water hammer and steam from the boilers |
| `ch2_dirty_slush_thaw` | The second week of March. Chapter 2, preview only for now | Gray slushbanks, wet ground, poor grip, mud with tire ruts and brass survey nails. Eaves drip where you hear them, and hide up to 30% of a footstep's reach within 4.5 m |
| `ch3_ridge_blizzard` | Mid-March. Level 3 now, Chapter 3 later | Whiteout and loud wind. Gunshots carry 45% as far outdoors, footsteps 65%. Outdoor lamps reach less, in tight cones |
| `epilogue_spring_thaw` | The morning after the case closes, preview only for now | Clear gold sun, no fog, short dripping icicles, cardinals, chickadees and robins singing from the wires. A gunshot scares them off |

Level 2 keeps its own two from the vault: `sleet_needle`, which turns to `black_ice_thaw`. `W` does not stop on them.
`CHAPTERS` in `src/data/episodes.js` already names the season for each chapter. The spring morning starts by itself only when a level
with that `weather` exists, because the case is not solved in Chapter 1.

## Graphics

Every number is in `GRAPHICS` in `src/engine/quality.js`. A first visit gets a guess from the name of the graphics chip. A choice is saved.

| | Low | Medium (default) | High |
| --- | --- | --- | --- |
| How a frame is drawn | Straight to the canvas | HDR chain | HDR chain |
| Shadows | Painted blobs | Two lamps at 512, sun at 1024, taking turns over three frames | Three lamps at 1024, sun at 2048, every frame |
| Bloom | None | Quarter size | Half size |
| Contact shading | None | None | Yes |
| Smooth edges | The canvas's own | SMAA | Four samples |
| Surfaces | 256 | 512 | 512 |
| Grass, weeds, branches | 30% | 65% | All |
| Mist | One sheet | Two sheets, 14 drifting pieces | Three sheets, 30 pieces |

**Measured** at 1280x720 on integrated AMD graphics, from each level's start (game step, draw and GPU wait, median of 40 to 50 frames):

| | v0.6 | Low | Medium | High |
| --- | --- | --- | --- | --- |
| Coal Street | 11.9 ms | 11.6 | 15.0 | 21.8 |
| Depot | 11.0 ms | 11.0 | 14.0 | 19.1 |
| Tow-yard | 11.1 ms | 11.0 | 14.0 | 20.1 |

So Medium keeps 60 frames a second there and High does not (about 45 to 50). High was measured before the last mist and bloom tuning.

**Different from the brief, on purpose:**
- three.js 0.188 has no `GTAOPass` or `SAOPass` for WebGL. `ContactPass` in `graphics.js` does that job from depth.
- `PCFSoftShadowMap` was removed from three.js. `PCFShadowMap` is the soft one now, and asking for the old one only logs a warning.
- Medium smooths edges with SMAA. Two samples in the HDR target cost 4 ms on this chip, and SMAA costs 0.8.
- Rim light is on people, not on usable props, so it cannot turn into the "this can be picked up" glow that section 2 of `CLAUDE.md` rules out.

**Worth knowing:**
- Fog is mixed in before tone mapping in the chain and after it on Low. `undoToneMap` makes the two match. Glows and light shafts have the same fix.
- Howard's hands draw in the front hundredth of the depth range, so the world's depth is still there for contact shading.
- If the chain throws, `Graphics` warns once, gives up on it and draws the plain way.

## Chapter 2: waiting

**Ask the user before settling any of these.** The batch already assumes an answer to each, but none is settled.

| Question | Where the batch already assumes an answer |
| --- | --- |
| 1. Is Jess's father Declan the accidental leak to City Hall? | Jess's deep file, The Anthracite Room, tapes 20 and 21, `jess_matchbook` lines 5 to 8, `declan_asides`, clue `jess_calllog` |
| 2. Did meth kill Danny Novak, or did he die checking the ninth shaft? | Assumes the shaft: Miles's deep file, tape 28. The older Danny note also points to the shaft |
| 3. Is the Assessor the Level 6 boss? | The Assessor's note, St Barbara Sanatorium, tape 34, `tolliver_barks`. The first outline in `GAME_SPEC.md` had him in the records annex |

**The plan:** Level 4 The Anthracite Room, Level 5 Ridge Road Slag Mill, Level 6 St. Barbara Sanatorium. Start from `Chapter_2_Episodes` in the vault.

**The data:** `story_drops/engine_sync_batch_2.js` has 107 lines, tapes 19 to 36, 13 clues and three moves. A test holds it to the vault word for
word, so a change to one needs the other. It fits the v0.6 rules. When Chapter 2 is built:
- `vance` and `gable` speak on screen for the first time, and need entries in `VOICES` (name, color, pitch, gesture). The batch leaves them out.
- `CH2_PHONE_CALL`, `PHONE_NAPKIN` and `MAYA_VOICEMAIL` need the `phone` tag that only `PHONE_CALL` has today.
- `scripts/lore.mjs` and the tape tests only know Chapter 1's 18 tapes.
- The clue `harlan_check` moves Harlan to NEW LEAD, where Chapter 1 may already have left him.
- The quiet way into the archive needs the lockpick roll, which does not exist in the game yet.

## Data bridge: what a story drop should look like

Everything is in `src/data/`, and is plain JavaScript data. `npm test` checks the parts marked "tested".

| File | Export | Shape |
| --- | --- | --- |
| `episodes.js` | `CHAPTERS` | `{ id, number, title, season, days: [first, last], weather, built }`. Days run 1 to 18 with no gaps (tested) |
| | `EPISODES` | `{ id, chapter, number, name, card, sub, boss, lead, weather, next }`. `lead` is a key of `LEADS` (tested) |
| `dialogue.js` | `VOICES` | `speaker: { name, color, pitch, gesture }`. The speaker keys used everywhere else |
| | scenes, e.g. `MERCER_BRIEFING` | `[{ who: 'mercer', text: '...' }]`, in speaking order |
| | `PROLOGUE` | `[{ shot, who, over, text }]`. `shot` is a key of `PROLOGUE_SHOTS` in `data/prologue.js`. `over: true` is Howard's voice over the picture |
| | `*_ASIDES` | `['...']`, one speaker |
| | `HOWARD`, `BARKS` | Thoughts by key, and guard shouts by voice and mood |
| `cassettes.js` | `TAPES`, `TAPE_ZERO` | `{ number, id, ledger, title, ribbon, level, hint, lines: [{ who, text }] }`. Generated: change the vault note, then `npm run lore` |
| `vhsTapes.js` | `FOOTAGE` | `id: { id, number, label, title, room, speaker, name, osd, seconds, lines: [{ at, text }], sounds, glitches, shots }`. `at` is in seconds. A new `room` needs a painter in code |
| `suspects.js` | `SUSPECTS` | `id: { name, who }` |
| | `CLUES` | `id: { suspect, to: 'active' or 'cleared' or 'lead', text }` |
| `notepad.js` | `LEADS`, `NOTES`, `PHONE_LOG` | Howard's pages, by id |
| `talks.js` | `TALKS` | `name: { who, hail, back, left, start, beats }`. A beat is `{ say: [text or { who, text }], replies: [{ text, to, keep, clues, gives, again }], next, then, keep, clues, gives }`. Every beat must be reachable (tested) |
| | `MEMORIES` | `flag: { who, carry }`. What somebody remembers. `carry` is how it reads in the notepad |
| | `GIFTS`, `CALLBACKS` | What he is handed, and `{ level, who, if, text }`: a line said in a later level if a memory is held |
| `voices.js` | `VOICE_PRESETS`, `CAST_VOICES` | Male and female presets, and which speaker uses which |
| `dialogueRegistry.js` | `DIALOGUE` | Built, not written: `{ lineId, speaker, gender, voicePreset, text, audio, scene }` |

**Rules for a drop**
- Rewording a line, title, clue or note is a text swap. No engine code changes.
- Thoughts, barks and asides: two sentences and 125 characters at most. Lines in the opening or a conversation: three sentences and 160.
  Howard's replies: two sentences and 90, so they fit the card (all tested).
- Line ids come from the script name, position and speaker (`mercer_briefing.03.mercer`), and name the recording:
  `audio/vo/mercer_briefing.03.mercer.ogg`. Conversation lines are `talk.<name>.<beat>.<n>`, replies `talk.<name>.<beat>.r<n>`. Add lines at the end of a scene. One in the middle renumbers the rest.
- Scenes that are also in the vault must match it word for word (tested), so send both. The opening and the Level 1 conversations are two of them.
- A new speaker needs entries in `VOICES` and `CAST_VOICES`. A new scene also needs its name in the list in `dialogueRegistry.js`.
- A new tape, clue or scene also has to be placed in a level.

**Files that moved in v0.6:**
`data/dialogue.js`, `data/voices.js`, `data/suspects.js` and `data/notepad.js` are now in `src/data/`. `data/footage.js` is now `src/data/vhsTapes.js`.
`src/data/loreData.js` is now `src/data/cassettes.js`.

## Architecture

| Path | What lives there |
| --- | --- |
| `vault/` | The lore, as an Obsidian vault. Open the folder in Obsidian for the graph |
| `data/` | `levels` (geometry, guards and gear per level), `map`, `depot`, `towyard`, `build` (helpers), `rituals` (wards, marks, color pools), `gear` (milestones, moves, keepsakes), `prologue` (cameras and marks for the opening), `foliage` (where things grow), `weather` (seasons, and where they show), weapons. Plain data. |
| `src/data/` | The story. See "Data bridge" |
| `story_drops/` | Story data waiting for its level. Never imported by the game |
| `src/game.js` | Modes (title, prologue, play, talk, paused, evolve, cutscene, footage, ending), what people remember (`keep`, `kept`, `give`), level changes, damage, `tick` and `render` |
| `src/levels/` | `level` (shared: guards, tapes, pickups, ink, lights), `coalStreet`, `depot`, `towyard`, `props`, `redHerrings` (lockers, A.V. closet, darkroom, Walt's corner) |
| `src/engine/` | `quality` (presets, tone curve), `graphics` (draws a frame, effects), `surface` (paints color, height, roughness, then brushes and normals), `textures` (materials, rim light), `signage` (canvas art, live displays), `settings`, `physics` (acceleration, friction, wall slide, step-up), `pipes` (climb state), `collision`, `player`, `input`, `interaction`, `daynight` |
| `src/world/` | `geometry` (rounded boxes, moldings, light shafts), `mist` (`MistField` and how it is drawn), `foliage` (grass, weeds, hemlock branches), `architecture` (trim kit), `symbols` (wards, stencils, hook boards, billboards), `environment` (lights, sky, fog), `weatherSystem` (seasons, icicles, eaves, slush, ruts, birds), `humanoid`, `guard`, `boss`, `people` (and `Rival`), `talk` (a conversation as a state machine), `suspects` (the board), `vehicles`, puzzles (`steampipe` is the new one), `perception`, `noise` |
| `src/weapons/` | `revolver`, `lamp`, `coachman`, `moves` (kick and hook): models shared by the viewmodel and the evolution cutscene |
| `src/audio/` | `synth` (every sound as sample math), `engine` (Web Audio, positional, muffling, reverb), `voiceSystem` (recorded line, else browser speech) |
| `src/ui/` | `coldOpen` (title snow and timing), `vhsPlayer` (the tube, the tape, the captions), `diningRoom` (what is on V-01), `menu`, `hud`, `phone`, `notepad`, `deck` (tape playback), `icons`, `evolution`, `cutscene` (scenes and the ending), `prologue` (the opening scene), `talk` (the reply card) |
| `tests/` | `talk` (the opening, conversation trees, the reply card, memory), `graphics` (presets, fallback, shader hooks, shapes, mist, grass), `campaign` (a bot plays every level through real input), `map-*` (one per level, so they run side by side), `movement` (physics and pipes), `progression` (tapes, trunk, pockets), `vault` (dossiers, links, tape text), `moves`, `town` (weather, pipe, phone, cast), `seasons` (weather, `W`, `U`, the bridge), `redherrings` (cold open, tape, scripts, suspect board, the three trails), `voice`, `world`, `systems`, `modules`, `build`, `harness` |

## Verification

- `npm test`: 198 of 198 pass. New with v0.8: every conversation can be reached and finished, lines and replies keep to their lengths, every line has a
  voice and a recording name, the vault matches word for word, answers are used up and goodbyes are not, walking away and coming back, nobody hands
  over the same thing twice, the bot talks to Luther, Devin and Maeve with real key presses, memory carried into Levels 2 and 3, the opening cannot be
  skipped the first time and can the second, and it adds no light and leaves the game as a plain start does.
- A test-order fault was fixed in the test helper, not in the game: a Bot now restarts the seeded dice once its level is built, because painted signs
  are kept between games and so a second level threw fewer dice than a first.
- v0.8 by eye in a Chromium browser, no console errors: all nine camera set-ups of the opening, Begin Investigation into the opening with `Space` doing
  nothing, and Luther's reply card.
- From v0.7: presets cost more in order and are remembered, a preset can change in the middle of a game without touching it, no
  light is added or dropped while playing, a failed effects chain still leaves a picture, fog matches with and without it, every three.js shader line
  the game rewrites still exists, rounded boxes are closed, mist parts and closes, grass stays out of doors, coats lag and catch up. The bot still
  finishes all three levels. The tests play on Low, and paint at 512 in `modules`.
- v0.7 by eye in a Chromium browser, no console errors: all three levels, all four seasons on Coal Street, Low against High in the same spot, eleven of the
  cast close up, the .357 cutscene, the barn, Gable's shop, and the preset in the menu.
- From Batch 2, still covered: the deep files and blueprints are in place and marked as proposals, and the waiting
  Chapter 2 data matches the vault, keeps to the line rules and reuses no id.
- From v0.6: each season in each level (what shows, and that no light is added), eave cover, gunshots in the
  blizzard, boots by season, knocks, drips and birdsong heard in the world, birds leaving and coming back, a preview following Howard between
  levels, `U` leaving his gear alone, and the eighteen days.
- `npm run build`: no errors or warnings. Three.js is 686 kB, effects included, and the game 590 kB (412 kB gzipped together, 404 before v0.8).
- v0.6 by eye in a Chromium browser, no console errors: all four seasons on Coal Street, three in the tow-yard and two at the depot, each bird up
  close, ruts, a survey nail, icicles, the .357 cutscene, `U`, `Space`, `Esc`, `W` and the season setting.
- From v0.5, still covered: the scrapbook and red herring notes, black to snow to title and the skip, the tape's
  picture, captions and sounds with nothing left running after `Space`, `Enter`, `Esc` or the end, all new scripts matching the vault, Devin's
  male voice preset, and suspects moving forward only. The bot walks to Devin, the drum and all three school trails, to NEW LEAD.
- From v0.4, still covered: every dossier with its IQ and ritual, 18 tapes (six per level) matching
  the vault word for word, each move locked at 5/6 and learned at 6/6, level select handing over earlier moves, doors
  and crates breaking, shove and disarm, the shotgun and its padlocks, the weathers, the steam pipe, the phone,
  Harlan leaving, every line in the registry, and a recorded file winning over browser speech. The bot still finishes
  all three levels without any of the new moves.
- Checked by eye in a Chromium browser with scripted input, no console errors: the new fronts, bus, annex, boiler
  room, hidden room, cruiser, escrow boxes and crib, the weather of all three levels, the phone card, kick, hook and
  shotgun in hand, all three unlock cutscenes and the tape shelves. The New Jersey call was run live: Howard and
  Alexandra were given different voices.
- v0.5 by eye in the same browser, no console errors: the title, Devin and the sign, the drum, lockers, A.V. closet, darkroom, boiler room, the
  suspect page, and stills from the whole tape. Playing, stopping (`Esc`, `Space`) and replaying (`B`) the tape used real key presses.
- Measured for v0.4, not repeated for v0.5: 9 to 10 ms per frame (game step, draw and GPU wait) in all three levels at 1280x960 on integrated AMD graphics,
  measured from each level's start point.

**Not yet checked:**
- The opening at full speed, by a person: its pace, and the voices over it. It was stepped through by script, 154 seconds of game time.
- Devin's and Maeve's reply cards on screen. Their conversations were run by the bot. Only Luther's was looked at.
- Whether the browser's speech keeps up with three-sentence lines. Each line waits up to five extra seconds for its voice to finish.
- v0.7 in motion, by a person: grass, mist, hems and scarves were checked in stills and by numbers. The test browser was in the background, which slows live frames
  down, so there is no live frame rate either.
- High on a real graphics card, and any preset above 1280x720.
- Loading: the first level now takes about a second longer, to paint the bigger surfaces.
- The new season sounds by ear: birdsong, steam knock, drips, slush and mud underfoot.
- Frame rate in the blizzard, which now draws up to 4,000 flakes (2,600 before).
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
- Firefox and Safari.

## Deploy

The repository is https://github.com/paulcarbonaro123-commits/coal-creek-noir, and it is public. **Settings > Pages > Source** is set to
**GitHub Actions**. A push to `main` tests, builds and deploys. v0.6 was the first, and all three levels loaded on the live site. Pull requests run the same checks without deploying.

## Known gaps

- No save. Tapes, gear and what people remember are lost on a page reload.
- Only Level 1 has conversations. Jess, Miles, Mercer and everyone in Levels 2 and 3 still talk in one go, and the phone call has no choices.
- Faces do not move when people talk. Hands and heads do.
- No recorded voices yet: `audio/vo/` is empty, so every line uses the browser's speech. Which voices exist depends
  on the player's system. This one has two male and one female, told apart by pitch and rate.
- Lines written before v0.4 (the arguments, Sal's barks, the Collector's letter) may run past two sentences.
- Keepsakes: three exist. More are meant for Chapters 2 and 3.
- Chapter 2 is a blueprint in the vault, and Chapter 3 an outline in `GAME_SPEC.md`. Neither is built.
- Keyboard and mouse only.

## Next milestones

1. **v0.9 Levels 2 and 3 in the same voice:** conversations for Jess and Miles (the two people most worth one), then Mercer. Saving the game, so
   that what people remember survives a reload.
2. **Things to do in town**, as the user asked for them, one at a time: one shop he can walk into and buy from, a health bar and stamina, an
   inventory, cooking in his motel room, and a fortune teller. None is started. Bars and counters are new things on screen, so read `CLAUDE.md` sections 2 and 3 before adding one.
3. **Playtest pass:** difficulty and movement tuning from real play, a sound mix by ear.
4. **Chapter 2, "Bad Odds & Burn Barrels":** three levels in the slush thaw, once the open questions are answered and the user says go.
