class_name Hud
extends CanvasLayer
## Quiet on purpose: a dot, what people say, one line at a pipe, and the card of whatever table he is sitting at.

const SPEAKERS: Dictionary[String, Color] = {
	"HOWARD": Color("d8d2c2"), "LUTHER": Color("b9a37a"), "DEVIN": Color("e58a86"), "WES": Color("a8c4d8"), "STAN": Color("d9b36c"), "DENNY": Color("8fb4c9"),
	"SPOTTER": Color("c98a8a"), "BRUISER": Color("a86a66"), "FOREMAN": Color("d0707a"), "VERA": Color("8fc09a"), "LOOKOUT": Color("a8a8a0"), "HUSTLER": Color("d6b36a"), "MACHINIST": Color("b98f6a"), "VANCE": Color("c98a7a"), "GABLE": Color("a9c3a0"), "PIKE": Color("9a9a9a"), "WATCHER": Color("c8b4d6"), "SHOOTER": Color("c9a884"), "ENFORCER": Color("b08d84"), "OPERATOR": Color("e0b070"), "ALEXANDRA": Color("e6b9c4"), "MAYA": Color("f0dca0"), "MILES": Color("e2b56a"), "JESS": Color("e0a08a"), "MAEVE": Color("dfa765"),
	"CLERK": Color("d8a8a0"), "NEIGHBOR": Color("c8b8d0"), "YARDMAN": Color("a0b090"),
	"ANSEL": Color("c8c0d8"), "BARISTA": Color("9fd0c0"), "GAMER": Color("8fd08a"), "TEEN": Color("d8b0c8"), "SKATER": Color("a8c0e0"), "KID": Color("f0dca0"), "SAL": Color("e8b070"), "SCOOPER": Color("f0b8c0"), "USHER": Color("c0b090"), "ZORA": Color("c8a0e8"),
	"SQUIP": Color("a8c9b0"), "CAPTAIN": Color("9db4c8"), "DOORMAN": Color("a8a090"), "REGULAR": Color("b5b09c"), "SMOKER": Color("a39a94"), "COMMUTER": Color("9fb0ba"), "SWEEPER": Color("b8a88c"), "SHOPPER": Color("a9b59a"), "CARETAKER": Color("a8a0b4"),
}

const TYPE: int = 21
## The size of a line from somebody nearly out of earshot.
const TYPE_FAR: int = 16

var _dot: Reticle
var _dark: ColorRect
var _matchbook: Matchbook
var _notebook: Notebook
var _bars: HealthBars
var _cheeks: Cheeks
## How hurt he is, besides the bars: dark at the edges, with some red in it. Under a third, his heart as well.
var _hurt: TextureRect
var _beat: float = 0.0
var _boss: BossLine = null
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
## The tape in the machine, while it has anything left to say.
var playing: String = ""
## What is on screen now: { who, text }.
var line: Dictionary = {}


func _ready() -> void:
	layer = 5
	add_to_group(&"hud")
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
	_hurt = TextureRect.new()
	_hurt.texture = _edges()
	_hurt.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hurt.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_hurt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hurt.modulate.a = 0.0
	add_child(_hurt)
	move_child(_hurt, 0)
	_build_card()
	_toast = CassetteToast.new()
	add_child(_toast)
	_bars = HealthBars.new()
	add_child(_bars)
	_matchbook = Matchbook.new()
	add_child(_matchbook)
	_notebook = Notebook.new()
	add_child(_notebook)
	SaveManager.saved.connect(_notebook.turn_a_page)
	_cheeks = Cheeks.new()
	add_child(_cheeks)
	CaseState.gus_changed.connect(_cheeks.look_up)
	_dark = ColorRect.new()
	_dark.color = Color(0.005, 0.005, 0.007, 0.0)
	_dark.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_dark)
	CaseState.line_spoken.connect(show_line)
	CaseState.lines_queued.connect(_on_lines)
	CaseState.scrip_changed.connect(_on_scrip)
	CaseState.tape_collected.connect(_on_tape)
	CaseState.tape_played.connect(_on_tape_played)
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
	if not has_lines():
		playing = ""
	if _howard != null:
		_dot.stamina = _howard.high.stamina
		_dot.warm = _howard.high.warm > 0.0
	var bad: float = 1.0 - CaseState.health / 100.0
	_beat -= delta
	if bad > 0.67 and _beat <= 0.0 and CaseState.health > 0.0:
		_beat = 1.05 - bad * 0.4
		SoundBank.play_flat("heartbeat", -8.0)
	_hurt.modulate.a = lerpf(_hurt.modulate.a, clampf(bad * 0.95 + (0.12 * maxf(0.0, _beat) if bad > 0.67 else 0.0), 0.0, 1.0), 1.0 - exp(-5.0 * delta))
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


func show_matchbook_for(guide: HintGuide) -> void:
	guide.lit_changed.connect(func(now: bool) -> void: _matchbook.wanted = now)


func fade_out(seconds: float) -> void:
	await _fade_dark(1.0, seconds)


func fade_in(seconds: float) -> void:
	await _fade_dark(0.0, seconds)


