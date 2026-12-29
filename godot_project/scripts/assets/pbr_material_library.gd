class_name PBRMaterialLibrary
extends RefCounted
## Surfaces by name. Finds an ambientCG or Poly Haven style folder in res://assets/textures/ and wires it into a StandardMaterial3D.
## A slot with no folder gets a painted stand-in at 256x256.

enum Pattern { NOISE, BRICK, BOARDS, SHINGLE, TILE, PLASTER, BRUSHED, GRAIN, GRIME }

## `size` is how many meters one repeat covers.
const SLOTS: Dictionary[String, Dictionary] = {
	"asphalt": {"use": "The street", "aliases": ["asphalt", "road"], "size": 3.0, "pattern": Pattern.NOISE, "a": Color("26282b"), "b": Color("3b3d40"), "rough": 0.82, "bump": 5.0},
	"concrete": {"use": "Sidewalks, sills, cornices", "aliases": ["concrete", "pavingstones", "pavement"], "size": 3.00, "pattern": Pattern.PLASTER, "a": Color("5d5c59"), "b": Color("7c7a74"), "rough": 0.86, "bump": 2.5},
	"dirt": {"use": "The side road and the back lot", "aliases": ["ground", "dirt", "mud", "gravel"], "size": 2.00, "pattern": Pattern.NOISE, "a": Color("33291f"), "b": Color("544636"), "rough": 0.93, "bump": 8.0},
	"forest": {"use": "The floor of the woods at the creek", "aliases": ["forest", "leaves", "groundleaves"], "size": 2.4, "pattern": Pattern.NOISE, "a": Color("2a2219"), "b": Color("4b3d2a"), "rough": 0.95, "bump": 7.0},
	"bark": {"use": "Tree trunks, bridge stringers", "aliases": ["bark", "treebark"], "size": 0.9, "pattern": Pattern.BOARDS, "a": Color("2c231c"), "b": Color("4d4034"), "rough": 0.95, "bump": 9.0},
	"snow": {"use": "Slush and last week's snow", "aliases": ["snow", "ice"], "size": 2.0, "pattern": Pattern.NOISE, "a": Color("8b939c"), "b": Color("c3cad1"), "rough": 0.72, "bump": 4.0},
	"brick_red": {"use": "Liquor store, union hall, shoe store", "aliases": ["bricks", "brick", "red_brick"], "size": 1.00, "pattern": Pattern.BRICK, "a": Color("5b2f26"), "b": Color("7a4334"), "rough": 0.88, "bump": 7.0},
	"brick_dark": {"use": "Picture house, bakery, rink", "aliases": ["brick_dark", "dark_brick", "castle_brick"], "size": 1.50, "pattern": Pattern.BRICK, "a": Color("352c2b"), "b": Color("4d403c"), "rough": 0.88, "bump": 7.0},
	"stucco": {"use": "The bank and the diner", "aliases": ["plaster", "stucco", "paintedplaster"], "size": 2.00, "pattern": Pattern.PLASTER, "a": Color("76705f"), "b": Color("918a76"), "rough": 0.9, "bump": 2.0},
	"clapboard": {"use": "The hardware store and the pharmacy", "aliases": ["woodsiding", "clapboard"], "size": 1.60, "pattern": Pattern.BOARDS, "a": Color("5c6460"), "b": Color("78807a"), "rough": 0.76, "bump": 6.0},
	"shingle": {"use": "Pitched roofs", "aliases": ["rooftiles", "roofingtiles", "shingle", "roof"], "size": 2.40, "pattern": Pattern.SHINGLE, "a": Color("26282c"), "b": Color("3d4044"), "rough": 0.85, "bump": 7.0},
	"wood": {"use": "Boards, doors, crates, trim", "aliases": ["planks", "wood", "wood_planks"], "size": 2.00, "pattern": Pattern.BOARDS, "a": Color("3c2d20"), "b": Color("5a4430"), "rough": 0.74, "bump": 4.0},
	"painted": {"use": "Painted trim, window frames, poles, beams", "aliases": ["paintedwood", "woodfine", "wood_painted"], "size": 1.6, "pattern": Pattern.NOISE, "a": Color("2c2620"), "b": Color("4a4036"), "rough": 0.62, "bump": 1.6},
	"tile": {"use": "The floor at Gable's", "aliases": ["tiles", "tile", "marble"], "size": 2.00, "pattern": Pattern.TILE, "a": Color("77776c"), "b": Color("a4a394"), "rough": 0.35, "bump": 3.0},
	"metal": {"use": "Catwalk, lamp posts, drums", "aliases": ["metal", "metalplates", "steel"], "size": 1.5, "pattern": Pattern.NOISE, "a": Color("34383b"), "b": Color("4d5254"), "rough": 0.48, "bump": 1.5, "metal": 0.75},
	"rust": {"use": "The barrel, the dumpster, the hoppers", "aliases": ["rust", "rusted", "corrugatedsteel"], "size": 2.00, "pattern": Pattern.NOISE, "a": Color("3a2620"), "b": Color("74452c"), "rough": 0.84, "bump": 4.0, "metal": 0.35},
	"copper": {"use": "The steam pipe", "aliases": ["copper", "verdigris"], "size": 0.8, "pattern": Pattern.NOISE, "a": Color("7a4a2c"), "b": Color("4f7d6c"), "rough": 0.42, "bump": 2.0, "metal": 0.8},
	"plaster": {"use": "Walls indoors and in the cellar", "aliases": ["wallpaper", "damaged_plaster"], "size": 1.85, "pattern": Pattern.PLASTER, "a": Color("5f5a4d"), "b": Color("7c7564"), "rough": 0.92, "bump": 2.0},
	"gunsteel": {"use": "Barrels, blades and machined parts, up close", "aliases": ["gunsteel", "brushed_steel"], "size": 0.09, "held": true, "pattern": Pattern.BRUSHED, "a": Color("8f949b"), "b": Color("c4c9d0"), "rough": 0.36, "bump": 1.6, "metal": 0.95},
	"walnut": {"use": "Grips and handles, up close", "aliases": ["walnut"], "size": 0.11, "held": true, "pattern": Pattern.GRAIN, "a": Color("3a2015"), "b": Color("7a4a2c"), "rough": 0.5, "bump": 2.2},
	"grime": {"use": "What a winter leaves on paint, chrome and window glass. Only its bumps and shine are used", "aliases": ["grime", "smudge"], "size": 0.7, "held": true, "pattern": Pattern.GRIME, "a": Color("8c8a84"), "b": Color("ffffff"), "rough": 0.8, "bump": 1.2},
}
## What the words in a texture file's name mean. The last one in the name wins, since the front of it is what the surface is called:
## rusty_metal_04_diff_1k is a color map, whatever it says about metal.
const MAP_WORDS: Array[Array] = [
	["skip", ["normaldx", "nor_dx", "displacement", "disp", "height", "preview", "opacity"]],
	["normal", ["normalgl", "nor_gl", "normal", "_nor"]],
	["arm", ["_arm", "_orm"]],
	["ao", ["ambientocclusion", "_ao", "occlusion"]],
	["roughness", ["roughness", "rough"]],
	["metal", ["metalness", "metallic", "metal_"]],
	["albedo", ["color", "albedo", "diff", "basecolor", "_col"]],
]
const PAINT_SIZE: int = 256

