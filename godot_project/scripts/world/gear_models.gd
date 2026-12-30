class_name GearModels
extends RefCounted
## Stand-ins for what milestone 1.5 added: loose things in the alley, what people have lost, dice, and the smaller work off the machinist's bench.


static func _put(into: Node3D, mesh: Mesh, material: Material, at: Vector3 = Vector3.ZERO, turn: Vector3 = Vector3.ZERO) -> void:
	into.add_child(MeshKit.instance(mesh, material, at, turn))


static func _box(into: Node3D, low: Vector3, high: Vector3, material: Material, bevel: float = 0.004) -> void:
	_put(into, MeshKit.box((high - low).abs(), bevel), material, (low + high) * 0.5)


static func _steel(tint: Color = Color.WHITE) -> Material:
	return PBRMaterialLibrary.material("gunsteel", tint)


static func _brass() -> Material:
	return PBRMaterialLibrary.material("gunsteel", Color("e0a94e"))


# ------------------------------------------------------------------- out at the creek
## Somebody's coat collar, turned up, open at the front where it comes to two points.
static func collar(into: Node3D) -> void:
	const ROUND: int = 40
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(0)
	for i: int in ROUND + 1:
		var turn: float = lerpf(-2.75, 2.75, float(i) / ROUND)
		var point: float = smoothstep(1.6, 2.75, absf(turn))
		# Up the neck, over the fold, and down the outside.
		for spot: Vector2 in [Vector2(0.066, -0.022), Vector2(0.063, 0.045 - point * 0.022), Vector2(0.07, 0.051 - point * 0.022), Vector2(0.084 + point * 0.012, 0.02 - point * 0.045), Vector2(0.09 + point * 0.016, -0.008 - point * 0.075)]:
			tool.add_vertex(Vector3(sin(turn) * spot.x, spot.y, -cos(turn) * spot.x * 0.92))
	for i: int in ROUND:
		for ring: int in 4:
			var a: int = i * 5 + ring
			for index: int in [a, a + 1, a + 5, a + 1, a + 6, a + 5]:
				tool.add_index(index)
	tool.generate_normals()
	var wool: StandardMaterial3D = PBRMaterialLibrary.worn(Color("3a3f45"), 0.95, 0.0, 0.05).duplicate() as StandardMaterial3D
	wool.cull_mode = BaseMaterial3D.CULL_DISABLED
	into.add_child(MeshKit.instance(tool.commit(), wool))


## A leather cuff with a steel stay sewn into it, bent over at the end.
static func hook_cuff(into: Node3D) -> void:
	var hide: Material = PBRMaterialLibrary.worn(Color("3a2416"), 0.55, 0.0, 0.06)
	_put(into, MeshKit.lathe(PackedVector2Array([Vector2(0.036, -0.035), Vector2(0.041, -0.036), Vector2(0.044, -0.02), Vector2(0.044, 0.02), Vector2(0.041, 0.036), Vector2(0.036, 0.035)]), 34), hide)
	for y: float in [-0.024, 0.024]:
		_put(into, MeshKit.lathe(PackedVector2Array([Vector2(0.0438, y - 0.002), Vector2(0.0452, y), Vector2(0.0438, y + 0.002)]), 34), PBRMaterialLibrary.worn(Color("b9a27a"), 0.9, 0.0, 0.05))
	_put(into, MeshKit.box(Vector3(0.014, 0.1, 0.0035), 0.0015), _steel(), Vector3(0, 0.012, 0.047))
	var last: Vector3 = Vector3(0, 0.06, 0.047)
	for i: int in range(1, 9):
		var turn: float = PI * 0.8 * i / 8.0
		var at: Vector3 = Vector3(0, 0.06 + sin(turn) * 0.017, 0.064 - cos(turn) * 0.017)
		_put(into, MeshKit.bar(last, at, 0.0042, 10), _steel())
		last = at
	for x: float in [-0.013, 0.013]:
		_put(into, MeshKit.bar(Vector3(x, 0.0, 0.043), Vector3(x, 0.0, 0.0485), 0.004, 12), _brass())


## Two cells, a hand warmer and a good deal of tape.
static func battery_heater(into: Node3D) -> void:
	var cell: Material = PBRMaterialLibrary.worn(Color("23303c"), 0.4, 0.2, 0.05)
	for x: float in [-0.018, 0.018]:
		_put(into, MeshKit.bar(Vector3(x, 0, 0), Vector3(x, 0.066, 0), 0.016, 26), cell)
		_put(into, MeshKit.bar(Vector3(x, 0.066, 0), Vector3(x, 0.07, 0), 0.006, 14), _steel())
	_box(into, Vector3(-0.034, 0.012, 0.014), Vector3(0.034, 0.054, 0.024), PBRMaterialLibrary.worn(Color("7a3320"), 0.7, 0.0, 0.06), 0.004)
	for y: float in [0.008, 0.05]:
		_box(into, Vector3(-0.0365, y, -0.0185), Vector3(0.0365, y + 0.011, 0.0265), PBRMaterialLibrary.worn(Color("17181a"), 0.45, 0.0, 0.05), 0.006)
	_put(into, MeshKit.bar(Vector3(-0.018, 0.068, 0), Vector3(0.018, 0.068, 0), 0.0025, 8), PBRMaterialLibrary.material("gunsteel", Color("d08050")))


