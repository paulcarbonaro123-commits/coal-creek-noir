class_name StreetGoon
extends RigidBody3D
## Somebody paid to stand still. Step into his space and he says so, twice. The third time, or a gun pointed at him, and he comes after Howard: round corners, to
## wherever he last saw him, until he has lost sight of him and there is real distance between them. Then he goes home and grumbles.
## A real Jolt body: a boot moves him because it is an impulse, and a wall stops him because it is a wall.

enum State { IDLE, SUSPICIOUS, WARNING, AGGRO, HUNTING, COOLDOWN, STAGGERED, DAZZLED, SEATED, DOWN }

const SIGHT: float = 9.0
const SIGHT_CROUCHED: float = 4.0
## Once he's angry he looks harder.
const SIGHT_ANGRY: float = 22.0
const HALF_VIEW: float = 1.05

## His space, and how far back Howard has to step before he counts as out of it.
const SPACE: float = 2.6
const BACK_OFF: float = 3.3
## Somebody this close is felt, seen or not, unless he's crouched.
const FELT: float = 1.3
## Standing there this long after a warning is the next one.
const LINGER: float = 3.5
## Left alone this long, he starts counting from one again.
const FORGIVES: float = 18.0
const STRIKES: int = 3

const AIM_RANGE: float = 9.0
const AIM_NERVE: float = 0.55
## A shot this close is meant for him.
const GUN_NEAR: float = 14.0
const GUN_BLIND: float = 8.0

const STROLL: float = 1.25
const PACE: float = 2.1
const SEARCH: float = 3.0
## Faster than Howard walks, and slower than he runs.
const CHASE: float = 4.3
## Out of sight and this far off is gone.
const SAFE: float = 13.0
const UNSEEN: float = 4.0
const GIVES_UP: float = 14.0

const SHOVE: float = 6.5
const SHOVE_EVERY: float = 1.6
const STAGGER: float = 2.6
## A brick in the back of the coat is worth about this much of a boot.
const BRICK_SHOVE: float = 3.4
## What falls out of his pocket.
const DROPS: int = 4
## How long he will spend finding out what a noise was, if it was a good one.
const CURIOUS: float = 9.0
## Shoved this hard into something solid, he stays put for longer.
const WALL_SLAM: float = 1.8
## What the vault already had the lookout say. It takes turns with his new lines.
const SETTLED: Dictionary[String, Dictionary] = {"lookout": {
	"mutter": "lookout", "suspicious": "lookout_suspicious", "warn1": "lookout_sight", "lost": "lookout_lost", "dark": "lookout_dark", "hit": "lookout_hit", "down": "lookout_down"}}

## His slot in models/characters/, and the middle of the name of his lines: grunt_<id>_warn1.
@export var character_id: String = "lookout"
## What he is paid to mind. A noise further off than this isn't his problem. In world space.
@export var territory: AABB = AABB(Vector3(-5, -1, -20), Vector3(5, 4, 12.6))
@export var watch_direction: Vector3 = Vector3(0.4, 0, 1)
## Where he walks, there and back, in world space. Empty means he stands at his post.
@export var patrol: PackedVector3Array = PackedVector3Array()

var state: State = State.IDLE
## Times Howard has been in his space, so far.
var strikes: int = 0
var last_seen: Vector3

var _visual: CharacterVisualLoader
var _voice: VoiceBox
var _home: Vector3
var _facing: Vector3
var _interest: Vector3
var _timer: float = 0.0
var _hush: float = 4.0
var _shove_wait: float = 0.0
var _lured: bool = false
var _robbed: bool = false
var _crowded: bool = false
var _crowd_time: float = 0.0
var _forgive: float = 0.0
var _aimed_at: float = 0.0
var _unseen: float = 0.0
var _looked: bool = false
var _look_left: float = 0.0
var _beat: int = 0
var _beat_wait: float = 0.0
var _path: PackedVector3Array = PackedVector3Array()
var _path_to: Vector3 = Vector3.INF
var _repath: float = 0.0
var _stuck: float = 0.0
var _turns: Dictionary[String, int] = {}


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
	_voice = VoiceBox.give(self, character_id)
	_home = global_position
	_facing = watch_direction.normalized()
	add_to_group(&"flashable")
	add_to_group(&"lookouts")
	CaseState.noise_made.connect(_on_noise)
	CaseState.gunfire.connect(_on_gunfire)


