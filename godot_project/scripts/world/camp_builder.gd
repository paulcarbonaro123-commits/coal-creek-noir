class_name CampBuilder
extends Node3D
## Builds the creek from CampLayout: the ground, the water, the footbridge, the shelters, the spur and its boxcar, and the woods round all of it. Looks and collision come
## from the same numbers. Everything that does something is a node in new_marrow_creek.tscn.

var _batch: StaticBatch


func _ready() -> void:
	_ground()
	_water()
	_bridge()
	_shelters()
	_spur()
	_far_bank()
	_furniture()
	_woods()
	_edges()


func _begin(label: String) -> void:
	_batch = StaticBatch.new()
	_batch.name = label
	add_child(_batch)


func _mat(slot: String, tint: Color = Color.WHITE) -> StandardMaterial3D:
	return PBRMaterialLibrary.material(slot, tint)


func _prop(slot: String, at: Vector3, turn: float = 0.0, solid: Vector3 = Vector3.ZERO, surface: String = "wood", grow: float = 1.0) -> Node3D:
	var out: Node3D = PropLoader.spawn(slot, _batch, StandIns.nothing, Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * grow), at))
	if solid.y > 0.0:
		var shape: BoxShape3D = BoxShape3D.new()
		shape.size = solid
		_batch.solid_shape(shape, Transform3D(Basis(Vector3.UP, turn), at + Vector3.UP * solid.y * 0.5), surface)
	return out


# ------------------------------------------------------------------ ground
func _ground() -> void:
	var wide: int = int((CampLayout.EAST - CampLayout.WEST) / CampLayout.CELL) + 1
	var deep: int = int((CampLayout.SOUTH - CampLayout.NORTH) / CampLayout.CELL) + 1
	var points: PackedVector3Array = PackedVector3Array()
	var normals: PackedVector3Array = PackedVector3Array()
	var colors: PackedColorArray = PackedColorArray()
	var faces: PackedInt32Array = PackedInt32Array()
	for row: int in deep:
		for column: int in wide:
			var x: float = CampLayout.WEST + column * CampLayout.CELL
			var z: float = CampLayout.NORTH + row * CampLayout.CELL
			points.append(CampLayout.on_ground(x, z))
			var slope: Vector3 = Vector3(CampLayout.height(x - 0.3, z) - CampLayout.height(x + 0.3, z), 0.6, CampLayout.height(x, z - 0.3) - CampLayout.height(x, z + 0.3))
			normals.append(slope.normalized())
			var bare: float = CampLayout.bare(x, z)
			colors.append(Color(bare, bare, bare))
	for row: int in deep - 1:
		for column: int in wide - 1:
			var a: int = row * wide + column
			faces.append_array(PackedInt32Array([a, a + 1, a + wide, a + 1, a + wide + 1, a + wide]))
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = faces
	var mesh: ArrayMesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_begin("Ground")
	var body: MeshInstance3D = MeshKit.instance(mesh, PBRMaterialLibrary.wet_into("dirt", "forest", 0.6))
	body.name = "Earth"
	_batch.add_child(body)
	_batch.solid_shape(mesh.create_trimesh_shape(), Transform3D.IDENTITY, "dirt")


func _water() -> void:
	_begin("Creek")
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows: int = 60
	for i: int in rows + 1:
		var z: float = lerpf(CampLayout.NORTH, CampLayout.SOUTH, float(i) / rows)
		for side: int in 7:
			var across: float = (side - 3) / 3.0 * 3.6
			tool.set_uv(Vector2(across, z))
			tool.set_normal(Vector3.UP)
			tool.set_tangent(Plane(1, 0, 0, 1))
			tool.add_vertex(Vector3(CampLayout.creek_x(z) + across, CampLayout.WATER_Y - (z - CampLayout.NORTH) * 0.002, z))
	for i: int in rows:
		for side: int in 6:
			var a: int = i * 7 + side
			for index: int in [a, a + 1, a + 7, a + 1, a + 8, a + 7]:
				tool.add_index(index)
	var water: MeshInstance3D = MeshKit.instance(tool.commit(), PBRMaterialLibrary.creek())
	water.name = "Water"
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_batch.add_child(water)
	for z: float in [-22.0, -8.0, 4.0, 18.0]:
		var rush: AudioStreamPlayer3D = SoundBank.make_speaker("creek", -7.0, 26.0)
		rush.position = Vector3(CampLayout.creek_x(z), CampLayout.WATER_Y, z)
		rush.unit_size = 5.0
		_batch.add_child(rush)
		rush.play(randf() * 3.0)
	# Things the water has to go round.
	for i: int in 26:
		var z: float = lerpf(CampLayout.NORTH + 1.0, CampLayout.SOUTH - 1.0, (i + 0.5) / 26.0)
		if absf(z) < 2.2:
			continue
		var side: float = (hash(i * 31) % 100) / 100.0 * 6.0 - 3.0
		var x: float = CampLayout.creek_x(z) + side
		var size: float = 0.28 + (hash(i * 17) % 50) / 100.0
		_prop("rock_a" if i % 2 == 0 else "rock_b", CampLayout.on_ground(x, z) + Vector3.DOWN * 0.12, i * 1.9, Vector3(0.8, 0.8, 1.3) * size, "concrete", size)


