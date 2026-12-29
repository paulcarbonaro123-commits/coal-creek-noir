class_name ShopFittings
extends RefCounted
## The furniture of every shop on Breaker Street, and of the two on Coal Street that open again. One function each. Nothing here does anything: what can be used is a node in the scene.

const F: float = StreetLayout.CURB

var _b: StaticBatch
var _a: Vector3
var _e: Vector3
var _room: Dictionary
var _space: AABB


func _init(batch: StaticBatch, space: AABB, room: Dictionary) -> void:
	_b = batch
	_space = space
	_a = space.position
	_e = space.end
	_room = room


func fit(shop: String) -> void:
	match shop:
		"pizza": _pizza()
		"zora": _zora()
		"library": _library()
		"cone": _cone()
		"byte": _byte()
		"majestic": _majestic()
		"diner": _diner()
		"gas": _gas()


## Paper everywhere but the front.
func _walls(paper: Color, dado: Color, ceiling: Color, front: String) -> void:
	var gap: Array[Array] = [[front, _a.x, _e.x, _e.y]]
	RoomKit.paper(_b, _space, RoomKit.paint(paper, 0.85), RoomKit.paint(dado, 0.6), RoomKit.paint(ceiling, 0.9), gap)


func _lamp(x: float, z: float, y: float, color: Color, energy: float, reach: float, shade: Color = Color("2f463c")) -> void:
	RoomKit.pendant(_b, Vector3(x, y, z), _e.y, color, energy, reach, shade)


# ------------------------------------------------------------------- Sal's
func _pizza() -> void:
	_walls(Color("b89a70"), Color("6a2a1e"), Color("a89880"), "s")
	var brick: Material = PBRMaterialLibrary.material("brick_red", Color("d8a890"))
	# The oven: a brick beehive against the back wall, with a mouth.
	var o: Vector3 = Vector3(1.9, F, _a.z + 0.95)
	_b.solid(o + Vector3(-1.35, 0, -0.95), o + Vector3(1.35, 2.4, 0.95), "concrete")
	_b.box(o + Vector3(-1.35, 0, -0.95), o + Vector3(1.35, 0.95, 0.95), brick, 0.02)
	for side: float in [-1.0, 1.0]:
		_b.box(o + Vector3(minf(side * 0.6, side * 1.35), 0.95, -0.95), o + Vector3(maxf(side * 0.6, side * 1.35), 1.95, 0.95), brick, 0.02)
	_b.box(o + Vector3(-1.35, 1.45, -0.95), o + Vector3(1.35, 2.35, 0.95), brick, 0.03)
	_b.box(o + Vector3(-0.62, 0.95, -0.9), o + Vector3(0.62, 1.45, 0.4), PBRMaterialLibrary.plain(Color("0c0806"), 1.0), 0.0)
	for i: int in 9:
		var turn: float = PI * i / 8.0
		_b.turned_box(o + Vector3(cos(turn) * 0.66, 1.2 + sin(turn) * 0.3, 0.97), Vector3(0.17, 0.1, 0.1), Vector3(0, 0, turn), brick, 0.012)
	for i: int in 7:
		_b.turned_box(o + Vector3(-0.35 + i * 0.12, 1.01, -0.35 + (i % 3) * 0.12), Vector3(0.09, 0.07, 0.3), Vector3(0, i * 0.7, 0), PBRMaterialLibrary.glow(Color("ff6a22"), 2.6), 0.01)
	RoomKit.pendant(_b, o + Vector3(0, 1.25, 0.75), _e.y, Color("ff8a3c"), 2.6, 4.6, Color(0, 0, 0, 0))
	_b.box(o + Vector3(-0.7, 0.93, 0.95), o + Vector3(0.7, 0.98, 1.2), PBRMaterialLibrary.material("concrete"), 0.01)
	_b.bar(o + Vector3(1.55, 0, 0.9), o + Vector3(1.62, 2.1, 0.6), 0.018, RoomKit.wood())
	_b.turned_box(o + Vector3(1.63, 2.28, 0.57), Vector3(0.34, 0.42, 0.02), Vector3(-0.14, 0, 0), RoomKit.wood(Color("c8a478")), 0.02)
	# The counter, flour, a stack of boxes, and cheese in a shaker the size of a child's boot.
	RoomKit.counter(_b, Vector3(3.9, F, 40.9), Vector3(9.9, F + 1.0, 41.6), RoomKit.paint(Color("7a2a1e"), 0.5), PBRMaterialLibrary.material("tile", Color("e8e0d0")))
	_b.box(Vector3(4.3, F + 1.0, 41.0), Vector3(5.7, F + 1.004, 41.5), PBRMaterialLibrary.plain(Color("e8e2d4"), 1.0), 0.0)
	for i: int in 7:
		_b.turned_box(Vector3(9.3, F + 1.03 + i * 0.045, 41.25), Vector3(0.42, 0.042, 0.42), Vector3(0, i * 0.04, 0), RoomKit.paint(Color("c8b48a"), 0.95), 0.004)
	for x: float in [7.1, 7.5, 7.9]:
		_b.add_arrays(MeshKit.lathe_arrays(PackedVector2Array([Vector2(0, 0), Vector2(0.09, 0), Vector2(0.11, 0.09), Vector2(0.1, 0.09), Vector2(0, 0.05)]), 16), RoomKit.steel(), Transform3D(Basis.IDENTITY, Vector3(x, F + 1.0, 41.2)))
		_b.add(MeshKit.mound(0.09, 0.09, 0.04, int(x * 10)), RoomKit.paint([Color("a8322a"), Color("4a6a34"), Color("8a7a60")][int((x - 7.1) / 0.39)], 0.7), Transform3D(Basis.IDENTITY, Vector3(x, F + 1.06, 41.2)))
	for z: float in [43.0, 45.1]:
		RoomKit.booth(_b, Vector3(9.3, F, z), Color("6a1f1a"))
	RoomKit.booth(_b, Vector3(5.2, F, 44.9), Color("6a1f1a"))
	_lamp(9.3, 43.0, 1.95, Color("ffbe78"), 0.9, 3.0, Color("8a2a1e"))
	_lamp(9.3, 45.1, 1.95, Color("ffbe78"), 0.9, 3.0, Color("8a2a1e"))
	_lamp(6.4, 41.6, 2.3, Color("ffcf94"), 1.8, 5.0, Color("8a2a1e"))
	_lamp(4.0, 44.6, 2.4, Color("ffc488"), 1.0, 4.2, Color("8a2a1e"))
	RoomKit.picture(_b, Vector3(_e.x - 0.03, 1.9, 44.0), -PI * 0.5, Vector2(0.8, 0.54), 0)
	RoomKit.picture(_b, Vector3(6.6, 2.0, _a.z + 0.03), 0.0, Vector2(0.9, 0.6), 3)
	RoomKit.poster(_b, Vector3(8.4, 2.05, _a.z + 0.03), 0.0, Vector2(1.1, 0.8), ["SLICE  2", "WHOLE  12", "ADVICE  free", "SAL'S ADVICE  1"], Color("1f2420"), Color("e0d8c0"))
	RoomKit.poster(_b, Vector3(_a.x + 0.03, 1.8, 43.4), PI * 0.5, Vector2(0.5, 0.66), ["WRONG SAL", "We get his mail"], TownSigns.PAPER)
	RoomKit.clock(_b, Vector3(4.6, 2.5, _a.z + 0.03), 0.0)


