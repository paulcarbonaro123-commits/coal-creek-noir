class_name AssetManifest
extends RefCounted
## Every slot a dropped-in asset can fill, in one place. ASSETS_NEEDED.md is written from this.

const MODELS: String = "res://assets/models/"
const CHARACTERS: String = MODELS + "characters/"
const ANIMATIONS: String = MODELS + "animations/"
const PROPS: String = MODELS + "props/"
const TEXTURES: String = "res://assets/textures/"
const HDR: String = "res://assets/hdr/"
const AUDIO: String = "res://assets/audio/"
const MODEL_ENDINGS: Array[String] = [".glb", ".gltf", ".fbx", ".tscn"]

## Ids match LoreDB where the vault has a dossier. `brief` is from the dossier's Wardrobe.
const CHARACTER_SLOTS: Dictionary[String, String] = {
	"luther_gaines": "62, 5'10\". Navy transit coat, old badge, pressed trousers, cap",
	"captain": "Captain Lorraine Stokes, 58, 5'6\". Navy uniform jacket, reading glasses, bad hip. Sits or stands at a desk. Talk clip",
	"miles_novak": "26. Cardigan, tie, sleeves too long, a pencil behind one ear",
	"jess_oconnell": "38. Leather jacket, holster, arms folded. Leans",
	"devin_morales": "29, 5'11\". Kitchen whites, red scarf, leather jacket. Leans on the wall",
	"wes_trimble": "26, 5'9\". White puffer jacket, canvas sneakers, fingerless gloves, phone held up",
	"stan_wojcik": "71. Work coat, flat cap. Points when he talks",
	"denny_rourke": "68. Beer distributor's jacket. Shrugs",
	"lookout": "23. Hooded coat, cold hands. Idle, walk, stagger and down clips",
	"enforcer": "No age on record, fifties. 6'2\", heavy. Maroon tuxedo jacket, black lapels, fedora, mustache, goat's head tattoo on the neck, bat. Idle, walk, run, tense, stagger and down clips",
	"spotter": "Early twenties, wiry. Maroon tuxedo jacket a size too big, fedora, brass whistle, goat's head tattoo. Idle, walk, run, tense, stagger and down clips",
	"bruiser": "6'7\", enormous. Maroon tuxedo jacket with the sleeves cut off, mustache, back brace, pipe wrench. The grunts' clips",
	"foreman": "Ambrose Tunn, sixties, 6'1\". Good maroon tuxedo, fedora, waxed mustache, favors his right leg. Talk clip, and the grunts'",
	"vera": "54. Green velvet dress, cardigan, reading glasses on a chain. Sits at a bar",
	"dr_squip": "Dr. Lionel Squip, 61, small and tidy. White coat, bow tie, very good shoes",
	"miss_ansel": "Miss Ansel, fifties, the librarian. Gray cardigan, reading glasses on a cord, pencil in her hair",
	"barista": "Twenties. Apron over a band shirt, tired",
	"gamer": "Theo, 16. Big hooded sweatshirt, headphones round his neck. Sits at a computer",
	"teen": "Sixteen or so. Winter coat, scarf, school bag",
	"skater": "Fourteen or so. Knit hat, puffer jacket, board under one arm",
	"kid": "Eleven or so. Coat a size too big, mittens on strings, an ice cream",
	"pizza_sal": "Sal Pugliese, sixties. White apron, rolled sleeves, flour to the elbow. Not Big Sal Vance",
	"scooper": "Twenties. Pink striped apron over a parka",
	"foyer_usher": "Fifties. Maroon-free usher's jacket in navy and gold, pillbox hat",
	"madame_zora": "Sixties. Shawl, rings, a cold",
	"diner_regular": "No age on record. Canvas work coat, wool cap. Sits or stands at a curb",
	"union_smoker": "No age on record. Donkey jacket, one hand up with a cigarette",
	"bus_commuter": "No age on record. Long parka, bag over a shoulder. Looks up the street",
	"theater_sweeper": "No age on record. Old usher's vest over a sweater, both hands on a broom",
	"window_shopper": "No age on record. Raincoat, hands behind the back, leaning in",
	"rink_caretaker": "No age on record. Coveralls, a very large ring of keys",
	"hauler": "No age on record, forties. Hi-vis over a fleece, work gloves. The grunts' clips",
	"checker": "No age on record, thirties. Thin parka, clipboard under one arm. The grunts' clips",
	"camp_cook": "No age on record. Two sweaters and an apron, ladle",
	"camp_sawyer": "No age on record. Red plaid, suspenders, a saw",
	"camp_nana": "Seventies. Long coat, knitted hat, sits very straight",
	"camp_fisher": "No age on record. Waxed jacket, stands at a rail",
	"camp_ham": "Sixties. Headphones round his neck, cardigan, bad back",
	"tailgate_dealer": "No age on record. Fur-collared coat, fingerless gloves",
	"field_welder": "No age on record. Leather apron, mask pushed up",
	"hustler": "No age on record. Long coat, quick hands. Seated or standing at a table",
	"machinist": "No age on record. Leather apron, rolled sleeves",
	"rooftop_watcher": "No age on record. Long usher's coat, scarf, gloves. Sits or stands by a brazier",
	"dice_shooter": "No age on record. Work jacket, watch cap, one hand always closed",
}
const ANIMATION_SLOTS: Dictionary[String, String] = {
	"idle": "Standing, breathing. Looped",
	"talk": "Small hand gestures. Looped",
	"walk": "In place, no root motion. Looped",
	"run": "In place, no root motion. Looped",
	"tense": "Weight forward, one hand inside the coat. Looped",
	"flinch": "Ducks and stays down, about 1 s",
	"stagger": "Thrown back a step, about 1.5 s",
	"down": "Falls and stays down",
}
const PROP_SLOTS: Dictionary[String, String] = {
	"street_lamp": "5.4 m. Either an arm along +Z with the lantern at 5.1 m, or a post with it on top. Origin at the foot",
	"burn_barrel": "0.9 m oil drum, open top, punched holes",
	"oil_drum_table": "0.95 m drum with a round wooden top, 0.45 m radius",
	"shot_cup": "Brass or steel, upside down, 9 cm tall. Origin at the rim on the table",
	"machinist_bench": "2.4 m workbench with a lathe and a vise, 0.92 m top. Front along +Z",
	"dumpster": "1.9 x 1.3 x 2.6 m, open lid. Must be hollow",
	"transit_bus": "Bus 17. 10 to 11 m bus along X, front toward +X, tires on the ground",
	"sedan": "4.8 m four-door, 1990s, weathered, along X, front toward +X",
	"sedan_b": "Another one, a few years newer",
	"sedan_howard": "Howard's dark 2009 sedan, along X, trunk toward -X",
	"payphone": "1.5 m pedestal or wall phone. Front along +Z",
	"bench": "2.1 m bus stop bench along X, 0.45 m seat",
	"radio": "Tabletop radio, 0.3 m wide, face along +Z",
	"tire": "0.62 m tire lying flat",
	"crate": "Long wooden crate, 0.5 m tall, about 0.6 x 1.25 m. They get stacked in twos",
	"covered_car": "A car under a tarp, 4.4 m along X",
	"trash_bag": "A full black bag, 0.55 m",
	"lathe": "Floor-standing industrial lathe, 1.9 m along X, front along +Z",
	"howard_arm": "Two rigged first-person arms, coat sleeve and dark leather gloves, right hand closed on a revolver",
	"drill_press": "Bench drill, about 1 m tall. Front along +Z",
	"wall_lamp": "Caged wall lamp, 0.34 m tall, back flat against the wall, facing +Z. Origin in the middle",
	"trash_drum": "0.86 m litter drum",
	"pine": "7 m hemlock or pine with snow",
	"cassette": "Microcassette, 5 x 3.3 x 0.8 cm, modeled 3x size",
	"brass_scrip": "Brass coin with a center hole, 3 cm",
	"revolver_v1": "Service .357, short barrel. Barrel along -Z, origin at the grip",
	"revolver_v2": "Coal-Town .357 Custom, long ribbed barrel, taped grip",
	"revolver_v3": "The V2 with a matte black suppressor screwed onto the muzzle, 17 cm long",
	"lamp_v1": "Pocket flashlight along -Z",
	"lamp_v2": "Same lamp, wide violet lens and an exposed ballast",
	"howard_boot": "Right black oxford and trouser cuff, toe along -Z",
	"brazier": "Small iron fire basket on legs, 0.55 m",
	"bottle": "Empty pint bottle, 0.24 m, standing",
	"can": "Dented soup can, 0.11 m, standing",
	"cinderblock": "0.4 x 0.2 x 0.2 m, long side along X",
	"loose_board": "1.1 m broken plank along X",
	"snowblower": "A used snowblower, about 1 m tall. Not the red one: that is working for a living",
	"carburetor": "Small engine carburetor, 9 cm",
	"clipboard": "Aluminum clipboard with a transfer punch on a chain",
	"grease_trap": "Steel floor box, 0.9 x 0.4 x 0.6 m, without its lid",
	"broom": "Push broom, 1.4 m, standing",
	"book_set": "Twenty matching volumes, 0.55 m along X, spines along +Z",
	"doctor_desk": "Steel desk, 1.55 m along X, 0.61 m tall, drawers along +Z",
	"doctor_stool": "Stool, 0.62 m",
	"waiting_chair": "Plain wooden chair, 0.92 m, facing +Z",
	"microscope": "Brass microscope, 0.36 m",
	"pallet": "Weathered shipping pallet, 0.8 x 0.15 x 1.2 m",
	"log_pile": "Five cut trunks in a pile, 3.6 m along X",
	"firewood": "Split firewood, stacked, 2.4 m along Z",
	"fallen_log": "Mossy fallen trunk, 3.2 m along X",
	"shack": "Lean-to of tin and scrap wood, 4.6 m",
	"tarp_pallets": "Pallets under a dark tarp, 1.9 m",
	"tarp_box": "Something square under a blue tarp, 1.25 m tall",
	"tent": "Old canvas ridge tent, 2 m tall",
	"bogie": "Railroad truck, two axles, 2.7 m along Z",
	"hatchet": "Hatchet, 0.29 m, head up",
	"oil_lamp": "Oil lamp with a wire handle, 0.34 m",
	"toolbox": "Green steel toolbox, 0.52 m along X",
	"jerrycan": "Green jerrycan, 0.47 m",
	"picnic_table": "Wooden picnic table, 0.76 m tall, long side along Z",
	"welding_cart": "Two gas bottles on a cart, 1.05 m",
	"generator": "Portable generator, 0.62 m tall",
	"radio_set": "Radio transceiver, 0.5 m along X, face along +Z",
	"stump": "Tree stump, 0.5 m tall",
	"rock_a": "Boulder, 0.9 m tall, 2 m long",
	"rock_b": "Flat rock, 0.6 m tall, 2.6 m long",
	"bone_die": "The brass die again, in bone with inked pips",
	"brass_die": "4.4 cm brass die, pips drilled. Opposite faces add to seven, 1 along +Y, 2 along +Z, 3 along +X",
	"dice_cup": "Leather dice cup, 11 cm, open end up",
	"speedloader": "Six .357 rounds in a chamfered brass ring",
	"uv_ballast": "A wide violet lens and its ballast",
	"copper_coil": "A rewound copper coil on a bakelite core",
	"breaching_sole": "Boot sole with a steel shank, toe along -Z",
	"grip_liners": "Glove liners and a tin of resin",
	"decoy_token": "Weighted brass slug, 5 cm across",
	"loupe": "An usher's brass loupe on a cord",
	"hamster": "A golden hamster, 11 cm, facing +Z, feet at the origin. Idle and walk clips if it has them",
	"gus_cage": "Wire travel cage in a child's booster seat, 0.5 m wide, door toward +Z",
	"gus_seeds": "A twist of sunflower seeds, 9 cm",
	"gus_apple": "Three slices of apple on wax paper, 15 cm",
	"coffee_trolley": "Steel trolley, 0.96 m along X: a coffee urn on the left, a tray and a cash tin on the right, front along +Z",
	"raven": "A raven, standing, about 0.45 m, facing +Z",
	"whiskey_barrel": "Oak barrel with steel hoops, 0.9 m, standing",
	"turntable": "Record player, about 0.5 m, lid open, front along +Z",
	"safe": "Old iron floor safe, 0.98 m, dial on the front, facing +Z",
	"blackjack": "Leather sap, 0.3 m, and a whistle. Hangs down from the grip",
	"bat": "Wooden bat, 0.8 m. Hangs down from the grip",
	"wrench": "Pipe wrench, 0.9 m. Hangs down from the grip",
	"bottle_green": "Full green bottle, 0.31 m, held by the neck",
	"county_history": "Thick green cloth-bound book, 0.24 m, lying flat, spine toward -X",
	"medkit": "Olive canvas first-aid pouch with a red cross, 0.2 m",
	"insoles": "A pair of gel insoles, blue, 0.29 m, side by side",
	"vest": "Padded canvas vest on a hanger, 0.5 m",
	"prybar": "Steel prybar, 0.52 m along Z, claw toward -Z",
	"bolt_cutters": "Red-handled bolt cutters, 0.6 m along Z, jaws toward -Z",
	"bypass_pick": "Pistol-grip lock pick with a brass drum, 0.2 m, needle toward -Z",
	"brick": "One red brick, 21 cm along X",
	"stick": "Broken broom handle, 0.72 m along X",
	"briar_pipe": "Smoking pipe, 15 cm, bowl toward -Z",
}


