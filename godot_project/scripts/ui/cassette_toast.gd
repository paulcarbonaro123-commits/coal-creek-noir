class_name CassetteToast
extends Control
## The card that slides in for a tape: the shell, two reels turning, and how many of the six he has.

const RIBBONS: Dictionary[String, Color] = {"crimson": Color("a83232"), "amber": Color("cf8a34"), "verdigris": Color("4f8f7a"), "bone": Color("d8d0bc")}
const WIDE: float = 430.0
const HOLD: float = 5.0

var _title: String = ""
var _count: int = 0
var _ribbon: Color = Color.WHITE
var _turn: float = 0.0
var _slide: float = 0.0
var _tween: Tween


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	size = Vector2(WIDE, 116)
	visible = false


func show_tape(tape: Dictionary, count: int) -> void:
	_title = "TAPE %02d: %s" % [int(tape.get("number", 0)), tape.get("title", "")]
	_count = count
	_ribbon = RIBBONS.get(tape.get("ribbon", ""), Color.WHITE)
	visible = true
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "_slide", 1.0, 0.45).from(0.0).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_interval(HOLD)
	_tween.tween_property(self, "_slide", 0.0, 0.35).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	_tween.tween_callback(hide)


func _process(delta: float) -> void:
	if not visible:
		return
	_turn += delta * 3.2
	position = Vector2(lerpf(-WIDE - 20.0, 28.0, _slide), 28.0)
	queue_redraw()


func _draw() -> void:
	var font: Font = get_theme_default_font()
	draw_rect(Rect2(0, 0, WIDE, 116), Color(0.05, 0.045, 0.04, 0.9))
	draw_rect(Rect2(0, 0, 5, 116), _ribbon)
	draw_rect(Rect2(20, 20, 120, 76), Color("2a2c30"))
	draw_rect(Rect2(28, 28, 104, 34), Color("cbbf9f"))
	draw_rect(Rect2(28, 50, 104, 5), _ribbon)
	draw_rect(Rect2(46, 64, 68, 24), Color("14161a"))
	for i: int in 2:
		var hub: Vector2 = Vector2(62.0 + i * 36.0, 76.0)
		var wound: float = 6.0 + (4.0 if i == 0 else 1.0) * (0.5 + 0.5 * cos(_turn * 0.15))
		draw_circle(hub, wound + 2.0, Color("4a3a2c"))
		draw_circle(hub, 6.0, Color("e8e4d8"))
		for spoke: int in 3:
			var angle: float = _turn + TAU * spoke / 3.0
			draw_line(hub, hub + Vector2(cos(angle), sin(angle)) * 6.0, Color("2a2c30"), 2.0, true)
	draw_string(font, Vector2(158, 40), _title, HORIZONTAL_ALIGNMENT_LEFT, WIDE - 170, 17, Color("e6dcc4"))
	var done: bool = _count >= CaseState.TAPES_PER_LEVEL
	draw_string(font, Vector2(158, 66), "CASSETTE %02d/%02d%s" % [_count, CaseState.TAPES_PER_LEVEL, "   SET COMPLETE" if done else ""], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("e2b96a") if done else Color("a89f8c"))
	for i: int in CaseState.TAPES_PER_LEVEL:
		draw_rect(Rect2(158 + i * 22, 80, 16, 10), _ribbon if i < _count else Color(1, 1, 1, 0.12))
