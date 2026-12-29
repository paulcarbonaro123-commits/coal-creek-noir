class_name CaseNotepad
extends CanvasLayer
## Howard's reporter's pad, on N or Tab, with a microcassette machine beside it. Four pages: tapes, people, leads, pockets. The street keeps going while he reads.
## A, D or 1 to 4 turn to a page, W and S move down it, E does the obvious thing: plays the tape, or looks at what is in his hand.

enum Page { TAPES, PEOPLE, LEADS, POCKETS }

const PAGES: Array[String] = ["TAPES", "PEOPLE", "LEADS", "POCKETS"]
const STAMPS: Array[String] = ["", "ACTIVE SUSPECT", "CLEARED / RED HERRING", "NEW LEAD"]
const PAPER: Color = Color("d9cfae")
const INK: Color = Color("26304a")
const FADED: Color = Color("7d7663")
const RED: Color = Color("8c2f22")
const TAPES_IN_ALL: int = 18

var opened: bool = false
var page: Page = Page.TAPES
var row: int = 0
## What is on this page, top to bottom: { title, note, color, id }. An id of "" can't be picked.
var rows: Array[Dictionary] = []

var _howard: Howard
var _hud: Hud
var _pad: Control
var _tabs: Array[Button] = []
var _list: VBoxContainer
var _scroll: ScrollContainer
var _note: Label
var _deck: Deck
var _slide: float = 0.0


func watch(howard: Howard, hud: Hud) -> void:
	_howard = howard
	_hud = hud


func _ready() -> void:
	layer = 8
	visible = false
	var shade: ColorRect = ColorRect.new()
	shade.color = Color(0.01, 0.01, 0.012, 0.5)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	_pad = Control.new()
	_pad.set_anchors_preset(Control.PRESET_CENTER)
	add_child(_pad)
	var sheet: Sheet = Sheet.new()
	sheet.position = Vector2(-560, -390)
	sheet.size = Vector2(700, 790)
	_pad.add_child(sheet)
	var strip: HBoxContainer = HBoxContainer.new()
	strip.position = Vector2(-506, -322)
	strip.size.x = 610
	strip.add_theme_constant_override("separation", 6)
	_pad.add_child(strip)
	for i: int in PAGES.size():
		var tab: Button = Button.new()
		tab.text = "%d  %s" % [i + 1, PAGES[i]]
		tab.flat = true
		tab.focus_mode = Control.FOCUS_NONE
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tab.add_theme_font_size_override("font_size", 17)
		tab.pressed.connect(turn_to.bind(i))
		strip.add_child(tab)
		_tabs.append(tab)
	_scroll = ScrollContainer.new()
	_scroll.position = Vector2(-506, -276)
	_scroll.size = Vector2(610, 540)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_pad.add_child(_scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 4)
	_scroll.add_child(_list)
	_note = Label.new()
	_note.position = Vector2(-506, 276)
	_note.size = Vector2(610, 84)
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_note.add_theme_font_size_override("font_size", 17)
	_note.add_theme_color_override("font_color", INK)
	_pad.add_child(_note)
	_deck = Deck.new()
	_deck.position = Vector2(190, -230)
	_deck.size = Vector2(350, 440)
	_pad.add_child(_deck)


func toggle() -> void:
	opened = not opened
	visible = opened
	_howard.hold(opened)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if opened else Input.MOUSE_MODE_CAPTURED
	SoundBank.play_flat("paper", -9.0, 1.15 if opened else 1.35)
	if opened:
		_slide = 1.0
		var room: Vector2 = get_viewport().get_visible_rect().size
		_pad.scale = Vector2.ONE * minf(1.25, minf(room.x / 1200.0, room.y / 840.0))
		turn_to(page)


func turn_to(to: int) -> void:
	page = wrapi(to, 0, PAGES.size()) as Page
	row = 0
	SoundBank.play_flat("paper", -18.0, 1.5)
	_write()


## Down the page, past anything that is only a heading.
func move(by: int) -> void:
	for i: int in rows.size():
		row = wrapi(row + by, 0, rows.size())
		if not str(rows[row]["id"]).is_empty():
			break
	_mark()


