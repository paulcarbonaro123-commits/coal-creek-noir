class_name DoctorShop
extends MachinistBench
## Dr. Squip's, behind the frosted glass: things that keep a man in one piece, laid out on the same kind of tray as the machinist's. The node is on the floor where he stands, and its
## +Z is the way he faces. Tools_and_Medicine is the vault's note on him.


func _init() -> void:
	place = "doctor"
	who = "squip"


func _furnish() -> void:
	var man: CharacterVisualLoader = CharacterVisualLoader.new()
	man.character_id = "dr_squip"
	add_child(man)
	# He's sorting the samples, and not waiting at the door.
	man.rotation.y = 1.3
	VoiceBox.give(self, "dr_squip")
	var body: StaticBody3D = StaticBody3D.new()
	body.collision_layer = 4
	var shape: CylinderShape3D = CylinderShape3D.new()
	shape.radius = 0.27
	shape.height = 1.8
	var collider: CollisionShape3D = CollisionShape3D.new()
	collider.shape = shape
	collider.position.y = 0.9
	body.add_child(collider)
	add_child(body)
	# A sample case on a stand, open, with one of everything in it.
	var stand: StaticBatch = StaticBatch.new()
	add_child(stand)
	stand.block(Vector3(0.42, 0, -0.1), Vector3(1.02, 0.78, 0.3), RoomKit.paint(Color("6f7468"), 0.5), "wood", 0.015)
	stand.box(Vector3(0.44, 0.78, -0.08), Vector3(1.0, 0.86, 0.28), RoomKit.paint(Color("4a2a20"), 0.5), 0.01)
	stand.turned_box(Vector3(0.72, 1.03, -0.13), Vector3(0.56, 0.36, 0.03), Vector3(-0.25, 0, 0), RoomKit.paint(Color("4a2a20"), 0.5), 0.01)
	RoomKit.poster(stand, Vector3(0.72, 1.04, -0.108), 0.0, Vector2(0.44, 0.26), PackedStringArray(["DR. SQUIP'S", "GEL INSOLES", "Fall better."]), Color("d8c48a"), Color("5a1c1a"))
	_counter(stand)
	stand.commit("samples")
	for sample: Array in [["medkit", Vector3(0.58, 0.87, 0.1), 0.2], ["insoles", Vector3(0.86, 0.87, 0.1), -0.3]]:
		PropLoader.spawn(sample[0], self, EvolutionCutscene.stand_in(sample[0]), Transform3D(Basis(Vector3.UP, sample[2]).scaled(Vector3.ONE * 0.8), sample[1]))
	# One of each, on the counter, with the vest on a form nobody else wanted.
	for sample: Array in [["insoles", Vector3(-0.42, 0.94, 0.62), 0.25, 1.0], ["medkit", Vector3(0.02, 0.94, 0.6), -0.15, 1.0], ["vest", Vector3(0.45, 0.94, 0.56), 0.2, 0.75]]:
		PropLoader.spawn(sample[0], self, EvolutionCutscene.stand_in(sample[0]), Transform3D(Basis(Vector3.UP, sample[2]).scaled(Vector3.ONE * float(sample[3])), sample[1]))


## Between him and whoever's limping: enamel, a brass bell, a jar of sweets, and the small print.
func _counter(stand: StaticBatch) -> void:
	stand.block(Vector3(-0.78, 0, 0.42), Vector3(0.78, 0.9, 0.8), RoomKit.paint(Color("8c9484"), 0.45), "wood", 0.015)
	stand.block(Vector3(-0.83, 0.9, 0.38), Vector3(0.83, 0.94, 0.85), RoomKit.wood(Color("9a6c48")), "wood", 0.012)
	for x: float in [-0.5, 0.0, 0.5]:
		stand.box(Vector3(x - 0.22, 0.12, 0.8), Vector3(x + 0.22, 0.8, 0.812), RoomKit.paint(Color("a4ab9a"), 0.45), 0.006)
	stand.add_arrays(MeshKit.lathe_arrays(PackedVector2Array([Vector2(0, 0), Vector2(0.045, 0), Vector2(0.045, 0.008), Vector2(0.036, 0.03), Vector2(0.012, 0.045), Vector2(0.006, 0.056), Vector2(0, 0.056)]), 20), RoomKit.brass(), Transform3D(Basis.IDENTITY, Vector3(-0.7, 0.94, 0.72)))
	stand.add_arrays(MeshKit.lathe_arrays(PackedVector2Array([Vector2(0, 0), Vector2(0.05, 0), Vector2(0.055, 0.09), Vector2(0.04, 0.11), Vector2(0.042, 0.13), Vector2(0, 0.13)]), 18), PBRMaterialLibrary.plain(Color("b05a3a"), 0.12), Transform3D(Basis.IDENTITY, Vector3(0.72, 0.94, 0.7)))
	RoomKit.poster(stand, Vector3(0.0, 0.5, 0.818), 0.0, Vector2(0.78, 0.4), PackedStringArray(["MIRACLE GEL INSOLES", "Clinically cushioned for detectives", "who leave buildings the wrong way"]), Color("d8c48a"), Color("5a1c1a"))


func buy(offer: int) -> bool:
	if not super(offer):
		return false
	match OFFERS[offer]["gear"]:
		"medkit":
			# Not a version of anything. It's a box, and he can carry two.
			CaseState.gear.erase("medkit")
			CaseState.medkits = mini(CaseState.KITS, CaseState.medkits + 1)
		"vest": CaseState.armor = CaseState.BAR
	SaveManager.save_soon()
	panel.refresh()
	return true