static var _maps: Dictionary[String, Dictionary] = {}
static var _materials: Dictionary[String, Material] = {}


## The surface as a plain StandardMaterial3D, mapped by position in the world so that boxes of any size match up.
static func material(slot: String, tint: Color = Color.WHITE) -> StandardMaterial3D:
	var key: String = slot + tint.to_html()
	if _materials.has(key):
		return _materials[key] as StandardMaterial3D
	if not SLOTS.has(slot):
		push_error("PBRMaterialLibrary: no surface called '%s'" % slot)
		return StandardMaterial3D.new()
	var spec: Dictionary = SLOTS[slot]
	var maps: Dictionary = maps_for(slot)
	var out: StandardMaterial3D = StandardMaterial3D.new()
	out.resource_name = slot
	out.albedo_texture = maps["albedo"]
	out.albedo_color = tint
	out.normal_enabled = maps.has("normal")
	out.normal_texture = maps.get("normal")
	out.metallic = spec.get("metal", 0.0)
	if maps.has("arm"):
		out.ao_enabled = true
		out.ao_texture = maps["arm"]
		out.ao_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
		out.roughness_texture = maps["arm"]
		out.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
	else:
		out.roughness_texture = maps.get("roughness")
		out.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
		out.ao_enabled = maps.has("ao")
		out.ao_texture = maps.get("ao")
		if maps.has("metal"):
			out.metallic = 1.0
			out.metallic_texture = maps["metal"]
	if not maps.has("roughness") and not maps.has("arm"):
		out.roughness = spec["rough"]
	out.uv1_triplanar = true
	# A gun carries its grain with it. A wall takes it from where it stands.
	out.uv1_world_triplanar = not spec.get("held", false)
	out.uv1_scale = Vector3.ONE / float(spec["size"])
	out.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_materials[key] = out
	return out