func pick() -> void:
	if rows.is_empty() or str(rows[row]["id"]).is_empty():
		return
	match page:
		Page.TAPES: play(rows[row]["id"])
		Page.POCKETS:
			_note.text = rows[row]["note"]
			CaseState.say_line("HOWARD", rows[row]["note"])
		_: _note.text = rows[row]["note"]


## In it goes. It plays on when he puts the pad away, and pressing it again stops it.
func play(id: String) -> void:
	if not CaseState.tapes.has(id):
		return
	SoundBank.play_flat("cassette", -4.0)
	if _hud.playing == id:
		_hud.stop_lines()
	else:
		CaseState.tape_played.emit(id)


func _process(delta: float) -> void:
	_deck.line = _hud.line if _hud != null else {}
	_deck.tape = LoreDB.tape(_hud.playing) if _hud != null and not _hud.playing.is_empty() else {}
	if not opened:
		return
	_slide = move_toward(_slide, 0.0, delta / 0.18)
	var room: Vector2 = get_viewport().get_visible_rect().size
	_pad.position = room * 0.5 + Vector2(0, _slide * _slide * 220.0)
	_pad.rotation = -0.008


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("notepad") and (opened or not _howard.is_busy()):
		get_viewport().set_input_as_handled()
		toggle()
		return
	if not opened:
		return
	if event.is_action_pressed("pause") or event.is_action_pressed("walk_away"):
		toggle()
	elif event.is_action_pressed("move_left"):
		turn_to(page - 1)
	elif event.is_action_pressed("move_right"):
		turn_to(page + 1)
	elif event.is_action_pressed("move_forward"):
		move(-1)
	elif event.is_action_pressed("move_back"):
		move(1)
	elif event.is_action_pressed("interact") or event.is_action_pressed("ui_accept"):
		pick()
	else:
		for i: int in PAGES.size():
			if event.is_action_pressed("choice_%d" % (i + 1)):
				turn_to(i)
				get_viewport().set_input_as_handled()
		return
	get_viewport().set_input_as_handled()


# ------------------------------------------------------------- what he wrote
func _write() -> void:
	rows.clear()
	match page:
		Page.TAPES: _tapes()
		Page.PEOPLE: _people()
		Page.LEADS: _leads()
		Page.POCKETS: _pockets()
	for old: Node in _list.get_children():
		old.queue_free()
	for i: int in rows.size():
		var line: Button = Button.new()
		line.flat = true
		line.focus_mode = Control.FOCUS_NONE
		line.alignment = HORIZONTAL_ALIGNMENT_LEFT
		line.text = rows[i]["title"]
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		line.add_theme_font_size_override("font_size", 14 if str(rows[i]["id"]).is_empty() else 17)
		for state: String in ["font_color", "font_hover_color", "font_pressed_color"]:
			line.add_theme_color_override(state, rows[i]["color"])
		line.pressed.connect(func() -> void:
			row = i
			_mark()
			pick())
		_list.add_child(line)
	for i: int in _tabs.size():
		for state: String in ["font_color", "font_hover_color", "font_pressed_color"]:
			_tabs[i].add_theme_color_override(state, RED if i == page else FADED)
	if not rows.is_empty() and str(rows[0]["id"]).is_empty():
		move(1)
	_mark()


func _mark() -> void:
	var lines: Array[Node] = _list.get_children().filter(func(n: Node) -> bool: return not n.is_queued_for_deletion())
	for i: int in lines.size():
		var words: String = rows[i]["title"]
		(lines[i] as Button).text = ("> " + words) if i == row and not str(rows[i]["id"]).is_empty() else words
	if rows.is_empty():
		_note.text = ""
		return
	_note.text = rows[row]["note"]
	if row < lines.size():
		_scroll.ensure_control_visible.call_deferred(lines[row])


func _add(title: String, note: String = "", id: String = "", color: Color = INK) -> void:
	rows.append({"title": title, "note": note, "id": id, "color": color})


