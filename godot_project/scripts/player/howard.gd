class_name Howard
extends CharacterBody3D
## Howard Roarke, fifty-one, in a good coat. He has weight: no double jump, no dash. He speeds up fast, stops faster, and dips when he lands.

signal reach_changed(in_reach: bool)
## 0 to 1 while his hands close on a pipe. -1 when there's nothing to hold.
signal grip_changed(amount: float, label: String)

const WALK: float = 3.1
const RUN: float = 5.0
const CROUCH: float = 1.55
const ACCELERATION: float = 13.0
const FRICTION: float = 9.0
const STOP_SPEED: float = 2.4
const AIR_ACCELERATION: float = 2.2
const GRAVITY: float = 24.0
const JUMP: float = 6.4
const COYOTE: float = 0.1
const STEP: float = 0.35
const RADIUS: float = 0.3
const TALL: float = 1.85
const LOW: float = 1.15
const EYE_BELOW_CROWN: float = 0.12
const REACH: float = 2.2
const GRIP_TIME: float = 0.18
const CLIMB_SPEED: float = 1.75
const SLIDE_SPEED: float = 3.4
const KICK_REACH: float = 2.3
const KICK_STRIKE: float = 0.17
const KICK_COOLDOWN: float = 0.95
const KICK_SHOVE: float = 7.5
const FIRE_DELAY: float = 0.5
const ROUNDS: int = 6
## The revolver by version: how far a shot carries, how loud and how high it sounds, and the kick of it. V3 is the one nobody across the street looks up for.
const SHOTS: Dictionary[int, Array] = {1: [50.0, 6.0, 1.0, 0.07], 2: [60.0, 6.0, 0.85, 0.1], 3: [13.0, -10.0, 1.35, 0.06]}
const FLASH_REACH: float = 15.0
const FLASH_COOLDOWN: float = 2.6
const LIGHTS_OUT: float = 14.0
const DAZZLE: float = 6.0

## What a boot sounds like, and how far it carries at a walk.
const SURFACES: Dictionary[String, Array] = {
	"asphalt": ["step_asphalt", 6.0], "concrete": ["step_concrete", 6.5], "dirt": ["step_dirt", 4.5], "snow": ["step_snow", 7.0],
	"tile": ["step_tile", 7.5], "metal": ["step_metal", 11.0], "wood": ["step_wood", 6.0],
}

var crouching: bool = false
var climbing: Climbable = null
var rounds: int = ROUNDS

var _busy: int = 0
var _head: Node3D
var _camera: Camera3D
var _shape: CylinderShape3D
var _collider: CollisionShape3D
var _ray: RayCast3D
var _lamp: SpotLight3D
var _feet: AudioStreamPlayer3D
var _hand: Node3D
var _held: Node3D
var _boot: Node3D
var _drawn: bool = false

var _pitch: float = 0.0
var _height: float = TALL
var _view_lag: float = 0.0
var _dip: float = 0.0
var _dip_speed: float = 0.0
var _bob: float = 0.0
var _stride: float = 0.0
var _since_floor: float = 0.0
var _fall_speed: float = 0.0
var _grip: float = 0.0
var _climbed: float = 0.0
var _latched: bool = false
var _kick_wait: float = 0.0
var _fire_wait: float = 0.0
var _recoil: float = 0.0
var _was_in_reach: bool = false
var _flash_wait: float = 0.0
var _reloading: bool = false


