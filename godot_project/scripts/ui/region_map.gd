class_name RegionMap
extends CanvasLayer
## Howard's folding map, on M. Three panels open one after another onto the valley. Marrow Creek is home. The rest is drawn, and not built.
## The margin is where he keeps track of what he has said he'd do.

const PAPER: Vector2 = Vector2(1080, 640)
const PANELS: int = 3
## Where each place in LoreDB.regions sits on the paper.
const SPOTS: Dictionary[String, Vector2] = {
	"marrow_creek": Vector2(520, 372), "new_marrow_creek": Vector2(196, 236), "sovereign_ridge": Vector2(862, 180), "city_hall": Vector2(760, 474),
}
const HOME: String = "marrow_creek"
## How close a click has to be.
const NEAR: float = 90.0

var opened: bool = false

var _howard: Howard
var _root: Control
var _panels: Array[Control] = []
var _shade: ColorRect
var _tween: Tween


func _ready() -> void:
	layer = 8
	visible = false
	_shade = ColorRect.new()
	_shade.color = Color(0.0, 0.0, 0.0, 0.62)
	_shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_shade)
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_CENTER)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	for i: int in PANELS:
		var panel: Control = Control.new()
		panel.clip_contents = true
		panel.size = Vector2(PAPER.x / PANELS, PAPER.y)
		panel.position = Vector2(PAPER.x / PANELS * i, 0) - PAPER * 0.5
		var sheet: Sheet = Sheet.new()
		sheet.size = PAPER
		sheet.position.x = -PAPER.x / PANELS * i
		panel.add_child(sheet)
		var fold: ColorRect = ColorRect.new()
		fold.name = "Fold"
		fold.size = panel.size
		fold.color = Color(0, 0, 0, 0)
		fold.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.add_child(fold)
		panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_root.add_child(panel)
		_panels.append(panel)


func watch(howard: Howard) -> void:
	_howard = howard


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("map") and (opened or not _howard.is_busy()):
		get_viewport().set_input_as_handled()
		toggle()
	elif opened and event.is_action_pressed("choice_1"):
		get_viewport().set_input_as_handled()
		travel(HOME)
	elif opened and event.is_action_pressed("choice_2"):
		get_viewport().set_input_as_handled()
		travel("new_marrow_creek")
	elif opened and event.is_action_pressed("fire") and event is InputEventMouseButton:
		get_viewport().set_input_as_handled()
		travel(_place_under((event as InputEventMouseButton).position))
	elif opened and (event.is_action_pressed("pause") or event.is_action_pressed("walk_away")):
		get_viewport().set_input_as_handled()
		toggle()


## Folds it up and drives, if there's a road there and a reason.
func travel(place: String) -> void:
	var zone: Zone = get_parent() as Zone
	if place.is_empty() or place == zone.id():
		return
	if not SceneTravel.can_go(place):
		SoundBank.play_flat("dry_fire", -14.0, 0.8)
		return
	toggle()
	zone.drive_to(place)


func _place_under(point: Vector2) -> String:
	var on_paper: Vector2 = _root.get_global_transform().affine_inverse() * point + PAPER * 0.5
	for place: String in SPOTS:
		if SceneTravel.SCENES.has(place) and SPOTS[place].distance_to(on_paper) < NEAR:
			return place
	return ""


func toggle() -> void:
	opened = not opened
	_howard.hold(opened)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if opened else Input.MOUSE_MODE_CAPTURED
	SoundBank.play_flat("paper", -8.0, 1.0 if opened else 1.2)
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	var window: Vector2 = _shade.get_viewport_rect().size
	var fit: float = minf(window.x / (PAPER.x + 80.0), window.y / (PAPER.y + 60.0))
	_root.scale = Vector2.ONE * minf(fit, 1.6)
	if opened:
		visible = true
		for panel: Control in _panels:
			(panel.get_child(0) as Sheet).zone = get_parent() as Zone
			(panel.get_child(0) as Sheet).queue_redraw()
		_shade.modulate.a = 0.0
		_tween.tween_property(_shade, "modulate:a", 1.0, 0.2)
		_fold_to(0.0)
		# It comes out of the coat, then the middle, then left, then right.
		_tween.parallel().tween_property(_root, "rotation", -0.012, 0.4).from(0.12).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		for i: int in [1, 0, 2]:
			_tween.tween_method(_open_panel.bind(i), 0.0, 1.0, 0.17).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	else:
		_tween.tween_method(_fold_to, 1.0, 0.0, 0.2)
		_tween.parallel().tween_property(_shade, "modulate:a", 0.0, 0.2)
		_tween.tween_callback(hide)


func _fold_to(amount: float) -> void:
	for i: int in PANELS:
		_open_panel(amount, i)