# ------------------------------------------------------------------- Zora's
func _zora() -> void:
	_walls(Color("4a2f4e"), Color("2c1a30"), Color("241628"), "s")
	var velvet: Material = RoomKit.paint(Color("5a1f3c"), 0.95)
	var gold: Material = RoomKit.brass()
	# Drapes, all the way round, in folds.
	for i: int in 26:
		var x: float = _a.x + 0.12 + i * 0.235
		if x < _e.x - 0.05:
			_b.box(Vector3(x, F, _a.z + 0.05), Vector3(x + 0.16, 2.75, _a.z + 0.12 + (i % 2) * 0.05), velvet, 0.03)
	for i: int in 24:
		var z: float = _a.z + 0.2 + i * 0.25
		if z < _e.z - 0.3:
			_b.box(Vector3(_a.x + 0.05, F, z), Vector3(_a.x + 0.12 + (i % 2) * 0.05, 2.75, z + 0.17), velvet, 0.03)
	# The table: a cloth to the floor, the ball, and a book under it that isn't hers. The book is a node.
	var t: Vector3 = Vector3(14.6, F, 43.0)
	_b.add_arrays(MeshKit.lathe_arrays(PackedVector2Array([Vector2(0.62, 0.0), Vector2(0.56, 0.35), Vector2(0.52, 0.72), Vector2(0.5, 0.75), Vector2(0, 0.755)]), 22), RoomKit.paint(Color("2a1d4a"), 0.9), Transform3D(Basis.IDENTITY, t))
	var round_it: CylinderShape3D = CylinderShape3D.new()
	round_it.radius = 0.56
	round_it.height = 0.75
	_b.solid_shape(round_it, Transform3D(Basis.IDENTITY, t + Vector3.UP * 0.375), "wood")
	_b.add_arrays(MeshKit.lathe_arrays(PackedVector2Array([Vector2(0, 0.8), Vector2(0.1, 0.8), Vector2(0.13, 0.86), Vector2(0.09, 0.88), Vector2(0, 0.87)]), 18), gold, Transform3D(Basis.IDENTITY, t))
	var ball: StandardMaterial3D = PBRMaterialLibrary.glow(Color("a88af0"), 0.55).duplicate() as StandardMaterial3D
	ball.roughness = 0.04
	var arc: PackedVector2Array = PackedVector2Array()
	for i: int in 13:
		var turn: float = PI * i / 12.0
		arc.append(Vector2(sin(turn) * 0.125, 0.985 - cos(turn) * 0.125))
	_b.add_arrays(MeshKit.lathe_arrays(arc, 24), ball, Transform3D(Basis.IDENTITY, t))
	for i: int in 3:
		_b.turned_box(t + Vector3(-0.22 + i * 0.17, 0.762, 0.32), Vector3(0.1, 0.003, 0.17), Vector3(0, (i - 1) * -0.15, 0), RoomKit.paint(Color("d8c89a"), 0.8), 0.0)
	for z: float in [44.15, 41.75]:
		RoomKit.stool(_b, Vector3(14.6, F, z), 0.46, Color("5a1f3c"))
	# Beads across the back.
	for i: int in 30:
		var x: float = 16.4 + i * 0.062
		var beads: Material = [gold, RoomKit.paint(Color("3a6a7a"), 0.2), RoomKit.paint(Color("8a2a4a"), 0.2)][i % 3]
		for k: int in 14:
			_b.add_arrays(MeshKit.lathe_arrays(PackedVector2Array([Vector2(0, -0.014), Vector2(0.013, 0), Vector2(0, 0.014)]), 6), beads, Transform3D(Basis.IDENTITY, Vector3(x, 2.3 - k * 0.12, 41.4)))
	# Candles that have been there for a while.
	for at: Vector3 in [Vector3(12.7, F + 1.02, 41.0), Vector3(12.55, F + 1.02, 41.3), Vector3(12.8, F + 1.02, 41.55)]:
		_b.add_arrays(MeshKit.lathe_arrays(PackedVector2Array([Vector2(0, 0), Vector2(0.03, 0), Vector2(0.026, 0.1 + fmod(at.z, 0.07)), Vector2(0, 0.11)]), 12), RoomKit.paint(Color("d8ccb0"), 0.5), Transform3D(Basis.IDENTITY, at))
		_b.add_arrays(MeshKit.lathe_arrays(PackedVector2Array([Vector2(0, 0.13), Vector2(0.008, 0.15), Vector2(0, 0.19)]), 8), PBRMaterialLibrary.glow(Color("ffb050"), 4.0), Transform3D(Basis.IDENTITY, at))
	_b.block(Vector3(12.4, F, 40.8), Vector3(12.95, F + 1.0, 41.8), RoomKit.wood(Color("4a3040")), "wood", 0.015)
	_lamp(12.8, 41.4, 1.5, Color("ff9c4a"), 1.0, 3.2, Color(0, 0, 0, 0))
	_lamp(14.6, 43.0, 2.05, Color("c8a0ff"), 1.7, 4.2, Color("5a1f3c"))
	RoomKit.poster(_b, Vector3(_e.x - 0.03, 1.75, 43.6), -PI * 0.5, Vector2(0.6, 0.82), ["PALMS  5", "CARDS  5", "BOTH  10", "I SAW THAT"], Color("2c1a30"), Color("d8b565"))