# ------------------------------------------------------------- the footbridge
func _bridge() -> void:
	_begin("Bridge")
	var z: float = CampLayout.BRIDGE_Z
	var middle: float = CampLayout.creek_x(z)
	var from: float = middle - 6.0
	var to: float = middle + 6.0
	var bark: Material = _mat("bark")
	var deck: Material = _mat("wood", Color("b0a596"))
	for side: float in [-0.72, 0.72]:
		_batch.bar(Vector3(from, CampLayout.DECK_Y - 0.21, z + side), Vector3(to, CampLayout.DECK_Y - 0.21, z + side), 0.15, bark)
	var x: float = from
	var i: int = 0
	while x < to - 0.1:
		# The third one is only there to be polite.
		var loose: float = 0.05 if i == 2 else ((hash(i * 13) % 100) / 100.0 - 0.5) * 0.02
		_batch.turned_box(Vector3(x + 0.13, CampLayout.DECK_Y - 0.028 + absf(loose) * 0.2, z + ((hash(i * 7) % 100) / 100.0 - 0.5) * 0.12), Vector3(0.235, 0.055, 1.95), Vector3(loose * 0.8, ((hash(i * 5) % 100) / 100.0 - 0.5) * 0.05, loose), deck, 0.012)
		x += 0.262
		i += 1
	_batch.solid(Vector3(from, CampLayout.DECK_Y - 0.14, z - 0.98), Vector3(to, CampLayout.DECK_Y, z + 0.98), "wood")
	# Legs, a rail on each side, and rope where the rail gave out.
	for leg: float in [-2.1, 2.1]:
		for side: float in [-0.78, 0.78]:
			var foot: Vector3 = CampLayout.on_ground(middle + leg, z + side)
			_batch.bar(foot + Vector3.DOWN * 0.3, Vector3(middle + leg, CampLayout.DECK_Y - 0.2, z + side), 0.095, bark)
			_batch.solid(foot + Vector3(-0.09, -0.3, -0.09), Vector3(middle + leg + 0.09, CampLayout.DECK_Y - 0.2, z + side + 0.09), "wood")
		_batch.bar(Vector3(middle + leg, -1.1, z - 0.78), Vector3(middle + leg, -0.35, z + 0.78), 0.05, bark)
	for side: float in [-1.0, 1.0]:
		var last: Vector3 = Vector3.INF
		for post: int in 5:
			var at: Vector3 = Vector3(lerpf(from + 0.3, to - 0.3, post / 4.0), CampLayout.DECK_Y, z + side * 0.93)
			_batch.bar(at + Vector3.DOWN * 0.3, at + Vector3.UP * 0.98, 0.045, bark)
			if last != Vector3.INF:
				if side < 0.0 and post == 3:
					_rope(last + Vector3.UP * 0.92, at + Vector3.UP * 0.92, 0.16)
				else:
					_batch.bar(last + Vector3.UP * 0.92, at + Vector3.UP * 0.92, 0.038, bark)
			last = at
		_batch.solid(Vector3(from + 0.3, CampLayout.DECK_Y, z + side * 0.93 - 0.04), Vector3(to - 0.3, CampLayout.DECK_Y + 1.0, z + side * 0.93 + 0.04), "wood")
	# A step of packed dirt and a plank at each end.
	for end: float in [from - 0.35, to + 0.35]:
		_batch.block(Vector3(end - 0.45, -0.3, z - 0.9), Vector3(end + 0.45, 0.07, z + 0.9), _mat("wood", Color("8d8377")), "wood", 0.03)
	_batch.commit("bridge")


func _rope(from: Vector3, to: Vector3, sag: float) -> void:
	var last: Vector3 = from
	for i: int in range(1, 11):
		var t: float = i / 10.0
		var at: Vector3 = from.lerp(to, t) - Vector3.UP * sag * 4.0 * t * (1.0 - t)
		_batch.add(MeshKit.bar(last, at, 0.014, 6), PBRMaterialLibrary.worn(Color("8d7a58"), 0.95, 0.0, 0.1), Transform3D.IDENTITY)
		last = at


