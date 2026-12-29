class_name Zone
extends Node3D
## A place on Howard's map. What every one of them has: him, the weather, the hud, the map, the menu, somebody to ring, and a way home when he's been put on the ground.
## The scene needs a Howard, an Environment and a Payphone. What is only true of one place is in its own script.

## What a roof takes off the wind, and off the ice.
const ROOF_DB: float = -14.0

@onready var howard: Howard = $Howard
@onready var rig: EnvironmentRig = $Environment

var hud: Hud
var map: RegionMap
var menu: PauseMenu
var cutscene: EvolutionCutscene
var nav: StreetNav
var guide: HintGuide
var director: DialogueDirector
var notepad: CaseNotepad
var phone: FlipPhone
var peace: PublicPeace
var wind: AudioStreamPlayer
var needles: AudioStreamPlayer

var _under_roof: float = 0.0
var _clock: float = 0.0


## The place that anything in it is in.
static func of(thing: Node) -> Zone:
	var up: Node = thing
	while up != null and not up is Zone:
		up = up.get_parent()
	return up as Zone


## A key of SceneTravel.SCENES.
func id() -> String:
	return "marrow_creek"


## Where he stands when he gets out of the car, and what he sees first.
func beside_car() -> Vector3:
	return Vector3.ZERO


func from_car_he_sees() -> Vector3:
	return beside_car() + Vector3(6.0, 1.6, 0.0)


## Places with a ceiling, where the wind drops.
func indoors() -> Array[AABB]:
	return []


## Whether there's any weather in it, or anything with wings.
func has_sky() -> bool:
	return true


## Howard, now.
func is_indoors() -> bool:
	return _under_roof > 0.5


## Whether a loud shot there is anybody's business. A warehouse and a cellar aren't.
func is_public(_at: Vector3) -> bool:
	return true


## Everywhere anybody could walk, and two spots with nothing between them.
func ground() -> AABB:
	return AABB(Vector3(-41, -3.4, -36.5), Vector3(82, 5.6, 73))


func certainly_a_way() -> PackedVector3Array:
	return PackedVector3Array([Vector3(-20, 0, 0), Vector3(-10, 0, 0)])


## Which of the vault's levels has its tapes hidden here, and what everything a hint points at is called.
func level() -> String:
	return "street"


## The lines of his own sketch of the place, for the map: each a list of spots.
func sketch() -> Array[PackedVector3Array]:
	return []


## What he thinks when he first gets here: a set of lines in LoreDB.
func first_thought() -> String:
	return "start"


## Whatever belongs to this place alone.
func _set_the_table() -> void:
	pass


func _enter_tree() -> void:
	# Before anything in the scene asks whether it has been taken.
	CaseState.zone = id()


func _ready() -> void:
	hud = Hud.new()
	add_child(hud)
	map = RegionMap.new()
	add_child(map)
	menu = PauseMenu.new()
	add_child(menu)
	hud.watch(howard)
	map.watch(howard)
	menu.watch(howard, rig)
	CaseState.cutscene_wanted.connect(_play_evolution)
	CaseState.move_learned.connect(_on_move_learned)
	CaseState.gear_evolved.connect(_on_gear_evolved)

	guide = HintGuide.new()
	add_child(guide)
	guide.watch(howard)
	(get_node("Payphone") as Payphone).listen_to(guide)
	hud.show_matchbook_for(guide)
	howard.knocked_out.connect(_on_knocked_out)
	var box: ConversationBox = ConversationBox.new()
	add_child(box)
	director = DialogueDirector.new()
	add_child(director)
	director.watch(howard, box)
	notepad = CaseNotepad.new()
	add_child(notepad)
	notepad.watch(howard, hud)
	phone = FlipPhone.new()
	add_child(phone)
	phone.watch(howard, hud, guide)
	peace = PublicPeace.new()
	add_child(peace)
	peace.watch(self)
	nav = StreetNav.new()
	add_child(nav)
	nav.build(self, id(), ground(), certainly_a_way())

	wind = _bed("wind")
	needles = _bed("sleet")
	if has_sky():
		ValleyRavens.over(self)
	_put_him_back()
	_set_the_table()

	# Lights made while the scene was loading get their share of the preset too.
	GraphicsSettings.apply(rig.environment)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if OS.has_feature("editor"):
		AssetChecklist.refresh()
	get_tree().create_timer(1.8, false).timeout.connect(_look_around)


