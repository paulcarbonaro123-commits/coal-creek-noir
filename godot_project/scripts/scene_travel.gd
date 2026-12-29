class_name SceneTravel
extends RefCounted
## Getting from one place on the map to another. What Howard has comes with him in CaseState. The place itself is built again from its scene, less whatever he has
## already taken, broken or opened there.

const SCENES: Dictionary[String, String] = {
	"marrow_creek": "res://scenes/marrow_creek_hub.tscn",
	"precinct": "res://scenes/precinct.tscn",
	"new_marrow_creek": "res://scenes/new_marrow_creek.tscn",
}

## True from when he gets in to when he gets out.
static var by_car: bool = false
## Where to go back to when the opening is over, for somebody who has asked to see it again. "" the rest of the time.
static var opening_for: String = ""
## The tests put a scene up themselves. Takes the scene's path.
static var put_up: Callable = Callable()


## Home is always open. The camp is, once he has a reason to go.
static func can_go(to: String) -> bool:
	return SCENES.has(to) and to != "precinct" and (to == "marrow_creek" or CaseState.road_is_open())


## By car: out of one place and beside the car in the other.
static func go(tree: SceneTree, to: String) -> void:
	if not SCENES.has(to):
		return
	CaseState.spots.erase(to)
	CaseState.zone = to
	by_car = true
	SaveManager.save_soon()
	arrive(tree)


## The opening is a film of Coal Street, so it's shown there, and then he's put back exactly where he was.
static func show_opening(tree: SceneTree) -> void:
	SaveManager.note_where()
	opening_for = CaseState.zone
	CaseState.zone = "marrow_creek"
	arrive(tree)


## Builds whatever place CaseState says he is in.
static func arrive(tree: SceneTree) -> void:
	tree.paused = false
	var path: String = SCENES.get(CaseState.zone, SCENES["marrow_creek"])
	if put_up.is_valid():
		put_up.call(path)
	else:
		tree.change_scene_to_file.call_deferred(path)