## The same maps under a film of water: puddles gather where `puddles` (0 to 1) lets them, and the neon lies down in them.
static func wet(slot: String, puddles: float) -> ShaderMaterial:
	var key: String = "wet_%s_%.2f" % [slot, puddles]
	if _materials.has(key):
		return _materials[key] as ShaderMaterial
	var maps: Dictionary = maps_for(slot)
	var out: ShaderMaterial = ShaderMaterial.new()
	out.shader = load("res://shaders/wet_ground.gdshader")
	out.set_shader_parameter("albedo_map", maps["albedo"])
	out.set_shader_parameter("normal_map", maps.get("normal"))
	var packed: bool = maps.has("arm")
	out.set_shader_parameter("roughness_map", maps["arm"] if packed else maps.get("roughness"))
	out.set_shader_parameter("roughness_in_green", packed)
	out.set_shader_parameter("repeat_size", float(SLOTS[slot]["size"]))
	out.set_shader_parameter("puddles", puddles)
	var noise: FastNoiseLite = FastNoiseLite.new()
	noise.seed = 17
	noise.frequency = 0.012
	noise.fractal_octaves = 4
	var shape: NoiseTexture2D = NoiseTexture2D.new()
	shape.width = 512
	shape.height = 512
	shape.seamless = true
	shape.noise = noise
	out.set_shader_parameter("puddle_shape", shape)
	_materials[key] = out
	return out


## Wet ground that turns into something else where its mesh is painted black.
static func wet_into(slot: String, other: String, puddles: float) -> ShaderMaterial:
	var key: String = "wet_%s_%s_%.2f" % [slot, other, puddles]
	if not _materials.has(key):
		var out: ShaderMaterial = wet(slot, puddles).duplicate() as ShaderMaterial
		out.set_shader_parameter("other_albedo", maps_for(other)["albedo"])
		out.set_shader_parameter("other_normal", maps_for(other).get("normal"))
		out.set_shader_parameter("other_repeat", float(SLOTS[other]["size"]))
		out.set_shader_parameter("has_other", true)
		_materials[key] = out
	return _materials[key] as ShaderMaterial


## Black water, going somewhere.
static func creek() -> ShaderMaterial:
	if not _materials.has("creek"):
		var out: ShaderMaterial = ShaderMaterial.new()
		out.shader = load("res://shaders/creek.gdshader")
		for bumps: bool in [true, false]:
			var noise: FastNoiseLite = FastNoiseLite.new()
			noise.seed = 214 if bumps else 9
			noise.frequency = 0.02 if bumps else 0.014
			noise.fractal_octaves = 4
			var shape: NoiseTexture2D = NoiseTexture2D.new()
			shape.width = 256
			shape.height = 256
			shape.seamless = true
			shape.as_normal_map = bumps
			shape.bump_strength = 7.0
			shape.noise = noise
			out.set_shader_parameter("ripple" if bumps else "foam_shape", shape)
		_materials["creek"] = out
	return _materials["creek"] as ShaderMaterial


## What the weather does to every wet surface there is: more standing water, a darker shine, or a skin of new snow.
static func weather_ground(more_puddles: float, damp: float, dust: float) -> void:
	for key: String in _materials:
		if key.begins_with("wet_"):
			var ground: ShaderMaterial = _materials[key] as ShaderMaterial
			ground.set_shader_parameter("more_puddles", more_puddles)
			ground.set_shader_parameter("dampness", damp)
			ground.set_shader_parameter("dust", dust)


