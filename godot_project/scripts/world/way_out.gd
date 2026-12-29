class_name WayOut
extends Node3D
## The door of Howard's car, the sign at the Route 17 stop, or the door of the station. E opens the map, if there's anywhere to go.


func _ready() -> void:
	Interactable.ball(self, 0.45).used.connect(_used)


func _used(_by: Howard) -> void:
	var zone: Zone = owner as Zone
	if zone == null:
		return
	if zone is Precinct:
		zone.drive_to("marrow_creek")
		return
	if zone.id() == "marrow_creek" and not CaseState.road_is_open():
		CaseState.say("car_shut")
		return
	zone.map.toggle()
