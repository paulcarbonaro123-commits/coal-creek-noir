class_name HighMoves
extends Node
## Everything Howard does off the ground: pipes and ladders, wires, perches, and getting over things chest-high. While `mode` isn't NONE it moves the body and Howard's
## own walking waits. One tap of E takes hold. After that W and S climb, letting go of them holds still, and the mouse is always free.
## Pipes and ladders make no sound at all to anybody listening. He hears a glove settle on iron, and himself breathing.

enum Mode { NONE, PIPE, VAULT, WIRE, PERCH }

const CLIMB_SPEED: float = 2.3
const RUNG: float = 0.34
const WIRE_SPEED: float = 2.0
const CREAK_EVERY: float = 1.3
const LEAP_OUT: float = 4.8
const LEAP_UP: float = 5.2
## After letting go on purpose, nothing catches him for this long.
const LOCKOUT: float = 0.5
## Off the top of it and onto his feet.
const CREST: float = 0.68
const CHEST: float = 1.68
const KNEE: float = 0.42
## Getting both hands round it, before he goes anywhere, and how far into that the leather meets the iron.
const LATCH: float = 0.28
const TOUCHES: float = 0.62
## Where his eyes go when he's got hold of it, up from level.
const LOOKS_UP: float = 0.22
## What it takes out of him, a second: hauling, lowering, hanging on, walking a wire and standing on one. All of it is 1.
const HAUL: float = 0.12
const LOWER: float = 0.05
const HANG: float = 0.025
const BALANCE: float = 0.045
const TEETER: float = 0.03
## And what comes back: sitting on a perch, or with both feet on something.
const PERCHED: float = 3.0
const GROUNDED: float = 0.45
## With resin in the liners, everything is this much of the work.
const LINERS: float = 0.75
## A black coffee is good for this long. There's this much more in him, and his hands are this much quicker.
const WARM_FOR: float = 60.0
const WARM_POOL: float = 0.75
const WARM_PACE: float = 1.2
## However he comes by it, he's still fifty-one.
const QUICKEST: float = 1.6
## Breathing hard under the first. Under the second he's panting, and his hands shake.
const WINDED: float = 0.5
const SPENT: float = 0.2

var mode: Mode = Mode.NONE
var pipe: Climbable = null
var wire: WalkWire = null
var perch: SpirePerch = null
## For the camera: how far his weight is over to one side, and how far he has leaned out.
var roll: float = 0.0
var lean: float = 0.0
## Up or down, on top of wherever he's looking.
var nod: float = 0.0
## 1 is rested, and pool() is as much as he can have. At 0 his hands open.
var stamina: float = 1.0
## Taking something out of him this moment.
var draining: bool = false
## Seconds of coffee left. It comes with him from one place to the next, so it's kept in CaseState.
var warm: float:
	get:
		return CaseState.surge_left
	set(now):
		CaseState.surge_left = now

var _howard: Howard
var _climbed: float = 0.0
var _along: float = 0.0
var _speed: float = 0.0
var _hand: float = 1.0
var _creak: float = 0.0
var _time: float = 0.0
var _lockout: float = 0.0
var _vault: Dictionary = {}
var _latch: float = 0.0
var _latch_from: Vector3 = Vector3.ZERO
var _pant: float = 0.0


func watch(howard: Howard) -> void:
	_howard = howard


func is_aloft() -> bool:
	return mode != Mode.NONE


## Both hands are on something.
func hands_full() -> bool:
	return mode == Mode.PIPE or mode == Mode.VAULT


## The small line under the dot, or "".
func offer() -> String:
	if mode != Mode.NONE:
		return ""
	var at: Vector3 = _howard.global_position
	for node: Node in get_tree().get_nodes_in_group(&"climbable"):
		var near: Climbable = node as Climbable
		if near.hold_at(at) >= 0.0:
			return "[E] Climb Pipe" if near.look == Climbable.Look.PIPE else "[E] Climb"
		if near.is_at_top(at):
			return "[E] Climb Down"
	return "[E] Walk the Wire" if not _wire_end_near(at).is_empty() else ""


