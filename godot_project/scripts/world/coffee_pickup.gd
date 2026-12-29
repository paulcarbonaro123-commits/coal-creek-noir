class_name CoffeePickup
extends Interactable
## A paper cup of black coffee with the steam still on it. E drinks it there and then: sixty seconds of longer arms and quicker hands (HighMoves.warm_up). Somebody always pours another.
## The node sits where the cup stands. Free, or `price` in scrip.

signal served(by: Howard)

## Before there's a fresh one standing there.
const AGAIN: float = 5.0
## Between the first mouthful and anything he has to say about it.
const SWALLOWS: float = 2.1

@export var price: int = 0
## What Howard says afterward, and if he's short.
@export var line: String = "coffee"
@export var poor: String = "honor_poor"
## Somebody's own flask beside it, and not an urn or a machine.
@export var flask: bool = false

var _cup: Node3D
var _steam: GPUParticles3D


func _ready() -> void:
	super()
	_cup = PropLoader.spawn("coffee_cup", self, GearModels.coffee_cup)
	_steam = steam(0.16)
	_steam.position.y = 0.1
	add_child(_steam)
	if flask:
		PropLoader.spawn("coffee_flask", self, GearModels.coffee_flask, Transform3D(Basis(Vector3.UP, 0.5), Vector3(0.13, 0.0, -0.05)))
	used.connect(serve)


func serve(by: Howard) -> void:
	if not _cup.visible:
		return
	if price > 0:
		if not CaseState.spend_scrip(price):
			CaseState.say(poor)
			return
		SoundBank.play_at("coin", global_position, -8.0, 0.9)
	_stand(false)
	by.drink_coffee()
	served.emit(by)
	# He finishes his mouthful first.
	var after: Tween = create_tween()
	after.tween_callback(CaseState.say.bind(line)).set_delay(SWALLOWS)
	after.tween_callback(SoundBank.play_at.bind("pour", global_position, -10.0)).set_delay(AGAIN - SWALLOWS - 0.9)
	after.tween_callback(_stand.bind(true)).set_delay(0.9)


func _stand(there: bool) -> void:
	_cup.visible = there
	_steam.emitting = there
	enabled = there


static func steam(wide: float) -> GPUParticles3D:
	var out: GPUParticles3D = GPUParticles3D.new()
	out.amount = 10
	out.lifetime = 2.0
	var move: ParticleProcessMaterial = ParticleProcessMaterial.new()
	move.direction = Vector3.UP
	move.spread = 9.0
	move.initial_velocity_min = 0.08
	move.initial_velocity_max = 0.18
	move.gravity = Vector3(0.03, 0.06, 0)
	move.scale_curve = BurnBarrel._curve([0.25, 0.8, 1.3])
	move.color_ramp = BurnBarrel._ramp([Color(0.9, 0.86, 0.8, 0.0), Color(0.9, 0.86, 0.8, 0.16), Color(0.85, 0.83, 0.8, 0.0)])
	out.process_material = move
	out.draw_pass_1 = BurnBarrel._card(wide, 0.7)
	out.add_to_group(&"particles")
	return out
