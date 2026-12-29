class_name LaserHackLogic
extends RefCounted
## Rings of mirrors round a lamp. Each ring has gates in it, and a beam gets as far as the first ring without one in the way. When every beam reaches the rim, the lock lets go.
## Every lock is made solved and then turned out of true, so there is always a way back.

const STEPS: int = 12
## Where the beams go, by lock. A harder one has three, and its rings are geared: turning one takes the next one round the other way.
const BEAMS: Array[Array] = [[0, 5], [0, 3, 7]]
## Gates that lead nowhere, one set for each ring.
const DECOYS: Array[Array] = [[2, 9], [7, 10], [4, 8]]
const RINGS: int = 3

var level: int = 0
var beams: Array[int] = []
## How far each ring is from true, in twelfths of a turn.
var turned: Array[int] = [0, 0, 0]
var gates: Array[Array] = []

var _random: RandomNumberGenerator = RandomNumberGenerator.new()


func _init(hardness: int, seeded: int = -1) -> void:
	level = clampi(hardness, 0, BEAMS.size() - 1)
	beams.assign(BEAMS[level])
	if seeded >= 0:
		_random.seed = seeded
	for ring: int in RINGS:
		var open: Array[int] = beams.duplicate()
		for extra: int in DECOYS[ring]:
			if not open.has(extra):
				open.append(extra)
		gates.append(open)
	shuffle()


func shuffle() -> void:
	turned = [0, 0, 0]
	while is_open() or lit() == beams.size() - 1:
		for i: int in 9:
			turn(_random.randi_range(0, RINGS - 1), 1 if _random.randf() < 0.5 else -1)


func turn(ring: int, by: int) -> void:
	turned[ring] = posmod(turned[ring] + by, STEPS)
	if level > 0 and ring + 1 < RINGS:
		turned[ring + 1] = posmod(turned[ring + 1] - by, STEPS)


func passes(ring: int, beam: int) -> bool:
	return gates[ring].has(posmod(beam - turned[ring], STEPS))


## How many rings a beam gets through. All of them means it's home.
func reach(beam: int) -> int:
	for ring: int in RINGS:
		if not passes(ring, beam):
			return ring
	return RINGS


func lit() -> int:
	return beams.filter(func(beam: int) -> bool: return reach(beam) == RINGS).size()


func is_open() -> bool:
	return lit() == beams.size()


## The fewest turns that open it, as [ring, by] in order. For the tests, and for proving there is one.
func way_out() -> Array[Array]:
	var start: Array[int] = turned.duplicate()
	var seen: Dictionary[int, Array] = {_key(start): []}
	var queue: Array[Array] = [start]
	while not queue.is_empty():
		var now: Array[int] = []
		now.assign(queue.pop_front())
		turned = now.duplicate()
		var so_far: Array = seen[_key(now)]
		if is_open():
			turned = start
			var out: Array[Array] = []
			out.assign(so_far)
			return out
		for ring: int in RINGS:
			for by: int in [1, -1]:
				turned = now.duplicate()
				turn(ring, by)
				if not seen.has(_key(turned)):
					seen[_key(turned)] = so_far + [[ring, by]]
					queue.append(turned.duplicate())
	turned = start
	return []


static func _key(at: Array[int]) -> int:
	return at[0] * 144 + at[1] * 12 + at[2]
