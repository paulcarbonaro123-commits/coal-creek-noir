class_name HitPuff
extends CPUParticles3D
## What comes off a man in a coat when something lands on him: dust, lint and a little of the street. With lead in his vest there are sparks as well. Never anything else.

const DUST: Color = Color(0.62, 0.58, 0.52, 0.55)
const SPARK: Color = Color(1.0, 0.72, 0.32, 1.0)


## `along` is the way it was going, so the dust comes back out toward whoever sent it.
static func at(host: Node, where: Vector3, along: Vector3, armored: bool) -> void:
	_burst(host, where, -along, DUST, 16, 0.55, 1.5, 0.055, -1.2)
	if armored:
		_burst(host, where, -along, SPARK, 12, 0.26, 4.6, 0.013, -9.0)


static func _burst(host: Node, where: Vector3, toward: Vector3, tint: Color, count: int, seconds: float, speed: float, size: float, falls: float) -> void:
	var out: HitPuff = HitPuff.new()
	out.one_shot = true
	out.explosiveness = 0.95
	out.amount = count
	out.lifetime = seconds
	out.direction = toward.normalized() + Vector3.UP * 0.35
	out.spread = 38.0
	out.initial_velocity_min = speed * 0.35
	out.initial_velocity_max = speed
	out.damping_min = 1.5
	out.damping_max = 3.0
	out.gravity = Vector3(0, falls, 0)
	out.scale_amount_min = 0.6
	out.scale_amount_max = 1.6
	var fade: Gradient = Gradient.new()
	fade.colors = PackedColorArray([tint, Color(tint, 0.0)])
	out.color_ramp = fade
	var card: QuadMesh = QuadMesh.new()
	card.size = Vector2.ONE * size
	var look: StandardMaterial3D = StandardMaterial3D.new()
	look.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	look.vertex_color_use_as_albedo = true
	if falls < -5.0:
		look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		look.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	card.material = look
	out.mesh = card
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	host.add_child(out)
	out.global_position = where
	out.emitting = true
	out.finished.connect(out.queue_free)
