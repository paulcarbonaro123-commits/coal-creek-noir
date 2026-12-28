class_name EnvironmentRig
extends WorldEnvironment
## Puts a sky on environments/marrow_creek_night.tres: the first .hdr in assets/hdr/, or a painted night with a full moon behind low cloud.


## Photographed nights are exposed to be looked at. This one has a street to sit behind.
const SKY_ENERGY: float = 0.3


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
	var sky: Sky = Sky.new()
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	sky.process_mode = Sky.PROCESS_MODE_QUALITY
	var skies: PackedStringArray = find_skies()
	if skies.is_empty():
		sky.sky_material = _painted()
	else:
		var panorama: PanoramaSkyMaterial = PanoramaSkyMaterial.new()
		panorama.panorama = load(skies[0]) as Texture2D
		panorama.energy_multiplier = SKY_ENERGY
		sky.sky_material = panorama
	environment.sky = sky
	GraphicsSettings.apply(environment)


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
