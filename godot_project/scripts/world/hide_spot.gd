class_name HideSpot
extends Node3D
## A tarp over a couple of crates, open on one side and too low to stand in. Crouched under it he can't be seen by anybody who didn't watch him go in. The node is on the ground in the middle, and +Z is the way in.

const WIDE: float = 1.5
const DEEP: float = 1.3
const HEAD: float = 1.24

static func hides(howard: Howard) -> bool:
	if not howard.crouching:
		return false
	for node: Node in howard.get_tree().get_nodes_in_group(&"hide_spots"):
		if (node as HideSpot).covers(howard.global_position):
			return true
	return false


func _ready() -> void:
	add_to_group(&"hide_spots")
	var batch: StaticBatch = StaticBatch.new()
	add_child(batch)
	var cloth: Material = PBRMaterialLibrary.worn(Color("2f3a33"), 0.9, 0.0, 0.5)
	var wood: Material = PBRMaterialLibrary.material("wood")
	for side: float in [-1.0, 1.0]:
		batch.block(Vector3(side * WIDE * 0.5 - 0.05, 0, -DEEP * 0.5), Vector3(side * WIDE * 0.5 + 0.05, HEAD, DEEP * 0.5 - 0.1), wood, "wood", 0.02)
	batch.box(Vector3(-WIDE * 0.5, 0.0, -DEEP * 0.5 - 0.04), Vector3(WIDE * 0.5, HEAD, -DEEP * 0.5), PBRMaterialLibrary.plain(Color("08080a"), 1.0))
	batch.turned_box(Vector3(0, HEAD + 0.06, 0.02), Vector3(WIDE + 0.3, 0.035, DEEP + 0.28), Vector3(0.05, 0, 0.02), cloth, 0.012)
	# The front hem of it hangs, in three uneven pieces.
	for i: int in 3:
		batch.turned_box(Vector3((i - 1) * 0.58, HEAD - 0.06 - i % 2 * 0.05, DEEP * 0.5 + 0.15), Vector3(0.6, 0.26 + (i % 2) * 0.1, 0.02), Vector3(0.12, 0.04 * (i - 1), 0.03 * (i - 1)), cloth, 0.006)
	batch.turned_box(Vector3(0.3, HEAD + 0.18, -0.2), Vector3(0.4, 0.2, 0.2), Vector3(0, 0.5, 0), PBRMaterialLibrary.material("concrete"), 0.01)
	batch.solid(Vector3(-WIDE * 0.5 - 0.1, HEAD, -DEEP * 0.5), Vector3(WIDE * 0.5 + 0.1, HEAD + 0.09, DEEP * 0.5 + 0.1), "wood")
	batch.commit("tarp")


func covers(spot: Vector3) -> bool:
	var at: Vector3 = global_transform.affine_inverse() * spot
	return absf(at.x) < WIDE * 0.5 and absf(at.z) < DEEP * 0.5 + 0.05 and at.y > -0.3 and at.y < 0.6


func _process(_delta: float) -> void:
	var howard: Howard = get_tree().get_first_node_in_group(&"howard") as Howard
	if howard != null and howard.crouching and covers(howard.global_position):
		CaseState.think_once("hide_first")
