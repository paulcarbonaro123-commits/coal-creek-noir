class_name Snug
extends Node3D
## The back room of the Damp Lamp, in off the side road: a short bar, two tables, a banner the moths have been at, and the warm end of the pipe. The shell of it is the union hall's,
## in StreetBuilder, and the numbers are StreetLayout.SNUG. This is what's in it. It belongs at the origin.

var _batch: StaticBatch


func _ready() -> void:
	_batch = StaticBatch.new()
	add_child(_batch)
	_paper()
	_bar()
	_tables()
	_batch.commit("snug")
	# The plate is round the front, where anybody can read it.
	var plate: StaticBatch = StaticBatch.new()
	add_child(plate)
	plate.box(Vector3(32.2, 1.35, 7.8), Vector3(32.62, 1.68, 7.86), PBRMaterialLibrary.worn(Color("a07c3c"), 0.32, 0.9, 0.1), 0.006)
	plate.commit("plate")
	var words: Label3D = Label3D.new()
	words.text = "LOCAL 214\n1909\nNO TAG OVERNIGHT"
	words.font_size = 64
	words.pixel_size = 0.00062
	words.modulate = Color("f0dca0")
	words.position = Vector3(32.41, 1.515, 7.796)
	words.rotation.y = PI
	add_child(words)
	CloseLook.at(self, "plate_motto", Vector3(32.41, 1.5, 7.78), 0.3)
	for lamp: Array in [[Vector3(32.4, 2.35, 16.9), 1.7, 5.5], [Vector3(29.6, 2.35, 13.6), 1.3, 5.0], [Vector3(34.6, 1.75, 15.0), 0.8, 3.0], [Vector3(34.2, 2.0, 12.7), 0.9, 3.0]]:
		var light: OmniLight3D = OmniLight3D.new()
		light.light_color = Color("ffae62")
		light.light_energy = lamp[1]
		light.omni_range = lamp[2]
		light.position = lamp[0]
		light.light_volumetric_fog_energy = 0.6
		add_child(light)


func _paper() -> void:
	var s: Dictionary = StreetLayout.SNUG
	var x0: float = s["x0"]
	var x1: float = s["x1"]
	var z0: float = s["z0"]
	var z1: float = s["z1"]
	var h: float = s["h"]
	const F: float = 0.15
	var green: Material = PBRMaterialLibrary.worn(Color("3c4a3a"), 0.8, 0.0, 1.2)
	var panel: Material = PBRMaterialLibrary.material("wood", Color("7a5a40"))
	_batch.box(Vector3(x0, F, z0), Vector3(x1, h, z0 + 0.03), green, 0.0)
	_batch.box(Vector3(x0, F, z1 - 0.03), Vector3(x1, h, z1), green, 0.0)
	_batch.box(Vector3(x1 - 0.03, F, z0), Vector3(x1, h, z1), green, 0.0)
	_batch.box(Vector3(x0, F, z0), Vector3(x0 + 0.03, h, s["door0"]), green, 0.0)
	_batch.box(Vector3(x0, h - 0.04, z0), Vector3(x1, h, z1), PBRMaterialLibrary.material("wood", Color("4d3c30")), 0.0)
	for wall: Array in [[x0, z0, x1, z0 + 0.06], [x0, z1 - 0.06, x1, z1], [x1 - 0.06, z0, x1, z1], [x0, z0, x0 + 0.06, s["door0"]]]:
		_batch.box(Vector3(wall[0], F, wall[1]), Vector3(wall[2], 1.05, wall[3]), panel, 0.006)
		_batch.box(Vector3(wall[0], 1.05, wall[1]), Vector3(wall[2], 1.11, wall[3]), panel, 0.006)
	var x: float = x0 + 1.4
	while x < x1:
		_batch.box(Vector3(x, h - 0.2, z0), Vector3(x + 0.16, h - 0.04, z1), panel, 0.01)
		x += 2.1
	# The banner. The moths got the second word.
	_batch.turned_box(Vector3(30.6, 2.3, z0 + 0.05), Vector3(3.0, 0.62, 0.02), Vector3(0, 0, -0.012), PBRMaterialLibrary.worn(Color("5c1c20"), 0.95), 0.002)
	for word: Array in [["NO", 29.45, 0.0027], ["OVERNIGHT", 31.2, 0.0027], ["LOCAL 214", 30.6, 0.0014]]:
		var sewn: Label3D = Label3D.new()
		sewn.text = word[0]
		sewn.font_size = 96
		sewn.pixel_size = word[2]
		sewn.modulate = Color("cbb27a")
		sewn.shaded = true
		sewn.position = Vector3(word[1], 2.33 if float(word[2]) > 0.002 else 2.07, z0 + 0.064)
		add_child(sewn)
	# The other side of the pipe. It's warmest here.
	_batch.bar(Vector3(x0 + 0.12, 0.55, z0 + 0.3), Vector3(x0 + 0.12, 0.55, 16.6), 0.05, PBRMaterialLibrary.material("copper"))