## One tap of E. True if it did something.
func tap() -> bool:
	match mode:
		Mode.PIPE, Mode.WIRE:
			let_go(Vector3.ZERO)
			return true
		Mode.PERCH:
			return _climb_down_from(perch)
		Mode.VAULT:
			return true
	var at: Vector3 = _howard.global_position
	for node: Node in get_tree().get_nodes_in_group(&"climbable"):
		var near: Climbable = node as Climbable
		var up: float = near.hold_at(at)
		var above: bool = up < 0.0 and near.is_at_top(at)
		if up < 0.0 and not above:
			continue
		if near.needs_gloves and not CaseState.gloves:
			CaseState.say("pipe_cold")
			return true
		if above:
			_take_hold(near, near.height - 0.7)
		else:
			take_pipe(near, up)
		return true
	if not _howard.is_on_floor():
		for node: Node in get_tree().get_nodes_in_group(&"perches"):
			var spot: Vector3 = (node as SpirePerch).spot()
			if spot.distance_to(at) < SpirePerch.HAND:
				_land_on(node as SpirePerch, 0.3)
				return true
	var end: Dictionary = _wire_end_near(at)
	if end.is_empty():
		return false
	_step_onto(end["wire"], end["along"])
	return true


func take_pipe(on: Climbable, up: float) -> void:
	_drop_everything()
	mode = Mode.PIPE
	pipe = on
	_climbed = up
	_latch = LATCH
	_latch_from = _howard.global_position
	_howard.cushion(0.5)
	_howard.hands.take(on, up, LATCH * TOUCHES)


## Runs before his own walking. True means the body has been dealt with.
func step(delta: float) -> bool:
	_time += delta
	_lockout = maxf(0.0, _lockout - delta)
	roll = lerpf(roll, 0.0, 1.0 - exp(-7.0 * delta))
	lean = lerpf(lean, 0.0, 1.0 - exp(-7.0 * delta))
	nod = lerpf(nod, 0.0, 1.0 - exp(-7.0 * delta))
	_tire(delta)
	match mode:
		Mode.PIPE: _on_pipe(delta)
		Mode.VAULT: _in_the_air(delta)
		Mode.WIRE: _on_wire(delta)
		Mode.PERCH: _on_perch(delta)
		_: return _catch()
	return mode != Mode.NONE


## Two hands round something hot. `of` is what the hud calls it.
func warm_up(seconds: float = WARM_FOR, of: String = "caffeinated") -> void:
	if seconds >= warm:
		CaseState.surge = of
	warm = maxf(warm, seconds)
	stamina = pool()


## As much as he can have in him.
func pool() -> float:
	return 1.0 + (WARM_POOL if warm > 0.0 else 0.0)


func has_hold() -> bool:
	return mode == Mode.PIPE and _latch <= 0.0


## How badly his hands are shaking, 0 to 1.
func tremor() -> float:
	return smoothstep(SPENT + 0.08, 0.02, stamina) if mode == Mode.PIPE or mode == Mode.WIRE else 0.0


## What this second costs him, or gives him back. His breath says how it's going, and only to him.
func _tire(delta: float) -> void:
	# Nobody drinks up his coffee for him while he's held in a conversation.
	if warm > 0.0 and not _howard.is_busy():
		warm = maxf(0.0, warm - delta)
	var before: float = stamina
	var cost: float = 0.0
	match mode:
		Mode.PIPE: cost = HANG if absf(_speed) < 0.1 else (HAUL if _speed > 0.0 else LOWER)
		Mode.WIRE: cost = (TEETER if absf(_speed) < 0.1 else BALANCE) * wire.effort(_speed)
		Mode.PERCH: cost = -PERCHED
		Mode.NONE: cost = -GROUNDED if _howard.is_on_floor() else 0.0
	draining = cost > 0.0
	if draining and CaseState.has_mod("grip_liners"):
		cost *= LINERS
	stamina = clampf(stamina - cost * delta, 0.0, pool())
	_breathe(delta)
	var shake: float = tremor()
	if shake > 0.0:
		nod += (sin(_time * 37.0) + sin(_time * 23.3)) * 0.0011 * shake
		roll += (sin(_time * 31.0) + sin(_time * 19.7)) * 0.0014 * shake
	if draining and mode == Mode.WIRE and wire.strain > 1.2 and stamina < WINDED and before >= WINDED:
		CaseState.think_once("wire_long")
	if draining and stamina < SPENT and before >= SPENT:
		CaseState.think_once("grip_going")
	if stamina <= 0.0 and (mode == Mode.PIPE or mode == Mode.WIRE):
		# Snatching at something on the way down is no good either, and he's already said so.
		if before > 0.0:
			SoundBank.play_flat("gasp", -4.0, randf_range(0.96, 1.03))
			CaseState.say("grip_gone")
		let_go(Vector3.ZERO)