func is_angry() -> bool:
	return state in [State.AGGRO, State.HUNTING]


func _physics_process(delta: float) -> void:
	_shove_wait = maxf(0.0, _shove_wait - delta)
	_timer = maxf(0.0, _timer - delta)
	_hush = maxf(0.0, _hush - delta)
	_repath -= delta
	var howard: Howard = _howard()
	if howard == null:
		return
	_let_him_by(howard)
	match state:
		State.DOWN:
			return
		State.DAZZLED:
			linear_velocity = Vector3(0, linear_velocity.y, 0)
			if _timer <= 0.0:
				# The first thing he does with his eyes back is look where it came from.
				_look_for(howard.global_position)
			return
		State.SEATED:
			linear_velocity = Vector3(0, linear_velocity.y, 0)
			if _timer <= 0.0:
				# He was seven years old for half a second, and he'd rather not go into it.
				strikes = STRIKES - 1
				_forgive = FORGIVES
				_become(State.SUSPICIOUS)
				_interest = howard.global_position
				_say("suspicious", false)
			return
		State.STAGGERED:
			if linear_velocity.length() > 1.5 and get_contact_count() > 1:
				_timer = maxf(_timer, STAGGER * WALL_SLAM * 0.5)
			if _timer <= 0.0:
				_lose_patience()
			return
		State.IDLE: _on_post(delta)
		State.SUSPICIOUS: _on_suspicion(delta)
		State.WARNING: _on_warning(howard, delta)
		State.AGGRO: _on_chase(howard, delta)
		State.HUNTING: _on_hunt(howard, delta)
		State.COOLDOWN:
			if _go(_home, PACE, delta) and _timer <= 0.0:
				_become(State.IDLE)
	if state in [State.IDLE, State.SUSPICIOUS, State.WARNING, State.COOLDOWN]:
		_mind_his_space(howard, delta)
		_mind_the_gun(howard, delta)


# ------------------------------------------------------------------- patience
## One, two, and the third time he stops talking. Coming in is one, and so is not leaving.
func _mind_his_space(howard: Howard, delta: float) -> void:
	var away: Vector3 = howard.global_position - global_position
	var near: float = Vector2(away.x, away.z).length()
	var inside: bool = near < (BACK_OFF if _crowded else SPACE) and absf(away.y) < 1.4 and not howard.high.is_aloft() and not howard.is_busy()
	if inside and not _crowded:
		inside = can_see(howard) or (near < FELT and not howard.crouching)
	if not inside:
		_crowded = false
		_forgive -= delta
		if _forgive <= 0.0:
			strikes = 0
		return
	_forgive = FORGIVES
	_crowd_time += delta
	if not _crowded or _crowd_time > LINGER:
		_crowded = true
		_strike()


func _strike() -> void:
	strikes += 1
	_crowd_time = 0.0
	if strikes >= STRIKES:
		_lose_patience()
		return
	_become(State.WARNING)
	_say("warn%d" % strikes)


## A gun held on him, close, long enough to be on purpose. Whether he has seen it coming depends on which way he's looking.
func _mind_the_gun(howard: Howard, delta: float) -> void:
	var chest: Vector3 = global_position + Vector3.UP * 1.25
	var pointed: bool = howard.is_aiming_at(chest, AIM_RANGE) and can_see(howard)
	_aimed_at = _aimed_at + delta if pointed else 0.0
	if _aimed_at > AIM_NERVE:
		_lose_patience()


func _lose_patience() -> void:
	var howard: Howard = _howard()
	strikes = STRIKES
	_forgive = FORGIVES
	_unseen = 0.0
	last_seen = howard.global_position if howard != null else global_position
	_become(State.AGGRO)
	_say("aggro")


# --------------------------------------------------------------- what he does
func _on_post(delta: float) -> void:
	if patrol.is_empty():
		_go(_home, PACE, delta)
	elif _beat_wait > 0.0:
		_beat_wait -= delta
		_stand(delta, watch_direction)
	elif _go(patrol[_beat], STROLL, delta, 0.4):
		_beat = (_beat + 1) % patrol.size()
		_beat_wait = 4.0
	_mutter("mutter", 13.0)


