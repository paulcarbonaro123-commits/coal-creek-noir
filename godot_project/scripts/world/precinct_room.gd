class_name PrecinctRoom
extends Node3D
## The coat-check: two hundred hooks, a half door with a counter, three wooden desks, cork on the back of a mattress box, a radiator, blinds, and a fern. It belongs at the origin.

const ROOM: AABB = AABB(Vector3(-6.4, 0.0, -4.4), Vector3(12.8, 3.2, 8.8))
const F: float = 0.0
## How high the desks are.
const TOP: float = 0.74

var _batch: StaticBatch


func _ready() -> void:
	_batch = StaticBatch.new()
	add_child(_batch)
	_shell()
	_coats()
	_desks()
	_board()
	_corner()
	_radiator(Vector3(2.4, F, ROOM.position.z + 0.2))
	_papers()
	_batch.commit("precinct")
	CloseLook.at(self, "look_board", Vector3(6.2, 1.65, -1.4), 0.75)
	CloseLook.at(self, "look_coats", Vector3(-3.2, 1.7, 4.2), 0.8)
	CloseLook.at(self, "look_statements", Vector3(0.62, TOP + 0.1, -0.55), 0.2)
	CloseLook.at(self, "look_machine", Vector3(-5.95, 1.1, 1.75), 0.32)
	CloseLook.at(self, "look_radiator", Vector3(2.4, 0.5, -4.1), 0.45)


func _shell() -> void:
	var a: Vector3 = ROOM.position
	var b: Vector3 = ROOM.end
	_batch.block(Vector3(a.x, F - 0.3, a.z), Vector3(b.x, F, b.z), PBRMaterialLibrary.material("wood", Color("a87c58")), "wood", 0.0)
	var brick: Material = PBRMaterialLibrary.material("plaster")
	for wall: Array in [[a.x - 0.3, a.z - 0.3, b.x + 0.3, a.z], [a.x - 0.3, b.z, b.x + 0.3, b.z + 0.3], [a.x - 0.3, a.z, a.x, b.z], [b.x, a.z, b.x + 0.3, b.z]]:
		_batch.block(Vector3(wall[0], F - 0.3, wall[1]), Vector3(wall[2], b.y + 0.2, wall[3]), brick)
	_batch.block(Vector3(a.x, b.y, a.z), Vector3(b.x, b.y + 0.2, b.z), brick)
	RoomKit.paper(_batch, ROOM, RoomKit.paint(Color("b09a70"), 0.85), RoomKit.wood(Color("7a5438")), PBRMaterialLibrary.material("stucco", Color("b8a888")))
	# Pipes along the ceiling, and two windows with the blinds down and a street lamp behind them.
	for z: float in [-3.9, -3.6]:
		_batch.bar(Vector3(a.x, 2.98, z), Vector3(b.x, 2.98, z), 0.05, PBRMaterialLibrary.material("metal", Color("8a8a80")))
	for x: float in [-3.6, 2.4]:
		_batch.box(Vector3(x - 0.75, 1.15, a.z + 0.02), Vector3(x + 0.75, 2.55, a.z + 0.05), PBRMaterialLibrary.glow(Color("e8a050"), 0.6), 0.0)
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
	RoomKit.pendant(_batch, Vector3(-1.9, 2.25, -2.2), b.y, Color("ffcf90"), 3.6, 6.5)
	RoomKit.pendant(_batch, Vector3(1.1, 2.2, -0.5), b.y, Color("ffd49a"), 3.4, 6.0)
	RoomKit.pendant(_batch, Vector3(4.4, 2.5, 2.2), b.y, Color("ffc888"), 2.2, 5.4, Color("6a2420"))
	RoomKit.pendant(_batch, Vector3(-4.2, 2.5, 2.0), b.y, Color("ffd8a0"), 2.8, 6.0, Color(0, 0, 0, 0))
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
		PropLoader.spawn("precinct_desk", _batch, _desk, Transform3D(turn, desk[0]))
		var shape: BoxShape3D = BoxShape3D.new()
		shape.size = Vector3(1.55, TOP, 0.78)
		_batch.solid_shape(shape, Transform3D(turn, (desk[0] as Vector3) + Vector3.UP * TOP * 0.5), "wood")
	for lamp: Vector3 in [Vector3(-2.45, F + TOP, -2.75), Vector3(1.65, F + TOP, -0.9)]:
		_batch.add_arrays(MeshKit.lathe_arrays(PackedVector2Array([Vector2(0, 0), Vector2(0.08, 0), Vector2(0.08, 0.015), Vector2(0.012, 0.03), Vector2(0.012, 0.3), Vector2(0, 0.3)]), 16), RoomKit.brass(), Transform3D(Basis.IDENTITY, lamp))
		_batch.turned_box(lamp + Vector3(0.03, 0.32, 0.03), Vector3(0.24, 0.05, 0.11), Vector3(0.2, 0, 0), PBRMaterialLibrary.glow(Color("3f7a52"), 0.7), 0.02)
	# Statements on the middle desk, squared off by somebody who sews.
	for i: int in 3:
		_batch.turned_box(Vector3(0.62, F + TOP + 0.002 + i * 0.003, -0.6), Vector3(0.2, 0.002, 0.28), Vector3(0, i * 0.02, 0), PBRMaterialLibrary.plain(Color("d2cbb4"), 0.95), 0.0)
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
	var oak: Material = RoomKit.wood(Color("9a6840"))
	var dark: Material = RoomKit.wood(Color("6e4628"))
	for piece: Array in [
			[Vector3(1.55, 0.04, 0.78), Vector3(0, TOP - 0.02, 0), oak], [Vector3(1.4, 0.5, 0.025), Vector3(0, 0.44, -0.3), dark], [Vector3(0.6, 0.09, 0.03), Vector3(0, TOP - 0.09, 0.31), oak],
			[Vector3(0.4, TOP - 0.1, 0.66), Vector3(-0.53, (TOP - 0.1) * 0.5 + 0.06, 0), dark], [Vector3(0.4, TOP - 0.1, 0.66), Vector3(0.53, (TOP - 0.1) * 0.5 + 0.06, 0), dark],
			[Vector3(0.43, 0.06, 0.69), Vector3(-0.53, 0.03, 0), oak], [Vector3(0.43, 0.06, 0.69), Vector3(0.53, 0.03, 0), oak]]:
		into.add_child(MeshKit.instance(MeshKit.box(piece[0], 0.008), piece[2], piece[1]))
	for side: float in [-0.53, 0.53]:
		for i: int in 3:
			var y: float = 0.17 + i * 0.2
			into.add_child(MeshKit.instance(MeshKit.box(Vector3(0.34, 0.175, 0.02), 0.006), oak, Vector3(side, y, 0.336)))
			into.add_child(MeshKit.instance(MeshKit.box(Vector3(0.1, 0.018, 0.022), 0.005), RoomKit.brass(), Vector3(side, y + 0.02, 0.352)))


