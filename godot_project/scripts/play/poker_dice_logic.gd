class_name PokerDiceLogic
extends RefCounted
## Poker with five dice, on paper: what a throw is, and what the card on the tailgate says it's worth.

enum Hand { NOTHING, PAIR, TWO_PAIR, THREE, FULL, FOUR, FIVE }

const STAKES: Array[int] = [5, 10, 20]
## What comes back for each one staked. A pair is the fare home. Played perfectly, the house keeps about
## a fortieth. The test works it out from every throw there is.
const PAYS: Array[float] = [0.0, 0.2, 0.6, 1.0, 1.4, 2.0, 8.0]
const NAMES: Array[String] = ["NOTHING", "A PAIR", "TWO PAIR", "THREE OF A KIND", "FULL HOUSE", "FOUR OF A KIND", "FIVE OF A KIND"]
## The end of what the dealer says: tailgate_pair.
const LINES: Array[String] = ["nothing", "pair", "two_pair", "three", "full", "four", "five"]


static func read(dice: Array[int]) -> Hand:
	var counts: Array[int] = [0, 0, 0, 0, 0, 0]
	for face: int in dice:
		counts[face - 1] += 1
	counts.sort()
	counts.reverse()
	match counts[0]:
		5: return Hand.FIVE
		4: return Hand.FOUR
		3: return Hand.FULL if counts[1] == 2 else Hand.THREE
		2: return Hand.TWO_PAIR if counts[1] == 2 else Hand.PAIR
	return Hand.NOTHING


static func pays(stake: int, hand: Hand) -> int:
	return int(roundf(stake * PAYS[hand]))


## Which ones a sensible man keeps: whatever there's more than one of.
static func worth_keeping(dice: Array[int]) -> Array[bool]:
	var out: Array[bool] = []
	for face: int in dice:
		out.append(dice.count(face) > 1)
	return out
