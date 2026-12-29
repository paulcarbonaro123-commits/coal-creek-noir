class_name SceneTravel
extends RefCounted
## Getting from one place on the map to another. What Howard has comes with him in CaseState. The place itself is built again from its scene, less whatever he has
## already taken, broken or opened there.

const SCENES: Dictionary[String, String] = {
	"marrow_creek": "res://scenes/marrow_creek_hub.tscn",
}

## The tests put a scene up themselves. Takes the scene's path.
static var put_up: Callable = Callable()


## By car: out of one place and beside the car in the other.
static func go(tree: SceneTree, to: String) -> void:
	if not SCENES.has(to):
		return
	CaseState.spots.erase(to)
	CaseState.zone = to
	arrive(tree)


## Builds whatever place CaseState says he is in.
static func arrive(tree: SceneTree) -> void:
	tree.paused = false
	var path: String = SCENES.get(CaseState.zone, SCENES["marrow_creek"])
	if put_up.is_valid():
		put_up.call(path)
	else:
		tree.change_scene_to_file.call_deferred(path)
