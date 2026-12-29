class_name PublicPeace
extends Node
## What the station thinks of a loud gun on a street that people live on. A few seconds after the last shot the Captain rings, and ten scrip comes off him whether he
## answers or not. She gets shorter with him every time, and cools off if he behaves. The suppressed one never gets her on the phone, and neither does a room that nobody admits to renting.

## She lets him finish.
const RINGS_AFTER: float = 3.5
## For each call, however many shots it was about.
const FINE: int = 10
## One off for this long without a sound.
const COOLS: float = 240.0

var zone: Zone
## Loud ones since she last rang.
var shots: int = 0

var _wait: float = 0.0
var _calm: float = 0.0


func watch(place: Zone) -> void:
	zone = place


func _ready() -> void:
	CaseState.gunfire.connect(_on_gunfire)


func _on_gunfire(at: Vector3, _radius: float, quiet: bool) -> void:
	if quiet or not zone.is_public(at):
		return
	shots += 1
	CaseState.public_shots_fired += 1
	_wait = RINGS_AFTER
	_calm = 0.0


func _process(delta: float) -> void:
	_calm += delta
	if _calm > COOLS and CaseState.precinct_heat > 0:
		_calm = 0.0
		CaseState.precinct_heat -= 1
	if shots == 0:
		return
	_wait -= delta
	if _wait <= 0.0 and not zone.howard.is_busy() and not zone.phone.is_open():
		ring()


func ring() -> void:
	var owed: int = mini(CaseState.scrip, FINE)
	shots = 0
	CaseState.precinct_heat = mini(int(LoreDB.ledger("heat_most")), CaseState.precinct_heat + 1)
	zone.phone.ring("reprimand_%d" % clampi(CaseState.precinct_heat, 1, 3))
	if owed > 0:
		CaseState.add_scrip(-owed)
	CaseState.fined += owed
	SaveManager.save_soon()