## Three rounds with their noses drilled, stood on end.
static func lock_slug(into: Node3D) -> void:
	for i: int in 3:
		var at: Vector3 = Vector3((i - 1) * 0.016, 0, 0.004 if i == 1 else 0.0)
		_put(into, MeshKit.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.0058, 0), Vector2(0.0058, 0.0012), Vector2(0.005, 0.002), Vector2(0.005, 0.031), Vector2(0, 0.031)]), 22), _brass(), at)
		_put(into, MeshKit.lathe(PackedVector2Array([Vector2(0.0046, 0.031), Vector2(0.0046, 0.036), Vector2(0.0038, 0.0405), Vector2(0.0022, 0.042), Vector2(0.0019, 0.037), Vector2(0, 0.037)]), 22), _steel(Color("a86a4a")), at)


## One of the bone ones. The pips are inked.
static func bone_die(into: Node3D) -> void:
	_put(into, MeshKit.box(Vector3.ONE * 0.044, 0.007), PBRMaterialLibrary.worn(Color("cdbf9e"), 0.42, 0.0, 0.05))
	var dark: Material = PBRMaterialLibrary.plain(Color("2a1712"), 0.8)
	_pips(into, dark)


# ------------------------------------------------------------------- the shops
## A bakelite set with a cloth front and a lit dial.
static func radio(into: Node3D) -> void:
	var shell: Material = PBRMaterialLibrary.worn(Color("3a2114"), 0.28, 0.0, 0.2)
	_box(into, Vector3(-0.15, 0.008, -0.08), Vector3(0.15, 0.2, 0.07), shell, 0.028)
	_box(into, Vector3(-0.13, 0.03, 0.066), Vector3(0.03, 0.178, 0.074), PBRMaterialLibrary.worn(Color("8a7650"), 0.95, 0.0, 0.06), 0.003)
	for i: int in 6:
		_box(into, Vector3(-0.125 + i * 0.027, 0.034, 0.073), Vector3(-0.119 + i * 0.027, 0.174, 0.078), shell, 0.002)
	_box(into, Vector3(0.045, 0.115, 0.066), Vector3(0.132, 0.17, 0.0735), PBRMaterialLibrary.glow(Color("ffb860"), 1.1), 0.002)
	_box(into, Vector3(0.078, 0.118, 0.073), Vector3(0.08, 0.167, 0.0745), PBRMaterialLibrary.plain(Color("6a1a12"), 0.5), 0.0)
	for x: float in [0.063, 0.113]:
		_put(into, MeshKit.bar(Vector3(x, 0.065, 0.066), Vector3(x, 0.065, 0.088), 0.016, 20), _brass())
	for x: float in [-0.12, 0.12]:
		_box(into, Vector3(x - 0.015, 0, -0.06), Vector3(x + 0.015, 0.012, 0.05), PBRMaterialLibrary.plain(Color("0c0c0c"), 0.9))


# ------------------------------------------------------------------- the alley
static func bottle(into: Node3D) -> void:
	_put(into, MeshKit.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.034, 0), Vector2(0.036, 0.006), Vector2(0.036, 0.135), Vector2(0.03, 0.16), Vector2(0.013, 0.185), Vector2(0.012, 0.225), Vector2(0.0145, 0.227), Vector2(0.0145, 0.24), Vector2(0, 0.24)]), 20), PBRMaterialLibrary.worn(Color("33200f"), 0.1, 0.0, 0.2))
	_put(into, MeshKit.lathe(PackedVector2Array([Vector2(0.0365, 0.04), Vector2(0.0368, 0.045), Vector2(0.0368, 0.115), Vector2(0.0365, 0.12)]), 20), PBRMaterialLibrary.worn(Color("a89a78"), 0.85, 0.0, 0.2))


static func can(into: Node3D) -> void:
	_put(into, MeshKit.lathe(PackedVector2Array([Vector2(0, 0.002), Vector2(0.03, 0.002), Vector2(0.034, 0), Vector2(0.034, 0.006), Vector2(0.032, 0.01), Vector2(0.031, 0.045), Vector2(0.028, 0.055), Vector2(0.032, 0.068), Vector2(0.032, 0.1), Vector2(0.034, 0.104), Vector2(0.034, 0.11), Vector2(0.031, 0.11), Vector2(0.03, 0.02), Vector2(0, 0.02)]), 20), PBRMaterialLibrary.material("gunsteel", Color("a8705a")))


static func cinderblock(into: Node3D) -> void:
	var stone: StandardMaterial3D = PBRMaterialLibrary.material("concrete", Color("a29d94")).duplicate() as StandardMaterial3D
	stone.uv1_world_triplanar = false
	stone.uv1_scale = Vector3.ONE * 1.6
	for z: float in [-0.085, 0.085]:
		_box(into, Vector3(-0.2, 0, z - 0.015), Vector3(0.2, 0.2, z + 0.015), stone, 0.006)
	for x: float in [-0.183, 0.0, 0.183]:
		_box(into, Vector3(x - 0.017, 0.002, -0.08), Vector3(x + 0.017, 0.198, 0.08), stone, 0.006)


static func loose_board(into: Node3D) -> void:
	var wood: Material = _local_wood()
	_box(into, Vector3(-0.55, 0, -0.07), Vector3(0.5, 0.028, 0.07), wood)
	_put(into, MeshKit.cutout(PackedVector2Array([Vector2(-0.07, 0), Vector2(0.03, 0), Vector2(0.07, 0.028), Vector2(-0.05, 0.028)]), 0.1), wood, Vector3(0.53, 0, 0))
	for x: float in [-0.48, 0.4]:
		_put(into, MeshKit.bar(Vector3(x, 0.02, 0.03), Vector3(x + 0.008, 0.07, 0.034), 0.002, 6), _steel(Color("8a5a44")))


## Things that tumble carry their grain with them.
static func _local_wood() -> StandardMaterial3D:
	var wood: StandardMaterial3D = PBRMaterialLibrary.material("wood").duplicate() as StandardMaterial3D
	wood.uv1_world_triplanar = false
	return wood