# ----------------------------------------------------------------- shelters
## A tarp tied to four poles, hanging the way cloth does: down in the middle, up at the ties, and flapping a little where nobody finished the job. Corners go round in order.
func _tarp(corners: Array[Vector3], sag: float, color: Color) -> void:
	const ACROSS: int = 14
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(0)
	for row: int in ACROSS + 1:
		for column: int in ACROSS + 1:
			var u: float = float(column) / ACROSS
			var v: float = float(row) / ACROSS
			var at: Vector3 = corners[0].lerp(corners[1], u).lerp(corners[3].lerp(corners[2], u), v)
			var belly: float = 16.0 * u * (1.0 - u) * v * (1.0 - v)
			var hem: float = maxf(4.0 * u * (1.0 - u) * (1.0 if v < 0.02 or v > 0.98 else 0.0), 4.0 * v * (1.0 - v) * (1.0 if u < 0.02 or u > 0.98 else 0.0))
			var crease: float = sin(u * 23.0 + v * 7.0) * 0.012 + sin(v * 31.0 - u * 11.0) * 0.009
			tool.add_vertex(at - Vector3.UP * (sag * belly + hem * sag * 0.45 + crease))
	for row: int in ACROSS:
		for column: int in ACROSS:
			var a: int = row * (ACROSS + 1) + column
			for index: int in [a, a + 1, a + ACROSS + 1, a + 1, a + ACROSS + 2, a + ACROSS + 1]:
				tool.add_index(index)
	tool.generate_normals()
	var cloth: StandardMaterial3D = PBRMaterialLibrary.worn(color, 0.42, 0.0, 0.8).duplicate() as StandardMaterial3D
	cloth.cull_mode = BaseMaterial3D.CULL_DISABLED
	# A fire underneath shows through it.
	cloth.backlight_enabled = true
	cloth.backlight = color.lightened(0.15) * 0.7
	_batch.add_child(MeshKit.instance(tool.commit(), cloth))
	for i: int in 4:
		var foot: Vector3 = CampLayout.on_ground(corners[i].x, corners[i].z)
		_batch.bar(foot + Vector3.DOWN * 0.2, corners[i] + Vector3.UP * 0.07, 0.036, _mat("bark"))
		_batch.solid(foot + Vector3(-0.05, 0, -0.05), corners[i] + Vector3(0.05, 0, 0.05), "wood")
		# Guyed out, to a peg.
		var out: Vector3 = (corners[i] - (corners[0] + corners[2]) * 0.5) * Vector3(1, 0, 1)
		var peg: Vector3 = CampLayout.on_ground(corners[i].x + out.normalized().x * 0.8, corners[i].z + out.normalized().z * 0.8)
		_batch.add(MeshKit.bar(corners[i], peg, 0.006, 5), PBRMaterialLibrary.worn(Color("8d7a58"), 0.95, 0.0, 0.1), Transform3D.IDENTITY)
	_batch.solid_shape(_slab((corners[1] - corners[0]).length(), (corners[3] - corners[0]).length()), Transform3D(Basis.IDENTITY, (corners[0] + corners[1] + corners[2] + corners[3]) * 0.25 + Vector3.DOWN * sag * 0.5), "snow")


static func _slab(x: float, z: float) -> BoxShape3D:
	var out: BoxShape3D = BoxShape3D.new()
	out.size = Vector3(x, 0.06, z)
	return out


## Pallets for a floor.
func _floor(from: Vector3, columns: int, rows: int) -> void:
	for column: int in columns:
		for row: int in rows:
			var at: Vector3 = from + Vector3(column * 0.86, 0, row * 1.26)
			at.y = CampLayout.height(at.x, at.z) - 0.05
			_prop("pallet", at, (hash(column * 7 + row) % 10) * 0.012, Vector3(0.82, 0.15, 1.22))


