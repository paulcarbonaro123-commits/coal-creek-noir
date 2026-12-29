class_name StreetGoon
extends RigidBody3D
## Twelve dollars an hour to mind an alley. He hears what CaseState.make_noise() says there is to hear, walks over, and shoves Howard back out.
## A real Jolt body: a boot moves him because it is an impulse, and a wall stops him because it is a wall.

enum State { IDLE, SUSPICIOUS, ALERT, STAGGERED, DAZZLED, DOWN }

const SIGHT: float = 9.0
const SIGHT_CROUCHED: float = 4.0
const HALF_VIEW: float = 1.05
const PACE: float = 2.1
const SHOVE: float = 5.5
const STAGGER: float = 2.6
## How long he will spend finding out what a noise was, if it was a good one.
const CURIOUS: float = 9.0
## Shoved this hard into something solid, he stays put for longer.
const WALL_SLAM: float = 1.8

@export var character_id: String = "lookout"
## He is paid to mind the alley, not the street. In world space.
@export var territory: AABB = AABB(Vector3(-5, -1, -20), Vector3(5, 4, 12.6))
@export var watch_direction: Vector3 = Vector3(0.4, 0, 1)

var state: State = State.IDLE

var _visual: CharacterVisualLoader
var _home: Vector3
var _facing: Vector3
var _interest: Vector3
var _timer: float = 0.0
var _chatter: float = 4.0
var _shove_wait: float = 0.0
var _lured: bool = false


func _ready() -> void:
	mass = 82.0
	collision_layer = 4
	collision_mask = 1 | 2 | 4 | 8 | StreetClutter.HEAVY
	lock_rotation = true
	can_sleep = false
	contact_monitor = true
	max_contacts_reported = 4
	var grip: PhysicsMaterial = PhysicsMaterial.new()
	grip.friction = 0.35
	physics_material_override = grip
	var shape: CapsuleShape3D = CapsuleShape3D.new()
	shape.radius = 0.28
	shape.height = 1.78
	var collider: CollisionShape3D = CollisionShape3D.new()
	collider.shape = shape
	collider.position.y = 0.89
	add_child(collider)
	_visual = CharacterVisualLoader.new()
	_visual.character_id = character_id
	add_child(_visual)
	_home = global_position
	_facing = watch_direction.normalized()
	add_to_group(&"flashable")
	add_to_group(&"lookouts")
	CaseState.noise_made.connect(_on_noise)


func _physics_process(delta: float) -> void:
	_shove_wait = maxf(0.0, _shove_wait - delta)
	_timer = maxf(0.0, _timer - delta)
	var howard: Howard = get_tree().get_first_node_in_group(&"howard") as Howard
	match state:
		State.DOWN:
			return
		State.DAZZLED:
			linear_velocity = Vector3(0, linear_velocity.y, 0)
			if _timer <= 0.0:
				# The first thing he does with his eyes back is look where it came from.
				_become(State.SUSPICIOUS)
				_interest = howard.global_position if howard != null else _home
			return
		State.STAGGERED:
			if linear_velocity.length() > 1.5 and get_contact_count() > 1:
				_timer = maxf(_timer, STAGGER * WALL_SLAM * 0.5)
			if _timer <= 0.0:
				_become(State.SUSPICIOUS)
				_interest = howard.global_position if howard != null else _home
			return
		State.IDLE:
			_walk_to(_home, delta)
			_chatter -= delta
			if _chatter <= 0.0 and howard != null and howard.global_position.distance_to(global_position) < 10.0:
				_chatter = 14.0
				CaseState.say_if_quiet("lookout")
		State.SUSPICIOUS:
			if _lured:
				# He goes and looks. A closer look needs him standing over it.
				_walk_to(_interest, delta, 0.7)
			else:
				_turn(_interest - global_position, delta)
			if _timer <= 0.0:
				_become(State.IDLE)
				CaseState.say("lookout_lost")
		State.ALERT:
			if howard == null or not territory.has_point(howard.global_position):
				_become(State.IDLE)
				CaseState.say("lookout_lost")
			else:
				_walk_to(howard.global_position, delta, 0.9)
				_try_shove(howard)
	if howard != null and state in [State.IDLE, State.SUSPICIOUS] and can_see(howard):
		_become(State.ALERT)
		CaseState.say("lookout_sight")


