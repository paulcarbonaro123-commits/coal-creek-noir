class_name StreetGoon
extends RigidBody3D
## Somebody paid to stand still. Step into his space and he says so, twice. The third time, or a gun pointed at him, and he comes after Howard: round corners, to
## wherever he last saw him, until he has lost sight of him and there is real distance between them. Then he goes home and grumbles.
## A real Jolt body: a boot moves him because it is an impulse, and a wall stops him because it is a wall.
## Tunn's men come in tiers, TIERS below. A spotter's whistle brings every bigger man who can hear it. A man with a `parley` says his piece before anything starts, and it's worth
## hearing: shoot him in the middle of it and Howard never finds out what's wrong with him.

enum State { IDLE, SUSPICIOUS, WARNING, AGGRO, HUNTING, COOLDOWN, STAGGERED, DAZZLED, SEATED, DOWN, PARLEY }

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

## By tier: what it takes to put him down, how fast he comes, what a blow costs Howard, how long between them, how much of a plain round and of a V2 gets through, and
## whether a hook turns him. 0 is hired help from out of town, with no jacket.
const TIERS: Array[Dictionary] = [
	{"hp": 2.0, "chase": 4.3, "hurts": 33.4, "every": 1.6, "plain": 1.0, "heavy": 1.0, "hook": true},
	{"hp": 2.0, "chase": 4.5, "hurts": 33.4, "every": 1.5, "plain": 1.0, "heavy": 1.0, "hook": true},
	{"hp": 5.0, "chase": 4.6, "hurts": 40.0, "every": 1.6, "plain": 1.0, "heavy": 1.0, "hook": true},
	{"hp": 10.0, "chase": 3.7, "hurts": 50.0, "every": 1.9, "plain": 0.3, "heavy": 0.85, "hook": false},
	{"hp": 20.0, "chase": 4.0, "hurts": 38.0, "every": 1.5, "plain": 0.35, "heavy": 0.9, "hook": false},
]
## What each barrel is worth before any of that: the .357 as issued, the V2, and the V3.
const ROUNDS: Dictionary[int, float] = {1: 1.0, 2: 2.5, 3: 2.2}
const HEAD: float = 2.0
## A V3 nobody saw coming.
const WHISPER: float = 3.0
const DAZED: float = 2.0
const BOOT: float = 0.8
const SOLE: float = 1.0
const BRICK: float = 0.6
## A bad knee, for anybody who heard him out.
const KNEE: float = 3.0
## How deep the noise he makes is, and how far he goes back on his heels.
const CHEST: Array[float] = [1.0, 1.1, 0.92, 0.76, 0.86]
const ROCKS: float = 0.2
const WHISTLE_CARRIES: float = 26.0
const WHISTLE_AGAIN: float = 14.0
const PARLEY_FROM: float = 7.5
const SHOVE: float = 6.5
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

## 0 to 4: see TIERS.
@export_range(0, 4) var tier: int = 0
## What he says before anything starts: a set of lines in LoreDB. "" for a man with nothing to say.
@export var parley: String = ""
## What Howard notices about him if he lets him finish: another set. It counts for something.
@export var tell: String = ""
## A step of the case (CaseState.marks) that has to be done before he's here, and one that sends him home for good.
@export var comes_after: String = ""
@export var gone_after: String = ""

var state: State = State.IDLE
var hp: float = 1.0
var here: bool = true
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
var _whistle: float = 0.0
var _said_his_piece: bool = false
var _flinch: float = 0.0
var _weapon: Node3D
var bar: EnemyBar = null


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
	_voice.face = _visual
	_home = global_position
	_facing = watch_direction.normalized()
	hp = most_hp()
	_weapon = Node3D.new()
	_visual.add_child(_weapon)
	_weapon.position = Vector3(0.3, 0.86, 0.14)
	if tier > 0:
		PropLoader.spawn(["", "blackjack", "bat", "wrench", "bottle_green"][tier], _weapon, [Callable(), GearModels.blackjack, GearModels.bat, GearModels.wrench, GearModels.bottle_green][tier])
	if tier < 4:
		bar = EnemyBar.over(self)
	if not comes_after.is_empty() or not gone_after.is_empty():
		CaseState.marked.connect(func(_id: String) -> void: _turn_up())
		_turn_up()
	add_to_group(&"flashable")
	add_to_group(&"lookouts")
	CaseState.noise_made.connect(_on_noise)
	CaseState.gunfire.connect(_on_gunfire)


