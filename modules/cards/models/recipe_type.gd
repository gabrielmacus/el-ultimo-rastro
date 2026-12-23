class_name RecipeType
extends Resource
## Ficha de una receta: qué carta sale y con qué se hace.

@export var card: CardType
@export var ingredients: Dictionary[ResourceType, int] = {}
