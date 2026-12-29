class_name FlipPhone
extends CanvasLayer
## Howard's phone, three years out of date, bottom right. C opens it, answers it and hangs it up. Somebody rings when something has happened. If it rings out it is a missed
## call, and ringing back gets the same conversation. He can walk about with it to his ear. The lines are said through CaseState, like everybody's.

enum Mode { SHUT, RINGING, MENU, CALL }

const RINGS_FOR: float = 18.0
## Nobody rings twice in this long.
const BETWEEN: float = 40.0
## Long enough to get out of the car.
const FIRST: float = 14.0
const NAMES: Array[String] = ["Alexandra Suarez", "Miles Novak", "Jess O'Connell", "Captain Stokes"]
const VOICES: Array[String] = ["alexandra_suarez", "maya_roarke", "miles_novak", "jess_oconnell", "captain"]
const CAPTAIN: String = "Captain Stokes"
const OPEN_AT: float = 0.0
const DOWN: float = 330.0

var mode: Mode = Mode.SHUT
## The call that is ringing or being had: an id in LoreDB.calls, or "" when it was Howard who rang.
var call_id: String = ""

var _howard: Howard
var _hud: Hud
var _guide: HintGuide
var _body: Handset
var _up: float = 0.0
var _left: float = 0.0
var _quiet: float = FIRST
var _with: String = ""
var _mouths: Array[VoiceBox] = []


func watch(howard: Howard, hud: Hud, guide: HintGuide) -> void:
	_howard = howard
	_hud = hud
	_guide = guide
	for id: String in VOICES:
		var mouth: VoiceBox = VoiceBox.give(howard, id, 1.65)
		mouth.bus = &"Phone"
		mouth.at_the_ear()
		mouth.on = false
		_mouths.append(mouth)


func _ready() -> void:
	layer = 7
	_body = Handset.new()
	add_child(_body)


func is_open() -> bool:
	return mode != Mode.SHUT


func _process(delta: float) -> void:
	_up = move_toward(_up, 1.0 if is_open() else 0.0, delta / 0.22)
	_body.up = smoothstep(0.0, 1.0, _up)
	match mode:
		Mode.SHUT:
			_quiet -= delta
			if _quiet <= 0.0 and not _howard.is_busy():
				_quiet = 1.0
				var next: String = _who_would_ring()
				if not next.is_empty():
					ring(next)
		Mode.RINGING:
			_left -= delta
			if fmod(_left, 3.0) < delta:
				SoundBank.play_flat("phone_buzz", -12.0)
			if _left <= 0.0:
				CaseState.calls[call_id] = "missed"
				_shut()
		Mode.CALL:
			# It's over when the last line is.
			if not _hud.has_lines():
				_left -= delta
				if _left <= 0.0:
					_shut()
	_body.show_state(self)


## The first call whose moment has come, in the order the vault has them.
func _who_would_ring() -> String:
	for entry: Dictionary in LoreDB.calls:
		if not CaseState.calls.has(entry["id"]) and _is_time(entry["when"]):
			return entry["id"]
	return ""


func _is_time(when: String) -> bool:
	var what: PackedStringArray = when.split(":")
	match what[0]:
		"start": return true
		# Only when something rings it on purpose: see PublicPeace.
		"asked": return false
		"tapes": return CaseState.tapes.size() >= int(what[1])
		"clues": return CaseState.clues.size() >= int(what[1])
		"knockouts": return CaseState.knockouts >= int(what[1])
		"zone": return CaseState.zone == what[1]
		"fed": return CaseState.gus_fed_count >= int(what[1])
	push_error("FlipPhone: no idea when '%s' is" % when)
	return false


func ring(id: String) -> void:
	call_id = id
	mode = Mode.RINGING
	_left = RINGS_FOR
	_with = _entry(id)["from"]


static func _entry(id: String) -> Dictionary:
	for entry: Dictionary in LoreDB.calls:
		if entry["id"] == id:
			return entry
	return {}


## C.
func press() -> void:
	match mode:
		Mode.SHUT:
			mode = Mode.MENU
			SoundBank.play_flat("dry_fire", -20.0, 1.4)
		Mode.RINGING: answer()
		Mode.MENU: _shut()
		Mode.CALL: hang_up()


func answer() -> void:
	if mode != Mode.RINGING:
		return
	_talk("call_" + call_id)


## 1 to 4. A missed call comes first. Otherwise it's how he's getting on, and what they make of it.
func dial(contact: int) -> void:
	if mode != Mode.MENU or contact < 0 or contact >= NAMES.size():
		return
	_with = NAMES[contact]
	for entry: Dictionary in LoreDB.calls:
		if _with != CAPTAIN and entry["from"] == _with and CaseState.calls.get(entry["id"], "") == "missed":
			call_id = entry["id"]
			_talk("call_" + call_id)
			return
	call_id = ""
	var loop: String = "dial_" + _with.get_slice(" ", 0).to_lower()
	if _with == CAPTAIN:
		loop = "dial_captain" + ("_hot" if CaseState.precinct_heat > 1 else "")
	elif not LoreDB.has_loop(loop):
		loop += "_" + _stuck_on()
	_talk(loop)


func missed(contact: int) -> bool:
	# She has already had her say about the glass. A missed one of hers isn't kept.
	return NAMES[contact] != CAPTAIN and LoreDB.calls.any(func(entry: Dictionary) -> bool: return entry["from"] == NAMES[contact] and CaseState.calls.get(entry["id"], "") == "missed")


