class_name BriarPipe
extends Node3D
## The pipe, low in the picture: a match, an ember that breathes with him, and smoke that has nowhere to be. Bowl toward -Z.

const BOWL: Vector3 = Vector3(0.0, 0.03, -0.055)
## The sheet that the smoke is on.
const TALL: Vector2 = Vector2(0.16, 0.3)

var _light: OmniLight3D
var _ember: MeshInstance3D
var _smoke: MeshInstance3D
var _wisps: ShaderMaterial
## 0 is a pipe that has just been lit, and 1 is one that has got going.
var _drawing: float = 0.0
var _time: float = 0.0
var _lights_in: float = 0.0
var _on: bool = false
var _glow: StandardMaterial3D


func _ready() -> void:
	var model: Node3D = Node3D.new()
	add_child(model)
	PropLoader.spawn("briar_pipe", model, GearModels.briar_pipe)
	FirstPersonArm.hold_close(model)
	_glow = StandardMaterial3D.new()
	_glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_glow.albedo_color = Color(0, 0, 0)
	_glow.use_z_clip_scale = true
	_glow.z_clip_scale = FirstPersonArm.DEPTH
	_glow.use_fov_override = true
	_glow.fov_override = FirstPersonArm.LENS
	_ember = MeshKit.instance(MeshKit.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.0085, 0), Vector2(0.007, 0.004), Vector2(0, 0.005)]), 12), _glow, BOWL)
	_ember.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ember)
	_light = OmniLight3D.new()
	_light.light_color = Color("ff8a3a")
	_light.light_energy = 0.0
	_light.omni_range = 1.4
	_light.position = BOWL + Vector3.UP * 0.05
	add_child(_light)
	_wisps = ShaderMaterial.new()
	_wisps.shader = load("res://shaders/pipe_smoke.gdshader")
	var sheet: QuadMesh = QuadMesh.new()
	sheet.size = TALL
	sheet.center_offset = Vector3(0.0, TALL.y * 0.5, 0.0)
	_smoke = MeshInstance3D.new()
	_smoke.mesh = sheet
	_smoke.material_override = _wisps
	_smoke.extra_cull_margin = 0.5
	_smoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_smoke.position = BOWL + Vector3.UP * 0.008
	_smoke.visible = false
	add_child(_smoke)


func is_lit() -> bool:
	return _on and _lights_in <= 0.0


func light_up(seconds: float) -> void:
	_on = true
	visible = true
	_time = 0.0
	_lights_in = seconds
	rotation = Vector3(0.5, 0.5, 0.0)
	SoundBank.play_flat("match", -12.0)
	create_tween().tween_property(self, "rotation", Vector3(0.12, 0.42, 0.0), seconds).set_trans(Tween.TRANS_SINE)


func put_away() -> void:
	_on = false
	_smoke.visible = false
	_drawing = 0.0
	_light.light_energy = 0.0
	visible = false


func _process(delta: float) -> void:
	if not _on:
		return
	_time += delta
	var before: float = _lights_in
	_lights_in = maxf(0.0, _lights_in - delta)
	if before > 0.0 and _lights_in <= 0.0:
		_smoke.visible = true
	# The match first, and after that a long slow draw every five seconds.
	var draw: float = pow(maxf(0.0, sin(_time * 1.25)), 3.0)
	if _lights_in <= 0.0:
		_drawing = minf(1.0, _drawing + delta * 0.6)
		_wisps.set_shader_parameter("amount", _drawing * (0.75 + draw * 0.25))
	var bright: float = 1.6 * (1.0 - _lights_in * 0.3) if _lights_in > 0.0 else 0.25 + draw * 0.75
	_light.light_energy = bright * 0.55 + randf() * 0.03
	_glow.albedo_color = Color(2.6, 0.75, 0.18) * bright
	position.y = Howard.PIPE_AT.y + sin(_time * 1.25) * 0.003