## Something that glows: neon, a lit window, a coal.
static func glow(color: Color, energy: float) -> StandardMaterial3D:
	var key: String = "glow%s%.2f" % [color.to_html(), energy]
	if not _materials.has(key):
		var out: StandardMaterial3D = StandardMaterial3D.new()
		out.albedo_color = color.darkened(0.6)
		out.emission_enabled = true
		out.emission = color
		out.emission_energy_multiplier = energy
		out.roughness = 0.4
		_materials[key] = out
	return _materials[key] as StandardMaterial3D


## A lit shop window, seen from the street. `curtained` hangs a half curtain in it.
static func window(color: Color, energy: float, curtained: bool) -> ShaderMaterial:
	var key: String = "window%s%.2f%s" % [color.to_html(), energy, curtained]
	if not _materials.has(key):
		var out: ShaderMaterial = ShaderMaterial.new()
		out.shader = load("res://shaders/lit_window.gdshader")
		out.set_shader_parameter("lamp", color)
		out.set_shader_parameter("energy", energy)
		out.set_shader_parameter("curtain", 1.0 if curtained else 0.0)
		out.set_shader_parameter("grime", maps_for("concrete")["albedo"])
		_materials[key] = out
	return _materials[key] as ShaderMaterial


## Flat color with no maps: glass, paint, brass.
static func plain(color: Color, roughness: float, metallic: float = 0.0) -> StandardMaterial3D:
	var key: String = "plain%s%.2f%.2f" % [color.to_html(), roughness, metallic]
	if not _materials.has(key):
		var out: StandardMaterial3D = StandardMaterial3D.new()
		out.albedo_color = color
		out.roughness = roughness
		out.metallic = metallic
		_materials[key] = out
	return _materials[key] as StandardMaterial3D


## Painted metal, chrome, rubber or window glass that has been outside: one color, with scratches, salt and thumbprints from the `grime` surface.
static func worn(color: Color, roughness: float, metallic: float = 0.0, size: float = 0.7) -> StandardMaterial3D:
	var key: String = "worn%s%.2f%.2f%.2f" % [color.to_html(), roughness, metallic, size]
	if not _materials.has(key):
		var maps: Dictionary = maps_for("grime")
		var out: StandardMaterial3D = plain(color, roughness, metallic).duplicate() as StandardMaterial3D
		out.resource_name = "worn"
		out.normal_enabled = true
		out.normal_texture = maps.get("normal")
		out.normal_scale = 0.6
		out.roughness = clampf(roughness * 1.35, 0.05, 1.0)
		out.roughness_texture = maps.get("roughness", maps.get("arm"))
		out.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN if maps.has("arm") else BaseMaterial3D.TEXTURE_CHANNEL_RED
		out.uv1_triplanar = true
		out.uv1_scale = Vector3.ONE / size
		_materials[key] = out
	return _materials[key] as StandardMaterial3D


## Salt and road dirt laid over a finished vehicle, thickest at the sills. It goes on as a second pass, so the paint underneath is untouched.
static func road_dirt() -> ShaderMaterial:
	if not _materials.has("road_dirt"):
		var out: ShaderMaterial = ShaderMaterial.new()
		out.shader = load("res://shaders/road_dirt.gdshader")
		out.set_shader_parameter("grime", maps_for("grime")["albedo"])
		out.set_shader_parameter("bumps", maps_for("grime").get("normal"))
		_materials["road_dirt"] = out
	return _materials["road_dirt"] as ShaderMaterial


## A four-pointed glint, for the muzzle.
static func glint() -> StandardMaterial3D:
	if not _materials.has("glint"):
		var image: Image = Image.create(64, 64, true, Image.FORMAT_RGBA8)
		for y: int in 64:
			for x: int in 64:
				var p: Vector2 = Vector2(absf(x - 31.5), absf(y - 31.5)) / 32.0
				var arms: float = maxf(0.0, 1.0 - p.x) * exp(-p.y * 26.0) + maxf(0.0, 1.0 - p.y) * exp(-p.x * 26.0)
				var heart: float = exp(-p.length_squared() * 60.0)
				image.set_pixel(x, y, Color(1, 1, 1, clampf(arms * 0.7 * (1.0 - p.length()) + heart, 0.0, 1.0)))
		image.generate_mipmaps()
		var out: StandardMaterial3D = StandardMaterial3D.new()
		out.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		out.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		out.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		out.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		out.albedo_texture = ImageTexture.create_from_image(image)
		_materials["glint"] = out
	return _materials["glint"] as StandardMaterial3D


