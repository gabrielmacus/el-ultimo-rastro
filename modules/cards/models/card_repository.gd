class_name CardRepository
extends RefCounted
## Las cartas de cada explorador, por su identificador.

var _cards: Dictionary[int, Array] = {}


## Suma un objeto: todas las cartas que da comparten su desgaste.
func add(explorer_id: int, type: CardType) -> Array[CardData]:
	var wear := WearData.new(type.uses)
	var added: Array[CardData] = []
	for i in type.copies:
		added.append(CardData.new(type, wear))
	_cards.get_or_add(explorer_id, [] as Array[CardData]).append_array(added)
	return added


func cards_of(explorer_id: int) -> Array[CardData]:
	return _cards.get(explorer_id, [] as Array[CardData])


func remove(explorer_id: int, card: CardData) -> void:
	cards_of(explorer_id).erase(card)