func _ready() -> void:
	add_to_group(&"howard")
	collision_layer = 2
	collision_mask = 1 | 4
	floor_snap_length = 0.4
	floor_max_angle = deg_to_rad(48.0)
	# Flat-bottomed, so a curb is a step and not a slope.
	_shape = CylinderShape3D.new()
	_shape.radius = RADIUS
	_shape.height = TALL
	_collider = CollisionShape3D.new()
	_collider.shape = _shape
	_collider.position.y = TALL * 0.5
	add_child(_collider)

	_head = Node3D.new()
	_head.position.y = TALL - EYE_BELOW_CROWN
	add_child(_head)
	_camera = Camera3D.new()
	_camera.fov = 72.0
	_camera.near = 0.04
	_camera.far = 160.0
	_head.add_child(_camera)
	_camera.make_current()

	_ray = RayCast3D.new()
	_ray.target_position = Vector3(0, 0, -REACH)
	_ray.collide_with_areas = true
	_ray.collision_mask = 1 | 4 | Interactable.LAYER
	_ray.add_exception(self)
	_camera.add_child(_ray)

	_lamp = SpotLight3D.new()
	_lamp.position = Vector3(0.22, -0.2, 0.0)
	_lamp.visible = true
	_lamp.light_energy = 0.0
	_lamp.light_volumetric_fog_energy = 0.7
	_lamp.add_to_group(GraphicsSettings.EXTRA_LAMPS)
	_camera.add_child(_lamp)
	_fit_lamp()

	_feet = SoundBank.make_speaker("step_asphalt", -9.0, 18.0)
	_feet.max_polyphony = 3
	add_child(_feet)

	_hand = Node3D.new()
	_hand.position = Vector3(0.17, -0.17, -0.38)
	_camera.add_child(_hand)
	_hold_revolver()
	_boot = Node3D.new()
	_boot.visible = false
	_camera.add_child(_boot)
	PropLoader.spawn("howard_boot", _boot, StandIns.howard_boot, Transform3D(Basis(Vector3.RIGHT, 1.15), Vector3.ZERO))
	CaseState.gear_evolved.connect(_on_gear_evolved)


func _unhandled_input(event: InputEvent) -> void:
	if is_busy():
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var move: Vector2 = (event as InputEventMouseMotion).relative * 0.0022 * GraphicsSettings.sensitivity
		rotation.y -= move.x
		_pitch = clampf(_pitch - move.y * (-1.0 if GraphicsSettings.invert_y else 1.0), -1.5, 1.5)
	elif event.is_action_pressed("interact"):
		var thing: Interactable = in_reach()
		if thing != null and climbing == null:
			_latched = true
			thing.use(self)
	elif event.is_action_pressed("crouch_toggle"):
		_set_crouch(not crouching)
	elif event.is_action_pressed("lamp"):
		_lamp.light_energy = 0.0 if _lamp.light_energy > 0.0 else _lamp_power()
		SoundBank.play_at("dry_fire", eye_position(), -18.0, 1.3)
	elif event.is_action_pressed("arc_flash"):
		arc_flash()
	elif event.is_action_pressed("kick"):
		kick()
	elif event.is_action_pressed("draw_revolver"):
		_drawn = not _drawn
		_hand.visible = _drawn
	elif event.is_action_pressed("fire"):
		fire()
	elif event.is_action_pressed("reload"):
		_reload()


# ---------------------------------------------------------------- who has him
## Cards, maps and cutscenes hold him still. Each hold needs its own release.
func hold(still: bool) -> void:
	_busy = maxi(0, _busy + (1 if still else -1))
	if is_busy():
		velocity.x = 0.0
		velocity.z = 0.0
		_hand.visible = false
		_set_in_reach(false)
		grip_changed.emit(-1.0, "")
	else:
		_hand.visible = _drawn


func is_busy() -> bool:
	return _busy > 0


func eye_position() -> Vector3:
	return _camera.global_position


func look_direction() -> Vector3:
	return -_camera.global_basis.z


func camera() -> Camera3D:
	return _camera


func look_at_point(target: Vector3) -> void:
	var to: Vector3 = target - (global_position + Vector3.UP * _head.position.y)
	rotation.y = atan2(-to.x, -to.z)
	_pitch = clampf(atan2(to.y, Vector2(to.x, to.z).length()), -1.5, 1.5)
	_head.rotation.x = _pitch


func in_reach() -> Interactable:
	_ray.force_raycast_update()
	var hit: Interactable = _ray.get_collider() as Interactable
	return hit if hit != null and hit.enabled else null


func surface_below() -> String:
	var from: Vector3 = global_position + Vector3.UP * 0.25
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 0.7, 1)
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return "asphalt"
	return str((hit["collider"] as Object).get_meta(&"surface", "asphalt"))


