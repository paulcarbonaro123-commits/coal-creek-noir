# Assets needed

Written by the game from `scripts/assets/asset_manifest.gd`, and rewritten each time it runs from the editor. Edit the manifest, not this file.

Drop a file in under the exact name, let the editor import it, and press Play. Nothing in a scene or a script has to change. `[x]` means it was found.

**Budget (4 GB card).** Characters: 15k to 30k triangles, 1K or 2K textures. Props: under 10k, 1K. Meters, Y up. `.glb` is safest, `.gltf`, `.fbx` and `.tscn` also work.

## Characters: `godot_project/assets/models/characters/`

Rigged, facing +Z (the glTF default), feet at the origin. Any size: each one is scaled to the height in the vault. While a slot is empty, a flat silhouette stands in.

**From Mixamo:** pick an animation first (Idle), then download as FBX Binary, *With Skin*. A character downloaded with no animation picked stands in a T-pose. The other clips go in the next folder, *Without Skin*, *In Place* ticked.

- [x] `luther_gaines.fbx` : 62, 5'10". Navy transit coat, old badge, pressed trousers, cap
- [ ] `captain.glb` : Captain Lorraine Stokes, 58, 5'6". Navy uniform jacket, reading glasses, bad hip. Sits or stands at a desk. Talk clip
- [ ] `miles_novak.glb` : 26. Cardigan, tie, sleeves too long, a pencil behind one ear
- [ ] `jess_oconnell.glb` : 38. Leather jacket, holster, arms folded. Leans
- [ ] `devin_morales.glb` : 29, 5'11". Kitchen whites, red scarf, leather jacket. Leans on the wall
- [ ] `wes_trimble.glb` : 26, 5'9". White puffer jacket, canvas sneakers, fingerless gloves, phone held up
- [ ] `stan_wojcik.glb` : 71. Work coat, flat cap. Points when he talks
- [ ] `denny_rourke.glb` : 68. Beer distributor's jacket. Shrugs
- [ ] `lookout.glb` : 23. Hooded coat, cold hands. Idle, walk, stagger and down clips
- [ ] `enforcer.glb` : No age on record, fifties. 6'2", heavy. Maroon tuxedo jacket, black lapels, fedora, mustache, goat's head tattoo on the neck, bat. Idle, walk, run, tense, stagger and down clips
- [ ] `spotter.glb` : Early twenties, wiry. Maroon tuxedo jacket a size too big, fedora, brass whistle, goat's head tattoo. Idle, walk, run, tense, stagger and down clips
- [ ] `bruiser.glb` : 6'7", enormous. Maroon tuxedo jacket with the sleeves cut off, mustache, back brace, pipe wrench. The grunts' clips
- [ ] `foreman.glb` : Ambrose Tunn, sixties, 6'1". Good maroon tuxedo, fedora, waxed mustache, favors his right leg. Talk clip, and the grunts'
- [ ] `vera.glb` : 54. Green velvet dress, cardigan, reading glasses on a chain. Sits at a bar
- [ ] `dr_squip.glb` : Dr. Lionel Squip, 61, small and tidy. White coat, bow tie, very good shoes
- [ ] `miss_ansel.glb` : Miss Ansel, fifties, the librarian. Gray cardigan, reading glasses on a cord, pencil in her hair
- [ ] `barista.glb` : Twenties. Apron over a band shirt, tired
- [ ] `gamer.glb` : Theo, 16. Big hooded sweatshirt, headphones round his neck. Sits at a computer
- [ ] `teen.glb` : Sixteen or so. Winter coat, scarf, school bag
- [ ] `skater.glb` : Fourteen or so. Knit hat, puffer jacket, board under one arm
- [ ] `kid.glb` : Eleven or so. Coat a size too big, mittens on strings, an ice cream
- [ ] `pizza_sal.glb` : Sal Pugliese, sixties. White apron, rolled sleeves, flour to the elbow. Not Big Sal Vance
- [ ] `scooper.glb` : Twenties. Pink striped apron over a parka
- [ ] `foyer_usher.glb` : Fifties. Maroon-free usher's jacket in navy and gold, pillbox hat
- [ ] `madame_zora.glb` : Sixties. Shawl, rings, a cold
- [ ] `night_clerk.glb` : Dale, fifties. Red vest, name badge, a boating magazine
- [ ] `porch_neighbor.glb` : Seventies. Housecoat over a parka, broom
- [ ] `yardman.glb` : Sixties. Railroad jacket with the badge picked off, lantern
- [ ] `diner_regular.glb` : No age on record. Canvas work coat, wool cap. Sits or stands at a curb
- [ ] `union_smoker.glb` : No age on record. Donkey jacket, one hand up with a cigarette
- [ ] `bus_commuter.glb` : No age on record. Long parka, bag over a shoulder. Looks up the street
- [ ] `theater_sweeper.glb` : No age on record. Old usher's vest over a sweater, both hands on a broom
- [ ] `window_shopper.glb` : No age on record. Raincoat, hands behind the back, leaning in
- [ ] `rink_caretaker.glb` : No age on record. Coveralls, a very large ring of keys
- [ ] `hauler.glb` : No age on record, forties. Hi-vis over a fleece, work gloves. The grunts' clips
- [ ] `checker.glb` : No age on record, thirties. Thin parka, clipboard under one arm. The grunts' clips
- [ ] `camp_cook.glb` : No age on record. Two sweaters and an apron, ladle
- [ ] `camp_sawyer.glb` : No age on record. Red plaid, suspenders, a saw
- [ ] `camp_nana.glb` : Seventies. Long coat, knitted hat, sits very straight
- [ ] `camp_fisher.glb` : No age on record. Waxed jacket, stands at a rail
- [ ] `camp_ham.glb` : Sixties. Headphones round his neck, cardigan, bad back
- [ ] `tailgate_dealer.glb` : No age on record. Fur-collared coat, fingerless gloves
- [ ] `field_welder.glb` : No age on record. Leather apron, mask pushed up
- [ ] `hustler.glb` : No age on record. Long coat, quick hands. Seated or standing at a table
- [ ] `machinist.glb` : No age on record. Leather apron, rolled sleeves
- [ ] `rooftop_watcher.glb` : No age on record. Long usher's coat, scarf, gloves. Sits or stands by a brazier
- [ ] `dice_shooter.glb` : No age on record. Work jacket, watch cap, one hand always closed

