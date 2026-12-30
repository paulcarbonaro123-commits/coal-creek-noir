class_name MachinistBench
extends Node3D
## Down the steps behind the picture house. Company scrip goes in one side and a better argument comes out of the other.

## Only the welder does these. The rest can be had at either bench.
const CAMP: String = "new_marrow_creek"
const DOCTOR: String = "doctor"
const TABS: Array[String] = ["SIDEARM", "OPTICS", "FIELD RIG", "POCKET", "TOOLS"]
## The same tray, with other things on it.
const DOCTORS_TABS: Array[String] = ["DRESSINGS", "FOOTWEAR", "UNDER THE COAT"]
## Upgrades and mods only: Howard brings the gun and the lamp himself. `needs` is what he must have, and at what version, before it can be fitted.
## `card` plays an evolution. The rest are fitted while he waits. Prices are tuning, not story.
const OFFERS: Array[Dictionary] = [
	{"tab": 0, "gear": "revolver", "to": 2, "price": 30, "needs": ["revolver", 1], "card": "revolver_v2", "says": "machinist_revolver", "model": "revolver_v2",
		"name": "V2 Heavy Lockbreaker Barrel", "does": "Breaks hardened padlocks.", "wants": ""},
	{"tab": 0, "gear": "revolver", "to": 3, "price": 45, "needs": ["revolver", 2], "card": "revolver_v3", "says": "machinist_revolver", "model": "revolver_v3",
		"name": "V3 Threaded Suppressor", "does": "Screws onto the muzzle. A shot nobody on the street looks up for.", "wants": "Threads onto the V2 barrel"},
	{"tab": 0, "gear": "speedloader", "to": 1, "price": 15, "needs": ["revolver", 1], "says": "machinist_fit", "model": "speedloader",
		"name": "Chamfered Speedloader", "does": "Six at once. Reloads in under a second.", "wants": ""},
	{"tab": 1, "gear": "uv_ballast", "to": 1, "price": 20, "needs": ["lamp", 2], "says": "machinist_lamp", "model": "uv_ballast",
		"name": "Wide-Beam UV Ballast", "does": "Hidden ink shows from the corner of the light.", "wants": "Needs the arc lamp"},
	{"tab": 1, "gear": "arc_flash", "to": 1, "price": 20, "needs": ["lamp", 2], "card": "arc_flash", "says": "machinist_lamp", "model": "lamp_v2",
		"name": "Arc-Flash Capacitor", "does": "Right mouse: blows out lamps, blinds whoever is looking.", "wants": "Needs the arc lamp"},
	{"tab": 1, "gear": "copper_coil", "to": 1, "price": 20, "needs": ["arc_flash", 1], "says": "machinist_fit", "model": "copper_coil",
		"name": "Rewound Copper Coil", "does": "The flash is ready again in about a second.", "wants": "Needs the capacitor"},
	{"tab": 2, "gear": "breaching_sole", "to": 1, "price": 25, "needs": ["move", "kick"], "says": "machinist_fit", "model": "breaching_sole",
		"name": "Steel-Shank Breaching Soles", "does": "The boot sends people and crates further.", "wants": "Needs the kick: six tapes"},
	{"tab": 2, "gear": "grip_liners", "to": 1, "price": 20, "needs": ["gloves"], "says": "machinist_fit", "model": "grip_liners",
		"name": "Resin-Treated Grip Liners", "does": "Climbs faster, tires slower, and lands like somebody else.", "wants": "Needs the gloves: three tapes"},
	{"tab": 3, "gear": "decoy", "to": 1, "price": 10, "needs": ["revolver", 1], "says": "machinist_decoy", "model": "decoy_token",
		"name": "Weighted Brass Decoy Tokens", "does": "G throws one. Whoever is on watch goes to look. Three to a set.", "wants": ""},
	{"tab": 0, "at": CAMP, "gear": "lock_slug", "to": 1, "price": 18, "needs": ["revolver", 1], "says": "welder_fit", "model": "lock_slug",
		"name": "Hollow-Point Lock-Slug", "does": "Breaks hardened padlocks, whatever barrel it comes out of.", "wants": ""},
	{"tab": 1, "at": CAMP, "gear": "battery_heater", "to": 1, "price": 22, "needs": ["arc_flash", 1], "says": "welder_fit", "model": "battery_heater",
		"name": "Sub-Zero Battery Heater", "does": "The lamp holds one more flash, and whoever sees it sees it for longer.", "wants": "Needs the capacitor"},
	{"tab": 2, "at": CAMP, "gear": "hook_cuff", "to": 1, "price": 20, "needs": ["move", "hook"], "says": "welder_fit", "model": "hook_cuff",
		"name": "Reinforced Collar-Hook Cuff", "does": "The hook reaches further, and they sit for longer.", "wants": "Needs the collar-hook: six tapes out here"},
	{"tab": 4, "gear": "prybar", "to": 1, "price": 16, "needs": ["revolver", 1], "says": "machinist_tool", "model": "prybar",
		"name": "Tempered Crowbar", "does": "Boarded doors, crate lids, storm grates.", "wants": ""},
	{"tab": 4, "gear": "bolt_cutters", "to": 1, "price": 22, "needs": ["revolver", 1], "says": "machinist_tool", "model": "bolt_cutters",
		"name": "Heavy Insulated Bolt-Cutters", "does": "Chains and padlocks, without spending a round.", "wants": ""},
	{"tab": 4, "gear": "bypass_pick", "to": 1, "price": 26, "needs": ["revolver", 1], "says": "machinist_tool", "model": "bypass_pick",
		"name": "Precision Rotary Lockpick", "does": "Turns a deadbolt, and nobody hears it.", "wants": ""},
	{"tab": 0, "at": DOCTOR, "gear": "medkit", "to": 2, "price": 8, "needs": ["revolver", 1], "says": "squip_medkit", "model": "medkit",
		"name": "Field First-Aid Packet", "does": "H: two bars back in a second and a half, and the vest patched. He can carry two.", "wants": ""},
	{"tab": 1, "at": DOCTOR, "gear": "insoles", "to": 1, "price": 35, "needs": ["revolver", 1], "says": "squip_insoles", "model": "insoles",
		"name": "Dr. Squip's Miracle Gel Insoles", "does": "Clinically cushioned for detectives who leave buildings the wrong way. No fall hurts him any more.", "wants": ""},
	{"tab": 2, "at": DOCTOR, "gear": "vest", "to": 1, "price": 30, "needs": ["revolver", 1], "says": "squip_vest", "model": "vest",
		"name": "Stitched Kevlar Under-Vest", "does": "A fourth bar, that goes before the other three. No help with the ground.", "wants": ""},
]

