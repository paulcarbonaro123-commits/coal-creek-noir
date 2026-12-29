class_name FieldBench
extends MachinistBench
## The welder's, in the open half of the boxcar: two pallets, a sheet of plate and a cart of gas. Everything the machinist has, and three things he hasn't.

var _arc: OmniLight3D
var _burn: float = 0.0
var _rest: float = 3.0


func _furnish() -> void:
	for at: Vector3 in [Vector3(-0.48, 0.0, 0.0), Vector3(0.48, 0.0, 0.0)]:
		for lift: int in 5:
			PropLoader.spawn("pallet", self, StandIns.nothing, Transform3D(Basis(Vector3.UP, PI * 0.5 + (lift % 2) * 0.05).scaled(Vector3(0.86, 1.0, 0.86)), at + Vector3.UP * lift * 0.152))
	var plate: MeshInstance3D = MeshKit.instance(MeshKit.box(Vector3(1.9, 0.035, 0.82), 0.006), PBRMaterialLibrary.material("rust"), Vector3(0, 0.79, 0))
	add_child(plate)
	PropLoader.spawn("toolbox", self, StandIns.nothing, Transform3D(Basis(Vector3.UP, 0.25), Vector3(-0.6, 0.81, -0.08)))
	PropLoader.spawn("oil_lamp", self, StandIns.nothing, Transform3D(Basis.IDENTITY, Vector3(0.75, 0.81, -0.2)))
	PropLoader.spawn("welding_cart", self, StandIns.nothing, Transform3D(Basis(Vector3.UP, -0.5), Vector3(-1.25, 0.0, 0.05)))
	var body: StaticBody3D = StaticBody3D.new()
	body.set_meta(&"surface", "metal")
	for block: Array in [[Vector3(1.9, 0.82, 0.82), Vector3(0, 0.41, 0)], [Vector3(0.5, 1.05, 0.45), Vector3(-1.25, 0.52, 0.05)]]:
		var shape: BoxShape3D = BoxShape3D.new()
		shape.size = block[0]
		var collider: CollisionShape3D = CollisionShape3D.new()
		collider.shape = shape
		collider.position = block[1]
		body.add_child(collider)
	add_child(body)
	_light = SpotLight3D.new()
	_light.position = Vector3(0.0, 1.95, 0.2)
	_light.rotation.x = -PI * 0.5
	_light.light_color = Color("ffbe78")
	_light.light_energy = 4.0
	_light.spot_range = 4.0
	_light.spot_angle = 58.0
	add_child(_light)
	_arc = OmniLight3D.new()
	_arc.light_color = Color("a9c8ff")
	_arc.light_energy = 0.0
	_arc.omni_range = 6.0
	_arc.light_volumetric_fog_energy = 2.0
	_arc.position = Vector3(-0.9, 1.0, 0.1)
	add_child(_arc)


## A few seconds of the blue bit, and then a while of looking at it.
func _process(delta: float) -> void:
	if _burn > 0.0:
		_burn -= delta
		_arc.light_energy = randf_range(1.2, 4.2)
		if _burn <= 0.0:
			_arc.light_energy = 0.0
			_rest = randf_range(5.0, 12.0)
		return
	_rest -= delta
	if _rest <= 0.0:
		_burn = randf_range(0.8, 2.4)
		SoundBank.play_at("weld", _arc.global_position, -14.0, randf_range(0.9, 1.1))
