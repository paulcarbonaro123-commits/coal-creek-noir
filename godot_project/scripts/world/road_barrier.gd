class_name RoadBarrier
extends StaticBody3D
## Sawhorses, sandbags and a sign, right across a road, until a step of the case is behind him. Then somebody has moved them to the side, and nobody saw who. The node is in the middle of the
## road, with the road going along its Z.

@export var after: String = "chat"
@export var width: float = 8.0
@export var line: String = "road_closed"
@export var thought: String = "mulberry_open"
@export var sign_words: PackedStringArray = PackedStringArray(["ROAD CLOSED", "till further road"])

var open: bool = false

var _horses: Array[Node3D] = []
var _shape: CollisionShape3D
var _look: CloseLook


func _ready() -> void:
	collision_layer = 1
	set_meta(&"surface", "wood")
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(width, 2.6, 0.7)
	_shape = CollisionShape3D.new()
	_shape.shape = box
	_shape.position.y = 1.3
	add_child(_shape)
	var white: Material = RoomKit.paint(Color("c8c4b4"), 0.7)
	var orange: Material = RoomKit.paint(Color("c85a22"), 0.7)
	for i: int in 3:
		var horse: Node3D = Node3D.new()
		horse.position = Vector3((i - 1) * width / 3.0, 0, 0)
		horse.rotation.y = 0.06 * (i - 1)
		add_child(horse)
		_horses.append(horse)
		var batch: StaticBatch = StaticBatch.new()
		horse.add_child(batch)
		for y: float in [0.62, 1.0]:
			for k: int in 6:
				var wide: float = (width / 3.0 - 0.3) / 6.0
				var x: float = -width / 6.0 + 0.15 + k * wide
				batch.box(Vector3(x, y, -0.02), Vector3(x + wide, y + 0.2, 0.02), orange if (k + i) % 2 == 0 else white, 0.0)
		for x: float in [-width / 6.0 + 0.3, width / 6.0 - 0.3]:
			for lean: float in [-1.0, 1.0]:
				batch.bar(Vector3(x, 1.2, 0), Vector3(x, 0, lean * 0.32), 0.03, white)
			batch.turned_box(Vector3(x, 0.09, 0.0), Vector3(0.46, 0.18, 0.3), Vector3(0, x, 0), RoomKit.paint(Color("8a7a5a"), 1.0), 0.07)
			batch.add_arrays(MeshKit.lathe_arrays(PackedVector2Array([Vector2(0, 0), Vector2(0.07, 0.0), Vector2(0.08, 0.08), Vector2(0, 0.14)]), 14), PBRMaterialLibrary.glow(Color("ff9a30"), 2.0), Transform3D(Basis.IDENTITY, Vector3(x, 1.22, 0)))
		if i == 1:
			RoomKit.poster(batch, Vector3(0, 1.62, 0.03), 0.0, Vector2(1.5, 0.7), Array(sign_words), Color("d8882c"), Color("1a1512"))
			RoomKit.poster(batch, Vector3(0, 1.62, -0.03), PI, Vector2(1.5, 0.7), Array(sign_words), Color("d8882c"), Color("1a1512"))
		batch.commit("sawhorse")
	_look = CloseLook.at(self, line, Vector3(0, 1.3, 0), 0.5)
	CaseState.marked.connect(func(id: String) -> void:
		if id == after:
			_move_aside())
	if CaseState.marks.has(after):
		_move_aside()


func _move_aside() -> void:
	if open:
		return
	open = true
	_look.enabled = false
	_shape.set_deferred(&"disabled", true)
	for i: int in _horses.size():
		_horses[i].position = Vector3(width * 0.5 - 0.4 - i * 0.25, 0, -1.4 - i * 0.35)
		_horses[i].rotation.y = PI * 0.5 + 0.1 * i
	var step_in: ThoughtSpot = ThoughtSpot.new()
	step_in.thought = thought
	step_in.radius = 4.0
	add_child(step_in)