## Which place it is in, and whose voice comes out from behind it.
@export var place: String = "marrow_creek"
@export var who: String = "machinist"

var panel: WorkbenchPanel

var _howard: Howard
var _light: SpotLight3D


func _ready() -> void:
	_furnish()
	Interactable.ball(self, 0.75, Vector3(0, 1.1, 0.1)).used.connect(open_card)
	panel = WorkbenchPanel.new()
	panel.place = place
	add_child(panel)
	panel.wanted.connect(buy)
	panel.left.connect(close_card)


## The bench itself, and what stands round it.
func _furnish() -> void:
	var bench: Node3D = PropLoader.spawn("machinist_bench", self, StandIns.machinist_bench)
	var bought: bool = not AssetManifest.find_model(AssetManifest.PROPS, "machinist_bench").is_empty()
	var top: float = 1.0 if bought else 0.92
	var wide: float = PropLoader.bounds_of(bench).size.x
	PropLoader.spawn("revolver_v2", self, StandIns.revolver_v2, Transform3D(Basis(Vector3.UP, 1.2) * Basis(Vector3.BACK, PI * 0.5), Vector3(0.3, top + 0.02, 0.12)))
	# The lathe, older than the town's excuses, against the east wall.
	if bought:
		PropLoader.spawn("lathe", self, StandIns.nothing, Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(4.05, 0.0, 2.9)))
		var iron: StaticBody3D = StaticBody3D.new()
		iron.set_meta(&"surface", "metal")
		var block: BoxShape3D = BoxShape3D.new()
		block.size = Vector3(0.75, 1.3, 1.95)
		var round_it: CollisionShape3D = CollisionShape3D.new()
		round_it.shape = block
		round_it.position = Vector3(4.05, 0.65, 2.9)
		iron.add_child(round_it)
		add_child(iron)
	var body: StaticBody3D = StaticBody3D.new()
	body.set_meta(&"surface", "wood")
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = Vector3(wide, top + 0.03, 0.76)
	var collider: CollisionShape3D = CollisionShape3D.new()
	collider.shape = shape
	collider.position.y = shape.size.y * 0.5
	body.add_child(collider)
	add_child(body)
	_light = SpotLight3D.new()
	_light.position = Vector3(0, 2.3, 0.35)
	_light.rotation.x = -PI * 0.5
	_light.light_color = Color("ffbe78")
	_light.light_energy = 5.0
	_light.spot_range = 4.5
	_light.spot_angle = 52.0
	_light.add_to_group(GraphicsSettings.EXTRA_LAMPS)
	add_child(_light)
	PropLoader.spawn("drill_press", self, StandIns.nothing, Transform3D(Basis(Vector3.UP, 0.25), Vector3(-1.65, 0.0, -0.05)))
	var spin: AudioStreamPlayer3D = SoundBank.make_speaker("lathe", -20.0, 9.0)
	spin.position = Vector3(-0.8, 1.2, 0)
	add_child(spin)
	spin.play()