## Animations: `godot_project/assets/models/animations/` (optional)

Clips inside a character file are used first, matched by these words anywhere in the name. A clip here is lent to every character with the same skeleton.

- [x] `Idle.fbx` : Standing, breathing. Looped
- [ ] `talk.glb` : Small hand gestures. Looped
- [ ] `walk.glb` : In place, no root motion. Looped
- [ ] `run.glb` : In place, no root motion. Looped
- [ ] `tense.glb` : Weight forward, one hand inside the coat. Looped
- [ ] `flinch.glb` : Ducks and stays down, about 1 s
- [ ] `stagger.glb` : Thrown back a step, about 1.5 s
- [ ] `down.glb` : Falls and stays down

## Props: `godot_project/assets/models/props/`

Origin on the ground, in the middle, unless it says otherwise. Collision stays as it is.

- [x] `street_lamp.gltf` : 5.4 m. Either an arm along +Z with the lantern at 5.1 m, or a post with it on top. Origin at the foot
- [x] `burn_barrel.gltf` : 0.9 m oil drum, open top, punched holes
- [x] `oil_drum_table.gltf` : 0.95 m drum with a round wooden top, 0.45 m radius
- [ ] `shot_cup.glb` : Brass or steel, upside down, 9 cm tall. Origin at the rim on the table
- [x] `machinist_bench.glb` : 2.4 m workbench with a lathe and a vise, 0.92 m top. Front along +Z
- [x] `dumpster.glb` : 1.9 x 1.3 x 2.6 m, open lid. Must be hollow
- [x] `transit_bus.glb` : Bus 17. 10 to 11 m bus along X, front toward +X, tires on the ground
- [x] `sedan.glb` : 4.8 m four-door, 1990s, weathered, along X, front toward +X
- [x] `sedan_b.glb` : Another one, a few years newer
- [x] `sedan_howard.glb` : Howard's dark 2009 sedan, along X, trunk toward -X
- [x] `payphone.glb` : 1.5 m pedestal or wall phone. Front along +Z
- [x] `bench.gltf` : 2.1 m bus stop bench along X, 0.45 m seat
- [x] `radio.glb` : Tabletop radio, 0.3 m wide, face along +Z
- [x] `tire.gltf` : 0.62 m tire lying flat
- [x] `crate.gltf` : Long wooden crate, 0.5 m tall, about 0.6 x 1.25 m. They get stacked in twos
- [x] `covered_car.gltf` : A car under a tarp, 4.4 m along X
- [x] `trash_bag.gltf` : A full black bag, 0.55 m
- [x] `lathe.glb` : Floor-standing industrial lathe, 1.9 m along X, front along +Z
- [x] `howard_arm.glb` : Two rigged first-person arms, coat sleeve and dark leather gloves, right hand closed on a revolver
- [x] `drill_press.gltf` : Bench drill, about 1 m tall. Front along +Z
- [x] `wall_lamp.gltf` : Caged wall lamp, 0.34 m tall, back flat against the wall, facing +Z. Origin in the middle
- [x] `trash_drum.gltf` : 0.86 m litter drum
- [x] `pine.glb` : 7 m hemlock or pine with snow
- [x] `cassette.glb` : Microcassette, 5 x 3.3 x 0.8 cm, modeled 3x size
- [ ] `brass_scrip.glb` : Brass coin with a center hole, 3 cm
- [x] `revolver_v1.glb` : Service .357, short barrel. Barrel along -Z, origin at the grip
- [ ] `revolver_v2.glb` : Coal-Town .357 Custom, long ribbed barrel, taped grip
- [ ] `revolver_v3.glb` : The V2 with a matte black suppressor screwed onto the muzzle, 17 cm long
- [x] `lamp_v1.gltf` : Pocket flashlight along -Z
- [ ] `lamp_v2.glb` : Same lamp, wide violet lens and an exposed ballast
- [ ] `howard_boot.glb` : Right black oxford and trouser cuff, toe along -Z
- [x] `brazier.glb` : Small iron fire basket on legs, 0.55 m
- [x] `bottle.gltf` : Empty pint bottle, 0.24 m, standing
- [x] `can.gltf` : Dented soup can, 0.11 m, standing
- [x] `cinderblock.glb` : 0.4 x 0.2 x 0.2 m, long side along X
- [ ] `loose_board.glb` : 1.1 m broken plank along X
- [x] `snowblower.glb` : A used snowblower, about 1 m tall. Not the red one: that is working for a living
- [ ] `carburetor.glb` : Small engine carburetor, 9 cm
- [x] `clipboard.gltf` : Aluminum clipboard with a transfer punch on a chain
- [ ] `grease_trap.glb` : Steel floor box, 0.9 x 0.4 x 0.6 m, without its lid
- [x] `broom.gltf` : Push broom, 1.4 m, standing
- [x] `book_set.gltf` : Twenty matching volumes, 0.55 m along X, spines along +Z
- [ ] `precinct_desk.glb` : Old oak kneehole desk, 1.55 m along X, 0.74 m tall, drawers along +Z
- [x] `doctor_desk.gltf` : Steel desk, 1.55 m along X, 0.61 m tall, drawers along +Z
- [x] `doctor_stool.gltf` : Stool, 0.62 m
- [x] `waiting_chair.gltf` : Plain wooden chair, 0.92 m, facing +Z
- [x] `microscope.gltf` : Brass microscope, 0.36 m
- [x] `pallet.glb` : Weathered shipping pallet, 0.8 x 0.15 x 1.2 m
- [x] `log_pile.glb` : Five cut trunks in a pile, 3.6 m along X
- [x] `firewood.glb` : Split firewood, stacked, 2.4 m along Z
- [x] `fallen_log.glb` : Mossy fallen trunk, 3.2 m along X
- [x] `shack.glb` : Lean-to of tin and scrap wood, 4.6 m
- [x] `tarp_pallets.glb` : Pallets under a dark tarp, 1.9 m
- [x] `tarp_box.glb` : Something square under a blue tarp, 1.25 m tall
- [x] `tent.glb` : Old canvas ridge tent, 2 m tall
- [x] `bogie.glb` : Railroad truck, two axles, 2.7 m along Z
- [x] `hatchet.gltf` : Hatchet, 0.29 m, head up
- [x] `oil_lamp.gltf` : Oil lamp with a wire handle, 0.34 m
- [x] `toolbox.gltf` : Green steel toolbox, 0.52 m along X
- [x] `jerrycan.gltf` : Green jerrycan, 0.47 m
- [x] `picnic_table.gltf` : Wooden picnic table, 0.76 m tall, long side along Z
- [x] `welding_cart.gltf` : Two gas bottles on a cart, 1.05 m
- [x] `generator.gltf` : Portable generator, 0.62 m tall
- [x] `radio_set.gltf` : Radio transceiver, 0.5 m along X, face along +Z
- [x] `stump.gltf` : Tree stump, 0.5 m tall
- [x] `rock_a.gltf` : Boulder, 0.9 m tall, 2 m long
- [x] `rock_b.gltf` : Flat rock, 0.6 m tall, 2.6 m long
- [ ] `bone_die.glb` : The brass die again, in bone with inked pips
- [ ] `brass_die.glb` : 4.4 cm brass die, pips drilled. Opposite faces add to seven, 1 along +Y, 2 along +Z, 3 along +X
- [ ] `dice_cup.glb` : Leather dice cup, 11 cm, open end up
- [ ] `speedloader.glb` : Six .357 rounds in a chamfered brass ring
- [ ] `uv_ballast.glb` : A wide violet lens and its ballast
- [ ] `copper_coil.glb` : A rewound copper coil on a bakelite core
- [ ] `breaching_sole.glb` : Boot sole with a steel shank, toe along -Z
- [ ] `grip_liners.glb` : Glove liners and a tin of resin
- [ ] `decoy_token.glb` : Weighted brass slug, 5 cm across
- [ ] `loupe.glb` : An usher's brass loupe on a cord
- [ ] `hamster.glb` : A golden hamster, 11 cm, facing +Z, feet at the origin. Idle and walk clips if it has them
- [ ] `gus_cage.glb` : Wire travel cage in a child's booster seat, 0.5 m wide, door toward +Z
- [ ] `gus_seeds.glb` : A twist of sunflower seeds, 9 cm
- [ ] `gus_apple.glb` : Three slices of apple on wax paper, 15 cm
- [ ] `coffee_trolley.glb` : Steel trolley, 0.96 m along X: a coffee urn on the left, a tray and a cash tin on the right, front along +Z
- [ ] `coffee_cup.glb` : Paper takeaway cup of black coffee with a cardboard sleeve, no lid, 10.5 cm, standing on its origin
- [ ] `coffee_flask.glb` : Dented steel vacuum flask with a cup for a lid, 27 cm, standing on its origin
- [x] `raven.glb` : A raven, standing, about 0.45 m, facing +Z
- [x] `whiskey_barrel.glb` : Oak barrel with steel hoops, 0.9 m, standing
- [x] `turntable.glb` : Record player, about 0.5 m, lid open, front along +Z
- [x] `safe.glb` : Old iron floor safe, 0.98 m, dial on the front, facing +Z
- [ ] `blackjack.glb` : Leather sap, 0.3 m, and a whistle. Hangs down from the grip
- [ ] `bat.glb` : Wooden bat, 0.8 m. Hangs down from the grip
- [ ] `wrench.glb` : Pipe wrench, 0.9 m. Hangs down from the grip
- [ ] `bottle_green.glb` : Full green bottle, 0.31 m, held by the neck
- [ ] `hubcap.glb` : Chrome hubcap with a key wired to it, 0.36 m, upright, facing +Z
- [ ] `county_history.glb` : Thick green cloth-bound book, 0.24 m, lying flat, spine toward -X
- [ ] `medkit.glb` : Olive canvas first-aid pouch with a red cross, 0.2 m
- [ ] `insoles.glb` : A pair of gel insoles, blue, 0.29 m, side by side
- [ ] `vest.glb` : Padded canvas vest on a hanger, 0.5 m
- [ ] `prybar.glb` : Steel prybar, 0.52 m along Z, claw toward -Z
- [ ] `bolt_cutters.glb` : Red-handled bolt cutters, 0.6 m along Z, jaws toward -Z
- [ ] `bypass_pick.glb` : Pistol-grip lock pick with a brass drum, 0.2 m, needle toward -Z
- [ ] `brick.glb` : Half of a red brick, 13 cm along X, broken at the +X end
- [ ] `cobble.glb` : One granite cobble with rounded edges, 12 cm, resting on its origin
- [ ] `stick.glb` : Broken broom handle, 0.72 m along X
- [x] `briar_pipe.glb` : Smoking pipe, 15 cm, bowl toward -Z