# ----------------------------------------------------------------- library
func _library() -> void:
	_walls(Color("b0a688"), Color("5a4632"), Color("c0b89c"), "s")
	var oak: Material = RoomKit.wood(Color("a07a54"))
	var n: int = 0
	# Along the west wall and most of the back one, floor to ladder height.
	n = _case(Vector3(_a.x + 0.03, F, _a.z + 0.5), Vector3(_a.x + 0.03, F, 45.6), Vector3(1, 0, 0), n, 6, oak)
	n = _case(Vector3(40.6, F, _a.z + 0.03), Vector3(29.2, F, _a.z + 0.03), Vector3(0, 0, 1), n, 6, oak)
	# Two stacks, back to back, with a card on the end of each.
	for i: int in 2:
		var x: float = 31.4 + i * 2.1
		n = _case(Vector3(x, F, 39.6), Vector3(x, F, 44.4), Vector3(1, 0, 0), n, 4, oak)
		n = _case(Vector3(x, F, 44.4), Vector3(x, F, 39.6), Vector3(-1, 0, 0), n, 4, oak)
		RoomKit.poster(_b, Vector3(x, 1.75, 44.43), 0.0, Vector2(0.3, 0.2), [["100-399", "Feelings"], ["400-899", "Facts, mostly"]][i])
	# The archive: a room of its own, in the corner, with a deadbolt on it. The door is a node.
	var paint: Material = RoomKit.paint(Color("b0a688"), 0.85)
	_b.block(Vector3(41.2, F, _a.z), Vector3(41.32, _e.y, 41.0), paint, "wood", 0.0)
	_b.block(Vector3(41.2, F, 40.9), Vector3(42.4, _e.y, 41.02), paint, "wood", 0.0)
	_b.block(Vector3(43.42, F, 40.9), Vector3(_e.x, _e.y, 41.02), paint, "wood", 0.0)
	_b.block(Vector3(42.4, F + 2.17, 40.9), Vector3(43.42, _e.y, 41.02), paint, "wood", 0.0)
	RoomKit.poster(_b, Vector3(41.85, 1.7, 41.03), 0.0, Vector2(0.5, 0.26), ["ARCHIVE", "Not now. Not later."])
	for i: int in 3:
		var z: float = _a.z + 0.35 + i * 0.95
		_b.block(Vector3(_e.x - 0.55, F, z), Vector3(_e.x - 0.04, F + 1.5, z + 0.85), PBRMaterialLibrary.material("metal", Color("7a8474")), "metal", 0.01)
		for drawer: int in 5:
			_b.box(Vector3(_e.x - 0.57, F + 0.05 + drawer * 0.29, z + 0.03), Vector3(_e.x - 0.55, F + 0.3 + drawer * 0.29, z + 0.82), PBRMaterialLibrary.material("metal", Color("8a9484")), 0.004)
			_b.box(Vector3(_e.x - 0.6, F + 0.17 + drawer * 0.29, z + 0.36), Vector3(_e.x - 0.57, F + 0.2 + drawer * 0.29, z + 0.5), RoomKit.brass(), 0.003)
	_b.block(Vector3(41.5, F, _a.z + 0.1), Vector3(43.2, F + 0.78, _a.z + 0.75), oak, "wood", 0.015)
	RoomKit.poster(_b, Vector3(42.3, 1.75, _a.z + 0.03), 0.0, Vector2(1.3, 0.85), ["NUMBER NINE", "workings, 1911 to 1974", "sheet 4 of 4"], Color("a9b6ae"), Color("24343c"))
	_lamp(42.9, 39.2, 2.4, Color("ffe0b0"), 1.2, 3.6)
	# Her desk, by the door, where she can see all of it.
	RoomKit.counter(_b, Vector3(38.4, F, 43.0), Vector3(40.6, F + 0.98, 43.7), oak, RoomKit.wood(Color("7a5638")))
	for i: int in 3:
		_b.turned_box(Vector3(40.25, F + 1.0 + i * 0.035, 43.3), Vector3(0.24, 0.033, 0.17), Vector3(0, i * 0.2, 0), RoomKit.paint(RoomKit.CLOTHS[i * 3], 0.7), 0.003)
	_b.box(Vector3(38.55, F + 0.98, 43.2), Vector3(38.95, F + 1.1, 43.5), oak, 0.006)
	_green_lamp(Vector3(39.95, F + 0.98, 43.5))
	# One long table, four green lamps, and a globe that still has Czechoslovakia on it.
	_b.block(Vector3(39.4, F + 0.7, 44.9), Vector3(43.6, F + 0.76, 45.9), oak, "wood", 0.015)
	for x: float in [39.6, 43.4]:
		_b.block(Vector3(x - 0.05, F, 45.0), Vector3(x + 0.05, F + 0.7, 45.8), oak, "wood", 0.01)
	for x: float in [40.4, 42.6]:
		_green_lamp(Vector3(x, F + 0.76, 45.4))
	var globe: PackedVector2Array = PackedVector2Array()
	for i: int in 13:
		var turn: float = PI * i / 12.0
		globe.append(Vector2(sin(turn) * 0.2, 1.15 - cos(turn) * 0.2))
	_b.add_arrays(MeshKit.lathe_arrays(globe, 24), RoomKit.paint(Color("6a8a8c"), 0.4), Transform3D(Basis.IDENTITY, Vector3(44.0, F, 43.4)))
	_b.add_arrays(MeshKit.lathe_arrays(PackedVector2Array([Vector2(0, 0), Vector2(0.2, 0), Vector2(0.2, 0.03), Vector2(0.03, 0.08), Vector2(0.03, 0.95), Vector2(0, 0.95)]), 18), oak, Transform3D(Basis.IDENTITY, Vector3(44.0, F, 43.4)))
	for lamp: Vector2 in [Vector2(30.0, 42.0), Vector2(34.4, 42.0), Vector2(36.6, 40.4), Vector2(39.2, 42.4)]:
		_lamp(lamp.x, lamp.y, 2.9, Color("ffdca8"), 1.5, 5.0, Color("8a7a5a"))
	RoomKit.picture(_b, Vector3(_e.x - 0.03, 2.0, 42.4), -PI * 0.5, Vector2(0.9, 0.6), 1)
	RoomKit.picture(_b, Vector3(_e.x - 0.03, 2.0, 44.6), -PI * 0.5, Vector2(0.7, 0.5), 4)
	RoomKit.clock(_b, Vector3(41.8, 2.75, 41.03), 0.0)


