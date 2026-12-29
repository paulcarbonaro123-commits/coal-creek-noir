class_name GusHabitat
extends Node3D
## Gus's travel cage, in the booster seat on the passenger side of Howard's car, with Maya's note on it. E reads the note, then feeds him, and lifts him out when there's work.
## The node is the middle of the seat, and +Z is out of the window.

const NAG_EVERY: float = 150.0
const BIG: float = 1.7

var gus: GusModel

var _nag: float = 60.0
var _eating: float = 0.0
var _nibble: float = 0.0


func _ready() -> void:
	# The car is a shell. This is as much of the inside of it as anybody can see past him.
	var cloth: Material = PBRMaterialLibrary.worn(Color("26241f"), 0.95)
	for panel: Array in [[Vector3(-0.7, -0.35, -1.0), Vector3(1.0, -0.14, 0.34)], [Vector3(-0.62, -0.2, -0.95), Vector3(-0.34, 0.42, 0.3)], [Vector3(-1.4, -0.35, -1.08), Vector3(1.0, 0.0, -1.0)]]:
		add_child(MeshKit.instance(MeshKit.box((panel[1] as Vector3) - (panel[0] as Vector3), 0.06), cloth, ((panel[0] as Vector3) + (panel[1] as Vector3)) * 0.5))
	PropLoader.spawn("gus_cage", self, GearModels.gus_cage)
	gus = GusModel.new()
	# A real one would be lost in there. He's a large hamster.
	gus.scale = Vector3.ONE * BIG
	gus.position = Vector3(0.03, 0.035, 0.03)
	gus.rotation.y = 0.5
	add_child(gus)
	var lamp: OmniLight3D = OmniLight3D.new()
	lamp.light_color = Color("ffca8a")
	lamp.light_energy = 0.55
	lamp.omni_range = 1.3
	lamp.position = Vector3(0, 0.42, 0.12)
	add_child(lamp)
	Interactable.ball(self, 0.42, Vector3(0, 0.12, 0.16)).used.connect(_used)
	CaseState.gus_changed.connect(_refresh)
	_refresh()


func _refresh() -> void:
	gus.visible = not CaseState.gus_in_pocket


func _process(delta: float) -> void:
	var howard: Howard = get_tree().get_first_node_in_group(&"howard") as Howard
	var near: bool = howard != null and howard.global_position.distance_to(global_position) < 14.0
	if near and gus.visible:
		gus.animate(delta, 0.0)
		gus.cheeks = lerpf(1.0, 0.0, clampf(CaseState.gus_hunger * 1.5, 0.0, 1.0))
	_eating = maxf(0.0, _eating - delta)
	_nibble -= delta
	if _eating > 0.0 and _nibble <= 0.0:
		_nibble = randf_range(0.13, 0.2)
		SoundBank.play_at("nibble", global_position, -7.0, randf_range(0.95, 1.2))
	_nag -= delta
	if _nag <= 0.0:
		_nag = 5.0
		if CaseState.is_gus_hungry() and howard != null and not howard.is_busy() and not CaseState.in_company and CaseState.say_if_quiet("gus_hungry"):
			_nag = NAG_EVERY


func _used(_by: Howard) -> void:
	if not CaseState.marks.has("gus_note"):
		CaseState.mark("gus_note")
		SoundBank.play_flat("paper", -14.0, 1.4)
		CaseState.say_all("gus_note")
		return
	if CaseState.gus_in_pocket:
		CaseState.take_gus(false)
		SoundBank.play_at("squeak", global_position, -10.0)
		CaseState.say("gus_back")
		return
	var ate: String = CaseState.feed_gus()
	if not ate.is_empty():
		_eating = 2.6
		gus.chew(2.6)
		SoundBank.play_at("squeak", global_position, -12.0, 1.1)
		CaseState.say("gus_fed")
	elif _is_wanted():
		CaseState.take_gus(true)
		SoundBank.play_at("squeak", global_position, -10.0, 0.95)
		CaseState.say("gus_taken")
	elif CaseState.gus_hunger < 0.12:
		CaseState.say("gus_full")
	else:
		CaseState.say("gus_no_food")


## Whether there is a vent with his name on it, and he's had something first.
func _is_wanted() -> bool:
	return CaseState.marks.has("gus_fed") and not CaseState.marks.has("wires") and (CaseState.marks.has("lockup_seen") or CaseSpine.current().get("id", "") == "gus_pocket")
