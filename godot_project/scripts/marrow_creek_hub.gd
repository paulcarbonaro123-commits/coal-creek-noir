class_name MarrowCreekHub
extends Zone
## Coal Street, home base. The hustler's drum, the machinist's bench and the dice are here.

const BESIDE_CAR: Vector3 = Vector3(-31.4, 0.05, 1.9)

@onready var shell_game: ShellGame = $ShellGame
@onready var bench: MachinistBench = $MachinistBench
@onready var dice: BrassDice = $BrassDice


func beside_car() -> Vector3:
	return BESIDE_CAR


func from_car_he_sees() -> Vector3:
	return BESIDE_CAR + Vector3(6.0, 1.6, -0.6)


func indoors() -> Array[AABB]:
	return StreetLayout.INDOORS


func _set_the_table() -> void:
	shell_game.card_changed.connect(hud.show_card)
	dice.card_changed.connect(hud.show_card)
