class_name VoiceThroughDoor
extends Node3D
## Somebody on the other side of a bolted door. Howard knocks, and they talk. The node is on the door, with its +Z toward him.

@export var character_id: String = "maeve_callahan"
## What they say when there is nothing left to talk about: a set of lines in LoreDB.
@export var loop: String = ""


func _ready() -> void:
	VoiceBox.give(self, character_id, 0.0)
	Interactable.ball(self, 0.45).used.connect(_knocked)


func _knocked(_by: Howard) -> void:
	SoundBank.play_at("step_wood", global_position, -4.0, 0.8)
	var director: DialogueDirector = DialogueDirector.of(get_tree())
	var person: String = DialogueDirector.filed_under(character_id)
	if director == null or director.begin(person) or director.begin_evidence(person):
		return
	if not loop.is_empty():
		CaseState.say(loop)
