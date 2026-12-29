class_name HighMoves
extends Node
## Everything Howard does off the ground: pipes and ladders, wires, perches, and getting over things chest-high. While `mode` isn't NONE it moves the body and Howard's
## own walking waits. One tap of E takes hold. After that W and S climb, letting go of them holds still, and the mouse is always free.
## Pipes and ladders make no sound at all, to him or to anybody listening.

enum Mode { NONE, PIPE, VAULT, WIRE, PERCH }

const CLIMB_SPEED: float = 2.3
const RUNG: float = 0.34
const WIRE_SPEED: float = 2.0
const CREAK_EVERY: float = 1.3
const LEAP_OUT: float = 4.8
const LEAP_UP: float = 5.2
## After letting go on purpose, nothing catches him for this long.
const LOCKOUT: float = 0.5
const CHEST: float = 1.68
const KNEE: float = 0.42
## Getting both hands round it, before he goes anywhere.
const LATCH: float = 0.25
## What it takes out of him, a second: hauling, lowering, hanging on, walking a wire and standing on one. All of it is 1.
const HAUL: float = 0.085
const LOWER: float = 0.04
const HANG: float = 0.03
const BALANCE: float = 0.045
const TEETER: float = 0.03
## And what comes back: sitting on a perch, or with both feet on something.
const PERCHED: float = 3.0
const GROUNDED: float = 0.4
## A black coffee is good for this long, and this much less effort.
const WARM_FOR: float = 45.0
const WARM: float = 0.4
const TIRED: float = 0.55

var mode: Mode = Mode.NONE
var pipe: Climbable = null
var wire: WalkWire = null
var perch: SpirePerch = null
## For the camera: how far his weight is over to one side, and how far he has leaned out.
var roll: float = 0.0
var lean: float = 0.0
## 1 is rested. At 0 his hands open.
var stamina: float = 1.0
## Seconds of coffee left.
var warm: float = 0.0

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
	_howard.grab_rung(LATCH)
	SoundBank.play_flat("grip", -13.0, randf_range(0.92, 1.06))


## Runs before his own walking. True means the body has been dealt with.
func step(delta: float) -> bool:
	_time += delta
	_lockout = maxf(0.0, _lockout - delta)
	roll = lerpf(roll, 0.0, 1.0 - exp(-7.0 * delta))
	lean = lerpf(lean, 0.0, 1.0 - exp(-7.0 * delta))
	_tire(delta)
	match mode:
		Mode.PIPE: _on_pipe(delta)
		Mode.VAULT: _in_the_air(delta)
		Mode.WIRE: _on_wire(delta)
		Mode.PERCH: _on_perch(delta)
		_: return _catch()
	return mode != Mode.NONE


## Two hands round something hot.
func warm_up(seconds: float = WARM_FOR) -> void:
	warm = maxf(warm, seconds)
	stamina = 1.0


## What this second costs him, or gives him back. His breath says how it's going, and only to him.
func _tire(delta: float) -> void:
	warm = maxf(0.0, warm - delta)
	var before: float = stamina
	var cost: float = 0.0
	match mode:
		Mode.PIPE: cost = HANG if absf(_speed) < 0.1 else (HAUL if _speed > 0.0 else LOWER)
		Mode.WIRE: cost = (TEETER if absf(_speed) < 0.1 else BALANCE) * wire.strain
		Mode.PERCH: cost = -PERCHED
		Mode.NONE: cost = -GROUNDED if _howard.is_on_floor() else 0.0
	if cost > 0.0:
		cost *= (WARM if warm > 0.0 else 1.0)
	stamina = clampf(stamina - cost * delta, 0.0, 1.0)
	_pant -= delta
	if stamina < TIRED and _pant <= 0.0 and mode != Mode.VAULT:
		_pant = lerpf(0.42, 1.25, stamina / TIRED)
		SoundBank.play_flat("pant", lerpf(-5.0, -20.0, stamina / TIRED), randf_range(0.94, 1.05) + (TIRED - stamina) * 0.25)
	if stamina < 0.3 and before >= 0.3 and cost > 0.0:
		CaseState.think_once("grip_going")
	if stamina <= 0.0 and before > 0.0 and (mode == Mode.PIPE or mode == Mode.WIRE):
		CaseState.say("grip_gone")
		let_go(Vector3.ZERO)


func let_go(push: Vector3) -> void:
	_drop_everything()
	_howard.velocity = push
	_lockout = LOCKOUT


# --------------------------------------------------------------------- pipes
func _on_pipe(delta: float) -> void:
	_howard.velocity = Vector3.ZERO
	_latch = maxf(0.0, _latch - delta)
	if _latch > 0.0:
		# A pull, and his weight comes onto his arms.
		lean = lerpf(lean, 0.05, 1.0 - exp(-18.0 * delta))
		roll = lerpf(roll, -0.045, 1.0 - exp(-18.0 * delta))
	var wish: float = 0.0 if _howard.is_busy() or _latch > 0.0 else Input.get_axis("move_back", "move_forward")
	# Reach, pull, reach, pull.
	var pull: float = 0.7 + 0.6 * absf(sin(_climbed / RUNG * PI)) if wish != 0.0 else 1.0
	_speed = move_toward(_speed, wish * CLIMB_SPEED * pull * (1.45 if CaseState.has_mod("grip_liners") else 1.0), 14.0 * delta)
	var before: int = int(floorf(_climbed / RUNG))
	_climbed += _speed * delta
	if int(floorf(_climbed / RUNG)) != before:
		_hand = -_hand
	var effort: float = absf(_speed) / CLIMB_SPEED
	roll = lerpf(roll, _hand * 0.022 * effort, 1.0 - exp(-10.0 * delta))
	lean = lerpf(lean, _hand * 0.035 * effort, 1.0 - exp(-10.0 * delta))
	_howard.global_position = _howard.global_position.lerp(pipe.point(clampf(_climbed, 0.0, pipe.height)), 1.0 - exp(-16.0 * delta))
	if not _howard.is_busy() and Input.is_action_just_pressed("jump"):
		_leap(pipe.global_basis.z)
	elif _climbed >= pipe.height and wish > 0.0:
		var over: Climbable = pipe
		if over.perch != null:
			_land_on(over.perch, 0.45)
		else:
			_vault_to(over.top(), 0.42, 0.62, Callable())
	elif _climbed <= 0.0 and wish < 0.0:
		let_go(Vector3.ZERO)
	_climbed = clampf(_climbed, 0.0, pipe.height if pipe != null else _climbed)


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
	spot.y = lerpf(from.y, peak, up) if t < 0.55 else lerpf(peak, to.y, pow((t - 0.55) / 0.45, 2.0))
	_howard.global_position = spot
	roll = sin(t * PI) * 0.05
	if t < 1.0:
		return
	var then: Callable = _vault["then"]
	mode = Mode.NONE
	_howard.velocity = Vector3.ZERO
	_howard.cushion(1.2)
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
	pipe = null
	wire = null
	perch = null
	_speed = 0.0