func _fade_dark(to: float, seconds: float) -> void:
	var tween: Tween = create_tween()
	tween.tween_property(_dark, "color:a", to, seconds)
	await tween.finished


## Clear in the middle.
static func _edges() -> GradientTexture2D:
	var fade: Gradient = Gradient.new()
	fade.offsets = PackedFloat32Array([0.45, 0.8, 1.0])
	fade.colors = PackedColorArray([Color(0.12, 0.0, 0.0, 0.0), Color(0.2, 0.012, 0.01, 0.45), Color(0.05, 0.0, 0.0, 0.92)])
	var out: GradientTexture2D = GradientTexture2D.new()
	out.gradient = fade
	out.fill = GradientTexture2D.FILL_RADIAL
	out.fill_from = Vector2(0.5, 0.5)
	out.fill_to = Vector2(1.08, 0.5)
	return out


## Who is trying to kill him, and how that's going: one line low in the picture. "" takes it away.
func show_boss(called: String, left: float) -> void:
	if _boss == null:
		_boss = BossLine.new()
		add_child(_boss)
	_boss.called = called if not called.is_empty() else _boss.called
	_boss.wanted = not called.is_empty()
	_boss.left = left


func set_dot_visible(shown: bool) -> void:
	_dot.visible = shown


func show_line(who: String, text: String) -> void:
	var color: Color = SPEAKERS.get(who, Color("cfc7b4"))
	_speech.text = "[center][color=#%s]%s[/color]   %s[/center]" % [color.to_html(false), who, text]
	_speech_left = VoiceBank.seconds(who, text)
	line = {"who": who, "text": text}
	_speaker = null if CaseState.on_tape else VoiceBox.of(get_tree(), who)


func show_card(title: String, rows: PackedStringArray) -> void:
	_card.visible = not title.is_empty()
	_dot.visible = title.is_empty()
	_card_title.text = title
	_card_rows.text = "\n".join(rows)


## A few lines in a row. Whatever was queued before gives way.
func _on_lines(lines: Array[Dictionary]) -> void:
	_tape_lines.assign(lines)
	playing = ""
	_off_a_tape = false
	_speech_left = 0.0


## Whether anybody is still talking, or has more to say.
func has_lines() -> bool:
	return not _tape_lines.is_empty() or _speech_left > 0.0


func stop_lines() -> void:
	_tape_lines.clear()
	_speech_left = minf(_speech_left, 0.2)
	playing = ""
	VoiceBank.hush()


func _on_tape_played(id: String) -> void:
	_tape_lines.assign(LoreDB.tape(id).get("lines", []))
	_off_a_tape = true
	_speech_left = 0.0
	playing = id


## Nobody finishes a story over that.
func _on_gunfire(at: Vector3, radius: float, quiet: bool) -> void:
	if not quiet and not _off_a_tape and is_instance_valid(_speaker) and CaseState.carries(at, _speaker.global_position, radius):
		_tape_lines.clear()
		_speech_left = minf(_speech_left, 0.3)
		VoiceBank.hush()


func _on_scrip(total: int, _delta: int) -> void:
	_purse.text = "%d  brass scrip" % total
	_purse_left = 3.0


func _on_tape(id: String, count: int) -> void:
	var tape: Dictionary = LoreDB.tape(id)
	_toast.show_tape(tape, count)
	_tape_lines.assign(tape.get("lines", []))
	playing = id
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


## A matchbook, bottom right, with a phone on the flap. It is there while the payphone is ringing, and it doesn't blink.
class Matchbook:
	extends Control

	const AMBER: Color = Color("e0a44a")
	const CARD: Vector2 = Vector2(46, 56)

	var wanted: bool = false

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
		offset_left = -CARD.x - 34
		offset_top = -CARD.y - 52
		offset_right = -34
		offset_bottom = -52
		modulate.a = 0.0

	func _process(delta: float) -> void:
		modulate.a = move_toward(modulate.a, 0.82 if wanted else 0.0, delta * 0.9)
		visible = modulate.a > 0.0

	func _draw() -> void:
		draw_rect(Rect2(Vector2(2, 3), CARD), Color(0, 0, 0, 0.35))
		draw_rect(Rect2(Vector2.ZERO, CARD), Color("4a2a18"))
		draw_rect(Rect2(Vector2(3, 3), CARD - Vector2(6, 15)), AMBER, false, 1.2, true)
		draw_rect(Rect2(Vector2(0, CARD.y - 9), Vector2(CARD.x, 9)), Color("241813"))
		# The receiver, off its hook.
		draw_arc(Vector2(23, 31), 11.0, PI * 1.12, PI * 1.88, 18, AMBER, 4.0, true)
		for side: float in [-1.0, 1.0]:
			draw_circle(Vector2(23 + side * 10.6, 28.5), 3.8, AMBER, true, -1.0, true)
		var font: Font = get_theme_default_font()
		draw_string(font, Vector2(0, CARD.y + 17), "[T]", HORIZONTAL_ALIGNMENT_CENTER, CARD.x, 13, Color(AMBER, 0.9))


