class_name Raven
extends Node3D
## A raven on something high. It watches the street as if it had an interest, and says so now and then. Come too close and it finds another ledge for a while.

const SHY: float = 4.5
const GONE: float = 26.0
const SAYS_EVERY: float = 34.0

var _bird: Node3D
var _away: float = 0.0
var _wait: float = 0.0
var _time: float = 0.0


func _ready() -> void:
	_bird = PropLoader.spawn("raven", self, GearModels.raven)
	_time = randf() * 9.0
	_wait = randf_range(6.0, SAYS_EVERY)
	add_to_group(&"ravens")


func caw() -> void:
	SoundBank.call_out("raven", global_position, -2.0, randf_range(0.97, 1.06))


func _process(delta: float) -> void:
	_time += delta
	if _away > 0.0:
		_away -= delta
		if _away <= 0.0:
			_bird.position = Vector3.ZERO
			_bird.visible = true
		return
	# It leans down to look, and thinks better of it.
	_bird.rotation.x = maxf(0.0, sin(_time * 0.7) - 0.75) * 0.9
	_wait -= delta
	var howard: Node3D = get_tree().get_first_node_in_group(&"howard") as Node3D
	if howard == null:
		return
	if _wait <= 0.0:
		_wait = SAYS_EVERY * randf_range(0.7, 1.6)
		caw()
	if howard.global_position.distance_to(global_position) < SHY:
		_away = GONE
		caw()
		var off: Vector3 = (global_position - howard.global_position).normalized() * 9.0 + Vector3.UP * 7.0
		var tween: Tween = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tween.tween_property(_bird, "position", global_basis.inverse() * off, 1.3)
		tween.tween_callback(func() -> void: _bird.visible = false)
