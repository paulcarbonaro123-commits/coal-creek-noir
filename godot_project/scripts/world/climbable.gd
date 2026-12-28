class_name Climbable
extends Node3D
## A standpipe (gloves needed) or a fire-escape ladder. Howard goes up it by holding E.
## The node sits at the foot. Its +Z points away from the wall, and `ledge` is where he steps off at the top, in local space.

@export var height: float = 8.2
@export var ledge: Vector3 = Vector3(0, 8.2, -1.0)
@export var needs_gloves: bool = true
@export var ladder: bool = false

const HANG: float = 0.42


func _ready() -> void:
	var batch: StaticBatch = StaticBatch.new()
	add_child(batch)
	if ladder:
		var iron: Material = PBRMaterialLibrary.material("metal")
		for x: float in [-0.22, 0.22]:
			batch.bar(Vector3(x, 0.1, 0.06), Vector3(x, height + 0.9, 0.06), 0.022, iron)
		var y: float = 0.3
		while y < height + 0.05:
			batch.bar(Vector3(-0.22, y, 0.06), Vector3(0.22, y, 0.06), 0.014, iron)
			y += 0.3
	else:
		var pipe: Material = PBRMaterialLibrary.material("metal", Color("9aa6ac"))
		batch.bar(Vector3(0, 0, 0.1), Vector3(0, height + 0.5, 0.1), 0.055, pipe)
		var y: float = 0.5
		while y < height + 0.4:
			batch.add(MeshKit.lathe(PackedVector2Array([Vector2(0.055, -0.05), Vector2(0.075, -0.05), Vector2(0.075, 0.05), Vector2(0.055, 0.05)]), 18), pipe, Transform3D(Basis.IDENTITY, Vector3(0, y, 0.1)))
			batch.box(Vector3(-0.1, y - 0.02, 0.0), Vector3(0.1, y + 0.02, 0.07), pipe)
			y += 1.35
	batch.commit("climb")
	add_to_group(&"climbable")


func foot() -> Vector3:
	return global_transform * Vector3(0, 0, HANG + 0.1)


func point(up: float) -> Vector3:
	return global_transform * Vector3(0, up, HANG + 0.1)


func top() -> Vector3:
	return global_transform * ledge


## "bottom", "top" or "" for somebody standing at `at`.
func end_near(at: Vector3) -> String:
	var low: Vector3 = foot()
	if absf(at.y - low.y) < 0.6 and Vector2(at.x - low.x, at.z - low.z).length() < 0.85:
		return "bottom"
	var high: Vector3 = top()
	if absf(at.y - high.y) < 0.5 and Vector2(at.x - high.x, at.z - high.z).length() < 0.9:
		return "top"
	return ""
