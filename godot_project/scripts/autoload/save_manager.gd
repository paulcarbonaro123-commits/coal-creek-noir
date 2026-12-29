extends Node
## Howard's case, kept between nights. Autoload: SaveManager.
##
## One file of plain JSON, with a version on it. It is written beside the old one and then swapped in, and the one before is kept, so pulling the plug costs one save
## at most. A file that can't be read is left alone and the one before it is used.
## Run with `-- --fresh` to start with nothing and write nothing.

## A save has been written. The hud turns a page.
signal saved

const VERSION: int = 1
const DEFAULT_PATH: String = "user://coal_street_save.json"

var path: String = DEFAULT_PATH
## False with --fresh, and in the tests: nothing is written unless somebody asks.
var automatic: bool = true

var _due: bool = false


func _ready() -> void:
	if "--fresh" in OS.get_cmdline_user_args() or "--fresh" in OS.get_cmdline_args():
		automatic = false
	CaseState.tape_collected.connect(func(_id: String, _count: int) -> void: save_soon())
	CaseState.gear_evolved.connect(func(_gear: String, _version: int) -> void: save_soon())
	CaseState.favor_changed.connect(func(_id: String) -> void: save_soon())
	CaseState.move_learned.connect(func(_move: String) -> void: save_soon())


## At the end of this frame, once, however many things just happened.
func save_soon() -> void:
	if not automatic or _due:
		return
	_due = true
	(func() -> void:
		_due = false
		save_case()).call_deferred()


func has_save() -> bool:
	return FileAccess.file_exists(path) or FileAccess.file_exists(path + ".bak")


## Where he's standing, for when this place is built again.
func note_where() -> void:
	var howard: Howard = get_tree().get_first_node_in_group(&"howard") as Howard
	if howard != null and not SceneTravel.by_car:
		var at: Vector3 = howard.last_safe()
		CaseState.spots[CaseState.zone] = [snappedf(at.x, 0.01), snappedf(at.y, 0.01), snappedf(at.z, 0.01), snappedf(howard.rotation.y, 0.01)]


func save_case() -> bool:
	# In the middle of the opening he isn't really on Coal Street.
	if not SceneTravel.opening_for.is_empty():
		return false
	note_where()
	var file: FileAccess = FileAccess.open(path + ".new", FileAccess.WRITE)
	if file == null:
		push_warning("SaveManager: can't write %s (%s)" % [path, error_string(FileAccess.get_open_error())])
		return false
	file.store_string(JSON.stringify({"version": VERSION, "saved_at": Time.get_datetime_string_from_system(), "case": CaseState.to_save()}, "\t"))
	var written: bool = file.get_error() == OK
	file.close()
	if not written:
		return false
	var folder: DirAccess = DirAccess.open(path.get_base_dir())
	if FileAccess.file_exists(path):
		if FileAccess.file_exists(path + ".bak"):
			folder.remove(path + ".bak")
		folder.rename(path, path + ".bak")
	if folder.rename(path + ".new", path) != OK:
		return false
	saved.emit()
	return true


## Puts the last save into CaseState. The scene has to be built again afterward: see SceneTravel.arrive(). False if there is nothing to read.
func load_case() -> bool:
	for file: String in [path, path + ".bak"]:
		var found: Dictionary = _read(file)
		if not found.is_empty():
			CaseState.reset()
			CaseState.from_save(found)
			return true
	return false


## A clean sheet. The last save stays on disk as the .bak until the new case writes twice.
func new_case() -> void:
	CaseState.reset()
	if FileAccess.file_exists(path):
		var folder: DirAccess = DirAccess.open(path.get_base_dir())
		if FileAccess.file_exists(path + ".bak"):
			folder.remove(path + ".bak")
		folder.rename(path, path + ".bak")


func _read(file: String) -> Dictionary:
	if not FileAccess.file_exists(file):
		return {}
	var reader: JSON = JSON.new()
	if reader.parse(FileAccess.get_file_as_string(file)) != OK or not reader.data is Dictionary:
		push_warning("SaveManager: %s can't be read" % file)
		return {}
	var whole: Dictionary = reader.data
	if not whole.get("case") is Dictionary or int(whole.get("version", 0)) > VERSION:
		push_warning("SaveManager: %s is from a different game" % file)
		return {}
	return _brought_up_to_date(whole["case"], int(whole.get("version", 0)))


## Older saves, one step at a time. Anything a save hasn't heard of gets its starting value in CaseState.from_save().
func _brought_up_to_date(case: Dictionary, _version: int) -> Dictionary:
	return case
