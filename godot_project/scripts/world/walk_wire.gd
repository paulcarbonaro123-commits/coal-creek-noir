class_name WalkWire
extends Node3D
## A heavy cable from one high place to another, slack in the middle. Howard can walk it. An end is a perch, or an anchor with a roof behind it to step down on.

const CATCH: float = 0.75
const SPARK_EVERY: float = 4.5

var from: Vector3
var to: Vector3
var sag: float = 0.5
var from_perch: SpirePerch = null
var to_perch: SpirePerch = null
## Where he steps down at an end that has no perch.
var from_roof: Vector3
var to_roof: Vector3
var length: float = 1.0


func _ready() -> void:
	length = from.distance_to(to)
	var batch: StaticBatch = StaticBatch.new()
	add_child(batch)
	var black: Material = PBRMaterialLibrary.worn(Color("141517"), 0.6, 0.0, 0.15)
	var pieces: int = maxi(4, int(length / 1.2))
	for i: int in pieces:
		batch.bar(at(length * i / pieces), at(length * (i + 1) / pieces), 0.028, black)
	for end: Array in [[from, from_perch], [to, to_perch]]:
		if end[1] == null:
			var foot: Vector3 = end[0]
			batch.bar(foot + Vector3.DOWN * 0.1, foot + Vector3.UP * 0.16, 0.035, PBRMaterialLibrary.material("rust"))
	batch.commit("wire")
	var glint: float = SPARK_EVERY * 0.5
	while glint < length:
		ClimbSparkle.ring(self, at(glint) - Vector3.UP * 0.2, 0.16).amount = 7
		glint += SPARK_EVERY
	for end: Array in [[from, from_perch], [to, to_perch]]:
		if end[1] == null:
			ClimbSparkle.ring(self, end[0], 0.4)
	add_to_group(&"wires")


## The spot `along` meters from the `from` end.
func at(along: float) -> Vector3:
	var t: float = clampf(along / length, 0.0, 1.0)
	return from.lerp(to, t) - Vector3.UP * sag * 4.0 * t * (1.0 - t)


func heading() -> Vector3:
	return Vector3(to.x - from.x, 0.0, to.z - from.z).normalized()


func away_from(perch: SpirePerch) -> Vector3:
	return heading() if perch == from_perch else -heading()


## The closest place on it to `spot`, as meters along.
func nearest(spot: Vector3) -> float:
	var flat: Vector3 = Vector3(spot.x - from.x, 0.0, spot.z - from.z)
	var run: float = Vector2(to.x - from.x, to.z - from.z).length()
	return clampf(flat.dot(heading()) / run, 0.0, 1.0) * length
