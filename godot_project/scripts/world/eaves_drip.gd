class_name EavesDrip
extends GPUParticles3D
## Water off the edge of a roof. It barely runs in a hard freeze, and it never stops in a thaw. The node is in the middle of the edge, and the edge runs along its X.

const FALLS: float = 9.0

@export var length: float = 6.0
@export var drop: float = 3.0

var _wait: float = 0.0


func _ready() -> void:
	amount = maxi(6, int(length * 5.0))
	lifetime = sqrt(2.0 * drop / FALLS)
	randomness = 1.0
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visibility_aabb = AABB(Vector3(-length * 0.5 - 0.5, -drop - 0.5, -0.5), Vector3(length + 1.0, drop + 1.0, 1.0))
	visibility_range_end = 30.0
	var move: ParticleProcessMaterial = ParticleProcessMaterial.new()
	move.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	move.emission_box_extents = Vector3(length * 0.5, 0.01, 0.03)
	move.direction = Vector3.DOWN
	move.spread = 0.0
	move.initial_velocity_min = 0.0
	move.initial_velocity_max = 0.1
	move.gravity = Vector3.DOWN * FALLS
	process_material = move
	var card: QuadMesh = QuadMesh.new()
	card.size = Vector2(0.012, 0.09)
	var look: StandardMaterial3D = StandardMaterial3D.new()
	look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	look.albedo_color = Color(0.72, 0.8, 0.9, 0.55)
	look.roughness = 0.1
	look.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	look.emission_enabled = true
	look.emission = Color(0.3, 0.36, 0.44)
	look.emission_energy_multiplier = 0.4
	card.material = look
	draw_pass_1 = card


func _process(delta: float) -> void:
	var rate: float = EnvironmentRig.value("drip")
	amount_ratio = clampf(rate / 3.2, 0.05, 1.0) * float(GraphicsSettings.value("particles"))
	_wait -= delta * rate
	if _wait > 0.0:
		return
	_wait = randf_range(0.7, 2.4)
	var howard: Node3D = get_tree().get_first_node_in_group(&"howard") as Node3D
	if howard != null and howard.global_position.distance_to(global_position) < 14.0:
		SoundBank.play_at("drip", global_transform * Vector3(randf_range(-0.5, 0.5) * length, -drop, 0.0), -16.0, randf_range(0.8, 1.25))
