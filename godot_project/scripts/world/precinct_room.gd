class_name PrecinctRoom
extends Node3D
## The coat-check: two hundred hooks, a half door with a counter, three desks, a case board on the back of a mattress box, and a fern. It belongs at the origin.

const ROOM: AABB = AABB(Vector3(-6.4, 0.0, -4.4), Vector3(12.8, 3.2, 8.8))
const F: float = 0.0

var _batch: StaticBatch


func _ready() -> void:
	_batch = StaticBatch.new()
	add_child(_batch)
	_shell()
	_coats()
	_desks()
	_board()
	_corner()
	_batch.commit("precinct")
	CloseLook.at(self, "look_board", Vector3(6.2, 1.65, -1.4), 0.75)
	CloseLook.at(self, "look_coats", Vector3(-3.2, 1.7, 4.2), 0.8)
	CloseLook.at(self, "look_statements", Vector3(0.62, 0.72, -0.55), 0.2)
	CloseLook.at(self, "look_machine", Vector3(-5.95, 1.1, 1.75), 0.32)


func _shell() -> void:
	var a: Vector3 = ROOM.position
	var b: Vector3 = ROOM.end
	_batch.block(Vector3(a.x, F - 0.3, a.z), Vector3(b.x, F, b.z), PBRMaterialLibrary.material("tile", Color("9a8f7c")), "tile", 0.0)
	var brick: Material = PBRMaterialLibrary.material("plaster")
	for wall: Array in [[a.x - 0.3, a.z - 0.3, b.x + 0.3, a.z], [a.x - 0.3, b.z, b.x + 0.3, b.z + 0.3], [a.x - 0.3, a.z, a.x, b.z], [b.x, a.z, b.x + 0.3, b.z]]:
		_batch.block(Vector3(wall[0], F - 0.3, wall[1]), Vector3(wall[2], b.y + 0.2, wall[3]), brick)
	_batch.block(Vector3(a.x, b.y, a.z), Vector3(b.x, b.y + 0.2, b.z), brick)
	RoomKit.paper(_batch, ROOM, RoomKit.paint(Color("8c8a70"), 0.85), RoomKit.paint(Color("3f4a3c"), 0.6), PBRMaterialLibrary.material("stucco", Color("a8a292")))
	# Pipes along the ceiling, and two windows with the blinds down and a street lamp behind them.
	for z: float in [-3.9, -3.6]:
		_batch.bar(Vector3(a.x, 2.98, z), Vector3(b.x, 2.98, z), 0.05, PBRMaterialLibrary.material("metal", Color("8a8a80")))
	for x: float in [-3.6, 2.4]:
		_batch.box(Vector3(x - 0.75, 1.15, a.z + 0.02), Vector3(x + 0.75, 2.55, a.z + 0.05), PBRMaterialLibrary.glow(Color("d9a060"), 0.35), 0.0)
		for i: int in 19:
			_batch.turned_box(Vector3(x, 1.2 + i * 0.072, a.z + 0.1), Vector3(1.5, 0.055, 0.004), Vector3(0.5, 0, 0), RoomKit.paint(Color("a89f84"), 0.6), 0.0)
		for frame: Array in [[x - 0.85, 1.05, x - 0.75, 2.65], [x + 0.75, 1.05, x + 0.85, 2.65], [x - 0.85, 2.55, x + 0.85, 2.65], [x - 0.9, 1.0, x + 0.9, 1.1]]:
			_batch.box(Vector3(frame[0], frame[1], a.z + 0.02), Vector3(frame[2], frame[3], a.z + 0.12), RoomKit.wood(Color("6a4e38")), 0.008)
	# The way out: a door with wired glass in it and the wrong side of the lettering.
	_batch.block(Vector3(4.05, F, b.z - 0.1), Vector3(5.15, 2.2, b.z - 0.04), RoomKit.wood(Color("6a4a34")), "wood", 0.01)
	_batch.box(Vector3(4.25, 1.15, b.z - 0.115), Vector3(4.95, 2.0, b.z - 0.095), PBRMaterialLibrary.glow(Color("7f95a8"), 0.25), 0.0)
	for x: float in [3.95, 5.15]:
		_batch.box(Vector3(x, F, b.z - 0.14), Vector3(x + 0.1, 2.3, b.z), RoomKit.wood(Color("4d3626")), 0.008)
	_batch.box(Vector3(3.95, 2.2, b.z - 0.14), Vector3(5.25, 2.32, b.z), RoomKit.wood(Color("4d3626")), 0.008)
	RoomKit.words(_batch, "TASK FORCE\n(TEMPORARY)", Vector3(4.6, 1.6, b.z - 0.122), PI, 0.11, INK_ON_GLASS)
	RoomKit.pendant(_batch, Vector3(-1.9, 2.25, -2.2), b.y, Color("ffd9a0"), 2.6, 5.5)
	RoomKit.pendant(_batch, Vector3(1.9, 2.25, -0.4), b.y, Color("ffe0b0"), 2.0, 5.0)
	RoomKit.pendant(_batch, Vector3(4.4, 2.5, 2.2), b.y, Color("ffcf94"), 1.3, 4.6, Color("6a2420"))
	RoomKit.pendant(_batch, Vector3(-4.2, 2.5, 2.0), b.y, Color("d8d4b4"), 2.2, 5.4, Color(0, 0, 0, 0))
	RoomKit.clock(_batch, Vector3(-0.6, 2.35, a.z + 0.05), 0.0)


