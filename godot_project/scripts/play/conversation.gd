class_name Conversation
extends RefCounted
## One conversation with choices, as a state machine: src/world/talk.js in the browser version, line for line. No screen and no sound. DialogueDirector plays it.
## What is kept between visits is a small dictionary, so it can go in the save: where the next visit starts, and which answers are used up.

signal kept(memory: String)
signal clue_found(id: String)
signal lead_found(id: String)
signal handed_over(what: String)
## `walked` is true if Howard turned his back on it.
signal ended(walked: bool)

enum Phase { IDLE, SAYING, ASKING, OVER }

## Four keys, four things to say.
const MOST: int = 4

var phase: Phase = Phase.IDLE
var beat: String = ""

var _tree: Dictionary
var _who: String
## { at, asked, back_to, walked, given }
var _state: Dictionary
var _queue: Array[Dictionary] = []
var _pending: String = ""
var _has_pending: bool = false


func _init(tree: Dictionary, state: Dictionary) -> void:
	_tree = tree
	_who = str(tree["who"]).to_upper()
	_state = state
	if not _state.has("at"):
		_state["at"] = tree["start"]
	for list: String in ["asked", "given"]:
		if not _state.has(list):
			_state[list] = []


## Nothing left to talk about.
static func is_done(state: Dictionary) -> bool:
	return state.get("at", "-") == "" and not state.get("walked", false)


func line() -> Dictionary:
	return _queue[0] if not _queue.is_empty() else {}


func begin() -> bool:
	if phase == Phase.SAYING or phase == Phase.ASKING or is_done(_state):
		return false
	var back_to: String = _state.get("back_to", "")
	var walked: bool = _state.get("walked", false)
	_state["walked"] = false
	_state["back_to"] = ""
	if walked and not back_to.is_empty():
		# He left in the middle of a question. They pick up where he stood.
		beat = back_to
		_has_pending = false
		phase = Phase.SAYING
		_queue = []
		if _tree.has("back"):
			_queue.append({"who": _who, "text": _tree["back"]})
		else:
			_after()
		return true
	_enter(_state["at"])
	return true


## The line on screen is finished.
func next() -> void:
	if phase != Phase.SAYING:
		return
	_queue.pop_front()
	if _queue.is_empty():
		_after()


## What Howard can say now, four at most. Something he has only just found out goes in front, and the way out stays at the end.
func options() -> Array[Dictionary]:
	var open: Array[Dictionary] = []
	var way_out: Array[Dictionary] = []
	for reply: Dictionary in (_tree["beats"][beat] as Dictionary).get("replies", []):
		if reply.get("again", false):
			way_out.append(reply)
		elif not (_state["asked"] as Array).has("%s:%s" % [beat, reply["text"]]):
			open.append(reply)
	open.resize(mini(open.size(), MOST - mini(way_out.size(), MOST)))
	open.append_array(way_out)
	return open


func choose(i: int) -> bool:
	var offered: Array[Dictionary] = options()
	if phase != Phase.ASKING or i < 0 or i >= offered.size():
		return false
	var reply: Dictionary = offered[i]
	(_state["asked"] as Array).append("%s:%s" % [beat, reply["text"]])
	_effects(reply)
	_queue = [{"who": "HOWARD", "text": reply["text"]}]
	_pending = reply.get("to", "")
	_has_pending = true
	phase = Phase.SAYING
	return true


## He turns and goes. What they say to his back, or "".
func leave() -> String:
	if phase != Phase.SAYING and phase != Phase.ASKING:
		return ""
	# In the middle of a question they wait for him there. In the middle of a sentence they start it again.
	_state["back_to"] = beat if phase == Phase.ASKING else ""
	if phase == Phase.SAYING:
		_state["at"] = _pending if _has_pending else beat
	_state["walked"] = true
	phase = Phase.IDLE
	_queue.clear()
	_has_pending = false
	ended.emit(true)
	return _tree.get("left", "")


func _effects(of: Dictionary) -> void:
	if of.has("keep"):
		kept.emit(of["keep"])
	if of.has("lead"):
		lead_found.emit(of["lead"])
	for id: String in of.get("clues", []):
		clue_found.emit(id)
	if of.has("gives") and not (_state["given"] as Array).has(of["gives"]):
		(_state["given"] as Array).append(of["gives"])
		handed_over.emit(of["gives"])


func _enter(to: String) -> void:
	beat = to
	_has_pending = false
	var now: Dictionary = _tree["beats"][to]
	_effects(now)
	_queue = []
	for said: Variant in now.get("say", []):
		if said is Dictionary:
			_queue.append({"who": str((said as Dictionary)["who"]).to_upper(), "text": (said as Dictionary)["text"]})
		else:
			_queue.append({"who": _who, "text": said})
	phase = Phase.SAYING
	if _queue.is_empty():
		_after()


func _after() -> void:
	if _has_pending:
		var to: String = _pending
		_has_pending = false
		if to.is_empty():
			_finish("")
		else:
			_enter(to)
		return
	var now: Dictionary = _tree["beats"][beat]
	if not options().is_empty():
		phase = Phase.ASKING
	elif now.has("next"):
		_enter(now["next"])
	else:
		_finish(now.get("then", ""))


func _finish(then: String) -> void:
	phase = Phase.OVER
	_state["at"] = then
	ended.emit(false)
