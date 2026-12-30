class_name HideSpot
extends Node3D
## Somewhere too low to stand: under a tarp, the back stairs, a loading table, in a duct, or down in a dumpster. Crouched in it he can't be seen by anybody who didn't watch him go in, and a man who's hunting for him
## walks straight past. The node is on the ground in the middle, and +Z is the way in.

## NONE is only the shadow: something else is already standing there.
enum Look { TARP, STAIRS, TABLE, DUCT, NONE }

const HEAD: float = 1.24

@export var look: Look = Look.TARP
@export var wide: float = 1.5
@export var deep: float = 1.3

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
	match look:
		Look.TARP: _tarp(batch)
		Look.STAIRS: _stairs(batch)
		Look.TABLE: _table(batch)
		Look.DUCT: _duct(batch)
	batch.commit("hide")


func _tarp(batch: StaticBatch) -> void:
	var cloth: Material = PBRMaterialLibrary.worn(Color("2f3a33"), 0.9, 0.0, 0.5)
	var wood: Material = PBRMaterialLibrary.material("wood")
	for side: float in [-1.0, 1.0]:
		batch.block(Vector3(side * wide * 0.5 - 0.05, 0, -deep * 0.5), Vector3(side * wide * 0.5 + 0.05, HEAD, deep * 0.5 - 0.1), wood, "wood", 0.02)
	batch.box(Vector3(-wide * 0.5, 0.0, -deep * 0.5 - 0.04), Vector3(wide * 0.5, HEAD, -deep * 0.5), PBRMaterialLibrary.plain(Color("08080a"), 1.0))
	batch.turned_box(Vector3(0, HEAD + 0.06, 0.02), Vector3(wide + 0.3, 0.035, deep + 0.28), Vector3(0.05, 0, 0.02), cloth, 0.012)
	# The front hem of it hangs, in three uneven pieces.
	for i: int in 3:
		batch.turned_box(Vector3((i - 1) * 0.58, HEAD - 0.06 - i % 2 * 0.05, deep * 0.5 + 0.15), Vector3(0.6, 0.26 + (i % 2) * 0.1, 0.02), Vector3(0.12, 0.04 * (i - 1), 0.03 * (i - 1)), cloth, 0.006)
	batch.turned_box(Vector3(0.3, HEAD + 0.18, -0.2), Vector3(0.4, 0.2, 0.2), Vector3(0, 0.5, 0), PBRMaterialLibrary.material("concrete"), 0.01)
	batch.solid(Vector3(-wide * 0.5 - 0.1, HEAD, -deep * 0.5), Vector3(wide * 0.5 + 0.1, HEAD + 0.09, deep * 0.5 + 0.1), "wood")


## Four steps up to a landing with no door at the top of it any more, and the dark underneath.
func _stairs(batch: StaticBatch) -> void:
	var wood: Material = PBRMaterialLibrary.material("wood", Color("8a8074"))
	batch.block(Vector3(-wide * 0.5 - 0.06, HEAD, -deep * 0.5), Vector3(wide * 0.5 + 0.06, HEAD + 0.08, deep * 0.5), wood, "wood", 0.01)
	batch.box(Vector3(-wide * 0.5, 0.0, -deep * 0.5), Vector3(wide * 0.5, HEAD, -deep * 0.5 + 0.03), PBRMaterialLibrary.plain(Color("08080a"), 1.0), 0.0)
	for x: float in [-wide * 0.5, wide * 0.5]:
		for z: float in [-deep * 0.5 + 0.05, deep * 0.5 - 0.05]:
			batch.block(Vector3(x - 0.045, 0, z - 0.045), Vector3(x + 0.045, HEAD + 0.95 if z > 0.0 else HEAD, z + 0.045), wood, "wood", 0.008)
	batch.box(Vector3(-wide * 0.5, HEAD + 0.88, deep * 0.5 - 0.08), Vector3(wide * 0.5, HEAD + 0.95, deep * 0.5 - 0.02), wood, 0.008)
	# The flight goes off to one side, and shuts that end.
	for i: int in 4:
		var top: float = HEAD + 0.08 - (i + 1) * 0.264
		var from: float = wide * 0.5 + 0.06 + i * 0.28
		batch.block(Vector3(from, top - 0.05, -deep * 0.5 + 0.1), Vector3(from + 0.3, top, deep * 0.5 - 0.1), wood, "wood", 0.008)
	batch.turned_box(Vector3(wide * 0.5 + 0.62, HEAD * 0.5 - 0.02, deep * 0.5 - 0.1), Vector3(1.62, 0.2, 0.035), Vector3(0, 0, -0.76), wood, 0.006)
	batch.block(Vector3(wide * 0.5 - 0.02, 0, -deep * 0.5), Vector3(wide * 0.5 + 0.03, HEAD, deep * 0.5 - 0.1), wood, "wood", 0.006)
	# Lattice on the other, as far as somebody got with it.
	for i: int in 5:
		batch.turned_box(Vector3(-wide * 0.5, 0.2 + i * 0.22, 0.0), Vector3(0.015, 0.04, deep - 0.1), Vector3(0.12 * (i % 2 * 2 - 1), 0, 0), wood, 0.0)
	batch.solid(Vector3(-wide * 0.5 - 0.02, 0, -deep * 0.5), Vector3(-wide * 0.5 + 0.02, HEAD, deep * 0.5 - 0.1), "wood")


