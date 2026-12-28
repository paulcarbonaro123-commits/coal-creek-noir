@tool
extends EditorPlugin
## Godot 4.8 streams only textures brought in by the "Streamed Texture" importer, and new images get the ordinary one.
## This moves everything under assets/textures/ and the props' own textures across as soon as it has been imported, and marks normal maps as normal maps.

const FOLDERS: Array[String] = ["res://assets/textures/", "res://assets/models/props/textures/"]
const PLAIN: String = "texture"
const STREAMED: String = "streamed_texture_2d"

var _working: bool = false


func _enter_tree() -> void:
	var files: EditorFileSystem = EditorInterface.get_resource_filesystem()
	files.resources_reimported.connect(_on_reimported)
	files.filesystem_changed.connect(_sweep)


func _exit_tree() -> void:
	var files: EditorFileSystem = EditorInterface.get_resource_filesystem()
	files.resources_reimported.disconnect(_on_reimported)
	files.filesystem_changed.disconnect(_sweep)


func _on_reimported(paths: PackedStringArray) -> void:
	_convert.call_deferred(paths)


func _sweep() -> void:
	var paths: PackedStringArray = PackedStringArray()
	for folder: String in FOLDERS:
		_collect(folder, paths)
	_convert.call_deferred(paths)


func _collect(folder: String, into: PackedStringArray) -> void:
	for file: String in DirAccess.get_files_at(folder):
		if file.ends_with(".import"):
			into.append(folder + file.trim_suffix(".import"))
	for inner: String in DirAccess.get_directories_at(folder):
		_collect(folder + inner + "/", into)


func _convert(paths: PackedStringArray) -> void:
	if _working:
		return
	var moved: PackedStringArray = PackedStringArray()
	for path: String in paths:
		if not FOLDERS.any(func(folder: String) -> bool: return path.begins_with(folder)):
			continue
		var settings: ConfigFile = ConfigFile.new()
		if settings.load(path + ".import") != OK or settings.get_value("remap", "importer", "") != PLAIN:
			continue
		var fresh: ConfigFile = ConfigFile.new()
		fresh.set_value("remap", "importer", STREAMED)
		# Models already point at this texture by its uid, so it has to stay the same one.
		if settings.has_section_key("remap", "uid"):
			fresh.set_value("remap", "uid", settings.get_value("remap", "uid"))
		var name: String = path.get_file().to_lower()
		fresh.set_value("params", "compress/normal_map", 1 if name.contains("normal") or name.contains("nor_gl") else 0)
		fresh.save(path + ".import")
		moved.append(path)
	if moved.is_empty():
		return
	_working = true
	EditorInterface.get_resource_filesystem().reimport_files(moved)
	_working = false
	print("Streamed PBR textures: %d moved to the streaming importer" % moved.size())
