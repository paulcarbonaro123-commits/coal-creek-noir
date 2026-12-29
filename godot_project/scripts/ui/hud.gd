class_name Hud
extends CanvasLayer
## Quiet on purpose: a dot, what people say, one line at a pipe, and the card of whatever table he is sitting at.

const SPEAKERS: Dictionary[String, Color] = {
	"HOWARD": Color("d8d2c2"), "LUTHER": Color("b9a37a"), "DEVIN": Color("e58a86"), "WES": Color("a8c4d8"), "STAN": Color("d9b36c"), "DENNY": Color("8fb4c9"),
	"LOOKOUT": Color("a8a8a0"), "HUSTLER": Color("d6b36a"), "MACHINIST": Color("b98f6a"), "VANCE": Color("c98a7a"), "GABLE": Color("a9c3a0"), "PIKE": Color("9a9a9a"), "WATCHER": Color("c8b4d6"), "SHOOTER": Color("c9a884"), "ENFORCER": Color("b08d84"),
}

const TYPE: int = 21
## The size of a line from somebody nearly out of earshot.
const TYPE_FAR: int = 16

var _dot: Reticle
var _speech: RichTextLabel
var _speech_left: float = 0.0
## Whoever is saying it, if he is standing somewhere.
var _speaker: VoiceBox = null
var _howard: Howard
var _type: int = TYPE
var _purse: Label
var _purse_left: float = 0.0
var _card: PanelContainer
var _card_title: Label
var _card_rows: Label
var _toast: CassetteToast
var _tape_lines: Array[Dictionary] = []
var _off_a_tape: bool = false


func _ready() -> void:
	layer = 5
	_dot = Reticle.new()
	_dot.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_dot)
	_speech = RichTextLabel.new()
	_speech.bbcode_enabled = true
	_speech.fit_content = true
	_speech.scroll_active = false
	_speech.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_speech.anchor_left = 0.2
	_speech.anchor_right = 0.8
	_speech.anchor_top = 0.84
	_speech.anchor_bottom = 0.95
	_speech.add_theme_font_size_override("normal_font_size", TYPE)
	_speech.add_theme_constant_override("outline_size", 7)
	_speech.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	add_child(_speech)
	_purse = Label.new()
	_purse.anchor_left = 1.0
	_purse.anchor_right = 1.0
	_purse.offset_left = -260
	_purse.offset_right = -28
	_purse.offset_top = 24
	_purse.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_purse.add_theme_font_size_override("font_size", 22)
	_purse.add_theme_color_override("font_color", Color("d9b25e"))
	_purse.add_theme_constant_override("outline_size", 6)
	_purse.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	_purse.modulate.a = 0.0
	add_child(_purse)
	_build_card()
	_toast = CassetteToast.new()
	add_child(_toast)
	CaseState.line_spoken.connect(show_line)
	CaseState.lines_queued.connect(_on_lines)
	CaseState.scrip_changed.connect(_on_scrip)
	CaseState.tape_collected.connect(_on_tape)
	CaseState.gunfire.connect(_on_gunfire)


func _process(delta: float) -> void:
	_speech_left -= delta
	var heard: float = how_clear()
	_speech.modulate.a = clampf(_speech_left * 2.0, 0.0, 1.0) * heard
	var type: int = roundi(lerpf(TYPE_FAR, TYPE, heard))
	if type != _type:
		_type = type
		_speech.add_theme_font_size_override("normal_font_size", type)
	if _speech_left <= 0.0 and not _tape_lines.is_empty():
		var line: Dictionary = _tape_lines.pop_front()
		CaseState.on_tape = _off_a_tape
		CaseState.line_spoken.emit(str(line["who"]), str(line["text"]))
		CaseState.on_tape = false
	_purse_left -= delta
	_purse.modulate.a = move_toward(_purse.modulate.a, 1.0 if _purse_left > 0.0 or _card.visible else 0.0, delta * 3.0)


## How much of the line he can still make out, from how far he is from whoever is saying it. His own thoughts, and tapes, come with him.
func how_clear() -> float:
	if _howard == null or not is_instance_valid(_speaker):
		return 1.0
	return VoiceBox.carries(_howard.eye_position().distance_to(_speaker.global_position))


func watch(howard: Howard) -> void:
	_howard = howard
	howard.reach_changed.connect(func(now: bool) -> void: _dot.in_reach = now)
	howard.grip_changed.connect(_dot.set_grip)


func set_dot_visible(shown: bool) -> void:
	_dot.visible = shown


func show_line(who: String, text: String) -> void:
	var color: Color = SPEAKERS.get(who, Color("cfc7b4"))
	_speech.text = "[center][color=#%s]%s[/color]   %s[/center]" % [color.to_html(false), who, text]
	_speech_left = 2.0 + text.length() * 0.045
	_speaker = null if CaseState.on_tape else VoiceBox.of(get_tree(), who)


func show_card(title: String, rows: PackedStringArray) -> void:
	_card.visible = not title.is_empty()
	_dot.visible = title.is_empty()
	_card_title.text = title
	_card_rows.text = "\n".join(rows)


## A few lines in a row. Whatever was queued before gives way.
func _on_lines(lines: Array[Dictionary]) -> void:
	_tape_lines.assign(lines)
	_off_a_tape = false
	_speech_left = 0.0


## Nobody finishes a story over that.
func _on_gunfire(at: Vector3, radius: float, quiet: bool) -> void:
	if not quiet and not _off_a_tape and is_instance_valid(_speaker) and CaseState.carries(at, _speaker.global_position, radius):
		_tape_lines.clear()
		_speech_left = minf(_speech_left, 0.3)


func _on_scrip(total: int, _delta: int) -> void:
	_purse.text = "%d  brass scrip" % total
	_purse_left = 3.0


func _on_tape(id: String, count: int) -> void:
	var tape: Dictionary = LoreDB.tape(id)
	_toast.show_tape(tape, count)
	_tape_lines.assign(tape.get("lines", []))
	_off_a_tape = true
	_speech_left = minf(_speech_left, 0.6)


func _build_card() -> void:
	_card = PanelContainer.new()
	var paper: StyleBoxFlat = StyleBoxFlat.new()
	paper.bg_color = Color(0.05, 0.045, 0.04, 0.86)
	paper.border_color = Color("6e5430")
	paper.set_border_width_all(1)
	paper.set_corner_radius_all(3)
	paper.set_content_margin_all(16)
	_card.add_theme_stylebox_override("panel", paper)
	_card.anchor_left = 0.03
	_card.anchor_top = 0.6
	_card.custom_minimum_size = Vector2(380, 0)
	var stack: VBoxContainer = VBoxContainer.new()
	_card_title = Label.new()
	_card_title.add_theme_font_size_override("font_size", 22)
	_card_title.add_theme_color_override("font_color", Color("e2b96a"))
	_card_rows = Label.new()
	_card_rows.add_theme_font_size_override("font_size", 17)
	_card_rows.add_theme_color_override("font_color", Color("cfc7b4"))
	stack.add_child(_card_title)
	stack.add_child(_card_rows)
	_card.add_child(stack)
	_card.visible = false
	add_child(_card)
