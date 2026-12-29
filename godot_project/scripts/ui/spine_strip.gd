class_name SpineStrip
extends CanvasLayer
## The story, in one line along the top: what the open step is, and nothing about where. It comes up when a step changes, stays long enough to be read twice, and goes. Opening the notepad
## brings it back, and so does Esc, which has the switch for it. Nothing on the street itself points anywhere.

## How long a new one stays, and one that he has just looked up.
const STAYS: float = 9.0
const LINGERS: float = 2.5
const TYPE: int = 18
const BONE: Color = Color("d8d2c2")

var spine: CaseSpine
var howard: Howard

var _rule: Control
var _fresh: float = 0.0
var _shown: float = 0.0


func _ready() -> void:
	# Over the notepad.
	layer = 9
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
		_fresh = STAYS
		if CaseState.bumpers() and not howard.is_busy():
			SoundBank.play_flat("paper", -20.0, 1.2))


## Whether it's allowed to be there. It isn't, over a cutscene or a conversation.
func is_up() -> bool:
	return CaseState.bumpers() and not spine.step.is_empty() and not howard.is_busy()


## He has the pad open.
func is_looked_up() -> bool:
	var pad: CaseNotepad = Zone.of(self).notepad
	return pad.opened and not spine.step.is_empty()


## How much of it can be seen, 0 to 1.
func showing() -> float:
	return _shown


## What it says. One line.
static func words() -> String:
	return CaseSpine.current().get("step", "")


func _process(delta: float) -> void:
	var looked_up: bool = is_looked_up()
	# The time he spends in a cutscene doesn't count.
	if looked_up:
		_fresh = maxf(_fresh, LINGERS)
	elif is_up():
		_fresh = maxf(0.0, _fresh - delta)
	var wanted: bool = looked_up or (is_up() and _fresh > 0.0)
	_shown = move_toward(_shown, 1.0 if wanted else 0.0, delta * (2.4 if wanted else 0.8))
	_rule.visible = _shown > 0.0
	if _rule.visible:
		_rule.queue_redraw()


func _draw_rule() -> void:
	var step: Dictionary = spine.step
	if step.is_empty():
		return
	var middle: float = _rule.size.x * 0.5
	var font: Font = _rule.get_theme_default_font()
	var said: String = step["step"]
	_rule.draw_string_outline(font, Vector2(middle - 480, 36), said, HORIZONTAL_ALIGNMENT_CENTER, 960, TYPE, 6, Color(0, 0, 0, 0.6 * _shown))
	_rule.draw_string(font, Vector2(middle - 480, 36), said, HORIZONTAL_ALIGNMENT_CENTER, 960, TYPE, Color(BONE, _shown))
