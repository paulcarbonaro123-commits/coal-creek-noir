class_name EnvironmentRig
extends WorldEnvironment
## The night, and what it's doing. Puts a sky on the scene's Environment: the first .hdr in assets/hdr/, or a painted one with a full moon behind low cloud.
## Then it runs the weather: four kinds, each of them only numbers, and it never jumps from one to another. It drifts to the next by itself every few minutes, unless
## somebody has picked one in the pause menu.

signal weather_changed(to: Weather)

enum Weather { FOG, SLEET, THAW, FLURRY }

## Photographed nights are exposed to be looked at. This one has a street to sit behind.
const SKY_ENERGY: float = 0.3
## What goes in the save, in the same order.
const WEATHERS: Array[String] = ["fog", "sleet", "thaw", "flurry"]
const NAMES: Array[String] = ["Anthracite Freezing Fog", "Sleet-Needle Squall", "Black-Ice Thaw", "Ridge Flurry"]
const TURNS_IN: float = 9.0
const LASTS: float = 420.0
## mist: how thick the lit air is. haze: the same for plain distance fog, as a multiple. moon and moon_energy: the light from over the ridge. ambient: what fills the shadows.
## puddles: how much of the ground is water, on top of what a street has anyway. damp: how dark and shiny the rest is. dust: new snow lying on it. wind_db: loudness. gust: how
## much that comes and goes. sleet_db: ice on tin. steps: how far a footstep carries, 1 on a still night. drip: how fast eaves and pipes run. fall: how much is in the air.
const KINDS: Array[Dictionary] = [
	{"mist": 0.016, "haze": 1.0, "fog": Color(0.2235, 0.2549, 0.3098), "moon": Color(0.5608, 0.6627, 0.8392), "moon_energy": 0.32, "ambient": Color(0.3725, 0.451, 0.5686), "ambient_energy": 0.7,
		"puddles": 0.0, "damp": 0.55, "dust": 0.0, "wind_db": -17.0, "gust": 0.1, "sleet_db": -60.0, "steps": 1.0, "drip": 1.0, "fall": 0.25},
	{"mist": 0.011, "haze": 1.35, "fog": Color(0.19, 0.22, 0.265), "moon": Color(0.5, 0.6, 0.76), "moon_energy": 0.2, "ambient": Color(0.33, 0.4, 0.5), "ambient_energy": 0.62,
		"puddles": 0.1, "damp": 0.9, "dust": 0.0, "wind_db": -7.0, "gust": 0.75, "sleet_db": -19.0, "steps": 0.65, "drip": 1.4, "fall": 1.0},
	{"mist": 0.007, "haze": 0.6, "fog": Color(0.16, 0.19, 0.25), "moon": Color(0.6, 0.7, 0.86), "moon_energy": 0.46, "ambient": Color(0.35, 0.43, 0.56), "ambient_energy": 0.72,
		"puddles": 0.5, "damp": 1.0, "dust": 0.0, "wind_db": -23.0, "gust": 0.05, "sleet_db": -60.0, "steps": 1.0, "drip": 3.2, "fall": 0.0},
	{"mist": 0.012, "haze": 1.15, "fog": Color(0.26, 0.31, 0.38), "moon": Color(0.56, 0.72, 1.0), "moon_energy": 0.52, "ambient": Color(0.37, 0.48, 0.64), "ambient_energy": 0.8,
		"puddles": -0.12, "damp": 0.4, "dust": 0.55, "wind_db": -14.0, "gust": 0.35, "sleet_db": -60.0, "steps": 1.0, "drip": 0.5, "fall": 1.0},
]

## The numbers at this moment, somewhere between two kinds. Anything on the street can ask: EnvironmentRig.value("drip").
static var now: Dictionary = KINDS[0].duplicate()

## Off where no town should show over the trees: the photographed sky has one along the bottom of it.
@export var town_on_the_horizon: bool = true

var weather: Weather = Weather.FOG
## Picked in the pause menu, so it stays.
var pinned: bool = false

var _from: Dictionary = KINDS[0]
var _turn: float = 1.0
var _age: float = 0.0
var _moon: DirectionalLight3D
var _moon_maps: DirectionalLight3D.ShadowMode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
var _air: WeatherAir


static func value(key: String) -> float:
	return now[key]


