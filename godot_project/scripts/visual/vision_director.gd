extends Node
## Looks at the whole street through somebody else's eyes. Autoload: VisionDirector.
##
## A vision is twelve numbers (KNOBS) and a mood: a lens, how tall and how crooked the buildings are, how a car sits, where the knife went, what the dark is allowed to keep, how hard the light
## stops, and what the pen does. `0_RAW_STOCK` is the game as it is: nothing is swapped, nothing extra is drawn, and it's what every session starts with.
##
## F9 goes on to the next one, in the game. `-- --vision=2_BENZAL_CHIAROSCURO` starts with one. CUSTOM is the dictionary below, and then whatever vision_recipe.json says, which is read again
## each time it's saved: edit it with the game running.
##
## None of it is real. What can be walked into, climbed and stood on hasn't moved, so nothing changes shape under head height, and as Howard climbs the street goes back to its true size.

signal changed(to: String)

const RAW: String = "0_RAW_STOCK"
const CUSTOM: String = "CUSTOM"
const RECIPE: String = "res://vision_recipe.json"

## Name: [least, most, what it does].
const KNOBS: Dictionary[String, Array] = {
	"lens_fov": [30.0, 90.0, "Degrees, top to bottom. 72 is the game's own"],
	"arch_massing": [1.0, 3.5, "How many times its height an eight-meter building stands"],
	"arch_lean_skew": [0.0, 0.3, "How far walls lean in and go crooked, per meter over head height"],
	"chassis_widen_chop": [0.0, 1.0, "Cars wide and low, coats broad at the shoulder"],
	"planar_faceting": [0.0, 1.0, "Round things cut into planes"],
	"shadow_detail_erasure": [0.0, 1.0, "What shadow takes off a surface: bumps, grain and all"],
	"focal_pool_falloff": [0.0, 1.0, "How tightly a lamp keeps its light"],
	"light_terminator_hardness": [0.0, 1.0, "From a soft turn into shadow to three flat tones"],
	"rim_razor_emphasis": [0.0, 1.5, "A bright cut down the edge of things"],
	"hatch_midtone": [0.0, 1.0, "Pen strokes where the light gives out"],
	"calligraphic_ink_weight": [0.0, 1.5, "Line, in the shadows and nowhere else"],
	"haze_slab_stepping": [0.0, 10.0, "How many flat sheets of mist to the end of the street"],
}
## The rest of it: multiples of what the weather says, how much color is left, how far the woodcut goes, and what's been put up. `into_mist` is how much of something solid the mist can take, and `far` is how much detail distance takes, whatever the light.
const MOODS: Dictionary[String, Variant] = {
	"ambient": 1.0, "moon": 1.0, "mist": 1.0, "exposure": 1.0, "saturation": 1.0, "cut": 0.0, "far": 0.0, "colossus": 0.0, "eaves": 0.0, "anima": 0.0, "into_mist": 0.6,
	"haze_near": Color("1a1f29"), "haze_far": Color("4a5768"), "edge": Color("9eb8e6"),
}