func _on_suspicion(delta: float) -> void:
	if _lured:
		# He goes and looks. A closer look needs him standing over it.
		_go(_interest, PACE, delta, 0.7)
	else:
		_stand(delta, _interest - global_position)
	if _timer <= 0.0:
		_become(State.IDLE)
		_say("lost", false)


func _on_warning(howard: Howard, delta: float) -> void:
	_stand(delta, howard.global_position - global_position)
	if _crowded:
		_timer = 4.0
	elif _timer <= 0.0:
		_become(State.IDLE)


func _on_chase(howard: Howard, delta: float) -> void:
	if can_see(howard):
		_unseen = 0.0
		last_seen = howard.global_position
	else:
		_unseen += delta
		# He knows which way he went, for about a step.
		if _unseen < 0.5:
			last_seen = howard.global_position
		elif _unseen > 0.8:
			_become(State.HUNTING)
			return
	if _shove_wait > SHOVE_EVERY - 0.8:
		_stand(delta, howard.global_position - global_position)
	else:
		_go(last_seen, CHASE, delta, 0.9)
		_try_shove(howard)
	_mutter("aggro", 8.0)


## To the last place he saw him, a look round, and then wherever a man might have got to from there.
func _on_hunt(howard: Howard, delta: float) -> void:
	_unseen += delta
	if can_see(howard):
		_become(State.AGGRO)
		_unseen = 0.0
		last_seen = howard.global_position
		_say("aggro")
		return
	var gone: bool = howard.global_position.distance_to(global_position) > SAFE and _unseen > UNSEEN
	if gone and (_looked or _unseen > GIVES_UP):
		_give_up()
		return
	if _look_left > 0.0:
		_look_left -= delta
		_stand(delta, _facing.rotated(Vector3.UP, 0.9 * signf(sin(_look_left * 2.4))))
		if _look_left <= 0.0:
			var turn: float = randf() * TAU
			_interest = last_seen + Vector3(cos(turn), 0.0, sin(turn)) * randf_range(3.0, 6.5)
	elif _go(_interest, SEARCH, delta, 0.8):
		_looked = true
		_look_left = 2.2
	_mutter("hunt", 6.5)


func _give_up() -> void:
	_become(State.COOLDOWN)
	_timer = 5.0
	# He'll remember the coat for a while.
	strikes = STRIKES - 1
	_forgive = FORGIVES
	_say("lost")


## He's done what he was paid for. Back to standing still.
func stand_down() -> void:
	if state in [State.DOWN, State.STAGGERED, State.DAZZLED, State.SEATED]:
		return
	_become(State.COOLDOWN)
	_timer = 5.0
	strikes = 0
	_crowded = false


func _look_for(at: Vector3) -> void:
	if strikes >= STRIKES:
		last_seen = at
		_become(State.HUNTING)
	else:
		_become(State.SUSPICIOUS)
		_interest = at


# ------------------------------------------------------------- eyes and ears
func can_see(howard: Howard) -> bool:
	# Under a tarp, unless he watched him go in.
	if HideSpot.hides(howard) and (state != State.AGGRO or _unseen > 0.0):
		return false
	var eyes: Vector3 = global_position + Vector3.UP * 1.65
	var to: Vector3 = howard.eye_position() - eyes
	var reach: float = SIGHT_CROUCHED if howard.crouching else SIGHT
	var view: float = HALF_VIEW
	if state == State.AGGRO:
		reach = SIGHT_ANGRY
		view = PI
	elif state == State.HUNTING:
		reach = SIGHT if howard.crouching else SIGHT_ANGRY * 0.7
		view = 1.25
	if to.length() > reach or _facing.angle_to(Vector3(to.x, 0, to.z)) > view:
		return false
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(eyes, howard.eye_position(), 1)
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()


