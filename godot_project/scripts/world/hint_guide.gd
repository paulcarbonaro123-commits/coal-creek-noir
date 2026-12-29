class_name HintGuide
extends Node
## Help that has to be asked for. When Howard has been put down four times, or has got nowhere for three and a half minutes, the payphone outside Gable's starts to
## ring, and a small amber matchbook comes up in the corner. Answering either way gets him one line from the night desk and a pencil mark on the map.
## Leaving it to ring costs nothing.

signal lit_changed(now: bool)

const KNOCKOUTS: int = 4
const STALL: float = 210.0

## Seconds since anything he is working on last moved.
var stall_seconds: float = 0.0
var lit: bool = false

var _howard: Howard
## She rings again after another four, and not after every one from then on.
var _rings_at: int = KNOCKOUTS


func _ready() -> void:
	CaseState.favor_changed.connect(func(_id: String) -> void: moved_on())
	CaseState.tape_collected.connect(func(_id: String, _count: int) -> void: moved_on())
	CaseState.move_learned.connect(func(_move: String) -> void: moved_on())
	CaseState.gear_evolved.connect(func(_gear: String, _version: int) -> void: moved_on())


func watch(howard: Howard) -> void:
	_howard = howard


## Something got done. Whatever she said last is out of date.
func moved_on() -> void:
	stall_seconds = 0.0
	CaseState.circled = Vector3.INF


func _process(delta: float) -> void:
	var stuck_on: String = objective()
	if stuck_on.is_empty():
		stall_seconds = 0.0
	elif _howard != null and not _howard.is_busy():
		stall_seconds += delta
	var now: bool = not stuck_on.is_empty() and (CaseState.knockouts >= _rings_at or stall_seconds >= STALL)
	if now != lit:
		lit = now
		lit_changed.emit(lit)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("hint") and lit and not _howard.is_busy():
		answer()


## One line, one pencil mark, and she's gone.
func answer() -> void:
	if not lit:
		return
	var id: String = objective()
	stall_seconds = 0.0
	_rings_at = CaseState.knockouts + KNOCKOUTS
	lit = false
	lit_changed.emit(false)
	CaseState.circled = where(id)
	SoundBank.play_flat("dry_fire", -10.0, 0.7)
	CaseState.say("hint_" + id)


## What he is stuck on: the end of a line of loops in LoreDB. The favor nearest to being paid comes first, then one that is open, then the watcher, then the tapes. Only what
## can be got on with from where he is.
func objective() -> String:
	for stage: CaseState.Favor in [CaseState.Favor.READY, CaseState.Favor.ASKED]:
		for id: String in CaseState.favors:
			if CaseState.favor(id) != stage or LoreDB.favors[id]["zone"] != CaseState.zone:
				continue
			if id == "riddles" and stage == CaseState.Favor.ASKED:
				return "riddle_%d" % CaseState.riddle
			return "%s_%s" % [id, "ready" if stage == CaseState.Favor.READY else "asked"]
	if CaseState.zone == "marrow_creek" and CaseState.tapes.size() >= CaseState.GLOVES_AT and not CaseState.gloves:
		return "trunk"
	for entry: Dictionary in LoreDB.level_tapes((get_parent() as Zone).level()):
		if not CaseState.tapes.has(entry["id"]):
			return str(entry["id"])
	return ""


## Where that is, from the thing itself, so moving it in the editor moves the mark.
func where(id: String) -> Vector3:
	var hub: Node = get_parent()
	const PEOPLE: Dictionary[String, String] = {"snowblower": "Stan", "manifest": "Luther", "drop": "Devin", "live": "Wes", "riddles": "Watcher", "lantern": "Nana", "hatchet": "Sawyer", "tube": "Ham", "book": "Ansel", "hubcap": "Clerk"}
	const THINGS: Dictionary[String, String] = {"snowblower_asked": "Favors/Carburetor", "manifest_asked": "Favors/Clipboard", "drop_asked": "Favors/GreaseTrap", "live_asked": "People/Lookout",
		"riddle_1": "Favors/StashUnderpass", "riddle_2": "Favors/StashBank", "riddle_3": "Favors/StashHopper", "trunk": "TrunkLockbox",
		"lantern_asked": "Favors/Lantern", "hatchet_asked": "Favors/Hatchet", "tube_asked": "Favors/Toolbox", "book_asked": "Favors/CountyHistory", "hubcap_asked": "Favors/Hubcap"}
	var path: String = THINGS.get(id, "")
	if id.ends_with("_ready"):
		path = "People/" + PEOPLE[id.trim_suffix("_ready")]
	elif id.begins_with("tape_"):
		for node: Node in hub.get_node("Tapes").get_children():
			if (node as Pickup).tape_id == id:
				return (node as Node3D).global_position
	var spot: Node3D = hub.get_node_or_null(path) as Node3D if not path.is_empty() else null
	return spot.global_position if spot != null else Vector3.INF
