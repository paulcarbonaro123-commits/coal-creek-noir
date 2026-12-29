class_name StreetHeat
extends Node
## Nerves. A gun with nothing on the end of it goes off within earshot, and for a while afterwards whoever this belongs to is not doing business.

## `fresh` is false if they were still getting over the last one.
signal startled(at: Vector3, fresh: bool)

const COOLS: float = 14.0

var left: float = 0.0

var _host: Node3D


static func watch(host: Node3D) -> StreetHeat:
	var out: StreetHeat = StreetHeat.new()
	out._host = host
	host.add_child(out)
	return out


func _ready() -> void:
	CaseState.gunfire.connect(_on_gunfire)


func is_hot() -> bool:
	return left > 0.0


func _process(delta: float) -> void:
	left = maxf(0.0, left - delta)


func _on_gunfire(at: Vector3, radius: float, quiet: bool) -> void:
	if quiet or not CaseState.carries(at, _host.global_position, radius):
		return
	var fresh: bool = not is_hot()
	left = COOLS
	startled.emit(at, fresh)
