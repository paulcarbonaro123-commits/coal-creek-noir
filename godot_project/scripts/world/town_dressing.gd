class_name TownDressing
extends Node3D
## Flyers, chalk, a sandwich board about eels, and the notices people pin up when they've stopped expecting an answer. The words are TownSigns'. What repays a closer look is a CloseLook.

func _ready() -> void:
	name = "Dressing"
	var batch: StaticBatch = StaticBatch.new()
	add_child(batch)
	for list: Array[Array] in [TownSigns.ON_COAL_STREET, TownSigns.ON_BREAKER_STREET]:
		for sheet: Array in list:
			RoomKit.poster(batch, sheet[0], sheet[1], sheet[2], sheet[3], sheet[4], RoomKit.INK, sheet[5])
	for scrawl: Array in TownSigns.SCRAWLS:
		RoomKit.words(batch, scrawl[2], scrawl[0], scrawl[1], scrawl[3], scrawl[4]).rotation.z = 0.04
	# Dottie's. She painted it herself.
	RoomKit.poster(batch, Vector3(-21.62, 1.68, 7.84), PI, Vector2(2.1, 1.0), [""], Color("d8c48a"))
	RoomKit.words(batch, "NOW SERVING:", Vector3(-21.62, 1.98, 7.83), PI, 0.19, Color("7a1f1a"))
	RoomKit.words(batch, "PEELED EEL", Vector3(-21.62, 1.6, 7.83), PI, 0.34, Color("7a1f1a"))
	CloseLook.at(self, "look_eel", Vector3(-21.62, 1.65, 7.8), 0.6)
	_board(batch, Vector3(30.4, StreetLayout.CURB, 46.75))
	CloseLook.at(self, "look_bulletin", Vector3(30.4, 1.6, 46.95), 0.55)
	CloseLook.at(self, "look_graffiti", Vector3(19.7, 1.95, 38.45), 0.6)
	CloseLook.at(self, "look_flags", Vector3(1.2, 2.55, 7.2), 0.5)
	batch.commit("dressing")


## The town's bulletin board, outside the library, with a roof on it and nine things nobody has taken down.
func _board(batch: StaticBatch, at: Vector3) -> void:
	var wood: Material = RoomKit.wood(Color("7a5a40"))
	for x: float in [-1.0, 0.94]:
		batch.block(at + Vector3(x, 0, 0), at + Vector3(x + 0.07, 2.15, 0.07), wood, "wood", 0.006)
	batch.block(at + Vector3(-1.0, 0.95, 0.0), at + Vector3(1.0, 2.0, 0.05), RoomKit.paint(Color("8a6c48"), 0.95), "wood", 0.004)
	batch.turned_box(at + Vector3(0, 2.17, 0.1), Vector3(2.3, 0.035, 0.42), Vector3(0.28, 0, 0), wood, 0.006)
	var notes: Array[Array] = [[["GOOSE LOST", "see goose poster"], TownSigns.PAPER], [["BENCH", "Whoever took it:", "still our bench"], TownSigns.OLD], [["PIANO", "free", "It's on the stairs."], TownSigns.BLUE],
		[["CHOIR", "needs anyone"], TownSigns.PINK], [["FOR SALE", "one ski"], TownSigns.PAPER], [["BABYSITTER", "wanted", "References from", "the baby"], TownSigns.OLD], [["CHESS CLUB", "resigned"], TownSigns.BLUE], [["HAVE YOU", "SEEN THEM", "Please ring"], TownSigns.PAPER]]
	for i: int in notes.size():
		var spot: Vector3 = at + Vector3(-0.72 + (i % 4) * 0.48, 1.74 - (i / 4) * 0.5, 0.056)
		RoomKit.poster(batch, spot, 0.0, Vector2(0.36, 0.42), notes[i][0], notes[i][1], RoomKit.INK, 0.05 * sin(i * 2.3))
