class_name RooftopWatcher
extends StreetNPC
## The usher on the picture house roof. Three riddles, one after another, each with something behind a loose bit of the street. Then he pays.


func _spoken_to(_by: Howard) -> void:
	if refuses():
		return
	_wait = gap
	match CaseState.favor(favor):
		CaseState.Favor.NONE:
			CaseState.riddle = 1
			FavorBook.ask(favor, "watcher_ask")
			_recite("watcher_ask")
		CaseState.Favor.ASKED: _recite("watcher_wait")
		CaseState.Favor.READY: FavorBook.settle(favor, "watcher_done")
		_: CaseState.say("watcher_after")


## What he says first, and then the riddle Howard is on.
func _recite(first: String) -> void:
	var lines: Array[Dictionary] = LoreDB.all_lines(first)
	lines.append_array(LoreDB.all_lines("riddle_%d" % CaseState.riddle))
	CaseState.lines_queued.emit(lines)
