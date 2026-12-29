class_name KnockoutRig
extends Node3D
## Going down. His knees, then his back, and a gloved hand going up after whatever's lit up there: the neon if there is any, and the moon if there isn't. The street goes a long way off,
## and something with wings has the last word. Howard reads `sunk` and `tip` every frame. The zone turns the lights out, from DARKENS on, and puts him by the car.

const TAKES: float = 2.2
## Until then he can see what he's reaching for.
const DARKENS: float = 1.5
## How far up he ends up looking.
const UP: float = 0.82
const NEON_REACH: float = 30.0
const MOONLIGHT: Color = Color("9fb8e0")
## How far round he'll turn on the way down, to have a light to look at.
const TURNS: float = 1.3
const MUFFLED: float = 420.0

## 0 is on his feet, and 1 is on his back.
var sunk: float = 0.0
## 0 is wherever he was looking, and 1 is the sky.
var tip: float = 0.0
var going: bool = false

var _hand: Node3D
var _glow: OmniLight3D
var _filter: AudioEffectLowPassFilter


## `hand` is the left one, on the camera, with a FirstPersonArm in it.
func fit(hand: Node3D) -> void:
	_hand = hand
	_glow = OmniLight3D.new()
	_glow.light_energy = 0.0
	_glow.omni_range = 1.6
	_glow.light_specular = 0.6
	# On the glove, and not on the road.
	_glow.light_cull_mask = FirstPersonArm.LAYER
	_glow.position = Vector3(0.12, 0.34, -0.5)
	_hand.get_parent().add_child(_glow)


func play(howard: Howard) -> void:
	going = true
	var sign_at: NeonSign = _nearest_sign(howard)
	_glow.light_color = sign_at.color if sign_at != null else MOONLIGHT
	SoundBank.play_flat("sinking", -1.0, 0.72)
	_muffle()
	var fall: Tween = create_tween().set_parallel()
	fall.tween_property(self, "sunk", 1.0, TAKES * 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	fall.tween_property(self, "tip", 1.0, TAKES * 0.58).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	fall.tween_property(_glow, "light_energy", 1.5, TAKES * 0.5).set_delay(0.25)
	fall.tween_property(_filter, "cutoff_hz", MUFFLED, TAKES * 0.5)
	if sign_at != null:
		var to: Vector3 = sign_at.global_position - howard.global_position
		var round_to: float = clampf(angle_difference(howard.rotation.y, atan2(-to.x, -to.z)), -TURNS, TURNS)
		fall.tween_property(howard, "rotation:y", howard.rotation.y + round_to, TAKES * 0.6).set_trans(Tween.TRANS_SINE)
	fall.tween_callback(func() -> void: SoundBank.play_at("land", howard.global_position, 1.0, 0.6)).set_delay(TAKES * 0.53)
	fall.tween_callback(func() -> void: SoundBank.call_out("raven", howard.global_position + Vector3(5.0, 11.0, -7.0), 5.0, 0.92)).set_delay(TAKES * 0.36)
	var arm: FirstPersonArm = _hand.get_child(0) as FirstPersonArm
	arm.open_hand(true)
	_hand.visible = true
	_hand.position = Vector3(-0.34, -0.55, -0.3)
	_hand.rotation = Vector3(0.7, -0.3, 0.25)
	var reach: Tween = create_tween().set_trans(Tween.TRANS_CUBIC)
	reach.tween_interval(TAKES * 0.12)
	reach.tween_property(_hand, "position", Vector3(-0.05, 0.0, -0.56), TAKES * 0.42).set_ease(Tween.EASE_OUT)
	reach.parallel().tween_property(_hand, "rotation", Vector3(0.95, 0.05, -0.2), TAKES * 0.42)
	# A little further. It isn't far enough.
	reach.tween_property(_hand, "position", Vector3(-0.02, 0.05, -0.61), TAKES * 0.2).set_trans(Tween.TRANS_SINE)
	reach.tween_property(_hand, "position", Vector3(-0.2, -0.55, -0.42), TAKES * 0.26).set_ease(Tween.EASE_IN)
	reach.parallel().tween_property(_hand, "rotation", Vector3(-0.1, -0.2, 0.5), TAKES * 0.26)
	await reach.finished
	_hand.visible = false
	arm.open_hand(false)


## On his feet again, with his ears working.
func over() -> void:
	going = false
	sunk = 0.0
	tip = 0.0
	if _glow != null:
		_glow.light_energy = 0.0
	_unmuffle()


func _exit_tree() -> void:
	_unmuffle()


func _nearest_sign(howard: Howard) -> NeonSign:
	var best: NeonSign = null
	for node: Node in get_tree().get_nodes_in_group(&"neon"):
		var one: NeonSign = node as NeonSign
		var far: float = one.global_position.distance_to(howard.global_position)
		if far < NEON_REACH and (best == null or far < best.global_position.distance_to(howard.global_position)):
			best = one
	return best


func _muffle() -> void:
	_unmuffle()
	_filter = AudioEffectLowPassFilter.new()
	_filter.cutoff_hz = 9000.0
	AudioServer.add_bus_effect(AudioServer.get_bus_index(&"Street"), _filter)


func _unmuffle() -> void:
	if _filter == null:
		return
	var bus: int = AudioServer.get_bus_index(&"Street")
	for i: int in range(AudioServer.get_bus_effect_count(bus) - 1, -1, -1):
		if AudioServer.get_bus_effect(bus, i) == _filter:
			AudioServer.remove_bus_effect(bus, i)
	_filter = null
