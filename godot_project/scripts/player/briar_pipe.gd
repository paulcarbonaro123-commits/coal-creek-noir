class_name BriarPipe
extends Node3D
## The pipe, low in the picture: a match, an ember that breathes with him, and smoke that has nowhere to be. Bowl toward -Z.

const BOWL: Vector3 = Vector3(0.0, 0.03, -0.055)

var _light: OmniLight3D
var _ember: MeshInstance3D
var _smoke: GPUParticles3D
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
	_smoke = GPUParticles3D.new()
	_smoke.amount = 26
	_smoke.lifetime = 3.4
	_smoke.position = BOWL + Vector3.UP * 0.02
	_smoke.emitting = false
	_smoke.local_coords = false
	var move: ParticleProcessMaterial = ParticleProcessMaterial.new()
	move.direction = Vector3.UP
	move.spread = 8.0
	move.initial_velocity_min = 0.04
	move.initial_velocity_max = 0.09
	move.gravity = Vector3(0.015, 0.05, 0)
	move.turbulence_enabled = true
	move.turbulence_noise_strength = 0.35
	move.turbulence_noise_scale = 3.0
	move.turbulence_influence_min = 0.03
	move.turbulence_influence_max = 0.09
	move.scale_curve = BurnBarrel._curve([0.12, 0.6, 1.5])
	move.color_ramp = BurnBarrel._ramp([Color(0.72, 0.74, 0.78, 0.0), Color(0.72, 0.74, 0.78, 0.2), Color(0.72, 0.74, 0.78, 0.0)])
	_smoke.process_material = move
	_smoke.draw_pass_1 = BurnBarrel._card(0.1, 0.5)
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
	_smoke.emitting = false
	_light.light_energy = 0.0
	visible = false


func _process(delta: float) -> void:
	if not _on:
		return
	_time += delta
	var before: float = _lights_in
	_lights_in = maxf(0.0, _lights_in - delta)
	if before > 0.0 and _lights_in <= 0.0:
		_smoke.emitting = true
	# The match first, and after that a long slow draw every five seconds.
	var draw: float = pow(maxf(0.0, sin(_time * 1.25)), 3.0)
	var bright: float = 1.6 * (1.0 - _lights_in * 0.3) if _lights_in > 0.0 else 0.25 + draw * 0.75
	_light.light_energy = bright * 0.55 + randf() * 0.03
	_glow.albedo_color = Color(2.6, 0.75, 0.18) * bright
	position.y = Howard.PIPE_AT.y + sin(_time * 1.25) * 0.003
