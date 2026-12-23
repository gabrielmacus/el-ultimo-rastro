class_name LoseGiftHandler
extends RefCounted
## La raíz que retrocede se lleva una carta de las que dio, si queda alguna: la más gastada.

var _cards: CardRepository


func _init(cards: CardRepository) -> void:
	_cards = cards


func handle(event: InfectionRecededEvent) -> void:
	var given := _cards.cards_of(event.explorer_id).filter(
		func(card: CardData) -> bool: return card.type == event.gift)
	if given.is_empty():
		return
	given.sort_custom(func(a: CardData, b: CardData) -> bool: return a.uses_left < b.uses_left)
	_cards.remove(event.explorer_id, given[0])