func _shelters() -> void:
	_begin("Shelters")
	var blue: Color = Color("1f4f86")
	# The kitchen, open to the barrel on its south side.
	_tarp([Vector3(-13.0, 2.75, -13.6), Vector3(-8.0, 2.65, -13.8), Vector3(-7.8, 2.2, -10.0), Vector3(-13.1, 2.15, -10.1)], 0.22, blue)
	_floor(Vector3(-12.4, 0, -13.0), 5, 2)
	_prop("tarp_box", CampLayout.on_ground(-13.9, -12.4), 0.3, Vector3(1.1, 1.25, 1.1))
	# The radio table's, lower and greener.
	_tarp([Vector3(-5.4, 2.45, -14.4), Vector3(-1.7, 2.6, -14.2), Vector3(-1.6, 2.15, -11.2), Vector3(-5.5, 2.05, -11.3)], 0.18, Color("31513c"))
	_floor(Vector3(-4.9, 0, -13.7), 4, 2)
	_table(Vector3(-3.6, 0.1, -13.1), 1.7)
	# Somebody's place, further back, with the flap down.
	_tarp([Vector3(-20.6, 2.5, -9.6), Vector3(-16.8, 2.6, -10.2), Vector3(-16.4, 2.0, -6.6), Vector3(-20.4, 1.95, -6.2)], 0.24, blue.darkened(0.15))
	_floor(Vector3(-20.0, 0, -9.2), 4, 2)
	_prop("tarp_box", CampLayout.on_ground(-19.6, -8.9), -0.2, Vector3(1.1, 1.25, 1.1))
	_prop("shack", CampLayout.on_ground(-16.6, -15.6), 0.35, Vector3(3.2, 2.4, 2.8))
	_prop("tent", CampLayout.on_ground(-8.6, 11.0), 0.5, Vector3(2.7, 1.8, 2.7), "snow")
	_prop("tent", CampLayout.on_ground(-13.4, 8.6), 1.3, Vector3(2.7, 1.8, 2.7), "snow", 0.95)
	_batch.commit("shelters")


## Two trestles and a door.
func _table(at: Vector3, wide: float) -> void:
	var wood: Material = _mat("wood", Color("a39686"))
	at.y = CampLayout.height(at.x, at.z) + 0.1
	_batch.block(at + Vector3(-wide * 0.5, 0.72, -0.38), at + Vector3(wide * 0.5, 0.76, 0.38), wood, "wood", 0.012)
	for x: float in [-wide * 0.5 + 0.2, wide * 0.5 - 0.2]:
		for z: float in [-0.3, 0.3]:
			_batch.bar(at + Vector3(x - 0.08, 0, z), at + Vector3(x, 0.72, z * 0.7), 0.025, wood)
			_batch.bar(at + Vector3(x + 0.08, 0, z), at + Vector3(x, 0.72, z * 0.7), 0.025, wood)
	_batch.solid(at + Vector3(-wide * 0.5 + 0.1, 0, -0.3), at + Vector3(wide * 0.5 - 0.1, 0.72, 0.3), "wood")


# ---------------------------------------------------------- the dead rail spur
func _spur() -> void:
	_begin("Spur")
	var rust: Material = _mat("rust")
	var tie: Material = _mat("wood", Color("6f665c"))
	var x: float = CampLayout.TRACK_X
	var z: float = -24.0
	var i: int = 0
	while z < 16.0:
		var gone: bool = hash(i * 11) % 9 == 0 and absf(z - float(CampLayout.CAR["z"])) > 7.0
		if not gone:
			_batch.turned_box(CampLayout.on_ground(x, z) + Vector3(0, 0.05, 0), Vector3(2.5, 0.16, 0.24), Vector3(0, ((hash(i * 3) % 100) / 100.0 - 0.5) * 0.09, 0), tie, 0.02)
		z += 0.62
		i += 1
	for side: float in [-0.7175, 0.7175]:
		_batch.box(Vector3(x + side - 0.06, 0.13, -24.0), Vector3(x + side + 0.06, 0.15, 16.0), rust, 0.004)
		_batch.box(Vector3(x + side - 0.012, 0.15, -24.0), Vector3(x + side + 0.012, 0.25, 16.0), rust, 0.003)
		_batch.box(Vector3(x + side - 0.035, 0.25, -24.0), Vector3(x + side + 0.035, 0.285, 16.0), _mat("metal", Color("9a7f6c")), 0.008)
	_batch.solid(Vector3(x - 1.1, -0.1, -24.0), Vector3(x + 1.1, 0.16, 16.0), "wood")
	# The end of the line.
	for side: float in [-0.7, 0.7]:
		_batch.bar(Vector3(x + side, 0, 15.2), Vector3(x + side, 1.15, 15.2), 0.09, rust)
		_batch.bar(Vector3(x + side, 0.1, 13.9), Vector3(x + side, 1.05, 15.2), 0.07, rust)
	_batch.block(Vector3(x - 1.1, 0.8, 15.1), Vector3(x + 1.1, 1.15, 15.35), tie, "wood", 0.02)
	_boxcar()
	_batch.commit("spur")


