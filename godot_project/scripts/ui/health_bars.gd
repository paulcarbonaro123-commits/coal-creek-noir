class_name HealthBars
extends Control
## Three bars, bottom left, and a fourth of a different color if there's a vest under the coat. What has just gone leaves a pale edge for a moment. A small cross for each field
## kit he's carrying. Quiet while he's whole, and there as soon as he isn't, with a slow pulse in the bar that he's on.

const BAR: Vector2 = Vector2(46, 9)
const GAP: float = 5.0
const SLANT: float = 4.0
const BONE: Color = Color("cfc7b4")
const RED: Color = Color("a8322a")
const VEST: Color = Color("6f8aa0")
const SHOWS: float = 4.0

var _fresh: float = SHOWS
var _ghost: float = 100.0
var _last: float = -1.0
var _kits: int = -1
var _time: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	offset_left = 32
	offset_top = -104


func _process(delta: float) -> void:
	var now: float = CaseState.health + CaseState.armor
	if not is_equal_approx(now, _last) or _kits != CaseState.medkits:
		_last = now
		_kits = CaseState.medkits
		_fresh = SHOWS
	_time += delta
	_fresh = maxf(0.0, _fresh - delta)
	_ghost = maxf(CaseState.health, _ghost - 30.0 * delta)
	modulate.a = move_toward(modulate.a, 1.0 if _fresh > 0.0 or CaseState.health < 99.0 else 0.45, delta * 2.0)
	queue_redraw()


## How much of bar `i` is full, 0 to 1.
static func part(health: float, i: int) -> float:
	return clampf(health / CaseState.BAR - i, 0.0, 1.0)


## The one he's on, if he's been hurt: a little brighter and back, at a resting heart's pace, and quicker on the last of them.
func pulse(i: int) -> float:
	if CaseState.health >= 99.0 or i != clampi(ceili(CaseState.health / CaseState.BAR - 0.01) - 1, 0, CaseState.MAX_HEALTH_BARS - 1):
		return 0.0
	return pow(0.5 + 0.5 * sin(_time * (7.5 if CaseState.health <= CaseState.BAR + 0.5 else 4.4)), 3.0)


func _draw() -> void:
	var low: bool = CaseState.health <= CaseState.BAR + 0.5
	for i: int in CaseState.MAX_HEALTH_BARS:
		_bar(i, part(CaseState.health, i), part(_ghost, i), (RED if low else BONE).lightened(pulse(i) * 0.35), pulse(i))
	if CaseState.has_mod("vest"):
		_bar(CaseState.MAX_HEALTH_BARS, CaseState.armor / CaseState.BAR, 0.0, VEST)
	var x: float = (BAR.x + GAP) * CaseState.health_bars() + 14.0
	for i: int in CaseState.medkits:
		var at: Vector2 = Vector2(x + i * 17.0, BAR.y * 0.5)
		draw_rect(Rect2(at - Vector2(7, 7), Vector2(14, 14)), Color(0, 0, 0, 0.5))
		draw_rect(Rect2(at - Vector2(6, 6), Vector2(12, 12)), Color("d8d2c2"))
		draw_rect(Rect2(at - Vector2(1.6, 4.4), Vector2(3.2, 8.8)), RED)
		draw_rect(Rect2(at - Vector2(4.4, 1.6), Vector2(8.8, 3.2)), RED)


func _bar(i: int, full: float, ghost: float, color: Color, beat: float = 0.0) -> void:
	var at: Vector2 = Vector2(i * (BAR.x + GAP), 0)
	_slab(at - Vector2(1.5, 1.5), BAR + Vector2(3, 3), 1.0, Color(0, 0, 0, 0.55))
	if beat > 0.0:
		_slab(at - Vector2(3, 3), BAR + Vector2(6, 6), 1.0, Color(color, 0.2 * beat))
	_slab(at, BAR, 1.0, Color(color, 0.16))
	if ghost > full:
		_slab(at, BAR, ghost, Color(1.0, 0.85, 0.7, 0.55))
	if full > 0.0:
		_slab(at, BAR, full, color)
	# Scratched enamel. They came out of something else.
	for k: int in 3:
		var x: float = at.x + SLANT + 9.0 + fmod((i * 3 + k) * 13.7, BAR.x - 14.0)
		draw_line(Vector2(x, at.y + 1), Vector2(x - 3, at.y + BAR.y - 1), Color(0, 0, 0, 0.3), 1.0)


func _slab(at: Vector2, size: Vector2, full: float, color: Color) -> void:
	var wide: float = size.x * full
	draw_colored_polygon(PackedVector2Array([at + Vector2(SLANT, 0), at + Vector2(SLANT + wide, 0), at + Vector2(wide, size.y), at + Vector2(0, size.y)]), color)
