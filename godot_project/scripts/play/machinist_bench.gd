class_name MachinistBench
extends Node3D
## Down the steps behind the picture house. Company scrip goes in one side and a better argument comes out of the other.

signal card_changed(title: String, rows: PackedStringArray)
## The hub plays the cutscene. The work is already done by then, so skipping it changes nothing.
signal evolved(gear: String)

## Prices are tuning, not story.
const OFFERS: Array[Dictionary] = [
	{"gear": "revolver", "price": 30, "name": "Coal-Town .357 Custom", "does": "Shatters heavy padlocks"},
	{"gear": "lamp", "price": 20, "name": "Overclocked Arc-Lamp", "does": "Reads hidden ink"},
]
const LAST_VERSION: int = 2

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
	var gear: String = spec["gear"]
	if CaseState.gear[gear] >= LAST_VERSION:
		return false
	if not CaseState.spend_scrip(spec["price"]):
		CaseState.say("machinist_poor")
		return false
	close_card()
	CaseState.evolve(gear)
	CaseState.say("machinist_" + gear)
	evolved.emit(gear)
	return true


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
	return OFFERS.all(func(o: Dictionary) -> bool: return CaseState.gear[o["gear"]] >= LAST_VERSION)


func _show() -> void:
	var rows: PackedStringArray = PackedStringArray()
	for i: int in OFFERS.size():
		var o: Dictionary = OFFERS[i]
		if CaseState.gear[o["gear"]] >= LAST_VERSION:
			rows.append("     %s. Done." % o["name"])
		else:
			rows.append("[%d] %s. %s.   %d scrip" % [i + 1, o["name"], o["does"], o["price"]])
	rows.append("[SPACE] Walk away")
	card_changed.emit("THE BENCH    You have %d" % CaseState.scrip, rows)