const VISIONS: Dictionary[String, Dictionary] = {
	RAW: {},
	## A long lens on something far too big. The street is a slot, and what's behind it has lights on.
	"1_CHADEISSON_MONOLITH": {
		"lens_fov": 44.0, "arch_massing": 2.4, "arch_lean_skew": 0.0, "chassis_widen_chop": 0.6, "planar_faceting": 0.35, "shadow_detail_erasure": 0.62,
		"focal_pool_falloff": 0.35, "light_terminator_hardness": 0.3, "rim_razor_emphasis": 0.5, "hatch_midtone": 0.0, "calligraphic_ink_weight": 0.2, "haze_slab_stepping": 6.0,
		"mood": {"ambient": 0.7, "moon": 1.5, "mist": 0.3, "exposure": 0.95, "saturation": 0.62, "far": 0.95, "colossus": 1.0, "into_mist": 0.55, "haze_near": Color("161c25"), "haze_far": Color("8493a1"), "edge": Color("b4c8e0")},
	},
	## Everything leans in, and the only warm thing on the street is whoever you're looking at.
	"2_BENZAL_CHIAROSCURO": {
		"lens_fov": 56.0, "arch_massing": 1.15, "arch_lean_skew": 0.05, "chassis_widen_chop": 0.25, "planar_faceting": 0.25, "shadow_detail_erasure": 0.95,
		"focal_pool_falloff": 0.9, "light_terminator_hardness": 0.45, "rim_razor_emphasis": 0.35, "hatch_midtone": 0.0, "calligraphic_ink_weight": 1.0, "haze_slab_stepping": 3.0,
		"mood": {"ambient": 0.32, "moon": 0.6, "mist": 0.5, "exposure": 1.0, "saturation": 1.0, "far": 0.5, "eaves": 1.0, "anima": 1.0, "haze_near": Color("0e1118"), "haze_far": Color("2a3038"), "edge": Color("ffbe7a")},
	},
	## Cut out of lime wood with a big gouge, by somebody who'd had enough of right angles.
	"3_CHISELED_EXPRESSIONIST": {
		"lens_fov": 68.0, "arch_massing": 1.3, "arch_lean_skew": 0.14, "chassis_widen_chop": 0.85, "planar_faceting": 0.88, "shadow_detail_erasure": 0.6,
		"focal_pool_falloff": 0.4, "light_terminator_hardness": 0.92, "rim_razor_emphasis": 0.7, "hatch_midtone": 0.0, "calligraphic_ink_weight": 0.5, "haze_slab_stepping": 4.0,
		"mood": {"ambient": 0.55, "moon": 2.2, "mist": 0.3, "exposure": 0.95, "saturation": 1.25, "far": 0.6, "haze_near": Color("141c2c"), "haze_far": Color("3c5470"), "edge": Color("8fb4f0")},
	},
	## Four inks and no grays.
	"4_STARK_GRAPHIC_CUTOUT": {
		"lens_fov": 52.0, "arch_massing": 1.5, "arch_lean_skew": 0.04, "chassis_widen_chop": 0.45, "planar_faceting": 0.7, "shadow_detail_erasure": 0.92,
		"focal_pool_falloff": 0.55, "light_terminator_hardness": 1.0, "rim_razor_emphasis": 1.3, "hatch_midtone": 1.0, "calligraphic_ink_weight": 0.0, "haze_slab_stepping": 2.0,
		"mood": {"ambient": 0.12, "moon": 2.0, "mist": 0.1, "exposure": 0.95, "saturation": 1.0, "cut": 1.0, "far": 0.9, "colossus": 1.0, "into_mist": 0.0, "haze_near": Color("050506"), "haze_far": Color("8a8274"), "edge": Color("f0e4cc")},
	},
	## Yours: the monolith's skyline and lens, in the chiaroscuro's light. vision_recipe.json is read over the top of this.
	CUSTOM: {
		"lens_fov": 44.0, "arch_massing": 2.4, "arch_lean_skew": 0.0, "chassis_widen_chop": 0.6, "planar_faceting": 0.35, "shadow_detail_erasure": 0.95,
		"focal_pool_falloff": 0.9, "light_terminator_hardness": 0.45, "rim_razor_emphasis": 0.35, "hatch_midtone": 0.0, "calligraphic_ink_weight": 0.2, "haze_slab_stepping": 6.0,
		"mood": {"ambient": 0.55, "moon": 0.9, "mist": 0.3, "exposure": 1.15, "saturation": 1.0, "cut": 0.0, "far": 0.95, "colossus": 1.0, "eaves": 0.0, "anima": 1.0, "into_mist": 0.55, "haze_near": Color("11151d"), "haze_far": Color("5f6c79"), "edge": Color("ffbe7a")},
	},
}

## What stands on four wheels, and what stands up by itself: PropLoader's slots.
const CARS: Array[String] = ["sedan", "sedan_b", "sedan_howard", "covered_car", "transit_bus", "rail_bogie"]
const UPRIGHT: Array[String] = ["street_lamp", "burn_barrel", "brazier", "payphone", "trash_drum", "whiskey_barrel", "cinderblock", "crate", "bench"]
## Shaders of ours with a place in them for all this. The word goes in under the first line.
const HOOKED: Array[String] = ["wet_ground", "painted_wall", "road_dirt", "climb_sheen", "lit_window", "upstairs_window"]
## Off the ground by the first of these, the street starts to come back to its real size, and by the second it has.
const LETS_GO: Vector2 = Vector2(1.1, 3.2)
const LOOK_AGAIN: float = 0.5
const NAME_STAYS: float = 2.4
## How far Howard sees, in meters: as it is, and with a viaduct a long way behind the end of the street.
const SEES: Vector2 = Vector2(160.0, 240.0)
const WAS: StringName = &"vision_was"