func _tapes() -> void:
	_add("%d of %d. [E] plays one, and plays on if I put this away." % [CaseState.tapes.size(), TAPES_IN_ALL], "", "", FADED)
	for entry: Dictionary in LoreDB.tapes:
		var number: int = int(entry["number"])
		if CaseState.tapes.has(entry["id"]):
			var ribbon: String = entry["ribbon"]
			_add("%02d  %s" % [number, entry["title"]], "%s ribbon. Ledger number %d." % [ribbon.capitalize(), int(entry["ledger"])], entry["id"], (CassetteToast.RIBBONS.get(ribbon, INK) as Color).darkened(0.35))
		else:
			_add("%02d  ........" % number, "", "", Color(FADED, 0.6))


func _people() -> void:
	_add("SUSPECTS", "", "", FADED)
	var named: bool = false
	for id: String in LoreDB.board:
		var stage: int = CaseState.stage_of(id)
		if stage == 0:
			continue
		named = true
		var found: PackedStringArray = PackedStringArray()
		for clue: String in CaseState.clues:
			if LoreDB.clues.has(clue) and LoreDB.clues[clue]["suspect"] == id:
				found.append(LoreDB.clues[clue]["text"])
		_add("%s    %s" % [LoreDB.board[id]["name"], STAMPS[stage]], "%s. %s" % [LoreDB.board[id]["who"], " ".join(found)], id, RED)
	if not named:
		_add("Nobody yet.", "", "", FADED)
	_add("PEOPLE", "", "", FADED)
	var known: Array[String] = ["howard"]
	known.append_array(CaseState.met)
	for id: String in LoreDB.field_notes:
		if known.has(id.get_slice("_", 0)):
			var person: Dictionary = LoreDB.character(id)
			_add("%s    %s" % [person["name"], person["job"]], LoreDB.field_notes[id], id)


func _leads() -> void:
	# What he was sent out to do, until it's done.
	if CaseState.marks.has("dossier") and not CaseState.marks.has("world_1"):
		_add("THE JOB", "", "", FADED)
		_add("%s." % LoreDB.briefing["job"], "%s. %s. %s." % [LoreDB.briefing["who"], LoreDB.briefing["where"], LoreDB.briefing["when"]], "job")
	_add("OWED", "", "", FADED)
	var margin: Array[PackedStringArray] = FavorBook.margin()
	for note: PackedStringArray in margin:
		_add("%s  (%s)" % [note[0], note[1]], note[2], note[0])
	if margin.is_empty():
		_add("Nothing, tonight.", "", "", FADED)
	_add("LEADS", "", "", FADED)
	var any: bool = false
	for id: String in CaseState.clues:
		if LoreDB.leads.has(id):
			any = true
			var words: String = LoreDB.leads[id]
			_add(words, words, id)
	if not any:
		_add("People haven't told me anything I'd write down.", "", "", FADED)
	var settled: PackedStringArray = PackedStringArray()
	for id: String in LoreDB.favors:
		if CaseState.favor(id) == CaseState.Favor.DONE:
			settled.append(LoreDB.favors[id]["title"])
	if not settled.is_empty():
		_add("SETTLED", "", "", FADED)
		_add(", ".join(settled), "", "", FADED)


func _pockets() -> void:
	for thing: Dictionary in LoreDB.pockets:
		if CaseState.knows(thing["when"]):
			_add(thing["name"] if thing["id"] != "decoys" else "%s  (%d)" % [thing["name"], CaseState.decoys], thing["line"], thing["id"])


class Sheet:
	extends Control
	## Ruled paper on a wire, with a coffee ring, and small squares in the corner where somebody was watching the pen.

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		for leaf: int in 3:
			draw_rect(Rect2(Vector2(8 - leaf * 3, 14 - leaf * 4), size), CaseNotepad.PAPER.darkened(0.3 - leaf * 0.12))
		draw_rect(Rect2(Vector2.ZERO, size), CaseNotepad.PAPER)
		for i: int in 24:
			var y: float = 118.0 + i * 27.0
			draw_line(Vector2(20, y), Vector2(size.x - 20, y), Color(0.35, 0.45, 0.6, 0.2), 1.0)
		draw_line(Vector2(46, 40), Vector2(46, size.y - 12), Color(0.7, 0.3, 0.3, 0.3), 1.0)
		for i: int in 22:
			var x: float = 26.0 + i * 31.0
			draw_circle(Vector2(x, 24), 5.0, Color(0.05, 0.05, 0.06, 0.85), true, -1.0, true)
			draw_arc(Vector2(x, 8), 13.0, PI * 0.35, PI * 1.9, 18, Color("8b8f94"), 2.6, true)
		draw_arc(Vector2(size.x - 96, size.y - 116), 46, 0.4, 5.9, 48, Color(0.35, 0.2, 0.08, 0.16), 6.0, true)
		for i: int in 5:
			draw_rect(Rect2(Vector2(60 + i * 17, size.y - 30 - (i % 2) * 5), Vector2(10, 10)), Color(CaseNotepad.INK, 0.35), false, 1.2)