## Steel ribs over planks, with the west door slid open and the north end shut off behind chain-link. The gate in that is a node in the scene.
func _boxcar() -> void:
	var c: Dictionary = CampLayout.CAR
	var x0: float = float(c["x"]) - float(c["half_x"])
	var x1: float = float(c["x"]) + float(c["half_x"])
	var z0: float = float(c["z"]) - float(c["half_z"])
	var z1: float = float(c["z"]) + float(c["half_z"])
	var y0: float = c["floor"]
	var y1: float = c["roof"]
	var skin: Material = _mat("wood", Color("8c4a38"))
	var inside: Material = _mat("wood", Color("a08c74"))
	var rib: Material = _mat("rust", Color("a4705a"))
	var door0: float = c["door0"]
	var door1: float = c["door1"]
	# Floor and sills.
	_batch.block(Vector3(x0, y0 - 0.16, z0), Vector3(x1, y0, z1), inside, "wood", 0.01)
	_batch.box(Vector3(x0 - 0.06, y0 - 0.34, z0 - 0.05), Vector3(x1 + 0.06, y0 - 0.14, z1 + 0.05), rib, 0.02)
	for run: Array in [[x0, z0, door0], [x0, door1, z1], [x1, z0, z1]]:
		var out: float = -1.0 if run[0] == x0 else 1.0
		var wall: float = run[0]
		_batch.block(Vector3(minf(wall, wall + out * 0.07), y0, run[1]), Vector3(maxf(wall, wall + out * 0.07), y1, run[2]), skin, "wood", 0.006)
		_batch.box(Vector3(minf(wall, wall - out * 0.03), y0, run[1]), Vector3(maxf(wall, wall - out * 0.03), y1 - 0.02, run[2]), inside, 0.004)
		var z: float = run[1]
		while z <= float(run[2]) + 0.01:
			_batch.box(Vector3(minf(wall + out * 0.05, wall + out * 0.14), y0 - 0.1, z - 0.05), Vector3(maxf(wall + out * 0.05, wall + out * 0.14), y1, z + 0.05), rib, 0.014)
			z += maxf(0.6, (float(run[2]) - float(run[1])) / roundf((float(run[2]) - float(run[1])) / 1.0))
	for z: float in [z0, z1]:
		var out: float = -1.0 if z == z0 else 1.0
		_batch.block(Vector3(x0, y0, minf(z, z + out * 0.07)), Vector3(x1, y1, maxf(z, z + out * 0.07)), skin, "wood", 0.006)
		# The bit under the pitch of the roof.
		_batch.add(MeshKit.cutout(PackedVector2Array([Vector2(-1.5, -0.02), Vector2(1.5, -0.02), Vector2(1.5, 0.05), Vector2(0, 0.24), Vector2(-1.5, 0.05)]), 0.06), skin, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(c["x"], y1, z)))
		for x: float in [x0, x1]:
			_batch.box(Vector3(x - 0.09, y0 - 0.2, z - 0.09), Vector3(x + 0.09, y1 + 0.05, z + 0.09), rib, 0.02)
	# The door, slid back along the outside on its rail.
	_batch.box(Vector3(x0 - 0.2, y1 - 0.14, door0 - 2.6), Vector3(x0 - 0.12, y1 - 0.06, door1 + 0.1), rib, 0.01)
	_batch.block(Vector3(x0 - 0.19, y0 - 0.05, door0 - 2.45), Vector3(x0 - 0.12, y1 - 0.12, door0 - 0.02), skin, "wood", 0.01)
	for y: float in [y0 + 0.3, y1 - 0.5]:
		_batch.box(Vector3(x0 - 0.23, y, door0 - 2.45), Vector3(x0 - 0.17, y + 0.09, door0 - 0.02), rib, 0.01)
	# A roof that turns water off both sides, and a walk along the top.
	for side: float in [-1.0, 1.0]:
		var half: float = float(c["half_x"]) + 0.18
		_batch.turned_box(Vector3(float(c["x"]) + side * half * 0.5, y1 + 0.13, c["z"]), Vector3(half + 0.02, 0.05, z1 - z0 + 0.24), Vector3(0, 0, -side * 0.12), rib, 0.012)
	_batch.solid(Vector3(x0 - 0.15, y1, z0 - 0.1), Vector3(x1 + 0.15, y1 + 0.18, z1 + 0.1), "metal")
	_batch.box(Vector3(float(c["x"]) - 0.25, y1 + 0.24, z0), Vector3(float(c["x"]) + 0.25, y1 + 0.28, z1), inside, 0.01)
	# The partition, either side of the gate, and one railroad tie for a step up.
	var wall_z: float = c["wall"]
	var gate0: float = c["gate0"]
	_mesh_wall(Vector3(x0 + 0.03, y0, wall_z), Vector3(gate0, y0, wall_z), y1 - y0 - 0.05)
	_mesh_wall(Vector3(gate0 + 1.4, y0, wall_z), Vector3(x1 - 0.03, y0, wall_z), y1 - y0 - 0.05)
	_batch.box(Vector3(gate0, y0 + 2.32, wall_z - 0.03), Vector3(gate0 + 1.4, y1, wall_z + 0.03), rib, 0.01)
	_batch.block(Vector3(x0 - 1.25, 0.0, door0 + 0.35), Vector3(x0 - 0.62, 0.32, door1 - 0.35), _mat("wood", Color("7d7266")), "wood", 0.03)
	_batch.block(Vector3(x0 - 0.62, 0.0, door0 + 0.35), Vector3(x0 - 0.07, 0.64, door1 - 0.35), _mat("wood", Color("7d7266")), "wood", 0.03)
	for z: float in [z0 + 1.9, z1 - 1.9]:
		PropLoader.spawn("bogie", _batch, StandIns.nothing, Transform3D(Basis.IDENTITY.scaled(Vector3(0.9, 0.62, 0.9)), Vector3(c["x"], 0.27, z)))
		_batch.solid(Vector3(x0 + 0.2, 0.15, z - 1.2), Vector3(x1 - 0.2, y0 - 0.3, z + 1.2), "metal")
	for z: float in [z0 - 0.25, z1 + 0.25]:
		_batch.bar(Vector3(c["x"], y0 - 0.2, z - 0.22), Vector3(c["x"], y0 - 0.2, z + 0.22), 0.08, rib)