## Only here while the case says so. Until then there's nobody to see, hear or walk into.
func _turn_up() -> void:
	here = (comes_after.is_empty() or CaseState.marks.has(comes_after)) and (gone_after.is_empty() or not CaseState.marks.has(gone_after) or state == State.DOWN)
	visible = here
	freeze = not here
	collision_layer = 4 if here else 0
	set_physics_process(here)


func most_hp() -> float:
	return float(TIERS[tier]["hp"])


## Whether a plain round is mostly wasted on him.
func is_armored() -> bool:
	return float(TIERS[tier]["plain"]) < 0.5


func _chases_at() -> float:
	return float(TIERS[tier]["chase"])


func _hits_every() -> float:
	return float(TIERS[tier]["every"])


func is_angry() -> bool:
	return state in [State.AGGRO, State.HUNTING]


func _physics_process(delta: float) -> void:
	_shove_wait = maxf(0.0, _shove_wait - delta)
	_timer = maxf(0.0, _timer - delta)
	_hush = maxf(0.0, _hush - delta)
	_repath -= delta
	_whistle = maxf(0.0, _whistle - delta)
	_flinch = maxf(0.0, _flinch - delta)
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
		State.PARLEY:
			_on_parley(howard, delta)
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


# --------------------------------------------------------------------- parley
## Howard has walked in on him, and he has something to say first.
func _wants_a_word(howard: Howard) -> bool:
	return not parley.is_empty() and not _said_his_piece and state in [State.IDLE, State.SUSPICIOUS, State.WARNING] and not howard.is_busy() \
			and howard.global_position.distance_to(global_position) < PARLEY_FROM and _line_of_sight(howard)


func _open_parley() -> void:
	_become(State.PARLEY)
	_said_his_piece = true
	var words: Array[Dictionary] = LoreDB.all_lines(parley)
	_timer = 1.0
	for line: Dictionary in words:
		_timer += VoiceBank.seconds(line["who"], line["text"])
	CaseState.say_all(parley)


func _on_parley(howard: Howard, delta: float) -> void:
	_stand(delta, howard.global_position - global_position)
	if _timer <= 0.0:
		# He has been heard out. Howard was looking the whole time.
		if not tell.is_empty():
			CaseState.mark("tell_" + character_id)
			CaseState.say(tell)
		_lose_patience(false)


## In the middle of a sentence.
func _cut_off() -> void:
	_timer = 0.0
	CaseState.shoot_first()
	if LoreDB.has_loop(character_id + "_shot_first"):
		CaseState.lines_queued.emit([] as Array[Dictionary])
		CaseState.say(character_id + "_shot_first")


func _line_of_sight(howard: Howard) -> bool:
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 1.65, howard.eye_position(), 1)).is_empty()


# ------------------------------------------------------------------- patience
## One, two, and the third time he stops talking. Coming in is one, and so is not leaving.
func _mind_his_space(howard: Howard, delta: float) -> void:
	if _wants_a_word(howard):
		_open_parley()
		return
	if tier == 4 and _said_his_piece and state != State.COOLDOWN and howard.global_position.distance_to(global_position) < PARLEY_FROM and can_see(howard):
		# They have been introduced.
		_lose_patience()
		return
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


func _lose_patience(out_loud: bool = true) -> void:
	if state == State.PARLEY and _timer > 0.0:
		_cut_off()
		out_loud = false
	var howard: Howard = _howard()
	strikes = STRIKES
	_forgive = FORGIVES
	_unseen = 0.0
	last_seen = howard.global_position if howard != null else global_position
	_become(State.AGGRO)
	if out_loud:
		_say("aggro")
	if tier == 1 and _whistle <= 0.0:
		blow_whistle()