## In through the mouth, and louder the less there is left. Under SPENT each breath is on the heels of the last. Nobody else can hear it.
func _breathe(delta: float) -> void:
	_pant -= delta
	if stamina >= WINDED or _pant > 0.0 or mode == Mode.VAULT:
		return
	if stamina >= SPENT:
		var worse: float = inverse_lerp(WINDED, SPENT, stamina)
		_pant = lerpf(1.6, 0.95, worse)
		SoundBank.play_flat("breath", lerpf(-19.0, -11.0, worse), randf_range(0.95, 1.04))
	else:
		var last: float = inverse_lerp(SPENT, 0.0, stamina)
		_pant = lerpf(0.8, 0.6, last)
		SoundBank.play_flat("pant", lerpf(-10.0, -4.0, last), randf_range(0.97, 1.06))


func let_go(push: Vector3) -> void:
	_drop_everything()
	_howard.velocity = push
	_lockout = LOCKOUT


# --------------------------------------------------------------------- pipes
func _on_pipe(delta: float) -> void:
	_howard.velocity = Vector3.ZERO
	if _latch > 0.0:
		_latch_on(delta)
		return
	var wish: float = 0.0 if _howard.is_busy() or _latch > 0.0 else Input.get_axis("move_back", "move_forward")
	# Reach, pull, reach, pull.
	var pull: float = 0.7 + 0.6 * absf(sin(_climbed / RUNG * PI)) if wish != 0.0 else 1.0
	_speed = move_toward(_speed, wish * CLIMB_SPEED * pull * pace(), 14.0 * delta)
	var before: int = int(floorf(_climbed / RUNG))
	_climbed += _speed * delta
	if int(floorf(_climbed / RUNG)) != before:
		_hand = -_hand
	var effort: float = absf(_speed) / CLIMB_SPEED
	roll = lerpf(roll, _hand * 0.022 * effort, 1.0 - exp(-10.0 * delta))
	lean = lerpf(lean, _hand * 0.035 * effort, 1.0 - exp(-10.0 * delta))
	_howard.global_position = _howard.global_position.lerp(pipe.point(clampf(_climbed, 0.0, pipe.height)), 1.0 - exp(-16.0 * delta))
	_howard.hands.climb(_climbed)
	if not _howard.is_busy() and Input.is_action_just_pressed("jump"):
		_leap(pipe.global_basis.z)
	elif _climbed >= pipe.height and wish > 0.0:
		var over: Climbable = pipe
		if over.perch != null:
			_land_on(over.perch, 0.45)
		else:
			_vault_to(over.top(), 0.42, CREST, Callable())
		_vault["crest"] = true
		_howard.hands.press_down(over)
	elif _climbed <= 0.0 and wish < 0.0:
		# The last rung is a step down, and his knees know it.
		let_go(Vector3.ZERO)
		_howard.cushion(0.6)
	_climbed = clampf(_climbed, 0.0, pipe.height if pipe != null else _climbed)