class Deck:
	extends Control
	## The machine. While a tape is in it the reels turn, one faster than the other, and it hums.

	## The tape playing, or empty.
	var tape: Dictionary = {}
	## What it is saying: { who, text }.
	var line: Dictionary = {}
	var spin: float = 0.0

	var _hum: AudioStreamPlayer
	var _was: String = ""

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		_hum = AudioStreamPlayer.new()
		_hum.stream = SoundBank.stream("tape_hum")
		_hum.volume_db = -26.0
		add_child(_hum)

	func is_running() -> bool:
		return not tape.is_empty()

	func _process(delta: float) -> void:
		var now: String = str(tape.get("id", ""))
		if now != _was:
			if now.is_empty():
				SoundBank.play_flat("cassette", -10.0, 0.8)
				_hum.stop()
			else:
				_hum.play()
			_was = now
		if is_running():
			spin += delta * 2.6
		queue_redraw()

	func _draw() -> void:
		var font: Font = get_theme_default_font()
		draw_rect(Rect2(Vector2(5, 7), size), Color(0, 0, 0, 0.4))
		draw_rect(Rect2(Vector2.ZERO, size), Color("2a2c30"))
		draw_rect(Rect2(Vector2.ZERO, size).grow(-5), Color("393c41"), false, 2.0)
		var window: Rect2 = Rect2(30, 40, size.x - 60, 178)
		draw_rect(window, Color("0f1012"))
		var ribbon: Color = CassetteToast.RIBBONS.get(tape.get("ribbon", ""), Color("4a4a48"))
		if is_running():
			draw_rect(Rect2(46, 58, size.x - 92, 142), Color("1d1f23"))
			draw_rect(Rect2(60, 66, size.x - 120, 30), Color("c9bfa4"))
			draw_string(font, Vector2(68, 87), "%02d  %s" % [int(tape["number"]), tape["title"]], HORIZONTAL_ALIGNMENT_LEFT, size.x - 136, 14, Color("26221a"))
			draw_line(Vector2(size.x * 0.32, 180), Vector2(size.x * 0.68, 180), ribbon, 2.5)
		for side: int in 2:
			var middle: Vector2 = Vector2(size.x * (0.34 if side == 0 else 0.66), 144)
			var turn: float = spin * (1.0 if side == 0 else 1.45)
			if is_running():
				draw_circle(middle, 38.0 - side * 12.0, ribbon.darkened(0.45), true, -1.0, true)
			draw_circle(middle, 15.0, Color("d8d4c8") if is_running() else Color("33353a"), true, -1.0, true)
			for tooth: int in 6:
				draw_line(middle + Vector2.from_angle(turn + tooth * TAU / 6.0) * 6.0, middle + Vector2.from_angle(turn + tooth * TAU / 6.0) * 14.0, Color("17181b"), 3.0, true)
		draw_string(font, Vector2(30, 250), "PEARLCORDER, more or less" if not is_running() else "PLAY", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("8f8a7c"))
		draw_circle(Vector2(size.x - 40, 245), 5.0, Color("d0402c") if is_running() else Color("4a2420"), true, -1.0, true)
		if is_running() and not line.is_empty():
			draw_string(font, Vector2(34, 296), line["who"], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("e2b96a"))
			draw_multiline_string(font, Vector2(34, 320), line["text"], HORIZONTAL_ALIGNMENT_LEFT, size.x - 68, 17, 5, Color("d8d2c2"))
			return
		for i: int in 9:
			for k: int in 13:
				draw_circle(Vector2(52 + k * 20.5, 280 + i * 14), 2.6, Color("191a1d"), true, -1.0, true)
