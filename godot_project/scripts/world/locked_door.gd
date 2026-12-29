class_name LockedDoor
extends Node3D
## Every other door on the street: two clunks, and no. If the lights are on, he has something to say about that. The node is on the door at the height of the knob.

const TALKS_EVERY: float = 9.0

var lit: bool = false

var _said_at: float = -100.0


func _ready() -> void:
	Interactable.ball(self, 0.4).used.connect(_tried)


func _tried(by: Howard) -> void:
	SoundBank.play_at("door_clunk", global_position, -1.0, 1.0 if lit else 0.92)
	by.cushion(0.22)
	# He asked, so he gets an answer, whoever else is talking.
	if CaseState.now() - _said_at > TALKS_EVERY:
		CaseState.say("door_lit" if lit else "door_locked")
		_said_at = CaseState.now()