func _green_lamp(at: Vector3) -> void:
	_b.add_arrays(MeshKit.lathe_arrays(PackedVector2Array([Vector2(0, 0), Vector2(0.08, 0), Vector2(0.08, 0.015), Vector2(0.012, 0.03), Vector2(0.012, 0.3), Vector2(0, 0.3)]), 14), RoomKit.brass(), Transform3D(Basis.IDENTITY, at))
	_b.turned_box(at + Vector3(0, 0.32, 0.02), Vector3(0.26, 0.055, 0.12), Vector3(0.15, 0, 0), PBRMaterialLibrary.glow(Color("3f8a58"), 0.9), 0.02)


## A bookcase from one end to the other, `face` toward whoever is reading. Every spine has a title on it.
func _case(from: Vector3, to: Vector3, face: Vector3, first: int, shelves: int, wood: Material) -> int:
	var deep: float = 0.26
	var along: Vector3 = (to - from).normalized()
	var length: float = from.distance_to(to)
	var tall: float = 0.12 + shelves * 0.38
	var middle: Vector3 = (from + to) * 0.5
	var turn: Basis = Basis(along, Vector3.UP, along.cross(Vector3.UP))
	var put: Callable = func(size: Vector3, at: Vector3) -> void:
		_b.add_arrays(MeshKit.box_arrays(size, 0.004), wood, Transform3D(turn, at))
	put.call(Vector3(length, tall, 0.02), middle + Vector3.UP * tall * 0.5 + face * 0.01)
	for i: int in shelves + 1:
		put.call(Vector3(length, 0.026, deep), middle + Vector3.UP * (0.09 + i * 0.38) + face * deep * 0.5)
	var bays: int = maxi(1, roundi(length / 1.6))
	for i: int in bays + 1:
		put.call(Vector3(0.035, tall, deep + 0.01), from + along * clampf(length * i / bays, 0.017, length - 0.017) + Vector3.UP * tall * 0.5 + face * deep * 0.5)
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(length, tall, deep)
	_b.solid_shape(box, Transform3D(turn, middle + Vector3.UP * tall * 0.5 + face * deep * 0.5), "wood")
	var n: int = first
	for shelf: int in shelves:
		var y: float = 0.103 + shelf * 0.38
		for bay: int in bays:
			var a: float = length * bay / bays + 0.03
			var b: float = length * (bay + 1) / bays - 0.03
			# Reading order runs the way the shelf does, from the reader's left. Titles only where somebody could read them.
			var readable: bool = shelf < 5
			n = RoomKit.books(_b, from + along * a + face * 0.13 + Vector3.UP * y, from + along * b + face * 0.13 + Vector3.UP * y, face, readable, n)
	return n