## Up from wherever he was standing, a little out and round, and in against it. His eyes come round with him, and the mouse can argue.
func _latch_on(delta: float) -> void:
	var before: float = _latch
	_latch = maxf(0.0, _latch - delta)
	var was: float = smoothstep(0.0, 1.0, 1.0 - before / LATCH)
	var t: float = 1.0 - _latch / LATCH
	var now: float = smoothstep(0.0, 1.0, t)
	var out: Vector3 = pipe.global_basis.z
	_howard.global_position = _latch_from.lerp(pipe.point(_climbed), now) + (out * 0.05 + Vector3.UP * 0.04) * sin(t * PI)
	_howard.ease_view(atan2(out.x, out.z), LOOKS_UP, 1.0 if now >= 1.0 else (now - was) / (1.0 - was))
	# Then a pull, and his weight comes onto his arms.
	lean = 0.05 * sin(t * PI)
	roll = -0.045 * sin(t * PI)
	if t >= TOUCHES and 1.0 - before / LATCH < TOUCHES:
		SoundBank.play_flat("grip", -11.0, randf_range(0.92, 1.06))


## How much quicker than usual his hands are.
func pace() -> float:
	return minf(QUICKEST, (1.45 if CaseState.has_mod("grip_liners") else 1.0) * (WARM_PACE if warm > 0.0 else 1.0))


## Off the pipe, the way he is looking. If that is into the wall, it's along the wall and out.
func _leap(out: Vector3) -> void:
	var look: Vector3 = _howard.look_direction()
	var flat: Vector3 = Vector3(look.x, 0.0, look.z).normalized()
	if not out.is_zero_approx() and flat.dot(out) < 0.25:
		flat = (flat - out * flat.dot(out) + out * 0.9).normalized()
	let_go(flat * LEAP_OUT + Vector3.UP * (LEAP_UP + clampf(look.y, 0.0, 1.0)))


## Down over the edge, and onto the pipe.
func _take_hold(on: Climbable, up: float) -> void:
	_vault_to(on.point(up), 0.25, 0.6, take_pipe.bind(on, up))


# -------------------------------------------------------------------- vaults
## A short arc: up first, then over, then down onto `to`. No walls are asked, so the caller has to have looked.
func _vault_to(to: Vector3, rise: float, seconds: float, then: Callable) -> void:
	_drop_everything()
	mode = Mode.VAULT
	var from: Vector3 = _howard.global_position
	_vault = {"from": from, "to": to, "peak": maxf(from.y, to.y) + rise, "seconds": seconds, "t": 0.0, "then": then}
	_howard.velocity = Vector3.ZERO


func _in_the_air(delta: float) -> void:
	var t: float = minf(1.0, float(_vault["t"]) + delta / float(_vault["seconds"]))
	_vault["t"] = t
	var from: Vector3 = _vault["from"]
	var to: Vector3 = _vault["to"]
	var peak: float = _vault["peak"]
	var over: float = smoothstep(0.18, 1.0, t)
	var up: float = sin(minf(t / 0.55, 1.0) * PI * 0.5)
	var spot: Vector3 = from.lerp(to, over)
	var crest: bool = _vault.get("crest", false)
	# Over the top of a pipe he sets himself down. Over a crate he only lands.
	spot.y = lerpf(from.y, peak, up) if t < 0.55 else lerpf(peak, to.y, smoothstep(0.0, 1.0, (t - 0.55) / 0.45) if crest else pow((t - 0.55) / 0.45, 2.0))
	_howard.global_position = spot
	roll = sin(t * PI) * 0.05
	if crest:
		# He looks where he's putting his hands, and then where he's putting his feet.
		nod = -0.42 * sin(smoothstep(0.0, 1.0, t) * PI)
		lean = 0.04 * sin(t * TAU)
	if t < 1.0:
		return
	var then: Callable = _vault["then"]
	mode = Mode.NONE
	_howard.velocity = Vector3.ZERO
	_howard.cushion(1.5 if crest else 1.2)
	if then.is_valid():
		then.call()
	# Going up is quiet. The one thing to hear is his boots settling, once, on something flat.
	if mode != Mode.PIPE:
		SoundBank.play_at("land", spot, -21.0, 0.9)


