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
## A tape has been put in the machine. The hud says the lines.
signal tape_played(id: String)
## Something new in the notepad: a clue, a lead, or a thing in his pocket.
signal noted(what: String)
## A step of the case is done: an id in LoreDB.spine, or anything else that only happens once.
signal marked(id: String)
## Gus has eaten, or gone into a pocket, or there's something to give him.
signal gus_changed
## One of the ledgers nobody shows him has moved: "gluttony", "shot_first" or "family".
signal ledger_moved(which: String)

## A favor is asked, then what it wants is done, then it is handed in and paid for.
enum Favor { NONE, ASKED, READY, DONE }

const TAPES_PER_LEVEL: int = 6
## What all six of a level teach him.
const MOVES: Dictionary[String, String] = {"street": "kick", "depot": "hook"}
const ROAD_TAPES: int = 2
const GLOVES_AT: int = 3
const DIE_AT: int = 9
const STARTING_SCRIP: int = 6
## He walks in with the .357 and a pocket lamp. The arc lamp is found. "arc_flash" is a mod for it: 0 until it is fitted.
const STARTING_GEAR: Dictionary[String, int] = {"revolver": 1, "lamp": 1, "arc_flash": 0}
const DECOYS: int = 3
## Off the price of anything on the bench, once Stan has put in a word.
const GOOD_WORD: int = 5
const LINE_GAP: float = 3.4
## Gus goes from full to hungry in about a quarter of an hour. Past this he says so, with his whole face.
## One bar of health, or of vest. There are three, and then there's the vest.
const MAX_HEALTH_BARS: int = 3
const BAR: float = 100.0 / MAX_HEALTH_BARS
## First-aid packets that fit in a coat with everything else that's in it.
const KITS: int = 2
## Between one card and the next, and what the Moon adds.
const LUCK_EVERY: float = 900.0
const MOON_PAYS: int = 3
const GUS_EMPTIES: float = 900.0
const GUS_HUNGRY: float = 0.7
const GUS_AT_FIRST: float = 0.55
## What each thing is worth to him.
const GUS_FOOD: Dictionary[String, float] = {"seeds": 0.45, "apple": 0.6}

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
## Told he can go, whatever he has found. The pause menu's doing.
var road: bool = false
## A key of EnvironmentRig.WEATHERS.
var weather: String = "fog"
## Where he last stood in each place: zone to [x, y, z, which way he faced].
var spots: Dictionary[String, Array] = {}
## What has been taken, broken or opened for good, by place: zone to the paths of the nodes.
var gone: Dictionary[String, Array] = {}
## Where the night desk said to look, if she has: in world space. INF when there is nothing pencilled in.
var circled: Vector3 = Vector3.INF
## Where each conversation has got to, by first name. See Conversation.
var talks: Dictionary[String, Dictionary] = {}
## What people remember about him. Only ever added to.
var memories: Array[String] = []
## Clues for the board, and leads he has written down: keys of LoreDB.clues and LoreDB.leads.
var clues: Array[String] = []
## Things he has been handed: mitten, thermos, soup, die.
var items: Array[String] = []
## Everybody he has spoken to, by first name or on the phone.
var met: Array[String] = []
## Phone calls: id to "missed" or "taken".
var calls: Dictionary[String, String] = {}
## True while a line is coming off a cassette, so nobody on the street moves his lips to it.
var on_tape: bool = false
## Steps of the case that are behind him, and anything else that only happens once.
var marks: Array[String] = []
## 0 is full, and 1 is a hamster who has written to Maya about it.
var gus_hunger: float = GUS_AT_FIRST
var gus_fed_count: int = 0
## What is in Howard's other pocket for him: seeds and apple.
var gus_food: Dictionary[String, int] = {}
var gus_in_pocket: bool = false
var seen_intro: bool = false
## Both out of 100. A night's sleep by the car puts them back.
var health: float = 100.0
## What's left in the vest, up to one BAR. Nothing without the vest.
var armor: float = 0.0
## First-aid packets in his pocket, KITS at most.
var medkits: int = 0
## Zora's card: "wheel", "moon", "tower", or "" when it's been used up. See draw_card().
var luck: String = ""
## Seconds he has been out here, and when he last had a reading, on the same clock.
var played: float = 0.0
var read_at: float = -LUCK_EVERY
## Seconds left of whatever hot he had last, and what the hud calls that: "caffeinated" or "fed". Not saved: it would be cold.
var surge_left: float = 0.0
var surge: String = ""
## Tickets done at Sal's.
var pizzas: int = 0
## Three ledgers. He never sees them. What comes of them, he does.
## What he has taken off the tables, and what he has been paid or found.
var gambling_scrip_earned: int = 0
var honest_scrip_earned: int = 0
## Men he shot in the middle of a sentence. Kept for the last ones on the list.
var shot_first_ledger: int = 0
## Starts in the middle. Under `family_cold` in LoreDB.ledgers the calls are short, and from `family_warm` they aren't.
var family_loyalty: float = 0.0
## For the world whose vice is Lust: she'll have heard.
var lust_boss_advantage: bool = false
var composure: float = 100.0
## How many times lately the Captain has had to ring about the noise, 0 to 5, and what it has cost him in all: see PublicPeace.
var precinct_heat: int = 0
## Every loud shot he has fired where people live. It only goes up.
var public_shots_fired: int = 0
var fined: int = 0
## The one line along the top that says what's next. Coal Street has them from the start, and nowhere else does.
var level_1_bumpers: bool = true
var later_bumpers: bool = false
## For a dream, later: everybody on the street stops what they are doing and watches him, and nobody says a word.
var nightmare_stare_mode: bool = false
## True during a conversation. His own thoughts keep till afterward.
var in_company: bool = false

