class_name AnatomyPlate
extends Node3D
## A framed plate off a surgery wall: ink on old paper, drawn once. A diagram, the way a textbook does it. The node's +Z faces the room.

@export var plate: String = "ribs"
@export var size: Vector2 = Vector2(0.5, 0.66)


func _ready() -> void:
	var frame: Material = PBRMaterialLibrary.worn(Color("2a1d14"), 0.4, 0.0, 0.2)
	add_child(MeshKit.instance(MeshKit.box(Vector3(size.x + 0.05, size.y + 0.05, 0.025), 0.006), frame))
	var card: QuadMesh = QuadMesh.new()
	card.size = size
	var paper: StandardMaterial3D = StandardMaterial3D.new()
	paper.roughness = 0.35
	paper.albedo_color = Color("b8ab8a")
	var sheet: MeshInstance3D = MeshKit.instance(card, paper, Vector3(0, 0, 0.0135))
	add_child(sheet)
	if DisplayServer.get_name() == "headless":
		return
	var view: SubViewport = SubViewport.new()
	view.size = Vector2i(size * 900.0)
	view.msaa_2d = Viewport.MSAA_4X
	view.render_target_update_mode = SubViewport.UPDATE_ONCE
	var ink: PlateInk = PlateInk.new()
	ink.plate = plate
	ink.size = Vector2(view.size)
	view.add_child(ink)
	add_child(view)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	if not is_inside_tree():
		return
	var picture: Image = view.get_texture().get_image()
	view.queue_free()
	picture.generate_mipmaps()
	paper.albedo_texture = ImageTexture.create_from_image(picture)
	paper.albedo_color = Color.WHITE


class PlateInk:
	extends Control

	const INK: Color = Color("2b2018")
	const RED: Color = Color("7a2f24")

	var plate: String = ""

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color("b8ab8a"))
		draw_rect(Rect2(size * 0.04, size * 0.92), Color(INK, 0.5), false, size.x * 0.003, true)
		match plate:
			"ribs": _ribs()
			"heart": _heart()
			"chart": _chart()

	func _line(points: Array[Vector2], wide: float, color: Color = INK) -> void:
		var curve: Curve2D = Curve2D.new()
		for i: int in points.size():
			var before: Vector2 = points[maxi(0, i - 1)]
			var after: Vector2 = points[mini(points.size() - 1, i + 1)]
			var lean: Vector2 = (after - before) * size / 6.0
			curve.add_point(points[i] * size, -lean, lean)
		draw_polyline(curve.tessellate(4, 3.0), color, wide * size.x, true)

	func _name(words: String, at: Vector2, tall: float, color: Color = INK) -> void:
		var points: int = int(tall * size.y)
		var wide: float = ThemeDB.fallback_font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x
		draw_string(ThemeDB.fallback_font, at * size - Vector2(wide * 0.5, 0), words, HORIZONTAL_ALIGNMENT_LEFT, -1, points, color)

	## Twelve pairs, a breastbone and a spine. Somebody has written on it in pencil.
	func _ribs() -> void:
		_name("THORAX", Vector2(0.5, 0.115), 0.045)
		for i: int in 15:
			var y: float = 0.19 + i * 0.046
			draw_rect(Rect2(Vector2(0.475, y) * size, Vector2(0.05, 0.034) * size), Color(INK, 0.45), false, size.x * 0.005, true)
		for i: int in 11:
			var y: float = 0.21 + i * 0.047
			var wide: float = 0.33 * sin(lerpf(0.75, 2.25, i / 10.0))
			var drop: float = lerpf(0.03, 0.12, i / 10.0)
			for side: float in [-1.0, 1.0]:
				for edge: float in [0.0, 0.014]:
					if i < 7:
						_line([Vector2(0.5 + side * 0.03, y + edge), Vector2(0.5 + side * wide * 0.72, y - 0.012 + edge), Vector2(0.5 + side * wide, y + drop * 0.6 + edge), Vector2(0.5 + side * wide * 0.7, y + drop + 0.035 + edge), Vector2(0.5 + side * 0.055, y + drop * 0.55 + 0.02 + edge)], 0.0055)
					else:
						_line([Vector2(0.5 + side * 0.03, y + edge), Vector2(0.5 + side * wide * 0.7, y + edge), Vector2(0.5 + side * wide, y + drop * 0.7 + edge)], 0.0055)
		draw_colored_polygon(PackedVector2Array([Vector2(0.462, 0.23) * size, Vector2(0.538, 0.23) * size, Vector2(0.526, 0.54) * size, Vector2(0.5, 0.59) * size, Vector2(0.474, 0.54) * size]), Color("a3966f"))
		_line([Vector2(0.462, 0.23), Vector2(0.474, 0.54), Vector2(0.5, 0.59), Vector2(0.526, 0.54), Vector2(0.538, 0.23)], 0.006)
		# The fourth one down has a number on it that isn't medical.
		_line([Vector2(0.79, 0.37), Vector2(0.86, 0.31)], 0.003, Color("4a4a4e"))
		_name("No. 9 ?", Vector2(0.84, 0.295), 0.03, Color("4a4a4e"))
		_name("PLATE IV", Vector2(0.5, 0.93), 0.026)

	func _heart() -> void:
		_name("COR", Vector2(0.5, 0.125), 0.055)
		_line([Vector2(0.44, 0.36), Vector2(0.27, 0.42), Vector2(0.24, 0.57), Vector2(0.36, 0.73), Vector2(0.56, 0.83), Vector2(0.71, 0.66), Vector2(0.72, 0.49), Vector2(0.6, 0.37), Vector2(0.44, 0.36)], 0.009)
		_line([Vector2(0.5, 0.37), Vector2(0.52, 0.55), Vector2(0.57, 0.8)], 0.005, RED)
		_line([Vector2(0.52, 0.52), Vector2(0.62, 0.6), Vector2(0.66, 0.7)], 0.004, RED)
		_line([Vector2(0.51, 0.47), Vector2(0.4, 0.56), Vector2(0.36, 0.66)], 0.004, RED)
		for side: float in [0.0, 0.075]:
			_line([Vector2(0.45 + side, 0.37), Vector2(0.44 + side, 0.27), Vector2(0.54 + side * 0.4, 0.2 + side * 0.7), Vector2(0.66 - side, 0.27 + side * 0.4), Vector2(0.67 - side, 0.37)], 0.007)
		_line([Vector2(0.33, 0.41), Vector2(0.32, 0.24)], 0.007)
		_line([Vector2(0.4, 0.37), Vector2(0.39, 0.24)], 0.007)
		for i: int in 16:
			var y: float = 0.45 + i * 0.022
			_line([Vector2(0.29 + absf(i - 5) * 0.012, y), Vector2(0.37 + absf(i - 6) * 0.008, y + 0.012)], 0.002, Color(INK, 0.55))
		_name("PLATE VII", Vector2(0.5, 0.93), 0.028)

	func _chart() -> void:
		var rows: Array[String] = ["C", "O A", "L S T", "R E E T", "H O L D S", "I T S B R E", "A T H T I L L S", "P R I N G T H A W"]
		var down: float = 0.17
		for i: int in rows.size():
			var tall: float = 0.115 * pow(0.79, i)
			_name(rows[i], Vector2(0.5, down), tall)
			down += tall * 0.55 + 0.045
