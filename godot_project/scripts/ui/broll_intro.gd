class_name BrollIntro
extends CanvasLayer
## The street with nobody on it, and Howard over the top. Six slow shots of the real hub, about thirty seconds, and Space ends it at any point.
## Everybody is out of sight while it runs, and everything is put back as it was.

signal finished

## [from, to, looking at first, looking at last]. One for each line of `intro` in the vault.
const SHOTS: Array[Array] = [
	[Vector3(-31.0, 0.32, -1.6), Vector3(-26.0, 0.4, -0.9), Vector3(-10.0, 2.6, 0.6), Vector3(-8.0, 2.8, 1.4)],
	[Vector3(-13.0, 0.34, -3.2), Vector3(-9.6, 0.3, -3.4), Vector3(-6.2, 1.5, 7.8), Vector3(-5.4, 1.7, 7.8)],
	[Vector3(24.6, 1.25, 8.6), Vector3(24.9, 1.4, 10.4), Vector3(26.6, 1.7, 14.6), Vector3(26.4, 1.9, 15.0)],
	[Vector3(-7.6, 4.5, 5.0), Vector3(-7.0, 4.7, 5.4), Vector3(-5.6, 4.95, 7.6), Vector3(-5.6, 5.0, 7.6)],
	[Vector3(-35.0, 7.4, 1.6), Vector3(-28.0, 8.8, 0.6), Vector3(4.0, 1.0, 0.0), Vector3(12.0, 2.6, 0.0)],
	[Vector3(-22.1, 0.9, -4.4), Vector3(-22.5, 0.62, -5.9), Vector3(-22.65, 0.95, -8.0), Vector3(-22.65, 0.55, -8.0)],
]
const LEAST: float = 4.4
## Black on either side of what he says.
const AIR: float = 0.35
const READS: float = 5.6
const BAR: float = 0.115

var shot: int = -1

var _zone: Zone
var _camera: Camera3D
var _words: Label
var _dark: ColorRect
var _left: float = 0.0
var _long: float = 1.0
var _over: bool = false
var _lines: Array[Dictionary] = []


static func play(zone: Zone) -> BrollIntro:
	var out: BrollIntro = BrollIntro.new()
	out._zone = zone
	zone.add_child(out)
	return out


func _ready() -> void:
	layer = 21
	_zone.howard.hold(true)
	_zone.hud.visible = false
	(_zone.get_node("People") as Node3D).visible = false
	_lines = LoreDB.all_lines("intro")
	_camera = Camera3D.new()
	_camera.near = 0.05
	_camera.far = 160.0
	_camera.fov = 48.0
	add_child(_camera)
	_camera.make_current()
	for top: bool in [true, false]:
		var bar: ColorRect = ColorRect.new()
		bar.color = Color.BLACK
		bar.set_anchors_preset(Control.PRESET_FULL_RECT)
		if top:
			bar.anchor_bottom = BAR
		else:
			bar.anchor_top = 1.0 - BAR
		add_child(bar)
	_dark = ColorRect.new()
	_dark.color = Color.BLACK
	_dark.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_dark)
	_words = _label(22, Color("d8d2c2"), 1.0 - BAR * 0.72)
	_words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var skip: Label = _label(14, Color(0.7, 0.68, 0.62, 0.6), 0.03)
	skip.text = "[SPACE] Skip Cutscene"
	skip.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	skip.offset_right = -28
	_next()


func _label(size: int, color: Color, down: float) -> Label:
	var out: Label = Label.new()
	out.anchor_right = 1.0
	out.anchor_top = down
	out.anchor_bottom = down
	out.add_theme_font_size_override("font_size", size)
	out.add_theme_color_override("font_color", color)
	add_child(out)
	return out


func _next() -> void:
	shot += 1
	if shot >= SHOTS.size():
		end()
		return
	var said: String = _lines[shot]["text"] if shot < _lines.size() else ""
	_words.text = said
	_long = _lasts(said)
	VoiceBank.say_flat("HOWARD", said)
	_left = _long
	if shot == 2:
		var pipe: Tween = create_tween()
		for wait: float in [0.1, 0.9, 0.35]:
			pipe.tween_interval(wait)
			pipe.tween_callback(func() -> void: SoundBank.play_at("knock", Vector3(26.9, 1.9, 13.2), 2.0))
	elif shot == 3:
		get_tree().call_group(&"ravens", &"caw")
	elif shot == 5:
		SoundBank.play_flat("learn", -22.0, 0.5)


static func _lasts(said: String) -> float:
	var wanted: float = maxf(LEAST, VoiceBank.seconds("HOWARD", said) + AIR)
	# With no recording, it only has to be long enough to read.
	return wanted if VoiceBank.clip("HOWARD", said) != null else minf(wanted, READS)


## All of it, if nobody touches anything.
static func running_time() -> float:
	var out: float = 0.0
	for line: Dictionary in LoreDB.all_lines("intro"):
		out += _lasts(line["text"])
	return out


func _process(delta: float) -> void:
	if _over:
		return
	_left -= delta
	var t: float = 1.0 - clampf(_left / _long, 0.0, 1.0)
	var now: Array = SHOTS[mini(shot, SHOTS.size() - 1)]
	var eased: float = smoothstep(-0.25, 1.25, t)
	_camera.look_at_from_position((now[0] as Vector3).lerp(now[1], eased), (now[2] as Vector3).lerp(now[3], eased))
	# A dip to black between one shot and the next.
	_dark.color.a = clampf(maxf(1.0 - t * _long / 0.7, 1.0 - _left / 0.5), 0.0, 1.0)
	_words.modulate.a = clampf(minf(t * _long - 0.4, _left) * 2.5, 0.0, 1.0)
	if _left <= 0.0:
		_next()


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("walk_away") or event.is_action_pressed("ui_accept") or event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		end()


func end() -> void:
	if _over:
		return
	_over = true
	VoiceBank.hush()
	(_zone.get_node("People") as Node3D).visible = true
	_zone.hud.visible = true
	_zone.howard.camera().make_current()
	_zone.howard.hold(false)
	finished.emit()
	queue_free()
