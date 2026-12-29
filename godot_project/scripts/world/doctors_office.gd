class_name DoctorsOffice
extends Node3D
## What is in the two rooms behind the frosted glass: a waiting room with nobody in it, and a surgery with the lamp left on. The walls come from StreetBuilder, and
## the bookshelf and the radio are nodes in the scene. Everything here is measured from StreetLayout.CLINIC, in world space.

var _batch: StaticBatch


func _ready() -> void:
	_batch = StaticBatch.new()
	add_child(_batch)
	_waiting_room()
	_surgery()
	_batch.commit("clinic")
	_plates()


func _wood(tint: Color = Color("a88468")) -> Material:
	return PBRMaterialLibrary.material("wood", tint)


func _has(slot: String) -> bool:
	return not AssetManifest.find_model(AssetManifest.PROPS, slot).is_empty()


## A piece of furniture, and something `size` meters big to walk into.
func _prop(slot: String, at: Vector3, turn: float, size: Vector3) -> void:
	PropLoader.spawn(slot, _batch, StandIns.nothing, Transform3D(Basis(Vector3.UP, turn), at))
	if size.y > 0.0:
		var shape: BoxShape3D = BoxShape3D.new()
		shape.size = size
		_batch.solid_shape(shape, Transform3D(Basis(Vector3.UP, turn), at + Vector3.UP * size.y * 0.5), "wood")


func _waiting_room() -> void:
	var c: Dictionary = StreetLayout.CLINIC
	var west: float = c["x0"]
	var east: float = c["x1"]
	var floor_y: float = StreetLayout.CURB
	var leather: Material = PBRMaterialLibrary.worn(Color("4a2a20"), 0.42, 0.0, 0.3)
	for z: float in [-8.75, -9.45, -10.15]:
		if _has("waiting_chair"):
			_prop("waiting_chair", Vector3(west + 0.4, floor_y, z), PI * 0.5 + (z + 9.45) * 0.15, Vector3(0.44, 0.47, 0.5))
		else:
			_chair(Vector3(west + 0.4, floor_y, z), 1.0, leather)
	# A table with the radio on it, and magazines from a better decade.
	_batch.block(Vector3(east - 0.62, floor_y + 0.5, -10.7), Vector3(east - 0.08, floor_y + 0.54, -9.7), _wood(), "wood", 0.012)
	for x: float in [east - 0.57, east - 0.13]:
		for z: float in [-10.62, -9.78]:
			_batch.bar(Vector3(x, floor_y, z), Vector3(x, floor_y + 0.5, z), 0.016, _wood())
	for i: int in 4:
		_batch.turned_box(Vector3(east - 0.35 + (i % 2) * 0.03, floor_y + 0.546 + i * 0.006, -9.95), Vector3(0.21, 0.005, 0.28), Vector3(0, 0.12 * i - 0.2, 0), PBRMaterialLibrary.worn([Color("7a3a2c"), Color("8a8468"), Color("2f4a5a"), Color("a89a78")][i], 0.45, 0.0, 0.3), 0.001)
	# A coat stand, with nobody's coat on it.
	var pole: Vector3 = Vector3(east - 0.3, floor_y, -8.55)
	_batch.bar(pole, pole + Vector3.UP * 1.75, 0.018, _wood(Color("6a4a34")))
	for i: int in 4:
		var out: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, i * PI * 0.5 + 0.4)
		_batch.bar(pole + Vector3.UP * 1.62, pole + Vector3.UP * 1.72 + out * 0.13, 0.009, _wood(Color("6a4a34")))
		_batch.bar(pole + Vector3.UP * 0.12, pole + Vector3.UP * 0.01 + out * 0.2, 0.012, _wood(Color("6a4a34")))
	# A runner, worn down the middle by people who were early.
	_batch.box(Vector3(west + 1.5, floor_y, -10.9), Vector3(west + 2.9, floor_y + 0.008, -8.3), PBRMaterialLibrary.worn(Color("43241f"), 0.95, 0.0, 0.25), 0.0)
	_lamp(Vector3((west + east) * 0.5, 2.6, -9.5), Color("ffcf94"), 1.0, 5.0)
	_batch.add_arrays(MeshKit.lathe_arrays(PackedVector2Array([Vector2(0.16, 0), Vector2(0.19, 0.05), Vector2(0.13, 0.12), Vector2(0.03, 0.15), Vector2(0.03, 0.35), Vector2(0, 0.35)]), 22), PBRMaterialLibrary.glow(Color("e8c690"), 0.8), Transform3D(Basis.IDENTITY, Vector3((west + east) * 0.5, 2.72, -9.5)))


