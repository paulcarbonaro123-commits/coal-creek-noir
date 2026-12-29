class_name Pickup
extends Node3D
## A microcassette, loose company scrip, or the arc lamp somebody left behind. It sits there looking like what it is.

enum Kind { CASSETTE, SCRIP, ARC_LAMP }

@export var kind: Kind = Kind.CASSETTE
## The tape's id in the vault, for a cassette.
@export var tape_id: String = ""
@export_range(1, 25) var scrip_value: int = 1

## Dropped by somebody just now. The save has never heard of it.
var loose: bool = false

var _hum: AudioStreamPlayer3D


func _ready() -> void:
	if (not loose and CaseState.is_used_up(self)) or (kind == Kind.CASSETTE and CaseState.tapes.has(tape_id)):
		queue_free()
		return
	if kind == Kind.CASSETTE:
		if LoreDB.tape(tape_id).is_empty():
			push_error("Pickup: the vault has no tape called '%s'" % tape_id)
		PropLoader.spawn("cassette", self, StandIns.cassette)
		_hum = SoundBank.make_speaker("tape_hum", -16.0, 5.0)
		_hum.unit_size = 1.0
		add_child(_hum)
		_hum.play()
	elif kind == Kind.ARC_LAMP:
		PropLoader.spawn("lamp_v2", self, StandIns.lamp_v2, Transform3D(Basis.IDENTITY, Vector3(0, 0.04, 0)))
	else:
		add_to_group(&"loose_scrip")
		for i: int in mini(scrip_value, 5):
			var spread: Vector3 = Vector3(cos(i * 2.4) * 0.035, 0.0048 * (i if i < 3 else 0), sin(i * 2.4) * 0.035) if i > 0 else Vector3.ZERO
			PropLoader.spawn("brass_scrip", self, StandIns.brass_scrip, Transform3D(Basis(Vector3.UP, i * 0.9), spread))
	Interactable.ball(self, 0.22, Vector3(0, 0.03, 0)).used.connect(_take)


func _take(_by: Howard) -> void:
	if not loose:
		CaseState.use_up(self)
	if kind == Kind.CASSETTE:
		SoundBank.play_at("cassette", global_position)
		CaseState.collect_tape(tape_id)
	elif kind == Kind.ARC_LAMP:
		SoundBank.play_at("cassette", global_position, 0.0, 0.7)
		CaseState.evolve("lamp")
		CaseState.say("arc_lamp")
		CaseState.cutscene_wanted.emit("arc_lamp")
	else:
		SoundBank.play_at("coin", global_position, -4.0, randf_range(0.94, 1.06))
		CaseState.add_scrip(scrip_value)
		CaseState.think_once("scrip_first")
	queue_free()