var current: String = RAW
## What's in force: every knob, and a "mood" with everything in it.
var recipe: Dictionary = {}
## 1 with his feet on the ground, 0 up on a roof.
var tall: float = 1.0
## The last thing wrong with vision_recipe.json, or "".
var complaint: String = ""
## Where CUSTOM's file is.
var recipe_path: String = RECIPE

var _surfaces: Dictionary[Material, ShaderMaterial] = {}
## Doubles of things that are only a different color from one another, by everything else about them. On Direct3D every material takes 64 KB of the card, and there are seven hundred.
var _shared: Dictionary[String, ShaderMaterial] = {}
var _shaders: Dictionary[String, Shader] = {}
var _rewired: Dictionary[ShaderMaterial, Shader] = {}
## Whatever glows may flicker, and its double has to keep up.
var _glows: Dictionary[BaseMaterial3D, ShaderMaterial] = {}
var _people: Array[MeshInstance3D] = []
var _put_up: Array[Node3D] = []
## Lettering isn't a mesh, so it's carried: each sign, and where it was.
var _signs: Dictionary[Label3D, Vector3] = {}
var _pen: MeshInstance3D = null
var _grade: CanvasLayer = null
var _label: Label
var _label_left: float = 0.0
var _read_at: int = 0
var _look: float = 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	recipe = _whole({})
	var over: CanvasLayer = CanvasLayer.new()
	over.layer = 30
	add_child(over)
	_label = Label.new()
	_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_label.offset_top = -46
	_label.add_theme_font_size_override("font_size", 18)
	_label.add_theme_color_override("font_color", Color("d8d2c2"))
	_label.add_theme_constant_override("outline_size", 6)
	_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	_label.modulate.a = 0.0
	over.add_child(_label)
	get_tree().node_added.connect(_on_node_added)
	get_tree().node_removed.connect(_on_node_removed)
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--vision="):
			show_as.call_deferred(arg.trim_prefix("--vision="))


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("vision_next"):
		next()
		get_viewport().set_input_as_handled()


func names() -> Array[String]:
	var out: Array[String] = []
	out.assign(VISIONS.keys())
	return out


func next() -> void:
	var all: Array[String] = names()
	show_as(all[(all.find(current) + 1) % all.size()])
	_label.text = current.replace("_", " ") + ("" if complaint.is_empty() or current != CUSTOM else "   (vision_recipe.json: %s)" % complaint)
	_label_left = NAME_STAYS


## Everything on the street, as that. False if there's no such vision.
func show_as(vision: String) -> bool:
	if not VISIONS.has(vision):
		push_warning("VisionDirector: no vision called '%s'" % vision)
		return false
	if current != RAW:
		_take_off()
	current = vision
	recipe = _whole(VISIONS[vision])
	if vision == CUSTOM:
		_read_recipe()
	if vision != RAW:
		_put_on()
	_set_numbers()
	GraphicsSettings.budget_textures()
	changed.emit(vision)
	return true


func is_raw() -> bool:
	return current == RAW


func knob(called: String) -> float:
	return recipe[called]


func mood(called: String) -> float:
	return recipe["mood"][called]


## The field of view for a camera that would have had `usual`. 72 is what the game is used to, so a camera that's a little closer than that stays a little closer.
func lens(usual: float) -> float:
	return usual if is_raw() else clampf(float(recipe["lens_fov"]) + usual - 72.0, 20.0, 100.0)


func sees() -> float:
	return SEES.y if not is_raw() and mood("colossus") > 0.0 else SEES.x


## How far off to stand with one lens for something to be the size it was from `away` with another.
static func stand_off(away: float, fov: float, now: float) -> float:
	return away * tan(deg_to_rad(fov * 0.5)) / tan(deg_to_rad(now * 0.5))


