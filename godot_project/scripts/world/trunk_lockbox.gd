class_name TrunkLockbox
extends Node3D
## The lockbox in Howard's trunk. Three tapes buys the first drawer: the gloves.


func _ready() -> void:
	Interactable.ball(self, 0.5).used.connect(_opened)


func _opened(_by: Howard) -> void:
	if CaseState.gloves or CaseState.tapes.size() < CaseState.GLOVES_AT:
		SoundBank.play_at("dry_fire", global_position, -6.0, 0.7)
		CaseState.say("trunk_shut")
		return
	CaseState.gloves = true
	SaveManager.save_soon()
	SoundBank.play_at("cassette", global_position, 0.0, 0.7)
	CaseState.say("gloves")
