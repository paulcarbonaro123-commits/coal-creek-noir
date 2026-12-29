class_name PineLine
extends Node3D
## Two seats up two pines, a ladder to the first, and a wire between them, over the creek. Somebody used it to watch the road. No gloves needed: the ladder is a ladder.

var perches: Array[SpirePerch] = []
var wire: WalkWire


func _ready() -> void:
	var batch: StaticBatch = StaticBatch.new()
	add_child(batch)
	for i: int in CampLayout.SEATS.size():
		var foot: Vector3 = CampLayout.SEATS[i][0]
		foot.y = CampLayout.height(foot.x, foot.z)
		var tall: float = CampLayout.SEATS[i][1]
		batch.add_arrays(MeshKit.lathe_arrays(PackedVector2Array([Vector2(0.27, -0.3), Vector2(0.21, 1.2), Vector2(0.15, tall), Vector2(0.09, tall + 3.6), Vector2(0, tall + 3.7)]), 16), PBRMaterialLibrary.material("bark"), Transform3D(Basis.IDENTITY, foot))
		batch.solid(foot + Vector3(-0.17, 0, -0.17), foot + Vector3(0.17, tall - 0.4, 0.17), "wood")
		# Branches somebody sawed off to get up here, and the ones he left.
		for stub: int in 9:
			var turn: float = stub * 2.4
			var y: float = 1.8 + stub * 0.62
			batch.bar(foot + Vector3.UP * y, foot + Vector3(cos(turn) * 0.42, y + 0.1, sin(turn) * 0.42), 0.022, PBRMaterialLibrary.material("bark"))
		PropLoader.scatter("pine", batch, [Transform3D(Basis.IDENTITY.scaled(Vector3(0.62, 0.62, 0.62)), foot + Vector3.UP * (tall + 2.5))])
		var perch: SpirePerch = SpirePerch.new()
		perch.position = foot + Vector3(0, tall, 0.62)
		add_child(perch)
		perches.append(perch)
		for side: float in [-0.3, 0.3]:
			batch.bar(foot + Vector3(side * 0.4, tall - 0.75, 0.12), foot + Vector3(side, tall - 0.08, 0.95), 0.03, PBRMaterialLibrary.material("bark"))
		var ladder: Climbable = Climbable.new()
		ladder.look = Climbable.Look.LADDER
		ladder.needs_gloves = false
		ladder.height = tall - 1.0
		ladder.position = foot + Vector3(0, 0, 0.24)
		ladder.perch = perch
		add_child(ladder)
	batch.commit("seats")
	wire = WalkWire.new()
	wire.from = perches[0].position
	wire.to = perches[1].position
	wire.sag = 0.7
	wire.from_perch = perches[0]
	wire.to_perch = perches[1]
	add_child(wire)
	for perch: SpirePerch in perches:
		perch.wires.append(wire)