static func brazier(into: Node3D) -> void:
	var iron: Material = PBRMaterialLibrary.material("rust")
	_put(into, MeshKit.lathe(PackedVector2Array([Vector2(0, 0.2), Vector2(0.16, 0.2), Vector2(0.25, 0.34), Vector2(0.27, 0.5), Vector2(0.285, 0.52), Vector2(0.285, 0.55), Vector2(0.255, 0.55), Vector2(0.24, 0.36), Vector2(0, 0.3)]), 20), iron)
	_put(into, MeshKit.mound(0.22, 0.22, 0.12, 8), PBRMaterialLibrary.glow(Color("ff5a14"), 2.4), Vector3(0, 0.4, 0))
	for i: int in 3:
		var out: Vector3 = Vector3(cos(TAU * i / 3.0), 0, sin(TAU * i / 3.0))
		_put(into, MeshKit.bar(out * 0.27, out * 0.16 + Vector3.UP * 0.26, 0.014, 8), iron)


# ------------------------------------------------------------------- the favors
static func snowblower(into: Node3D) -> void:
	var red: Material = PBRMaterialLibrary.worn(Color("7d1f18"), 0.45, 0.2)
	var iron: Material = PBRMaterialLibrary.material("metal")
	# The scoop, open at the front, with the auger in it.
	for x: float in [-0.36, 0.34]:
		_box(into, Vector3(x, 0.03, -0.05), Vector3(x + 0.02, 0.55, 0.42), red, 0.006)
	_box(into, Vector3(-0.36, 0.5, -0.05), Vector3(0.36, 0.54, 0.36), red, 0.01)
	_box(into, Vector3(-0.36, 0.03, -0.07), Vector3(0.36, 0.54, -0.04), red, 0.01)
	_put(into, MeshKit.bar(Vector3(-0.35, 0.26, 0.2), Vector3(0.35, 0.26, 0.2), 0.022), iron)
	for i: int in 20:
		var turn: float = i * 0.75
		var x: float = -0.32 + i * 0.0337
		_put(into, MeshKit.bar(Vector3(x, 0.26 + sin(turn) * 0.17, 0.2 + cos(turn) * 0.17), Vector3(x + 0.034, 0.26 + sin(turn + 0.75) * 0.17, 0.2 + cos(turn + 0.75) * 0.17), 0.014, 8), iron)
	# The chute, the engine bed with nothing much left on it, the bars.
	_put(into, MeshKit.lathe(PackedVector2Array([Vector2(0.1, 0.52), Vector2(0.09, 0.56), Vector2(0.085, 0.82), Vector2(0.075, 0.82), Vector2(0.08, 0.56)]), 18), red)
	_box(into, Vector3(-0.22, 0.24, -0.6), Vector3(0.22, 0.3, -0.06), iron, 0.01)
	_put(into, MeshKit.bar(Vector3(0, 0.3, -0.3), Vector3(0, 0.46, -0.3), 0.1, 20), PBRMaterialLibrary.material("rust"))
	for x: float in [-0.2, 0.2]:
		_put(into, MeshKit.bar(Vector3(x, 0.28, -0.5), Vector3(x, 0.92, -0.95), 0.014), iron)
		_put(into, MeshKit.bar(Vector3(x, 0.92, -0.95), Vector3(x, 0.94, -1.1), 0.02), PBRMaterialLibrary.worn(Color("17181a"), 0.8))
		_put(into, MeshKit.lathe(PackedVector2Array([Vector2(0, -0.05), Vector2(0.12, -0.05), Vector2(0.17, -0.04), Vector2(0.17, 0.04), Vector2(0.12, 0.05), Vector2(0, 0.05)]), 20), PBRMaterialLibrary.worn(Color("17181a"), 0.9), Vector3(x * 1.45, 0.17, -0.35), Vector3(0, 0, PI * 0.5))


static func carburetor(into: Node3D) -> void:
	var cast: Material = _steel(Color("a8a69c"))
	_box(into, Vector3(-0.03, 0.03, -0.024), Vector3(0.03, 0.072, 0.024), cast, 0.006)
	_put(into, MeshKit.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.02, 0), Vector2(0.026, 0.006), Vector2(0.026, 0.03), Vector2(0, 0.03)]), 20), cast)
	_put(into, MeshKit.lathe(PackedVector2Array([Vector2(0.024, 0), Vector2(0.024, 0.02), Vector2(0.018, 0.022), Vector2(0.016, 0.004), Vector2(0, 0.004)]), 20), cast, Vector3(0.028, 0.052, 0), Vector3(0, 0, -PI * 0.5))
	_put(into, MeshKit.bar(Vector3(-0.02, 0.072, 0.01), Vector3(-0.02, 0.09, 0.01), 0.006, 6), _brass())
	_put(into, MeshKit.bar(Vector3(0.012, 0.074, -0.03), Vector3(0.03, 0.082, -0.03), 0.003, 8), _steel())


static func clipboard(into: Node3D) -> void:
	_box(into, Vector3(-0.115, 0, -0.16), Vector3(0.115, 0.006, 0.16), _steel(Color("b8bcc0")), 0.002)
	_box(into, Vector3(-0.1, 0.0062, -0.13), Vector3(0.1, 0.0085, 0.15), PBRMaterialLibrary.worn(Color("cfc6ac"), 0.9), 0.001)
	_box(into, Vector3(-0.05, 0.006, -0.158), Vector3(0.05, 0.02, -0.125), _steel(), 0.004)
	last_run(into)