const INK_ON_GLASS: Color = Color("1a1512")


## Rows of hooks down the south side, with numbers, a rail, and the half door that people still hand their coats over.
func _coats() -> void:
	var back: float = ROOM.end.z
	var iron: Material = PBRMaterialLibrary.material("metal")
	for row: int in 2:
		var y: float = 1.55 + row * 0.42
		_batch.box(Vector3(-6.2, y - 0.05, back - 0.1), Vector3(-0.4, y + 0.05, back - 0.05), RoomKit.wood(Color("6b4a34")), 0.006)
		for i: int in 25:
			var x: float = -6.05 + i * 0.23
			_batch.bar(Vector3(x, y, back - 0.1), Vector3(x, y - 0.05, back - 0.2), 0.007, iron)
			_batch.bar(Vector3(x, y - 0.05, back - 0.2), Vector3(x, y + 0.01, back - 0.23), 0.007, iron)
			if i % 5 == 0:
				RoomKit.words(_batch, str(i + 1 + row * 25), Vector3(x, y + 0.028, back - 0.105), PI, 0.035, Color("d8c48a"))
	# One umbrella.
	_batch.bar(Vector3(-5.13, 1.46, back - 0.2), Vector3(-5.13, 0.75, back - 0.16), 0.028, PBRMaterialLibrary.plain(Color("16181c"), 0.8))
	# The counter.
	RoomKit.counter(_batch, Vector3(-0.1, F, 2.4), Vector3(2.9, 1.02, 2.9), RoomKit.wood(Color("6b4a34")), RoomKit.wood(Color("a2744c")))
	RoomKit.poster(_batch, Vector3(1.4, 0.55, 2.39), PI, Vector2(0.9, 0.42), PackedStringArray(["COATS", "Not responsible for contents, or for coats"]), Color("cdbf98"))
	for i: int in 6:
		_batch.turned_box(Vector3(0.4 + i * 0.09, 1.024 + i * 0.002, 2.62), Vector3(0.07, 0.002, 0.045), Vector3(0, i * 0.35, 0), PBRMaterialLibrary.plain(Color("b8543c"), 0.9), 0.0)
	RoomKit.poster(_batch, Vector3(1.5, 1.95, back - 0.03), PI, Vector2(0.62, 0.84), PackedStringArray(["LOST", "one glove, left", "one glove, right", "(not a pair)", "Ask at desk"]))
	RoomKit.poster(_batch, Vector3(2.45, 1.9, back - 0.03), PI, Vector2(0.56, 0.74), PackedStringArray(["POTLUCK", "canceled", "Nobody brought a pot"]), Color("d8c9a0"), RoomKit.INK, 0.04)