func _bar() -> void:
	var wood: Material = PBRMaterialLibrary.material("wood", Color("6b4a34"))
	var top: Material = PBRMaterialLibrary.material("wood", Color("a2744c"))
	_batch.block(Vector3(33.4, 0.15, 13.6), Vector3(33.95, 1.16, 18.2), wood, "wood", 0.03)
	_batch.block(Vector3(33.28, 1.16, 13.5), Vector3(34.05, 1.23, 18.3), top, "wood", 0.02)
	_batch.bar(Vector3(33.24, 0.36, 13.6), Vector3(33.24, 0.36, 18.2), 0.022, PBRMaterialLibrary.worn(Color("a07c3c"), 0.3, 0.9, 0.1))
	# Bottles, in front of a glass that has seen some weddings.
	_batch.box(Vector3(35.33, 1.3, 13.8), Vector3(35.36, 2.5, 18.0), PBRMaterialLibrary.plain(Color("2c3330"), 0.06, 0.9), 0.0)
	var bottle: ArrayMesh = MeshKit.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.04, 0), Vector2(0.04, 0.17), Vector2(0.015, 0.23), Vector2(0.015, 0.3), Vector2(0, 0.3)]), 10)
	var glass: Array[Material] = [PBRMaterialLibrary.plain(Color("4a2a12"), 0.1), PBRMaterialLibrary.plain(Color("1c3a26"), 0.1), PBRMaterialLibrary.plain(Color("6a4a22"), 0.12), PBRMaterialLibrary.plain(Color("7a7466"), 0.1)]
	for y: float in [1.22, 1.72, 2.16]:
		_batch.block(Vector3(35.08, y - 0.03, 13.8), Vector3(35.36, y, 18.0), wood, "wood", 0.006)
		var z: float = 13.95
		var i: int = 0
		while z < 17.9:
			if hash(Vector2(z, y)) % 4 != 0:
				_batch.add(bottle, glass[hash(z) % 4], Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * (0.9 + (i % 3) * 0.08)), Vector3(35.2, y, z)))
			z += 0.13
			i += 1
	for z: float in [14.2, 15.1, 16.0, 16.9, 17.8]:
		_stool(Vector3(32.8, 0.15, z), 0.74)


func _tables() -> void:
	var wood: Material = PBRMaterialLibrary.material("wood", Color("8a6444"))
	var iron: Material = PBRMaterialLibrary.material("metal", Color("4a4a4c"))
	for at: Vector3 in [Vector3(30.1, 0.15, 17.6), Vector3(29.3, 0.15, 14.6)]:
		_batch.add_arrays(MeshKit.lathe_arrays(PackedVector2Array([Vector2(0, 0), Vector2(0.25, 0), Vector2(0.25, 0.02), Vector2(0.035, 0.05), Vector2(0.035, 0.7), Vector2(0.4, 0.71), Vector2(0.4, 0.745), Vector2(0, 0.75)]), 26), wood, Transform3D(Basis.IDENTITY, at))
		var round_it: CylinderShape3D = CylinderShape3D.new()
		round_it.radius = 0.38
		round_it.height = 0.75
		_batch.solid_shape(round_it, Transform3D(Basis.IDENTITY, at + Vector3.UP * 0.375), "wood")
		_batch.add_arrays(MeshKit.lathe_arrays(PackedVector2Array([Vector2(0, 0), Vector2(0.03, 0), Vector2(0.034, 0.1), Vector2(0.031, 0.1), Vector2(0.027, 0.01), Vector2(0, 0.01)]), 14), PBRMaterialLibrary.plain(Color("5a3a1c"), 0.1), Transform3D(Basis.IDENTITY, at + Vector3(0.14, 0.75, 0.1)))
		_batch.add_arrays(MeshKit.lathe_arrays(PackedVector2Array([Vector2(0, 0), Vector2(0.05, 0), Vector2(0.055, 0.02), Vector2(0.045, 0.02), Vector2(0, 0.008)]), 16), iron, Transform3D(Basis.IDENTITY, at + Vector3(-0.16, 0.75, -0.08)))
		_stool(at + Vector3(0.72, 0, 0.2), 0.46)
		_stool(at + Vector3(-0.5, 0, -0.55), 0.46)


func _stool(at: Vector3, tall: float) -> void:
	_batch.add_arrays(MeshKit.lathe_arrays(PackedVector2Array([Vector2(0, tall - 0.06), Vector2(0.17, tall - 0.055), Vector2(0.18, tall - 0.02), Vector2(0.16, tall), Vector2(0, tall)]), 20), PBRMaterialLibrary.worn(Color("5a1f22"), 0.5), Transform3D(Basis.IDENTITY, at))
	for i: int in 4:
		var turn: float = TAU * i / 4.0 + 0.4
		_batch.bar(at + Vector3(cos(turn) * 0.17, 0, sin(turn) * 0.17), at + Vector3(cos(turn) * 0.1, tall - 0.05, sin(turn) * 0.1), 0.012, PBRMaterialLibrary.material("metal"))