func hang_up() -> void:
	if mode == Mode.CALL:
		_hud.stop_lines()
	_shut()


func _stuck_on() -> String:
	var now: String = _guide.objective()
	if now.is_empty() or now == "trunk":
		return "idle"
	return "tape" if now.begins_with("tape_") else "favor"


## Home knows. If there is another way of saying it for how things stand, that's what he gets.
func _as_things_stand(loop: String) -> String:
	if _with != NAMES[0]:
		return loop
	var other: String = loop + CaseState.home_is()
	return other if LoreDB.has_loop(other) else loop


func _talk(wanted: String) -> void:
	var loop: String = _as_things_stand(wanted)
	mode = Mode.CALL
	_left = 1.2
	for mouth: VoiceBox in _mouths:
		mouth.on = true
	if not call_id.is_empty():
		CaseState.calls[call_id] = "taken"
		SaveManager.save_soon()
	for line: Dictionary in LoreDB.all_lines(loop):
		if line["who"] != "HOWARD":
			CaseState.meet(str(line["who"]).to_lower())
	SoundBank.play_flat("dry_fire", -18.0, 1.2)
	CaseState.say_all(loop)


func _shut() -> void:
	mode = Mode.SHUT
	for mouth: VoiceBox in _mouths:
		mouth.on = false
	call_id = ""
	_quiet = BETWEEN
	SoundBank.play_flat("dry_fire", -20.0, 1.0)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("phone") and (is_open() or not _howard.is_busy()):
		get_viewport().set_input_as_handled()
		press()
	elif mode == Mode.MENU:
		for i: int in NAMES.size():
			if event.is_action_pressed("choice_%d" % (i + 1)):
				get_viewport().set_input_as_handled()
				dial(i)
				return
		if event.is_action_pressed("pause"):
			get_viewport().set_input_as_handled()
			_shut()


class Handset:
	extends Control
	## A clamshell with a crack from corner to corner.

	const WIDE: float = 196.0
	const SHELL: Color = Color("23262b")
	const SCREEN: Color = Color("20342f")
	const GLOW: Color = Color("9fc7a4")

	var up: float = 0.0

	var _title: String = ""
	var _rows: PackedStringArray = PackedStringArray()
	var _foot: String = ""
	var _time: float = 0.0
	var _buzzing: bool = false

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
		size = Vector2(WIDE, 330)

	func show_state(phone: FlipPhone) -> void:
		_buzzing = phone.mode == FlipPhone.Mode.RINGING
		_rows.clear()
		match phone.mode:
			FlipPhone.Mode.RINGING:
				_title = phone._with
				_rows.append("calling")
				_foot = "[C] Answer"
			FlipPhone.Mode.MENU:
				_title = "8:52 PM   one bar"
				for i: int in FlipPhone.NAMES.size():
					_rows.append("[%d] %s%s" % [i + 1, FlipPhone.NAMES[i], "  *" if phone.missed(i) else ""])
				_foot = "[C] Close"
			FlipPhone.Mode.CALL:
				_title = phone._with
				_rows.append("connected")
				_foot = "[C] Hang up"
		visible = up > 0.0

	func _process(delta: float) -> void:
		_time += delta
		var shake: float = sin(_time * 70.0) * 2.0 if _buzzing and fmod(_time, 3.0) < 1.1 else 0.0
		position = get_viewport_rect().size - Vector2(WIDE + 110.0 - shake, 344.0 * up)
		if visible:
			queue_redraw()

	func _draw() -> void:
		var font: Font = get_theme_default_font()
		draw_rect(Rect2(Vector2(4, 5), Vector2(WIDE, 330)), Color(0, 0, 0, 0.4))
		for half: Rect2 in [Rect2(0, 0, WIDE, 176), Rect2(0, 184, WIDE, 170)]:
			draw_rect(half, SHELL)
			draw_rect(half.grow(-3), SHELL.lightened(0.07), false, 1.5)
		draw_rect(Rect2(18, 176, WIDE - 36, 8), SHELL.darkened(0.4))
		var screen: Rect2 = Rect2(14, 18, WIDE - 28, 142)
		draw_rect(screen, SCREEN)
		draw_string(font, Vector2(22, 40), _title, HORIZONTAL_ALIGNMENT_LEFT, WIDE - 44, 14, GLOW)
		draw_line(Vector2(22, 47), Vector2(WIDE - 22, 47), Color(GLOW, 0.4), 1.0)
		for i: int in _rows.size():
			draw_string(font, Vector2(22, 67 + i * 18), _rows[i], HORIZONTAL_ALIGNMENT_LEFT, WIDE - 40, 13, Color(GLOW, 0.9))
		draw_string(font, Vector2(22, 152), _foot, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("e0b070"))
		# The crack.
		draw_polyline(PackedVector2Array([Vector2(14, 126), Vector2(62, 98), Vector2(96, 92), Vector2(134, 60), Vector2(WIDE - 14, 26)]), Color(0.85, 0.95, 0.9, 0.22), 1.2, true)
		for key: int in 12:
			draw_rect(Rect2(24 + (key % 3) * 52, 204 + (key / 3) * 30, 44, 22), SHELL.lightened(0.14))
