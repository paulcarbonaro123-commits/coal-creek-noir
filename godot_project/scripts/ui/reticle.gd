class_name Reticle
extends Control
## The dot. It opens into a small ring within reach of something, and becomes the grip ring at the foot of a pipe.

var in_reach: bool = false

var _open: float = 0.0
var _grip: float = -1.0
var _label: String = ""


func set_grip(amount: float, label: String) -> void:
	_grip = amount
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
	if _grip < 0.0:
		return
	draw_arc(middle, 17.0, 0.0, TAU, 40, Color(0, 0, 0, 0.45), 4.0, true)
	draw_arc(middle, 17.0, -PI * 0.5, -PI * 0.5 + TAU * _grip, 40, warm, 3.0, true)
	var font: Font = get_theme_default_font()
	var wide: float = font.get_string_size(_label, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
	draw_string(font, middle + Vector2(-wide * 0.5, 44), _label, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.86, 0.84, 0.78, 0.75))