## The Captain's under the good lamp, the one with the file on it in the middle, and Miles's, which has the good chair.
func _desks() -> void:
	for desk: Array in [[Vector3(-1.9, F, -2.6), 0.0], [Vector3(1.1, F, -0.75), 0.0], [Vector3(-4.6, F, -1.0), PI * 0.5]]:
		var turn: Basis = Basis(Vector3.UP, desk[1])
		PropLoader.spawn("doctor_desk", _batch, _desk, Transform3D(turn, desk[0]))
		var shape: BoxShape3D = BoxShape3D.new()
		shape.size = Vector3(1.55, 0.62, 0.72)
		_batch.solid_shape(shape, Transform3D(turn, (desk[0] as Vector3) + Vector3.UP * 0.31), "metal")
	for lamp: Vector3 in [Vector3(-2.45, F + 0.62, -2.75), Vector3(1.65, F + 0.62, -0.9)]:
		_batch.add_arrays(MeshKit.lathe_arrays(PackedVector2Array([Vector2(0, 0), Vector2(0.08, 0), Vector2(0.08, 0.015), Vector2(0.012, 0.03), Vector2(0.012, 0.3), Vector2(0, 0.3)]), 16), RoomKit.brass(), Transform3D(Basis.IDENTITY, lamp))
		_batch.turned_box(lamp + Vector3(0.03, 0.32, 0.03), Vector3(0.24, 0.05, 0.11), Vector3(0.2, 0, 0), PBRMaterialLibrary.glow(Color("3f7a52"), 0.7), 0.02)
	# Statements on the middle desk, squared off by somebody who sews.
	for i: int in 3:
		_batch.turned_box(Vector3(0.62, F + 0.622 + i * 0.003, -0.6), Vector3(0.2, 0.002, 0.28), Vector3(0, i * 0.02, 0), PBRMaterialLibrary.plain(Color("d2cbb4"), 0.95), 0.0)
	# Miles has it in boxes, and the boxes have numbers.
	for i: int in 4:
		var at: Vector3 = Vector3(-6.0 + (i % 2) * 0.03, F + (i / 2) * 0.32, -3.4 + (i % 2) * 0.5)
		_batch.block(at + Vector3(-0.2, 0, -0.2), at + Vector3(0.22, 0.31, 0.2), RoomKit.paint(Color("a08a62"), 0.9), "wood", 0.01)
		RoomKit.words(_batch, "%d-%d" % [i * 40 + 1, i * 40 + 40], at + Vector3(0.226, 0.17, 0), PI * 0.5, 0.075, RoomKit.INK)
	PropLoader.spawn("doctor_stool", _batch, StandIns.nothing, Transform3D(Basis.IDENTITY, Vector3(1.0, F, -1.75)))
	for chair: Array in [[Vector3(-1.4, F, -1.55), PI], [Vector3(-5.45, F, -1.0), PI * 0.5], [Vector3(3.4, F, -3.9), 0.0], [Vector3(4.1, F, -3.9), 0.0]]:
		PropLoader.spawn("waiting_chair", _batch, StandIns.nothing, Transform3D(Basis(Vector3.UP, chair[1]), chair[0]))
	for x: float in [3.4, 4.1]:
		_batch.solid(Vector3(x - 0.22, F, -4.15), Vector3(x + 0.22, 0.47, -3.7), "wood")


static func _desk(into: Node3D) -> void:
	into.add_child(MeshKit.instance(MeshKit.box(Vector3(1.55, 0.62, 0.7), 0.02), PBRMaterialLibrary.material("metal", Color("6a7068")), Vector3(0, 0.31, 0)))


## East wall. The back of a mattress box, a street map, three posters with nothing on them but a word and a date, and string.
func _board() -> void:
	var x: float = ROOM.end.x - 0.03
	_batch.box(Vector3(x - 0.05, 0.75, -3.0), Vector3(x, 2.55, 0.2), RoomKit.paint(Color("9a7c50"), 0.95), 0.0)
	RoomKit.poster(_batch, Vector3(x - 0.056, 1.6, -1.35), -PI * 0.5, Vector2(0.95, 0.7), PackedStringArray(["COAL STREET", "one block, both sides"]), Color("bdb79c"))
	var pins: Array[Vector3] = [Vector3(x - 0.07, 2.2, -2.6), Vector3(x - 0.07, 2.25, -1.75), Vector3(x - 0.07, 2.2, -0.95)]
	var months: Array[String] = ["SEPTEMBER", "OCTOBER", "NOVEMBER"]
	for i: int in 3:
		RoomKit.poster(_batch, pins[i] + Vector3(0.012, -0.2, 0), -PI * 0.5, Vector2(0.36, 0.48), PackedStringArray(["MISSING", months[i], "", "Please ring"]), Color("d8d0b8"), Color("4a1614"), 0.03 * (i - 1))
		_batch.bar(pins[i], Vector3(x - 0.07, 1.6, -1.35 + (i - 1) * 0.2), 0.0025, PBRMaterialLibrary.plain(Color("8a2420"), 0.9))
	RoomKit.poster(_batch, Vector3(x - 0.056, 1.15, -2.55), -PI * 0.5, Vector2(0.42, 0.3), PackedStringArray(["2 AM", "2 AM", "2 AM"]), Color("d2c9a8"), RoomKit.INK, -0.05)
	RoomKit.poster(_batch, Vector3(x - 0.056, 1.2, -0.3), -PI * 0.5, Vector2(0.4, 0.4), PackedStringArray(["WHITE VAN?", "whose", "whose", "WHOSE"]), Color("d2c9a8"), Color("2c3350"), 0.04)


