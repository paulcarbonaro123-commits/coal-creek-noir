class_name Reticle
extends Control
## The dot. It opens into a small ring within reach of something, with one short line under it at the foot of a pipe.

var in_reach: bool = false
## What he has left in his arms, 1 to 0, and whether there is coffee in him.
var stamina: float = 1.0
var warm: bool = false

var _open: float = 0.0
var _label: String = ""


func set_grip(label: String) -> void:
	_label = label


func _process(delta: float) -> void:
	_open = move_toward(_open, 1.0 if in_reach else 0.0, delta * 7.0)
	queue_redraw()


func _draw() -> void:
	var middle: Vector2 = size * 0.5
	var calm: Color = Color(0.86, 0.84, 0.78, 0.55)
	var warm: Color = Color(0.95, 0.74, 0.42, 0.95)
	draw_circle(middle, lerpf(2.2, 1.4, _open), calm.lerp(warm, _open))
	if _open > 0.02:
		draw_arc(middle, lerpf(2.0, 7.0, _open), 0.0, TAU, 24, Color(warm, 0.8 * _open), 1.4, true)
	# A ring that wears away while he hangs on. Gone when he's rested.
	if stamina < 0.995 or warm:
		var tone: Color = Color("e08a4a") if warm else Color("cfc7b4").lerp(Color("b8402c"), 1.0 - clampf(stamina * 1.6, 0.0, 1.0))
		draw_arc(middle, 19.0, 0.0, TAU, 48, Color(0, 0, 0, 0.35), 3.5, true)
		draw_arc(middle, 19.0, -PI * 0.5, -PI * 0.5 + TAU * maxf(stamina, 0.01), 48, Color(tone, 0.85), 2.2, true)
	if _label.is_empty():
		return
	var font: Font = get_theme_default_font()
	var wide: float = font.get_string_size(_label, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
	draw_string(font, middle + Vector2(-wide * 0.5, 44), _label, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.86, 0.84, 0.78, 0.75))
