class_name TakeCardHandler
extends RefCounted
## Una carta recibida en plena pelea va directo a la mano.

var _encounters: EncounterRepository


func _init(encounters: EncounterRepository) -> void:
	_encounters = encounters


func handle(event: CardReceivedEvent) -> void:
	if _encounters.current != null and _encounters.current.explorer_id == event.explorer_id:
		_encounters.current.hand.append(event.card)