func _mesh_wall(from: Vector3, to: Vector3, tall: float) -> void:
	var length: float = from.distance_to(to)
	var sheet: QuadMesh = QuadMesh.new()
	sheet.size = Vector2(length, tall)
	var weave: MeshInstance3D = MeshKit.instance(sheet, StreetBuilder.chain_link(), (from + to) * 0.5 + Vector3.UP * tall * 0.5)
	weave.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_batch.add_child(weave)
	for at: Vector3 in [from, to]:
		_batch.bar(at, at + Vector3.UP * tall, 0.028, _mat("metal"))
	_batch.solid(from + Vector3(0, 0, -0.04), to + Vector3(0, tall, 0.04), "metal")


# --------------------------------------------------------- the crew's pallets
func _far_bank() -> void:
	_begin("Pallets")
	for load_at: Array in [[23.6, 5.2, 0.1], [25.8, 5.6, -0.15], [23.9, 7.6, 0.25], [26.1, 8.0, 1.6]]:
		_prop("tarp_pallets", CampLayout.on_ground(load_at[0], load_at[1]), load_at[2], Vector3(1.75, 1.03, 1.5), "wood")
	_prop("generator", CampLayout.on_ground(21.8, 7.6), 0.7, Vector3(0.85, 0.6, 0.6), "metal")
	var hum: AudioStreamPlayer3D = SoundBank.make_speaker("lathe", -13.0, 18.0)
	hum.position = CampLayout.on_ground(21.8, 7.6) + Vector3.UP * 0.4
	_batch.add_child(hum)
	hum.play()
	for can: Vector2 in [Vector2(22.5, 8.5), Vector2(22.9, 8.3)]:
		_prop("jerrycan", CampLayout.on_ground(can.x, can.y), can.x * 3.0, Vector3(0.34, 0.46, 0.16), "metal")
	_prop("stump", CampLayout.on_ground(23.2, -9.6), 0.4, Vector3(0.8, 0.45, 0.8))
	# A work light on a pole, which is how they can be seen from the camp.
	var foot: Vector3 = CampLayout.on_ground(24.8, 9.4)
	_batch.bar(foot, foot + Vector3.UP * 3.4, 0.04, _mat("metal"))
	_batch.solid(foot + Vector3(-0.05, 0, -0.05), foot + Vector3(0.05, 3.4, 0.05), "metal")
	_batch.commit("pallets")