## Two notes on a brass whistle, and everybody bigger comes to see.
func blow_whistle() -> void:
	_whistle = WHISTLE_AGAIN
	SoundBank.play_at("whistle", global_position + Vector3.UP * 1.6, 4.0)
	for node: Node in get_tree().get_nodes_in_group(&"lookouts"):
		var man: StreetGoon = node as StreetGoon
		if man != self and man.tier >= 2 and man.here and man.global_position.distance_to(global_position) < WHISTLE_CARRIES:
			man.answer_whistle(last_seen)


func answer_whistle(at: Vector3) -> void:
	if not state in [State.IDLE, State.SUSPICIOUS, State.WARNING, State.COOLDOWN] or (not parley.is_empty() and not _said_his_piece):
		return
	strikes = STRIKES
	_forgive = FORGIVES
	_unseen = 0.0
	last_seen = at
	_become(State.HUNTING)
	_say("aggro", false)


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
	if _shove_wait > _hits_every() - 0.7 or _flinch > 0.0:
		_stand(delta, howard.global_position - global_position)
	else:
		_go(last_seen, _chases_at(), delta, 0.9)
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
	hp = most_hp() if state != State.DOWN else hp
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
	if not here:
		return false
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
	if not here or at.distance_to(global_position) > carries:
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
	if not here or not CaseState.carries(at, global_position, radius):
		return
	if state == State.HUNTING:
		_send_hunting(at)
	elif state == State.IDLE and territory.grow(3.0).has_point(at):
		_interest = at
		_become(State.SUSPICIOUS)
		_say("suspicious", false)


func _on_gunfire(at: Vector3, radius: float, quiet: bool) -> void:
	if state == State.PARLEY and not quiet and CaseState.carries(at, global_position, radius):
		_lose_patience()
		return
	if not here or not CaseState.carries(at, global_position, radius) or state in [State.DOWN, State.STAGGERED, State.DAZZLED, State.SEATED, State.AGGRO]:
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
	if state == State.DOWN or not here:
		return
	if state == State.PARLEY:
		_cut_off()
	var harm: float = BRICK if shove <= BRICK_SHOVE else BOOT + (SOLE if CaseState.has_mod("breaching_sole") else 0.0)
	SoundBank.play_at("thunk" if harm <= BRICK else "punch", global_position + Vector3.UP, 2.0, randf_range(0.94, 1.05))
	SoundBank.play_at("land", global_position + Vector3.UP, -3.0)
	HitPuff.at(get_parent(), global_position + Vector3.UP * 1.1, direction, false)
	# He's six and a half feet of barrels. It takes a good boot.
	if tier > 0 and _take(harm * (KNEE if CaseState.marks.has("tell_" + character_id) and tier == 4 else 1.0), direction, "out"):
		return
	_become(State.STAGGERED)
	_timer = STAGGER
	sleeping = false
	linear_velocity = Vector3.ZERO
	apply_central_impulse((direction + Vector3.UP * 0.25) * shove * mass)
	_groan("winded" if harm > BRICK else "sigh")
	_say("hit")
	CaseState.spectacle.emit(global_position, "lookout")


## Off balance, and looking the wrong way.
func take_brick(direction: Vector3) -> void:
	take_kick(Vector3(direction.x, 0.0, direction.z).normalized(), BRICK_SHOVE)


## Sat down, by the collar. Nobody else hears it. Whatever was in his hand is on the floor, once.
func take_hook(seconds: float) -> bool:
	if state in [State.DOWN, State.SEATED, State.PARLEY] or not here or not (bool(TIERS[tier]["hook"]) or CaseState.has_mod("hook_cuff") and tier == 3):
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