# ---------------------------------------------------------------- every frame
func _process(delta: float) -> void:
	_kick_wait = maxf(0.0, _kick_wait - delta)
	_fire_wait = maxf(0.0, _fire_wait - delta)
	_flash_wait = maxf(0.0, _flash_wait - delta)
	_height = lerpf(_height, LOW if crouching else TALL, 1.0 - exp(-12.0 * delta))
	_view_lag = lerpf(_view_lag, 0.0, 1.0 - exp(-14.0 * delta))
	for i: int in 2:
		_dip_speed += (-190.0 * _dip - 24.0 * _dip_speed) * delta * 0.5
		_dip += _dip_speed * delta * 0.5
	_dip = clampf(_dip, -0.35, 0.1)
	_recoil = lerpf(_recoil, 0.0, 1.0 - exp(-9.0 * delta))
	var pace: float = clampf(Vector2(velocity.x, velocity.z).length() / RUN, 0.0, 1.0) if is_on_floor() else 0.0
	var sway: Vector2 = Vector2(cos(_bob * 0.5) * 0.014, -absf(sin(_bob * 0.5)) * 0.032) * pace
	_head.position.y = _height - EYE_BELOW_CROWN + _view_lag + _dip
	_head.rotation.x = _pitch + _dip * 0.18
	_camera.position = Vector3(sway.x, sway.y, 0.0)
	_camera.rotation.x = _recoil
	_camera.rotation.z = -sway.x * 0.25
	_hand.position = Vector3(0.17 + sway.x * 0.7, -0.17 + sway.y * 0.5 + _dip * 0.3, -0.38 + _recoil * 0.6)
	_hand.rotation.x = _recoil * 2.2 - (0.7 if _reloading else 0.0)
	if not is_busy():
		_set_in_reach(in_reach() != null)


func _physics_process(delta: float) -> void:
	if climbing != null:
		_climb(delta)
		return
	var wish: Vector2 = Vector2.ZERO if is_busy() else Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	if Input.is_action_just_released("crouch_hold") and crouching:
		_set_crouch(false)
	elif Input.is_action_just_pressed("crouch_hold") and not is_busy():
		_set_crouch(true)
	var direction: Vector3 = (global_basis * Vector3(wish.x, 0.0, wish.y))
	direction.y = 0.0
	var top_speed: float = CROUCH if crouching else (RUN if Input.is_action_pressed("run") and wish.y < 0.1 else WALK)
	var grounded: bool = is_on_floor()
	_since_floor = 0.0 if grounded else _since_floor + delta
	_steer(direction.limit_length(1.0), top_speed, grounded, delta)

	if not grounded:
		velocity.y -= GRAVITY * delta
	if not is_busy() and Input.is_action_just_pressed("jump") and _since_floor < COYOTE and not crouching:
		velocity.y = JUMP
		_since_floor = COYOTE
	_fall_speed = -velocity.y

	var before: float = global_position.y
	if grounded and velocity.y <= 0.0:
		_step_up(delta)
	move_and_slide()
	# Going up or down a step, the body jumps and the eyes don't.
	if grounded and is_on_floor():
		_view_lag = clampf(_view_lag + before - global_position.y, -0.45, 0.45)
	if not grounded and is_on_floor():
		_land(_fall_speed)
	_footsteps(delta)
	_look_for_a_grip(delta)


## Friction first, then a push along the wish: the old Valve pair, so stopping is a decision and starting has weight.
func _steer(wish: Vector3, top_speed: float, grounded: bool, delta: float) -> void:
	var flat: Vector3 = Vector3(velocity.x, 0.0, velocity.z)
	if grounded:
		var speed: float = flat.length()
		if speed > 0.001:
			var drop: float = (maxf(speed, STOP_SPEED) if wish.is_zero_approx() else speed) * FRICTION * delta
			flat *= maxf(0.0, speed - drop) / speed
	if not wish.is_zero_approx():
		var along: Vector3 = wish.normalized()
		var limit: float = top_speed * wish.length()
		var push: float = minf(limit - flat.dot(along), (ACCELERATION if grounded else AIR_ACCELERATION) * top_speed * delta)
		if push > 0.0:
			flat += along * push
	velocity.x = flat.x
	velocity.z = flat.z


