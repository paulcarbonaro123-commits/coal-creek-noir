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