## Surfaces: `godot_project/assets/textures/<slot>/`

One folder a slot, 1K. Inside, any names that contain `Color` (or `albedo`, `diff`), `NormalGL` (or `nor_gl`), `Roughness`, `AmbientOcclusion`, `Metalness`, or a packed `arm`. An ambientCG or Poly Haven folder can also be dropped in under its own name if it starts with one of the words on the right. Use the OpenGL normal map, not DX.

- [x] `asphalt/` : The street. Also found as: asphalt, road
- [x] `concrete/` : Sidewalks, sills, cornices. Also found as: concrete, pavingstones, pavement
- [x] `dirt/` : The side road and the back lot. Also found as: ground, dirt, mud, gravel
- [x] `forest/` : The floor of the woods at the creek. Also found as: forest, leaves, groundleaves
- [x] `bark/` : Tree trunks, bridge stringers. Also found as: bark, treebark
- [x] `snow/` : Slush and last week's snow. Also found as: snow, ice
- [x] `brick_red/` : Liquor store, union hall, shoe store. Also found as: bricks, brick, red_brick
- [x] `brick_dark/` : Picture house, bakery, rink. Also found as: brick_dark, dark_brick, castle_brick
- [x] `stucco/` : The bank and the diner. Also found as: plaster, stucco, paintedplaster
- [x] `clapboard/` : The hardware store and the pharmacy. Also found as: woodsiding, clapboard
- [x] `shingle/` : Pitched roofs. Also found as: rooftiles, roofingtiles, shingle, roof
- [x] `wood/` : Boards, doors, crates, trim. Also found as: planks, wood, wood_planks
- [ ] `painted/` : Painted trim, window frames, poles, beams. Also found as: paintedwood, woodfine, wood_painted
- [x] `tile/` : The floor at Gable's. Also found as: tiles, tile, marble
- [ ] `metal/` : Catwalk, lamp posts, drums. Also found as: metal, metalplates, steel
- [x] `rust/` : The barrel, the dumpster, the hoppers. Also found as: rust, rusted, corrugatedsteel
- [ ] `copper/` : The steam pipe. Also found as: copper, verdigris
- [x] `plaster/` : Walls indoors and in the cellar. Also found as: wallpaper, damaged_plaster
- [ ] `gunsteel/` : Barrels, blades and machined parts, up close. Also found as: gunsteel, brushed_steel
- [ ] `walnut/` : Grips and handles, up close. Also found as: walnut
- [ ] `grime/` : What a winter leaves on paint, chrome and window glass. Only its bumps and shine are used. Also found as: grime, smudge