# ------------------------------------------------------------------ the cone
func _cone() -> void:
	_walls(Color("e0b8bc"), Color("b0d0c8"), Color("e8e0d8"), "s")
	var white: Material = RoomKit.paint(Color("d8d4cc"), 0.35)
	RoomKit.counter(_b, Vector3(50.2, F, 42.0), Vector3(54.9, F + 1.0, 42.7), white, RoomKit.steel())
	# The freezer, eight tubs, one of them in use.
	_b.box(Vector3(50.5, F + 1.0, 42.05), Vector3(53.4, F + 1.03, 42.65), RoomKit.steel(), 0.004)
	for i: int in 8:
		var at: Vector3 = Vector3(50.75 + (i % 4) * 0.74, F + 1.035, 42.2 + (i / 4) * 0.3)
		_b.box(at + Vector3(-0.32, 0, -0.13), at + Vector3(0.32, 0.02, 0.13), PBRMaterialLibrary.plain(Color("0e0f10"), 0.5), 0.0)
		if i < 2:
			_b.add(MeshKit.mound(0.29, 0.12, 0.05, i + 60), RoomKit.paint(Color("f0e6cc"), 0.6), Transform3D(Basis.IDENTITY, at + Vector3.UP * 0.018))
	var shield: MeshInstance3D = MeshKit.instance(MeshKit.box(Vector3(2.9, 0.42, 0.01), 0.0), StreetBuilder._shop_glass(), Vector3(51.95, F + 1.22, 42.7), Vector3(-0.35, 0, 0))
	_b.add_child(shield)
	for i: int in 5:
		_b.add_arrays(MeshKit.lathe_arrays(PackedVector2Array([Vector2(0, 0), Vector2(0.026, 0.11), Vector2(0.022, 0.11), Vector2(0, 0.02)]), 12), RoomKit.paint(Color("c89a5a"), 0.8), Transform3D(Basis.IDENTITY, Vector3(54.4, F + 1.0 + i * 0.03, 42.3)))
	# Thirty-one flavors, in chalk.
	var board: Vector3 = Vector3(52.6, 2.1, _a.z + 0.04)
	_b.box(board - Vector3(1.6, 0.75, 0.0), board + Vector3(1.6, 0.75, 0.03), RoomKit.paint(Color("1f2a26"), 0.9), 0.0)
	var crossed: PackedStringArray = ["Rocky Road", "Smooth Road", "Butter Pecan", "Butter", "Pecan", "Mint", "Slate", "Rum & Regret", "Peach", "Other Peach", "Cherry", "Sunday Cherry", "Coal Crunch", "Toffee", "Lemon", "Birch", "Honey", "OTHER"]
	for i: int in crossed.size():
		var at: Vector3 = board + Vector3(-1.05 + (i % 3) * 1.05, 0.58 - (i / 3) * 0.225, 0.035)
		RoomKit.words(_b, crossed[i], at, 0.0, 0.115, Color("d8d4c4"))
		if i < crossed.size() - 1:
			_b.box(at + Vector3(-0.42, -0.006, 0.0), at + Vector3(0.42, 0.006, 0.004), RoomKit.paint(Color("c8a0a0"), 0.9), 0.0)
	for x: float in [50.8, 51.9, 53.0]:
		RoomKit.stool(_b, Vector3(x, F, 43.3), 0.74, Color("b0525c"))
	for at: Vector3 in [Vector3(48.2, F, 41.4), Vector3(53.6, F, 45.2)]:
		RoomKit.small_table(_b, at, Color("d8b8a8"))
		for side: float in [-0.62, 0.62]:
			RoomKit.stool(_b, at + Vector3(side, 0, 0.1), 0.46, Color("b0525c"))
	# A cone taller than anybody, by the door.
	var tall: Vector3 = Vector3(49.75, F, 45.7)
	_b.add_arrays(MeshKit.lathe_arrays(PackedVector2Array([Vector2(0, 0), Vector2(0.06, 0.02), Vector2(0.27, 1.05), Vector2(0.24, 1.08), Vector2(0, 1.1)]), 20), RoomKit.paint(Color("b88a4c"), 0.7), Transform3D(Basis.IDENTITY, tall))
	_b.add_arrays(MeshKit.lathe_arrays(PackedVector2Array([Vector2(0.24, 1.05), Vector2(0.32, 1.15), Vector2(0.28, 1.34), Vector2(0.2, 1.42), Vector2(0.21, 1.5), Vector2(0.1, 1.66), Vector2(0, 1.78)]), 22), RoomKit.paint(Color("e8dcd0"), 0.35), Transform3D(Basis.IDENTITY, tall))
	_b.solid(tall - Vector3(0.24, 0, 0.24), tall + Vector3(0.24, 1.7, 0.24), "wood")
	for lamp: Vector2 in [Vector2(52.4, 42.8), Vector2(48.6, 42.6), Vector2(52.0, 45.2)]:
		_lamp(lamp.x, lamp.y, 2.45, Color("ffe6dc"), 1.5, 4.4, Color("e0a0a8"))
	RoomKit.picture(_b, Vector3(_a.x + 0.03, 1.9, 43.6), PI * 0.5, Vector2(0.8, 0.54), 2)
	RoomKit.poster(_b, Vector3(_e.x - 0.03, 1.8, 44.2), -PI * 0.5, Vector2(0.56, 0.74), ["BRAIN FREEZE", "is a choice"], Color("b0d0c8"))


