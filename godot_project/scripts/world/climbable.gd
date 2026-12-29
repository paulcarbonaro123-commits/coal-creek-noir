class_name Climbable
extends Node3D
## A standpipe (gloves needed), a fire-escape ladder, or the iron steps on a utility pole. One tap of E takes hold: see HighMoves.
## The node sits at the foot. Its +Z points away from the wall, and `ledge` is where he steps off at the top, in local space.

enum Look { PIPE, LADDER, STEPS }

@export var height: float = 8.2
@export var ledge: Vector3 = Vector3(0, 8.2, -1.0)
@export var needs_gloves: bool = true
@export var look: Look = Look.PIPE

const HANG: float = 0.42
const REACH: float = 1.05

## Where the top leads, when that isn't a roof.
var perch: SpirePerch = null


func _ready() -> void:
	var batch: StaticBatch = StaticBatch.new()
	add_child(batch)
	if look == Look.LADDER:
		var iron: Material = PBRMaterialLibrary.material("metal")
		for x: float in [-0.22, 0.22]:
			batch.bar(Vector3(x, 0.1, 0.06), Vector3(x, height + 0.9, 0.06), 0.022, iron)
		var y: float = 0.3
		while y < height + 0.05:
			batch.bar(Vector3(-0.22, y, 0.06), Vector3(0.22, y, 0.06), 0.014, iron)
			y += 0.3
	elif look == Look.STEPS:
		var iron: Material = PBRMaterialLibrary.material("rust")
		var y: float = 0.6
		var side: float = 1.0
		while y < height - 0.2:
			batch.bar(Vector3(side * 0.08, y, 0.0), Vector3(side * 0.2, y, 0.16), 0.013, iron)
			batch.bar(Vector3(side * 0.2, y, 0.16), Vector3(side * 0.2, y + 0.05, 0.16), 0.013, iron)
			y += 0.34
			side = -side
	else:
		var pipe: Material = PBRMaterialLibrary.material("metal", Color("9aa6ac"))
		batch.bar(Vector3(0, 0, 0.1), Vector3(0, height + 0.5, 0.1), 0.055, pipe)
		var y: float = 0.5
		while y < height + 0.4:
			batch.add(MeshKit.lathe(PackedVector2Array([Vector2(0.055, -0.05), Vector2(0.075, -0.05), Vector2(0.075, 0.05), Vector2(0.055, 0.05)]), 18), pipe, Transform3D(Basis.IDENTITY, Vector3(0, y, 0.1)))
			batch.box(Vector3(-0.1, y - 0.02, 0.0), Vector3(0.1, y + 0.02, 0.07), pipe)
			y += 1.35
	batch.commit("climb")
	ClimbSparkle.up(self, height, Vector3(0, 0, 0.1))
	add_to_group(&"climbable")


func foot() -> Vector3:
	return point(0.0)


## Where his feet are when he has gone `up` meters.
func point(up: float) -> Vector3:
	return global_transform * Vector3(0, up, HANG + 0.1)


func top() -> Vector3:
	return perch.spot() if perch != null else global_transform * ledge


## How far up the pipe somebody at `at` would take hold, or -1 if it's out of reach. Works from the ground, or in the middle of a jump.
func hold_at(at: Vector3) -> float:
	var low: Vector3 = foot()
	var up: float = at.y - low.y
	if up < -0.6 or up > height + 0.2 or Vector2(at.x - low.x, at.z - low.z).length() > REACH:
		return -1.0
	return clampf(up, 0.0, height - 0.25)


func is_at_top(at: Vector3) -> bool:
	var high: Vector3 = top()
	return absf(at.y - high.y) < 0.8 and Vector2(at.x - high.x, at.z - high.z).length() < 1.1
