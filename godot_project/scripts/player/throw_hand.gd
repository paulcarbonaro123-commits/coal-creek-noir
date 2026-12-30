class_name ThrowHand
extends Node3D
## Howard's left hand, with something off the ground in it: half a brick, a stick, or a cobble. It hangs off his camera. E picks a thing up (StreetClutter asks for it), and the left mouse button
## or G throws it. Whatever it was becomes a real body again the moment it leaves his glove, and the street hears where it lands.

const FIST: Vector3 = Vector3(1.35, 0, 0)
const REST: Vector3 = Vector3(-0.24, -0.22, -0.46)
## Meters a second as it leaves, by StreetClutter.Kind, and how it turns over on the way. A stick goes end over end.
const SPEED: Dictionary[int, float] = {StreetClutter.Kind.BRICK: 14.5, StreetClutter.Kind.STICK: 16.0, StreetClutter.Kind.COBBLE: 15.0}
const LIFT: float = 1.5
const TUMBLE: float = 13.0
## The rest of the swing, after it's gone.
const FOLLOWS: float = 0.26

## What's in it, as a StreetClutter.Kind, or -1.
var kind: int = -1
var of: Howard

var _held: Node3D = null
var _swing: float = 0.0


func _ready() -> void:
	visible = false
	position = REST
	var arm: FirstPersonArm = FirstPersonArm.make(true)
	arm.rotation = FIST
	add_child(arm)


## Off the ground and into it. Whatever was there goes down first.
func take(thing: StreetClutter) -> void:
	put_down()
	kind = thing.kind
	_swing = 0.0
	_held = Node3D.new()
	add_child(_held)
	PropLoader.spawn(StreetClutter.KINDS[kind][0], _held, StreetClutter.shape_of(kind), StreetClutter.IN_HAND[kind])
	FirstPersonArm.hold_close(_held)
	SoundBank.play_at("step_concrete", of.eye_position(), -16.0, 1.3)
	thing.queue_free()


## True if there was something to throw.
func throw_it() -> bool:
	if kind < 0:
		return false
	var fast: float = SPEED[kind]
	var stick: bool = kind == StreetClutter.Kind.STICK
	var thing: StreetClutter = _let_fly()
	thing.linear_velocity = of.look_direction() * fast + Vector3.UP * LIFT + of.velocity * 0.5
	thing.angular_velocity = of.camera().global_basis.x * -TUMBLE + (Vector3.ZERO if stick else Vector3(randf_range(-4, 4), randf_range(-4, 4), randf_range(-4, 4)))
	thing.thrown = true
	_swing = 1.0
	SoundBank.play_at("step_dirt", of.eye_position(), -14.0, 1.6)
	return true


func put_down() -> void:
	if kind >= 0 and is_inside_tree():
		_let_fly()


func _let_fly() -> StreetClutter:
	var thing: StreetClutter = StreetClutter.new()
	thing.kind = kind as StreetClutter.Kind
	of.get_parent().add_child(thing)
	thing.global_position = of.eye_position() + of.look_direction() * 0.5 + Vector3.DOWN * 0.1
	thing.stir()
	kind = -1
	if _held != null:
		_held.queue_free()
		_held = null
	return thing


## Every frame, from Howard. `sway` is his walk and his breath, and `free` is whether he has a hand to spare.
func carry(delta: float, sway: Vector3, free: bool) -> void:
	_swing = maxf(0.0, _swing - delta / FOLLOWS)
	visible = free and (kind >= 0 or _swing > 0.0)
	var through: float = sin((1.0 - _swing) * PI * 0.5) if _swing > 0.0 else 0.0
	position = REST + sway + Vector3(0.12, 0.13 - through * 0.42, -0.2 * sin(through * PI)) * (1.0 if _swing > 0.0 else 0.0)
	rotation.x = -1.1 * through