## Sky: `godot_project/assets/hdr/`

- [x] any one `.hdr` or `.exr`, 2K, night or overcast dusk. The first by name is used: `preller_drive_2k.hdr`

## Sounds: `godot_project/assets/audio/` (optional)

Each has a synthesized stand-in. `.ogg` or `.wav`, mono, by these names:

`step_asphalt`, `step_concrete`, `step_dirt`, `step_snow`, `step_tile`, `step_metal`, `step_wood`, `rubber_thump`, `cloth_tear`, `fire`, `radiator`, `neon`, `hiss`, `wind`, `tape_hum`, `drip`, `knock`, `coin`, `cup`, `cassette`, `learn`, `kick`, `splinter`, `land`, `shot`, `dry_fire`, `lock_break`, `clang`, `lathe`, `paper`, `wire_creak`, `wood_clatter`, `glass_clink`, `tin`, `dice_shake`, `dice_wood`, `shot_silenced`, `phone_ring`, `phone_buzz`, `sleet`, `creek`, `weld`, `door_rattle`, `door_clunk`, `crunch`, `squeak`, `steam_puff`, `pour`, `grip`, `bone_thud`, `sinking`, `heartbeat`, `match`, `stone_crack`, `stone_fall`, `stone_grind`, `door_double`, `glass_break`, `whistle`, `evolve_jingle`, `laser_sweep`, `coo`, `flutter`, `page`, `muzak_diner`, `muzak_pizza`, `muzak_cone`, `muzak_byte`, `muzak_zora`, `muzak_gas`, `muzak_sealed`, `dial_tick`, `tumbler`, `slit`, `needle`, `record_cellar`, `record_tram`, `record_snow`, `record_stools`, `jingle_wmcp`, `jingle_savings`, `jingle_weather`, `muzak_rexall`, `muzak_liquor`, `muzak_hall`, `muzak_doctor`

## Recordings: `godot_project/assets/audio/foley/` and `vo/`

Groans, punches, ravens, songbirds and food are real, CC0 and in git. A name ending in a number is one take of several. `npm run godot:foley` fetches and cuts them again. To swap one for a better take, keep the name.

- [x] `foley/`: 64 of 64 there

- `vo/` is every spoken line, made on each computer by `npm run godot:voices` and never in git. A human recording under the same name takes its place.
