class_name WeatherAir
extends Node3D
## What is coming down. It goes where the camera goes, and a height map of the roofs keeps it out of doors. How much of it there is depends on the graphics preset, like
## every other particle.

const WIDE: float = 26.0
## how wide and how far up it starts, amount on High, how long each lasts, which way it goes, how much that varies, size, color.
const FALLS: Array[Dictionary] = [
	{"name": "Flecks", "wide": 22.0, "above": 5.0, "amount": 320, "lasts": 9.0, "way": Vector3(0.35, -0.5, 0.12), "vary": 0.5, "size": Vector2(0.018, 0.018), "color": Color(0.62, 0.68, 0.76, 0.35)},
	{"name": "Sleet", "wide": 19.0, "above": 10.0, "amount": 6500, "lasts": 1.15, "way": Vector3(5.2, -12.5, 1.8), "vary": 0.12, "size": Vector2(0.012, 0.3), "color": Color(0.8, 0.88, 0.97, 0.62)},
	{},
	{"name": "Snow", "wide": 24.0, "above": 6.5, "amount": 3000, "lasts": 7.5, "way": Vector3(1.3, -1.45, 0.5), "vary": 0.4, "size": Vector2(0.045, 0.045), "color": Color(0.9, 0.94, 1.0, 0.8)},
]

## One for each kind of weather that has anything in it, by EnvironmentRig.Weather.
var falls: Dictionary[int, GPUParticles3D] = {}

static var _flake: ImageTexture


func _ready() -> void:
	for kind: int in FALLS.size():
		if not FALLS[kind].is_empty():
			falls[kind] = _make(FALLS[kind])
	var roofs: GPUParticlesCollisionHeightField3D = GPUParticlesCollisionHeightField3D.new()
	roofs.size = Vector3(WIDE + 6.0, 30.0, WIDE + 6.0)
	roofs.resolution = GPUParticlesCollisionHeightField3D.RESOLUTION_512
	roofs.update_mode = GPUParticlesCollisionHeightField3D.UPDATE_MODE_WHEN_MOVED
	roofs.follow_camera_enabled = true
	roofs.position.y = 6.0
	add_child(roofs)


## The old weather stops falling, and what is already in the air finishes.
func turn_to(kind: int, at_once: bool = false) -> void:
	if at_once and falls.has(kind):
		falls[kind].preprocess = FALLS[kind]["lasts"]
		falls[kind].restart()
	for each: int in falls:
		falls[each].emitting = each == kind


func _process(_delta: float) -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return
	for each: int in falls:
		# Upwind, so that it has got here by the time it's at eye level.
		var way: Vector3 = FALLS[each]["way"]
		var early: Vector3 = Vector3(way.x, 0.0, way.z) * (float(FALLS[each]["above"]) * 0.8 / -way.y)
		falls[each].global_position = camera.global_position + Vector3.UP * float(FALLS[each]["above"]) - early.limit_length(7.0)


func _make(what: Dictionary) -> GPUParticles3D:
	var way: Vector3 = what["way"]
	var out: GPUParticles3D = GPUParticles3D.new()
	out.name = what["name"]
	out.amount = what["amount"]
	out.lifetime = what["lasts"]
	out.local_coords = false
	out.emitting = false
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	out.visibility_aabb = AABB(Vector3(-WIDE, -24, -WIDE), Vector3(WIDE * 2.0, 28, WIDE * 2.0))
	out.collision_base_size = 0.02
	var move: ParticleProcessMaterial = ParticleProcessMaterial.new()
	move.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	move.emission_box_extents = Vector3(float(what["wide"]) * 0.5, 2.0, float(what["wide"]) * 0.5)
	move.direction = way.normalized()
	move.spread = 3.0 if way.y < -5.0 else 14.0
	move.initial_velocity_min = way.length() * (1.0 - float(what["vary"]))
	move.initial_velocity_max = way.length() * (1.0 + float(what["vary"]))
	move.gravity = Vector3.ZERO
	move.collision_mode = ParticleProcessMaterial.COLLISION_HIDE_ON_CONTACT
	if way.y > -5.0:
		move.turbulence_enabled = true
		move.turbulence_noise_strength = 0.35
		move.turbulence_noise_scale = 2.6
		move.turbulence_influence_min = 0.002
		move.turbulence_influence_max = 0.012
		move.scale_min = 0.5
		move.scale_max = 1.3
	else:
		move.particle_flag_align_y = true
	out.process_material = move
	var card: QuadMesh = QuadMesh.new()
	card.size = what["size"]
	var look: StandardMaterial3D = StandardMaterial3D.new()
	look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	look.albedo_color = what["color"]
	look.albedo_texture = _soft()
	look.roughness = 1.0
	look.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	look.cull_mode = BaseMaterial3D.CULL_DISABLED
	# A little light of its own, or it's gone the moment it leaves a street lamp.
	look.emission_enabled = true
	look.emission = Color(0.35, 0.42, 0.52)
	look.emission_energy_multiplier = 0.32
	look.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y if way.y < -5.0 else BaseMaterial3D.BILLBOARD_ENABLED
	look.billboard_keep_scale = true
	card.material = look
	if way.y < -5.0:
		out.transform_align = GPUParticles3D.TRANSFORM_ALIGN_Z_BILLBOARD_Y_TO_VELOCITY
		look.billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED
	out.draw_pass_1 = card
	out.add_to_group(&"particles")
	add_child(out)
	return out


static func _soft() -> ImageTexture:
	if _flake == null:
		var image: Image = Image.create(32, 32, true, Image.FORMAT_RGBA8)
		for y: int in 32:
			for x: int in 32:
				var off: float = Vector2(x - 15.5, y - 15.5).length() / 15.5
				image.set_pixel(x, y, Color(1, 1, 1, smoothstep(1.0, 0.25, off)))
		image.generate_mipmaps()
		_flake = ImageTexture.create_from_image(image)
	return _flake
