class_name SwapCardHandler
extends RefCounted
## Dejar una carta de la mano y sacar otra. No gasta la carta ni una jugada.

var _encounters: EncounterRepository


func _init(encounters: EncounterRepository) -> void:
	_encounters = encounters


func handle(card: CardData) -> void:
	var encounter := _encounters.current
	if encounter == null or card not in encounter.hand or not encounter.can_swap():
		return
	encounter.swap(card)
	EventBus.publish(CardSwappedEvent.new(encounter.explorer_id, card))