static func find_skies() -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	for file: String in AssetManifest.files_in(AssetManifest.HDR):
		if file.get_extension().to_lower() in ["hdr", "exr"]:
			out.append(AssetManifest.HDR + file)
	out.sort()
	return out


func _ready() -> void:
	if environment == null:
		push_error("EnvironmentRig: no environment set")
		return
	# What it came with. A vision goes up or down from there, and the resource is shared.
	if not environment.has_meta(&"exposure"):
		environment.set_meta(&"exposure", environment.tonemap_exposure)
	var sky: Sky = Sky.new()
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	sky.process_mode = Sky.PROCESS_MODE_QUALITY
	var skies: PackedStringArray = find_skies()
	if skies.is_empty() or not town_on_the_horizon:
		sky.sky_material = _painted()
	else:
		var panorama: PanoramaSkyMaterial = PanoramaSkyMaterial.new()
		panorama.panorama = load(skies[0]) as Texture2D
		panorama.energy_multiplier = SKY_ENERGY
		sky.sky_material = panorama
	environment.sky = sky
	# With nothing but trees out there, the fog is as thick over them as behind them.
	environment.fog_sky_affect = 0.35 if town_on_the_horizon else 0.85
	GraphicsSettings.apply(environment)
	add_to_group(&"environment_rigs")
	_moon = get_parent().get_node_or_null("Moon") as DirectionalLight3D
	if _moon != null:
		_moon_maps = _moon.directional_shadow_mode
	_air = WeatherAir.new()
	add_child(_air)
	set_weather(maxi(0, WEATHERS.find(CaseState.weather)) as Weather, true)


## Over nine seconds, or `at_once` when a scene is just starting.
func set_weather(to: Weather, at_once: bool = false) -> void:
	_from = now.duplicate()
	weather = to
	CaseState.weather = WEATHERS[to]
	_turn = 1.0 if at_once else 0.0
	_age = 0.0
	_air.turn_to(to, at_once)
	if at_once:
		now = KINDS[to].duplicate()
		put_on()
	weather_changed.emit(to)


## The next one along. Fog, needles, a thaw, and the ridge.
func move_on() -> void:
	set_weather((weather + 1) % KINDS.size() as Weather)


func _process(delta: float) -> void:
	_age += delta
	if _age > LASTS and not pinned:
		move_on()
		CaseState.think_once("weather_" + WEATHERS[weather])
	if _turn >= 1.0:
		return
	_turn = minf(1.0, _turn + delta / TURNS_IN)
	var t: float = smoothstep(0.0, 1.0, _turn)
	var to: Dictionary = KINDS[weather]
	for key: String in to:
		now[key] = (_from[key] as Color).lerp(to[key], t) if to[key] is Color else lerpf(_from[key], to[key], t)
	put_on()


func put_on() -> void:
	environment.volumetric_fog_density = now["mist"] * VisionDirector.mood("mist")
	GraphicsSettings.haze = now["haze"]
	environment.fog_density = GraphicsSettings.fog_density() * VisionDirector.mood("mist")
	environment.tonemap_exposure = float(environment.get_meta(&"exposure")) * VisionDirector.mood("exposure")
	environment.fog_light_color = now["fog"]
	environment.ambient_light_color = now["ambient"]
	environment.ambient_light_energy = now["ambient_energy"] * VisionDirector.mood("ambient")
	if _moon != null:
		_moon.light_color = now["moon"]
		_moon.light_energy = now["moon_energy"] * VisionDirector.mood("moon")
		# Buildings a vision has stretched are missing from the nearer of two maps, and it shows as a line across the road. One map has them all.
		_moon.directional_shadow_mode = _moon_maps if VisionDirector.is_raw() else DirectionalLight3D.SHADOW_ORTHOGONAL
	PBRMaterialLibrary.weather_ground(now["puddles"], now["damp"], now["dust"])


static func _painted() -> ShaderMaterial:
	var noise: FastNoiseLite = FastNoiseLite.new()
	noise.seed = 303
	noise.frequency = 0.008
	noise.fractal_octaves = 5
	var cloud: NoiseTexture2D = NoiseTexture2D.new()
	cloud.width = 512
	cloud.height = 512
	cloud.seamless = true
	cloud.noise = noise
	var out: ShaderMaterial = ShaderMaterial.new()
	out.shader = load("res://shaders/night_sky.gdshader")
	out.set_shader_parameter("cloud_shape", cloud)
	return out
