class_name StyleLineup
extends Node3D
## The test wall: two of the street's own buildings, a wet road, cars, a lamp, a barrel, a driver, a gun and a flashlight, in one frame and under the hub's own night.
## Everything comes through the same loaders and builders as the street does, so what a vision does here is what it does there. Not part of the game.
##
## Opened in the editor (F6), Space goes between the two cameras, and F9 through the visions. When the lens changes the camera walks in or out, so whoever's in front stays the size he was and only
## what's behind him changes. scripts/render-style-trials.mjs runs it with a folder and the names of some visions, and it takes both pictures of each and leaves:
## godot --path godot_project res://tools/style_lineup.tscn -- <folder> <vision> <vision> ... --fresh
## A name that isn't a vision is only a name for the picture: the texture trials use that.

const SIZE: Vector2i = Vector2i(1920, 1080)
## Name: [from, to, field of view, how far off is what has to stay the same size]. For the game as it is. Another lens stands somewhere else.
const VIEWS: Dictionary[String, Array] = {
	"wide": [Vector3(0.0, 1.7, 7.4), Vector3(0.0, 2.75, 0.0), 56.0, 6.0],
	"closeup": [Vector3(-0.5, 1.5, 3.72), Vector3(-0.28, 1.2, 2.0), 46.0, 1.7],
}
## Streamed textures come in a mip at a time, and fog settles over a few frames.
const SETTLES: float = 3.5

var _camera: Camera3D
var _view: String = "wide"
## Taking pictures. Nobody at the keyboard gets to stop it halfway.
var _busy: bool = false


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
	VisionDirector.changed.connect(func(_to: String) -> void: _look(_view))
	if wants.size() > 1:
		_take_pictures(wants[0], wants.slice(1))


func _set_the_stage() -> void:
	add_child(LineupStreet.new())
	# Where a vision may put something of its own.
	for spec: Array in [[VisionMark.Kind.COLOSSUS, Vector3(-3.6, 0, -78), 0.0, 0.0], [VisionMark.Kind.EAVES, Vector3(0, 0, 5.0), 30.0, 16.0], [VisionMark.Kind.FOCUS, Vector3(-0.35, 1.75, 3.0), 3.6, 0.0], [VisionMark.Kind.FOCUS, Vector3(-3.2, 1.3, 1.9), 3.2, 0.0]]:
		var mark: VisionMark = VisionMark.new()
		mark.kind = spec[0]
		mark.position = spec[1]
		mark.reach = spec[2]
		mark.across = spec[3]
		if mark.kind == VisionMark.Kind.COLOSSUS:
			mark.scale = Vector3.ONE * 0.45
		add_child(mark)


func _put_out_the_props() -> void:
	PropLoader.spawn("sedan", self, StandIns.sedan.bind(Color("4a5a48")), Transform3D(Basis.IDENTITY, Vector3(-3.9, 0, 0.0)))
	PropLoader.spawn("covered_car", self, StandIns.covered_car, Transform3D(Basis(Vector3.UP, 0.12), Vector3(4.7, 0, 0.0)))
	var lamp: StreetLamp = StreetLamp.new()
	lamp.position = Vector3(2.35, 0, -1.7)
	add_child(lamp)
	var barrel: BurnBarrel = BurnBarrel.new()
	barrel.position = Vector3(2.0, 0, 1.6)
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
	var from: Vector3 = VIEWS[view][0]
	var to: Vector3 = VIEWS[view][1]
	_camera.fov = lens_for(VIEWS[view][2])
	var away: float = VIEWS[view][3]
	var ahead: Vector3 = (to - from).normalized()
	from += ahead * (away - VisionDirector.stand_off(away, VIEWS[view][2], _camera.fov))
	_camera.look_at_from_position(from, from + ahead)


## The wide view is the one that wears the vision's own lens. The close one is as much longer than that as it always was.
func lens_for(usual: float) -> float:
	return usual if VisionDirector.is_raw() else VisionDirector.knob("lens_fov") * usual / float(VIEWS["wide"][2])


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("jump"):
		_look("closeup" if _view == "wide" else "wide")
	elif event.is_action_pressed("pause") and not _busy:
		get_tree().quit()


func _take_pictures(folder: String, visions: PackedStringArray) -> void:
	_busy = true
	get_tree().auto_accept_quit = false
	var window: Window = get_window()
	window.borderless = true
	window.mode = Window.MODE_WINDOWED
	window.size = SIZE
	window.position = Vector2i.ZERO
	var bad: int = 0
	for vision: String in visions:
		if VisionDirector.VISIONS.has(vision):
			VisionDirector.show_as(vision)
			print("KNOBS %s" % JSON.stringify({"vision": vision, "knobs": VisionDirector.recipe}))
		for view: String in VIEWS:
			_look(view)
			await get_tree().create_timer(SETTLES).timeout
			await RenderingServer.frame_post_draw
			var seen: Image = get_viewport().get_texture().get_image()
			var path: String = folder.path_join("%s_%s.png" % [vision, view])
			if seen.get_size() != SIZE or seen.save_png(path) != OK:
				printerr("STYLE could not take %s at %s" % [path, seen.get_size()])
				bad += 1
			else:
				print("STYLE %s  lens %.0f  %d MB" % [path, _camera.fov, int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0)])
	VisionDirector.show_as(VisionDirector.RAW)
	get_tree().quit(bad)
