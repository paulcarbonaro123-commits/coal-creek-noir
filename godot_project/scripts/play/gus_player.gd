class_name GusPlayer
extends CharacterBody3D
## Gus with somebody's hands on the keys. The camera is a hamster's length behind him and not much higher. W A S D and the mouse, E chews, Shift hurries, Space goes home.

const PACE: float = 1.05
const HURRY: float = 1.5
const BIG: float = 1.35
const SIZE: float = 0.065
const BACK: float = 0.42

var crawl: GusCrawl

var _model: GusModel
var _camera: Camera3D
var _yaw: float = PI * 0.5
var _pitch: float = -0.14
var _stunned: float = 0.0
var _step: float = 0.0


func _ready() -> void:
	add_to_group(&"gus")
	collision_layer = 0
	collision_mask = StaticBatch.WORLD_LAYER
	floor_snap_length = 0.08
	floor_max_angle = deg_to_rad(52.0)
	var ball: SphereShape3D = SphereShape3D.new()
	ball.radius = SIZE
	var collider: CollisionShape3D = CollisionShape3D.new()
	collider.shape = ball
	collider.position.y = SIZE
	add_child(collider)
	_model = GusModel.new()
	_model.scale = Vector3.ONE * BIG
	_model.rotation.y = -PI * 0.5
	add_child(_model)
	for part: Node in _model.find_children("*", "MeshInstance3D", true, false):
		(part as MeshInstance3D).layers = 1 | GusCrawl.LAYER
	_camera = Camera3D.new()
	_camera.fov = 78.0
	_camera.near = 0.01
	_camera.far = 60.0
	_camera.top_level = true
	add_child(_camera)
	var glim: OmniLight3D = OmniLight3D.new()
	glim.light_color = Color("ffd9a6")
	glim.light_energy = 0.35
	glim.omni_range = 1.3
	glim.position = Vector3(0, 0.28, 0)
	glim.light_cull_mask = GusCrawl.LAYER
	add_child(glim)


func take_over() -> void:
	_follow(1.0)
	_camera.make_current()


## Tiny feet, so the hub's own tests and the player's mouse go through the same door.
func look(yaw: float, pitch: float = -0.14) -> void:
	_yaw = yaw
	_pitch = clampf(pitch, -0.9, 0.5)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var move: Vector2 = (event as InputEventMouseMotion).relative * 0.0022 * GraphicsSettings.sensitivity
		look(_yaw - move.x, _pitch - move.y * (-1.0 if GraphicsSettings.invert_y else 1.0))
	elif event.is_action_pressed("interact"):
		get_viewport().set_input_as_handled()
		if crawl.bite(global_position):
			_model.chew(0.35)
		else:
			SoundBank.play_at("squeak", global_position, -16.0, 1.15)
	elif event.is_action_pressed("walk_away") or event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		crawl.call_back()


func _physics_process(delta: float) -> void:
	_stunned = maxf(0.0, _stunned - delta)
	var keys: Vector2 = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var wish: Vector3 = Basis(Vector3.UP, _yaw) * Vector3(keys.x, 0.0, keys.y)
	# An empty hamster is a slow hamster.
	var top: float = (HURRY if Input.is_action_pressed("run") else PACE) * (0.8 if CaseState.is_gus_hungry() else 1.0)
	if _stunned <= 0.0:
		velocity.x = move_toward(velocity.x, wish.x * top, 9.0 * delta)
		velocity.z = move_toward(velocity.z, wish.z * top, 9.0 * delta)
	velocity.y = 0.0 if is_on_floor() else velocity.y - 6.0 * delta
	for node: Node in get_tree().get_nodes_in_group(&"steam_puffs"):
		var puff: SteamPuff = node as SteamPuff
		if _stunned <= 0.0 and puff.catches(global_position):
			_stunned = 0.45
			var away: float = signf(global_position.z - puff.global_position.z)
			velocity = Vector3(0.0, 0.7, (away if away != 0.0 else 1.0) * 1.9)
			SoundBank.play_at("squeak", global_position, -4.0, 1.25)
	move_and_slide()
	var flat: Vector3 = Vector3(velocity.x, 0.0, velocity.z)
	if flat.length() > 0.12 and _stunned <= 0.0:
		_model.rotation.y = lerp_angle(_model.rotation.y, atan2(flat.x, flat.z), 1.0 - exp(-12.0 * delta))
	_model.animate(delta, flat.length())
	_step += flat.length() * delta
	if _step > 0.11 and is_on_floor():
		_step = 0.0
		SoundBank.play_at("step_wood", global_position, -30.0, randf_range(2.4, 3.0))
	_follow(1.0 - exp(-14.0 * delta))


func _follow(how_much: float) -> void:
	var neck: Vector3 = global_position + Vector3.UP * 0.13
	var turn: Basis = Basis.from_euler(Vector3(_pitch, _yaw, 0.0))
	var wanted: Vector3 = neck + turn.z * BACK + Vector3.UP * 0.03
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(neck, wanted, StaticBatch.WORLD_LAYER)
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		wanted = (hit["position"] as Vector3).lerp(neck, 0.12)
	_camera.global_transform = Transform3D(turn, _camera.global_position.lerp(wanted, how_much))
