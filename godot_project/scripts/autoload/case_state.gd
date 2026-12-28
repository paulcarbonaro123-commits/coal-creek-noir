extends Node
## What Howard has, knows and has just heard. Autoload: CaseState.
## Evolutions, not stats: a thing is owned or it isn't, and each version adds a verb.

signal scrip_changed(total: int, delta: int)
signal tape_collected(id: String, count: int)
signal move_learned(move: String)
signal gear_evolved(gear: String, version: int)
## A key of EvolutionCutscene.CARDS. What it shows has already happened.
signal cutscene_wanted(card: String)
signal line_spoken(who: String, text: String)
## Everything loud goes through here, so the street hears what the player hears.
signal noise_made(at: Vector3, radius: float)

const TAPES_PER_LEVEL: int = 6
const GLOVES_AT: int = 3
const STARTING_SCRIP: int = 6
## He walks in with the .357 and a pocket lamp. The arc lamp is found. "arc_flash" is a mod for it: 0 until it is fitted.
const STARTING_GEAR: Dictionary[String, int] = {"revolver": 1, "lamp": 1, "arc_flash": 0}
const LINE_GAP: float = 3.4

var scrip: int = STARTING_SCRIP
var tapes: Array[String] = []
var moves: Array[String] = []
var gear: Dictionary[String, int] = STARTING_GEAR.duplicate()
var gloves: bool = false

var _thoughts_had: Array[String] = []
var _last_line_at: float = -10.0


func reset() -> void:
	scrip = STARTING_SCRIP
	tapes.clear()
	moves.clear()
	gear = STARTING_GEAR.duplicate()
	gloves = false
	_thoughts_had.clear()
	_last_line_at = -10.0


func add_scrip(amount: int) -> void:
	scrip += amount
	scrip_changed.emit(scrip, amount)


func spend_scrip(amount: int) -> bool:
	if amount < 0 or scrip < amount:
		return false
	add_scrip(-amount)
	return true


func collect_tape(id: String) -> void:
	if tapes.has(id):
		return
	tapes.append(id)
	tape_collected.emit(id, tapes.size())
	if tapes.size() >= TAPES_PER_LEVEL:
		learn_move("kick")


func learn_move(move: String) -> void:
	if moves.has(move):
		return
	moves.append(move)
	move_learned.emit(move)


func evolve(what: String) -> void:
	gear[what] = gear.get(what, 0) + 1
	gear_evolved.emit(what, gear[what])


func say(loop: String) -> void:
	var line: Dictionary = LoreDB.next_line(loop)
	var text: String = line["text"]
	if text.is_empty():
		return
	_last_line_at = _now()
	line_spoken.emit(str(line["who"]), text)


## Somebody's loop on the street. It waits its turn: nobody talks over anybody.
func say_if_quiet(loop: String) -> bool:
	if _now() - _last_line_at < LINE_GAP:
		return false
	say(loop)
	return true


## Howard thinks a thing once.
func think_once(loop: String) -> void:
	if _thoughts_had.has(loop):
		return
	_thoughts_had.append(loop)
	say(loop)


func make_noise(at: Vector3, radius: float) -> void:
	noise_made.emit(at, radius)


func _now() -> float:
	return Time.get_ticks_msec() / 1000.0
