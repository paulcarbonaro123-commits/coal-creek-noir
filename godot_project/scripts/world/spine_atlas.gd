class_name SpineAtlas
extends SubViewport
## Every title in town, printed once on one sheet of a thousand pixels. A spine is then two triangles and a piece of the sheet, and not forty letters. It prints itself when the first shelf
## is filled, hands the picture over with mipmaps, and goes.

const COLUMNS: int = 2
const ROWS: int = 36
const SHEET: int = 1024
const TYPE: int = 24

static var _ink: StandardMaterial3D
static var _quads: Dictionary[Vector3i, Array] = {}

var _frames: int = 0


## The gilt itself. Until the sheet is printed there is nothing on it.
static func ink() -> StandardMaterial3D:
	if _ink == null:
		_ink = StandardMaterial3D.new()
		_ink.resource_name = "gilt"
		_ink.albedo_color = Color(1, 1, 1, 0)
		_ink.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		_ink.alpha_scissor_threshold = 0.28
		_ink.roughness = 0.45
		_ink.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		var press: SpineAtlas = SpineAtlas.new()
		(Engine.get_main_loop() as SceneTree).root.add_child.call_deferred(press)
	return _ink


func _ready() -> void:
	size = Vector2i(SHEET, SHEET)
	transparent_bg = true
	disable_3d = true
	render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var font: Font = ThemeDB.fallback_font
	var cell: Vector2 = Vector2(SHEET / float(COLUMNS), SHEET / float(ROWS))
	for i: int in mini(TownSigns.TITLES.size(), COLUMNS * ROWS):
		var title: Label = Label.new()
		title.text = TownSigns.TITLES[i]
		title.position = Vector2((i % COLUMNS) * cell.x, (i / COLUMNS) * cell.y)
		title.size = cell
		title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		title.clip_text = true
		var type: int = TYPE
		while type > 10 and font.get_string_size(title.text, HORIZONTAL_ALIGNMENT_LEFT, -1, type).x > cell.x - 12.0:
			type -= 1
		title.add_theme_font_size_override("font_size", type)
		title.add_theme_color_override("font_color", Color("e0bd6c"))
		add_child(title)


func _process(_delta: float) -> void:
	_frames += 1
	if _frames < 3:
		return
	var image: Image = get_texture().get_image() if DisplayServer.get_name() != "headless" else null
	if image != null:
		image.generate_mipmaps()
		_ink.albedo_texture = ImageTexture.create_from_image(image)
		_ink.albedo_color = Color.WHITE
		# Gilt finds what light there is.
		_ink.emission_enabled = true
		_ink.emission_texture = _ink.albedo_texture
		_ink.emission_energy_multiplier = 0.22
	queue_free()


## Title `i`, lying along +X, facing +Z, so tall and as long as that makes it, or `long` if that's shorter.
static func strip(i: int, tall: float, long: float) -> Array:
	var key: Vector3i = Vector3i(i, roundi(tall * 2000.0), roundi(long * 500.0))
	if _quads.has(key):
		return _quads[key]
	var cell: Vector2 = Vector2(1.0 / COLUMNS, 1.0 / ROWS)
	# Only as much of its row as the words take up, so a short title is a big one.
	var words: float = minf(cell.x, (ThemeDB.fallback_font.get_string_size(TownSigns.TITLES[i], HORIZONTAL_ALIGNMENT_LEFT, -1, TYPE).x + 14.0) / SHEET)
	var from: Vector2 = Vector2((i % COLUMNS + 0.5) * cell.x - words * 0.5, (i / COLUMNS) * cell.y)
	cell.x = words
	var wide: float = minf(long, tall * cell.x / cell.y)
	var half: Vector2 = Vector2(wide, wide * cell.y / cell.x) * 0.5
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(-half.x, half.y, 0), Vector3(half.x, half.y, 0), Vector3(half.x, -half.y, 0), Vector3(-half.x, -half.y, 0)])
	arrays[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.BACK, Vector3.BACK, Vector3.BACK, Vector3.BACK])
	arrays[Mesh.ARRAY_TEX_UV] = PackedVector2Array([from, from + Vector2(cell.x, 0), from + cell, from + Vector2(0, cell.y)])
	arrays[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
	_quads[key] = arrays
	return arrays
