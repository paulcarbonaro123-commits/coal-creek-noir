class_name WallLight
extends Node3D
## A caged bulb on a bracket. The node's +Z points out from the wall.

@export var color: Color = Color("ffb36a")
@export var energy: float = 2.4
@export var reach: float = 9.0
@export var shadow_group: StringName = &""


func _ready() -> void:
	var iron: Material = PBRMaterialLibrary.material("metal")
	add_child(MeshKit.instance(MeshKit.bar(Vector3.ZERO, Vector3(0, 0.05, 0.3), 0.018, 8), iron))
	add_child(MeshKit.instance(MeshKit.lathe(PackedVector2Array([Vector2(0.2, 0), Vector2(0.17, 0.05), Vector2(0.05, 0.12), Vector2(0, 0.12)]), 22), iron, Vector3(0, 0.0, 0.32)))
	add_child(MeshKit.instance(MeshKit.lathe(PackedVector2Array([Vector2(0, -0.12), Vector2(0.035, -0.1), Vector2(0.045, -0.05), Vector2(0.025, 0.02), Vector2(0, 0.02)]), 14), PBRMaterialLibrary.glow(color, 4.0), Vector3(0, 0, 0.32)))
	var light: SpotLight3D = SpotLight3D.new()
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