func open_card(howard: Howard) -> void:
	_howard = howard
	howard.hold(true)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	CaseState.say(who + ("_done" if OFFERS.all(func(spec: Dictionary) -> bool: return is_done(spec) or not is_here(spec, place)) else ""))
	panel.open()


func close_card() -> void:
	if _howard == null:
		return
	panel.close()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_howard.hold(false)
	_howard = null


func buy(offer: int) -> bool:
	var spec: Dictionary = OFFERS[offer]
	if is_done(spec) or not is_open(spec):
		SoundBank.play_flat("dry_fire", -12.0)
		return false
	if not CaseState.spend_scrip(price_of(spec)):
		CaseState.say(who + "_poor")
		return false
	if spec["gear"] == "decoy":
		CaseState.decoys = CaseState.DECOYS
	if spec.has("card"):
		close_card()
	if CaseState.gear.get(spec["gear"], 0) < int(spec["to"]):
		CaseState.evolve(spec["gear"])
	CaseState.say(spec["says"] if who == "machinist" or str(spec["says"]).begins_with(who) else who + "_fit")
	if spec.has("card"):
		CaseState.cutscene_wanted.emit(spec["card"])
	else:
		SoundBank.play_flat("lock_break", -10.0, 0.8)
		panel.refresh()
	return true


## Whether this bench has it on the tray.
static func is_here(spec: Dictionary, bench: String) -> bool:
	return str(spec.get("at", "" if bench == DOCTOR else bench)) == bench


static func tabs_at(bench: String) -> Array[String]:
	return DOCTORS_TABS if bench == DOCTOR else TABS


## A set of tokens can be made up again once some of them are lying in an alley.
static func is_done(spec: Dictionary) -> bool:
	if spec["gear"] == "decoy":
		return CaseState.decoys >= CaseState.DECOYS
	if spec["gear"] == "medkit":
		return CaseState.medkits >= int(spec["to"])
	return CaseState.gear.get(spec["gear"], 0) >= int(spec["to"])


## The step before it has been taken, or the thing it bolts onto has been found.
static func is_open(spec: Dictionary) -> bool:
	var needs: Array = spec["needs"]
	match needs[0]:
		"move": return CaseState.moves.has(needs[1])
		"gloves": return CaseState.gloves
	return CaseState.gear.get(needs[0], 0) >= int(needs[1])


static func price_of(spec: Dictionary) -> int:
	# Stan's word is only good downstairs.
	return int(spec["price"]) if spec.get("at", "") == DOCTOR else CaseState.price_of(spec["price"])
