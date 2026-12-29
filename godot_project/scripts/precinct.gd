class_name Precinct
extends Zone
## The old coat-check at the police station, where the case starts: one conversation, one file, one name, and a door. Precinct_and_Heat is the vault's note on it.
## What's in the room is PrecinctRoom. The people, the file and the door are nodes in the scene.

const BY_THE_DOOR: Vector3 = Vector3(4.6, 0.05, 3.0)

var spine: CaseSpine
var strip: SpineStrip
var card: TerritoryCard

@onready var file: CaseFile = $CaseFile


func id() -> String:
	return "precinct"


func beside_car() -> Vector3:
	return BY_THE_DOOR


func from_car_he_sees() -> Vector3:
	return Vector3(-1.0, 1.4, -1.4)


func indoors() -> Array[AABB]:
	return [PrecinctRoom.ROOM.grow(0.4)]


func has_sky() -> bool:
	return false


## No tapes, and nothing the night desk could help with.
func level() -> String:
	return ""


func first_thought() -> String:
	return "precinct_start"


func ground() -> AABB:
	return PrecinctRoom.ROOM.grow(0.3)


func certainly_a_way() -> PackedVector3Array:
	return PackedVector3Array([Vector3(4.0, 0, 2.4), Vector3(2.0, 0, 2.4)])


func _set_the_table() -> void:
	howard.keeps_it_holstered = "precinct_gun"
	spine = CaseSpine.new()
	add_child(spine)
	spine.watch(howard)
	strip = SpineStrip.new()
	add_child(strip)
	strip.watch(spine, howard)
	director.finished.connect(func(person: String, _walked: bool) -> void:
		if person == "captain":
			CaseState.mark("briefed"))
	file.taken.connect(_read_it)


## The sheet on top of the file. It's the same one that comes back stamped.
func _read_it() -> void:
	await get_tree().create_timer(0.5, false).timeout
	while howard.is_busy():
		await get_tree().process_frame
	card = TerritoryCard.play(self, howard)
	await card.finished
	CaseState.say("dossier")


## Out to the car, and Coal Street. Not without the file.
func drive_to(place: String) -> void:
	if howard.is_busy():
		return
	if not CaseState.marks.has("dossier"):
		SoundBank.play_at("door_rattle", howard.eye_position(), -8.0)
		CaseState.say("precinct_not_yet")
		return
	CaseState.mark("briefed")
	CaseState.mark("signed_out")
	super(place)