## A model that came in at its own size and angle, by file name. The file is left as it is: this is what it takes to stand it in its slot.
## `drop` leaves out the parts whose material has that word in its name. `paint` gives a named material [color, metallic, roughness], and a color with some alpha makes it glass. `turn` comes next, then `long` (its size in meters along
## the one axis that isn't zero) or `box` (all three, for something that has to fit a hole), then either `rest` (middle of it over the origin, lowest point on the ground) or `origin` (the spot that goes to the origin).
## `melt` makes it one mesh, for something in many pieces or many copies.
const FITS: Dictionary[String, Dictionary] = {
	"revolver_v1.glb": {"turn": Vector3.ZERO, "origin": Vector3(0, -0.012, 0.1)},
	"transit_bus.glb": {"turn": Vector3.ZERO, "rest": true},
	"sedan_howard.glb": {"turn": Vector3(0, -PI * 0.5, 0), "long": Vector3(5.08, 0, 0), "rest": true, "melt": true, "paint": {"Plane1__0": [Color("1a2230"), 0.45, 0.24], "Piece110011Mtl": [Color("1a2230"), 0.4, 0.3], "Plane0101Mtl": [Color(0.03, 0.035, 0.04, 0.38), 0.0, 0.08]}},
	"sedan.glb": {"turn": Vector3(0, PI * 0.5, 0), "long": Vector3(4.79, 0, 0), "rest": true, "melt": true},
	"sedan_b.glb": {"turn": Vector3.ZERO, "long": Vector3(4.8, 0, 0), "rest": true, "melt": true, "drop": "Concrete", "paint": {"SEDAN": [Color("94524a"), 0.25, 0.34]}},
	"dumpster.glb": {"turn": Vector3(0, PI * 0.5, 0), "box": Vector3(1.75, 1.36, 2.6), "rest": true, "melt": true},
	"payphone.glb": {"turn": Vector3(0, -PI * 0.5, 0), "long": Vector3(0, 1.74, 0), "rest": true},
	"machinist_bench.glb": {"turn": Vector3(0, -PI * 0.5, 0), "long": Vector3(1.85, 0, 0), "rest": true, "melt": true},
	"lathe.glb": {"turn": Vector3.ZERO, "long": Vector3(1.9, 0, 0), "rest": true, "melt": true},
	"pine.glb": {"turn": Vector3.ZERO, "long": Vector3(0, 7.0, 0), "rest": true, "melt": true},
	"brazier.glb": {"turn": Vector3.ZERO, "long": Vector3(0, 0.55, 0), "rest": true},
	"snowblower.glb": {"turn": Vector3.ZERO, "long": Vector3(0, 1.0, 0), "rest": true},
	"cassette.glb": {"turn": Vector3(-PI * 0.5, 0, 0), "long": Vector3(0.15, 0, 0), "rest": true, "melt": true},
	"radio.glb": {"turn": Vector3(0, -PI * 0.5, 0), "long": Vector3(0.34, 0, 0), "rest": true},
	"pallet.glb": {"turn": Vector3.ZERO, "long": Vector3(0, 0, 1.2), "rest": true},
	"log_pile.glb": {"turn": Vector3.ZERO, "long": Vector3(3.6, 0, 0), "rest": true},
	"firewood.glb": {"turn": Vector3.ZERO, "long": Vector3(0, 0, 2.4), "rest": true},
	"fallen_log.glb": {"turn": Vector3.ZERO, "long": Vector3(3.2, 0, 0), "rest": true},
	"shack.glb": {"turn": Vector3.ZERO, "long": Vector3(4.6, 0, 0), "rest": true, "melt": true},
	"tarp_pallets.glb": {"turn": Vector3.ZERO, "long": Vector3(1.9, 0, 0), "rest": true},
	"tarp_box.glb": {"turn": Vector3.ZERO, "long": Vector3(0, 1.25, 0), "rest": true, "paint": {"WorldGridMaterial": [Color("234a78"), 0.0, 0.5]}},
	"tent.glb": {"turn": Vector3.ZERO, "long": Vector3(0, 2.0, 0), "rest": true, "paint": {"tripo_material_354fa6c0-039c-4743-8c4e-4aa02e374278": [Color("a39c8a"), 0.0, 0.9]}},
	"bogie.glb": {"turn": Vector3.ZERO, "long": Vector3(0, 0, 2.7), "rest": true, "paint": {"None": [Color("6d5a50"), 0.3, 0.8]}},
	"waiting_chair.gltf": {"turn": Vector3.ZERO, "rest": true, "paint": {"painted_wooden_chair_01": [Color("7a6a52"), 0.0, 0.7]}},
	"raven.glb": {"turn": Vector3.ZERO, "long": Vector3(0, 0.46, 0), "rest": true, "melt": true},
	"whiskey_barrel.glb": {"turn": Vector3.ZERO, "long": Vector3(0, 0.9, 0), "rest": true, "melt": true},
	"turntable.glb": {"turn": Vector3.ZERO, "long": Vector3(0, 0.95, 0), "rest": true, "melt": true},
	"safe.glb": {"turn": Vector3.ZERO, "long": Vector3(0, 0.98, 0), "rest": true, "melt": true},
	"briar_pipe.glb": {"turn": Vector3(0, -PI * 0.5, 0), "long": Vector3(0, 0, 0.15), "rest": true},
	"cinderblock.glb": {"turn": Vector3.ZERO, "long": Vector3(0.4, 0, 0), "rest": true},
}

static var _listed: Dictionary[String, PackedStringArray] = {}


static func files_in(folder: String) -> PackedStringArray:
	return ResourceLoader.list_directory(folder) if DirAccess.dir_exists_absolute(folder) else PackedStringArray()


## The first file that fills a slot, or "" while it is empty. Idle.fbx fills `idle`: an exported build cares about capitals, so the real name is returned.
static func find_model(folder: String, slot: String) -> String:
	if not _listed.has(folder):
		_listed[folder] = files_in(folder)
	for ending: String in MODEL_ENDINGS:
		for file: String in _listed[folder]:
			if file.to_lower() == slot + ending:
				return folder + file
	return ""
