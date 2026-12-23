class_name CardCraftedEvent
extends GameEvent
## Un explorador fabricó una carta.

var explorer_id: int
var recipe: RecipeType


func _init(id: int, used_recipe: RecipeType) -> void:
	explorer_id = id
	recipe = used_recipe