## A decoy has landed. If he can hear it he walks over, even if it's a little way off his patch. A man on the hunt falls for it too.
func go_and_look(at: Vector3, carries: float) -> void:
	if at.distance_to(global_position) > carries:
		return
	if state == State.HUNTING:
		_send_hunting(at)
		return
	if not state in [State.IDLE, State.SUSPICIOUS] or not territory.grow(9.0).has_point(at):
		return
	_interest = at
	_become(State.SUSPICIOUS)
	_lured = true
	_timer = CURIOUS
	_say("suspicious", false)
	CaseState.spectacle.emit(global_position, "lookout")


func _on_noise(at: Vector3, radius: float) -> void:
	if not CaseState.carries(at, global_position, radius):
		return
	if state == State.HUNTING:
		_send_hunting(at)
	elif state == State.IDLE and territory.grow(3.0).has_point(at):
		_interest = at
		_become(State.SUSPICIOUS)
		_say("suspicious", false)


func _on_gunfire(at: Vector3, radius: float, quiet: bool) -> void:
	if not CaseState.carries(at, global_position, radius) or state in [State.DOWN, State.STAGGERED, State.DAZZLED, State.SEATED, State.AGGRO]:
		return
	var off: float = at.distance_to(global_position)
	var howard: Howard = _howard()
	if not quiet and howard != null and (off < GUN_BLIND or (off < GUN_NEAR and can_see(howard))):
		_lose_patience()
	elif state == State.HUNTING:
		_send_hunting(at)
	else:
		_interest = at
		_become(State.SUSPICIOUS)
		_timer = 6.0
		_say("hush" if quiet else "shot")


func _send_hunting(to: Vector3) -> void:
	last_seen = to
	_interest = to
	_looked = false
	_look_left = 0.0


# ------------------------------------------------------- what is done to him
func flash_point() -> Vector3:
	return global_position + Vector3.UP * 1.65


func flashed(seconds: float) -> void:
	if state in [State.DOWN, State.STAGGERED, State.SEATED]:
		return
	_become(State.DAZZLED)
	_timer = seconds
	_say("dark")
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
	_say("hit")
	CaseState.spectacle.emit(global_position, "lookout")


## Off balance, and looking the wrong way.
func take_brick(direction: Vector3) -> void:
	take_kick(Vector3(direction.x, 0.0, direction.z).normalized(), BRICK_SHOVE)


## Sat down, by the collar. Nobody else hears it. Whatever was in his hand is on the floor, once.
func take_hook(seconds: float) -> bool:
	if state in [State.DOWN, State.SEATED]:
		return false
	_become(State.SEATED)
	_timer = seconds
	_voice.hush()
	if not _robbed:
		_robbed = true
		var dropped: Pickup = Pickup.new()
		dropped.kind = Pickup.Kind.SCRIP
		dropped.scrip_value = DROPS
		dropped.loose = true
		get_parent().get_parent().add_child(dropped)
		dropped.global_position = global_position + _facing * 0.55 + Vector3.UP * 0.03
		SoundBank.play_at("coin", dropped.global_position, -14.0, 0.9)
	CaseState.spectacle.emit(global_position, "lookout")
	return true


func take_shot(_version: int, direction: Vector3) -> void:
	if state == State.DOWN:
		return
	_become(State.DOWN)
	apply_central_impulse(direction * mass * 1.2)
	linear_damp = 4.0
	_say("down")


func _become(next: State) -> void:
	state = next
	_lured = false
	_voice.loud = next in [State.AGGRO, State.HUNTING]
	_path_to = Vector3.INF
	match next:
		State.SUSPICIOUS, State.WARNING:
			_timer = 4.0
		State.HUNTING:
			_send_hunting(last_seen)
		State.STAGGERED:
			_visual.set_pose("stagger")
		State.DOWN, State.SEATED:
			_visual.set_pose("down")
		State.DAZZLED:
			_visual.set_pose("flinch")


# --------------------------------------------------------------------- words
## His own lines, and the ones the vault already gave him, turn about. Nobody shouts for Howard's benefit from the far end of town.
func _say(kind: String, over_others: bool = true) -> bool:
	var howard: Howard = _howard()
	if howard == null or howard.global_position.distance_to(global_position) > VoiceBox.REACH:
		return false
	var loops: Array[String] = []
	for loop: String in [SETTLED.get(character_id, {}).get(kind, ""), "grunt_%s_%s" % [character_id, kind]]:
		if not loop.is_empty() and LoreDB.has_loop(loop):
			loops.append(loop)
	if loops.is_empty():
		return false
	var turn: int = _turns.get(kind, 0)
	if over_others:
		CaseState.say(loops[turn % loops.size()])
	elif not CaseState.say_if_quiet(loops[turn % loops.size()]):
		return false
	_turns[kind] = turn + 1
	_hush = 5.0
	return true