var _thoughts_had: Array[String] = []
var _last_line_at: float = -10.0


## LoreDB is up by now, and has the number.
func _ready() -> void:
	family_loyalty = LoreDB.ledger("family_start")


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
	in_company = false
	for list: Array in [memories, clues, items, met]:
		list.clear()
	talks.clear()
	calls.clear()
	zone = "marrow_creek"
	weather = "fog"
	road = false
	spots.clear()
	gone.clear()
	circled = Vector3.INF
	_thoughts_had.clear()
	_last_line_at = -10.0
	marks.clear()
	gus_hunger = GUS_AT_FIRST
	gus_fed_count = 0
	gus_food.clear()
	gus_in_pocket = false
	seen_intro = false
	health = 100.0
	gambling_scrip_earned = 0
	honest_scrip_earned = 0
	shot_first_ledger = 0
	family_loyalty = LoreDB.ledger("family_start")
	lust_boss_advantage = false
	composure = 100.0
	armor = 0.0
	medkits = 0
	luck = ""
	surge_left = 0.0
	surge = ""
	played = 0.0
	read_at = -LUCK_EVERY
	pizzas = 0
	precinct_heat = 0
	public_shots_fired = 0
	fined = 0
	level_1_bumpers = true
	later_bumpers = false
	nightmare_stare_mode = false


