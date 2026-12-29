class_name Payphone
extends Node3D
## The phone outside Gable's. It has been dead since the company stopped collecting the coins, except when the night desk wants a word: then it rings, softly, and the
## light in the hood remembers what it's for. The node's +Z is the side he stands on.

const RING_EVERY: float = 4.2

## What it looks like, from the prop slots. A set on a table rings just as well as a phone on a post.
@export var slot: String = "payphone"
## How tall it is, for the light, the bell and a hand.
@export var tall: float = 1.7

var ringing: bool = false

var _guide: HintGuide
var _light: OmniLight3D
var _reach: Interactable
var _bell: AudioStreamPlayer3D
var _wait: float = 0.0
var _time: float = 0.0


func _ready() -> void:
	PropLoader.spawn(slot, self, StandIns.payphone)
	var body: StaticBody3D = StaticBody3D.new()
	body.set_meta(&"surface", "metal")
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = Vector3(0.52, tall, 0.46)
	var collider: CollisionShape3D = CollisionShape3D.new()
	collider.shape = shape
	collider.position.y = tall * 0.5
	body.add_child(collider)
	add_child(body)
	_light = OmniLight3D.new()
	_light.light_color = Color("ffb45e")
	_light.light_energy = 0.0
	_light.omni_range = 3.4
	_light.light_specular = 0.4
	_light.light_volumetric_fog_energy = 1.6
	_light.position = Vector3(0, tall - 0.08, 0.32)
	add_child(_light)
	_bell = SoundBank.make_speaker("phone_ring", -9.0, 30.0)
	_bell.position.y = tall * 0.76
	add_child(_bell)
	_reach = Interactable.ball(self, 0.42, Vector3(0, tall * 0.76, 0.1))
	_reach.enabled = false
	_reach.used.connect(func(_by: Howard) -> void: _guide.answer())


func listen_to(guide: HintGuide) -> void:
	_guide = guide
	guide.lit_changed.connect(_on_lit)


func _on_lit(now: bool) -> void:
	ringing = now
	_reach.enabled = now
	_wait = 0.0
	if not now:
		_bell.stop()


func _process(delta: float) -> void:
	_time += delta
	# A tube that catches, loses it, and catches again.
	var flicker: float = 1.0 if sin(_time * 23.0) + sin(_time * 7.3) > -1.1 else 0.25
	_light.light_energy = lerpf(_light.light_energy, 1.5 * flicker if ringing else 0.0, 1.0 - exp(-14.0 * delta))
	if not ringing:
		return
	_wait -= delta
	if _wait <= 0.0:
		_wait = RING_EVERY
		_bell.play()
