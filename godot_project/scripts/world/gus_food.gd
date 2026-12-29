class_name GusFood
extends Node3D
## Something on the street that a hamster would cross it for: a twist of sunflower seeds, or a slice of apple in wax paper.

@export_enum("seeds", "apple") var kind: String = "seeds"


func _ready() -> void:
	if CaseState.is_used_up(self):
		queue_free()
		return
	PropLoader.spawn("gus_" + kind, self, GearModels.gus_seeds if kind == "seeds" else GearModels.gus_apple)
	Interactable.ball(self, 0.24, Vector3(0, 0.05, 0)).used.connect(_take)


func _take(_by: Howard) -> void:
	CaseState.use_up(self)
	CaseState.find_gus_food(kind)
	CaseState.think_once("gus_" + kind)
	SoundBank.play_at("paper", global_position, -14.0, 1.6)
	queue_free()
