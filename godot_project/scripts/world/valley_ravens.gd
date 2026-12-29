class_name ValleyRavens
extends Node
## Ravens a long way off, on somebody's chimney. Every half minute or so one says something, and now and then another one, across the valley, disagrees. The ones he can walk up to are Raven.
## Every place with a sky has these: see Zone.has_sky().

const EVERY: float = 38.0
const NEAREST: float = 34.0
const FARTHEST: float = 62.0
## One in this many gets an answer.
const ANSWERED: int = 3
## What walls take off it.
const INDOORS_DB: float = -11.0

var zone: Zone

var _wait: float = randf_range(6.0, 20.0)


static func over(place: Zone) -> ValleyRavens:
	var out: ValleyRavens = ValleyRavens.new()
	out.zone = place
	place.add_child(out)
	return out


func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = EVERY * randf_range(0.6, 1.7)
	# Nothing gets down to the cellar.
	if zone.howard.global_position.y > -1.2:
		call_over(randf() * TAU, randi() % ANSWERED == 0)


func call_over(bearing: float, answered: bool) -> void:
	_caw(bearing)
	if answered:
		create_tween().tween_callback(_caw.bind(bearing + PI * randf_range(0.7, 1.3))).set_delay(randf_range(1.8, 3.2))


func _caw(bearing: float) -> void:
	var off: Vector3 = Vector3(cos(bearing), 0.0, sin(bearing)) * randf_range(NEAREST, FARTHEST) + Vector3.UP * 13.0
	SoundBank.call_out("raven", zone.howard.global_position + off, INDOORS_DB if zone.is_indoors() else 0.0, randf_range(0.97, 1.04))
