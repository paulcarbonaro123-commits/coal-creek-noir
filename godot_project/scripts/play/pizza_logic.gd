class_name PizzaLogic
extends RefCounted
## One ticket at Sal's: three tosses, a ladle of sauce, two toppings out of four, and an oven. No screen and no sound. PizzaCounter plays it. Every mark is 0 to 1.

enum Step { TOSS, SAUCE, TOPPINGS, OVEN, DONE }

const TOPPINGS: Array[String] = ["Peppers", "Mushrooms", "Sausage", "Onions"]
const TOSSES: int = 3
## Where the dough wants catching, on a swing that goes from 0 to 1 and back.
const CATCH: Vector2 = Vector2(0.38, 0.62)
## How full is full.
const LADLE: Vector2 = Vector2(0.62, 0.84)
const POURS: float = 0.42
## Seconds: raw before the first, golden till the second, and after that it's a roof.
const GOLDEN: Vector2 = Vector2(5.0, 7.2)
const CHAR: float = 10.0
const LEAST: int = 3
const MOST: int = 12

var step: Step = Step.TOSS
## Two of TOPPINGS, by number.
var ticket: Array[int] = []
var chosen: Array[int] = []
var tosses: Array[float] = []
var sauce: float = 0.0
var baked: float = 0.0
var swing: float = 0.0

var _time: float = 0.0


func _init(roll: int) -> void:
	var first: int = posmod(roll, 4)
	ticket = [first, (first + 1 + posmod(roll / 4, 3)) % 4]
	ticket.sort()


func tick(delta: float, pouring: bool) -> void:
	_time += delta
	match step:
		Step.TOSS:
			# A little quicker each time.
			swing = 0.5 - 0.5 * cos(_time * (2.6 + tosses.size() * 0.7))
		Step.SAUCE:
			if pouring:
				sauce = minf(1.0, sauce + POURS * delta)
		Step.OVEN:
			baked += delta
			if baked >= CHAR:
				step = Step.DONE


static func _in(value: float, band: Vector2, slack: float) -> float:
	return clampf(1.0 - maxf(band.x - value, value - band.y) / slack, 0.0, 1.0)


func toss() -> float:
	if step != Step.TOSS:
		return 0.0
	var mark: float = _in(swing, CATCH, 0.38)
	tosses.append(mark)
	if tosses.size() >= TOSSES:
		step = Step.SAUCE
	return mark


func done_pouring() -> void:
	if step == Step.SAUCE and sauce > 0.05:
		step = Step.TOPPINGS


func top_with(which: int) -> void:
	if step != Step.TOPPINGS or chosen.has(which) or which < 0 or which >= TOPPINGS.size():
		return
	chosen.append(which)
	if chosen.size() == ticket.size():
		chosen.sort()
		step = Step.OVEN


func take_out() -> void:
	if step == Step.OVEN and baked > 0.4:
		step = Step.DONE


func is_right() -> bool:
	return chosen == ticket


## All of it, 0 to 1. The wrong toppings halve it, whatever else went well.
func score() -> float:
	var thrown: float = 0.0
	for mark: float in tosses:
		thrown += mark / TOSSES
	var fire: float = _in(baked, GOLDEN, 3.0)
	return (thrown * 0.3 + _in(sauce, LADLE, 0.45) * 0.25 + fire * 0.45) * (1.0 if is_right() else 0.5)


func pay() -> int:
	return roundi(lerpf(LEAST, MOST, score()))


## A set of lines in LoreDB.
func verdict() -> String:
	if not is_right():
		return "pizza_wrong"
	if baked >= CHAR - 0.8:
		return "pizza_burnt"
	if baked < GOLDEN.x - 1.4:
		return "pizza_raw"
	return "pizza_good" if score() > 0.85 else "pizza_fair"