## Space, moving into something between his knees and his chest: over it, or up onto it.
func try_mantle(direction: Vector3) -> bool:
	var ahead: Vector3 = Vector3(direction.x, 0.0, direction.z).normalized()
	if ahead.is_zero_approx() or mode != Mode.NONE or _lockout > 0.0:
		return false
	var space: PhysicsDirectSpaceState3D = _howard.get_world_3d().direct_space_state
	var feet: Vector3 = _howard.global_position
	var top: float = -INF
	var landing: Vector3 = Vector3.INF
	for reach: float in [0.36, 0.46, 0.58, 0.72, 0.9, 1.1]:
		var over: Vector3 = feet + ahead * reach
		var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(over + Vector3.UP * (CHEST + 0.1), over + Vector3.DOWN * 1.35, _howard.collision_mask, [_howard.get_rid()])
		var hit: Dictionary = space.intersect_ray(query)
		if hit.is_empty():
			continue
		var spot: Vector3 = hit["position"]
		top = maxf(top, spot.y - feet.y)
		if (hit["normal"] as Vector3).y > 0.7 and reach >= 0.58 and landing == Vector3.INF and _fits(spot):
			landing = spot
	if top < KNEE or top > CHEST or landing == Vector3.INF:
		return false
	# Up, then across, with his whole width. Anything overhead or behind it says no.
	var raised: Transform3D = _howard.global_transform.translated(Vector3.UP * (top + 0.06))
	if _howard.test_move(_howard.global_transform, Vector3.UP * (top + 0.06)):
		return false
	if _howard.test_move(raised, Vector3(landing.x - feet.x, 0.0, landing.z - feet.z)):
		return false
	SoundBank.play_at("step_wood", feet + Vector3.UP * top, -8.0, 0.8)
	CaseState.make_noise(feet, 6.0)
	_vault_to(landing + Vector3.UP * 0.02, maxf(feet.y + top + 0.12 - maxf(feet.y, landing.y), 0.1), 0.34 + top * 0.14, Callable())
	return true


func _fits(spot: Vector3) -> bool:
	var shape: CylinderShape3D = CylinderShape3D.new()
	shape.radius = Howard.RADIUS - 0.02
	shape.height = Howard.TALL - 0.1
	var query: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.collision_mask = _howard.collision_mask
	query.exclude = [_howard.get_rid()]
	query.transform = Transform3D(Basis.IDENTITY, spot + Vector3.UP * (Howard.TALL * 0.5 + 0.06))
	return _howard.get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()


# --------------------------------------------------------- perches and wires
## In the air and on the way down: a perch or a wire close under him takes him in.
func _catch() -> bool:
	if _lockout > 0.0 or _howard.is_on_floor() or _howard.velocity.y > 0.6:
		return false
	var at: Vector3 = _howard.global_position
	for node: Node in get_tree().get_nodes_in_group(&"perches"):
		var spot: Vector3 = (node as SpirePerch).spot()
		var above: float = at.y - spot.y
		if above > -0.45 and above < 0.75 and Vector2(at.x - spot.x, at.z - spot.z).length() < SpirePerch.CATCH:
			_land_on(node as SpirePerch, 0.05)
			return true
	for node: Node in get_tree().get_nodes_in_group(&"wires"):
		var line: WalkWire = node as WalkWire
		var along: float = line.nearest(at)
		var spot: Vector3 = line.at(along)
		var above: float = at.y - spot.y
		if above > -0.35 and above < 0.4 and Vector2(at.x - spot.x, at.z - spot.z).length() < WalkWire.CATCH:
			_stand_on(line, along)
			_howard.cushion(1.6)
			SoundBank.play_at("wire_creak", spot, -4.0, 0.85)
			return true
	return false


func _land_on(on: SpirePerch, rise: float) -> void:
	_vault_to(on.spot(), rise, 0.24 if rise < 0.2 else 0.5, func() -> void:
		mode = Mode.PERCH
		perch = on)


