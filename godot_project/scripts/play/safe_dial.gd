class_name SafeDial
extends CanvasLayer
## The dial, close up. A and D turn it (hold to spin), E or a click tries the number under the mark. Wrong, and it starts again. If Vera has said the numbers, they're on a scrap of
## paper in the corner.

signal finished(open: bool)

const FIRST: float = 0.28
const FAST: float = 0.045

var at: int = 0
## How many of the three are in.
var pins: int = 0

var _howard: Howard
var _face: Control
var _shown: float = 0.0
var _held: float = 0.0
var _way: int = 0
var _jolt: float = 0.0
var _done: float = -1.0
var _over: bool = false


static func play(host: Node, howard: Howard) -> SafeDial:
	var out: SafeDial = SafeDial.new()
	out._howard = howard
	host.add_child(out)
	return out


func _ready() -> void:
	layer = 9
	_howard.hold(true)
	var shade: ColorRect = ColorRect.new()
	shade.color = Color(0.008, 0.007, 0.006, 0.88)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	_face = Control.new()
	_face.set_anchors_preset(Control.PRESET_CENTER)
	_face.draw.connect(_draw_it)
	add_child(_face)


func _process(delta: float) -> void:
	_shown += (fposmod(at - _shown + 50.0, 100.0) - 50.0) * (1.0 - exp(-24.0 * delta))
	_jolt = maxf(0.0, _jolt - delta * 5.0)
	_face.scale = Vector2.ONE * _face.get_viewport_rect().size.y / 900.0
	_face.queue_redraw()
	if _done >= 0.0:
		_done -= delta
		if _done < 0.0:
			_close(true)
		return
	var way: int = int(Input.is_action_pressed("move_right")) - int(Input.is_action_pressed("move_left"))
	if way == 0 or way != _way:
		_way = way
		_held = FIRST
		return
	_held -= delta
	if _held <= 0.0:
		_held = FAST
		turn(way)


## One number round. The right one sounds different, a little: that's the whole trick of it.
func turn(by: int) -> void:
	if _done >= 0.0 or _over:
		return
	at = posmod(at + by, 100)
	if at == FloorSafe.COMBINATION[pins]:
		SoundBank.play_flat("tumbler", -7.0)
		_jolt = 0.5
	else:
		SoundBank.play_flat("dial_tick", -15.0, randf_range(0.97, 1.03))


func try_it() -> void:
	if _done >= 0.0 or _over:
		return
	if at != FloorSafe.COMBINATION[pins]:
		pins = 0
		_jolt = 1.0
		SoundBank.play_flat("dry_fire", -8.0, 0.7)
		return
	pins += 1
	SoundBank.play_flat("door_clunk", -10.0, 1.7)
	if pins == FloorSafe.COMBINATION.size():
		_done = 0.7


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("walk_away") or event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		_close(false)
	elif event.is_action_pressed("move_right"):
		turn(1)
	elif event.is_action_pressed("move_left"):
		turn(-1)
	elif event.is_action_pressed("interact") or event.is_action_pressed("fire"):
		get_viewport().set_input_as_handled()
		try_it()


func _close(open: bool) -> void:
	if _over:
		return
	_over = true
	_howard.hold(false)
	finished.emit(open)
	queue_free()


func _draw_it() -> void:
	const EACH: float = TAU / 100.0
	var font: Font = _face.get_theme_default_font()
	var o: Vector2 = Vector2(sin(_jolt * 40.0) * _jolt * 4.0, 0)
	for ring: Array in [[252.0, Color("16181a")], [240.0, Color("33383c")], [232.0, Color("1c1f22")], [118.0, Color("3a3f44")], [108.0, Color("565d63")], [92.0, Color("2c3034")]]:
		_face.draw_circle(o, ring[0], ring[1], true, -1.0, true)
	for i: int in 100:
		var turned: float = (i - _shown) * EACH - PI * 0.5
		var out: Vector2 = Vector2.from_angle(turned)
		var big: bool = i % 10 == 0
		_face.draw_line(o + out * (226.0 if i % 5 else 218.0), o + out * 230.0, Color("d8d0bc", 0.95 if big else 0.6), 2.6 if big else 1.4, true)
		if big:
			_face.draw_set_transform(o + out * 196.0, turned + PI * 0.5, Vector2.ONE)
			_face.draw_string(font, Vector2(-20, 8), str(i), HORIZONTAL_ALIGNMENT_CENTER, 40, 22, Color("d8d0bc"))
			_face.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for i: int in 24:
		var rib: Vector2 = Vector2.from_angle(i * TAU / 24.0 - _shown * EACH)
		_face.draw_line(o + rib * 94.0, o + rib * 108.0, Color(0, 0, 0, 0.45), 4.0, true)
	_face.draw_colored_polygon(PackedVector2Array([Vector2(-11, -272), Vector2(11, -272), Vector2(0, -244)]), Color("c0392b"))
	_face.draw_string(font, Vector2(-60, -286), str(at), HORIZONTAL_ALIGNMENT_CENTER, 120, 32, Color("e6d8b0"))
	for i: int in 3:
		_face.draw_circle(Vector2(-36 + i * 36, 296), 10.0, Color("d9a44a") if i < pins else Color("2a2622"), true, -1.0, true)
		_face.draw_arc(Vector2(-36 + i * 36, 296), 11.5, 0.0, TAU, 20, Color("8a7a5a"), 1.5, true)
	if CaseState.marks.has("record"):
		_face.draw_set_transform(Vector2(330, -150), 0.06, Vector2.ONE)
		_face.draw_rect(Rect2(0, 0, 210, 96), Color("cfc3a2"))
		_face.draw_string(font, Vector2(0, 40), "Tom's song", HORIZONTAL_ALIGNMENT_CENTER, 210, 17, Color("3a2c22", 0.8))
		_face.draw_string(font, Vector2(0, 74), " . ".join(PackedStringArray(FloorSafe.COMBINATION.map(func(n: int) -> String: return str(n)))), HORIZONTAL_ALIGNMENT_CENTER, 210, 27, Color("22304a"))
		_face.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	_face.draw_string(font, Vector2(-300, 360), "[A] [D] Turn     [E] Try it     [SPACE] Leave it", HORIZONTAL_ALIGNMENT_CENTER, 600, 17, Color("cfc7b4", 0.85))
