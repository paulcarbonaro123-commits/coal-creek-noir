class_name BrassDiceLogic
extends RefCounted
## Four-five-six on paper: what three dice are worth, and who takes the brass. The dice themselves are real, and this only reads them.

enum Result { WIN, LOSE, TIE }

const STAKES: Array[int] = [5, 15, 30]
const PAYOUT: int = 2
const FOUR_FIVE_SIX: int = 100
const TRIPLES: int = 20
const NOTHING: int = 0
const ONE_TWO_THREE: int = -1
## The way each face points when the die is at rest, for 1 to 6. Opposite sides add up to seven.
const FACES: Array[Vector3] = [Vector3.UP, Vector3.BACK, Vector3.RIGHT, Vector3.LEFT, Vector3.FORWARD, Vector3.DOWN]
const PIPS: Array[Array] = [
	[Vector2.ZERO], [Vector2(-1, -1), Vector2(1, 1)], [Vector2(-1, -1), Vector2.ZERO, Vector2(1, 1)], [Vector2(-1, -1), Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1)],
	[Vector2(-1, -1), Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2.ZERO], [Vector2(-1, -1), Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, 0), Vector2(1, 0)],
]


## 4-5-6 beats everything, then triples, then a pair and the odd die as the point. 1-2-3 loses on the spot, and anything else is thrown again.
static func worth(dice: Array[int]) -> int:
	var d: Array[int] = dice.duplicate()
	d.sort()
	if d == [4, 5, 6]:
		return FOUR_FIVE_SIX
	if d == [1, 2, 3]:
		return ONE_TWO_THREE
	if d[0] == d[2]:
		return TRIPLES + d[0]
	if d[0] == d[1]:
		return d[2]
	if d[1] == d[2]:
		return d[0]
	return NOTHING


## Thrown in one: no need for the other man to pick up the cup.
static func is_over(his: int) -> bool:
	return his == FOUR_FIVE_SIX or his == ONE_TWO_THREE


static func settle(his: int, shooters: int) -> Result:
	if his == shooters:
		return Result.TIE
	return Result.WIN if his > shooters else Result.LOSE


## What comes back across the crate. On a tie the stake does, or double if he has been told that the shooter pays those.
static func pays(stake: int, result: Result, knows: bool) -> int:
	match result:
		Result.WIN: return stake * PAYOUT
		Result.TIE: return stake * PAYOUT if knows else stake
	return 0


## Which number is on top, and how flat it lies (1 is flat).
static func read(basis: Basis) -> Vector2:
	var best: Vector2 = Vector2(0, -1)
	for i: int in FACES.size():
		var up: float = (basis * FACES[i]).normalized().y
		if up > best.y:
			best = Vector2(i + 1, up)
	return best