# ------------------------------------------------------------- Bean and Byte
func _byte() -> void:
	_walls(Color("8a9a88"), Color("4a3828"), Color("9a9484"), "n")
	var dark: Material = RoomKit.wood(Color("5a4030"))
	RoomKit.counter(_b, Vector3(20.2, F, 63.6), Vector3(25.7, F + 1.05, 64.3), dark, RoomKit.wood(Color("a87a50")))
	# The machine: more brass than it needs.
	var m: Vector3 = Vector3(24.4, F + 1.05, 63.95)
	_b.box(m + Vector3(-0.42, 0.06, -0.22), m + Vector3(0.42, 0.46, 0.22), RoomKit.steel(), 0.03)
	_b.box(m + Vector3(-0.45, 0.46, -0.24), m + Vector3(0.45, 0.5, 0.24), RoomKit.brass(), 0.01)
	for x: float in [-0.22, 0.22]:
		_b.bar(m + Vector3(x, 0.22, -0.22), m + Vector3(x, 0.2, -0.38), 0.016, PBRMaterialLibrary.plain(Color("1a1412"), 0.5))
	for i: int in 6:
		RoomKit.cup(_b, m + Vector3(-0.32 + i * 0.13, 0.5, 0.0), Color("c8bca4"))
	_b.box(Vector3(20.6, F + 1.05, 63.75), Vector3(21.5, F + 1.32, 64.15), StreetBuilder._shop_glass(), 0.0)
	for i: int in 4:
		_b.add(MeshKit.mound(0.055, 0.055, 0.07, i + 20), RoomKit.paint(Color("8a5a30"), 0.9), Transform3D(Basis.IDENTITY, Vector3(20.75 + i * 0.2, F + 1.06, 63.95)))
	RoomKit.poster(_b, Vector3(23.2, 2.2, 66.5), PI, Vector2(1.9, 0.9), ["COFFEE  2", "MARROW  3  (it's coffee)", "INTERNET  4 AN HOUR", "SAME INTERNET"], Color("20261f"), Color("d8d0b4"))
	_b.block(Vector3(20.2, F, 66.5), Vector3(25.9, _e.y, 66.62), RoomKit.paint(Color("8a9a88"), 0.85), "wood", 0.0)
	# Three machines in the back corner, older than most of the people who use them.
	for i: int in 3:
		var x: float = 16.1 + i * 1.35
		_b.block(Vector3(x - 0.6, F + 0.7, 68.45), Vector3(x + 0.6, F + 0.74, 69.2), dark, "wood", 0.01)
		for leg: float in [-0.55, 0.55]:
			_b.box(Vector3(x + leg - 0.02, F, 68.5), Vector3(x + leg + 0.02, F + 0.7, 69.15), dark, 0.004)
		var beige: Material = RoomKit.paint(Color("a89c80"), 0.6)
		_b.box(Vector3(x - 0.22, F + 0.8, 68.75), Vector3(x + 0.22, F + 1.16, 69.1), beige, 0.03)
		_b.box(Vector3(x - 0.14, F + 0.86, 69.05), Vector3(x + 0.14, F + 1.1, 69.2), beige, 0.03)
		_b.box(Vector3(x - 0.18, F + 0.84, 68.735), Vector3(x + 0.18, F + 1.12, 68.76), PBRMaterialLibrary.glow([Color("3f8a5a"), Color("4a6ab0"), Color("a88a3c")][i], 1.5), 0.0)
		_b.box(Vector3(x - 0.2, F + 0.74, 68.5), Vector3(x + 0.2, F + 0.765, 68.64), beige, 0.006)
		_b.box(Vector3(x - 0.09, F + 0.05, 68.95), Vector3(x + 0.09, F + 0.48, 69.2), beige, 0.01)
		RoomKit.stool(_b, Vector3(x, F, 68.05), 0.46, Color("3a4a5a"))
	_lamp(17.4, 68.3, 1.35, Color("8ab8c8"), 0.9, 2.8, Color(0, 0, 0, 0))
	RoomKit.poster(_b, Vector3(_a.x + 0.03, 1.8, 67.4), PI * 0.5, Vector2(0.56, 0.74), ["NO FOOD", "at the computers", "(muffins are", "not food)"], TownSigns.PAPER)
	for at: Vector3 in [Vector3(18.7, F, 62.6), Vector3(22.6, F, 61.9), Vector3(16.4, F, 65.4)]:
		RoomKit.small_table(_b, at)
		RoomKit.cup(_b, at + Vector3(0.1, 0.745, 0.08))
		for side: float in [-0.6, 0.6]:
			RoomKit.stool(_b, at + Vector3(side, 0, 0.2 * signf(side)), 0.46, Color("4a5a3a"))
	for lamp: Vector2 in [Vector2(23.0, 63.2), Vector2(18.6, 63.0), Vector2(16.6, 65.6)]:
		_lamp(lamp.x, lamp.y, 2.3, Color("ffc888"), 1.4, 4.2, Color("2f5a54"))
	# A shelf of somebody's paperbacks.
	RoomKit.books(_b, Vector3(_e.x - 0.12, F + 1.5, 64.8), Vector3(_e.x - 0.12, F + 1.5, 61.2), Vector3(-1, 0, 0), true, 20)
	_b.box(Vector3(_e.x - 0.24, F + 1.47, 61.1), Vector3(_e.x - 0.02, F + 1.5, 64.9), dark, 0.004)
	RoomKit.picture(_b, Vector3(_a.x + 0.03, 1.9, 63.4), PI * 0.5, Vector2(0.8, 0.54), 0)


# ------------------------------------------------------------- the Majestic
func _majestic() -> void:
	_walls(Color("5a2226"), Color("3a1a18"), Color("8a7450"), "s")
	var gold: Material = RoomKit.brass()
	var red: Material = RoomKit.paint(Color("6a1a1e"), 0.95)
	_b.box(Vector3(-12.6, F, _a.z + 1.2), Vector3(-9.6, F + 0.008, _e.z), red, 0.0)
	# The booth, in the middle, like a confessional with a light in it.
	var c: Vector3 = Vector3(-11.1, F, -12.4)
	_b.block(c + Vector3(-0.85, 0, -0.55), c + Vector3(0.85, 1.05, 0.55), RoomKit.wood(Color("5a2a20")), "wood", 0.03)
	_b.box(c + Vector3(-0.95, 1.05, -0.62), c + Vector3(0.95, 1.12, 0.66), gold, 0.015)
	for x: float in [-0.85, 0.79]:
		for z: float in [-0.55, 0.49]:
			_b.box(c + Vector3(x, 1.12, z), c + Vector3(x + 0.06, 2.35, z + 0.06), gold, 0.006)
	_b.box(c + Vector3(-0.95, 2.35, -0.62), c + Vector3(0.95, 2.6, 0.62), RoomKit.wood(Color("5a2a20")), 0.03)
	_b.solid(c + Vector3(-0.85, 1.05, -0.55), c + Vector3(0.85, 2.6, 0.5), "wood")
	RoomKit.words(_b, "TICKETS", c + Vector3(0, 2.47, 0.63), 0.0, 0.19, Color("ffd890"), true)
	for i: int in 13:
		_b.add_arrays(MeshKit.lathe_arrays(PackedVector2Array([Vector2(0, -0.022), Vector2(0.022, 0), Vector2(0, 0.022)]), 8), PBRMaterialLibrary.glow(Color("ffd08a"), 3.0), Transform3D(Basis.IDENTITY, c + Vector3(-0.9 + i * 0.15, 2.64, 0.6)))
	RoomKit.poster(_b, c + Vector3(-0.45, 1.5, 0.52), 0.0, Vector2(0.4, 0.24), ["8:00", "NOTHING"], Color("d8c89a"))
	# Two doors at the back that don't open, and a rope for the crowd.
	for x: float in [-14.0, -8.4]:
		_b.box(Vector3(x - 0.75, F, _a.z + 0.02), Vector3(x + 0.75, F + 2.3, _a.z + 0.09), RoomKit.paint(Color("4a1a1c"), 0.5), 0.02)
		_b.box(Vector3(x - 0.015, F, _a.z + 0.09), Vector3(x + 0.015, F + 2.3, _a.z + 0.1), gold, 0.0)
		for side: float in [-0.12, 0.12]:
			_b.bar(Vector3(x + side, F + 0.95, _a.z + 0.14), Vector3(x + side, F + 1.35, _a.z + 0.14), 0.014, gold)
		RoomKit.words(_b, "NO ONE ADMITTED AFTER 2006", Vector3(x, F + 2.45, _a.z + 0.05), 0.0, 0.07, Color("d8b565"))
	for x: float in [-13.0, -9.2]:
		for z: float in [-10.6, -11.9]:
			_b.add_arrays(MeshKit.lathe_arrays(PackedVector2Array([Vector2(0, 0), Vector2(0.14, 0), Vector2(0.14, 0.02), Vector2(0.02, 0.05), Vector2(0.02, 0.9), Vector2(0.035, 0.93), Vector2(0, 0.96)]), 14), gold, Transform3D(Basis.IDENTITY, Vector3(x, F, z)))
		for i: int in 8:
			var t0: float = i / 8.0
			var t1: float = (i + 1) / 8.0
			_b.bar(Vector3(x, F + 0.86 - sin(t0 * PI) * 0.2, lerpf(-10.6, -11.9, t0)), Vector3(x, F + 0.86 - sin(t1 * PI) * 0.2, lerpf(-10.6, -11.9, t1)), 0.018, red)
	# Three bills, framed. All of them ran.
	for bill: Array in [[Vector3(_a.x + 0.04, 1.85, -9.6), PI * 0.5, ["THE WIDOW", "WORE A WIRE", "", "She hummed.", "He listened."], Color("3a1a24"), Color("e8c070")],
			[Vector3(_e.x - 0.04, 1.85, -9.6), -PI * 0.5, ["MUD ON", "THE MAYOR", "", "ONE NIGHT", "ONLY"], Color("2c3a2a"), Color("e8d8a0")],
			[Vector3(_e.x - 0.04, 1.85, -11.6), -PI * 0.5, ["A SLAB FOR", "MR. FRIDAY", "", "Cold hands.", "Colder feet."], Color("1c2a3c"), Color("d8a088")]]:
		RoomKit.poster(_b, bill[0], bill[1], Vector2(0.86, 1.22), bill[2], bill[3], bill[4])
		var face: Basis = Basis(Vector3.UP, bill[1])
		for edge: Array in [[Vector3(0, 0.64, 0), Vector3(0.98, 0.06, 0.05)], [Vector3(0, -0.64, 0), Vector3(0.98, 0.06, 0.05)], [Vector3(0.46, 0, 0), Vector3(0.06, 1.3, 0.05)], [Vector3(-0.46, 0, 0), Vector3(0.06, 1.3, 0.05)]]:
			_b.add_arrays(MeshKit.box_arrays(edge[1], 0.01), gold, Transform3D(face, (bill[0] as Vector3) + face * (edge[0] as Vector3)))
	# Somewhere to sit and wait for it.
	_b.block(Vector3(-14.9, F, -13.4), Vector3(-14.2, F + 0.42, -11.4), red, "wood", 0.05)
	_b.block(Vector3(-15.1, F, -13.4), Vector3(-14.9, F + 0.95, -11.4), red, "wood", 0.05)
	_lamp(-11.1, -11.5, 2.75, Color("ffca80"), 2.0, 5.0, Color(0, 0, 0, 0))
	_lamp(-14.0, -9.8, 2.7, Color("ffb468"), 1.0, 3.8, Color("6a1a1e"))
	_lamp(-8.4, -9.8, 2.7, Color("ffb468"), 1.0, 3.8, Color("6a1a1e"))


