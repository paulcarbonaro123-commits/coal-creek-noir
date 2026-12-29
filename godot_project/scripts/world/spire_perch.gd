class_name SpirePerch
extends Node3D
## The top of a utility pole, wide enough for two good shoes. It is forgiving: come down anywhere near it and he lands on it. The node sits where his feet go.

const CATCH: float = 1.05
const HAND: float = 1.9

## The wires that leave from here.
var wires: Array[WalkWire] = []


func _ready() -> void:
	var batch: StaticBatch = StaticBatch.new()
	add_child(batch)
	var wood: Material = PBRMaterialLibrary.material("painted")
	var iron: Material = PBRMaterialLibrary.material("metal")
	batch.box(Vector3(-0.17, -0.09, -1.0), Vector3(0.17, 0.0, 1.0), wood, 0.015)
	batch.box(Vector3(-0.24, -0.02, -0.24), Vector3(0.24, 0.0, 0.24), iron, 0.008)
	for z: float in [-0.85, 0.85]:
		batch.add(MeshKit.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.03, 0), Vector2(0.045, 0.03), Vector2(0.03, 0.05), Vector2(0.045, 0.08), Vector2(0.02, 0.12), Vector2(0, 0.12)]), 14), PBRMaterialLibrary.worn(Color("3f5a55"), 0.15, 0.0, 0.1), Transform3D(Basis.IDENTITY, Vector3(0, 0, z)))
		batch.bar(Vector3(0, -0.07, z * 0.8), Vector3(0, -0.75, 0), 0.02, iron)
	batch.commit("perch")
	ClimbSparkle.ring(self, Vector3.ZERO, 0.55)
	add_to_group(&"perches")


func spot() -> Vector3:
	return global_position


## The wire that runs the way he is looking, or null.
func wire_toward(direction: Vector3) -> WalkWire:
	var best: WalkWire = null
	var closest: float = 0.6
	for wire: WalkWire in wires:
		var along: float = wire.away_from(self).dot(direction)
		if along > closest:
			closest = along
			best = wire
	return best
