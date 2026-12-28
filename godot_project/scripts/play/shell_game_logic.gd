class_name ShellGameLogic
extends RefCounted
## Three cups and a pea, on paper. The shuffle is honest: follow the right cup and it is the right cup. No scenes, so it can be tested.

const CUPS: int = 3
const PAYOUT: int = 2
const WINS_TO_RISE: int = 2
## A feint is a wrist that starts a swap and thinks better of it.
const TIERS: Array[Dictionary] = [
	{"swaps": 5, "seconds": 0.55, "feints": 0, "most": 5},
	{"swaps": 8, "seconds": 0.38, "feints": 2, "most": 10},
	{"swaps": 12, "seconds": 0.26, "feints": 4, "most": 25},
]

var tier: int = 0
var streak: int = 0
var wager: int = 0
var pea_cup: int = 0
## Which place on the table each cup is standing in.
var places: Array[int] = [0, 1, 2]
var in_play: bool = false

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _init(rng_seed: int = -1) -> void:
	if rng_seed >= 0:
		_rng.seed = rng_seed
	else:
		_rng.randomize()


func most_allowed(purse: int) -> int:
	return mini(purse, TIERS[tier]["most"])


## Hides the pea and works out the whole shuffle: a list of { a, b, feint, seconds }, where a and b are cups.
func deal(stake: int) -> Array[Dictionary]:
	wager = stake
	in_play = true
	places = [0, 1, 2]
	pea_cup = _rng.randi_range(0, CUPS - 1)
	var spec: Dictionary = TIERS[tier]
	var kinds: Array[bool] = []
	for i: int in int(spec["swaps"]):
		kinds.append(false)
	for i: int in int(spec["feints"]):
		kinds.insert(_rng.randi_range(1, kinds.size()), true)
	var moves: Array[Dictionary] = []
	for feint: bool in kinds:
		var a: int = _rng.randi_range(0, CUPS - 1)
		var b: int = (a + _rng.randi_range(1, CUPS - 1)) % CUPS
		moves.append({"a": a, "b": b, "feint": feint, "seconds": spec["seconds"]})
	return moves


func swap(a: int, b: int) -> void:
	var held: int = places[a]
	places[a] = places[b]
	places[b] = held


## Settles up. Returns what comes back across the table: twice the wager, or nothing.
func pick(cup: int) -> int:
	in_play = false
	if cup != pea_cup:
		streak = 0
		tier = maxi(0, tier - 1)
		return 0
	streak += 1
	if streak >= WINS_TO_RISE and tier < TIERS.size() - 1:
		tier += 1
		streak = 0
	return wager * PAYOUT
