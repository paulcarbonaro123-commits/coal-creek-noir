class_name MachinistBench
extends Node3D
## Down the steps behind the picture house. Company scrip goes in one side and a better argument comes out of the other.

signal card_changed(title: String, rows: PackedStringArray)
## Upgrades and mods only: Howard brings the gun and the lamp himself. `needs` is what must be in his pocket, and at what version, before it is offered.
## Prices are tuning, not story.
const OFFERS: Array[Dictionary] = [
	{"gear": "revolver", "to": 2, "price": 30, "needs": ["revolver", 1], "card": "revolver_v2", "says": "machinist_revolver", "name": "Coal-Town .357 Custom (V2)", "does": "Shatters heavy padlocks"},
	{"gear": "revolver", "to": 3, "price": 45, "needs": ["revolver", 2], "card": "revolver_v3", "says": "machinist_revolver", "name": "Ported Subsonic .357 (V3)", "does": "Fires without the next street hearing it"},
	{"gear": "arc_flash", "to": 1, "price": 20, "needs": ["lamp", 2], "card": "arc_flash", "says": "machinist_lamp", "name": "Arc-Flash Ballast (mod)", "does": "Blows out lights, blinds whoever is looking"},
]

var _howard: Howard
var _light: SpotLight3D


func _ready() -> void:
	PropLoader.spawn("machinist_bench", self, StandIns.machinist_bench)
	PropLoader.spawn("revolver_v2", self, StandIns.revolver_v2, Transform3D(Basis(Vector3.UP, 1.2) * Basis(Vector3.BACK, PI * 0.5), Vector3(0.3, 0.94, 0.12)))
	var body: StaticBody3D = StaticBody3D.new()
	body.set_meta(&"surface", "wood")
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = Vector3(2.4, 0.95, 0.76)
	var collider: CollisionShape3D = CollisionShape3D.new()
	collider.shape = shape
	collider.position.y = 0.475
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
	Interactable.ball(self, 0.75, Vector3(0, 1.1, 0.1)).used.connect(open_card)
	set_process_unhandled_input(false)


func open_card(howard: Howard) -> void:
	_howard = howard
	howard.hold(true)
	set_process_unhandled_input(true)
	CaseState.say("machinist_done" if _nothing_left() else "machinist")
	_show()


func close_card() -> void:
	if _howard == null:
		return
	set_process_unhandled_input(false)
	card_changed.emit("", PackedStringArray())
	_howard.hold(false)
	_howard = null


func buy(offer: int) -> bool:
	var spec: Dictionary = OFFERS[offer]
	if is_done(spec) or not is_open(spec):
		return false
	if not CaseState.spend_scrip(spec["price"]):
		CaseState.say("machinist_poor")
		return false
	close_card()
	CaseState.evolve(spec["gear"])
	CaseState.say(spec["says"])
	CaseState.cutscene_wanted.emit(spec["card"])
	return true


static func is_done(spec: Dictionary) -> bool:
	return CaseState.gear[spec["gear"]] >= int(spec["to"])


## The step before it has been taken, or the thing it bolts onto has been found.
static func is_open(spec: Dictionary) -> bool:
	return CaseState.gear[spec["needs"][0]] >= int(spec["needs"][1])


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("walk_away") or event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		close_card()
		return
	for i: int in OFFERS.size():
		if event.is_action_pressed("choice_%d" % (i + 1)):
			get_viewport().set_input_as_handled()
			buy(i)
			return


func _nothing_left() -> bool:
	return OFFERS.all(is_done)


func _show() -> void:
	var rows: PackedStringArray = PackedStringArray()
	for i: int in OFFERS.size():
		var o: Dictionary = OFFERS[i]
		if is_done(o):
			rows.append("     %s. Done." % o["name"])
		elif is_open(o):
			rows.append("[%d] %s. %s.   %d scrip" % [i + 1, o["name"], o["does"], o["price"]])
	rows.append("[SPACE] Walk away")
	card_changed.emit("THE BENCH    You have %d" % CaseState.scrip, rows)
