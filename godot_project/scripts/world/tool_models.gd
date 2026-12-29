class_name ToolModels
extends RefCounted
## Stand-ins for the doctor's stock and the three tools.


static func _box(into: Node3D, size: Vector3, at: Vector3, material: Material, turn: Vector3 = Vector3.ZERO, bevel: float = 0.006) -> void:
	into.add_child(MeshKit.instance(MeshKit.box(size, bevel), material, at, turn))


static func _bar(into: Node3D, from: Vector3, to: Vector3, radius: float, material: Material) -> void:
	into.add_child(MeshKit.instance(MeshKit.bar(from, to, radius), material))


static func _steel(tint: Color = Color("c8ccd0")) -> Material:
	return PBRMaterialLibrary.material("gunsteel", tint)


static func medkit(into: Node3D) -> void:
	var canvas: Material = PBRMaterialLibrary.worn(Color("5a5e42"), 0.9, 0.0, 0.2)
	_box(into, Vector3(0.21, 0.15, 0.08), Vector3(0, 0.075, 0), canvas, Vector3.ZERO, 0.022)
	_box(into, Vector3(0.215, 0.07, 0.088), Vector3(0, 0.118, 0.002), canvas, Vector3.ZERO, 0.02)
	_box(into, Vector3(0.075, 0.075, 0.003), Vector3(0, 0.075, 0.0445), PBRMaterialLibrary.plain(Color("d6cfba"), 0.9), Vector3.ZERO, 0.0)
	for size: Vector3 in [Vector3(0.05, 0.017, 0.003), Vector3(0.017, 0.05, 0.003)]:
		_box(into, size, Vector3(0, 0.075, 0.0465), PBRMaterialLibrary.plain(Color("a32a22"), 0.85), Vector3.ZERO, 0.0)
	_bar(into, Vector3(-0.07, 0.15, 0), Vector3(0.07, 0.15, 0), 0.006, canvas)


static func insoles(into: Node3D) -> void:
	var gel: StandardMaterial3D = PBRMaterialLibrary.plain(Color("2f7fb0"), 0.12).duplicate() as StandardMaterial3D
	gel.emission_enabled = true
	gel.emission = Color("1f5f90")
	gel.emission_energy_multiplier = 0.25
	for side: float in [-1.0, 1.0]:
		var sole: PackedVector2Array = PackedVector2Array()
		for i: int in 28:
			var turn: float = TAU * i / 28.0
			var along: float = cos(turn)
			# Wide at the ball, narrow at the arch.
			var wide: float = 0.034 + 0.011 * smoothstep(-0.2, 0.7, along) - 0.007 * exp(-pow((along + 0.15) * 3.0, 2.0))
			sole.append(Vector2(along * 0.145, sin(turn) * wide + (0.006 * side * along)))
		var mesh: MeshInstance3D = MeshKit.instance(MeshKit.cutout(sole, 0.007), gel, Vector3(side * 0.055, 0.004, 0), Vector3(0, 0, PI * 0.5))
		into.add_child(mesh)
		for dot: int in 9:
			into.add_child(MeshKit.instance(MeshKit.lathe(PackedVector2Array([Vector2(0.006, 0), Vector2(0.004, 0.003), Vector2(0, 0.004)]), 10), gel, Vector3(side * 0.055 + ((dot % 3) - 1) * 0.015, 0.007, -0.09 + (dot / 3) * 0.02)))


static func vest(into: Node3D) -> void:
	var canvas: Material = PBRMaterialLibrary.worn(Color("3a4148"), 0.92, 0.0, 0.3)
	for face: float in [-1.0, 1.0]:
		for row: int in 4:
			for column: int in 3:
				_box(into, Vector3(0.115, 0.095, 0.035), Vector3((column - 1) * 0.118, 0.08 + row * 0.098, face * 0.055), canvas, Vector3.ZERO, 0.015)
	for side: float in [-1.0, 1.0]:
		_box(into, Vector3(0.07, 0.12, 0.03), Vector3(side * 0.11, 0.49, 0.03), canvas, Vector3(-0.5, 0, 0), 0.012)
		_box(into, Vector3(0.07, 0.12, 0.03), Vector3(side * 0.11, 0.49, -0.03), canvas, Vector3(0.5, 0, 0), 0.012)
		_box(into, Vector3(0.012, 0.05, 0.13), Vector3(side * 0.18, 0.17, 0), PBRMaterialLibrary.worn(Color("6a5a3c"), 0.9), Vector3.ZERO, 0.003)


