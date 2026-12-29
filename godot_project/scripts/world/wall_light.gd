class_name WallLight
extends Node3D
## A caged bulb on a bracket. The node's +Z points out from the wall.

@export var color: Color = Color("ffb36a")
@export var energy: float = 2.4
@export var reach: float = 9.0
@export var shadow_group: StringName = &""

var _light: SpotLight3D
var _bulb: MeshInstance3D
var _out: float = 0.0


func _ready() -> void:
	PropLoader.spawn("wall_lamp", self, StandIns.wall_lamp)
	var caged: bool = not AssetManifest.find_model(AssetManifest.PROPS, "wall_lamp").is_empty()
	var at: Vector3 = Vector3(0, 0.03, 0.03) if caged else Vector3(0, 0, 0.32)
	_bulb = MeshKit.instance(MeshKit.lathe(PackedVector2Array([Vector2(0, -0.12), Vector2(0.035, -0.1), Vector2(0.045, -0.05), Vector2(0.025, 0.02), Vector2(0, 0.02)]), 14), PBRMaterialLibrary.glow(color, 4.0), at)
	if caged:
		_bulb.scale = Vector3.ONE * 0.55
	add_child(_bulb)
	var light: SpotLight3D = SpotLight3D.new()
	_light = light
	light.position = Vector3(0, -0.04, 0.32)
	light.rotation.x = -PI * 0.5
	light.light_color = color
	light.light_energy = energy
	light.light_size = 0.06
	light.light_volumetric_fog_energy = 1.4
	light.spot_range = reach
	light.spot_angle = 76.0
	light.spot_angle_attenuation = 1.2
	if shadow_group != &"":
		light.add_to_group(shadow_group)
	add_child(light)
	add_to_group(&"flashable")
	set_process(false)


func flash_point() -> Vector3:
	return _light.global_position


func flashed(seconds: float) -> void:
	_out = seconds
	CaseState.spectacle.emit(global_position, "lamp")
	_light.light_energy = 0.0
	_bulb.visible = false
	set_process(true)


func _process(delta: float) -> void:
	_out -= delta
	if _out <= 0.0:
		_light.light_energy = energy
		_bulb.visible = true
		set_process(false)