## Things he says to himself, with room round them.
func _mutter(kind: String, every: float) -> void:
	if _hush <= 0.0:
		_hush = every * randf_range(0.85, 1.35) if _say(kind, false) else 1.5


# ---------------------------------------------------------------------- feet
## Walks there, round whatever is in the way. True once he is as close as he can get.
func _go(target: Vector3, pace: float, delta: float, stop_at: float = 0.25) -> bool:
	var left: Vector3 = Vector3(target.x - global_position.x, 0.0, target.z - global_position.z)
	if left.length() <= stop_at:
		_stand(delta, watch_direction if state in [State.IDLE, State.COOLDOWN] else left)
		return true
	if _repath <= 0.0 or _path_to.distance_to(target) > 0.7:
		_repath = 0.4
		_path_to = target
		_path = StreetNav.way(self, target)
	var step: Vector3 = Vector3.ZERO
	while not _path.is_empty():
		step = Vector3(_path[0].x - global_position.x, 0.0, _path[0].z - global_position.z)
		if step.length() > 0.3:
			break
		_path.remove_at(0)
	if _path.is_empty():
		_stand(delta, left)
		return true
	_move(step.normalized() * pace, delta)
	_visual.set_pose("run" if pace > PACE else "walk")
	_turn(step, delta)
	return false


func _stand(delta: float, toward: Vector3) -> void:
	_move(Vector3.ZERO, delta)
	_visual.set_pose("tense" if is_angry() or (state == State.WARNING and strikes >= STRIKES - 1) else "idle")
	_turn(toward, delta)


func _move(pace: Vector3, delta: float) -> void:
	var push: float = 14.0 * delta
	linear_velocity = Vector3(move_toward(linear_velocity.x, pace.x, push), linear_velocity.y, move_toward(linear_velocity.z, pace.z, push))
	# A curb is a step and not a wall.
	var held: bool = pace.length() > 0.5 and Vector2(linear_velocity.x, linear_velocity.z).length() < pace.length() * 0.35
	_stuck = _stuck + delta if held else 0.0
	if _stuck > 0.15 and absf(linear_velocity.y) < 0.2:
		_stuck = -0.4
		linear_velocity.y = 2.3


func _turn(toward: Vector3, delta: float) -> void:
	var level: Vector3 = Vector3(toward.x, 0.0, toward.z)
	if level.length() > 0.05:
		# Through the side and not through the top of his head, when it's right behind him.
		var by: float = _facing.signed_angle_to(level, Vector3.UP) * (1.0 - exp(-(9.0 if is_angry() else 4.0) * delta))
		_facing = _facing.rotated(Vector3.UP, by).normalized()
	_visual.face(global_position + _facing, delta)


func _try_shove(howard: Howard) -> void:
	if _shove_wait > 0.0 or howard.is_busy() or howard.high.is_aloft() or howard.global_position.distance_to(global_position) > 1.3:
		return
	_shove_wait = SHOVE_EVERY
	var away: Vector3 = howard.global_position - global_position
	away.y = 0.0
	howard.take_shove(away.normalized() * SHOVE + Vector3.UP * 1.6)
	# With his arms out he can be ducked under. Nobody gets held in a corner.
	add_collision_exception_with(howard)
	howard.add_collision_exception_with(self)
	SoundBank.play_at("land", howard.global_position + Vector3.UP, -2.0)


## Solid again once there's daylight between them.
func _let_him_by(howard: Howard) -> void:
	if _shove_wait <= 0.0 and howard.get_collision_exceptions().has(self) and howard.global_position.distance_to(global_position) > 0.75:
		remove_collision_exception_with(howard)
		howard.remove_collision_exception_with(self)


func _howard() -> Howard:
	return get_tree().get_first_node_in_group(&"howard") as Howard