static func prybar(into: Node3D) -> void:
	var steel: Material = _steel(Color("8fa0bc"))
	_bar(into, Vector3(0, 0, 0.12), Vector3(0, 0, -0.34), 0.0095, steel)
	_bar(into, Vector3(0, 0, -0.34), Vector3(0, 0.035, -0.385), 0.0095, steel)
	for side: float in [-1.0, 1.0]:
		_box(into, Vector3(0.012, 0.007, 0.05), Vector3(side * 0.01, 0.047, -0.405), steel, Vector3(0.55, side * -0.1, 0), 0.002)
	_box(into, Vector3(0.026, 0.006, 0.05), Vector3(0, -0.002, 0.14), steel, Vector3(0.12, 0, 0), 0.002)


static func bolt_cutters(into: Node3D) -> void:
	var red: Material = PBRMaterialLibrary.worn(Color("9a2a1e"), 0.4, 0.1, 0.2)
	var rubber: Material = PBRMaterialLibrary.plain(Color("141414"), 0.85)
	var steel: Material = _steel()
	for side: float in [-1.0, 1.0]:
		_bar(into, Vector3(side * 0.018, 0, -0.2), Vector3(side * 0.05, 0, 0.12), 0.0085, red)
		_bar(into, Vector3(side * 0.045, 0, 0.06), Vector3(side * 0.058, 0, 0.2), 0.013, rubber)
		_box(into, Vector3(0.022, 0.014, 0.075), Vector3(side * 0.013, 0, -0.255), steel, Vector3(0, side * 0.16, 0), 0.004)
	into.add_child(MeshKit.instance(MeshKit.lathe(PackedVector2Array([Vector2(0, -0.011), Vector2(0.012, -0.011), Vector2(0.012, 0.011), Vector2(0, 0.011)]), 14), steel, Vector3(0, 0, -0.215)))


static func bypass_pick(into: Node3D) -> void:
	var steel: Material = _steel()
	into.add_child(MeshKit.instance(MeshKit.lathe(PackedVector2Array([Vector2(0, -0.03), Vector2(0.021, -0.03), Vector2(0.024, -0.02), Vector2(0.024, 0.02), Vector2(0.021, 0.03), Vector2(0, 0.03)]), 24), PBRMaterialLibrary.material("gunsteel", Color("e0a94e")), Vector3(0, 0.02, -0.03), Vector3(PI * 0.5, 0, 0)))
	_box(into, Vector3(0.024, 0.09, 0.032), Vector3(0, -0.035, 0.01), PBRMaterialLibrary.material("walnut"), Vector3(0.25, 0, 0), 0.008)
	_bar(into, Vector3(0, 0.028, -0.06), Vector3(0, 0.028, -0.17), 0.0018, steel)
	_bar(into, Vector3(0, 0.014, -0.06), Vector3(0, 0.014, -0.15), 0.0018, steel)
	_box(into, Vector3(0.006, 0.03, 0.012), Vector3(0, -0.012, -0.02), steel, Vector3(0.3, 0, 0), 0.002)


## Volume Two. Green cloth, gilt on the spine, and a ring on the cover from something round and heavy.
static func county_history(into: Node3D) -> void:
	_box(into, Vector3(0.17, 0.045, 0.24), Vector3(0, 0.0225, 0), PBRMaterialLibrary.worn(Color("2f5a3c"), 0.8, 0.0, 0.2), Vector3.ZERO, 0.004)
	_box(into, Vector3(0.155, 0.036, 0.23), Vector3(0.008, 0.0225, 0), PBRMaterialLibrary.plain(Color("d2c8aa"), 0.95), Vector3.ZERO, 0.001)
	var spine: Label3D = RoomKit.words(into, "MARROW CREEK  II", Vector3(-0.0862, 0.0225, 0), -PI * 0.5, 0.02, Color("d9b565"))
	spine.pixel_size = 0.0003


static func hubcap(into: Node3D) -> void:
	var chrome: Material = PBRMaterialLibrary.worn(Color("c8ccce"), 0.18, 1.0, 0.2)
	into.add_child(MeshKit.instance(MeshKit.lathe(PackedVector2Array([Vector2(0.18, 0), Vector2(0.185, 0.015), Vector2(0.15, 0.03), Vector2(0.1, 0.022), Vector2(0.055, 0.045), Vector2(0, 0.05)]), 32), chrome, Vector3(0, 0.18, 0), Vector3(PI * 0.5, 0, 0)))
	_bar(into, Vector3(0.05, 0.1, 0.05), Vector3(0.07, -0.02, 0.05), 0.0025, _steel())
	_box(into, Vector3(0.02, 0.05, 0.003), Vector3(0.072, -0.045, 0.05), PBRMaterialLibrary.material("gunsteel", Color("e0a94e")), Vector3.ZERO, 0.001)