## A coffee machine that sounds like plumbing, a police radio, cabinets, the fern.
func _corner() -> void:
	var west: float = ROOM.position.x
	_batch.block(Vector3(west + 0.05, F, 1.3), Vector3(west + 0.7, 0.82, 2.2), RoomKit.wood(Color("7a5a40")), "wood", 0.015)
	_batch.box(Vector3(west + 0.2, 0.82, 1.55), Vector3(west + 0.58, 1.3, 1.95), PBRMaterialLibrary.plain(Color("1f2022"), 0.35), 0.03)
	_batch.box(Vector3(west + 0.57, 1.2, 1.6), Vector3(west + 0.585, 1.27, 1.9), PBRMaterialLibrary.glow(Color("c8452a"), 1.2), 0.0)
	_batch.add_arrays(MeshKit.lathe_arrays(PackedVector2Array([Vector2(0, 0), Vector2(0.075, 0), Vector2(0.085, 0.1), Vector2(0.05, 0.16), Vector2(0.045, 0.16), Vector2(0, 0.02)]), 18), PBRMaterialLibrary.plain(Color("3a2416"), 0.08), Transform3D(Basis.IDENTITY, Vector3(west + 0.45, 0.86, 1.75)))
	for z: float in [1.4, 2.08]:
		RoomKit.cup(_batch, Vector3(west + 0.45, 0.82, z))
	for i: int in 3:
		var z0: float = -2.55 + i * 0.52
		var green: Material = PBRMaterialLibrary.material("metal", Color("7c8a78"))
		_batch.block(Vector3(5.85, F, z0 + 3.6), Vector3(6.35, 1.35, z0 + 4.08), green, "metal", 0.01)
		for drawer: int in 4:
			_batch.box(Vector3(5.835, 0.08 + drawer * 0.32, z0 + 3.63), Vector3(5.85, 0.36 + drawer * 0.32, z0 + 4.05), green, 0.006)
			_batch.box(Vector3(5.815, 0.2 + drawer * 0.32, z0 + 3.76), Vector3(5.835, 0.23 + drawer * 0.32, z0 + 3.92), RoomKit.brass(), 0.004)
	PropLoader.spawn("radio_set", _batch, StandIns.nothing, Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(6.05, 1.35, 1.3)))
	# The fern is older than anybody in the room but one.
	var pot: Vector3 = Vector3(-3.3, F, -3.75)
	_batch.add_arrays(MeshKit.lathe_arrays(PackedVector2Array([Vector2(0, 0), Vector2(0.15, 0), Vector2(0.21, 0.34), Vector2(0.19, 0.34), Vector2(0, 0.3)]), 20), RoomKit.paint(Color("8a4a30"), 0.8), Transform3D(Basis.IDENTITY, pot))
	_batch.solid(pot + Vector3(-0.2, 0, -0.2), pot + Vector3(0.2, 0.36, 0.2), "tile")
	for i: int in 26:
		var turn: float = i * 2.4
		var out: Vector3 = Vector3(cos(turn), 0, sin(turn))
		var from: Vector3 = pot + Vector3.UP * 0.32
		var top: Vector3 = from + out * (0.16 + (i % 5) * 0.03) + Vector3.UP * (0.26 + (i % 4) * 0.07)
		_batch.bar(from, top, 0.005, RoomKit.paint(Color("39502c"), 0.8))
		_batch.turned_box(top + out * 0.1 + Vector3.DOWN * 0.05, Vector3(0.3, 0.004, 0.07), Vector3(0, -turn, -0.55), RoomKit.paint(Color("46602f") if i % 3 else Color("6a6a34"), 0.8), 0.0)
	RoomKit.picture(_batch, Vector3(ROOM.position.x + 0.05, 1.85, -1.0), PI * 0.5, Vector2(0.75, 0.5), 1)
	RoomKit.poster(_batch, Vector3(ROOM.position.x + 0.05, 1.8, 0.25), PI * 0.5, Vector2(0.5, 0.7), PackedStringArray(["BE SEEN", "BE SAFE", "", "The Mayor's Office"]), Color("9fb0c4"), Color("1c2a44"))
