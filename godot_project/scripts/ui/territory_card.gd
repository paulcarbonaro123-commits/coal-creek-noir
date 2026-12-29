class_name TerritoryCard
extends CanvasLayer
## Whose street this is, on one sheet of paper: the place, the vice, the man who sells it, and four things to do about him. The words are LoreDB.territory. Any key puts it away.

signal finished

const PAPER: Vector2 = Vector2(1010, 560)
const INK: Color = Color("1d1714")
const OXBLOOD: Color = Color("6f1a1c")
const TYPES: float = 3.2

var _howard: Howard
var _sheet: Sheet
var _time: float = 0.0
var _over: bool = false
var _closed: bool = false


## `closed` is the same sheet at the other end of the case, with a different stamp on it.
static func play(host: Node, howard: Howard, closed: bool = false) -> TerritoryCard:
	var out: TerritoryCard = TerritoryCard.new()
	out._closed = closed
	out._howard = howard
	host.add_child(out)
	return out


func _ready() -> void:
	layer = 21
	_howard.hold(true)
	var shade: ColorRect = ColorRect.new()
	shade.color = Color(0.008, 0.007, 0.008, 0.9)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	_sheet = Sheet.new()
	_sheet.closed = _closed
	_sheet.set_anchors_preset(Control.PRESET_CENTER)
	_sheet.rotation = -0.014
	add_child(_sheet)
	SoundBank.play_flat("paper", -6.0, 0.8)
	SoundBank.play_flat("learn", -14.0, 0.5)


func _process(delta: float) -> void:
	var before: float = _time
	_time += delta
	_sheet.typed = clampf(_time / TYPES, 0.0, 1.0)
	_sheet.time = _time
	_sheet.scale = Vector2.ONE * minf(get_viewport().get_visible_rect().size.x / (PAPER.x + 120.0), get_viewport().get_visible_rect().size.y / (PAPER.y + 110.0)) * (1.0 + 0.05 * exp(-_time * 7.0))
	_sheet.queue_redraw()
	if _time < TYPES and int(_time / 0.09) != int(before / 0.09):
		SoundBank.play_flat("dry_fire", -26.0, randf_range(1.5, 1.9))


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("walk_away") or event.is_action_pressed("ui_accept") or event.is_action_pressed("pause") or event.is_action_pressed("interact") or event.is_action_pressed("fire"):
		get_viewport().set_input_as_handled()
		# The first press finishes the typing.
		if _time < TYPES and _time > 0.4:
			_time = TYPES
		elif _time >= TYPES:
			end()


func end() -> void:
	if _over:
		return
	_over = true
	SoundBank.play_flat("paper", -10.0, 1.2)
	_howard.hold(false)
	finished.emit()
	queue_free()