func _on_perch(delta: float) -> void:
	_howard.velocity = Vector3.ZERO
	_howard.global_position = _howard.global_position.lerp(perch.spot(), 1.0 - exp(-14.0 * delta))
	roll = sin(_time * 1.1) * 0.006
	if _howard.is_busy():
		return
	if Input.is_action_just_pressed("jump"):
		_leap(Vector3.ZERO)
		return
	var wish: Vector3 = _wish()
	if wish.length() > 0.4:
		var line: WalkWire = perch.wire_toward(wish.normalized())
		if line != null:
			_stand_on(line, 0.05 if perch == line.from_perch else line.length - 0.05)


func _stand_on(line: WalkWire, along: float) -> void:
	_drop_everything()
	mode = Mode.WIRE
	wire = line
	_along = along


## Up onto the end of a wire, from the roof it is tied to.
func _step_onto(line: WalkWire, along: float) -> void:
	_vault_to(line.at(along), 0.2, 0.5, _stand_on.bind(line, along))


func _on_wire(delta: float) -> void:
	_howard.velocity = Vector3.ZERO
	var wish: float = _wish().dot(wire.heading())
	_speed = move_toward(_speed, wish * WIRE_SPEED, 7.0 * delta)
	_along += _speed * delta
	_creak += absf(_speed) * delta
	var spot: Vector3 = wire.at(_along)
	if _creak > CREAK_EVERY:
		_creak = 0.0
		SoundBank.play_at("wire_creak", spot, -9.0, randf_range(0.85, 1.2))
		CaseState.make_noise(spot, 3.0)
	# The wire gives in the middle, and he keeps his weight over it.
	var slack: float = sin(clampf(_along / wire.length, 0.0, 1.0) * PI)
	roll = (sin(_time * 1.7) * 0.03 + sin(_time * 2.9) * 0.012) * (0.4 + slack)
	lean = sin(_time * 1.7) * 0.05 * slack
	spot.y += sin(_time * 3.1) * 0.012 * slack
	_howard.global_position = _howard.global_position.lerp(spot, 1.0 - exp(-16.0 * delta))
	if not _howard.is_busy() and Input.is_action_just_pressed("jump"):
		_leap(Vector3.ZERO)
	elif _along <= 0.0 and wish < 0.0:
		_arrive(wire.from_perch, wire.from_roof)
	elif _along >= wire.length and wish > 0.0:
		_arrive(wire.to_perch, wire.to_roof)
	else:
		_along = clampf(_along, 0.0, wire.length)


func _arrive(on: SpirePerch, roof: Vector3) -> void:
	if on != null:
		_drop_everything()
		mode = Mode.PERCH
		perch = on
	else:
		_vault_to(roof, 0.2, 0.5, Callable())


func _climb_down_from(on: SpirePerch) -> bool:
	for node: Node in get_tree().get_nodes_in_group(&"climbable"):
		var steps: Climbable = node as Climbable
		if steps.perch == on:
			_take_hold(steps, steps.height - 0.4)
			return true
	let_go(Vector3.ZERO)
	return true


func _wire_end_near(at: Vector3) -> Dictionary:
	for node: Node in get_tree().get_nodes_in_group(&"wires"):
		var line: WalkWire = node as WalkWire
		if line.from_perch == null and (line.from.distance_to(at) < 1.5 or line.from_roof.distance_to(at) < 1.1):
			return {"wire": line, "along": 0.3}
		if line.to_perch == null and (line.to.distance_to(at) < 1.5 or line.to_roof.distance_to(at) < 1.1):
			return {"wire": line, "along": line.length - 0.3}
	return {}


func _wish() -> Vector3:
	if _howard.is_busy():
		return Vector3.ZERO
	var keys: Vector2 = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	return _howard.global_basis * Vector3(keys.x, 0.0, keys.y)


func _drop_everything() -> void:
	mode = Mode.NONE
	if pipe != null:
		_howard.hands.let_go()
	pipe = null
	wire = null
	perch = null
	_speed = 0.0