## Curbs and stairs: if the way is blocked at the feet and clear one step up, stand on the step.
func _step_up(delta: float) -> void:
	var move: Vector3 = Vector3(velocity.x, 0.0, velocity.z) * delta
	if move.length_squared() < 0.000001 or not test_move(global_transform, move):
		return
	var rise: Vector3 = Vector3.UP * STEP
	if test_move(global_transform, rise):
		return
	var ahead: Vector3 = move.normalized() * maxf(move.length(), 0.08)
	var raised: Transform3D = global_transform.translated(rise)
	if test_move(raised, ahead):
		return
	var landing: KinematicCollision3D = KinematicCollision3D.new()
	if not test_move(raised.translated(ahead), -rise, landing):
		return
	if landing.get_normal().angle_to(Vector3.UP) > floor_max_angle:
		return
	var gained: float = STEP - landing.get_travel().length()
	if gained > 0.01:
		global_position.y += gained + 0.005


func _land(speed: float) -> void:
	if speed < 2.5:
		return
	_dip_speed = -minf(2.4, speed * 0.22)
	SoundBank.play_at("land", global_position, -10.0 + minf(speed, 9.0))
	CaseState.make_noise(global_position, minf(16.0, speed * 1.6))


func _footsteps(delta: float) -> void:
	var speed: float = Vector2(velocity.x, velocity.z).length()
	if not is_on_floor() or speed < 0.4:
		_stride = minf(_stride, 0.35)
		return
	var length: float = 0.62 if crouching else lerpf(0.78, 1.15, clampf((speed - WALK) / (RUN - WALK), 0.0, 1.0))
	_stride += speed * delta
	_bob += speed * delta / length * TAU
	if _stride < length:
		return
	_stride = 0.0
	var surface: Array = SURFACES.get(surface_below(), SURFACES["asphalt"])
	var weight: float = 0.35 if crouching else clampf(speed / WALK, 0.6, 1.7)
	_feet.stream = SoundBank.stream(surface[0])
	_feet.volume_db = -12.0 + linear_to_db(weight)
	_feet.pitch_scale = randf_range(0.92, 1.08)
	_feet.play()
	CaseState.make_noise(global_position, float(surface[1]) * weight * (0.45 if crouching else 1.0))


func _set_crouch(down: bool) -> void:
	if down == crouching:
		return
	if not down and test_move(global_transform, Vector3.UP * (TALL - LOW)):
		return
	crouching = down
	_shape.height = LOW if down else TALL
	_collider.position.y = _shape.height * 0.5


func _set_in_reach(now: bool) -> void:
	if now != _was_in_reach:
		_was_in_reach = now
		reach_changed.emit(now)


# ------------------------------------------------------------------- climbing
func _look_for_a_grip(delta: float) -> void:
	if not Input.is_action_pressed("interact"):
		_latched = false
	if is_busy():
		return
	var near: Climbable = null
	var end: String = ""
	for node: Node in get_tree().get_nodes_in_group(&"climbable"):
		end = (node as Climbable).end_near(global_position)
		if not end.is_empty():
			near = node as Climbable
			break
	if near == null or _was_in_reach:
		if _grip >= 0.0:
			_grip = -1.0
			grip_changed.emit(-1.0, "")
		return
	_grip = maxf(_grip, 0.0)
	var holding: bool = Input.is_action_pressed("interact") and not _latched
	if near.needs_gloves and not CaseState.gloves:
		if holding:
			_latched = true
			CaseState.say("pipe_cold")
		return
	_grip = minf(1.0, _grip + delta / GRIP_TIME) if holding else 0.0
	grip_changed.emit(_grip, "Hold [E] %s" % ("Climb Ladder" if near.ladder else "Climb Pipe") if end == "bottom" else "Hold [E] Climb Down")
	if _grip >= 1.0:
		start_climb(near, end)