class Sheet:
	extends Control

	var typed: float = 0.0
	var time: float = 0.0
	var closed: bool = false

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var font: Font = get_theme_default_font()
		var o: Vector2 = -PAPER * 0.5
		var words: Dictionary[String, String] = LoreDB.territory
		var card: Dictionary = LoreDB.territory_of(1)
		draw_rect(Rect2(o + Vector2(9, 12), PAPER), Color(0, 0, 0, 0.55))
		draw_rect(Rect2(o, PAPER), Color("b9a987"))
		for i: int in 40:
			var y: float = o.y + PAPER.y * i / 40.0
			draw_rect(Rect2(o.x, y, PAPER.x, PAPER.y / 40.0), Color(0.25, 0.16, 0.08, 0.03 + 0.05 * absf(sin(i * 1.7))))
		draw_rect(Rect2(o + Vector2(14, 14), PAPER - Vector2(28, 28)), Color(INK, 0.55), false, 1.5)
		_portrait(o + Vector2(44, 92))
		draw_rect(Rect2(o + Vector2(14, 14), Vector2(PAPER.x - 28, 46)), OXBLOOD)
		_type(font, o + Vector2(36, 45), "%s     %s" % [words["world"], words["place"].to_upper()], 24, Color("e6d8b8"), 0.0)
		draw_string(font, o + Vector2(PAPER.x - 336, 44), "TERRITORY DOSSIER", HORIZONTAL_ALIGNMENT_RIGHT, 300, 15, Color("e6d8b8", 0.7))
		var x: float = 372.0
		_type(font, o + Vector2(x, 98), "VICE", 13, Color(OXBLOOD, 0.9), 0.05)
		_type(font, o + Vector2(x, 126), words["vice"], 27, INK, 0.08)
		_type(font, o + Vector2(x, 168), "DISTRIBUTOR", 13, Color(OXBLOOD, 0.9), 0.2)
		_type(font, o + Vector2(x, 200), words["boss"], 31, INK, 0.24)
		_type(font, o + Vector2(x, 224), "\"%s\"" % words["alias"], 18, Color(INK, 0.85), 0.32)
		_type(font, o + Vector2(x, 254), words["trade"] + ".", 16, Color(INK, 0.8), 0.4)
		_type(font, o + Vector2(x, 276), words["habit"] + ".", 16, Color(INK, 0.8), 0.48)
		draw_line(o + Vector2(x, 298), o + Vector2(PAPER.x - 44, 298), Color(INK, 0.4), 1.0)
		_type(font, o + Vector2(x, 326), "HOW HE COMES OUT", 13, Color(OXBLOOD, 0.9), 0.55)
		for i: int in 4:
			_type(font, o + Vector2(x, 358 + i * 36), "%d.   %s." % [i + 1, words["step%d" % (i + 1)]], 19, INK, 0.6 + i * 0.08)
		_type(font, o + Vector2(x, PAPER.y - 26), card["blurb"], 15, Color(OXBLOOD, 0.95), 0.84)
		if typed >= 1.0:
			# Rubber, pressed on by somebody who enjoyed it.
			draw_set_transform(o + Vector2(PAPER.x - 210, 214), 0.17, Vector2.ONE)
			draw_rect(Rect2(-92, -26, 184, 46), Color(OXBLOOD, 0.75), false, 3.0)
			draw_string(font, Vector2(-92, 8), "CLOSED" if closed else str(card["vice"]).to_upper(), HORIZONTAL_ALIGNMENT_CENTER, 184, 28, Color(OXBLOOD, 0.75))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			draw_string(font, o + Vector2(PAPER.x - 336, PAPER.y - 26), "[SPACE] Six to go" if closed else "[SPACE] Go to work", HORIZONTAL_ALIGNMENT_RIGHT, 300, 15, Color(INK, 0.55 + 0.25 * sin(time * 2.4)))

	func _type(font: Font, at: Vector2, words: String, size: int, color: Color, from: float) -> void:
		var count: int = int(clampf((typed - from) / 0.14, 0.0, 1.0) * words.length())
		if count > 0:
			draw_string(font, at, words.left(count), HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)

	## Not a photograph: nobody has a good one. Hat, collar, mustache, and what's in his hand.
	func _portrait(at: Vector2) -> void:
		var size: Vector2 = Vector2(290, 392)
		draw_rect(Rect2(at + Vector2(4, 5), size), Color(0, 0, 0, 0.35))
		draw_rect(Rect2(at, size), Color("d8ccb0"))
		var frame: Rect2 = Rect2(at + Vector2(12, 12), size - Vector2(24, 62))
		draw_rect(frame, Color("241c1b"))
		for i: int in 9:
			draw_circle(at + Vector2(206, 96), 104.0 - i * 9.0, Color(0.85, 0.5, 0.2, 0.035), true, -1.0, true)
		var maroon: Color = Color("571a22")
		var skin: Color = Color("a98468")
		var dark: Color = Color("0e0b0c")
		var m: Vector2 = at + Vector2(145, 0)
		draw_colored_polygon(_from(m, [[-128, 342], [-118, 246], [-70, 214], [-26, 200], [26, 200], [70, 214], [118, 246], [128, 342]]), maroon)
		draw_colored_polygon(_from(m, [[-26, 200], [26, 200], [14, 342], [-14, 342]]), Color("cfc4ae"))
		draw_colored_polygon(_from(m, [[-30, 198], [-10, 342], [-56, 342], [-52, 232]]), maroon.darkened(0.45))
		draw_colored_polygon(_from(m, [[30, 198], [10, 342], [56, 342], [52, 232]]), maroon.darkened(0.45))
		draw_colored_polygon(_from(m, [[-22, 208], [0, 216], [22, 208], [22, 230], [0, 222], [-22, 230]]), dark)
		draw_colored_polygon(_from(m, [[-24, 172], [24, 172], [28, 206], [0, 214], [-28, 206]]), skin.darkened(0.3))
		draw_colored_polygon(_from(m, [[-40, 112], [40, 112], [42, 150], [28, 184], [0, 194], [-28, 184], [-42, 150]]), skin)
		draw_colored_polygon(_from(m, [[-40, 112], [40, 112], [41, 136], [-41, 136]]), Color(0.05, 0.03, 0.03, 0.72))
		draw_colored_polygon(_from(m, [[-30, 172], [-16, 158], [0, 162], [16, 158], [30, 172], [12, 168], [0, 170], [-12, 168]]), dark)
		draw_colored_polygon(_from(m, [[-78, 116], [78, 116], [66, 106], [44, 102], [38, 62], [14, 54], [0, 60], [-14, 54], [-38, 62], [-44, 102], [-66, 106]]), dark)
		draw_colored_polygon(_from(m, [[-44, 102], [44, 102], [42, 90], [-42, 90]]), OXBLOOD)
		# The mark on his neck: two horns and a beard.
		draw_polyline(_from(m, [[-40, 196], [-34, 184], [-28, 194], [-22, 184], [-16, 196]]), Color(dark, 0.9), 2.0, true)
		draw_colored_polygon(_from(m, [[92, 342], [92, 268], [98, 256], [98, 232], [108, 232], [108, 256], [114, 268], [114, 342]]), Color("1d3a2a"))
		draw_string(get_theme_default_font(), at + Vector2(0, size.y - 20), "A. TUNN. No good likeness.", HORIZONTAL_ALIGNMENT_CENTER, size.x, 15, Color(INK, 0.8))

	func _from(at: Vector2, spots: Array) -> PackedVector2Array:
		var out: PackedVector2Array = PackedVector2Array()
		for spot: Array in spots:
			out.append(at + Vector2(spot[0], spot[1]))
		return out
