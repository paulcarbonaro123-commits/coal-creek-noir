class_name CaseSpine
extends Node
## The case itself, one step after another: LoreDB.spine has the words, and CaseState.marks has what is done. Steps can be done early or out of order, and then they are
## simply behind him. The strip along the top says what the open one is. `where` is for the tests.

signal step_changed(step: Dictionary)

const LOOKS_EVERY: float = 0.3
## How many people make a canvass.
const PEOPLE: int = 2
const ON_THE_PHONE: Array[String] = ["alexandra", "maya", "miles", "jess", "captain"]
## Step to node, from the top of the hub. The rest are worked out in `where`.
const PLACES: Dictionary[String, String] = {"briefed": "People/Captain", "dossier": "CaseFile", "signed_out": "WaysOut/Door", "coffee": "HonorBox", "password": "SnugDoor", "safe": "LocalSafe", "cage": "Lockup/CageLock", "gus_pocket": "GusHabitat", "wires": "Lockup/Vent", "lockup": "Lockup/Door", "foreman": "People/Foreman", "ledger": "Lockup/Ledger", "chat": "People/Gamer"}

## The step on the strip now, or {} when there's nothing left.
var step: Dictionary = {}

var _howard: Howard
var _wait: float = 0.0


func watch(howard: Howard) -> void:
	_howard = howard


static func is_done(id: String) -> bool:
	match id:
		"canvass": return CaseState.met.filter(func(who: String) -> bool: return not ON_THE_PHONE.has(who)).size() >= PEOPLE
		"gus_pocket": return CaseState.gus_in_pocket or CaseState.marks.has("wires")
	return CaseState.marks.has(id)


## The first thing that isn't done. {} once all of it is.
static func current() -> Dictionary:
	for entry: Dictionary in LoreDB.spine:
		if not is_done(entry["id"]):
			return entry
	return {}


func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = LOOKS_EVERY
	var now: Dictionary = current()
	if now.get("id", "") != step.get("id", ""):
		step = now
		step_changed.emit(step)


## Where that is, in the world, or INF.
func where() -> Vector3:
	var id: String = step.get("id", "")
	var hub: Node = get_parent()
	match id:
		"": return Vector3.INF
		"canvass": return _nearest(hub.get_node("People").get_children().filter(func(n: Node) -> bool: return n is StreetNPC and not CaseState.met.has((n as StreetNPC).tag().to_lower()) and (n as Node3D).global_position.y < 2.0 and (n as Node3D).global_position.y > -1.0))
		"gus_fed":
			if CaseState.gus_food.values().any(func(count: int) -> bool: return count > 0) or not CaseState.marks.has("gus_note"):
				return _spot("GusHabitat")
			return _nearest(hub.get_node("GusFood").get_children().filter(func(n: Node) -> bool: return not n.is_queued_for_deletion()) + [hub.get_node("HonorBox")])
		"wires": return GusCrawl.MOUTH
		# Her first, and then the shelf.
		"record": return _spot("Records" if (CaseState.talks.get("vera", {}) as Dictionary).get("at", "-") == "" else "People/Vera")
	return _spot(PLACES.get(id, ""))


func _spot(path: String) -> Vector3:
	var thing: Node3D = get_parent().get_node_or_null(path) as Node3D if not path.is_empty() else null
	return thing.global_position if thing != null else Vector3.INF


func _nearest(things: Array) -> Vector3:
	var best: Vector3 = Vector3.INF
	for thing: Node3D in things:
		if best == Vector3.INF or _howard.global_position.distance_squared_to(thing.global_position) < _howard.global_position.distance_squared_to(best):
			best = thing.global_position
	return best
