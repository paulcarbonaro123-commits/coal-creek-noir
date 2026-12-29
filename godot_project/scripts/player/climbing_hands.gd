class_name ClimbingHands
extends Node3D
## Howard's two gloves on whatever he's climbing. Each one has hold of a real spot on the iron, and stays on it while he goes past, until it's time to reach for the next. Nothing here moves him:
## HighMoves does that. It hangs off his camera.

## Seconds from one hold to the next.
const REACH: float = 0.17
## How far over his feet a hand takes a new hold, and how low or high it gets before he moves it.
const NEXT: float = 2.04
const LOW: float = 1.5
const HIGH: float = 2.16
const RUNG: float = 0.3
## The arms are drawn with their own lens: see FirstPersonArm. This is the difference between it and his eyes'.
const RESTS: Vector3 = Vector3(0.3, -0.62, -0.22)

var of: Howard
var _on: Climbable = null
var _arms: Array[Node3D] = []
## For each hand, left first: where it has hold, where it was, and how far it has got from one to the other.
var _hold: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _was: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _there: Array[float] = [1.0, 1.0]
var _quick: float = REACH
var _pressing: float = 0.0
var _time: float = 0.0


func _ready() -> void:
	for left: bool in [true, false]:
		var hand: Node3D = Node3D.new()
		hand.name = "Left" if left else "Right"
		add_child(hand)
		var arm: FirstPersonArm = FirstPersonArm.make(left)
		hand.add_child(arm)
		if not left:
			arm.close_fist()
		_arms.append(hand)
	visible = false


## Both hands go to the iron, and get there in `seconds`.
func take(on: Climbable, up: float, seconds: float) -> void:
	_on = on
	_pressing = 0.0
	_quick = seconds
	visible = true
	for i: int in 2:
		_was[i] = _low(i)
		_hold[i] = _grip(i, up + (1.86 if i == 0 else 1.66))
		_there[i] = 0.0


## He has gone up or down to `up` meters. One hand at a time.
func climb(up: float) -> void:
	if _on == null or _there[0] < 1.0 or _there[1] < 1.0:
		return
	_quick = REACH
	for i: int in 2:
		var over: float = (_on.global_transform.affine_inverse() * _hold[i]).y - up
		if over < LOW or over > HIGH:
			_was[i] = _hold[i]
			_hold[i] = _grip(i, up + (NEXT if over < LOW else LOW + 0.1))
			_there[i] = 0.0
			return


## Over the top. On a pole both palms go down on the crossarm, and the rest of him comes up past them. Anywhere else he keeps what he's got, and goes by it.
func press_down(on: Climbable) -> void:
	_on = on
	_pressing = 0.34
	_quick = 0.1
	visible = true
	if on.perch == null:
		return
	for i: int in 2:
		_was[i] = _hold[i]
		_hold[i] = on.perch.spot() + on.global_basis.x * (-0.27 if i == 0 else 0.27) + on.global_basis.z * 0.14
		_there[i] = 0.0


func let_go() -> void:
	_on = null
	visible = false


## Both of them have hold of something.
func has_grip() -> bool:
	return visible and _there[0] >= 1.0 and _there[1] >= 1.0


func _process(delta: float) -> void:
	if not visible:
		return
	_time += delta
	if _pressing > 0.0:
		_pressing -= delta
		if _pressing <= 0.0:
			let_go()
			return
	var eyes: Camera3D = of.camera()
	var lens: float = tan(deg_to_rad(FirstPersonArm.LENS * 0.5)) / tan(deg_to_rad(eyes.fov * 0.5))
	var shake: float = of.high.tremor() * 0.004
	for i: int in 2:
		var side: float = -1.0 if i == 0 else 1.0
		_there[i] = minf(1.0, _there[i] + delta / _quick)
		var t: float = smoothstep(0.0, 1.0, _there[i])
		var at: Vector3 = eyes.global_transform.affine_inverse() * _was[i].lerp(_hold[i], t)
		# Off the iron, and back onto it.
		at.z += sin(t * PI) * 0.07
		var hand: Node3D = _arms[i]
		hand.visible = at.z < -0.16
		hand.position = Vector3(at.x * lens, at.y * lens, at.z) + Vector3(sin(_time * 41.0 + i), sin(_time * 34.0 + i * 2.0), 0.0) * shake
		# Round an upright pipe a fist stands up. On a rung it lies over, knuckles on top.
		var over: float = 0.12 if _on.look == Climbable.Look.PIPE and _pressing <= 0.0 else 0.55
		hand.rotation = Vector3(0.45 + clampf(at.y, -0.5, 0.4) * 0.5, side * 0.12, side * over)


## In world space, `high` meters up: on the pipe itself, or the nearest rung or peg to that.
func _grip(i: int, high: float) -> Vector3:
	var side: float = -1.0 if i == 0 else 1.0
	match _on.look:
		Climbable.Look.LADDER:
			# Past the last rung there are only the rails.
			if high > _on.height + 0.1:
				return _on.global_transform * Vector3(side * 0.22, minf(high, _on.height + 0.85), 0.075)
			return _on.global_transform * Vector3(side * 0.13, 0.3 + roundf((high - 0.3) / RUNG) * RUNG, 0.075)
		Climbable.Look.STEPS:
			# Pegs go up one side and then the other: see Climbable.
			if high > _on.height - 0.2:
				return _on.global_transform * Vector3(side * 0.1, minf(high, _on.height + 0.9), 0.13)
			var peg: int = maxi(0, roundi((high - 0.6) / 0.34))
			if (peg % 2 == 0) != (side > 0.0):
				peg += 1
			return _on.global_transform * Vector3(side * 0.18, 0.6 + peg * 0.34, 0.13)
	return _on.global_transform * Vector3(side * 0.012, minf(high, _on.height + 0.45), 0.15)


## Down by his side, out of the picture.
func _low(i: int) -> Vector3:
	return of.camera().global_transform * Vector3(RESTS.x * (-1.0 if i == 0 else 1.0), RESTS.y, RESTS.z)
