class_name MarrowCreekHub
extends Node3D
## Coal Street, home base. Introduces everything in the scene to everything else, and otherwise stays out of the way.

const BESIDE_CAR: Vector3 = Vector3(-31.4, 0.05, 1.9)
const WIND_DB: float = -17.0
## What is left of it with a roof on.
const WIND_INDOORS_DB: float = -31.0

@onready var howard: Howard = $Howard
@onready var rig: EnvironmentRig = $Environment
@onready var shell_game: ShellGame = $ShellGame
@onready var bench: MachinistBench = $MachinistBench
@onready var dice: BrassDice = $BrassDice

var hud: Hud
var map: RegionMap
var menu: PauseMenu
var cutscene: EvolutionCutscene
var nav: StreetNav
var guide: HintGuide
var wind: AudioStreamPlayer


func _ready() -> void:
	hud = Hud.new()
	add_child(hud)
	map = RegionMap.new()
	add_child(map)
	menu = PauseMenu.new()
	add_child(menu)
	hud.watch(howard)
	map.watch(howard)
	menu.watch(howard, rig.environment)
	shell_game.card_changed.connect(hud.show_card)
	dice.card_changed.connect(hud.show_card)
	CaseState.cutscene_wanted.connect(_play_evolution)
	CaseState.move_learned.connect(_on_move_learned)
	CaseState.gear_evolved.connect(_on_gear_evolved)

	guide = HintGuide.new()
	add_child(guide)
	guide.watch(howard)
	(get_node("Payphone") as Payphone).listen_to(guide)
	hud.show_matchbook_for(guide)
	howard.knocked_out.connect(_on_knocked_out)
	nav = StreetNav.new()
	add_child(nav)
	nav.build(self)

	wind = AudioStreamPlayer.new()
	wind.stream = SoundBank.stream("wind")
	wind.volume_db = WIND_DB
	add_child(wind)
	wind.play()

	# Lights made while the scene was loading get their share of the preset too.
	GraphicsSettings.apply(rig.environment)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if OS.has_feature("editor"):
		AssetChecklist.refresh()
	get_tree().create_timer(1.8, false).timeout.connect(func() -> void: CaseState.think_once("start"))


func _process(delta: float) -> void:
	var ear: Vector3 = howard.eye_position()
	var inside: bool = StreetLayout.INDOORS.any(func(room: AABB) -> bool: return room.has_point(ear))
	wind.volume_db = lerpf(wind.volume_db, WIND_INDOORS_DB if inside else WIND_DB, 1.0 - exp(-1.9 * delta))


## Dark, a car door, and the west end of the street. Nobody has been through his pockets.
func _on_knocked_out() -> void:
	CaseState.knockouts += 1
	howard.hold(true)
	SoundBank.play_flat("land", 0.0, 0.6)
	await hud.fade_out(0.35)
	get_tree().call_group(&"lookouts", &"stand_down")
	howard.wake_at(BESIDE_CAR, BESIDE_CAR + Vector3(6.0, 1.6, -0.6))
	await get_tree().create_timer(1.1, false).timeout
	SoundBank.play_flat("clang", -22.0, 0.5)
	howard.hold(false)
	CaseState.say("knockout")
	await hud.fade_in(1.4)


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
