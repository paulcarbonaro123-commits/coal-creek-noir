class_name NeonSign
extends Node3D
## Bent-glass letters, a transformer that buzzes, and light on the wet street. The node's +Z is the way it faces.

@export var words: String = "LIQUOR"
@export var color: Color = Color("ff2a1c")
@export var letter_height: float = 0.7
@export var energy: float = 5.0
@export var light_energy: float = 4.0
@export var light_range: float = 9.0
@export var framed: bool = true
@export var buzz_db: float = -14.0
## How often it loses its nerve, 0 to 1.
@export_range(0.0, 1.0) var nerves: float = 0.2

var _glass: StandardMaterial3D
var _light: OmniLight3D
var _buzz: AudioStreamPlayer3D
var _time: float = 0.0
var _out_until: float = 0.0


func _ready() -> void:
	add_to_group(&"neon")
	var font: FontVariation = FontVariation.new()
	font.base_font = ThemeDB.fallback_font
	font.spacing_glyph = 3
	var text: TextMesh = TextMesh.new()
	text.text = words
	text.font = font
	text.font_size = 64
	text.pixel_size = letter_height / 46.0
	text.depth = 0.045
	text.curve_step = 3.0
	_glass = StandardMaterial3D.new()
	_glass.albedo_color = color.darkened(0.7)
	_glass.emission_enabled = true
	_glass.emission = color
	_glass.emission_energy_multiplier = energy
	var letters: MeshInstance3D = MeshKit.instance(text, _glass, Vector3(0, 0, 0.12))
	letters.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(letters)
	if framed:
		var half: Vector3 = text.get_aabb().size * 0.5
		var back: Material = PBRMaterialLibrary.material("metal", Color("5a4a48"))
		add_child(MeshKit.instance(MeshKit.box(Vector3(half.x * 2.0 + 0.5, half.y * 2.0 + 0.45, 0.1), 0.03), back))
		for side: float in [-1.0, 1.0]:
			var y: float = side * (half.y + 0.16)
			add_child(MeshKit.instance(MeshKit.bar(Vector3(-half.x - 0.14, y, 0.1), Vector3(half.x + 0.14, y, 0.1), 0.014, 8), _glass))
	_light = OmniLight3D.new()
	_light.light_color = color
	_light.light_energy = light_energy
	_light.omni_range = light_range
	_light.light_size = 0.35
	# The letters are what a puddle should show. The light behind them is only for the brick.
	_light.light_specular = 0.0
	_light.light_volumetric_fog_energy = 2.0
	_light.position = Vector3(0, -0.2, 0.9)
	add_child(_light)
	_buzz = SoundBank.make_speaker("neon", buzz_db, 14.0)
	_buzz.unit_size = 2.0
	add_child(_buzz)
	_buzz.play()


func _process(delta: float) -> void:
	_time += delta
	if nerves > 0.0 and randf() < nerves * delta * 0.5:
		_out_until = _time + randf_range(0.04, 0.16)
	var level: float = 0.18 if _time < _out_until else 0.96 + 0.04 * sin(_time * 61.0)
	_glass.emission_energy_multiplier = energy * level
	_light.light_energy = light_energy * level
