class_name Highline
extends Node3D
## The way across town for somebody with gloves: a perch on every utility pole, and the heavy cables between them and three roofs. One more goes a long way up, to the old water tank. All of it from StreetLayout.

var perches: Array[SpirePerch] = []
var wires: Array[WalkWire] = []


func _ready() -> void:
	for x: float in StreetLayout.POLES:
		var perch: SpirePerch = SpirePerch.new()
		perch.position = Vector3(x, StreetLayout.PERCH_Y, StreetLayout.POLE_Z)
		add_child(perch)
		perches.append(perch)
		var steps: Climbable = Climbable.new()
		steps.look = Climbable.Look.STEPS
		steps.height = StreetLayout.PERCH_Y - StreetLayout.CURB - 1.0
		steps.position = Vector3(x, StreetLayout.CURB, StreetLayout.POLE_Z)
		steps.rotation.y = PI * 0.5
		steps.perch = perch
		add_child(steps)
	for cable: Array in StreetLayout.CABLES:
		var wire: WalkWire = WalkWire.new()
		var ends: Array[Vector3] = []
		for end: Variant in [cable[0], cable[1]]:
			ends.append(perches[end].position if end is int else StreetLayout.ANCHORS[end][0])
		wire.from = ends[0]
		wire.to = ends[1]
		wire.sag = cable[2]
		wire.strain = cable[3] if cable.size() > 3 else 1.0
		if cable[0] is int:
			wire.from_perch = perches[cable[0]]
			wire.from_perch.wires.append(wire)
		else:
			wire.from_roof = StreetLayout.ANCHORS[cable[0]][1]
		if cable[1] is int:
			wire.to_perch = perches[cable[1]]
			wire.to_perch.wires.append(wire)
		else:
			wire.to_roof = StreetLayout.ANCHORS[cable[1]][1]
		add_child(wire)
		wires.append(wire)