## Every knob, in range, whatever was left out or spelled wrong.
func _whole(from: Dictionary) -> Dictionary:
	var out: Dictionary = {"lens_fov": 72.0, "arch_massing": 1.0}
	for key: String in KNOBS:
		out[key] = clampf(float(from.get(key, out.get(key, 0.0))), KNOBS[key][0], KNOBS[key][1])
	var feels: Dictionary = MOODS.duplicate()
	var given: Dictionary = from.get("mood", {})
	for key: String in given:
		feels[key] = given[key]
	out["mood"] = feels
	return out


# ------------------------------------------------------------------- the file
## Reads vision_recipe.json over CUSTOM. A file with something wrong in it changes nothing, and says what.
func _read_recipe() -> bool:
	complaint = ""
	if not FileAccess.file_exists(recipe_path):
		return false
	_read_at = FileAccess.get_modified_time(recipe_path)
	var reader: JSON = JSON.new()
	if reader.parse(FileAccess.get_file_as_string(recipe_path)) != OK:
		complaint = "line %d, %s" % [reader.get_error_line() + 1, reader.get_error_message()]
	elif not reader.data is Dictionary:
		complaint = "it should be one { } with the knobs in it"
	if complaint.is_empty():
		var mixed: Dictionary = VISIONS[CUSTOM].duplicate(true)
		complaint = _mix_in(mixed, reader.data)
		if complaint.is_empty():
			recipe = _whole(mixed)
	if not complaint.is_empty():
		push_warning("VisionDirector: vision_recipe.json: " + complaint)
	return complaint.is_empty()


## What's wrong with it, or "".
func _mix_in(into: Dictionary, given: Dictionary) -> String:
	for key: String in given:
		if key.begins_with("_"):
			continue
		if key == "mood":
			if not given[key] is Dictionary:
				return "mood should be a { }"
			for feel: String in given[key]:
				var value: Variant = given[key][feel]
				if not MOODS.has(feel):
					return "nothing in a mood is called %s" % feel
				if MOODS[feel] is Color:
					if not value is String or not Color.html_is_valid(value):
						return "%s should be a color, like \"4a5768\"" % feel
					into["mood"][feel] = Color(str(value))
				elif value is float:
					into["mood"][feel] = maxf(0.0, value)
				else:
					return "%s should be a number" % feel
		elif not KNOBS.has(key):
			return "there's no knob called %s" % key
		elif not given[key] is float:
			return "%s should be a number" % key
		else:
			into[key] = given[key]
	return ""


# -------------------------------------------------------------- every frame
func _process(delta: float) -> void:
	_label_left = maxf(0.0, _label_left - delta)
	_label.modulate.a = move_toward(_label.modulate.a, 1.0 if _label_left > 0.0 else 0.0, delta * 4.0)
	if is_raw():
		return
	_look -= delta
	if _look <= 0.0:
		_look = LOOK_AGAIN
		if current == CUSTOM and FileAccess.file_exists(recipe_path) and FileAccess.get_modified_time(recipe_path) != _read_at:
			var before: Dictionary = recipe["mood"]
			if _read_recipe():
				if before["colossus"] != mood("colossus") or before["eaves"] != mood("eaves") or before["anima"] != mood("anima"):
					_strike_the_set()
					_dress_the_set()
				_set_numbers()
	for source: BaseMaterial3D in _glows:
		_glows[source].set_shader_parameter("emission_energy", source.emission_energy_multiplier)
	for part: MeshInstance3D in _people:
		if is_instance_valid(part) and part.is_inside_tree():
			_stand_him(part)
	# Back to life size on the way up.
	var howard: Howard = get_tree().get_first_node_in_group(&"howard") as Howard
	var wanted: float = 1.0 if howard == null else 1.0 - smoothstep(LETS_GO.x, LETS_GO.y, howard.global_position.y)
	if not is_equal_approx(tall, wanted):
		tall = move_toward(tall, wanted, delta * 1.6)
		_set_arch()
		for thing: Node3D in _put_up:
			if thing.is_in_group(&"vision_eaves_up"):
				thing.visible = tall > 0.5


