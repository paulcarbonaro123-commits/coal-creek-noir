extends Node
## Loads every script, scene, resource and shader in the project, so a parse or type error anywhere fails the run.
## godot --headless --path godot_project res://tests/load_all.tscn

const SKIP: Array[String] = [".godot", "assets"]

var _bad: int = 0
var _count: int = 0


func _ready() -> void:
	_walk("res://")
	print("load_all: %d files, %d broken" % [_count, _bad])
	get_tree().quit(1 if _bad > 0 else 0)


func _walk(folder: String) -> void:
	for file: String in DirAccess.get_files_at(folder):
		if not file.get_extension() in ["gd", "tscn", "tres", "gdshader"]:
			continue
		_count += 1
		var thing: Resource = load(folder.path_join(file))
		var fine: bool = thing != null
		if thing is GDScript:
			fine = (thing as GDScript).can_instantiate()
		if not fine:
			_bad += 1
			printerr("BROKEN ", folder.path_join(file))
	for inner: String in DirAccess.get_directories_at(folder):
		if not inner in SKIP:
			_walk(folder.path_join(inner))
