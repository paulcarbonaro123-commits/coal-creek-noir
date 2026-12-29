@tool
extends EditorPlugin
## Godot 4.8 streams only textures brought in by the "Streamed Texture" importer, and new images get the ordinary one.
## This moves everything under assets/textures/ and the props' own textures (Godot lifts them out of a .glb) across as soon as it has been imported, and marks normal maps as normal maps.

const FOLDERS: Array[String] = ["res://assets/textures/", "res://assets/models/props/"]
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
		fresh.set_value("params", "compress/normal_map", 1 if _is_normal(path) else 0)
		fresh.save(path + ".import")
		moved.append(path)
	if moved.is_empty():
		return
	_working = true
	EditorInterface.get_resource_filesystem().reimport_files(moved)
	_working = false
	print("Streamed PBR textures: %d moved to the streaming importer" % moved.size())


## By its name, or, for revolver_v1_5.png, by asking revolver_v1.glb what its picture number 5 is for.
func _is_normal(path: String) -> bool:
	var name: String = path.get_file().get_basename()
	if name.to_lower().contains("normal") or name.to_lower().contains("nor_gl"):
		return true
	var cut: int = name.rfind("_")
	var model: String = path.get_base_dir().path_join(name.left(maxi(cut, 0)) + ".glb")
	if cut < 1 or not name.substr(cut + 1).is_valid_int() or not FileAccess.file_exists(model):
		return false
	var file: FileAccess = FileAccess.open(model, FileAccess.READ)
	file.seek(12)
	var length: int = file.get_32()
	file.seek(20)
	var parsed: Variant = JSON.parse_string(file.get_buffer(length).get_string_from_utf8())
	if not parsed is Dictionary:
		return false
	var gltf: Dictionary = parsed
	for material: Dictionary in gltf.get("materials", []):
		if material.has("normalTexture"):
			var texture: Dictionary = gltf["textures"][int(material["normalTexture"]["index"])]
			if int(texture.get("source", -1)) == name.substr(cut + 1).to_int():
				return true
	return false