func _set_numbers() -> void:
	_set_arch()
	var feels: Dictionary = recipe["mood"]
	RenderingServer.global_shader_parameter_set(&"vision_shape", Vector4(recipe["chassis_widen_chop"], recipe["planar_faceting"], recipe["shadow_detail_erasure"], recipe["focal_pool_falloff"]))
	RenderingServer.global_shader_parameter_set(&"vision_light", Vector4(recipe["light_terminator_hardness"], recipe["rim_razor_emphasis"], recipe["hatch_midtone"], feels["far"]))
	RenderingServer.global_shader_parameter_set(&"vision_edge", feels["edge"])
	for node: Node in get_tree().get_nodes_in_group(&"environment_rigs"):
		(node as EnvironmentRig).put_on()
	if _pen != null:
		var pen: ShaderMaterial = _pen.material_override as ShaderMaterial
		pen.set_shader_parameter("ink_weight", recipe["calligraphic_ink_weight"])
		pen.set_shader_parameter("slabs", recipe["haze_slab_stepping"])
		pen.set_shader_parameter("haze_on_solid", feels["into_mist"])
		pen.set_shader_parameter("haze_near", feels["haze_near"])
		pen.set_shader_parameter("haze_far", feels["haze_far"])
	if _grade != null:
		var over: ShaderMaterial = (_grade.get_child(0) as ColorRect).material as ShaderMaterial
		over.set_shader_parameter("saturation", feels["saturation"])
		over.set_shader_parameter("cut", feels["cut"])


func _set_arch() -> void:
	# All of the extra height has to come out of what's over the eaves, 5.6 to 8.
	var lean: float = recipe["arch_lean_skew"]
	RenderingServer.global_shader_parameter_set(&"vision_arch", Vector4(_steeper(), lean, lean, 0.0) * tall)
	for words: Label3D in _signs:
		if is_instance_valid(words) and words.is_inside_tree():
			_move_sign(words)


func _steeper() -> float:
	return (float(recipe["arch_massing"]) - 1.0) * 8.0 / 2.4


func _move_sign(words: Label3D) -> void:
	words.global_position = street_warp(_signs[words], _steeper() * tall, float(recipe["arch_lean_skew"]) * tall)


## What vision_street() in vision_warp.gdshaderinc does, for the things that shader never sees. The two have to agree.
static func street_warp(at: Vector3, steeper: float, lean: float) -> Vector3:
	at.y += clampf(at.y - 5.6, 0.0, 6.0) * steeper
	var high: float = maxf(at.y - 2.6, 0.0)
	if high > 0.0 and lean > 0.0:
		var road: float = 53.5 if at.z > 30.0 else 0.0
		at.z -= clampf((at.z - road) / 6.0, -1.0, 1.0) * high * lean * 0.75
		at.x += (sin(at.x * 0.27 + 1.1) * 0.85 + sin(at.x * 0.11 - 0.6) * 0.4) * high * lean
		at.y -= (0.5 + 0.5 * sin(at.x * 0.62 + 0.4)) * high * lean * 0.22
	return at


func _carry_sign(words: Label3D) -> void:
	# Things that move about have small print on them, and nothing over head height.
	if not _signs.has(words) and words.global_position.y > 2.6:
		_signs[words] = words.global_position


# ------------------------------------------------------------- on, and off
func _put_on() -> void:
	tall = 1.0
	_pen = MeshInstance3D.new()
	_pen.name = "VisionPen"
	var sheet: QuadMesh = QuadMesh.new()
	sheet.size = Vector2.ONE
	_pen.mesh = sheet
	var pen: ShaderMaterial = ShaderMaterial.new()
	pen.shader = load("res://shaders/vision_ink_post.gdshader")
	# Under anything that's see-through, and over anything that isn't.
	pen.render_priority = -100
	_pen.material_override = pen
	_pen.extra_cull_margin = 16384.0
	_pen.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_pen.ignore_occlusion_culling = true
	add_child(_pen)
	_grade = CanvasLayer.new()
	_grade.layer = 1
	var glass: ColorRect = ColorRect.new()
	glass.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	glass.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var print_of_it: ShaderMaterial = ShaderMaterial.new()
	print_of_it.shader = load("res://shaders/vision_grade.gdshader")
	glass.material = print_of_it
	_grade.add_child(glass)
	add_child(_grade)
	_dress_the_set()
	for node: Node in get_tree().root.find_children("*", "MeshInstance3D", true, false):
		_dress(node as MeshInstance3D)
	for node: Node in get_tree().root.find_children("*", "Label3D", true, false):
		_carry_sign(node as Label3D)


