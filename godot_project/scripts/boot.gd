extends Node
## The first thing that runs. It picks up the case where it was left, and puts him there.


func _ready() -> void:
	if SaveManager.automatic:
		SaveManager.load_case()
	SceneTravel.arrive(get_tree())
