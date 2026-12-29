class_name RoomTone
extends Node3D
## The small sounds of somebody being somewhere: a fork, a cup, a glass put down. One at a time, never in the same order, and only while Howard is near enough to hear them.

@export var sounds: Array[String] = ["cutlery", "cup_down", "chew", "sip"]
@export var every: float = 5.0
@export var volume_db: float = -16.0
@export var reach: float = 11.0

var _wait: float = 2.0


func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = every * randf_range(0.4, 1.7)
	var howard: Node3D = get_tree().get_first_node_in_group(&"howard") as Node3D
	if howard != null and howard.global_position.distance_to(global_position) < reach:
		SoundBank.play_at(sounds.pick_random(), global_position, volume_db, randf_range(0.9, 1.15))