## A loading table: steel top, and a canvas skirt that used to be for looks.
func _table(batch: StaticBatch) -> void:
	var steel: Material = PBRMaterialLibrary.material("metal", Color("8a8c88"))
	var cloth: Material = PBRMaterialLibrary.worn(Color("5a5040"), 0.95, 0.0, 0.5)
	batch.block(Vector3(-wide * 0.5 - 0.08, HEAD, -deep * 0.5), Vector3(wide * 0.5 + 0.08, HEAD + 0.05, deep * 0.5), steel, "metal", 0.012)
	for x: float in [-wide * 0.5, wide * 0.5]:
		batch.block(Vector3(x - 0.03, 0, -deep * 0.5), Vector3(x + 0.03, HEAD, deep * 0.5 - 0.04), cloth, "wood", 0.01)
		batch.bar(Vector3(x, 0, deep * 0.5 - 0.05), Vector3(x, HEAD, deep * 0.5 - 0.05), 0.028, steel)
	batch.box(Vector3(-wide * 0.5, 0, -deep * 0.5), Vector3(wide * 0.5, HEAD, -deep * 0.5 + 0.03), PBRMaterialLibrary.plain(Color("08080a"), 1.0), 0.0)
	for i: int in 4:
		batch.turned_box(Vector3((i - 1.5) * wide * 0.25, HEAD - 0.12 - (i % 2) * 0.05, deep * 0.5 + 0.01), Vector3(wide * 0.26, 0.26 + (i % 2) * 0.1, 0.015), Vector3(0.05, 0.05 * (i - 1.5), 0), cloth, 0.004)
	for box: Array in [[-0.55, 0.5, 0.2], [0.35, 0.62, -0.3]]:
		batch.turned_box(Vector3(box[0], HEAD + 0.19, -0.1), Vector3(box[1], 0.28, 0.4), Vector3(0, box[2], 0), PBRMaterialLibrary.worn(Color("8a7248"), 0.95), 0.008)


## The mouth of a duct as big as a cupboard. Whatever it used to cool has gone.
func _duct(batch: StaticBatch) -> void:
	var tin: Material = PBRMaterialLibrary.material("metal", Color("a0a49c"))
	var rust: Material = PBRMaterialLibrary.material("rust")
	batch.block(Vector3(-wide * 0.5 - 0.05, HEAD, -deep * 0.5), Vector3(wide * 0.5 + 0.05, HEAD + 0.05, deep * 0.5), tin, "metal", 0.01)
	for x: float in [-wide * 0.5, wide * 0.5]:
		batch.block(Vector3(x - 0.03, 0, -deep * 0.5), Vector3(x + 0.03, HEAD, deep * 0.5), tin, "metal", 0.01)
		batch.box(Vector3(x - 0.05, 0, deep * 0.5 - 0.05), Vector3(x + 0.05, HEAD + 0.07, deep * 0.5 + 0.02), rust, 0.008)
	batch.box(Vector3(-wide * 0.5 - 0.05, HEAD, deep * 0.5 - 0.05), Vector3(wide * 0.5 + 0.05, HEAD + 0.1, deep * 0.5 + 0.02), rust, 0.008)
	batch.box(Vector3(-wide * 0.5, 0, -deep * 0.5), Vector3(wide * 0.5, HEAD, -deep * 0.5 + 0.03), PBRMaterialLibrary.plain(Color("08080a"), 1.0), 0.0)
	# The grille has come off its top two screws.
	for i: int in 5:
		batch.turned_box(Vector3(wide * 0.5 + 0.12, 0.16 + i * 0.13, deep * 0.5 + 0.1), Vector3(0.03, 0.05, 0.9), Vector3(0, 0.25, 0.5), tin, 0.004)
	batch.bar(Vector3(0, HEAD + 0.05, -deep * 0.3), Vector3(0, HEAD + 1.7, -deep * 0.3), 0.2, tin)


func covers(spot: Vector3) -> bool:
	var at: Vector3 = global_transform.affine_inverse() * spot
	return absf(at.x) < wide * 0.5 and absf(at.z) < deep * 0.5 + 0.05 and at.y > -0.3 and at.y < 0.6


func _process(_delta: float) -> void:
	var howard: Howard = get_tree().get_first_node_in_group(&"howard") as Howard
	if howard != null and howard.crouching and covers(howard.global_position):
		CaseState.think_once("hide_first")
