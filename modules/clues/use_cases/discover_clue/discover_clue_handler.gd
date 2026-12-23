class_name DiscoverClueHandler
extends RefCounted
## Lo que se eligió en un lugar puede dejar una pista.

var _clues: ClueRepository
var _next_clue: NextClueHandler


func _init(clues: ClueRepository, next_clue: NextClueHandler) -> void:
	_clues = clues
	_next_clue = next_clue


func handle(event: OptionChosenEvent) -> void:
	var clue := _next_clue.handle(event.outcome.clues)
	if clue == null:
		return
	_clues.found.append(clue)
	EventBus.publish(ClueFoundEvent.new(event.explorer_id, clue))
