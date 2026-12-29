class_name StyleLineup
extends Node3D
## The Style Lab's test wall: the game's own brick, clapboard, wet road, cars, lamp, barrel, driver, gun and flashlight, in one frame and under the hub's own night.
## Everything comes through the same loaders as the street does, so what a preset does here is what it does there. Not part of the game.
##
## Opened in the editor (F6), Space goes between the two cameras. scripts/render-style-trials.mjs runs it with a folder and a name, and it takes both pictures and leaves:
## godot --path godot_project res://tools/style_lineup.tscn -- <folder> <name> --fresh

const SIZE: Vector2i = Vector2i(1920, 1080)
## Name: [from, to, field of view].
const VIEWS: Dictionary[String, Array] = {
	"wide": [Vector3(0.0, 1.7, 7.4), Vector3(0.0, 1.45, 0.0), 56.0],
	"closeup": [Vector3(-0.5, 1.5, 3.72), Vector3(-0.28, 1.2, 2.0), 46.0],
}
## Streamed textures come in a mip at a time, and fog settles over a few frames.
const SETTLES: float = 5.0
const BACK: float = -3.0

var _camera: Camera3D
var _view: String = "wide"


func _ready() -> void:
	SaveManager.automatic = false
	($Environment as EnvironmentRig).pinned = true
	_set_the_stage()
	_put_out_the_props()
	_camera = Camera3D.new()
	_camera.near = 0.05
	_camera.far = 160.0
	add_child(_camera)
	_camera.make_current()
	_look("wide")
	GraphicsSettings.preset = GraphicsSettings.Preset.HIGH
	GraphicsSettings.fullscreen = false
	GraphicsSettings.apply(($Environment as WorldEnvironment).environment)
	var wants: PackedStringArray = PackedStringArray()
	for arg: String in OS.get_cmdline_user_args():
		if not arg.begins_with("--"):
			wants.append(arg)
	if wants.size() == 2:
		_take_pictures(wants[0], wants[1])


func _set_the_stage() -> void:
	var batch: StaticBatch = StaticBatch.new()
	add_child(batch)
	batch.box(Vector3(-14, -0.3, BACK), Vector3(14, 0.0, 12), PBRMaterialLibrary.wet("asphalt", 0.75), 0.0)
	batch.box(Vector3(-14, 0, BACK - 0.3), Vector3(0.0, 7.0, BACK), PBRMaterialLibrary.material("brick_red"), 0.0)
	batch.box(Vector3(0.0, 0, BACK - 0.3), Vector3(14, 7.0, BACK), PBRMaterialLibrary.material("clapboard"), 0.0)
	batch.commit("stage")


func _put_out_the_props() -> void:
	PropLoader.spawn("sedan", self, StandIns.sedan.bind(Color("4a5a48")), Transform3D(Basis.IDENTITY, Vector3(-3.9, 0, -0.9)))
	PropLoader.spawn("covered_car", self, StandIns.covered_car, Transform3D(Basis(Vector3.UP, 0.12), Vector3(4.5, 0, -1.0)))
	var lamp: StreetLamp = StreetLamp.new()
	lamp.position = Vector3(1.35, 0, -1.7)
	add_child(lamp)
	var barrel: BurnBarrel = BurnBarrel.new()
	barrel.position = Vector3(2.35, 0, 1.3)
	add_child(barrel)
	# The driver, minding his own business, three quarters on.
	var driver: CharacterVisualLoader = CharacterVisualLoader.new()
	driver.character_id = "luther_gaines"
	driver.position = Vector3(0.28, 0, 2.0)
	driver.rotation.y = -0.5
	add_child(driver)
	# Two crates, and what he'd have in his hands.
	for lift: float in [0.0, 0.5]:
		PropLoader.spawn("crate", self, StandIns.crate, Transform3D(Basis(Vector3.UP, PI * 0.5 + lift * 0.12), Vector3(-0.85, lift, 2.35)))
	PropLoader.spawn("revolver_v1", self, StandIns.revolver_v1, Transform3D(Basis(Vector3.UP, 1.25) * Basis(Vector3.BACK, PI * 0.5), Vector3(-0.66, 1.03, 2.5)))
	PropLoader.spawn("lamp_v1", self, StandIns.lamp_v1, Transform3D(Basis(Vector3.UP, -0.9), Vector3(-1.02, 1.03, 2.34)))
	# A bulb over the crates, one off to the side so that he has an edge, and a work light on each car: a style can't be judged in the dark.
	for spec: Array in [[Vector3(-0.75, 2.5, 3.3), Color("ffd2a0"), 1.5, 3.4], [Vector3(1.5, 2.3, 3.2), Color("a8c4f0"), 1.6, 3.8], [Vector3(-4.2, 3.4, 2.4), Color("c8d4ea"), 2.4, 8.0], [Vector3(4.6, 3.4, 2.4), Color("ffe0bc"), 2.0, 8.0]]:
		var bulb: OmniLight3D = OmniLight3D.new()
		bulb.position = spec[0]
		bulb.light_color = spec[1]
		bulb.light_energy = spec[2]
		bulb.omni_range = spec[3]
		bulb.light_volumetric_fog_energy = 0.0
		add_child(bulb)


func _look(view: String) -> void:
	_view = view
	_camera.fov = VIEWS[view][2]
	_camera.look_at_from_position(VIEWS[view][0], VIEWS[view][1])


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("jump"):
		_look("closeup" if _view == "wide" else "wide")
	elif event.is_action_pressed("pause"):
		get_tree().quit()


func _take_pictures(folder: String, called: String) -> void:
	var window: Window = get_window()
	window.borderless = true
	window.mode = Window.MODE_WINDOWED
	window.size = SIZE
	window.position = Vector2i.ZERO
	var bad: int = 0
	for view: String in VIEWS:
		_look(view)
		await get_tree().create_timer(SETTLES).timeout
		await RenderingServer.frame_post_draw
		var seen: Image = get_viewport().get_texture().get_image()
		var path: String = folder.path_join("%s_%s.png" % [called, view])
		if seen.get_size() != SIZE or seen.save_png(path) != OK:
			printerr("STYLE could not take %s at %s" % [path, seen.get_size()])
			bad += 1
		else:
			print("STYLE %s" % path)
	get_tree().quit(bad)
