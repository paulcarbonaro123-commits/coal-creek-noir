class_name LaserHack
extends CanvasLayer
## A light lock, close up. W and S choose a ring, A and D turn it, and every beam has to get out to the rim before the clock shuffles it again. Space leaves it.

signal finished(opened: bool)

const SECONDS: Array[float] = [40.0, 55.0]
const RED: Color = Color("ff4a34")
const GREEN: Color = Color("6fe08a")
const STEEL: Color = Color("8a939c")

var logic: LaserHackLogic
var ring: int = 0
var left: float = 0.0

var _howard: Howard
var _dial: Control
var _shown: Array[float] = [0.0, 0.0, 0.0]
var _done: float = -1.0
var _over: bool = false


static func play(host: Node, howard: Howard, level: int) -> LaserHack:
	var out: LaserHack = LaserHack.new()
	out._howard = howard
	out.logic = LaserHackLogic.new(level)
	host.add_child(out)
	return out


func _ready() -> void:
	layer = 9
	_howard.hold(true)
	left = SECONDS[logic.level]
	for i: int in 3:
		_shown[i] = logic.turned[i]
	var shade: ColorRect = ColorRect.new()
	shade.color = Color(0.004, 0.006, 0.01, 0.86)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	_dial = Control.new()
	_dial.set_anchors_preset(Control.PRESET_CENTER)
	_dial.draw.connect(_draw_it)
	add_child(_dial)
	SoundBank.play_flat("laser_sweep", -18.0, 1.4)


func _process(delta: float) -> void:
	for i: int in 3:
		# The short way round.
		var off: float = fposmod(logic.turned[i] - _shown[i] + 6.0, 12.0) - 6.0
		_shown[i] += off * (1.0 - exp(-18.0 * delta))
	_dial.scale = Vector2.ONE * _dial.get_viewport_rect().size.y / 900.0
	_dial.queue_redraw()
	if _done >= 0.0:
		_done -= delta
		if _done < 0.0:
			_close(true)
		return
	left -= delta
	if left <= 0.0:
		logic.shuffle()
		left = SECONDS[logic.level]
		SoundBank.play_flat("dry_fire", -8.0, 0.6)
		CaseState.think_once("hack_late")


func turn(by: int) -> void:
	if _done >= 0.0 or _over:
		return
	var before: int = logic.lit()
	logic.turn(ring, by)
	SoundBank.play_flat("dial_tick", -8.0, 0.8 + ring * 0.12)
	if logic.lit() > before:
		SoundBank.play_flat("tumbler", -10.0, 1.6)
	if logic.is_open():
		_done = 0.9
		SoundBank.play_flat("evolve_jingle", -12.0, 1.2)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("walk_away") or event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		_close(false)
	elif event.is_action_pressed("move_left"):
		turn(-1)
	elif event.is_action_pressed("move_right"):
		turn(1)
	elif event.is_action_pressed("move_forward") or event.is_action_pressed("wager_up"):
		ring = mini(2, ring + 1)
	elif event.is_action_pressed("move_back") or event.is_action_pressed("wager_down"):
		ring = maxi(0, ring - 1)


func _close(opened: bool) -> void:
	if _over:
		return
	_over = true
	_howard.hold(false)
	finished.emit(opened)
	queue_free()


func _draw_it() -> void:
	const STEP: float = TAU / 12.0
	var font: Font = _dial.get_theme_default_font()
	_dial.draw_arc(Vector2.ZERO, 292.0, 0.0, TAU, 96, Color(STEEL, 0.35), 2.0, true)
	for i: int in 3:
		var radius: float = 96.0 + i * 68.0
		var mine: bool = i == ring
		var tone: Color = Color("d9b25e") if mine else STEEL
		for step: int in 12:
			if logic.gates[i].has(step):
				continue
			var middle: float = (step + _shown[i]) * STEP - PI * 0.5
			_dial.draw_arc(Vector2.ZERO, radius, middle - STEP * 0.46, middle + STEP * 0.46, 14, Color(tone, 0.95 if mine else 0.6), 17.0 if mine else 13.0, true)
		# A notch, to see it turn by.
		var notch: float = _shown[i] * STEP - PI * 0.5 + STEP * 0.5
		_dial.draw_circle(Vector2.from_angle(notch) * radius, 3.0, Color(0, 0, 0, 0.7))
	for beam: int in logic.beams:
		var way: Vector2 = Vector2.from_angle(beam * STEP - PI * 0.5)
		var got: int = logic.reach(beam)
		var home: bool = got == 3
		var far: float = 286.0 if home else 96.0 + got * 68.0 - 8.0
		var light: Color = GREEN if home else RED
		_dial.draw_line(way * 26.0, way * far, Color(light, 0.22), 11.0, true)
		_dial.draw_line(way * 26.0, way * far, light, 3.0, true)
		if not home:
			_dial.draw_circle(way * far, 6.0 + randf() * 3.0, Color(light, 0.7), true, -1.0, true)
		_dial.draw_circle(way * 304.0, 13.0, Color(light if home else Color(0.2, 0.2, 0.22)), true, -1.0, true)
		_dial.draw_arc(way * 304.0, 17.0, 0.0, TAU, 24, Color(STEEL, 0.8), 2.0, true)
	_dial.draw_circle(Vector2.ZERO, 24.0, Color("2a1210"), true, -1.0, true)
	_dial.draw_circle(Vector2.ZERO, 14.0 + sin(Time.get_ticks_msec() * 0.01) * 1.5, RED, true, -1.0, true)
	_dial.draw_arc(Vector2.ZERO, 330.0, -PI * 0.5, -PI * 0.5 + TAU * clampf(left / SECONDS[logic.level], 0.0, 1.0), 96, Color("d9b25e", 0.6), 3.0, true)
	_dial.draw_string(font, Vector2(-300, 384), "[W] [S] Ring     [A] [D] Turn     [SPACE] Leave it", HORIZONTAL_ALIGNMENT_CENTER, 600, 17, Color("cfc7b4", 0.85))
