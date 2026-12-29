class_name TrunkLockbox
extends Node3D
## The lockbox in Howard's trunk. Three tapes buys the first drawer: the gloves. Nine buys the second: Jess's die.


func _ready() -> void:
	Interactable.ball(self, 0.5).used.connect(_opened)


func _opened(_by: Howard) -> void:
	if CaseState.gloves and not CaseState.items.has("die") and CaseState.tapes.size() >= CaseState.DIE_AT:
		SoundBank.play_at("cassette", global_position, 0.0, 0.7)
		CaseState.pocket("die")
		CaseState.say("die")
		return
	if CaseState.gloves or CaseState.tapes.size() < CaseState.GLOVES_AT:
		SoundBank.play_at("dry_fire", global_position, -6.0, 0.7)
		CaseState.say("trunk_shut")
		return
	CaseState.gloves = true
	SaveManager.save_soon()
	SoundBank.play_at("cassette", global_position, 0.0, 0.7)
	CaseState.say("gloves")
