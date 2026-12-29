class_name ConversationBox
extends CanvasLayer
## What Howard can say, in the lower third: a number and a line, up to four of them, on nothing but a little dark. What is on the list is what he says, word for word.
## 1 to 4 or a click says it. E hurries the other person along. Space walks away.

signal chosen(i: int)
signal hurried
signal walked_away

const BONE: Color = Color("d8d2c2")
const AMBER: Color = Color("e2b96a")

var rows: Array[Button] = []

var _stack: VBoxContainer
var _shade: TextureRect
var _hint: Label


func _ready() -> void:
	layer = 6
	visible = false
	set_process_unhandled_input(false)
	var dusk: GradientTexture2D = GradientTexture2D.new()
	dusk.gradient = Gradient.new()
	dusk.gradient.colors = PackedColorArray([Color(0.01, 0.01, 0.014, 0.0), Color(0.01, 0.01, 0.014, 0.62)])
	dusk.fill_from = Vector2(0, 0)
	dusk.fill_to = Vector2(0, 1)
	_shade = TextureRect.new()
	_shade.texture = dusk
	_shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_shade.anchor_top = 0.58
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_shade)
	_stack = VBoxContainer.new()
	_stack.anchor_left = 0.3
	_stack.anchor_right = 0.8
	_stack.anchor_top = 0.82
	_stack.anchor_bottom = 0.82
	_stack.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_stack.add_theme_constant_override("separation", 3)
	add_child(_stack)
	_hint = Label.new()
	_hint.text = "[SPACE] Walk away"
	_hint.anchor_left = 0.3
	_hint.anchor_top = 0.945
	_hint.add_theme_font_size_override("font_size", 14)
	_hint.add_theme_color_override("font_color", Color(BONE, 0.45))
	add_child(_hint)


func open() -> void:
	visible = true
	set_process_unhandled_input(true)
	listen()


func close() -> void:
	visible = false
	set_process_unhandled_input(false)
	listen()


## Somebody is talking. Nothing to pick.
func listen() -> void:
	for row: Button in rows:
		row.queue_free()
	rows.clear()


func ask(words: PackedStringArray) -> void:
	listen()
	for i: int in words.size():
		var row: Button = Button.new()
		row.text = "%d    %s" % [i + 1, words[i]]
		row.alignment = HORIZONTAL_ALIGNMENT_LEFT
		row.flat = true
		row.focus_mode = Control.FOCUS_NONE
		row.add_theme_font_size_override("font_size", 21)
		row.add_theme_color_override("font_color", Color(BONE, 0.86))
		row.add_theme_color_override("font_hover_color", AMBER)
		row.add_theme_color_override("font_pressed_color", AMBER)
		row.add_theme_constant_override("outline_size", 6)
		row.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
		row.pressed.connect(func() -> void: chosen.emit(i))
		_stack.add_child(row)
		rows.append(row)


func _unhandled_input(event: InputEvent) -> void:
	for i: int in Conversation.MOST:
		if event.is_action_pressed("choice_%d" % (i + 1)):
			get_viewport().set_input_as_handled()
			if i < rows.size():
				chosen.emit(i)
			return
	if event.is_action_pressed("walk_away") or event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		walked_away.emit()
	elif event.is_action_pressed("interact") or event.is_action_pressed("ui_accept") or event.is_action_pressed("fire"):
		get_viewport().set_input_as_handled()
		hurried.emit()