func _take_off() -> void:
	for words: Label3D in _signs:
		if is_instance_valid(words) and words.is_inside_tree():
			words.global_position = _signs[words]
	_signs.clear()
	for node: Node in get_tree().root.find_children("*", "MeshInstance3D", true, false):
		if node.has_meta(WAS):
			_undress(node as MeshInstance3D)
	_let_go_of_surfaces()
	_people.clear()
	_strike_the_set()
	_pen.queue_free()
	_pen = null
	_grade.queue_free()
	_grade = null


func _on_node_added(node: Node) -> void:
	# By the end of the frame whoever made it has finished with it.
	if current != RAW and (node is MeshInstance3D or node is Label3D or node is VisionMark):
		_dress_if_still_there.call_deferred(node.get_instance_id())


func _dress_if_still_there(id: int) -> void:
	var node: Node3D = instance_from_id(id) as Node3D
	if node == null or not node.is_inside_tree() or current == RAW:
		return
	if node is MeshInstance3D:
		_dress(node as MeshInstance3D)
	elif node is VisionMark:
		_put_up_on(node as VisionMark)
	elif not _signs.has(node as Label3D):
		_carry_sign(node as Label3D)
		if _signs.has(node as Label3D):
			_move_sign(node as Label3D)


## Whatever goes, goes off the lists too. When it's the whole place, on the way to another one, so does everything that was made for it: it's no small amount of memory.
func _on_node_removed(node: Node) -> void:
	if current == RAW:
		return
	if node is MeshInstance3D:
		_people.erase(node as MeshInstance3D)
	elif node is Label3D and _signs.has(node as Label3D):
		if node.is_inside_tree():
			(node as Label3D).global_position = _signs[node as Label3D]
		_signs.erase(node as Label3D)
	elif node is Zone and get_tree().root.find_children("*", "Zone", true, false).all(func(other: Node) -> bool: return other == node):
		_let_go_of_surfaces()
	elif node.is_in_group(&"vision_set"):
		_put_up.erase(node as Node3D)


func _let_go_of_surfaces() -> void:
	for look: ShaderMaterial in _rewired:
		look.shader = _rewired[look]
	_rewired.clear()
	_surfaces.clear()
	_shared.clear()
	_glows.clear()


func _dress(part: MeshInstance3D) -> void:
	if part.mesh == null or part.has_meta(WAS) or part == _pen:
		return
	_rewire(part.material_overlay)
	var was: Dictionary = {"margin": part.extra_cull_margin, "surfaces": {}}
	if part.material_override != null:
		_rewire(part.material_override)
		var double: ShaderMaterial = _double(part.material_override as BaseMaterial3D, part if part.mesh.get_surface_count() == 1 else null)
		if double != null:
			was["override"] = part.material_override
			part.material_override = double
	else:
		for i: int in part.mesh.get_surface_count():
			_rewire(part.get_active_material(i))
			var double: ShaderMaterial = _double(part.get_active_material(i) as BaseMaterial3D, part if part.mesh.get_surface_count() == 1 else null)
			if double != null:
				was["surfaces"][i] = part.get_surface_override_material(i)
				part.set_surface_override_material(i, double)
	part.set_meta(WAS, was)
	# It can end up a good way from where the engine thinks it is.
	part.extra_cull_margin = maxf(part.extra_cull_margin, 20.0 if part.get_aabb().end.y * part.global_basis.y.length() + part.global_position.y > 5.0 else 1.5)
	_say_what_it_is(part)


func _undress(part: MeshInstance3D) -> void:
	var was: Dictionary = part.get_meta(WAS)
	part.remove_meta(WAS)
	part.extra_cull_margin = was["margin"]
	# Unless somebody has changed it since, and then it's theirs.
	if was.has("override") and part.material_override != null and part.material_override.has_meta(WAS):
		part.material_override = was["override"]
	for i: int in was["surfaces"]:
		if i < part.get_surface_override_material_count():
			part.set_surface_override_material(i, was["surfaces"][i])