## Gus, bottom left, about the size of a stamp. Round when he has eaten, and thin and there to stay when he hasn't.
class Cheeks:
	extends Control

	const SHOWS: float = 4.0
	const GOLD: Color = Color("c98a45")
	const PALE: Color = Color("eadfc8")

	var left: float = 0.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
		offset_left = 98
		offset_top = -52
		modulate.a = 0.0

	func look_up() -> void:
		left = SHOWS

	func _process(delta: float) -> void:
		left = maxf(0.0, left - delta)
		var wanted: float = 0.85 if left > 0.0 else (0.5 if CaseState.is_gus_hungry() and not CaseState.marks.is_empty() else 0.0)
		modulate.a = move_toward(modulate.a, wanted, delta * 1.4)
		visible = modulate.a > 0.0
		if visible:
			queue_redraw()

	func _draw() -> void:
		var full: float = clampf(1.0 - CaseState.gus_hunger, 0.0, 1.0)
		var wide: float = lerpf(5.0, 9.5, full)
		for side: float in [-1.0, 1.0]:
			draw_circle(Vector2(side * 9.5, -11), 4.6, GOLD.darkened(0.25), true, -1.0, true)
			draw_circle(Vector2(side * 9.5, -10.5), 2.6, Color("b47a6c"), true, -1.0, true)
		draw_circle(Vector2.ZERO, 14.0, GOLD, true, -1.0, true)
		for side: float in [-1.0, 1.0]:
			draw_circle(Vector2(side * lerpf(6.0, 9.5, full), 5.5), wide, PALE, true, -1.0, true)
			draw_circle(Vector2(side * 5.6, -3.4), 2.2, Color("0b0908"), true, -1.0, true)
			draw_circle(Vector2(side * 5.6 + 0.7, -4.2), 0.7, Color.WHITE, true, -1.0, true)
		draw_circle(Vector2(0, 1.4), 1.5, Color("a4605c"), true, -1.0, true)
		draw_arc(Vector2(0, 7.5 if full < 0.35 else 2.6), 2.8, PI * 1.15 if full < 0.35 else 0.3, PI * 1.85 if full < 0.35 else PI - 0.3, 10, Color("3a2620"), 1.2, true)


class BossLine:
	extends Control

	const WIDE: float = 520.0

	var called: String = ""
	var wanted: bool = false
	var left: float = 1.0
	var _shown: float = 1.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_preset(Control.PRESET_CENTER_TOP)
		offset_top = 112
		modulate.a = 0.0

	func _process(delta: float) -> void:
		modulate.a = move_toward(modulate.a, 1.0 if wanted else 0.0, delta * 1.6)
		_shown = move_toward(_shown, left, delta * 0.5)
		visible = modulate.a > 0.0
		if visible:
			queue_redraw()

	func _draw() -> void:
		draw_string_outline(get_theme_default_font(), Vector2(-WIDE * 0.5, -9), called, HORIZONTAL_ALIGNMENT_CENTER, WIDE, 18, 6, Color(0, 0, 0, 0.7))
		draw_string(get_theme_default_font(), Vector2(-WIDE * 0.5, -9), called, HORIZONTAL_ALIGNMENT_CENTER, WIDE, 18, Color("d8b8a8"))
		draw_rect(Rect2(-WIDE * 0.5 - 2, -2, WIDE + 4, 9), Color(0, 0, 0, 0.6))
		draw_rect(Rect2(-WIDE * 0.5, 0, WIDE * _shown, 5), Color("c9a27a", 0.6))
		draw_rect(Rect2(-WIDE * 0.5, 0, WIDE * clampf(left, 0.0, 1.0), 5), Color("8e1f2c"))


## A small notebook, bottom left, for a second and a half: he has written it down.
class Notebook:
	extends Control

	const SHOWS: float = 1.5
	const PAPER: Color = Color("cfc4a4")
	const SIZE: Vector2 = Vector2(26, 34)

	var left: float = 0.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
		offset_left = 32
		offset_top = -SIZE.y - 34
		visible = false

	func turn_a_page() -> void:
		left = SHOWS

	func _process(delta: float) -> void:
		left = maxf(0.0, left - delta)
		visible = left > 0.0
		modulate.a = sin(minf(1.0, left / SHOWS) * PI) * 0.75
		if visible:
			queue_redraw()

	func _draw() -> void:
		draw_rect(Rect2(Vector2(1.5, 2), SIZE), Color(0, 0, 0, 0.35))
		draw_rect(Rect2(Vector2.ZERO, SIZE), PAPER)
		for i: int in 5:
			draw_arc(Vector2(4.5 + i * 4.2, 0), 2.0, 0, TAU, 10, Color("4c4a46"), 1.2, true)
		# A line gets written while you watch.
		var done: float = 1.0 - left / SHOWS
		for i: int in 4:
			var long: float = clampf(done * 5.0 - i, 0.0, 1.0) * (18.0 if i < 3 else 10.0)
			draw_line(Vector2(4, 10 + i * 6), Vector2(4 + long, 10 + i * 6), Color("2c3350"), 1.3, true)
