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
## Howard's gun, wherever it goes off. `radius` is how far it carries. `quiet` is a shot through the suppressor: nobody on the street minds one of those.
signal gunfire(at: Vector3, radius: float, quiet: bool)
## Something worth filming: a lamp blown out, or a lookout off his mark. `what` is "lamp" or "lookout".
signal spectacle(at: Vector3, what: String)
signal favor_changed(id: String)
## A few lines said one after another.
signal lines_queued(lines: Array[Dictionary])

## A favor is asked, then what it wants is done, then it is handed in and paid for.
enum Favor { NONE, ASKED, READY, DONE }

const TAPES_PER_LEVEL: int = 6
const GLOVES_AT: int = 3
const STARTING_SCRIP: int = 6
## He walks in with the .357 and a pocket lamp. The arc lamp is found. "arc_flash" is a mod for it: 0 until it is fitted.
const STARTING_GEAR: Dictionary[String, int] = {"revolver": 1, "lamp": 1, "arc_flash": 0}
const DECOYS: int = 3
## Off the price of anything on the bench, once Stan has put in a word.
const GOOD_WORD: int = 5
const LINE_GAP: float = 3.4

var scrip: int = STARTING_SCRIP
var tapes: Array[String] = []
var moves: Array[String] = []
var gear: Dictionary[String, int] = STARTING_GEAR.duplicate()
var gloves: bool = false
## Brass slugs in his pocket.
var decoys: int = 0
var favors: Dictionary[String, int] = {}
## Things picked up for a favor, some of them before anybody asked.
var found: Array[String] = []
## Which of the watcher's riddles he is on: 1 to 3, and 0 before the first.
var riddle: int = 0
## How many times Howard has been put on the ground.
var knockouts: int = 0
## The place on the map he is in: a key of SceneTravel.SCENES.
var zone: String = "marrow_creek"
## A key of EnvironmentRig.WEATHERS.
var weather: String = "fog"
## Where he last stood in each place: zone to [x, y, z, which way he faced].
var spots: Dictionary[String, Array] = {}
## What has been taken, broken or opened for good, by place: zone to the paths of the nodes.
var gone: Dictionary[String, Array] = {}
## Where the night desk said to look, if she has: in world space. INF when there is nothing pencilled in.
var circled: Vector3 = Vector3.INF
## True while a line is coming off a cassette, so nobody on the street moves his lips to it.
var on_tape: bool = false

var _thoughts_had: Array[String] = []
var _last_line_at: float = -10.0


func reset() -> void:
	scrip = STARTING_SCRIP
	tapes.clear()
	moves.clear()
	gear = STARTING_GEAR.duplicate()
	gloves = false
	decoys = 0
	favors.clear()
	found.clear()
	riddle = 0
	knockouts = 0
	zone = "marrow_creek"
	weather = "fog"
	spots.clear()
	gone.clear()
	circled = Vector3.INF
	_thoughts_had.clear()
	_last_line_at = -10.0


## Everything worth keeping, as plain JSON values.
func to_save() -> Dictionary:
	return {
		"scrip": scrip, "tapes": tapes.duplicate(), "moves": moves.duplicate(), "gear": gear.duplicate(), "gloves": gloves, "decoys": decoys, "knockouts": knockouts,
		"favors": favors.duplicate(), "found": found.duplicate(), "riddle": riddle, "thoughts_had": _thoughts_had.duplicate(),
		"zone": zone, "weather": weather, "spots": spots.duplicate(true), "gone": gone.duplicate(true),
	}


## The other way. JSON has one kind of number, so everything is put back to what it was. Something missing keeps its starting value.
func from_save(from: Dictionary) -> void:
	scrip = int(from.get("scrip", scrip))
	gloves = bool(from.get("gloves", gloves))
	decoys = int(from.get("decoys", decoys))
	knockouts = int(from.get("knockouts", knockouts))
	riddle = int(from.get("riddle", riddle))
	zone = str(from.get("zone", zone))
	weather = str(from.get("weather", weather))
	for list: Array in [[tapes, "tapes"], [moves, "moves"], [found, "found"], [_thoughts_had, "thoughts_had"]]:
		(list[0] as Array).assign(_words(from.get(list[1], [])))
	for count: Array in [[gear, "gear"], [favors, "favors"]]:
		var kept: Dictionary = from.get(count[1], {})
		for key: String in kept:
			(count[0] as Dictionary)[key] = int(kept[key])
	var stood: Dictionary = from.get("spots", {})
	for place: String in stood:
		spots[place] = (stood[place] as Array).duplicate()
	var taken: Dictionary = from.get("gone", {})
	for place: String in taken:
		gone[place] = _words(taken[place])


func _words(from: Array) -> Array:
	return from.map(func(word: Variant) -> String: return str(word))


## This one is gone, broken or open from now on, here.
func use_up(thing: Node) -> void:
	var here: Array = gone.get_or_add(zone, [])
	var name_of_it: String = _path_in_place(thing)
	if not here.has(name_of_it):
		here.append(name_of_it)


func is_used_up(thing: Node) -> bool:
	return gone.get(zone, []).has(_path_in_place(thing))


## The path from the top of the scene it was saved in, so it is the same however the scene was put up.
func _path_in_place(thing: Node) -> String:
	return str(thing.owner.get_path_to(thing)) if thing.owner != null else str(thing.name)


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


## Gear is a version number. A mod is there or it isn't.
func has_mod(what: String) -> bool:
	return gear.get(what, 0) > 0


func price_of(full: int) -> int:
	return maxi(1, full - (GOOD_WORD if favor("snowblower") == Favor.DONE else 0))


func favor(id: String) -> Favor:
	return favors.get(id, Favor.NONE) as Favor


func set_favor(id: String, stage: Favor) -> void:
	favors[id] = stage
	favor_changed.emit(id)


## What a favor wants has been found or done. Before anybody has asked, it waits in his pocket.
func deliver(id: String) -> void:
	if not found.has(id):
		found.append(id)
	if favor(id) == Favor.ASKED:
		set_favor(id, Favor.READY)


## Every line of a set, in order.
func say_all(loop: String) -> void:
	var all: Array[Dictionary] = LoreDB.all_lines(loop)
	if all.is_empty():
		return
	_last_line_at = _now() + LINE_GAP * (all.size() - 1)
	lines_queued.emit(all)


func say(loop: String) -> void:
	var line: Dictionary = LoreDB.next_line(loop)
	var text: String = line["text"]
	if text.is_empty():
		return
	_last_line_at = _now()
	line_spoken.emit(str(line["who"]), text)


## A line from a pool that belongs to nobody, in the mouth of whoever is saying it.
func say_as(loop: String, who: String) -> void:
	_last_line_at = _now()
	line_spoken.emit(who, str(LoreDB.next_line(loop)["text"]))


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


## When somebody last spoke, on the same clock as `now()`.
func last_line_at() -> float:
	return _last_line_at


func now() -> float:
	return _now()


func make_gunfire(at: Vector3, radius: float, quiet: bool) -> void:
	gunfire.emit(at, radius, quiet)
	make_noise(at, radius)


## Sound doesn't get from the cellar to the street, or back.
static func carries(from: Vector3, to: Vector3, radius: float) -> bool:
	return (from.y < -1.2) == (to.y < -1.2) and from.distance_to(to) <= radius


func make_noise(at: Vector3, radius: float) -> void:
	noise_made.emit(at, radius)


func _now() -> float:
	return Time.get_ticks_msec() / 1000.0
