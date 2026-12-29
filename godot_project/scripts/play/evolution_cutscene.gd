class_name EvolutionCutscene
extends CanvasLayer
## V1 turns, a calibration beam goes over it, it goes to wire, and it comes back as V2, with what that does for him and what it's called. Space or Enter ends it at once.
## It only ever shows what has already happened.

signal finished

const TO_WIRE: float = 1.5
const TO_NEW: float = 3.6
const FLASH: float = 4.4
const DONE: float = 9.5
const CARDS: Dictionary[String, Array] = {
	"revolver_v2": ["EVOLVED: Coal-Town .357 Custom (V2)", "Shatters Heavy Padlocks", "revolver_v1", "revolver_v2",
		"Deadbolt Buster", [["STOPPING POWER", 0.3, 0.8], ["ARMOR PEN", 0.1, 0.7], ["STAGGER", 0.3, 0.6]]],
	"revolver_v3": ["EVOLVED: Threaded Suppressor (V3)", "Says It Quietly", "revolver_v2", "revolver_v3",
		"Whisper Tap", [["STOPPING POWER", 0.8, 0.7], ["SURPRISE", 0.2, 1.0], ["NOISE", 1.0, 0.06]]],
	"arc_lamp": ["FOUND: Overclocked Arc-Lamp", "Reads Hidden Ink (F)", "lamp_v1", "lamp_v2"],
	"arc_flash": ["FITTED: Arc-Flash Capacitor", "Blows Out Lights, and Blinds Whoever Is Looking (Right Mouse)", "lamp_v2", "lamp_v2",
		"Arc Overload", [["DAZZLE", 0.0, 0.8], ["LAMPS OUT", 0.0, 1.0], ["OPENING", 0.0, 0.7]]],
	"loupe": ["FOUND: Usher's Loupe", "The Flash, and the Ink, Reach Further", "loupe", "loupe"],
	"hook": ["LEARNED: Jersey Collar-Hook", "Sits Somebody Down, Quietly, at Arm's Length (Q)", "collar", "collar"],
	"kick": ["LEARNED: Breaching Boot-Kick", "Splinters Padlocked Doors, and Moves People (V)", "howard_boot", "howard_boot",
		"Landlord's Knock", [["BREACH", 0.0, 0.9], ["STAGGER", 0.2, 0.8]]],
}

var _howard: Howard
var _table: Node3D
var _old: Node3D
var _new: Node3D
var _flash: ColorRect
var _title: Label
var _detail: Label
var _time: float = 0.0
var _sounds: Array[AudioStreamPlayer] = []
var _wire: ShaderMaterial
var _beam: MeshInstance3D
var _spark: OmniLight3D
var _boosts: Control
var _stats: Array = []
var _solid: Dictionary[MeshInstance3D, Material] = {}
var _over: bool = false


static func play(host: Node, howard: Howard, what: String) -> EvolutionCutscene:
	var out: EvolutionCutscene = EvolutionCutscene.new()
	out._howard = howard
	host.add_child(out)
	out._start(what)
	return out


func _ready() -> void:
	layer = 20


func _start(what: String) -> void:
	_howard.hold(true)
	var card: Array = CARDS[what]
	var back: ColorRect = ColorRect.new()
	back.color = Color(0.012, 0.013, 0.017, 1.0)
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(back)
	var box: SubViewportContainer = SubViewportContainer.new()
	box.stretch = true
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(box)
	var view: SubViewport = SubViewport.new()
	view.own_world_3d = true
	view.msaa_3d = Viewport.MSAA_4X
	box.add_child(view)
	_table = stage(view)
	_table.rotation.y = 0.9
	_old = PropLoader.spawn(card[2], _table, stand_in(card[2]))
	_new = PropLoader.spawn(card[3], _table, stand_in(card[3]))
	_new.visible = false
	for model: Node3D in [_old, _new]:
		center(model)
	# The beam: a thin sheet of light that goes over the piece and back.
	var light: StandardMaterial3D = PBRMaterialLibrary.glow(Color("ff3b2a"), 7.0).duplicate() as StandardMaterial3D
	_beam = MeshKit.instance(MeshKit.box(Vector3(0.0018, 0.2, 0.0018), 0.0), light)
	_beam.visible = false
	view.add_child(_beam)
	_spark = OmniLight3D.new()
	_spark.light_color = Color("ff4a30")
	_spark.light_energy = 0.0
	_spark.omni_range = 0.6
	_beam.add_child(_spark)
	_stats = card[5] if card.size() > 5 else []
	_wire = ShaderMaterial.new()
	_wire.shader = load("res://shaders/wireframe.gdshader")

	_flash = ColorRect.new()
	_flash.color = Color(1.0, 0.95, 0.85, 0.0)
	_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_flash)
	_title = _label(card[0], 34, Color("f0c27a"), 0.76)
	_detail = _label(card[1], 20, Color("cfc7b4"), 0.83)
	_title.modulate.a = 0.0
	_detail.modulate.a = 0.0
	_boosts = Control.new()
	_boosts.set_anchors_preset(Control.PRESET_FULL_RECT)
	_boosts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boosts.draw.connect(_draw_boosts.bind(str(card[4]) if card.size() > 4 else ""))
	add_child(_boosts)
	var skip: Label = _label("[SPACE] Skip Cutscene", 14, Color(0.7, 0.68, 0.62, 0.6), 0.945)
	skip.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	skip.offset_right = -28
	_sounds.append(SoundBank.play_flat("lathe", -16.0))


