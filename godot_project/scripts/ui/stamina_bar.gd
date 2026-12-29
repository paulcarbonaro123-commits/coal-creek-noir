class_name StaminaBar
extends Control
## What he has left in his arms: a thin bar under the dot, there only while it's going down or coming back. Coffee makes it longer, and the extra is gold.
## While there's something hot in him there's also a small gold cup at the left, with what it's called and how long it's good for.

const WIDE: float = 132.0
const TALL: float = 5.0
const BELOW: float = 64.0
const LINGERS: float = 0.5
const BONE: Color = Color("cfc7b4")
const RED: Color = Color("b8402c")
const GOLD: Color = Color("e3b04b")
const CALLED: Dictionary[String, String] = {"caffeinated": "CAFFEINATED", "fed": "WELL FED"}

var high: HighMoves = null
## How much of it can be seen, 0 to 1.
var shown: float = 0.0
var _left: float = 0.0
var _pool: float = 1.0
var _was: float = 1.0
var _time: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _process(delta: float) -> void:
	if high == null:
		return
	_time += delta
	# Full, or not moving: he doesn't need telling.
	if high.draining or high.stamina < high.pool() - 0.004:
		_left = LINGERS
	_left = maxf(0.0, _left - delta)
	shown = move_toward(shown, 1.0 if _left > 0.0 else 0.0, delta * (6.0 if _left > 0.0 else 2.5))
	_pool = lerpf(_pool, high.pool(), 1.0 - exp(-7.0 * delta))
	_was = lerpf(_was, high.stamina, 1.0 - exp(-14.0 * delta))
	visible = shown > 0.0 or high.warm > 0.0
	if visible:
		queue_redraw()


func is_up() -> bool:
	return shown > 0.05


## What the cup at the left says, or "".
func surge_line() -> String:
	return str(CALLED.get(CaseState.surge, "")) if high != null and high.warm > 0.0 else ""


func _draw() -> void:
	if shown > 0.0:
		_bar()
	if not surge_line().is_empty():
		_cup(Vector2(34, size.y - 134), clampf(high.warm, 0.0, 1.0))


func _bar() -> void:
	var from: Vector2 = Vector2(size.x * 0.5 - WIDE * _pool * 0.5, size.y * 0.5 + BELOW)
	if high.stamina < HighMoves.SPENT:
		from += Vector2(sin(_time * 43.0), sin(_time * 37.0)) * 0.9 * high.tremor()
	draw_rect(Rect2(from - Vector2(2, 2), Vector2(WIDE * _pool + 4, TALL + 4)), Color(0, 0, 0, 0.5 * shown))
	var tone: Color = BONE.lerp(RED, 1.0 - smoothstep(HighMoves.SPENT, HighMoves.WINDED, _was))
	draw_rect(Rect2(from, Vector2(WIDE * minf(_was, 1.0), TALL)), Color(tone, 0.9 * shown))
	if _was > 1.0:
		draw_rect(Rect2(from + Vector2(WIDE, 0), Vector2(WIDE * (_was - 1.0), TALL)), Color(GOLD, 0.95 * shown))
	for mark: float in [HighMoves.SPENT, HighMoves.WINDED]:
		draw_line(from + Vector2(WIDE * mark, 0), from + Vector2(WIDE * mark, TALL), Color(0, 0, 0, 0.45 * shown), 1.0)


## A paper cup, or a slice, with the steam still coming off it.
func _cup(at: Vector2, there: float) -> void:
	var gold: Color = Color(GOLD, 0.92 * there)
	var dark: Color = Color(0, 0, 0, 0.55 * there)
	if CaseState.surge == "fed":
		draw_colored_polygon(PackedVector2Array([at + Vector2(-1, 1), at + Vector2(21, 1), at + Vector2(10, 23)]), dark)
		draw_colored_polygon(PackedVector2Array([at + Vector2(1, 2), at + Vector2(19, 2), at + Vector2(10, 20)]), gold)
	else:
		draw_colored_polygon(PackedVector2Array([at + Vector2(1, 1), at + Vector2(19, 1), at + Vector2(17, 23), at + Vector2(3, 23)]), dark)
		draw_colored_polygon(PackedVector2Array([at + Vector2(3, 5), at + Vector2(17, 5), at + Vector2(15, 21), at + Vector2(5, 21)]), gold)
		draw_rect(Rect2(at + Vector2(2, 2), Vector2(16, 3)), gold.lightened(0.25))
	for i: int in 3:
		var wisp: PackedVector2Array = PackedVector2Array()
		for k: int in 7:
			wisp.append(at + Vector2(5.0 + i * 5.0 + sin(_time * 2.2 + k * 0.9 + i * 1.7) * 1.7, -1.0 - k * 2.1))
		draw_polyline(wisp, Color(GOLD.lightened(0.3), 0.6 * there), 1.4, true)
	var font: Font = get_theme_default_font()
	draw_string_outline(font, at + Vector2(27, 14), surge_line(), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, 5, dark)
	draw_string(font, at + Vector2(27, 14), surge_line(), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, gold)
	draw_rect(Rect2(at + Vector2(27, 19), Vector2(92, 3)), dark)
	draw_rect(Rect2(at + Vector2(27, 19), Vector2(92.0 * clampf(high.warm / HighMoves.WARM_FOR, 0.0, 1.0), 3)), gold)
