class_name ClimbSparkle
extends RefCounted
## The one thing on the street that is allowed to glitter: a slow turn of cold sparks round whatever can be climbed, perched on or walked across.
## Howard has no word for it. Frost, probably.

const SEEN_FROM: float = 34.0

static var _star: StandardMaterial3D


## A spiral round a standing pipe, `tall` meters of it.
static func up(parent: Node3D, tall: float, at: Vector3, radius: float = 0.26) -> GPUParticles3D:
	return _make(parent, at + Vector3.UP * tall * 0.5, radius, tall, clampi(int(tall * 5.0), 10, 44))


## A ring round a place to stand.
static func ring(parent: Node3D, at: Vector3, radius: float = 0.5) -> GPUParticles3D:
	return _make(parent, at + Vector3.UP * 0.2, radius, 0.4, 16)


static func _make(parent: Node3D, at: Vector3, radius: float, tall: float, amount: int) -> GPUParticles3D:
	var out: GPUParticles3D = GPUParticles3D.new()
	out.name = "Sparkle"
	out.amount = amount
	out.lifetime = 2.4
	out.preprocess = 2.4
	out.randomness = 0.6
	out.position = at
	out.visibility_aabb = AABB(Vector3(-1.2, -tall * 0.5 - 0.6, -1.2), Vector3(2.4, tall + 1.6, 2.4))
	out.visibility_range_end = SEEN_FROM
	out.visibility_range_end_margin = 6.0
	out.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var move: ParticleProcessMaterial = ParticleProcessMaterial.new()
	move.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	move.emission_ring_axis = Vector3.UP
	move.emission_ring_radius = radius
	move.emission_ring_inner_radius = radius * 0.7
	move.emission_ring_height = tall
	move.direction = Vector3.UP
	move.spread = 20.0
	move.initial_velocity_min = 0.08
	move.initial_velocity_max = 0.24
	move.gravity = Vector3.ZERO
	move.orbit_velocity_min = 0.1
	move.orbit_velocity_max = 0.22
	move.radial_accel_min = 0.02
	move.radial_accel_max = 0.1
	move.angle_min = -180.0
	move.angle_max = 180.0
	move.scale_min = 0.35
	move.scale_max = 1.0
	move.scale_curve = BurnBarrel._curve([0.0, 1.0, 0.25, 0.9, 0.0])
	move.color_ramp = BurnBarrel._ramp([Color(0.75, 0.88, 1.0, 0.0), Color(1.0, 0.9, 0.66, 0.85), Color(1.0, 0.75, 0.4, 0.0)])
	out.process_material = move
	var card: QuadMesh = QuadMesh.new()
	card.size = Vector2(0.105, 0.105)
	card.material = glint()
	out.draw_pass_1 = card
	out.add_to_group(&"particles")
	parent.add_child(out)
	return out


## A four-pointed glint.
static func glint() -> StandardMaterial3D:
	if _star == null:
		var image: Image = Image.create(64, 64, true, Image.FORMAT_RGBA8)
		for y: int in 64:
			for x: int in 64:
				var p: Vector2 = Vector2(absf(x - 31.5), absf(y - 31.5)) / 32.0
				var arms: float = maxf(0.0, 1.0 - p.x) * exp(-p.y * 26.0) + maxf(0.0, 1.0 - p.y) * exp(-p.x * 26.0)
				var heart: float = exp(-p.length_squared() * 60.0)
				image.set_pixel(x, y, Color(1, 1, 1, clampf(arms * 0.7 * (1.0 - p.length()) + heart, 0.0, 1.0)))
		image.generate_mipmaps()
		_star = StandardMaterial3D.new()
		_star.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_star.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_star.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_star.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		_star.vertex_color_use_as_albedo = true
		_star.albedo_texture = ImageTexture.create_from_image(image)
		_star.albedo_color = Color(1.7, 1.7, 1.7)
	return _star
