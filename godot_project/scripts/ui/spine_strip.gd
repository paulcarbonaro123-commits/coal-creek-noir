class_name SpineStrip
extends CanvasLayer
## The signposts: one thin line along the top with a notch for where to go, and what the open step is. It comes up bright when a step changes, and then keeps its voice down.
## On from the start on Coal Street and nowhere else. The switch is in the pause menu.

const WIDE: float = 460.0
const VIEW: float = 1.35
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
	var middle: float = _rule.size.x * 0.5
	var y: float = 30.0
	var font: Font = _rule.get_theme_default_font()
	for i: int in 24:
		var from: float = -1.0 + i / 12.0
		var fade: float = 1.0 - absf(from + 0.04)
		_rule.draw_line(Vector2(middle + from * WIDE * 0.5, y), Vector2(middle + (from + 1.0 / 12.0) * WIDE * 0.5, y), Color(BONE, 0.45 * fade * _shown), 1.0, true)
	var to: Vector3 = spine.where()
	if to != Vector3.INF:
		var flat: Vector3 = to - howard.global_position
		var ahead: Vector3 = howard.look_direction()
		var turn: float = angle_difference(atan2(ahead.x, -ahead.z), atan2(flat.x, -flat.z))
		var at: float = clampf(turn / VIEW, -1.0, 1.0)
		var notch: Vector2 = Vector2(middle + at * WIDE * 0.5, y)
		var edge: bool = absf(at) >= 1.0
		_rule.draw_colored_polygon(PackedVector2Array([notch + Vector2(-5, -9), notch + Vector2(5, -9), notch + Vector2(0, -1)]), Color(AMBER, (0.55 if edge else 0.95) * _shown))
		_rule.draw_string(font, notch + Vector2(-40, -13), "%d m" % roundi(Vector2(flat.x, flat.z).length()), HORIZONTAL_ALIGNMENT_CENTER, 80, 12, Color(AMBER, 0.8 * _shown))
	var step: Dictionary = spine.step
	if step.is_empty():
		return
	_rule.draw_string_outline(font, Vector2(middle - 400, y + 19), "ACT %d   %s" % [int(step["act"]), str(step["title"]).to_upper()], HORIZONTAL_ALIGNMENT_CENTER, 800, 13, 5, Color(0, 0, 0, 0.6 * _shown))
	_rule.draw_string(font, Vector2(middle - 400, y + 19), "ACT %d   %s" % [int(step["act"]), str(step["title"]).to_upper()], HORIZONTAL_ALIGNMENT_CENTER, 800, 13, Color(AMBER, _shown))
	_rule.draw_string_outline(font, Vector2(middle - 400, y + 40), step["step"], HORIZONTAL_ALIGNMENT_CENTER, 800, 18, 6, Color(0, 0, 0, 0.6 * _shown))
	_rule.draw_string(font, Vector2(middle - 400, y + 40), step["step"], HORIZONTAL_ALIGNMENT_CENTER, 800, 18, Color(BONE, _shown))