## A car, a coat, a barrel or the street: the shader wants to know, and where its feet are.
func _say_what_it_is(part: MeshInstance3D) -> void:
	var up: Node = part
	while up != null and not up is Zone and up != get_tree().root:
		if up.is_in_group(&"vision_set"):
			part.set_instance_shader_parameter(&"vision_root", Vector4(0, 0, 0, 9))
			return
		if up is CharacterVisualLoader:
			part.set_instance_shader_parameter(&"vision_side", Vector4(1, 0, 0, LoreDB.height_of((up as CharacterVisualLoader).character_id, 1.8)))
			part.set_meta(&"vision_who", up)
			_people.append(part)
			_stand_him(part)
			return
		var slot: String = str(up.get_meta(&"slot", ""))
		var kind: float = 1.0 if slot in CARS else (3.0 if slot in UPRIGHT else 0.0)
		if kind > 0.0:
			var whole: Node3D = up as Node3D
			var box: AABB = PropLoader.bounds_of(whole)
			var frame: Transform3D = (whole.get_parent() as Node3D).global_transform if whole.get_parent() is Node3D else Transform3D.IDENTITY
			var foot: Vector3 = frame * Vector3(box.get_center().x, box.position.y, box.get_center().z)
			var side: Vector3 = (frame.basis * (Vector3.BACK if box.size.x > box.size.z else Vector3.RIGHT)).normalized()
			part.set_instance_shader_parameter(&"vision_root", Vector4(foot.x, foot.y, foot.z, kind))
			part.set_instance_shader_parameter(&"vision_side", Vector4(side.x, side.y, side.z, maxf(0.05, box.size.y * frame.basis.y.length())))
			return
		up = up.get_parent()


func _stand_him(part: MeshInstance3D) -> void:
	var who: Node3D = part.get_meta(&"vision_who") as Node3D
	var at: Vector3 = who.global_position
	part.set_instance_shader_parameter(&"vision_root", Vector4(at.x, at.y, at.z, 2.0))


## One of our own shaders gets the word put in it. The material stays the same one, with everything that's been set on it, so the weather still finds the road.
func _rewire(look: Material) -> void:
	var ours: ShaderMaterial = look as ShaderMaterial
	if ours == null or ours.shader == null or _rewired.has(ours) or not ours.shader.resource_path.get_file().get_basename() in HOOKED:
		return
	var called: String = ours.shader.resource_path
	if not _shaders.has(called):
		var hooked: Shader = Shader.new()
		hooked.code = ours.shader.code.replace("shader_type spatial;", "shader_type spatial;\n#define VISION")
		_shaders[called] = hooked
	_rewired[ours] = ours.shader
	ours.shader = _shaders[called]


## The same surface, in vision_surface.gdshader. Null for what's left alone: glass, smoke, sprites, and anything that isn't lit.
## `alone` is the thing wearing it, if it's wearing nothing else: then it can carry its own color, and share.
func _double(from: BaseMaterial3D, alone: MeshInstance3D) -> ShaderMaterial:
	if from == null or from.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED or from.billboard_mode != BaseMaterial3D.BILLBOARD_DISABLED or from.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA:
		return null
	var shares: String = ""
	if alone != null and not from.emission_enabled:
		shares = _all_but_color(from)
		alone.set_instance_shader_parameter(&"vision_dye", from.albedo_color)
		if _shared.has(shares):
			return _shared[shares]
	elif _surfaces.has(from):
		return _surfaces[from]
	var adds: PackedStringArray = PackedStringArray()
	if from.uv1_triplanar:
		adds.append("TRIPLANAR")
		if from.uv1_world_triplanar:
			adds.append("WORLD_MAPPED")
	if from.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
		adds.append("CUTOUT")
	if from.use_z_clip_scale:
		adds.append("CLOSE_LENS")
	var out: ShaderMaterial = ShaderMaterial.new()
	out.shader = _variant(adds, from.cull_mode)
	out.render_priority = from.render_priority
	out.set_shader_parameter("tint", from.albedo_color if shares.is_empty() else Color.WHITE)
	out.set_shader_parameter("uv_scale", from.uv1_scale)
	out.set_shader_parameter("uv_offset", from.uv1_offset)
	out.set_shader_parameter("rough", from.roughness)
	out.set_shader_parameter("metal", from.metallic)
	out.set_shader_parameter("gloss", from.metallic_specular)
	out.set_shader_parameter("rough_channel", _channel(from.roughness_texture_channel))
	out.set_shader_parameter("metal_channel", _channel(from.metallic_texture_channel))
	out.set_shader_parameter("ao_channel", _channel(from.ao_texture_channel))
	out.set_shader_parameter("painted_by_vertex", from.vertex_color_use_as_albedo)
	out.set_shader_parameter("cut_at", from.alpha_scissor_threshold)
	out.set_shader_parameter("lens", from.fov_override)
	out.set_shader_parameter("clip", from.z_clip_scale)
	out.set_shader_parameter("bump", from.normal_scale if from.normal_enabled and from.normal_texture != null else 0.0)
	for map: Array in [["albedo_map", from.albedo_texture], ["normal_map", from.normal_texture if from.normal_enabled else null], ["roughness_map", from.roughness_texture], ["metal_map", from.metallic_texture],
			["ao_map", from.ao_texture if from.ao_enabled else null], ["emission_map", from.emission_texture if from.emission_enabled else null]]:
		if map[1] != null:
			out.set_shader_parameter(map[0], map[1])
	if from.emission_enabled:
		out.set_shader_parameter("emission", from.emission)
		out.set_shader_parameter("emission_energy", from.emission_energy_multiplier)
		out.set_shader_parameter("emission_times", from.emission_operator == BaseMaterial3D.EMISSION_OP_MULTIPLY)
		_glows[from] = out
	out.set_meta(WAS, true)
	if shares.is_empty():
		_surfaces[from] = out
	else:
		_shared[shares] = out
	return out