## Chalk and moonlight on something that can be climbed. See ClimbSheen.
static func climb_sheen() -> ShaderMaterial:
	if not _materials.has("climb_sheen"):
		var out: ShaderMaterial = ShaderMaterial.new()
		out.shader = load("res://shaders/climb_sheen.gdshader")
		out.set_shader_parameter("grime", maps_for("grime")["albedo"])
		_materials["climb_sheen"] = out
	return _materials["climb_sheen"] as ShaderMaterial


## `art` painted on a wall of `slot`, with `peel` of it gone (0 to 1). It takes the wall's own bumps, and comes off along the wall's own seams.
static func paint_on(slot: String, art: Texture2D, peel: float) -> ShaderMaterial:
	var out: ShaderMaterial = ShaderMaterial.new()
	out.shader = load("res://shaders/painted_wall.gdshader")
	out.set_shader_parameter("art", art)
	out.set_shader_parameter("wall", maps_for(slot)["albedo"])
	out.set_shader_parameter("bumps", maps_for(slot).get("normal"))
	out.set_shader_parameter("grime", maps_for("concrete")["albedo"])
	out.set_shader_parameter("repeat_size", float(SLOTS[slot]["size"]))
	out.set_shader_parameter("peel", peel)
	return out


static func has_textures(slot: String) -> bool:
	return _found(slot).has("albedo")


static func maps_for(slot: String) -> Dictionary:
	if not _maps.has(slot):
		var found: Dictionary = _found(slot)
		_maps[slot] = found if found.has("albedo") else _paint(slot)
	return _maps[slot]


static func kind_of_map(file: String) -> String:
	var name: String = file.get_basename().to_lower()
	var kind: String = ""
	var best: Vector2i = Vector2i(-1, 0)
	for entry: Array in MAP_WORDS:
		for word: String in entry[1]:
			# Furthest along first, then the longer word, so NormalDX is never taken for Normal.
			var hit: Vector2i = Vector2i(name.rfind(word), word.length())
			if hit.x >= 0 and hit > best:
				best = hit
				kind = entry[0]
	return kind


## Drops the cache, so a test can add a folder and look again.
static func forget() -> void:
	_maps.clear()
	_materials.clear()


static func _found(slot: String) -> Dictionary:
	var out: Dictionary = {}
	var folder: String = _folder_for(slot)
	if folder.is_empty():
		return out
	for file: String in AssetManifest.files_in(folder):
		if not file.get_extension().to_lower() in ["png", "jpg", "jpeg", "webp", "tga", "exr"]:
			continue
		var kind: String = kind_of_map(file)
		if kind.is_empty() or kind == "skip" or out.has(kind):
			continue
		out[kind] = load(folder.path_join(file))
	if not out.is_empty() and not out.has("albedo"):
		push_warning("PBRMaterialLibrary: %s has no color map, so '%s' keeps its stand-in" % [folder, slot])
	return out


## A folder with the slot's own name first, then one that starts with a word it answers to (Asphalt012_1K-JPG).
static func _folder_for(slot: String) -> String:
	var folders: Array[String] = []
	for entry: String in AssetManifest.files_in(AssetManifest.TEXTURES):
		if entry.ends_with("/"):
			folders.append(entry.trim_suffix("/"))
	if folders.has(slot):
		return AssetManifest.TEXTURES + slot
	for word: String in SLOTS[slot]["aliases"]:
		for folder: String in folders:
			if folder.to_lower().begins_with(word) and not SLOTS.has(folder):
				return AssetManifest.TEXTURES + folder
	return ""