## Cast iron, ten sections, under the window. It hums, and now and then it knocks: that part is the scene's.
func _radiator(at: Vector3) -> void:
	var iron: Material = RoomKit.paint(Color("a89c84"), 0.5)
	for i: int in 11:
		_batch.turned_box(at + Vector3(-0.55 + i * 0.11, 0.46, 0), Vector3(0.07, 0.66, 0.15), Vector3.ZERO, iron, 0.03)
	for y: float in [0.2, 0.72]:
		_batch.bar(at + Vector3(-0.62, y, 0), at + Vector3(0.62, y, 0), 0.028, iron)
	for x: float in [-0.55, 0.55]:
		_batch.box(at + Vector3(x - 0.03, 0, -0.06), at + Vector3(x + 0.03, 0.16, 0.06), iron, 0.01)
	_batch.bar(at + Vector3(0.62, 0.2, 0), at + Vector3(0.74, 0.2, 0), 0.022, RoomKit.brass())
	_batch.bar(at + Vector3(0.74, 0, 0), at + Vector3(0.74, 0.3, 0), 0.022, iron)
	_batch.solid(at + Vector3(-0.62, 0, -0.1), at + Vector3(0.78, 0.82, 0.1), "metal")
	var hum: AudioStreamPlayer3D = SoundBank.make_speaker("radiator", -15.0, 12.0)
	hum.position = at + Vector3.UP * 0.4
	add_child(hum)
	hum.play()