static func stand_in(slot: String) -> Callable:
	match slot:
		"revolver_v1": return StandIns.revolver_v1
		"revolver_v2": return StandIns.revolver_v2
		"revolver_v3": return StandIns.revolver_v3
		"lamp_v1": return StandIns.lamp_v1
		"lamp_v2": return StandIns.lamp_v2
		"speedloader": return GearModels.speedloader
		"uv_ballast": return GearModels.uv_ballast
		"copper_coil": return GearModels.copper_coil
		"breaching_sole": return GearModels.breaching_sole
		"grip_liners": return GearModels.grip_liners
		"decoy_token": return GearModels.decoy_token
		"loupe": return GearModels.loupe
		"collar": return GearModels.collar
		"hook_cuff": return GearModels.hook_cuff
		"battery_heater": return GearModels.battery_heater
		"lock_slug": return GearModels.lock_slug
		"coffee_cup": return GearModels.coffee_cup
		"medkit": return ToolModels.medkit
		"insoles": return ToolModels.insoles
		"vest": return ToolModels.vest
		"prybar": return ToolModels.prybar
		"bolt_cutters": return ToolModels.bolt_cutters
		"bypass_pick": return ToolModels.bypass_pick
	return StandIns.howard_boot


func _process(delta: float) -> void:
	if _over:
		return
	var before: float = _time
	_time += delta
	var spin: float = 0.7 + 5.5 * smoothstep(TO_WIRE, TO_NEW, _time) * (1.0 - smoothstep(TO_NEW, FLASH + 0.4, _time))
	_table.rotation.y += spin * delta
	_sweep()
	_boosts.queue_redraw()
	if before < 0.35 and _time >= 0.35:
		_sounds.append(SoundBank.play_flat("laser_sweep", -12.0))
	if before < TO_WIRE and _time >= TO_WIRE:
		_paint(_old, _wire)
	if before < TO_NEW and _time >= TO_NEW:
		_old.visible = false
		_new.visible = true
		_paint(_new, _wire)
	if before < FLASH and _time >= FLASH:
		_paint(_new, null)
		_flash.color.a = 0.9
		_sounds.append(SoundBank.play_flat("learn", -10.0))
		_sounds.append(SoundBank.play_flat("evolve_jingle", -5.0))
		var tween: Tween = create_tween()
		tween.tween_property(_flash, "color:a", 0.0, 0.7)
		tween.parallel().tween_property(_title, "modulate:a", 1.0, 0.6).set_delay(0.3)
		tween.parallel().tween_property(_detail, "modulate:a", 1.0, 0.6).set_delay(0.6)
	if _time >= DONE:
		end()


## Left to right, right to left, and once more very fast before it changes.
func _sweep() -> void:
	var on: bool = _time > 0.35 and _time < FLASH - 0.1
	_beam.visible = on
	if not on:
		_spark.light_energy = 0.0
		return
	var pace: float = 1.6 if _time < TO_WIRE else lerpf(3.0, 9.0, clampf((_time - TO_WIRE) / (FLASH - TO_WIRE), 0.0, 1.0))
	_beam.position = Vector3(sin((_time - 0.35) * pace) * 0.17, 0.035, 0.09)
	_beam.scale.y = 0.8 + 0.2 * sin(_time * 47.0)
	_spark.light_energy = 1.2 + randf() * 1.6


