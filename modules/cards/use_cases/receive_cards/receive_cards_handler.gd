class_name ReceiveCardsHandler
extends RefCounted
## Cartas que no se fabricaron entran al mazo: lo que da la planta, lo que se consigue en un lugar o al ganar.

var _cards: CardRepository


func _init(cards: CardRepository) -> void:
	_cards = cards


func handle(explorer_id: int, types: Array[CardType]) -> void:
	for type in types:
		for card in _cards.add(explorer_id, type):
			EventBus.publish(CardReceivedEvent.new(explorer_id, card))
