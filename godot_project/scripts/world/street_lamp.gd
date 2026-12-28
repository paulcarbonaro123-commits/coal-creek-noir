class_name StreetLamp
extends Node3D
## Sodium light on a bent post. The node's +Z is the way the arm reaches.

@export var energy: float = 9.0
@export var flickers: bool = false
## Only a few lamps may cast shadows: "shadow_from_medium", "shadow_from_high", or empty.
@export var shadow_group: StringName = &""

var _light: SpotLight3D
var _time: float = 0.0


func _ready() -> void:
	PropLoader.spawn("street_lamp", self, StandIns.street_lamp)
	_light = SpotLight3D.new()
	_light.position = Vector3(0, 5.08, 1.2)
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


func _process(delta: float) -> void:
	_time += delta
	var beat: float = sin(_time * 23.0) * sin(_time * 7.3) * sin(_time * 1.7)
	_light.light_energy = energy * (0.35 if beat > 0.42 else 1.0)