func _surgery() -> void:
	var c: Dictionary = StreetLayout.CLINIC
	var west: float = c["x0"]
	var back: float = c["z1"]
	var floor_y: float = StreetLayout.CURB
	var steel: Material = PBRMaterialLibrary.material("gunsteel", Color("aab0b4"))
	var enamel: Material = PBRMaterialLibrary.worn(Color("b4b8ae"), 0.3, 0.0, 0.4)
	var green: Material = PBRMaterialLibrary.worn(Color("2f463c"), 0.45, 0.0, 0.3)
	# The table, its paper, and the end that tips up.
	_batch.block(Vector3(west + 0.35, floor_y + 0.1, -14.3), Vector3(west + 1.0, floor_y + 0.68, -12.6), enamel, "wood", 0.03)
	_batch.block(Vector3(west + 0.3, floor_y + 0.68, -13.9), Vector3(west + 1.05, floor_y + 0.78, -12.5), green, "wood", 0.035)
	_batch.turned_box(Vector3(west + 0.675, floor_y + 0.86, -14.17), Vector3(0.75, 0.1, 0.66), Vector3(0.42, 0, 0), green, 0.035)
	_batch.box(Vector3(west + 0.42, floor_y + 0.78, -13.88), Vector3(west + 0.93, floor_y + 0.785, -12.52), PBRMaterialLibrary.plain(Color("b6b2a4"), 0.95), 0.0)
	_batch.bar(Vector3(west + 0.4, floor_y + 0.84, -12.53), Vector3(west + 0.95, floor_y + 0.84, -12.53), 0.045, PBRMaterialLibrary.plain(Color("b6b2a4"), 0.95))
	# The lamp over it. It has been on for a while.
	var foot: Vector3 = Vector3(west + 1.35, floor_y, -14.05)
	var elbow: Vector3 = foot + Vector3(0.0, 1.95, 0.0)
	var head: Vector3 = Vector3(west + 0.78, floor_y + 1.92, -13.35)
	_batch.add_arrays(MeshKit.lathe_arrays(PackedVector2Array([Vector2(0, 0), Vector2(0.21, 0), Vector2(0.21, 0.025), Vector2(0.03, 0.06), Vector2(0, 0.06)]), 24), steel, Transform3D(Basis.IDENTITY, foot))
	_batch.bar(foot, elbow, 0.014, steel)
	_batch.bar(elbow, head + Vector3.UP * 0.1, 0.012, steel)
	_batch.solid(foot + Vector3(-0.06, 0, -0.06), foot + Vector3(0.06, 1.9, 0.06), "metal")
	_batch.add_arrays(MeshKit.lathe_arrays(PackedVector2Array([Vector2(0.17, 0), Vector2(0.175, 0.012), Vector2(0.15, 0.07), Vector2(0.06, 0.12), Vector2(0, 0.12)]), 28), steel, Transform3D(Basis.IDENTITY, head))
	_batch.add_arrays(MeshKit.lathe_arrays(PackedVector2Array([Vector2(0, 0.012), Vector2(0.155, 0.018), Vector2(0.155, 0.02), Vector2(0, 0.02)]), 24), PBRMaterialLibrary.glow(Color("fff0d4"), 4.0), Transform3D(Basis.IDENTITY, head))
	var light: SpotLight3D = SpotLight3D.new()
	light.name = "ExamLamp"
	light.position = head
	light.rotation.x = -PI * 0.5
	light.light_color = Color("ffe9c8")
	light.light_energy = 6.0
	light.light_size = 0.12
	light.light_volumetric_fog_energy = 1.6
	light.spot_range = 5.0
	light.spot_angle = 52.0
	light.spot_angle_attenuation = 0.9
	light.add_to_group(GraphicsSettings.EXTRA_LAMPS)
	_batch.add_child(light)
	# What comes back up off the paper and the tiles.
	_lamp(Vector3(west + 1.6, 1.7, -13.4), Color("f0d8b4"), 0.55, 4.6)
	# A glass-fronted cabinet, and a desk with a blotter and a bad chair.
	_batch.solid(Vector3(west + 0.1, floor_y, back + 0.05), Vector3(west + 1.3, 2.0, back + 0.4), "wood")
	_batch.box(Vector3(west + 0.1, floor_y, back + 0.05), Vector3(west + 1.3, floor_y + 0.75, back + 0.4), enamel, 0.012)
	var brown: Material = PBRMaterialLibrary.plain(Color("4a2a14"), 0.2)
	var bottle: ArrayMesh = MeshKit.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.032, 0), Vector2(0.032, 0.1), Vector2(0.016, 0.125), Vector2(0.016, 0.15), Vector2(0, 0.15)]), 12)
	for shelf: float in [0.75, 1.15, 1.55, 1.9]:
		_batch.box(Vector3(west + 0.1, floor_y + shelf - 0.02, back + 0.05), Vector3(west + 1.3, floor_y + shelf, back + 0.38), enamel, 0.004)
		if shelf < 1.9:
			for i: int in 9:
				if hash(Vector2(i, shelf)) % 4 != 0:
					_batch.add(bottle, brown, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * (0.85 + (i % 3) * 0.16)), Vector3(west + 0.2 + i * 0.125, floor_y + shelf, back + 0.2)))
	for x: float in [west + 0.1, west + 1.27]:
		_batch.box(Vector3(x, floor_y + 0.75, back + 0.05), Vector3(x + 0.03, floor_y + 1.9, back + 0.4), enamel, 0.004)
	if _has("doctor_desk"):
		_prop("doctor_desk", Vector3(west + 2.7, floor_y, back + 0.5), 0.0, Vector3(1.55, 0.62, 0.7))
		_prop("doctor_stool", Vector3(west + 2.55, floor_y, back + 1.25), 0.4, Vector3(0.3, 0.6, 0.3))
		_prop("microscope", Vector3(west + 3.15, floor_y + 0.612, back + 0.45), 0.6, Vector3.ZERO)
		_batch.turned_box(Vector3(west + 2.55, floor_y + 0.615, back + 0.55), Vector3(0.2, 0.003, 0.28), Vector3(0, 0.2, 0), PBRMaterialLibrary.plain(Color("c4bca4"), 0.9), 0.0)
		return
	_batch.block(Vector3(west + 1.9, floor_y + 0.72, back + 0.12), Vector3(west + 3.5, floor_y + 0.77, back + 0.82), _wood(), "wood", 0.012)
	for x: float in [west + 1.95, west + 3.05]:
		_batch.block(Vector3(x, floor_y, back + 0.15), Vector3(x + 0.4, floor_y + 0.72, back + 0.78), _wood(), "wood", 0.01)
	_batch.box(Vector3(west + 2.4, floor_y + 0.77, back + 0.3), Vector3(west + 3.0, floor_y + 0.774, back + 0.7), PBRMaterialLibrary.worn(Color("24382f"), 0.95, 0.0, 0.2), 0.0)
	_batch.turned_box(Vector3(west + 2.68, floor_y + 0.778, back + 0.5), Vector3(0.2, 0.003, 0.28), Vector3(0, 0.2, 0), PBRMaterialLibrary.plain(Color("c4bca4"), 0.9), 0.0)
	_chair(Vector3(west + 2.7, floor_y, back + 1.2), 0.0, PBRMaterialLibrary.worn(Color("2a2a28"), 0.5, 0.0, 0.3))