## Opens a panel about its crease with the middle one, in shadow until it lies flat.
func _open_panel(amount: float, i: int) -> void:
	var panel: Control = _panels[i]
	panel.pivot_offset = Vector2([panel.size.x, panel.size.x * 0.5, 0.0][i], PAPER.y * 0.5)
	panel.scale.x = maxf(amount, 0.001)
	(panel.get_node("Fold") as ColorRect).color.a = (1.0 - amount) * 0.7


class Sheet:
	extends Control
	## Ink on old paper. Drawn again each time it is unfolded, because he writes on it.

	const INK: Color = Color("3a2c20")
	const RED: Color = Color("8c2f22")
	const CHECK: Vector2 = Vector2(296, 262)
	const PER_METER: float = 3.5

	var zone: Zone

	var _stains: NoiseTexture2D

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		var noise: FastNoiseLite = FastNoiseLite.new()
		noise.seed = 1911
		noise.frequency = 0.006
		noise.fractal_octaves = 5
		_stains = NoiseTexture2D.new()
		_stains.width = 540
		_stains.height = 320
		_stains.noise = noise
		var ramp: Gradient = Gradient.new()
		ramp.colors = PackedColorArray([Color("8f7650"), Color("c3ab7c"), Color("d8c598")])
		ramp.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
		_stains.color_ramp = ramp
		_stains.changed.connect(queue_redraw)

	func _draw() -> void:
		draw_texture_rect(_stains, Rect2(Vector2.ZERO, PAPER), false)
		var font: Font = get_theme_default_font()
		_ridges()
		# The creek, and the railroad beside it.
		var creek: PackedVector2Array = _wander(Vector2(60, 560), Vector2(1030, 300), 34.0, 3)
		draw_polyline(creek, Color(0.24, 0.36, 0.4, 0.55), 6.0, true)
		draw_string(font, Vector2(300, 566), "Coal Creek", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.24, 0.36, 0.4, 0.85))
		var home: Vector2 = SPOTS[HOME]
		for id: String in SPOTS:
			if id != HOME:
				_road(home, SPOTS[id])
		for region: Dictionary in LoreDB.regions:
			_place(font, region)
		# Creases, a cup ring, and a torn-soft edge.
		for i: int in range(1, PANELS):
			var x: float = PAPER.x / PANELS * i
			draw_line(Vector2(x, 0), Vector2(x, PAPER.y), Color(0.2, 0.14, 0.08, 0.35), 3.0)
			draw_line(Vector2(x + 2.5, 0), Vector2(x + 2.5, PAPER.y), Color(1, 0.95, 0.8, 0.25), 1.5)
		draw_line(Vector2(0, PAPER.y * 0.5), Vector2(PAPER.x, PAPER.y * 0.5), Color(0.2, 0.14, 0.08, 0.22), 2.0)
		draw_arc(Vector2(948, 540), 48, 0.3, 5.8, 48, Color(0.3, 0.17, 0.07, 0.28), 5.0, true)
		draw_rect(Rect2(Vector2(10, 10), PAPER - Vector2(20, 20)), Color(INK, 0.55), false, 2.0)
		draw_string(font, Vector2(40, 52), "THE VALLEY", HORIZONTAL_ALIGNMENT_LEFT, -1, 26, INK)
		draw_string(font, Vector2(40, 76), "March 2026. Corrected by hand.", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(INK, 0.8))
		_compass(Vector2(1010, 70), font)
		_margin(font)
		if CaseState.circled != Vector3.INF:
			_block(font)

	func _ridges() -> void:
		for band: int in 3:
			for i: int in 15:
				var x: float = 40.0 + i * 70.0 + (hash(i * 3 + band) % 40)
				var y: float = 112.0 + band * 26.0 + (hash(i * 7 + band) % 26) + absf(x - 540.0) * 0.03
				var tall: float = 16.0 + (hash(i + band * 11) % 14)
				draw_polyline(PackedVector2Array([Vector2(x - tall, y + tall * 0.7), Vector2(x, y), Vector2(x + tall * 0.9, y + tall * 0.7)]), Color(INK, 0.42), 1.5, true)
				draw_line(Vector2(x + 3, y + 5), Vector2(x + tall * 0.55, y + tall * 0.66), Color(INK, 0.25), 1.0, true)

	func _road(from: Vector2, to: Vector2) -> void:
		var path: PackedVector2Array = _wander(from, to, 22.0, int(to.x))
		for i: int in range(0, path.size() - 1, 2):
			draw_line(path[i], path[i + 1], Color(RED, 0.8), 2.4, true)

	func _wander(from: Vector2, to: Vector2, sway: float, seed_value: int) -> PackedVector2Array:
		var out: PackedVector2Array = PackedVector2Array()
		var side: Vector2 = (to - from).orthogonal().normalized()
		for i: int in 41:
			var t: float = i / 40.0
			out.append(from.lerp(to, t) + side * sin(t * 9.0 + seed_value) * sway * sin(t * PI))
		return out

	func _place(font: Font, region: Dictionary) -> void:
		var id: String = region["id"]
		var at: Vector2 = SPOTS[id]
		var home: bool = id == HOME
		if home:
			draw_circle(at, 9.0, RED)
			draw_arc(at, 17.0, 0, TAU, 32, RED, 2.5, true)
		else:
			draw_circle(at, 6.0, Color(INK, 0.9))
		match id:
			"new_marrow_creek":
				for i: int in 11:
					var p: Vector2 = at + Vector2((hash(i * 5) % 150) - 75, -14 - (hash(i * 9) % 46))
					draw_polyline(PackedVector2Array([p + Vector2(-6, 13), p, p + Vector2(6, 13)]), Color(INK, 0.6), 1.5, true)
			"sovereign_ridge":
				for i: int in 13:
					draw_line(at + Vector2(-84 + i * 14, -24), at + Vector2(-77 + i * 14, -26), Color(RED, 0.9), 2.5, true)
			"city_hall":
				draw_rect(Rect2(at + Vector2(-13, -30), Vector2(26, 17)), Color(INK, 0.7), false, 2.0)
				draw_polyline(PackedVector2Array([at + Vector2(-17, -30), at + Vector2(0, -42), at + Vector2(17, -30)]), Color(INK, 0.7), 2.0, true)
		var note_width: float = 250.0
		var left: float = clampf(at.x - note_width * 0.5, 30.0, PAPER.x - note_width - 30.0)
		draw_string(font, Vector2(left, at.y + 38), str(region["name"]).to_upper(), HORIZONTAL_ALIGNMENT_CENTER, note_width, 18 if home else 16, RED if home else INK)
		draw_string(font, Vector2(left, at.y + 55), region["kind"], HORIZONTAL_ALIGNMENT_CENTER, note_width, 12, Color(INK, 0.85))
		if zone != null and SceneTravel.SCENES.has(id):
			var amber: Color = Color("7c3a06")
			if id == zone.id():
				draw_string(font, Vector2(left, at.y - 26), "You are here", HORIZONTAL_ALIGNMENT_CENTER, note_width, 18, amber)
			elif SceneTravel.can_go(id):
				draw_arc(at, 23.0, 0.2, TAU * 0.97, 36, amber, 2.4, true)
				draw_string(font, Vector2(left, at.y - 30), "[%d] Drive there" % (1 if home else 2), HORIZONTAL_ALIGNMENT_CENTER, note_width, 18, amber)
		draw_multiline_string(font, Vector2(left, at.y + 74), region["note"], HORIZONTAL_ALIGNMENT_CENTER, note_width, 13, 4, Color(0.16, 0.2, 0.36, 0.9))

	## The back of a diner check, tucked in over the ridges: his own drawing of Coal Street, and where the night desk said to look.
	func _block(font: Font) -> void:
		draw_set_transform(Vector2(388, 84), 0.018)
		draw_rect(Rect2(Vector2(3, 4), CHECK), Color(0, 0, 0, 0.3))
		draw_rect(Rect2(Vector2.ZERO, CHECK), Color("e4dcc0"))
		var pencil: Color = Color(0.13, 0.13, 0.16, 0.75)
		var words: String = "Coal Street"
		var mid: Vector3 = middle_for(CaseState.circled)
		if mid != Vector3.ZERO:
			words = "Mulberry Row" if mid.x < TownLayout.WEST else ("Breaker Street" if mid.x < TownLayout.EAST else "Past the Keystone")
			_breaker(pencil, mid)
		elif zone != null and not zone.sketch().is_empty():
			words = "The creek"
			for line: PackedVector3Array in zone.sketch():
				var ink: PackedVector2Array = PackedVector2Array()
				for spot: Vector3 in line:
					ink.append(on_check(spot))
				draw_polyline(ink, pencil, 1.3, true)
		else:
			_street(pencil)
		draw_string(font, on_check(Vector3(-39, 0, 1.2) + mid, mid), words, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, pencil)
		# Twice round, not quite on the same line.
		var at: Vector2 = on_check(CaseState.circled, mid)
		for go: int in 2:
			draw_arc(at + Vector2(go * 1.4, go * -1.0), 11.0 + go * 1.6, 0.4 + go, 0.4 + go + TAU * 0.96, 30, Color(0.86, 0.55, 0.14, 0.8), 2.2, true)
		draw_set_transform(Vector2.ZERO)

	func _street(pencil: Color) -> void:
		for building: Dictionary in StreetLayout.BUILDINGS:
			var z: float = 8.0 if building.get("south", false) else -20.0
			var box: Rect2 = Rect2(on_check(Vector3(building["x0"], 0, z)), Vector2((float(building["x1"]) - float(building["x0"])) * PER_METER, 12.0 * PER_METER))
			draw_rect(box, Color(pencil, 0.1))
			draw_rect(box, pencil, false, 1.2, true)
		for line: Array in [[Vector3(-40, 0, -5), Vector3(40, 0, -5)], [Vector3(-40, 0, 5), Vector3(19.5, 0, 5)], [Vector3(27, 0, 5), Vector3(40, 0, 5)], [Vector3(19.5, 0, 20), Vector3(19.5, 0, 36)], [Vector3(27, 0, 20), Vector3(27, 0, 36)],
				[Vector3(-17, 0, -20), Vector3(-17, 0, -36)], [Vector3(-17, 0, -36), Vector3(14, 0, -36)], [Vector3(14, 0, -36), Vector3(14, 0, -20)]]:
			draw_line(on_check(line[0]), on_check(line[1]), Color(pencil, 0.55), 1.2, true)

	## The other street, as much of it as fits round where she said to look.
	func _breaker(pencil: Color, mid: Vector3) -> void:
		var paper: Rect2 = Rect2(Vector2.ZERO, CHECK).grow(-3.0)
		var there: Array[Dictionary] = TownLayout.BUILDINGS + TownLayout.STATION
		for house: Dictionary in TownLayout.HOUSES:
			there.append({"x0": float(house["x"]) - 4.3, "x1": float(house["x"]) + 4.3, "face": 63.4 if house.get("south", false) else 43.6, "deep": 8.0, "south": house.get("south", false)})
		for building: Dictionary in there:
			var face: float = building["face"]
			var z: float = face if building.get("south", false) else face - float(building["deep"])
			var box: Rect2 = Rect2(on_check(Vector3(building["x0"], 0, z), mid), Vector2((float(building["x1"]) - float(building["x0"])) * PER_METER, float(building["deep"]) * PER_METER)).intersection(paper)
			if box.has_area():
				draw_rect(box, Color(pencil, 0.1))
				draw_rect(box, pencil, false, 1.2, true)

	## What the sketch is a sketch of: the middle of Coal Street, or of wherever else in town that is.
	static func middle_for(at: Vector3) -> Vector3:
		return Vector3.ZERO if at.z < 36.0 and absf(at.x) < 41.0 else Vector3(at.x, 0.0, TownLayout.MIDDLE)

	static func on_check(at: Vector3, mid: Vector3 = Vector3.ZERO) -> Vector2:
		return CHECK * 0.5 + Vector2(at.x - mid.x, at.z - mid.z) * PER_METER

	func _compass(at: Vector2, font: Font) -> void:
		draw_line(at + Vector2(0, 26), at + Vector2(0, -24), INK, 2.0, true)
		draw_line(at + Vector2(-16, 0), at + Vector2(16, 0), Color(INK, 0.6), 1.5, true)
		draw_colored_polygon(PackedVector2Array([at + Vector2(0, -34), at + Vector2(-6, -18), at + Vector2(6, -18)]), RED)
		draw_string(font, at + Vector2(-6, -38), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, INK)

	## Pencil, down the left side: a note for each favor that is open, and Luther's count.
	func _margin(font: Font) -> void:
		var pencil: Color = Color(0.13, 0.13, 0.16, 0.92)
		var y: float = 362.0
		var notes: Array[PackedStringArray] = FavorBook.margin()
		if not notes.is_empty():
			draw_string(font, Vector2(34, y), "OWED", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, RED)
			draw_line(Vector2(34, y + 5), Vector2(300, y + 3), Color(RED, 0.6), 1.5, true)
			y += 22.0
		for note: PackedStringArray in notes:
			draw_string(font, Vector2(34, y), "%s  (%s)" % [note[0], note[1]], HORIZONTAL_ALIGNMENT_LEFT, 290, 13, pencil)
			var tall: float = font.get_multiline_string_size(note[2], HORIZONTAL_ALIGNMENT_LEFT, 285, 12).y
			draw_multiline_string(font, Vector2(42, y + 15), note[2], HORIZONTAL_ALIGNMENT_LEFT, 285, 12, 3, Color(pencil, 0.8))
			y += tall + 22.0
		if CaseState.favor("manifest") == CaseState.Favor.DONE:
			draw_string(font, Vector2(700, 610), "Luther's count: %d lots of brass still lying around the block" % get_tree().get_nodes_in_group(&"loose_scrip").size(), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, pencil)
