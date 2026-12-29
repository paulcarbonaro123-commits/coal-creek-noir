class_name DoctorShop
extends MachinistBench
## Dr. Squip's, behind the frosted glass: things that keep a man in one piece, laid out on the same kind of tray as the machinist's. The node is on the floor where he stands, and its
## +Z is the way he faces. Tools_and_Medicine is the vault's note on him.

const KITS: int = 3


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
	stand.commit("samples")
	for sample: Array in [["medkit", Vector3(0.58, 0.87, 0.1), 0.2], ["insoles", Vector3(0.86, 0.87, 0.1), -0.3]]:
		PropLoader.spawn(sample[0], self, EvolutionCutscene.stand_in(sample[0]), Transform3D(Basis(Vector3.UP, sample[2]).scaled(Vector3.ONE * 0.8), sample[1]))


func buy(offer: int) -> bool:
	if not super(offer):
		return false
	match OFFERS[offer]["gear"]:
		"medkit":
			# Not a version of anything. It's a box, and he can carry three.
			CaseState.gear.erase("medkit")
			CaseState.medkits = mini(KITS, CaseState.medkits + 1)
		"vest": CaseState.armor = CaseState.BAR
	SaveManager.save_soon()
	panel.refresh()
	return true