## The sheet on the clipboard, and the punch beside it on its chain.
static func last_run(into: Node3D) -> void:
	for i: int in 9:
		_box(into, Vector3(-0.085, 0.0086, -0.1 + i * 0.026), Vector3(0.05 + 0.03 * (i % 2), 0.0089, -0.098 + i * 0.026), PBRMaterialLibrary.plain(Color("3b3a38"), 0.9), 0.0001)
	# The punch, on its chain.
	_put(into, MeshKit.cutout(PackedVector2Array([Vector2(-0.05, 0.01), Vector2(-0.02, 0.016), Vector2(0.06, 0.03), Vector2(0.06, 0.022), Vector2(0, 0.006), Vector2(-0.05, 0.004)]), 0.014), _steel(), Vector3(0.145, 0, 0.02))
	_put(into, MeshKit.bar(Vector3(0.1, 0.008, -0.14), Vector3(0.145, 0.012, -0.03), 0.0018, 6), _steel())


static func grease_trap(into: Node3D) -> void:
	var skin: Material = PBRMaterialLibrary.material("rust", Color("8d8f8a"))
	for side: float in [-1.0, 1.0]:
		_box(into, Vector3(side * 0.45 - 0.015, 0, -0.3), Vector3(side * 0.45 + 0.015, 0.4, 0.3), skin, 0.006)
		_box(into, Vector3(-0.45, 0, side * 0.285 - 0.015), Vector3(0.45, 0.4, side * 0.285 + 0.015), skin, 0.006)
	_box(into, Vector3(-0.44, 0.0, -0.28), Vector3(0.44, 0.06, 0.28), PBRMaterialLibrary.worn(Color("1a1712"), 0.15), 0.004)
	_put(into, MeshKit.bar(Vector3(-0.44, 0.22, 0), Vector3(-0.75, 0.22, 0), 0.05), PBRMaterialLibrary.material("metal"))


static func brass_die(into: Node3D) -> void:
	_put(into, MeshKit.box(Vector3.ONE * 0.044, 0.005), _brass())
	var dark: Material = PBRMaterialLibrary.plain(Color("17110a"), 0.9)
	_pips(into, dark)


static func _pips(into: Node3D, dark: Material) -> void:
	var pip: ArrayMesh = MeshKit.lathe(PackedVector2Array([Vector2(0.0052, -0.0008), Vector2(0.0052, 0.0005), Vector2(0, 0.0005)]), 12)
	for face: int in 6:
		var up: Vector3 = BrassDiceLogic.FACES[face]
		var u: Vector3 = Vector3(up.y, up.z, up.x)
		var v: Vector3 = up.cross(u)
		var basis: Basis = Basis(u, up, u.cross(up))
		for spot: Vector2 in BrassDiceLogic.PIPS[face]:
			into.add_child(MeshKit.instance(pip, dark))
			(into.get_child(-1) as Node3D).transform = Transform3D(basis, up * 0.022 + (u * spot.x + v * spot.y) * 0.0125)


static func dice_cup(into: Node3D) -> void:
	_put(into, MeshKit.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.04, 0), Vector2(0.043, 0.004), Vector2(0.05, 0.1), Vector2(0.053, 0.104), Vector2(0.053, 0.11), Vector2(0.047, 0.11), Vector2(0.038, 0.01), Vector2(0, 0.01)]), 26), PBRMaterialLibrary.worn(Color("3a2013"), 0.55, 0.0, 0.09))


# ------------------------------------------------------------------- the bench
static func speedloader(into: Node3D) -> void:
	_put(into, MeshKit.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.018, 0), Vector2(0.021, 0.003), Vector2(0.021, 0.009), Vector2(0, 0.011)]), 26), _brass())
	_put(into, MeshKit.lathe(PackedVector2Array([Vector2(0, -0.024), Vector2(0.007, -0.024), Vector2(0.008, -0.02), Vector2(0.006, 0), Vector2(0, 0)]), 16), _steel())
	for i: int in 6:
		var at: Vector3 = Vector3(cos(TAU * i / 6.0), 0, sin(TAU * i / 6.0)) * 0.0135
		_put(into, MeshKit.lathe(PackedVector2Array([Vector2(0.0048, 0.008), Vector2(0.0048, 0.036), Vector2(0.0046, 0.0365), Vector2(0.0036, 0.043), Vector2(0, 0.046)]), 14), _brass(), at)


static func uv_ballast(into: Node3D) -> void:
	_put(into, MeshKit.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.03, 0), Vector2(0.032, 0.02), Vector2(0.07, 0.05), Vector2(0.074, 0.055), Vector2(0.074, 0.066), Vector2(0.068, 0.066), Vector2(0.066, 0.058)]), 30), _steel(Color("5b6066")))
	_put(into, MeshKit.lathe(PackedVector2Array([Vector2(0.067, 0.058), Vector2(0.04, 0.068), Vector2(0, 0.072)]), 30), PBRMaterialLibrary.glow(Color("8f78ff"), 1.4))
	_box(into, Vector3(-0.022, -0.05, -0.018), Vector3(0.022, 0.0, 0.018), PBRMaterialLibrary.worn(Color("17191c"), 0.4, 0.0, 0.1))


static func copper_coil(into: Node3D) -> void:
	_put(into, MeshKit.lathe(PackedVector2Array([Vector2(0, -0.045), Vector2(0.034, -0.045), Vector2(0.034, -0.036), Vector2(0.018, -0.034), Vector2(0.018, 0.034), Vector2(0.034, 0.036), Vector2(0.034, 0.045), Vector2(0, 0.045)]), 26), PBRMaterialLibrary.worn(Color("30170f"), 0.35, 0.0, 0.1))
	var copper: Material = _steel(Color("e08a56"))
	for i: int in 15:
		var y: float = -0.0315 + i * 0.0045
		_put(into, MeshKit.lathe(PackedVector2Array([Vector2(0.019, y - 0.0021), Vector2(0.0275, y - 0.0021), Vector2(0.0295, y), Vector2(0.0275, y + 0.0021), Vector2(0.019, y + 0.0021)]), 26), copper)


