class_name WaterTank
extends Node3D
## A wooden water tank on iron legs, on the roof of the liquor store. The only way onto its deck is a long iced wire. The ladder is for coming down.

const HALF: float = 1.6
const LADDER: float = 3.7

var ladder: Climbable


func _ready() -> void:
	var foot: Vector3 = StreetLayout.TANK[0]
	var deck: float = StreetLayout.TANK[1]
	var batch: StaticBatch = StaticBatch.new()
	add_child(batch)
	var iron: Material = PBRMaterialLibrary.material("rust")
	var wood: Material = PBRMaterialLibrary.material("wood", Color("8f8473"))
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			batch.bar(foot + Vector3(x * 1.75, 0, z * 1.75), Vector3(foot.x + x * 1.35, deck - 0.12, foot.z + z * 1.35), 0.07, iron)
			batch.solid(foot + Vector3(x * 1.6 - 0.12, 0, z * 1.6 - 0.12), foot + Vector3(x * 1.6 + 0.12, 2.4, z * 1.6 + 0.12), "metal")
	for lift: Array in [[0.4, 2.6, 1.72, 1.6], [2.6, 4.8, 1.6, 1.48]]:
		for side: float in [-1.0, 1.0]:
			batch.bar(foot + Vector3(-lift[2], lift[0], side * lift[2]), foot + Vector3(lift[3], lift[1], side * lift[3]), 0.022, iron)
			batch.bar(foot + Vector3(side * lift[2], lift[0], lift[2]), foot + Vector3(side * lift[3], lift[1], -lift[3]), 0.022, iron)
	batch.block(Vector3(foot.x - HALF, deck - 0.12, foot.z - HALF), Vector3(foot.x + HALF, deck, foot.z + HALF), wood, "wood", 0.01)
	var tank: Vector3 = Vector3(foot.x + 0.55, deck, foot.z + 0.45)
	batch.add_arrays(MeshKit.lathe_arrays(PackedVector2Array([Vector2(0, 0), Vector2(0.98, 0), Vector2(0.92, 2.3), Vector2(1.05, 2.32), Vector2(0, 3.15)]), 26), wood, Transform3D(Basis.IDENTITY, tank))
	for y: float in [0.3, 1.1, 1.95]:
		batch.add_arrays(MeshKit.lathe_arrays(PackedVector2Array([Vector2(0.985 - y * 0.026, -0.03), Vector2(1.0 - y * 0.026, 0), Vector2(0.985 - y * 0.026, 0.03)]), 26), iron, Transform3D(Basis.IDENTITY, tank + Vector3.UP * y))
	var drum: CylinderShape3D = CylinderShape3D.new()
	drum.radius = 0.96
	drum.height = 2.4
	batch.solid_shape(drum, Transform3D(Basis.IDENTITY, tank + Vector3.UP * 1.2), "wood")
	batch.commit("tank")
	ladder = Climbable.new()
	ladder.name = "Ladder"
	ladder.look = Climbable.Look.LADDER
	ladder.needs_gloves = false
	ladder.height = LADDER
	ladder.ledge = Vector3(0, LADDER + 0.05, -0.85)
	ladder.position = Vector3(foot.x - 0.9, deck - LADDER, foot.z - HALF - 0.02)
	ladder.rotation.y = PI
	add_child(ladder)