## Everything worth keeping, as plain JSON values.
func to_save() -> Dictionary:
	return {
		"scrip": scrip, "tapes": tapes.duplicate(), "moves": moves.duplicate(), "gear": gear.duplicate(), "gloves": gloves, "decoys": decoys, "knockouts": knockouts,
		"favors": favors.duplicate(), "found": found.duplicate(), "riddle": riddle, "thoughts_had": _thoughts_had.duplicate(),
		"talks": talks.duplicate(true), "memories": memories.duplicate(), "clues": clues.duplicate(), "items": items.duplicate(), "met": met.duplicate(), "calls": calls.duplicate(),
		"zone": zone, "road": road, "weather": weather, "spots": spots.duplicate(true), "gone": gone.duplicate(true),
		"marks": marks.duplicate(), "gus_hunger": gus_hunger, "gus_fed_count": gus_fed_count, "gus_food": gus_food.duplicate(), "gus_in_pocket": gus_in_pocket,
		"gambling_scrip_earned": gambling_scrip_earned, "honest_scrip_earned": honest_scrip_earned, "shot_first_ledger": shot_first_ledger,
		"family_loyalty": family_loyalty, "lust_boss_advantage": lust_boss_advantage,
		"precinct_heat": precinct_heat, "public_shots_fired": public_shots_fired, "fined": fined, "armor": snappedf(armor, 0.1), "medkits": medkits, "luck": luck, "played": snappedf(played, 1.0), "read_at": snappedf(read_at, 1.0), "pizzas": pizzas,
		"health": snappedf(health, 0.1), "composure": snappedf(composure, 0.1), "seen_intro": seen_intro, "level_1_bumpers": level_1_bumpers, "later_bumpers": later_bumpers,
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
	road = bool(from.get("road", road))
	gus_hunger = float(from.get("gus_hunger", gus_hunger))
	health = float(from.get("health", health))
	gambling_scrip_earned = int(from.get("gambling_scrip_earned", gambling_scrip_earned))
	honest_scrip_earned = int(from.get("honest_scrip_earned", honest_scrip_earned))
	shot_first_ledger = int(from.get("shot_first_ledger", shot_first_ledger))
	family_loyalty = float(from.get("family_loyalty", family_loyalty))
	lust_boss_advantage = bool(from.get("lust_boss_advantage", lust_boss_advantage))
	composure = float(from.get("composure", composure))
	armor = float(from.get("armor", armor))
	medkits = mini(KITS, int(from.get("medkits", medkits)))
	luck = str(from.get("luck", luck))
	played = float(from.get("played", played))
	read_at = float(from.get("read_at", read_at))
	pizzas = int(from.get("pizzas", pizzas))
	precinct_heat = int(from.get("precinct_heat", precinct_heat))
	fined = int(from.get("fined", fined))
	public_shots_fired = int(from.get("public_shots_fired", public_shots_fired))
	gus_fed_count = int(from.get("gus_fed_count", gus_fed_count))
	gus_in_pocket = bool(from.get("gus_in_pocket", gus_in_pocket))
	# Somebody already halfway through the case doesn't need it introduced.
	seen_intro = bool(from.get("seen_intro", true))
	level_1_bumpers = bool(from.get("level_1_bumpers", level_1_bumpers))
	later_bumpers = bool(from.get("later_bumpers", later_bumpers))
	for list: Array in [[tapes, "tapes"], [moves, "moves"], [found, "found"], [_thoughts_had, "thoughts_had"],
			[memories, "memories"], [clues, "clues"], [items, "items"], [met, "met"], [marks, "marks"]]:
		(list[0] as Array).assign(_words(from.get(list[1], [])))
	for count: Array in [[gear, "gear"], [favors, "favors"], [gus_food, "gus_food"]]:
		var kept: Dictionary = from.get(count[1], {})
		for key: String in kept:
			(count[0] as Dictionary)[key] = int(kept[key])
	# A case from before there was a station in it. He has long since signed for the file.
	if not from.has("precinct_heat"):
		for step: String in ["briefed", "dossier", "signed_out"]:
			if not marks.has(step):
				marks.append(step)
	var said: Dictionary = from.get("talks", {})
	for person: String in said:
		talks[person] = (said[person] as Dictionary).duplicate(true)
	var rung: Dictionary = from.get("calls", {})
	for call_id: String in rung:
		calls[call_id] = str(rung[call_id])
	var stood: Dictionary = from.get("spots", {})
	for place: String in stood:
		spots[place] = (stood[place] as Array).duplicate()
	var taken: Dictionary = from.get("gone", {})
	for place: String in taken:
		gone[place] = _words(taken[place])


func _words(from: Array) -> Array:
	return from.map(func(word: Variant) -> String: return str(word))


## Done, once and for all.
func mark(id: String) -> void:
	if marks.has(id):
		return
	marks.append(id)
	marked.emit(id)
	SaveManager.save_soon()


## Three, and one more with a vest under the coat.
func health_bars() -> int:
	return MAX_HEALTH_BARS + (1 if has_mod("vest") else 0)


func bumpers() -> bool:
	return later_bumpers if zone == "new_marrow_creek" else level_1_bumpers


# ----------------------------------------------------------------------- Gus
func is_gus_hungry() -> bool:
	return gus_hunger >= GUS_HUNGRY


func find_gus_food(what: String) -> void:
	gus_food[what] = gus_food.get(what, 0) + 1
	gus_changed.emit()
	SaveManager.save_soon()


## The best thing he has on him. What was eaten, or "" if there was nothing, or nobody wanted it.
func feed_gus() -> String:
	if gus_hunger < 0.12:
		return ""
	for what: String in ["apple", "seeds"]:
		if gus_food.get(what, 0) > 0:
			gus_food[what] -= 1
			gus_hunger = maxf(0.0, gus_hunger - GUS_FOOD[what])
			gus_fed_count += 1
			gus_changed.emit()
			mark("gus_fed")
			return what
	return ""


func take_gus(along: bool) -> void:
	gus_in_pocket = along
	gus_changed.emit()
	if along:
		mark("gus_pocket")


## How fast Howard shakes things off. He can't settle while somebody small is waiting on him.
func composure_regen() -> float:
	return 0.35 if is_gus_hungry() else 1.0


func remember(what: String) -> void:
	if not memories.has(what):
		memories.append(what)


## Something for the board. What it does to a name is worked out from the clues.
func find_clue(id: String) -> void:
	if not clues.has(id):
		clues.append(id)
		noted.emit(id)
		SaveManager.save_soon()


func find_lead(id: String) -> void:
	find_clue(id)


func pocket(what: String) -> void:
	if not items.has(what):
		items.append(what)
		noted.emit(what)
		SaveManager.save_soon()


func meet(who: String) -> void:
	if not met.has(who):
		met.append(who)


## Whether something a question or a pocket needs is so. "tape:tape_bus", "item:mitten", "clue:harlan_card", "favor:manifest", "memory:luther_hook", "gear:lamp:2", or a word
## on its own: always, gloves, decoys.
func knows(need: String) -> bool:
	var what: PackedStringArray = need.split(":")
	match what[0]:
		"always": return true
		"gloves": return gloves
		"decoys": return decoys > 0
		"tape": return tapes.has(what[1])
		"item": return items.has(what[1])
		"clue": return clues.has(what[1])
		"memory": return memories.has(what[1])
		"favor": return favor(what[1]) == Favor.DONE
		"gear": return gear.get(what[1], 0) >= int(what[2])
	push_error("CaseState: nobody knows what '%s' is" % need)
	return false


## How far a name on the board has got: 0 nobody has said it, 1 active suspect, 2 cleared, 3 new lead. It only goes forward.
func stage_of(suspect: String) -> int:
	var out: int = 0
	for id: String in clues:
		if LoreDB.clues.has(id) and LoreDB.clues[id]["suspect"] == suspect:
			out = maxi(out, ["active", "cleared", "lead"].find(LoreDB.clues[id]["to"]) + 1)
	return out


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


## Found, or paid for something done.
func earn(amount: int) -> void:
	honest_scrip_earned += amount
	add_scrip(amount)


## Off a table. Only what he comes away with over his stake is counted as winning.
func win(paid: int, stake: int) -> void:
	var was: bool = feeds_gluttony()
	if paid > stake and luck in ["moon", "tower"]:
		paid = paid + MOON_PAYS if luck == "moon" else maxi(stake + 1, paid - ceili((paid - stake) * 0.5))
		luck = ""
	gambling_scrip_earned += maxi(0, paid - stake)
	add_scrip(paid)
	if feeds_gluttony() and not was:
		ledger_moved.emit("gluttony")


## The table has had it. The Wheel gives it straight back, once.
func lose(stake: int) -> void:
	if luck == "wheel":
		luck = ""
		add_scrip(stake)


func draw_card(card: String) -> void:
	luck = card
	read_at = played


## Whether the bottle has been living off him: past `gluttony_at` off the tables, and more than he has earned any other way.
func feeds_gluttony() -> bool:
	return gambling_scrip_earned >= int(LoreDB.ledger("gluttony_at")) and gambling_scrip_earned > honest_scrip_earned


func shoot_first() -> void:
	shot_first_ledger += 1
	ledger_moved.emit("shot_first")
	SaveManager.save_soon()


## What he has just said to somebody, by the id of the question. Most of it is only talk.
func answered(person: String, question: String) -> void:
	match "%s:%s" % [person, question]:
		"vera:flirt":
			family_loyalty = maxf(0.0, family_loyalty - 25.0)
			lust_boss_advantage = true
			ledger_moved.emit("family")
		"vera:home":
			family_loyalty = minf(100.0, family_loyalty + 20.0)
			ledger_moved.emit("family")


## The end of a set of lines from home, for how things stand: "", "_cold" or "_warm".
func home_is() -> String:
	return "_cold" if family_loyalty < LoreDB.ledger("family_cold") else ("_warm" if family_loyalty >= LoreDB.ledger("family_warm") else "")


func spend_scrip(amount: int) -> bool:
	if amount < 0 or scrip < amount:
		return false
	add_scrip(-amount)
	return true


func collect_tape(id: String) -> void:
	if tapes.has(id):
		return
	tapes.append(id)
	var level: String = LoreDB.tape(id).get("level", "street")
	var here: int = tapes_from(level)
	tape_collected.emit(id, here)
	if here >= TAPES_PER_LEVEL and MOVES.has(level):
		learn_move(MOVES[level])


## How many of a level's six he has.
func tapes_from(level: String) -> int:
	return LoreDB.level_tapes(level).filter(func(entry: Dictionary) -> bool: return tapes.has(entry["id"])).size()


## Whether there is any reason to drive out to the camp: two tapes, or somebody on the street who owes him one.
func road_is_open() -> bool:
	return road or tapes.size() >= ROAD_TAPES or favors.values().has(int(Favor.DONE))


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
	say_line(who, str(LoreDB.next_line(loop)["text"]))


## One line that has already been picked out, from a conversation.
func say_line(who: String, text: String) -> void:
	_last_line_at = _now()
	line_spoken.emit(who, text)


## Somebody's loop on the street. It waits its turn: nobody talks over anybody.
func say_if_quiet(loop: String) -> bool:
	if _now() - _last_line_at < LINE_GAP or VoiceBank.is_speaking():
		return false
	say(loop)
	return true


## Howard thinks a thing once.
func think_once(loop: String) -> void:
	if in_company or _thoughts_had.has(loop):
		return
	_thoughts_had.append(loop)
	say(loop)
	# The card in Gable's lock is Cross's, and he knows it.
	if loop == "rexall":
		find_clue("harlan_card")


## Whether he has had that one.
func thought(loop: String) -> bool:
	return _thoughts_had.has(loop)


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