## `turned` 1 faces east, 0 faces the back wall.
func _chair(at: Vector3, turned: float, leather: Material) -> void:
	var turn: Basis = Basis(Vector3.UP, turned * -PI * 0.5 + (1.0 - turned) * 0.35)
	var wood: Material = _wood(Color("6a4a34"))
	var put: Callable = func(low: Vector3, high: Vector3, look: Material, bevel: float) -> void:
		_batch.add_arrays(MeshKit.box_arrays((high - low).abs(), bevel), look, Transform3D(turn, at + turn * ((low + high) * 0.5)))
	# It faces its own -Z.
	put.call(Vector3(-0.23, 0.4, -0.22), Vector3(0.23, 0.47, 0.22), leather, 0.03)
	put.call(Vector3(-0.22, 0.56, 0.19), Vector3(0.22, 0.9, 0.24), leather, 0.025)
	for x: float in [-0.22, 0.19]:
		put.call(Vector3(x, 0, 0.2), Vector3(x + 0.03, 0.92, 0.235), wood, 0.005)
		put.call(Vector3(x, 0, -0.21), Vector3(x + 0.03, 0.4, -0.18), wood, 0.005)
	var seat: BoxShape3D = BoxShape3D.new()
	seat.size = Vector3(0.46, 0.47, 0.46)
	_batch.solid_shape(seat, Transform3D(turn, at + Vector3.UP * 0.235), "wood")


func _lamp(at: Vector3, color: Color, energy: float, reach: float) -> void:
	var light: OmniLight3D = OmniLight3D.new()
	light.light_color = color
	light.light_energy = energy
	light.omni_range = reach
	light.light_specular = 0.3
	light.position = at
	_batch.add_child(light)


## Framed plates over the table, the way they come out of a textbook, and a chart to read from across the room.
func _plates() -> void:
	var c: Dictionary = StreetLayout.CLINIC
	var x: float = float(c["x0"]) + 0.035
	var frames: Array[Array] = [["ribs", -13.75, 1.98, Vector2(0.5, 0.66)], ["heart", -13.08, 1.98, Vector2(0.44, 0.58)], ["chart", -11.6, 1.95, Vector2(0.4, 0.68)]]
	for frame: Array in frames:
		var plate: AnatomyPlate = AnatomyPlate.new()
		plate.plate = frame[0]
		plate.size = frame[3]
		plate.position = Vector3(x, frame[2], frame[1])
		plate.rotation.y = PI * 0.5
		add_child(plate)
	CloseLook.at(self, "look_plates", Vector3(x + 0.05, 1.98, -13.45), 0.32)