static func breaching_sole(into: Node3D) -> void:
	_put(into, MeshKit.cutout(PackedVector2Array([Vector2(0.11, 0.0), Vector2(0.11, 0.024), Vector2(-0.2, 0.024), Vector2(-0.21, 0.012), Vector2(-0.19, 0.004), Vector2(-0.06, 0.004), Vector2(0.02, 0.012), Vector2(0.03, 0.0)]), 0.096), PBRMaterialLibrary.worn(Color("231811"), 0.8, 0.0, 0.1))
	_box(into, Vector3(-0.03, 0.024, -0.17), Vector3(0.03, 0.03, 0.09), _steel(), 0.002)
	_put(into, MeshKit.cutout(PackedVector2Array([Vector2(-0.2, 0.004), Vector2(-0.216, 0.012), Vector2(-0.208, 0.03), Vector2(-0.17, 0.03), Vector2(-0.17, 0.004)]), 0.09), _steel(Color("a0a4aa")))
	for z: float in [-0.14, -0.05, 0.05]:
		_put(into, MeshKit.bar(Vector3(0, 0.03, z), Vector3(0, 0.033, z), 0.006, 6), _brass())


static func grip_liners(into: Node3D) -> void:
	var cloth: Material = PBRMaterialLibrary.worn(Color("6b5c45"), 0.95, 0.0, 0.05)
	for i: int in 2:
		_box(into, Vector3(-0.08, i * 0.016, -0.06), Vector3(0.05, 0.014 + i * 0.016, 0.06), cloth, 0.007)
	_put(into, MeshKit.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.032, 0), Vector2(0.032, 0.02), Vector2(0.034, 0.021), Vector2(0.034, 0.03), Vector2(0, 0.031)]), 26), _steel(Color("c8a060")), Vector3(0.03, 0.03, 0.01))


static func decoy_token(into: Node3D) -> void:
	_put(into, MeshKit.lathe(PackedVector2Array([Vector2(0.006, 0), Vector2(0.022, 0), Vector2(0.025, 0.002), Vector2(0.025, 0.01), Vector2(0.022, 0.012), Vector2(0.019, 0.012), Vector2(0.018, 0.0105), Vector2(0.009, 0.0105), Vector2(0.008, 0.012), Vector2(0.006, 0.012), Vector2(0.006, 0)]), 30), _brass())


static func loupe(into: Node3D) -> void:
	_put(into, MeshKit.lathe(PackedVector2Array([Vector2(0.02, 0), Vector2(0.024, 0), Vector2(0.024, 0.03), Vector2(0.019, 0.034), Vector2(0.017, 0.034), Vector2(0.018, 0.004)]), 28), _brass())
	_put(into, MeshKit.lathe(PackedVector2Array([Vector2(0.018, 0.004), Vector2(0.009, 0.009), Vector2(0, 0.0105)]), 28), PBRMaterialLibrary.plain(Color("a9c6d8"), 0.03, 0.4))
	_put(into, MeshKit.bar(Vector3(0.024, 0.015, 0), Vector3(0.034, 0.015, 0), 0.003, 10), _brass())


# ----------------------------------------------------------- Gus, and coffee
## A child's booster seat with a wire cage strapped into it, a wheel, a water bottle and a card tied on.
static func gus_cage(into: Node3D) -> void:
	var red: Material = PBRMaterialLibrary.worn(Color("7d2b2e"), 0.8)
	var wire: Material = PBRMaterialLibrary.worn(Color("c9ccd0"), 0.35, 0.8)
	var tray: Material = PBRMaterialLibrary.worn(Color("2f6f86"), 0.4)
	_box(into, Vector3(-0.24, -0.14, -0.2), Vector3(0.24, -0.02, 0.2), red, 0.04)
	_box(into, Vector3(-0.24, -0.05, -0.24), Vector3(0.24, 0.3, -0.18), red, 0.04)
	_box(into, Vector3(-0.21, -0.02, -0.15), Vector3(0.21, 0.03, 0.15), tray, 0.015)
	_put(into, MeshKit.mound(0.2, 0.14, 0.022, 9), PBRMaterialLibrary.worn(Color("c9a56b"), 0.95), Vector3(0, 0.026, 0))
	for y: float in [0.03, 0.31]:
		for z: float in [-0.145, 0.145]:
			_put(into, MeshKit.bar(Vector3(-0.205, y, z), Vector3(0.205, y, z), 0.004, 6), wire)
		for x: float in [-0.205, 0.205]:
			_put(into, MeshKit.bar(Vector3(x, y, -0.145), Vector3(x, y, 0.145), 0.004, 6), wire)
	for i: int in 15:
		var x: float = lerpf(-0.205, 0.205, i / 14.0)
		for z: float in [-0.145, 0.145]:
			_put(into, MeshKit.bar(Vector3(x, 0.03, z), Vector3(x, 0.31, z), 0.0018, 5), wire)
		_put(into, MeshKit.bar(Vector3(x, 0.31, -0.145), Vector3(x, 0.31, 0.145), 0.0018, 5), wire)
	for i: int in 9:
		var z: float = lerpf(-0.145, 0.145, i / 8.0)
		for x: float in [-0.205, 0.205]:
			_put(into, MeshKit.bar(Vector3(x, 0.03, z), Vector3(x, 0.31, z), 0.0018, 5), wire)
	# The wheel.
	for i: int in 18:
		var a: float = TAU * i / 18.0
		var b: float = TAU * (i + 1) / 18.0
		_put(into, MeshKit.bar(Vector3(-0.14, 0.14 + cos(a) * 0.085, sin(a) * 0.085), Vector3(-0.14, 0.14 + cos(b) * 0.085, sin(b) * 0.085), 0.004, 5), red)
		_put(into, MeshKit.bar(Vector3(-0.165, 0.14 + cos(a) * 0.085, sin(a) * 0.085), Vector3(-0.115, 0.14 + cos(a) * 0.085, sin(a) * 0.085), 0.002, 4), wire)
	_put(into, MeshKit.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.02, 0.01), Vector2(0.02, 0.1), Vector2(0, 0.11)]), 14), PBRMaterialLibrary.plain(Color("a9c4cf"), 0.1), Vector3(0.17, 0.16, 0.165))
	# Maya's card, on a bit of red wool.
	_box(into, Vector3(-0.1, 0.05, 0.152), Vector3(0.04, 0.15, 0.156), PBRMaterialLibrary.plain(Color("efe6cf"), 0.9), 0.001)
	for i: int in 4:
		_box(into, Vector3(-0.088, 0.066 + i * 0.02, 0.1562), Vector3(0.026 - (i % 2) * 0.03, 0.07 + i * 0.02, 0.1566), PBRMaterialLibrary.plain(Color("4a55a0"), 0.9), 0.0)