func take_shot(version: int, direction: Vector3, where: Vector3 = Vector3.INF) -> void:
	if state == State.DOWN or not here:
		return
	if state == State.PARLEY:
		_cut_off()
	var harm: float = ROUNDS[version] * float(TIERS[tier]["plain" if version < 2 and not CaseState.has_mod("lock_slug") else "heavy"])
	if where != Vector3.INF and where.y - global_position.y > 1.5:
		harm *= HEAD
	if version >= 3 and state in [State.IDLE, State.SUSPICIOUS, State.COOLDOWN]:
		harm *= WHISPER
	if state == State.DAZZLED:
		harm *= DAZED
	var struck: Vector3 = where if where != Vector3.INF else global_position + Vector3.UP * 1.2
	HitPuff.at(get_parent(), struck, direction, tier >= 3 and harm < 1.0)
	if _take(harm, direction):
		return
	_groan("hurt" if harm >= 1.0 else "sigh")
	_rock_back(direction)
	# Still standing. He leans on it, and then he comes.
	if harm >= 1.0:
		_flinch = 0.45
		SoundBank.play_at("land", global_position + Vector3.UP, -2.0, 1.2)
	else:
		_flinch = 0.2
		SoundBank.play_at("step_dirt", global_position + Vector3.UP, -2.0, 0.6)
	if state != State.DAZZLED and state != State.STAGGERED:
		var was_angry: bool = is_angry()
		_lose_patience(not was_angry and state != State.PARLEY)
		if tier >= 3 and harm < 1.0:
			_say("shot", false)


## Some of it out of him. True if that was the last of it, and then `last` is which of the GROANS he goes with: "down" for lead, "out" for a boot or a brick.
func _take(harm: float, direction: Vector3, last: String = "down") -> bool:
	hp -= harm
	if hp > 0.0:
		return false
	_become(State.DOWN)
	apply_central_impulse(direction * mass * 1.2)
	linear_damp = 4.0
	_groan(last)
	_say("down")
	# And then the street gets him.
	create_tween().tween_callback(func() -> void: SoundBank.play_at("land", global_position + Vector3.UP * 0.2, 0.0, 0.7)).set_delay(0.45)
	return true


## Out of him before any words are.
func _groan(kind: String) -> void:
	_voice.hush()
	_voice.winded = 0.9 if kind in ["down", "out"] else 0.4
	_voice.groan((SoundBank.GROANS[kind] as Array).pick_random(), CHEST[tier])


## Onto his heels and forward again. On a model the clip does the rest.
func _rock_back(direction: Vector3) -> void:
	var away: Vector3 = global_basis.inverse() * Vector3(direction.x, 0.0, direction.z).normalized() * ROCKS
	_visual.set_pose("stagger")
	var tween: Tween = create_tween().set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(_visual, "position", away, 0.09).set_ease(Tween.EASE_OUT)
	tween.tween_property(_visual, "position", Vector3.ZERO, 0.36).set_ease(Tween.EASE_IN_OUT)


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
	_visual.set_pose("stagger" if _flinch > 0.0 else "tense" if is_angry() or (state == State.WARNING and strikes >= STRIKES - 1) else "idle")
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
	_shove_wait = _hits_every()
	_swing()
	var away: Vector3 = howard.global_position - global_position
	away.y = 0.0
	howard.take_shove(away.normalized() * SHOVE + Vector3.UP * 1.6, float(TIERS[tier]["hurts"]))
	# With his arms out he can be ducked under. Nobody gets held in a corner.
	add_collision_exception_with(howard)
	howard.add_collision_exception_with(self)
	SoundBank.play_at("punch", howard.global_position + Vector3.UP, 0.0, randf_range(0.9, 1.1))


## Whatever he's holding, round and back.
func _swing() -> void:
	var tween: Tween = create_tween().set_trans(Tween.TRANS_QUAD)
	tween.tween_property(_weapon, "rotation:x", -1.5, 0.08).set_ease(Tween.EASE_OUT)
	tween.tween_property(_weapon, "rotation:x", 1.1, 0.12).set_ease(Tween.EASE_IN)
	tween.tween_property(_weapon, "rotation:x", 0.0, 0.35)


## Solid again once there's daylight between them.
func _let_him_by(howard: Howard) -> void:
	if _shove_wait <= 0.0 and howard.get_collision_exceptions().has(self) and howard.global_position.distance_to(global_position) > 0.75:
		remove_collision_exception_with(howard)
		howard.remove_collision_exception_with(self)


func _howard() -> Howard:
	return get_tree().get_first_node_in_group(&"howard") as Howard
