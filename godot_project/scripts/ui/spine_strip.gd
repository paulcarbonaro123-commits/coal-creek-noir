class_name SpineStrip
extends CanvasLayer
## The story, in one line along the top: what the open step is, and nothing about where. It comes up bright when a step changes, and then keeps its voice down. Nothing on the street
## itself points anywhere. The switch is in the pause menu.

const AMBER: Color = Color("d9a85a")
const BONE: Color = Color("d8d2c2")

var spine: CaseSpine
var howard: Howard

var _rule: Control
var _fresh: float = 0.0
var _shown: float = 0.0


func _ready() -> void:
	layer = 5
	_rule = Control.new()
	_rule.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rule.custom_minimum_size.y = 90.0
	_rule.draw.connect(_draw_rule)
	add_child(_rule)


func watch(on: CaseSpine, who: Howard) -> void:
	spine = on
	howard = who
	spine.step_changed.connect(func(step: Dictionary) -> void:
		if step.is_empty():
			return
		_fresh = 7.0
		if CaseState.bumpers() and not howard.is_busy():
			SoundBank.play_flat("paper", -20.0, 1.2))


func is_up() -> bool:
	return CaseState.bumpers() and not spine.step.is_empty() and not howard.is_busy()


func _process(delta: float) -> void:
	_fresh = maxf(0.0, _fresh - delta)
	_shown = move_toward(_shown, (1.0 if _fresh > 0.0 else 0.72) if is_up() else 0.0, delta * 1.6)
	_rule.visible = _shown > 0.0
	if _rule.visible:
		_rule.queue_redraw()


func _draw_rule() -> void:
	var step: Dictionary = spine.step
	if step.is_empty():
		return
	var middle: float = _rule.size.x * 0.5
	var font: Font = _rule.get_theme_default_font()
	var title: String = str(step["title"]).to_upper()
	var words: String = step["step"]
	# A breath of dark behind it, so it reads over a lit window as well.
	var wide: float = maxf(font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x, 180.0) + 70.0
	for i: int in 6:
		var part: float = wide * (1.0 - i * 0.09)
		_rule.draw_rect(Rect2(middle - part * 0.5, 12, part, 42), Color(0.01, 0.01, 0.014, 0.075 * _shown))
	_rule.draw_string_outline(font, Vector2(middle - 400, 28), title, HORIZONTAL_ALIGNMENT_CENTER, 800, 12, 4, Color(0, 0, 0, 0.6 * _shown))
	_rule.draw_string(font, Vector2(middle - 400, 28), title, HORIZONTAL_ALIGNMENT_CENTER, 800, 12, Color(AMBER, _shown))
	_rule.draw_string_outline(font, Vector2(middle - 400, 47), words, HORIZONTAL_ALIGNMENT_CENTER, 800, 17, 5, Color(0, 0, 0, 0.6 * _shown))
	_rule.draw_string(font, Vector2(middle - 400, 47), words, HORIZONTAL_ALIGNMENT_CENTER, 800, 17, Color(BONE, _shown))