static func gus_seeds(into: Node3D) -> void:
	_put(into, MeshKit.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.04, 0.004), Vector2(0.046, 0.03), Vector2(0.03, 0.055), Vector2(0.036, 0.062), Vector2(0.03, 0.055), Vector2(0, 0.05)]), 14), PBRMaterialLibrary.worn(Color("b89a62"), 0.9))
	for i: int in 9:
		var turn: float = i * 2.4
		_put(into, MeshKit.box(Vector3(0.007, 0.004, 0.013), 0.0015), PBRMaterialLibrary.plain(Color("1c1a18") if i % 2 else Color("d8d2c2"), 0.6), Vector3(cos(turn) * (0.055 + i * 0.004), 0.003, sin(turn) * (0.055 + i * 0.004)), Vector3(0, turn * 1.7, 0))


static func gus_apple(into: Node3D) -> void:
	_box(into, Vector3(-0.075, 0.0, -0.075), Vector3(0.075, 0.002, 0.075), PBRMaterialLibrary.plain(Color("e8e4d8"), 0.4), 0.0)
	for i: int in 3:
		var turn: Basis = Basis(Vector3.UP, i * 0.7 - 0.6)
		var slice: MeshInstance3D = MeshKit.instance(MeshKit.cutout(PackedVector2Array([Vector2(-0.045, 0.0), Vector2(0.045, 0.0), Vector2(0.032, 0.022), Vector2(0.0, 0.032), Vector2(-0.032, 0.022)]), 0.016), PBRMaterialLibrary.plain(Color("efe0b0"), 0.5))
		slice.transform = Transform3D(turn, Vector3(-0.03 + i * 0.028, 0.003, 0))
		into.add_child(slice)
		var skin: MeshInstance3D = MeshKit.instance(MeshKit.box(Vector3(0.0165, 0.005, 0.088), 0.002), PBRMaterialLibrary.plain(Color("8e1f22"), 0.3))
		skin.transform = Transform3D(turn, Vector3(-0.03 + i * 0.028, 0.003, 0))
		into.add_child(skin)


## A paper cup to go: a sleeve, and no lid, because it's cold out. It stands on its origin.
static func coffee_cup(into: Node3D) -> void:
	_put(into, MeshKit.lathe(PackedVector2Array([Vector2(0, 0.004), Vector2(0.027, 0.0), Vector2(0.028, 0.002), Vector2(0.0385, 0.102), Vector2(0.0405, 0.104), Vector2(0.0385, 0.106), Vector2(0.0365, 0.103), Vector2(0.0355, 0.09)]), 28), PBRMaterialLibrary.plain(Color("e4ddca"), 0.7))
	_put(into, MeshKit.lathe(PackedVector2Array([Vector2(0.0318, 0.032), Vector2(0.0332, 0.032), Vector2(0.0376, 0.078), Vector2(0.0362, 0.078)]), 28), PBRMaterialLibrary.worn(Color("8a6238"), 0.95))
	_put(into, MeshKit.lathe(PackedVector2Array([Vector2(0.0362, 0.089), Vector2(0, 0.0891)]), 28), PBRMaterialLibrary.plain(Color("1a0d07"), 0.06))


## A steel flask, dented, with its own cup screwed on top.
static func coffee_flask(into: Node3D) -> void:
	_put(into, MeshKit.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.041, 0), Vector2(0.043, 0.006), Vector2(0.043, 0.19), Vector2(0.034, 0.212), Vector2(0.034, 0.218)]), 28), PBRMaterialLibrary.worn(Color("3f5a4a"), 0.4, 0.3))
	for y: float in [0.012, 0.178]:
		_put(into, MeshKit.lathe(PackedVector2Array([Vector2(0.043, y), Vector2(0.0445, y + 0.004), Vector2(0.043, y + 0.008)]), 28), PBRMaterialLibrary.worn(Color("c4c6c8"), 0.25, 0.85))
	_put(into, MeshKit.lathe(PackedVector2Array([Vector2(0.034, 0.216), Vector2(0.037, 0.218), Vector2(0.034, 0.268), Vector2(0.03, 0.274), Vector2(0, 0.275)]), 28), PBRMaterialLibrary.worn(Color("c4c6c8"), 0.25, 0.85))


