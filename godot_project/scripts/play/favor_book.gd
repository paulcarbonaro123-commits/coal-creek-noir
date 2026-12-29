class_name FavorBook
extends RefCounted
## What each street favor pays. The words are in the vault, and the state of each one is in CaseState. Prices are tuning, not story.
## Every favor is optional, and each reward is a thing or a kindness: Stan's word at the bench, Luther's count on the map, Devin's tip about the dice.

const PAY: Dictionary[String, int] = {"snowblower": 15, "manifest": 12, "drop": 12, "live": 15, "riddles": 20, "lantern": 14, "hatchet": 14, "tube": 16, "book": 14, "hubcap": 12}
## Something to keep, for the two that hand one over.
const GIFTS: Dictionary[String, String] = {"live": "battery", "riddles": "loupe", "book": "bypass_pick", "hubcap": "bolt_cutters"}


static func ask(id: String, lines: String) -> void:
	CaseState.say_all(lines)
	CaseState.set_favor(id, CaseState.Favor.READY if CaseState.found.has(id) else CaseState.Favor.ASKED)
	SoundBank.play_flat("paper", -16.0, 1.3)


static func settle(id: String, lines: String) -> void:
	CaseState.say_all(lines)
	CaseState.set_favor(id, CaseState.Favor.DONE)
	CaseState.earn(PAY[id])
	SoundBank.play_flat("coin", -6.0)
	if GIFTS.has(id):
		CaseState.evolve(GIFTS[id])


## What Howard has written in the margin of the map: [title, who, note], for whatever is open.
static func margin() -> Array[PackedStringArray]:
	var out: Array[PackedStringArray] = []
	for id: String in LoreDB.favors:
		var stage: CaseState.Favor = CaseState.favor(id)
		if stage != CaseState.Favor.ASKED and stage != CaseState.Favor.READY:
			continue
		var words: Dictionary = LoreDB.favors[id]
		var note: String = words["ready" if stage == CaseState.Favor.READY else "asked"]
		if id == "riddles" and stage == CaseState.Favor.ASKED:
			note = LoreDB.all_lines("riddle_%d" % CaseState.riddle)[0]["text"]
		out.append(PackedStringArray([words["title"], words["who"], note]))
	return out