## Everything that a building with nine working bulbs still has to fill in.
func _papers() -> void:
	var sheet: Array[Material] = [PBRMaterialLibrary.plain(Color("d2cbb4"), 0.95), PBRMaterialLibrary.plain(Color("c8b890"), 0.95), PBRMaterialLibrary.plain(Color("b9a684"), 0.9)]
	# [where, how many, how far round]
	for pile: Array in [[Vector3(-1.4, TOP, -2.7), 9, 0.2], [Vector3(-1.95, TOP, -2.4), 3, -0.3], [Vector3(-4.75, TOP, -1.5), 12, 1.5], [Vector3(-4.4, TOP, -0.55), 5, 1.2], [Vector3(0.62, TOP, -0.95), 6, 0.1],
			[Vector3(6.1, 1.35, 2.2), 14, 0.1], [Vector3(6.1, 0, 0.7), 22, 0.2], [Vector3(6.1, 0, 0.35), 15, -0.1], [Vector3(2.3, 1.02, 2.65), 8, 0.3], [Vector3(-6.05, 0, -0.1), 26, 1.5]]:
		for i: int in int(pile[1]):
			var askew: float = sin(i * 2.7) * 0.09
			_batch.turned_box((pile[0] as Vector3) + Vector3(sin(i * 1.9) * 0.012, 0.007 + i * 0.013, cos(i * 2.3) * 0.012), Vector3(0.22, 0.012, 0.3), Vector3(0, float(pile[2]) + askew, 0), sheet[i % 3], 0.0)
	for mug: Array in [[Vector3(-2.15, TOP, -2.45), Color("7a2a24")], [Vector3(-4.35, TOP, -1.25), Color("2f4a5a")], [Vector3(1.35, TOP, -0.95), Color("c9c2b0")], [Vector3(0.3, 1.02, 2.8), Color("3d5a3a")]]:
		RoomKit.cup(_batch, mug[0], mug[1])
	# A rug that was somebody's hall.
	_batch.box(Vector3(-3.3, 0.001, -1.7), Vector3(-0.4, 0.012, 0.6), RoomKit.paint(Color("5a2420"), 0.97), 0.0)
	_batch.box(Vector3(-3.15, 0.002, -1.55), Vector3(-0.55, 0.014, 0.45), RoomKit.paint(Color("7a4a30"), 0.97), 0.0)
	_batch.box(Vector3(-2.95, 0.003, -1.35), Vector3(-0.75, 0.016, 0.25), RoomKit.paint(Color("4a2a2c"), 0.97), 0.0)
	RoomKit.poster(_batch, Vector3(0.7, 1.85, ROOM.position.z + 0.05), 0.0, Vector2(0.5, 0.68), PackedStringArray(["LIGHTS", "that work: 9", "", "Do not touch", "the fern"]))


## East wall. Cork tiles glued to the back of a mattress box and framed with door trim, a street map, three posters with nothing on them but a word and a date, and string.
func _board() -> void:
	var x: float = ROOM.end.x - 0.03
	_batch.box(Vector3(x - 0.04, 0.75, -3.0), Vector3(x, 2.55, 0.2), RoomKit.paint(Color("8a6c44"), 0.95), 0.0)
	var cork: Array[Color] = [Color("a87c48"), Color("9c7040"), Color("b0844e")]
	for row: int in 4:
		for i: int in 7:
			_batch.box(Vector3(x - 0.05, 0.76 + row * 0.447, -2.99 + i * 0.454), Vector3(x - 0.04, 1.2 + row * 0.447, -2.542 + i * 0.454), RoomKit.paint(cork[(row * 2 + i) % 3], 0.98), 0.0)
	for trim: Array in [[0.68, -3.08, 0.76, 0.28], [2.54, -3.08, 2.62, 0.28], [0.68, -3.08, 2.62, -3.0], [0.68, 0.2, 2.62, 0.28]]:
		_batch.box(Vector3(x - 0.075, trim[0], trim[1]), Vector3(x, trim[2], trim[3]), RoomKit.wood(Color("7a5438")), 0.01)
	RoomKit.pendant(_batch, Vector3(x - 1.3, 2.6, -1.4), ROOM.end.y, Color("ffd098"), 1.8, 3.6)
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
