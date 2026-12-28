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
	"devin_morales": "29, 5'11\". Kitchen whites, red scarf, leather jacket. Leans on the wall",
	"wes_trimble": "26, 5'9\". White puffer jacket, canvas sneakers, fingerless gloves, phone held up",
	"stan_wojcik": "71. Work coat, flat cap. Points when he talks",
	"denny_rourke": "68. Beer distributor's jacket. Shrugs",
	"lookout": "23. Hooded coat, cold hands. Idle, walk, stagger and down clips",
	"hustler": "No age on record. Long coat, quick hands. Seated or standing at a table",
	"machinist": "No age on record. Leather apron, rolled sleeves",
}
const ANIMATION_SLOTS: Dictionary[String, String] = {
	"idle": "Standing, breathing. Looped",
	"talk": "Small hand gestures. Looped",
	"walk": "In place, no root motion. Looped",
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
	"bus": "Bus 17. 9.8 m school-type bus along X",
	"sedan": "4.5 m four-door, 2000s, along X",
	"sedan_howard": "Howard's dark 2009 sedan, along X, trunk toward -X",
	"payphone": "1.5 m pedestal or wall phone. Front along +Z",
	"bench": "2.1 m bus stop bench along X, 0.45 m seat",
	"tire": "0.62 m tire lying flat",
	"crate": "Long wooden crate, 0.5 m tall, about 0.6 x 1.25 m. They get stacked in twos",
	"covered_car": "A car under a tarp, 4.4 m along X",
	"trash_bag": "A full black bag, 0.55 m",
	"drill_press": "Bench drill, about 1 m tall. Front along +Z",
	"wall_lamp": "Caged wall lamp, 0.34 m tall, back flat against the wall, facing +Z. Origin in the middle",
	"trash_drum": "0.86 m litter drum",
	"pine": "7 m hemlock or pine with snow",
	"cassette": "Microcassette, 5 x 3.3 x 0.8 cm, modeled 3x size",
	"brass_scrip": "Brass coin with a center hole, 3 cm",
	"revolver_v1": "Service .357, short barrel. Barrel along -Z, origin at the grip",
	"revolver_v2": "Coal-Town .357 Custom, long ribbed barrel, taped grip",
	"revolver_v3": "Ported Subsonic .357, the same gun with a fat ported shroud",
	"lamp_v1": "Pocket flashlight along -Z",
	"lamp_v2": "Same lamp, wide violet lens and an exposed ballast",
	"howard_boot": "Right black oxford and trouser cuff, toe along -Z",
}


static func files_in(folder: String) -> PackedStringArray:
	return ResourceLoader.list_directory(folder) if DirAccess.dir_exists_absolute(folder) else PackedStringArray()


## The first file that fills a slot, or "" while it is empty.
static func find_model(folder: String, slot: String) -> String:
	for ending: String in MODEL_ENDINGS:
		var path: String = folder + slot + ending
		if ResourceLoader.exists(path):
			return path
	return ""
