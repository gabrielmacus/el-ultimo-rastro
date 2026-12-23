class_name CraftCardHandler
extends RefCounted
## Fabricar una carta: solo en el campamento y si alcanzan los recursos.

var _cards: CardRepository
var _has_resources: HasResourcesHandler
var _is_camping: IsCampingHandler


func _init(cards: CardRepository, has_resources: HasResourcesHandler, is_camping: IsCampingHandler) -> void:
	_cards = cards
	_has_resources = has_resources
	_is_camping = is_camping


func handle(explorer_id: int, recipe: RecipeType) -> void:
	if not _is_camping.handle() or not _has_resources.handle(recipe.ingredients):
		return
	_cards.add(explorer_id, recipe.card)
	EventBus.publish(CardCraftedEvent.new(explorer_id, recipe))
