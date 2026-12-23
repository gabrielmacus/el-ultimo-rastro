class_name BringCardsHandler
extends RefCounted
## Cada explorador entra con las cartas de su equipo.

var _cards: CardRepository


func _init(cards: CardRepository) -> void:
	_cards = cards


func handle(event: ExplorerJoinedEvent) -> void:
	for type in event.kit.cards:
		_cards.add(event.explorer_id, type)