func start_climb(on: Climbable, from: String) -> void:
	climbing = on
	velocity = Vector3.ZERO
	_set_crouch(false)
	_climbed = 0.0 if from == "bottom" else on.height - 0.3
	# From above, the same press must not send him straight back up.
	_latched = from == "top"
	_stride = 0.0
	grip_changed.emit(-1.0, "")


func _climb(delta: float) -> void:
	if not Input.is_action_pressed("interact"):
		_latched = false
	var up: bool = Input.is_action_pressed("interact") and not _latched and not is_busy()
	var before: float = _climbed
	if up:
		# Pull, reach, pull.
		_climbed += CLIMB_SPEED * (0.55 + 0.9 * absf(sin(_climbed * TAU))) * delta
	elif _latched and Input.is_action_pressed("interact") or not is_busy():
		_climbed -= SLIDE_SPEED * delta
	_stride += absf(_climbed - before)
	if _stride > 0.5 and up:
		_stride = 0.0
		SoundBank.play_at("step_metal", global_position + Vector3.UP * 1.6, -14.0, randf_range(0.7, 0.85))
		CaseState.make_noise(global_position, 4.0)
	var hang: Vector3 = climbing.point(clampf(_climbed, 0.0, climbing.height))
	global_position = global_position.lerp(hang, 1.0 - exp(-14.0 * delta))
	if Input.is_action_just_pressed("jump") and not is_busy():
		_let_go()
	elif _climbed >= climbing.height:
		var step_off: Vector3 = climbing.top()
		climbing = null
		_latched = true
		var tween: Tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
		_busy += 1
		tween.tween_property(self, "global_position", Vector3(global_position.x, step_off.y + 0.05, global_position.z), 0.28)
		tween.tween_property(self, "global_position", step_off + Vector3.UP * 0.03, 0.25)
		tween.tween_callback(func() -> void: _busy -= 1)
	elif _climbed <= 0.0:
		_let_go()


func _let_go() -> void:
	climbing = null
	_latched = true
	velocity = Vector3.ZERO


# ---------------------------------------------------------------- boot and gun
func kick() -> bool:
	if _kick_wait > 0.0 or not CaseState.moves.has("kick") or climbing != null or is_busy():
		return false
	_kick_wait = KICK_COOLDOWN
	_boot.visible = true
	_boot.position = Vector3(0.05, -0.75, -0.2)
	var tween: Tween = create_tween()
	tween.tween_property(_boot, "position", Vector3(0.02, -0.2, -0.85), KICK_STRIKE).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_callback(_kick_lands)
	tween.tween_interval(0.08)
	tween.tween_property(_boot, "position", Vector3(0.05, -0.85, -0.15), 0.3).set_trans(Tween.TRANS_SINE)
	tween.tween_callback(func() -> void: _boot.visible = false)
	return true


func _kick_lands() -> void:
	SoundBank.play_at("kick", eye_position() + look_direction(), 2.0)
	CaseState.make_noise(global_position, 24.0)
	_dip_speed -= 0.7
	var level: Vector3 = Vector3(look_direction().x, 0.0, look_direction().z).normalized()
	var ball: SphereShape3D = SphereShape3D.new()
	ball.radius = 0.4
	var query: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	query.shape = ball
	query.collision_mask = 1 | 4 | 8
	query.exclude = [get_rid()]
	var done: Array[Object] = []
	# From the hip outward, in short steps, so the nearest thing is hit and nothing is skipped.
	for i: int in 5:
		query.transform = Transform3D(Basis.IDENTITY, global_position + Vector3.UP * 0.95 + level * lerpf(0.5, KICK_REACH - 0.4, i / 4.0))
		for hit: Dictionary in get_world_3d().direct_space_state.intersect_shape(query, 16):
			var thing: Object = hit["collider"]
			if done.has(thing):
				continue
			done.append(thing)
			if thing.has_method(&"take_kick"):
				thing.call(&"take_kick", level, KICK_SHOVE)
			elif thing is RigidBody3D:
				(thing as RigidBody3D).apply_central_impulse((level + Vector3.UP * 0.35) * KICK_SHOVE * (thing as RigidBody3D).mass * 0.5)