## Three bars that fill from what it was to what it is, and the name of the thing.
func _draw_boosts(signature: String) -> void:
	var since: float = _time - FLASH - 0.4
	if since <= 0.0 or _stats.is_empty():
		return
	var font: Font = _boosts.get_theme_default_font()
	var at: Vector2 = Vector2(_boosts.size.x * 0.68, _boosts.size.y * 0.34)
	for i: int in _stats.size():
		var t: float = clampf((since - i * 0.18) / 0.55, 0.0, 1.0)
		if t <= 0.0:
			continue
		var row: Array = _stats[i]
		var y: float = at.y + i * 46.0
		var now: float = lerpf(row[1], row[2], ease(t, 0.35))
		var better: bool = float(row[2]) > float(row[1]) or row[0] == "NOISE"
		var tone: Color = Color("ffb04a") if better else Color("8a8476")
		_boosts.draw_string(font, Vector2(at.x, y), "%s%s" % ["+" if better and row[0] != "NOISE" else "-", row[0]], HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(tone, t))
		_boosts.draw_rect(Rect2(at.x, y + 8, 260, 7), Color(1, 1, 1, 0.1 * t))
		_boosts.draw_rect(Rect2(at.x, y + 8, 260 * float(row[1]), 7), Color(0.8, 0.76, 0.68, 0.4 * t))
		_boosts.draw_rect(Rect2(at.x + 260 * minf(row[1], now), y + 8, 260 * absf(now - float(row[1])), 7), Color(tone, t))
	var named: float = clampf((since - 0.8) / 0.3, 0.0, 1.0)
	if named > 0.0 and not signature.is_empty():
		var y: float = at.y + _stats.size() * 46.0 + 22.0
		_boosts.draw_string(font, Vector2(at.x, y), "SIGNATURE MOVE", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.8, 0.76, 0.68, 0.7 * named))
		_boosts.draw_string(font, Vector2(at.x - (1.0 - named) * 30.0, y + 32), signature, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color(1.0, 0.86, 0.6, named))


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("walk_away") or event.is_action_pressed("ui_accept") or event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		end()


func end() -> void:
	if _over:
		return
	_over = true
	for sound: AudioStreamPlayer in _sounds:
		if is_instance_valid(sound):
			sound.queue_free()
	_howard.hold(false)
	finished.emit()
	queue_free()


## A dark room with three lamps and a turntable in it. Returns the turntable.
static func stage(view: SubViewport) -> Node3D:
	var world: WorldEnvironment = WorldEnvironment.new()
	var env: Environment = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.012, 0.013, 0.017)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("5a6a80")
	env.ambient_light_energy = 0.7
	# Something for blued steel to look at.
	var room: ProceduralSkyMaterial = ProceduralSkyMaterial.new()
	room.sky_top_color = Color("8a5a34")
	room.sky_horizon_color = Color("2a3a55")
	room.ground_horizon_color = Color("141a26")
	room.ground_bottom_color = Color("050608")
	room.sky_curve = 0.4
	env.sky = Sky.new()
	env.sky.sky_material = room
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.glow_enabled = true
	env.glow_intensity = 0.5
	world.environment = env
	view.add_child(world)
	var camera: Camera3D = Camera3D.new()
	camera.fov = 32.0
	camera.near = 0.01
	view.add_child(camera)
	camera.position = Vector3(0, 0.12, 0.72)
	camera.look_at_from_position(camera.position, Vector3(0, -0.02, 0))
	for lamp: Array in [[Vector3(0.9, 1.3, 1.1), Color("ffc58a"), 3.4], [Vector3(-1.2, 0.5, -0.8), Color("6f9be0"), 5.0], [Vector3(-0.6, -0.7, 1.2), Color("a06a4a"), 1.4]]:
		var light: OmniLight3D = OmniLight3D.new()
		light.position = lamp[0]
		light.light_color = lamp[1]
		light.light_energy = lamp[2]
		light.light_specular = 0.6
		light.omni_range = 5.0
		light.light_size = 0.15
		view.add_child(light)
	var table: Node3D = Node3D.new()
	view.add_child(table)
	return table


## Puts the middle of a model on the turntable, at a size that fills the frame.
static func center(model: Node3D, size: float = 0.27, lift: float = 0.035) -> void:
	model.transform = Transform3D.IDENTITY
	var bounds: AABB = PropLoader.bounds_of(model)
	var longest: float = maxf(bounds.size.x, maxf(bounds.size.y, bounds.size.z))
	var fit: float = size / maxf(longest, 0.001)
	model.transform = Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * fit), Vector3.UP * lift - bounds.get_center() * fit)


func _paint(model: Node3D, over: Material) -> void:
	for node: Node in model.find_children("*", "MeshInstance3D", true, false):
		var part: MeshInstance3D = node as MeshInstance3D
		if over != null and not _solid.has(part):
			_solid[part] = part.material_override
		part.material_override = over if over != null else _solid.get(part, null)


func _label(words: String, size: int, color: Color, down: float) -> Label:
	var out: Label = Label.new()
	out.text = words
	out.add_theme_font_size_override("font_size", size)
	out.add_theme_color_override("font_color", color)
	out.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	out.anchor_left = 0.0
	out.anchor_right = 1.0
	out.anchor_top = down
	out.anchor_bottom = down
	add_child(out)
	return out
