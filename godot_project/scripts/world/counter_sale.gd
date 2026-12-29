class_name CounterSale
extends Interactable
## Something over a counter for a scrip or two: he pays, he says what he thinks of it, and it does him some good.

@export var price: int = 3
## What Howard says with it in his hand, and what they say if he's short.
@export var line: String = "marrow"
@export var poor: String = "honor_poor"
## Seconds of strong arms, the same as the urn outside Dottie's.
@export var warms: float = 45.0


func _ready() -> void:
	super()
	used.connect(_serve)


func _serve(by: Howard) -> void:
	if not CaseState.spend_scrip(price):
		CaseState.say(poor)
		return
	SoundBank.play_at("coin", global_position, -8.0, 0.9)
	SoundBank.play_at("pour", global_position, -8.0)
	by.drink_coffee(warms)
	CaseState.say(line)