func fire() -> bool:
	if not _drawn or _fire_wait > 0.0 or _reloading or climbing != null or is_busy():
		return false
	_fire_wait = FIRE_DELAY
	if rounds <= 0:
		SoundBank.play_at("dry_fire", eye_position(), -6.0)
		return false
	rounds -= 1
	var version: int = CaseState.gear["revolver"]
	var shot: Array = SHOTS[version]
	_recoil = shot[3]
	SoundBank.play_at("shot", eye_position() + look_direction() * 0.4, shot[1], shot[2])
	CaseState.make_noise(global_position, shot[0])
	var from: Vector3 = eye_position()
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from, from + look_direction() * 60.0, 1 | 4 | 8, [get_rid()])
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		var thing: Object = hit["collider"]
		if thing.has_method(&"take_shot"):
			thing.call(&"take_shot", version, look_direction())
		elif thing is RigidBody3D:
			(thing as RigidBody3D).apply_impulse(look_direction() * 3.0, (hit["position"] as Vector3) - (thing as RigidBody3D).global_position)
	return true


func _reload() -> void:
	if not _drawn or _reloading or rounds == ROUNDS:
		return
	_reloading = true
	SoundBank.play_at("cassette", eye_position(), -8.0, 0.8)
	await get_tree().create_timer(1.8, false).timeout
	rounds = ROUNDS
	_reloading = false
	SoundBank.play_at("dry_fire", eye_position(), -8.0, 0.8)


func draw_revolver() -> void:
	_drawn = true
	_hand.visible = not is_busy()


func _hold_revolver() -> void:
	if _held != null:
		_held.queue_free()
	var version: int = CaseState.gear["revolver"]
	_held = PropLoader.spawn("revolver_v%d" % version, _hand, [StandIns.revolver_v1, StandIns.revolver_v2, StandIns.revolver_v3][version - 1], Transform3D(Basis(Vector3.UP, 0.04), Vector3.ZERO))
	_hand.visible = _drawn and not is_busy()


# ---------------------------------------------------------------------- lamp
func lamp_reads_ink() -> bool:
	return _lamp.light_energy > 0.0 and CaseState.gear["lamp"] >= 2


## The mod from the bench: one white second. Every lamp he can see goes out for a while, and anybody looking his way sees nothing.
func arc_flash() -> bool:
	if CaseState.gear["arc_flash"] < 1 or _flash_wait > 0.0 or climbing != null or is_busy():
		return false
	_flash_wait = FLASH_COOLDOWN
	SoundBank.play_at("lock_break", eye_position(), -6.0, 1.7)
	CaseState.make_noise(global_position, 8.0)
	var beam: float = _lamp.light_energy
	_lamp.light_energy = 60.0
	create_tween().tween_property(_lamp, "light_energy", beam, 0.35)
	for node: Node in get_tree().get_nodes_in_group(&"flashable"):
		var spot: Vector3 = node.call(&"flash_point")
		if spot.distance_to(eye_position()) > FLASH_REACH or look_direction().angle_to(spot - eye_position()) > 1.0:
			continue
		var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(eye_position(), spot, 1)
		var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
		# A lamp may be inside its own post. Close enough is seen.
		if hit.is_empty() or (hit["position"] as Vector3).distance_to(spot) < 0.6:
			node.call(&"flashed", DAZZLE if node is StreetGoon else LIGHTS_OUT)
	return true


func _lamp_power() -> float:
	return 5.0 if CaseState.gear["lamp"] == 1 else 8.0


func _fit_lamp() -> void:
	var second: bool = CaseState.gear["lamp"] >= 2
	_lamp.light_color = Color("9f94ff") if second else Color("ffe0a8")
	_lamp.spot_angle = 27.0 if second else 21.0
	_lamp.spot_range = 22.0 if second else 15.0
	_lamp.spot_angle_attenuation = 0.8
	if _lamp.light_energy > 0.0:
		_lamp.light_energy = _lamp_power()


func _on_gear_evolved(what: String, _version: int) -> void:
	if what == "revolver":
		_hold_revolver()
	elif what == "lamp":
		_fit_lamp()
