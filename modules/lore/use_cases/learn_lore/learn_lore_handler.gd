class_name LearnLoreHandler
extends RefCounted
## Le enseñaron algo en un lugar. Se aprende una sola vez.

var _lores: LoreRepository


func _init(lores: LoreRepository) -> void:
	_lores = lores


func handle(event: OptionChosenEvent) -> void:
	if _lores.knows(event.explorer_id, event.outcome.lore):
		return
	_lores.add(event.explorer_id, event.outcome.lore)
	EventBus.publish(LoreLearnedEvent.new(event.explorer_id, event.outcome.lore))
