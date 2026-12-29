class_name StreetLamp
extends Node3D
## Sodium light on a bent post. The node's +Z is the way the arm reaches.

@export var energy: float = 9.0
@export var flickers: bool = false
## Only a few lamps may cast shadows: "shadow_from_medium", "shadow_from_high", or empty.
@export var shadow_group: StringName = &""

var _light: SpotLight3D
var _bulb: MeshInstance3D
var _out: float = 0.0
var _time: float = 0.0


func _ready() -> void:
	var post: Node3D = PropLoader.spawn("street_lamp", self, StandIns.street_lamp)
	var bulb_at: Vector3 = Vector3(0, 5.14, 1.2)
	# A model with no arm has its lantern on top of the post. Its own cage would shade the whole street, so it casts nothing.
	if PropLoader.bounds_of(post).end.z < 0.7:
		bulb_at = Vector3(0, 4.92, 0)
		for node: Node in post.find_children("*", "MeshInstance3D", true, false):
			(node as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_bulb = MeshKit.instance(MeshKit.lathe(PackedVector2Array([Vector2(0, -0.09), Vector2(0.05, -0.07), Vector2(0.065, -0.02), Vector2(0.04, 0.05), Vector2(0, 0.06)]), 16), PBRMaterialLibrary.glow(Color("ffb45e"), 6.0), bulb_at)
	_bulb.scale = Vector3.ONE * 1.4
	add_child(_bulb)
	add_to_group(&"flashable")
	_light = SpotLight3D.new()
	_light.position = bulb_at + Vector3.DOWN * 0.06
	_light.rotation.x = -PI * 0.5
	_light.light_color = Color("ff9d45")
	_light.light_energy = energy
	_light.light_size = 0.1
	_light.light_volumetric_fog_energy = 1.6
	_light.spot_range = 11.0
	_light.spot_angle = 62.0
	_light.spot_attenuation = 0.9
	_light.spot_angle_attenuation = 1.4
	_light.shadow_bias = 0.05
	_light.distance_fade_enabled = true
	_light.distance_fade_begin = 55.0
	_light.distance_fade_length = 12.0
	if shadow_group != &"":
		_light.add_to_group(shadow_group)
	add_child(_light)
	var body: StaticBody3D = StaticBody3D.new()
	body.set_meta(&"surface", "metal")
	var shape: CylinderShape3D = CylinderShape3D.new()
	shape.radius = 0.12
	shape.height = 4.0
	var collider: CollisionShape3D = CollisionShape3D.new()
	collider.shape = shape
	collider.position.y = 2.0
	body.add_child(collider)
	add_child(body)
	set_process(flickers)


func flash_point() -> Vector3:
	return _light.global_position


func flashed(seconds: float) -> void:
	_out = seconds
	CaseState.spectacle.emit(global_position, "lamp")
	_light.light_energy = 0.0
	_bulb.visible = false
	set_process(true)


func _process(delta: float) -> void:
	_time += delta
	if _out > 0.0:
		_out -= delta
		if _out <= 0.0:
			_bulb.visible = true
			_light.light_energy = energy
			set_process(flickers)
		return
	var beat: float = sin(_time * 23.0) * sin(_time * 7.3) * sin(_time * 1.7)
	_light.light_energy = energy * (0.35 if beat > 0.42 else 1.0)