## An urn, cups, and a tin for the money.
static func coffee_trolley(into: Node3D) -> void:
	var steel: Material = PBRMaterialLibrary.worn(Color("c4c6c8"), 0.22, 0.85, 0.4)
	var dark: Material = PBRMaterialLibrary.plain(Color("151312"), 0.4)
	for y: float in [0.28, 0.86]:
		_box(into, Vector3(-0.48, y, -0.23), Vector3(0.48, y + 0.03, 0.23), steel, 0.008)
	for x: float in [-0.46, 0.46]:
		for z: float in [-0.21, 0.21]:
			_put(into, MeshKit.bar(Vector3(x, 0.07, z), Vector3(x, 0.92, z), 0.012, 8), steel)
			_put(into, MeshKit.lathe(PackedVector2Array([Vector2(0, -0.015), Vector2(0.035, -0.015), Vector2(0.035, 0.015), Vector2(0, 0.015)]), 12), dark, Vector3(x, 0.035, z), Vector3(0, 0, PI * 0.5))
	_put(into, MeshKit.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.15, 0), Vector2(0.15, 0.03), Vector2(0.135, 0.05), Vector2(0.14, 0.4), Vector2(0.145, 0.42), Vector2(0.145, 0.44), Vector2(0.1, 0.5), Vector2(0.03, 0.52), Vector2(0.03, 0.55), Vector2(0, 0.56)]), 32), steel, Vector3(-0.24, 0.89, 0))
	_put(into, MeshKit.bar(Vector3(-0.24, 0.98, 0.13), Vector3(-0.24, 0.98, 0.2), 0.012, 10), dark)
	_put(into, MeshKit.bar(Vector3(-0.24, 0.99, 0.18), Vector3(-0.24, 1.05, 0.19), 0.006, 8), dark)
	_box(into, Vector3(-0.29, 1.1, 0.138), Vector3(-0.19, 1.15, 0.142), PBRMaterialLibrary.glow(Color("ff9a3c"), 0.8), 0.002)
	var paper: Material = PBRMaterialLibrary.plain(Color("e4ddca"), 0.7)
	for i: int in 5:
		_put(into, MeshKit.lathe(PackedVector2Array([Vector2(0.027, 0), Vector2(0.038, 0.09), Vector2(0.036, 0.09), Vector2(0.026, 0.004), Vector2(0, 0.004)]), 16), paper, Vector3(0.0, 0.89 + i * 0.014, 0.08))
	_put(into, MeshKit.lathe(PackedVector2Array([Vector2(0.045, 0), Vector2(0.045, 0.12), Vector2(0.03, 0.125), Vector2(0, 0.125)]), 20), PBRMaterialLibrary.worn(Color("7d2b2e"), 0.4, 0.3), Vector3(0.16, 0.89, 0.02))
	_box(into, Vector3(0.24, 0.89, -0.1), Vector3(0.44, 0.94, 0.16), PBRMaterialLibrary.worn(Color("d9cfb8"), 0.6), 0.01)
	for i: int in 4:
		var wrapped: Node3D = Node3D.new()
		wrapped.position = Vector3(0.34, 0.942, -0.06 + i * 0.055)
		wrapped.scale = Vector3.ONE * 0.8
		into.add_child(wrapped)
		gus_apple(wrapped)
	_box(into, Vector3(0.1, 1.05, -0.2), Vector3(0.44, 1.32, -0.18), PBRMaterialLibrary.plain(Color("26211d"), 0.9), 0.004)
	var words: Label3D = Label3D.new()
	words.text = "COFFEE  free\nAPPLE  1\nHONOR BOX"
	words.font_size = 64
	words.pixel_size = 0.00095
	words.modulate = Color("e6ddc4")
	words.position = Vector3(0.27, 1.19, -0.176)
	into.add_child(words)


## A bird cut out of black card, for when the real one isn't there.
static func raven(into: Node3D) -> void:
	var black: Material = PBRMaterialLibrary.plain(Color("0b0c10"), 0.35)
	_put(into, MeshKit.cutout(PackedVector2Array([Vector2(0.24, 0.3), Vector2(0.15, 0.34), Vector2(0.1, 0.33), Vector2(0.02, 0.26), Vector2(-0.12, 0.16), Vector2(-0.3, 0.05), Vector2(-0.28, 0.02), Vector2(-0.08, 0.08), Vector2(0.06, 0.1), Vector2(0.13, 0.2), Vector2(0.16, 0.27)]), 0.07), black)
	for x: float in [-0.02, 0.02]:
		_put(into, MeshKit.bar(Vector3(x, 0, 0), Vector3(x, 0.1, 0), 0.005, 6), black)


static func barrel_shape() -> ArrayMesh:
	return MeshKit.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.27, 0), Vector2(0.33, 0.25), Vector2(0.35, 0.45), Vector2(0.33, 0.65), Vector2(0.27, 0.9), Vector2(0, 0.9)]), 24)


static func whiskey_barrel(into: Node3D) -> void:
	_put(into, barrel_shape(), PBRMaterialLibrary.material("wood"))


static func brick(into: Node3D) -> void:
	var red: Material = PBRMaterialLibrary.worn(Color("8a4433"), 0.92, 0.0, 0.16)
	_put(into, MeshKit.box(Vector3(0.09, 0.065, 0.1), 0.007), red, Vector3(-0.02, 0.0325, 0))
	# The end that isn't there any more.
	for bit: Array in [[Vector3(0.05, 0.058, 0.055), Vector3(0.028, 0.03, -0.018), Vector3(0.1, 0.42, 0.12)], [Vector3(0.045, 0.045, 0.05), Vector3(0.022, 0.024, 0.024), Vector3(-0.16, -0.5, 0.1)], [Vector3(0.03, 0.025, 0.035), Vector3(0.038, 0.048, 0.006), Vector3(0.4, 0.2, -0.5)]]:
		_put(into, MeshKit.box(bit[0], 0.004), PBRMaterialLibrary.worn(Color("a05a44"), 0.97, 0.0, 0.2), bit[1], bit[2])