func _furniture() -> void:
	_begin("Camp")
	_prop("firewood", CampLayout.on_ground(3.4, -6.4), 0.4, Vector3(0.95, 1.0, 2.3))
	_prop("log_pile", CampLayout.on_ground(6.4, -8.2), 0.25, Vector3(3.5, 0.65, 1.2))
	_prop("stump", CampLayout.on_ground(4.6, -4.6), 1.1, Vector3(0.8, 0.45, 0.8))
	_prop("picnic_table", CampLayout.on_ground(-3.6, 8.4), 0.2, Vector3(0.85, 0.76, 1.8))
	for log_at: Array in [[-10.6, -7.0, 0.1], [-6.6, -7.6, 1.9], [-20.5, 12.5, 0.8], [9.0, 14.5, 2.2], [-27.0, -11.0, 1.2]]:
		_prop("fallen_log", CampLayout.on_ground(log_at[0], log_at[1]), log_at[2], Vector3(2.7, 0.55, 0.7))
	# The tailgate end of somebody's pickup is a crate and a lamp now. The rest of it is under a tarp.
	_prop("covered_car", CampLayout.on_ground(7.4, 9.6), 0.5, Vector3(4.2, 1.35, 1.7), "metal")
	PropLoader.spawn("sedan_howard", _batch, StandIns.sedan.bind(Color("1d2126")), Transform3D(Basis(Vector3.UP, PI), CampLayout.on_ground(-29.5, 1.9)))
	var car: Vector3 = CampLayout.on_ground(-29.5, 1.9)
	_batch.solid(car + Vector3(-2.4, 0.15, -0.9), car + Vector3(2.4, 0.95, 0.9), "metal")
	_batch.solid(car + Vector3(-1.1, 0.95, -0.75), car + Vector3(1.4, 1.42, 0.75), "metal")
	# The stop. Route 17 comes this far on paper.
	var post: Vector3 = CampLayout.on_ground(-23.5, -3.2)
	_batch.bar(post + Vector3.DOWN * 0.2, post + Vector3.UP * 2.5, 0.035, _mat("metal"))
	_batch.solid(post + Vector3(-0.05, 0, -0.05), post + Vector3(0.05, 2.5, 0.05), "metal")
	_batch.box(post + Vector3(-0.26, 1.95, 0.03), post + Vector3(0.26, 2.45, 0.055), PBRMaterialLibrary.worn(Color("6b5a24"), 0.5), 0.012)
	for words: Array in [["17", 2.27, 0.0042], ["NO SERVICE", 2.05, 0.0009]]:
		var sign_words: Label3D = Label3D.new()
		sign_words.text = words[0]
		sign_words.font_size = 64
		sign_words.pixel_size = words[2]
		sign_words.modulate = Color("15130d")
		sign_words.outline_size = 0
		sign_words.shaded = true
		sign_words.double_sided = false
		sign_words.position = post + Vector3(0, words[1], 0.058)
		_batch.add_child(sign_words)
	# Wash that will never dry, and a swing in a tree.
	_rope(CampLayout.on_ground(-15.0, -4.2) + Vector3.UP * 2.0, CampLayout.on_ground(-6.5, -4.6) + Vector3.UP * 2.0, 0.12)
	for i: int in 2:
		var at: Vector3 = CampLayout.on_ground([-15.0, -6.5][i], [-4.2, -4.6][i])
		_batch.bar(at, at + Vector3.UP * 2.1, 0.035, _mat("bark"))
		_batch.solid(at + Vector3(-0.05, 0, -0.05), at + Vector3(0.05, 2.1, 0.05), "wood")
	for i: int in 5:
		var x: float = -13.8 + i * 1.5
		var cloth: StandardMaterial3D = PBRMaterialLibrary.worn([Color("6a6e72"), Color("7a4a3a"), Color("8b8672"), Color("3d4c5c"), Color("756a55")][i], 0.95, 0.0, 0.5).duplicate() as StandardMaterial3D
		cloth.cull_mode = BaseMaterial3D.CULL_DISABLED
		var sheet: QuadMesh = QuadMesh.new()
		sheet.size = Vector2(0.62 + (i % 3) * 0.16, 0.8 + (i % 2) * 0.24)
		_batch.add_child(MeshKit.instance(sheet, cloth, Vector3(x, 1.42 - (i % 2) * 0.08, -4.25 - i * 0.05), Vector3(0.05, 0.05 * (i - 2), 0.02 * (i - 2))))
	_batch.commit("camp")


