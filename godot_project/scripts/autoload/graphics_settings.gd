extends Node
## Every cost has a preset, and this is the only file that says what each one does. Autoload: GraphicsSettings.
## High is tuned for a 4 GB RTX 3050 laptop at 1080p.

signal changed

enum Preset { LOW, MEDIUM, HIGH }
enum Smoothing { OFF, FXAA, TAA }

const PATH: String = "user://settings.cfg"
const PRESET_NAMES: Array[String] = ["Low", "Medium", "High (RTX 3050 Balanced)"]
const SMOOTHING_NAMES: Array[String] = ["Off", "FXAA", "TAA"]
## Lights in these groups cast shadows only from the preset named.
const KEY_LAMPS: StringName = &"shadow_from_medium"
const EXTRA_LAMPS: StringName = &"shadow_from_high"

const PRESETS: Array[Dictionary] = [
	{
		"scale": 0.75, "msaa": Viewport.MSAA_DISABLED, "ssao": false, "ssao_quality": RenderingServer.ENV_SSAO_QUALITY_VERY_LOW,
		"ssr_steps": 0, "volumetric": false, "fog_size": 48, "fog_depth": 32, "shadow_atlas": 1024, "sun_shadow": 1024,
		"shadow_filter": RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW, "contact": false, "anisotropy": Viewport.ANISOTROPY_2X, "textures_mb": 256, "particles": 0.4,
	},
	{
		"scale": 0.85, "msaa": Viewport.MSAA_DISABLED, "ssao": true, "ssao_quality": RenderingServer.ENV_SSAO_QUALITY_LOW,
		"ssr_steps": 24, "volumetric": true, "fog_size": 56, "fog_depth": 48, "shadow_atlas": 2048, "sun_shadow": 2048,
		"shadow_filter": RenderingServer.SHADOW_QUALITY_SOFT_LOW, "contact": true, "anisotropy": Viewport.ANISOTROPY_4X, "textures_mb": 384, "particles": 0.7,
	},
	{
		"scale": 1.0, "msaa": Viewport.MSAA_2X, "ssao": true, "ssao_quality": RenderingServer.ENV_SSAO_QUALITY_MEDIUM,
		"ssr_steps": 48, "volumetric": true, "fog_size": 64, "fog_depth": 64, "shadow_atlas": 2048, "sun_shadow": 2048,
		"shadow_filter": RenderingServer.SHADOW_QUALITY_SOFT_LOW, "contact": true, "anisotropy": Viewport.ANISOTROPY_8X, "textures_mb": 512, "particles": 1.0,
	},
]

## In megabytes, off the texture budget, while VisionDirector is doing something.
const VISION_TAKES: int = 128

var preset: Preset = Preset.HIGH
var smoothing: Smoothing = Smoothing.FXAA
var sensitivity: float = 1.0
var volume: float = 0.8
var invert_y: bool = false
var fullscreen: bool = false
## How thick the weather makes the distance: see EnvironmentRig.
var haze: float = 1.0


func _ready() -> void:
	var file: ConfigFile = ConfigFile.new()
	if file.load(PATH) == OK:
		preset = clampi(int(file.get_value("graphics", "preset", preset)), 0, 2) as Preset
		smoothing = clampi(int(file.get_value("graphics", "smoothing", smoothing)), 0, 2) as Smoothing
		fullscreen = bool(file.get_value("graphics", "fullscreen", fullscreen))
		sensitivity = clampf(float(file.get_value("input", "sensitivity", sensitivity)), 0.15, 2.5)
		invert_y = bool(file.get_value("input", "invert_y", invert_y))
		volume = clampf(float(file.get_value("audio", "volume", volume)), 0.0, 1.0)


func save() -> void:
	var file: ConfigFile = ConfigFile.new()
	file.set_value("graphics", "preset", int(preset))
	file.set_value("graphics", "smoothing", int(smoothing))
	file.set_value("graphics", "fullscreen", fullscreen)
	file.set_value("input", "sensitivity", sensitivity)
	file.set_value("input", "invert_y", invert_y)
	file.set_value("audio", "volume", volume)
	file.save(PATH)


func value(key: String) -> Variant:
	return PRESETS[preset][key]


## Plain distance fog, for the preset and for the weather.
func fog_density() -> float:
	return (0.008 if value("volumetric") else 0.022) * haze


## A vision needs some room on the card for itself, and rubs out most of what the biggest textures are for.
func budget_textures() -> void:
	TextureStreaming.memory_budget_mb_override = int(value("textures_mb")) - (0 if VisionDirector.is_raw() else VISION_TAKES)


## Puts the current choices on screen. Called when the level starts, and again whenever a choice changes.
func apply(environment: Environment) -> void:
	var p: Dictionary = PRESETS[preset]
	var view: Viewport = get_viewport()
	view.scaling_3d_scale = p["scale"]
	view.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR if is_equal_approx(p["scale"], 1.0) else Viewport.SCALING_3D_MODE_FSR
	view.msaa_3d = p["msaa"]
	view.use_taa = smoothing == Smoothing.TAA
	view.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if smoothing == Smoothing.FXAA else Viewport.SCREEN_SPACE_AA_DISABLED
	view.anisotropic_filtering_level = p["anisotropy"]
	view.positional_shadow_atlas_size = p["shadow_atlas"]
	RenderingServer.directional_shadow_atlas_set_size(p["sun_shadow"], true)
	RenderingServer.positional_soft_shadow_filter_set_quality(p["shadow_filter"])
	RenderingServer.directional_soft_shadow_filter_set_quality(p["shadow_filter"])
	RenderingServer.environment_set_ssao_quality(p["ssao_quality"], true, 0.5, 2, 50.0, 300.0)
	RenderingServer.environment_set_volumetric_fog_volume_size(p["fog_size"], p["fog_depth"])
	budget_textures()

	environment.ssao_enabled = p["ssao"]
	environment.ssr_enabled = int(p["ssr_steps"]) > 0
	environment.ssr_max_steps = maxi(1, p["ssr_steps"])
	environment.volumetric_fog_enabled = p["volumetric"]
	# Without the volumetric kind, plain depth fog has to do the whole job.
	environment.fog_density = fog_density()

	for node: Node in get_tree().get_nodes_in_group(KEY_LAMPS):
		(node as Light3D).shadow_enabled = preset >= Preset.MEDIUM
	for node: Node in get_tree().get_nodes_in_group(EXTRA_LAMPS):
		(node as Light3D).shadow_enabled = preset >= Preset.HIGH
	for node: Node in get_tree().get_nodes_in_group(&"particles"):
		(node as GPUParticles3D).amount_ratio = p["particles"]
	for node: Node in get_tree().root.find_children("*", "Light3D", true, false):
		(node as Light3D).shadow_contact_shadows_allow = p["contact"]

	AudioServer.set_bus_volume_linear(0, volume)
	if DisplayServer.get_name() != "headless":
		var want: DisplayServer.WindowMode = DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
		var is_full: bool = DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
		if fullscreen != is_full:
			DisplayServer.window_set_mode(want)
	changed.emit()