static func _all_but_color(m: BaseMaterial3D) -> String:
	var said: PackedStringArray = PackedStringArray()
	for each: Variant in [m.albedo_texture, m.normal_texture if m.normal_enabled else null, m.normal_scale, m.roughness_texture, m.roughness, m.roughness_texture_channel, m.metallic_texture, m.metallic, m.metallic_specular,
			m.metallic_texture_channel, m.ao_texture if m.ao_enabled else null, m.ao_texture_channel, m.uv1_scale, m.uv1_offset, m.uv1_triplanar, m.uv1_world_triplanar, m.cull_mode, m.transparency, m.alpha_scissor_threshold,
			m.vertex_color_use_as_albedo, m.use_z_clip_scale, m.z_clip_scale, m.fov_override, m.render_priority]:
		said.append(str((each as Object).get_instance_id()) if each is Object else str(each))
	return "|".join(said)


func _variant(adds: PackedStringArray, cull: BaseMaterial3D.CullMode) -> Shader:
	var key: String = "%s/%d" % [",".join(adds), cull]
	if not _shaders.has(key):
		var out: Shader = Shader.new()
		var words: String = ""
		for word: String in adds:
			words += "#define %s\n" % word
		out.code = (load("res://shaders/vision_surface.gdshader") as Shader).code.replace("//VARIANT", words).replace("cull_back", ["cull_back", "cull_front", "cull_disabled"][cull])
		_shaders[key] = out
	return _shaders[key]


static func _channel(from: BaseMaterial3D.TextureChannel) -> Vector4:
	return [Vector4(1, 0, 0, 0), Vector4(0, 1, 0, 0), Vector4(0, 0, 1, 0), Vector4(0, 0, 0, 1), Vector4(0.333, 0.333, 0.333, 0)][from]


# ------------------------------------------------------------- what's put up
## The scene says where, with VisionMark nodes. A scene with none of them gets none of it.
func _dress_the_set() -> void:
	for node: Node in get_tree().get_nodes_in_group(&"vision_marks"):
		_put_up_on(node as VisionMark)


func _put_up_on(mark: VisionMark) -> void:
	for there: Node in mark.get_children():
		if there.is_in_group(&"vision_set") and not there.is_queued_for_deletion():
			return
	var built: Node3D = null
	match mark.kind:
		VisionMark.Kind.COLOSSUS:
			if mood("colossus") > 0.0:
				built = VisionSet.colossus()
		VisionMark.Kind.EAVES:
			if mood("eaves") > 0.0:
				built = VisionSet.eaves(mark.reach, mark.across)
				built.add_to_group(&"vision_eaves_up")
		VisionMark.Kind.FOCUS:
			if mood("anima") > 0.0:
				built = VisionSet.pool(mark.reach, mood("anima"))
	if built != null:
		built.add_to_group(&"vision_set")
		mark.add_child(built)
		_put_up.append(built)


func _strike_the_set() -> void:
	for thing: Node3D in _put_up:
		if is_instance_valid(thing):
			thing.queue_free()
	_put_up.clear()
