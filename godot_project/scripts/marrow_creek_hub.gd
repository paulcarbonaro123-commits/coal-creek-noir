class_name MarrowCreekHub
extends Zone
## Coal Street, home base. The hustler's drum, the machinist's bench and the dice are here, and World 1 of the case: Gus in the car, and the lockup on the side road.

const BESIDE_CAR: Vector3 = Vector3(-31.4, 0.05, 1.9)

@onready var shell_game: ShellGame = $ShellGame
@onready var bench: MachinistBench = $MachinistBench
@onready var dice: BrassDice = $BrassDice
@onready var lockup: Lockup = $Lockup

var spine: CaseSpine
var _indoors: Array[AABB] = []
var strip: SpineStrip
var broll: IntroBroll
var card: TerritoryCard


func beside_car() -> Vector3:
	return BESIDE_CAR


func from_car_he_sees() -> Vector3:
	return BESIDE_CAR + Vector3(6.0, 1.6, -0.6)


func indoors() -> Array[AABB]:
	return _indoors


## Not in the lockup, and not under the ground.
func is_public(at: Vector3) -> bool:
	var l: Dictionary = StreetLayout.LOCKUP
	return at.y > -1.2 and not (at.x > float(l["x0"]) and at.x < float(l["x1"]) and at.z > float(l["z0"]) and at.z < float(l["z1"]))


func _set_the_table() -> void:
	_indoors = StreetLayout.INDOORS.duplicate()
	for shop: String in TownLayout.SHOPS:
		_indoors.append(TownLayout.space(shop))
	director.finished.connect(func(person: String, _walked: bool) -> void:
		if person == "gamer" and CaseState.clues.has("gamer_chat"):
			CaseState.mark("chat"))
	shell_game.card_changed.connect(hud.show_card)
	dice.card_changed.connect(hud.show_card)
	spine = CaseSpine.new()
	add_child(spine)
	spine.watch(howard)
	strip = SpineStrip.new()
	add_child(strip)
	strip.watch(spine, howard)
	spine.step_changed.connect(func(step: Dictionary) -> void:
		if step.is_empty() and not CaseState.marks.has("world_1"):
			_close_the_file())
	# Not in the tests, and not for somebody coming back to a case he has already started.
	if SaveManager.automatic and not CaseState.seen_intro:
		play_opening.call_deferred()
	elif SaveManager.automatic and not CaseState.marks.has("dossier"):
		_to_the_station.call_deferred()


## The last page of it. Once what he's saying about the ledger has been said.
func _close_the_file() -> void:
	CaseState.mark("world_1")
	await get_tree().create_timer(6.5, false).timeout
	while howard.is_busy():
		await get_tree().process_frame
	card = TerritoryCard.play(self, howard, true)


## Nobody has handed him the file yet.
func _to_the_station() -> void:
	howard.hold(true)
	hud.fade_out(0.05)
	CaseState.zone = "precinct"
	SceneTravel.arrive(get_tree())


## The empty street, and then the station, where he's told whose it is. Somebody who has been given the file already gets the first page of it again.
func play_opening() -> void:
	if is_instance_valid(broll) or is_instance_valid(card):
		return
	CaseState.seen_intro = true
	broll = IntroBroll.play(self)
	await broll.finished
	if not CaseState.marks.has("dossier"):
		_to_the_station()
		return
	card = TerritoryCard.play(self, howard)
	await card.finished
	SaveManager.save_soon()