## A sound that is simply there.
func _bed(sound: String) -> AudioStreamPlayer:
	var out: AudioStreamPlayer = AudioStreamPlayer.new()
	out.stream = SoundBank.stream(sound)
	out.volume_db = -60.0
	add_child(out)
	out.play()
	return out


func _look_around() -> void:
	while howard.is_busy():
		await get_tree().process_frame
	CaseState.think_once(first_thought())


## Where the save left him, if it left him somewhere here. Otherwise, if he drove, he's by the car.
func _put_him_back() -> void:
	var spot: Array = CaseState.spots.get(id(), [])
	if spot.size() < 4:
		if SceneTravel.by_car:
			SceneTravel.by_car = false
			howard.put_at(beside_car(), 0.0)
			howard.look_at_point(from_car_he_sees())
		return
	howard.put_at(Vector3(spot[0], float(spot[1]) + 0.05, spot[2]), spot[3])


func _process(delta: float) -> void:
	var ear: Vector3 = howard.eye_position()
	var inside: bool = indoors().any(func(room: AABB) -> bool: return room.has_point(ear))
	_under_roof = lerpf(_under_roof, 1.0 if inside else 0.0, 1.0 - exp(-1.9 * delta))
	_clock += delta
	CaseState.played += delta
	if not howard.is_busy():
		CaseState.gus_hunger = minf(1.0, CaseState.gus_hunger + delta / CaseState.GUS_EMPTIES)
	# Three slow waves that never line up, so a gust is always a surprise.
	var gust: float = sin(_clock * 0.61) * 0.5 + sin(_clock * 1.13 + 1.7) * 0.3 + sin(_clock * 0.27 + 0.4) * 0.5
	wind.volume_db = EnvironmentRig.value("wind_db") + gust * EnvironmentRig.value("gust") * 5.0 + _under_roof * ROOF_DB
	wind.pitch_scale = 1.0 + gust * EnvironmentRig.value("gust") * 0.12
	needles.volume_db = EnvironmentRig.value("sleet_db") + gust * EnvironmentRig.value("gust") * 3.0 + _under_roof * ROOF_DB * 0.6


## Out along the creek road, or back. From the map, the car, or the sign at the stop.
func drive_to(place: String) -> void:
	if place == id() or howard.is_busy() or not SceneTravel.can_go(place):
		return
	howard.hold(true)
	SoundBank.play_flat("clang", -20.0, 0.5)
	await hud.fade_out(0.6)
	SceneTravel.go(get_tree(), place)


## A hand out, then dark, a car door, and the west end of the street. Nobody has been through his pockets.
func _on_knocked_out() -> void:
	CaseState.knockouts += 1
	howard.hold(true)
	SoundBank.play_flat("land", 0.0, 0.6)
	hud.stop_lines()
	hud.set_dot_visible(false)
	_lights_out()
	await howard.go_down()
	await hud.fade_out(0.1)
	get_tree().call_group(&"lookouts", &"stand_down")
	howard.wake_at(beside_car(), from_car_he_sees())
	hud.set_dot_visible(true)
	await get_tree().create_timer(1.1, false).timeout
	SoundBank.play_flat("clang", -22.0, 0.5)
	howard.hold(false)
	CaseState.say("knockout")
	await hud.fade_in(1.4)


## Not until he's had a look at whatever he's reaching for.
func _lights_out() -> void:
	await get_tree().create_timer(KnockoutRig.DARKENS, false).timeout
	await hud.fade_out(KnockoutRig.TAKES - KnockoutRig.DARKENS)


func _on_move_learned(move: String) -> void:
	# Let the card for the sixth tape slide in first.
	await get_tree().create_timer(1.6, false).timeout
	_play_evolution(move)
	CaseState.say(move)


## The bench asks for its own cutscenes. The loupe is given on a roof, once the watcher has finished talking.
func _on_gear_evolved(what: String, _version: int) -> void:
	if what != "loupe":
		return
	await get_tree().create_timer(8.0, false).timeout
	_play_evolution(what)


func _play_evolution(what: String) -> void:
	while howard.is_busy():
		await get_tree().process_frame
	cutscene = EvolutionCutscene.play(self, howard, what)
	hud.visible = false
	cutscene.finished.connect(func() -> void: hud.visible = true)