# ----------------------------------------------------------------- Dottie's
func _diner() -> void:
	_walls(Color("a8b0a0"), Color("8a4a40"), Color("a09c90"), "n")
	var steel: Material = RoomKit.steel()
	RoomKit.counter(_b, Vector3(-23.6, F, 12.0), Vector3(-17.0, F + 1.0, 12.6), RoomKit.paint(Color("8a3a30"), 0.4), steel)
	for i: int in 6:
		var at: Vector3 = Vector3(-23.0 + i * 1.05, F, 11.35)
		RoomKit.stool(_b, at, 0.72, Color("8a2f28"))
	# The pie case, lit, with one slice.
	var p: Vector3 = Vector3(-18.1, F + 1.0, 12.3)
	_b.box(p + Vector3(-0.3, 0, -0.2), p + Vector3(0.3, 0.02, 0.2), steel, 0.003)
	_b.box(p + Vector3(-0.3, 0.46, -0.2), p + Vector3(0.3, 0.48, 0.2), steel, 0.003)
	for side: float in [-0.2, 0.2]:
		_b.add_child(MeshKit.instance(MeshKit.box(Vector3(0.6, 0.44, 0.006), 0.0), StreetBuilder._shop_glass(), p + Vector3(0, 0.24, side)))
	_b.add(MeshKit.cutout(PackedVector2Array([Vector2(-0.09, 0), Vector2(0.09, 0), Vector2(0.09, 0.06), Vector2(-0.09, 0.045)]), 0.1), RoomKit.paint(Color("b8803c"), 0.8), Transform3D(Basis.IDENTITY, p + Vector3(0, 0.03, 0)))
	RoomKit.poster(_b, p + Vector3(0.17, 0.09, -0.1), PI, Vector2(0.13, 0.08), ["RESERVED"], Color("e0d8c0"))
	RoomKit.pendant(_b, p + Vector3(0, 0.4, 0), _e.y, Color("ffe0a8"), 0.9, 2.4, Color(0, 0, 0, 0))
	# The specials.
	RoomKit.poster(_b, Vector3(-20.4, 2.1, _e.z - 0.04), PI, Vector2(2.7, 1.1), ["NOW SERVING: PEELED EEL", "Unpeeled eel by request", "Soup of the day: yesterday's", "We are closed"], Color("1f2622"), Color("e8dcb8"))
	_b.box(Vector3(-23.8, F + 0.0, 14.7), Vector3(-17.0, F + 0.92, 15.35), steel, 0.02)
	_b.solid(Vector3(-23.8, F, 14.7), Vector3(-17.0, F + 0.92, 15.35), "metal")
	# Chairs up on two booths' worth of table, and the jukebox, which is the brightest thing for a block.
	for z: float in [9.6, 11.7]:
		RoomKit.booth(_b, Vector3(-15.1, F, z), Color("7a2f28"))
	var j: Vector3 = Vector3(-15.2, F, 14.3)
	_b.solid(j + Vector3(-0.42, 0, -0.35), j + Vector3(0.5, 1.5, 0.35), "wood")
	_b.box(j + Vector3(-0.36, 0, -0.42), j + Vector3(0.5, 1.05, 0.42), RoomKit.wood(Color("6a3a24")), 0.04)
	for i: int in 11:
		var turn: float = PI * i / 10.0
		var at: Vector3 = j + Vector3(-0.37, 1.02 + sin(turn) * 0.44, cos(turn) * 0.38)
		_b.add_arrays(MeshKit.lathe_arrays(PackedVector2Array([Vector2(0, -0.065), Vector2(0.045, -0.05), Vector2(0.045, 0.05), Vector2(0, 0.065)]), 10), PBRMaterialLibrary.glow([Color("ff8a3c"), Color("ff5a4a"), Color("ffd060")][i % 3], 2.2), Transform3D(Basis(Vector3.RIGHT, turn - PI * 0.5), at))
	_b.box(j + Vector3(-0.375, 0.62, -0.26), j + Vector3(-0.36, 1.18, 0.26), PBRMaterialLibrary.glow(Color("ffb870"), 0.9), 0.0)
	RoomKit.words(_b, "B-7", j + Vector3(-0.382, 0.9, 0), -PI * 0.5, 0.12, Color("4a1a14"))
	_b.box(j + Vector3(-0.375, 0.12, -0.32), j + Vector3(-0.36, 0.5, 0.32), PBRMaterialLibrary.glow(Color("c03a4a"), 0.7), 0.0)
	RoomKit.pendant(_b, j + Vector3(-0.9, 1.3, 0), _e.y, Color("ff7a4a"), 2.0, 5.5, Color(0, 0, 0, 0))
	_lamp(-21.0, 11.6, 2.3, Color("ffb880"), 0.6, 4.0, Color("7a2f28"))
	RoomKit.picture(_b, Vector3(_a.x + 0.03, 1.9, 10.4), PI * 0.5, Vector2(0.8, 0.54), 2)
	RoomKit.clock(_b, Vector3(-22.8, 2.4, _e.z - 0.04), PI)