func can_see(howard: Howard) -> bool:
	if not territory.has_point(howard.global_position):
		return false
	var eyes: Vector3 = global_position + Vector3.UP * 1.65
	var to: Vector3 = howard.eye_position() - eyes
	if to.length() > (SIGHT_CROUCHED if howard.crouching else SIGHT) or _facing.angle_to(Vector3(to.x, 0, to.z)) > HALF_VIEW:
		return false
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(eyes, howard.eye_position(), 1)
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()


## A decoy has landed. If he can hear it he walks over, even if it's a little way off his patch.
func go_and_look(at: Vector3, carries: float) -> void:
	if not state in [State.IDLE, State.SUSPICIOUS] or at.distance_to(global_position) > carries or not territory.grow(9.0).has_point(at):
		return
	_interest = at
	_become(State.SUSPICIOUS)
	_lured = true
	_timer = CURIOUS
	CaseState.say_if_quiet("lookout_suspicious")
	CaseState.spectacle.emit(global_position, "lookout")


func flash_point() -> Vector3:
	return global_position + Vector3.UP * 1.65


func flashed(seconds: float) -> void:
	if state in [State.DOWN, State.STAGGERED]:
		return
	_become(State.DAZZLED)
	_timer = seconds
	CaseState.say("lookout_dark")
	CaseState.spectacle.emit(global_position, "lookout")


func take_kick(direction: Vector3, shove: float) -> void:
	if state == State.DOWN:
		return
	_become(State.STAGGERED)
	_timer = STAGGER
	sleeping = false
	linear_velocity = Vector3.ZERO
	apply_central_impulse((direction + Vector3.UP * 0.25) * shove * mass)
	SoundBank.play_at("land", global_position + Vector3.UP, 0.0)
	CaseState.say("lookout_hit")
	CaseState.spectacle.emit(global_position, "lookout")


func take_shot(_version: int, direction: Vector3) -> void:
	if state == State.DOWN:
		return
	_become(State.DOWN)
	apply_central_impulse(direction * mass * 1.2)
	linear_damp = 4.0
	CaseState.say("lookout_down")


func _become(next: State) -> void:
	state = next
	_lured = false
	match next:
		State.SUSPICIOUS:
			_timer = 4.0
			_visual.set_pose("idle")
		State.STAGGERED:
			_visual.set_pose("stagger")
		State.DOWN:
			_visual.set_pose("down")
		_:
			_visual.set_pose("idle")


func _on_noise(at: Vector3, radius: float) -> void:
	if state != State.IDLE or at.distance_to(global_position) > radius:
		return
	var near_his_patch: AABB = territory.grow(3.0)
	if not near_his_patch.has_point(at):
		return
	_interest = at
	_become(State.SUSPICIOUS)
	CaseState.say_if_quiet("lookout_suspicious")


func _walk_to(target: Vector3, delta: float, stop_at: float = 0.25) -> void:
	var to: Vector3 = Vector3(target.x - global_position.x, 0.0, target.z - global_position.z)
	var pace: Vector3 = to.normalized() * PACE if to.length() > stop_at else Vector3.ZERO
	linear_velocity = Vector3(move_toward(linear_velocity.x, pace.x, 9.0 * delta), linear_velocity.y, move_toward(linear_velocity.z, pace.z, 9.0 * delta))
	var moving: bool = not pace.is_zero_approx()
	_visual.set_pose("walk" if moving else "idle")
	_turn(to if moving or state == State.ALERT else watch_direction, delta)


func _turn(toward: Vector3, delta: float) -> void:
	var level: Vector3 = Vector3(toward.x, 0.0, toward.z)
	if level.length() > 0.05:
		_facing = _facing.slerp(level.normalized(), 1.0 - exp(-4.0 * delta)).normalized()
	_visual.face(global_position + _facing, delta)


func _try_shove(howard: Howard) -> void:
	if _shove_wait > 0.0 or howard.is_busy() or howard.high.is_aloft() or howard.global_position.distance_to(global_position) > 1.25:
		return
	_shove_wait = 1.4
	var away: Vector3 = (howard.global_position - global_position)
	away.y = 0.0
	# Back toward the street, which is where he wants him.
	howard.velocity += (away.normalized() + Vector3(0, 0, 0.8)).normalized() * SHOVE + Vector3.UP * 1.6
	SoundBank.play_at("land", howard.global_position + Vector3.UP, -2.0)
