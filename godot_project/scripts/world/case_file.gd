class_name CaseFile
extends Interactable
## The maroon folder on the assignment desk, with a photograph clipped to it. He picks it up once.

signal taken

var _folder: Node3D


func _ready() -> void:
	reach_radius = 0.34
	super()
	_folder = Node3D.new()
	add_child(_folder)
	var maroon: Material = PBRMaterialLibrary.worn(Color("4c0f18"), 0.8, 0.0, 0.3)
	for piece: Array in [[Vector3(0.24, 0.004, 0.32), Vector3(0, 0.002, 0), 0.0, maroon], [Vector3(0.215, 0.012, 0.29), Vector3(0.004, 0.01, 0.004), 0.03, PBRMaterialLibrary.plain(Color("d8d2be"), 0.95)],
			[Vector3(0.24, 0.004, 0.32), Vector3(0, 0.018, 0), -0.02, maroon], [Vector3(0.09, 0.002, 0.07), Vector3(0.05, 0.021, -0.09), 0.12, PBRMaterialLibrary.plain(Color("26221f"), 0.25)]]:
		_folder.add_child(MeshKit.instance(MeshKit.box(piece[0], 0.0), piece[3], piece[1], Vector3(0, piece[2], 0)))
	var tab: Label3D = RoomKit.words(_folder, "TUNN, A.", Vector3(-0.03, 0.0215, 0.08), 0.0, 0.034, Color("e6d8b8"))
	tab.rotation = Vector3(-PI * 0.5, 0, 0)
	if CaseState.marks.has("dossier"):
		_folder.visible = false
		enabled = false
	used.connect(_pick_up)


func _pick_up(_by: Howard) -> void:
	enabled = false
	_folder.visible = false
	SoundBank.play_flat("paper", -6.0, 0.9)
	CaseState.mark("dossier")
	taken.emit()
