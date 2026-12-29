class_name BurnBarrel
extends Node3D
## A drum with a fire in it, or a small iron basket. Warm, and also a spotlight.

const FLICKER: float = 1.1

@export var small: bool = false

var _light: OmniLight3D
var _noise: FastNoiseLite = FastNoiseLite.new()
var _time: float = 0.0


func _ready() -> void:
	if small:
		PropLoader.spawn("brazier", self, GearModels.brazier)
	else:
		PropLoader.spawn("burn_barrel", self, StandIns.burn_barrel)
	_noise.frequency = 1.0
	_light = OmniLight3D.new()
	_light.light_color = Color("ff7a2a")
	_light.omni_range = 5.5 if small else 8.0
	_light.light_size = 0.25
	_light.light_specular = 0.0
	_light.light_volumetric_fog_energy = 2.2
	_light.position.y = 0.85 if small else 1.25
	if not small:
		_light.add_to_group(GraphicsSettings.KEY_LAMPS)
	add_child(_light)
	_flames()
	_embers()
	var fire: AudioStreamPlayer3D = SoundBank.make_speaker("fire", 0.0, 20.0)
	fire.position.y = 0.8
	add_child(fire)
	fire.play()
	var body: StaticBody3D = StaticBody3D.new()
	body.set_meta(&"surface", "metal")
	var shape: CylinderShape3D = CylinderShape3D.new()
	shape.radius = 0.32
	shape.height = 0.55 if small else 0.9
	var collider: CollisionShape3D = CollisionShape3D.new()
	collider.shape = shape
	collider.position.y = shape.height * 0.5
	body.add_child(collider)
	add_child(body)


func _process(delta: float) -> void:
	_time += delta
	_light.light_energy = (3.4 + _noise.get_noise_1d(_time * 4.0) * FLICKER * 1.6) * (0.4 if small else 1.0)
	_light.position.x = _noise.get_noise_1d(_time * 3.0 + 50.0) * 0.12


func _flames() -> void:
	var out: GPUParticles3D = GPUParticles3D.new()
	out.name = "Flames"
	out.amount = 26
	out.lifetime = 0.75
	out.position.y = 0.4 if small else 0.72
	var move: ParticleProcessMaterial = ParticleProcessMaterial.new()
	move.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	move.emission_sphere_radius = 0.17
	move.direction = Vector3.UP
	move.spread = 9.0
	move.initial_velocity_min = 0.5
	move.initial_velocity_max = 1.15
	move.gravity = Vector3(0, 0.7, 0)
	move.scale_min = 0.5
	move.scale_max = 1.0
	move.scale_curve = _curve([0.35, 1.0, 0.0])
	move.color_ramp = _ramp([Color(1.0, 0.75, 0.3, 0.0), Color(1.0, 0.5, 0.14, 0.75), Color(0.85, 0.16, 0.03, 0.0)])
	out.process_material = move
	out.draw_pass_1 = _card(0.36, 0.85)
	out.add_to_group(&"particles")
	add_child(out)


func _embers() -> void:
	var out: GPUParticles3D = GPUParticles3D.new()
	out.name = "Embers"
	out.amount = 16 if small else 48
	out.lifetime = 3.2
	out.position.y = 0.5 if small else 0.8
	out.visibility_aabb = AABB(Vector3(-2, -1, -2), Vector3(4, 6, 4))
	var move: ParticleProcessMaterial = ParticleProcessMaterial.new()
	move.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	move.emission_sphere_radius = 0.18
	move.direction = Vector3.UP
	move.spread = 24.0
	move.initial_velocity_min = 0.7
	move.initial_velocity_max = 2.0
	move.gravity = Vector3(0.12, 0.25, 0.05)
	move.turbulence_enabled = true
	move.turbulence_noise_strength = 1.4
	move.turbulence_noise_scale = 2.2
	move.scale_min = 0.4
	move.scale_max = 1.0
	move.color_ramp = _ramp([Color(1.0, 0.72, 0.3, 1.0), Color(1.0, 0.36, 0.08, 1.0), Color(0.3, 0.04, 0.01, 0.0)])
	out.process_material = move
	out.draw_pass_1 = _card(0.017, 3.0)
	out.add_to_group(&"particles")
	add_child(out)


static func _card(size: float, energy: float) -> QuadMesh:
	var soft: GradientTexture2D = GradientTexture2D.new()
	soft.fill = GradientTexture2D.FILL_RADIAL
	soft.fill_from = Vector2(0.5, 0.5)
	soft.fill_to = Vector2(0.5, 0.0)
	soft.width = 64
	soft.height = 64
	var fade: Gradient = Gradient.new()
	fade.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)])
	soft.gradient = fade
	var look: StandardMaterial3D = StandardMaterial3D.new()
	look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	look.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	look.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	look.vertex_color_use_as_albedo = true
	look.albedo_texture = soft
	look.albedo_color = Color(energy, energy, energy)
	var card: QuadMesh = QuadMesh.new()
	card.size = Vector2(size, size)
	card.material = look
	return card


static func _ramp(colors: Array[Color]) -> GradientTexture1D:
	var gradient: Gradient = Gradient.new()
	gradient.colors = PackedColorArray(colors)
	gradient.offsets = PackedFloat32Array([0.0, 0.4, 1.0])
	var out: GradientTexture1D = GradientTexture1D.new()
	out.gradient = gradient
	return out


static func _curve(levels: Array[float]) -> CurveTexture:
	var curve: Curve = Curve.new()
	for i: int in levels.size():
		curve.add_point(Vector2(float(i) / (levels.size() - 1), levels[i]))
	var out: CurveTexture = CurveTexture.new()
	out.curve = curve
	return out
