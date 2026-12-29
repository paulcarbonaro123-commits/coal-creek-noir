class_name FortuneTable
extends Interactable
## Madame Zora's table. Five scrip gets him a card and a reading. The reading is about something in town that he hasn't found, said her way. The card is his luck at the next table he sits
## down to, and she won't draw another until it's been used and some time has gone by.

const PRICE: int = 5
const CARDS: Array[String] = ["wheel", "moon", "tower"]
## The card first and then the reading, with room for one to be heard.
const BETWEEN: float = 0.2


func _ready() -> void:
	super()
	used.connect(_sit)


static func ready_again() -> bool:
	return CaseState.luck.is_empty() and CaseState.played - CaseState.read_at >= CaseState.LUCK_EVERY


func _sit(_by: Howard) -> void:
	if not ready_again():
		CaseState.say("zora_again")
		return
	if not CaseState.spend_scrip(PRICE):
		CaseState.say("zora_poor")
		return
	SoundBank.play_at("paper", global_position, -4.0, 1.3)
	var card: String = CARDS[randi() % CARDS.size()]
	CaseState.draw_card(card)
	var said: Array[Dictionary] = []
	said.append_array(LoreDB.all_lines("card_" + card))
	said.append_array(LoreDB.all_lines("read_" + _unfound()))
	CaseState.lines_queued.emit(said)
	SaveManager.save_soon()


## The first thing on her list that he hasn't been to.
func _unfound() -> String:
	var hub: Zone = Zone.of(self)
	for secret: Array in [["archive", "ArchiveDoor"], ["grate", "Tools/GrateAlley"], ["deposit", "NightDeposit"], ["tank", "Scrip/TankScrip1"]]:
		var thing: Node = hub.get_node_or_null(secret[1])
		if secret[0] == "tank":
			if thing != null and not thing.is_queued_for_deletion():
				return secret[0]
		elif thing != null and not CaseState.is_used_up(thing):
			return secret[0]
	if CaseState.favor("riddles") != CaseState.Favor.DONE:
		return "riddles"
	if CaseState.tapes_from("street") < CaseState.TAPES_PER_LEVEL:
		return "tapes"
	return "nothing"
