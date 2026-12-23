class_name GetCardsHandler
extends RefCounted
## Consulta: las cartas que lleva un explorador.

var _cards: CardRepository


func _init(cards: CardRepository) -> void:
	_cards = cards


func handle(explorer_id: int) -> Array[CardData]:
	return _cards.cards_of(explorer_id)