# ------------------------------------------------------------- the Keystone
func _gas() -> void:
	_walls(Color("c8c8bc"), Color("8a2a22"), Color("c0c4c0"), "s")
	var white: Material = RoomKit.paint(Color("b8b8ac"), 0.5)
	RoomKit.counter(_b, Vector3(79.6, F, 32.6), Vector3(82.8, F + 1.0, 33.2), RoomKit.paint(Color("8a2a22"), 0.5), white)
	_b.box(Vector3(81.7, F + 1.0, 32.7), Vector3(82.2, F + 1.32, 33.05), PBRMaterialLibrary.plain(Color("2a2c2e"), 0.5), 0.03)
	# Two aisles of things with a long shelf life, and a cold case along the back.
	for x: float in [74.4, 76.4]:
		for y: float in [0.25, 0.62, 0.99]:
			_b.box(Vector3(x - 0.24, F + y, 31.6), Vector3(x + 0.24, F + y + 0.02, 35.2), RoomKit.steel(), 0.0)
			for i: int in 16:
				var at: Vector3 = Vector3(x + (0.1 if i % 2 else -0.1), F + y + 0.02, 31.75 + i * 0.215)
				var tall: float = 0.16 + (absi(hash(at)) % 5) * 0.025
				_b.box(at - Vector3(0.07, 0, 0.085), at + Vector3(0.07, tall, 0.085), RoomKit.paint(RoomKit.CLOTHS[absi(hash(at)) % 10].lightened(0.12), 0.6), 0.0)
		_b.solid(Vector3(x - 0.24, F, 31.6), Vector3(x + 0.24, F + 1.25, 35.2), "metal")
		for z: float in [31.6, 35.18]:
			_b.box(Vector3(x - 0.24, F, z), Vector3(x + 0.24, F + 1.25, z + 0.02), RoomKit.steel(), 0.0)
	_b.block(Vector3(73.1, F, _a.z), Vector3(78.6, F + 2.1, _a.z + 0.6), white, "metal", 0.02)
	_b.box(Vector3(73.25, F + 0.25, _a.z + 0.6), Vector3(78.45, F + 1.95, _a.z + 0.61), PBRMaterialLibrary.glow(Color("a8d0e8"), 0.55), 0.0)
	for i: int in 40:
		var at: Vector3 = Vector3(73.45 + (i % 10) * 0.53, F + 0.3 + (i / 10) * 0.42, _a.z + 0.63)
		_b.box(at - Vector3(0.08, 0, 0.02), at + Vector3(0.08, 0.24, 0.02), RoomKit.paint(RoomKit.CLOTHS[(i * 3) % 10], 0.4), 0.0)
	for bar: int in 5:
		_b.box(Vector3(73.22 + bar * 1.3, F + 0.2, _a.z + 0.62), Vector3(73.28 + bar * 1.3, F + 2.0, _a.z + 0.68), RoomKit.steel(), 0.004)
	RoomKit.poster(_b, Vector3(_e.x - 0.03, 1.9, 34.6), -PI * 0.5, Vector2(0.7, 0.9), ["HOT DOGS", "2", "Tuesday's  1", "Which Tuesday?"], Color("d8c060"))
	RoomKit.poster(_b, Vector3(80.9, 2.0, _a.z + 0.03), 0.0, Vector2(1.0, 0.6), ["RESTROOM KEY", "ask, and then hope"], TownSigns.PAPER)
	RoomKit.clock(_b, Vector3(82.2, 2.3, _a.z + 0.03), 0.0)
	for x: float in [75.4, 80.4]:
		_b.box(Vector3(x - 0.7, _e.y - 0.09, 33.6), Vector3(x + 0.7, _e.y - 0.05, 33.8), PBRMaterialLibrary.glow(Color("e4f2ff"), 3.6), 0.0)
		RoomKit.pendant(_b, Vector3(x, 2.6, 33.7), _e.y, Color("dcecff"), 1.7, 5.4, Color(0, 0, 0, 0))
