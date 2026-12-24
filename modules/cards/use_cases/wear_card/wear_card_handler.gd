class_name WearCardHandler
extends RefCounted
## Jugar una carta la gasta. La que se queda sin usos y no tiene arreglo sale del mazo.

var _cards: CardRepository


func _init(cards: CardRepository) -> void:
	_cards = cards


func handle(event: CardPlayedEvent) -> void:
	if event.card.type.uses == 0:
		return
	var was_worn := event.card.is_worn_out()
	event.card.wear.uses_left = maxi(0, event.card.uses_left - 1)
	if event.card.is_lost():
		_cards.remove(event.explorer_id, event.card)
	elif event.card.is_worn_out() and not was_worn:
		EventBus.publish(CardWornOutEvent.new(event.explorer_id, event.card))
