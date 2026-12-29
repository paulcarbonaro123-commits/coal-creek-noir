class_name DialogueDirector
extends Node
## Runs a conversation: who is talking, how long a line stays up, what Howard can say, and what comes of it. The lines are said through CaseState like any others, so
## they have a voice and a subtitle. Somebody with a written conversation has it first. After that they have favors and small talk, and anything Howard has since
## found out that is worth asking them about.

signal finished(person: String, walked: bool)

## What handing something over does. Everything goes in his pockets.
const EVIDENCE: String = "evidence"

var talking_to: String = ""

var _howard: Howard
var _box: ConversationBox
var _talk: Conversation = null
var _left: float = 0.0


func watch(howard: Howard, box: ConversationBox) -> void:
	_howard = howard
	_box = box
	add_to_group(&"director")
	box.chosen.connect(_on_chosen)
	box.hurried.connect(_hurry)
	box.walked_away.connect(walk_away)


static func of(tree: SceneTree) -> DialogueDirector:
	return tree.get_first_node_in_group(&"director") as DialogueDirector


func is_talking() -> bool:
	return _talk != null


## The short name somebody's conversation is filed under: luther, for luther_gaines. "" if there isn't one.
static func filed_under(character_id: String) -> String:
	var short: String = character_id.get_slice("_", 0)
	return short if LoreDB.talks.has(short) else ""


## Whether they have a written conversation that isn't over.
static func has_talk(person: String) -> bool:
	return LoreDB.talks.has(person) and not Conversation.is_done(CaseState.talks.get(person, {}))


## What he knows now that he could ask them about, and hasn't.
static func has_evidence(person: String) -> bool:
	return not _questions(person).is_empty()


static func _questions(person: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var asked: Array = (CaseState.talks.get("%s_%s" % [person, EVIDENCE], {}) as Dictionary).get("asked", [])
	for question: Dictionary in LoreDB.evidence.get(person, []):
		if asked.has("ask:%s" % question["ask"]):
			continue
		if (question["needs"] as Array).all(func(need: String) -> bool: return CaseState.knows(need)):
			out.append(question)
	return out


func begin(person: String) -> bool:
	return _start(person, LoreDB.talks[person], CaseState.talks.get_or_add(person, {})) if has_talk(person) else false


## The same machine, on a tree made for the occasion.
func begin_evidence(person: String) -> bool:
	var open: Array[Dictionary] = _questions(person)
	if open.is_empty():
		return false
	var replies: Array[Dictionary] = []
	var beats: Dictionary = {"ask": {"replies": replies}}
	for question: Dictionary in open:
		replies.append({"text": question["ask"], "to": question["id"]})
		beats[question["id"]] = {"say": question["say"], "next": "ask"}
		if not str(question["lead"]).is_empty():
			beats[question["id"]]["lead"] = "%s_%s" % [person, question["id"]]
		if question["id"] == "mitten" and person == "wes":
			beats[question["id"]]["gives"] = "mitten"
	var state: Dictionary = CaseState.talks.get_or_add("%s_%s" % [person, EVIDENCE], {})
	state["at"] = "ask"
	return _start(person, {"who": person, "start": "ask", "left": (LoreDB.talks[person] as Dictionary).get("left", ""), "beats": beats}, state)


func _start(person: String, tree: Dictionary, state: Dictionary) -> bool:
	if _talk != null or _howard.is_busy():
		return false
	_talk = Conversation.new(tree, state)
	_talk.kept.connect(CaseState.remember)
	_talk.clue_found.connect(CaseState.find_clue)
	_talk.lead_found.connect(CaseState.find_lead)
	_talk.handed_over.connect(CaseState.pocket)
	if not _talk.begin():
		_talk = null
		return false
	talking_to = person
	CaseState.meet(person)
	CaseState.in_company = true
	_howard.hold(true)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_box.open()
	_show()
	return true


func _process(delta: float) -> void:
	if _talk == null or _talk.phase != Conversation.Phase.SAYING:
		return
	_left -= delta
	if _left <= 0.0:
		_talk.next()
		_show()


## E, Enter or a click: yes, yes, go on.
func _hurry() -> void:
	if _talk != null and _talk.phase == Conversation.Phase.SAYING:
		_left = minf(_left, 0.05)


func _on_chosen(i: int) -> void:
	var offered: Array[Dictionary] = _talk.options() if _talk != null else ([] as Array[Dictionary])
	if _talk != null and _talk.choose(i):
		CaseState.answered(talking_to, offered[i].get("to", ""))
		SoundBank.play_flat("paper", -22.0, 1.5)
		_show()


func walk_away() -> void:
	if _talk == null:
		return
	var parting: String = _talk.leave()
	var who: String = talking_to.to_upper()
	_close(true)
	if not parting.is_empty():
		CaseState.say_line(who, parting)


func _show() -> void:
	match _talk.phase:
		Conversation.Phase.SAYING:
			var line: Dictionary = _talk.line()
			_left = VoiceBank.seconds(line["who"], line["text"]) - 0.2
			_box.listen()
			CaseState.say_line(line["who"], line["text"])
		Conversation.Phase.ASKING:
			var words: PackedStringArray = PackedStringArray()
			for reply: Dictionary in _talk.options():
				words.append(reply["text"])
			_box.ask(words)
		_:
			_close(false)


func _close(walked: bool) -> void:
	var person: String = talking_to
	_talk = null
	talking_to = ""
	_box.close()
	if walked:
		VoiceBank.hush()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	CaseState.in_company = false
	_howard.hold(false)
	SaveManager.save_soon()
	finished.emit(person, walked)