# ------------------------------------------------------------------ the woods
func _woods() -> void:
	_begin("Woods")
	var spots: Array[Transform3D] = []
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = 1704
	for i: int in 900:
		if spots.size() >= 150:
			break
		var x: float = random.randf_range(CampLayout.WEST - 7.0, CampLayout.EAST + 7.0)
		var z: float = random.randf_range(CampLayout.NORTH - 7.0, CampLayout.SOUTH + 7.0)
		var edge: float = minf(minf(x - CampLayout.WEST, CampLayout.EAST - x), minf(z - CampLayout.NORTH, CampLayout.SOUTH - z))
		# Thick at the edges, thin in the camp, and never in the road or the water.
		if edge > 6.0 and random.randf() > 0.3:
			continue
		if absf(z) < 4.2 or absf(x - CampLayout.creek_x(z)) < 6.6 or absf(x - CampLayout.TRACK_X) < 3.2:
			continue
		if CampLayout.CLEARINGS.any(func(c: Vector3) -> bool: return Vector2(x - c.x, z - c.y).length() < c.z):
			continue
		if spots.any(func(t: Transform3D) -> bool: return Vector2(t.origin.x - x, t.origin.z - z).length() < 2.1):
			continue
		var size: float = random.randf_range(0.85, 1.7)
		var foot: Vector3 = CampLayout.on_ground(clampf(x, CampLayout.WEST, CampLayout.EAST), clampf(z, CampLayout.NORTH, CampLayout.SOUTH))
		spots.append(Transform3D(Basis(Vector3.UP, random.randf() * TAU).scaled(Vector3(size, size * random.randf_range(0.95, 1.25), size)), Vector3(x, foot.y - 0.1, z)))
		if edge > 0.0:
			_batch.solid(Vector3(x - 0.17, foot.y - 0.2, z - 0.17), Vector3(x + 0.17, foot.y + 4.0, z + 0.17), "wood")
	if not PropLoader.scatter("pine", _batch, spots):
		for at: Transform3D in spots:
			PropLoader.spawn("pine", _batch, StandIns.pine, at)
	# And the rest of the wood, which nobody can get to: tall enough to hide the town.
	var beyond: Array[Transform3D] = []
	for i: int in 1500:
		if beyond.size() >= 340:
			break
		var x: float = random.randf_range(CampLayout.WEST - 34.0, CampLayout.EAST + 34.0)
		var z: float = random.randf_range(CampLayout.NORTH - 34.0, CampLayout.SOUTH + 34.0)
		var out: float = maxf(maxf(CampLayout.WEST - x, x - CampLayout.EAST), maxf(CampLayout.NORTH - z, z - CampLayout.SOUTH))
		if out < 5.0 or beyond.any(func(t: Transform3D) -> bool: return Vector2(t.origin.x - x, t.origin.z - z).length() < 2.6):
			continue
		var size: float = random.randf_range(1.6, 2.5)
		beyond.append(Transform3D(Basis(Vector3.UP, random.randf() * TAU).scaled(Vector3(size, size * 1.15, size)), Vector3(x, -0.2, z)))
	if PropLoader.scatter("pine", _batch, beyond):
		(_batch.get_child(_batch.get_child_count() - 1) as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i: int in 14:
		var x: float = random.randf_range(CampLayout.WEST + 2.0, CampLayout.EAST - 2.0)
		var z: float = random.randf_range(8.0, 25.0) * (1.0 if i % 2 == 0 else -1.0)
		if absf(x - CampLayout.creek_x(z)) < 7.0 or absf(x - CampLayout.TRACK_X) < 3.5 or CampLayout.CLEARINGS.any(func(c: Vector3) -> bool: return Vector2(x - c.x, z - c.y).length() < c.z):
			continue
		var size: float = random.randf_range(0.6, 1.3)
		_prop("rock_a" if i % 3 == 0 else "rock_b", CampLayout.on_ground(x, z) + Vector3.DOWN * 0.15, random.randf() * TAU, Vector3(1.0, 0.7, 1.7) * size, "concrete", size)
	_batch.commit("woods")


## Past the last of the trees there is only more of them.
func _edges() -> void:
	_begin("Edges")
	for wall: Array in [[CampLayout.WEST - 1.0, CampLayout.NORTH, CampLayout.WEST + 0.6, CampLayout.SOUTH], [CampLayout.EAST - 0.6, CampLayout.NORTH, CampLayout.EAST + 1.0, CampLayout.SOUTH], [CampLayout.WEST, CampLayout.NORTH - 1.0, CampLayout.EAST, CampLayout.NORTH + 0.6], [CampLayout.WEST, CampLayout.SOUTH - 0.6, CampLayout.EAST, CampLayout.SOUTH + 1.0]]:
		_batch.solid(Vector3(wall[0], -4.0, wall[1]), Vector3(wall[2], 14.0, wall[3]), "wood")
	# Ground beyond the edge, for the trees that stand on it.
	var far: Material = _mat("forest", Color("8a8378"))
	for slab: Array in [[-80.0, -80.0, CampLayout.WEST, 80.0], [CampLayout.EAST, -80.0, 80.0, 80.0], [CampLayout.WEST, -80.0, CampLayout.EAST, CampLayout.NORTH], [CampLayout.WEST, CampLayout.SOUTH, CampLayout.EAST, 80.0]]:
		_batch.box(Vector3(slab[0], -0.6, slab[1]), Vector3(slab[2], 0.02, slab[3]), far, 0.0)
	_batch.commit("edges")