static func _paint(slot: String) -> Dictionary:
	var spec: Dictionary = SLOTS[slot]
	var pattern: Pattern = spec["pattern"]
	var size: int = PAINT_SIZE
	var broad: PackedByteArray = _noise(hash(slot), 0.015, 3, size)
	var fine: PackedByteArray = _noise(hash(slot) + 1, 0.09, 4, size)
	var color: PackedByteArray = PackedByteArray()
	color.resize(size * size * 3)
	var height: PackedByteArray = PackedByteArray()
	height.resize(size * size)
	var rough: PackedByteArray = PackedByteArray()
	rough.resize(size * size)
	var a: Color = spec["a"]
	var b: Color = spec["b"]
	var base_rough: float = spec["rough"]
	for y: int in size:
		for x: int in size:
			var i: int = y * size + x
			var wash: float = broad[i] / 255.0
			var grain: float = fine[i] / 255.0
			var lift: float = 0.6
			var shade: float = 0.0
			match pattern:
				Pattern.BRICK:
					var row: int = y / 16
					var along: int = (x + (32 if row % 2 == 1 else 0)) % size
					var edge: int = mini(mini(along % 64, 63 - along % 64), mini(y % 16, 15 - y % 16) * 2)
					lift = smoothstep(0.0, 4.0, float(edge) + grain * 2.0)
					shade = (hash(row * 97 + along / 64) % 100) / 100.0 - 0.5
				Pattern.BOARDS:
					var plank: int = y / 32
					var inside: int = y % 32
					lift = smoothstep(0.0, 3.0, float(inside)) * (0.75 + 0.25 * (1.0 - inside / 32.0))
					shade = (hash(plank * 31) % 100) / 180.0 - 0.28
				Pattern.SHINGLE:
					var course: int = y / 32
					var offset: int = (x + course * 21) % size
					var gap: int = mini(offset % 32, 31 - offset % 32)
					lift = smoothstep(0.0, 2.0, float(gap)) * (0.35 + 0.65 * float(y % 32) / 32.0)
					shade = (hash(course * 53 + offset / 32) % 100) / 130.0 - 0.38
				Pattern.TILE:
					var rim: int = mini(mini(x % 64, 63 - x % 64), mini(y % 64, 63 - y % 64))
					lift = smoothstep(0.0, 2.0, float(rim))
					shade = 0.32 if (x / 64 + y / 64) % 2 == 0 else -0.32
				Pattern.BRUSHED:
					# Long scratches one way, and a little staining.
					var line: float = fine[(y * 7 % size) * size + (x / 24) % size] / 255.0
					lift = 0.55 + 0.45 * line
					shade = (line - 0.5) * 0.5
				Pattern.GRAIN:
					var ring: float = sin((y + wash * 60.0) * TAU / 32.0)
					lift = 0.72 + 0.28 * ring
					shade = ring * 0.3
				Pattern.GRIME:
					lift = 0.55 + wash * 0.45
					shade = -0.35 if grain > 0.62 else 0.1
				Pattern.PLASTER:
					lift = 0.75 + (wash - 0.5) * 0.3
				_:
					lift = 0.35 + wash * 0.5
			var mix: float = clampf(wash * 0.6 + grain * 0.4 + shade, 0.0, 1.0)
			var paint: Color = a.lerp(b, mix) * (0.45 + 0.55 * lift)
			color[i * 3] = int(clampf(paint.r, 0.0, 1.0) * 255.0)
			color[i * 3 + 1] = int(clampf(paint.g, 0.0, 1.0) * 255.0)
			color[i * 3 + 2] = int(clampf(paint.b, 0.0, 1.0) * 255.0)
			height[i] = int(clampf(lift * 0.8 + grain * 0.2, 0.0, 1.0) * 255.0)
			rough[i] = int(clampf(base_rough + (grain - 0.5) * 0.25 + (1.0 - lift) * 0.08, 0.04, 1.0) * 255.0)
	var bumps: Image = Image.create_from_data(size, size, false, Image.FORMAT_L8, height)
	bumps.convert(Image.FORMAT_RGBA8)
	bumps.bump_map_to_normal_map(spec["bump"])
	return {
		"albedo": _texture(Image.create_from_data(size, size, false, Image.FORMAT_RGB8, color)),
		"normal": _texture(bumps, true),
		"roughness": _texture(Image.create_from_data(size, size, false, Image.FORMAT_L8, rough)),
	}


static func _noise(noise_seed: int, frequency: float, octaves: int, size: int) -> PackedByteArray:
	var noise: FastNoiseLite = FastNoiseLite.new()
	noise.seed = noise_seed
	noise.frequency = frequency
	noise.fractal_octaves = octaves
	var image: Image = noise.get_seamless_image(size, size)
	image.convert(Image.FORMAT_L8)
	return image.get_data()


static func _texture(image: Image, normals: bool = false) -> ImageTexture:
	image.generate_mipmaps(normals)
	return ImageTexture.create_from_image(image)