## Out of the road, where the frost has been at it: a rounded granite sett.
static func cobble(into: Node3D) -> void:
	_put(into, MeshKit.box(Vector3(0.115, 0.08, 0.095), 0.03), PBRMaterialLibrary.worn(Color("6f7076"), 0.8, 0.0, 0.22), Vector3(0, 0.0425, 0))


static func stick(into: Node3D) -> void:
	_put(into, MeshKit.bar(Vector3(-0.36, 0.0225, 0), Vector3(0.33, 0.0225, 0), 0.018, 10), _local_wood())
	_put(into, MeshKit.bar(Vector3(0.33, 0.0225, 0), Vector3(0.36, 0.03, 0.006), 0.009, 6), _local_wood())


## A bent briar: bowl, shank and stem, with the bowl toward -Z.
static func briar_pipe(into: Node3D) -> void:
	var briar: Material = PBRMaterialLibrary.worn(Color("4a2413"), 0.3)
	_put(into, MeshKit.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.015, 0.003), Vector2(0.02, 0.02), Vector2(0.018, 0.042), Vector2(0.012, 0.042), Vector2(0.01, 0.02), Vector2(0, 0.012)]), 20), briar, Vector3(0, 0, -0.06))
	_put(into, MeshKit.bar(Vector3(0, 0.01, -0.045), Vector3(0, 0.02, 0.01), 0.007, 10), briar)
	_put(into, MeshKit.bar(Vector3(0, 0.02, 0.01), Vector3(0, 0.045, 0.075), 0.0045, 10), PBRMaterialLibrary.plain(Color("0c0b0b"), 0.2))


# ------------------------------------------------- what the jackets carry
static func blackjack(into: Node3D) -> void:
	var hide: Material = PBRMaterialLibrary.plain(Color("1a1210"), 0.45)
	_put(into, MeshKit.bar(Vector3.ZERO, Vector3(0, -0.2, 0.03), 0.014, 10), hide)
	_put(into, MeshKit.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.03, 0.015), Vector2(0.034, 0.05), Vector2(0.018, 0.09), Vector2(0, 0.095)]), 14), hide, Vector3(0, -0.29, 0.035))
	_put(into, MeshKit.bar(Vector3(0, 0.02, 0.02), Vector3(0, 0.02, 0.07), 0.012, 10), _brass())


static func bat(into: Node3D) -> void:
	_put(into, MeshKit.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.03, 0.01), Vector2(0.034, 0.12), Vector2(0.03, 0.34), Vector2(0.015, 0.62), Vector2(0.014, 0.78), Vector2(0.023, 0.8), Vector2(0, 0.81)]), 18), PBRMaterialLibrary.worn(Color("a87c4a"), 0.4), Vector3(0, -0.62, 0.08), Vector3(-0.12, 0, 0))


static func wrench(into: Node3D) -> void:
	var red: Material = PBRMaterialLibrary.worn(Color("7c2018"), 0.5, 0.3)
	_box(into, Vector3(-0.018, -0.55, -0.012), Vector3(0.018, 0.1, 0.03), red, 0.006)
	_box(into, Vector3(-0.022, -0.68, -0.02), Vector3(0.022, -0.55, 0.11), _steel(), 0.008)
	_box(into, Vector3(-0.022, -0.8, -0.01), Vector3(0.022, -0.74, 0.12), _steel(), 0.008)
	_box(into, Vector3(-0.012, -0.76, -0.02), Vector3(0.012, -0.55, 0.02), _steel(), 0.004)


static func bottle_green(into: Node3D) -> void:
	_put(into, MeshKit.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.042, 0), Vector2(0.044, 0.17), Vector2(0.018, 0.23), Vector2(0.016, 0.3), Vector2(0.019, 0.305), Vector2(0, 0.31)]), 16), PBRMaterialLibrary.plain(Color("16331f"), 0.08), Vector3(0, -0.2, 0.02))
	_put(into, MeshKit.lathe(PackedVector2Array([Vector2(0.0448, 0.05), Vector2(0.0452, 0.06), Vector2(0.0452, 0.13), Vector2(0.0448, 0.14)]), 16), PBRMaterialLibrary.plain(Color("cbb98e"), 0.8), Vector3(0, -0.2, 0.02))


# ------------------------------------------- the snug, for when it's empty
static func turntable(into: Node3D) -> void:
	var wood: Material = PBRMaterialLibrary.material("wood", Color("7a5238"))
	_box(into, Vector3(-0.3, 0.5, -0.22), Vector3(0.3, 0.62, 0.22), wood, 0.012)
	for x: float in [-0.25, 0.25]:
		for z: float in [-0.17, 0.17]:
			_put(into, MeshKit.bar(Vector3(x, 0, z), Vector3(x, 0.5, z), 0.016, 8), wood)
	_put(into, MeshKit.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.145, 0), Vector2(0.145, 0.01), Vector2(0, 0.01)]), 32), _steel(), Vector3(0, 0.62, -0.055))


static func safe(into: Node3D) -> void:
	var iron: Material = PBRMaterialLibrary.worn(Color("22282c"), 0.5, 0.6)
	_box(into, Vector3(-0.32, 0.06, -0.36), Vector3(0.32, 0.98, 0.34), iron, 0.02)
	_put(into, MeshKit.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.07, 0), Vector2(0.06, 0.03), Vector2(0, 0.035)]), 24), _brass(), Vector3(0, 0.62, 0.34), Vector3(PI * 0.5, 0, 0))
