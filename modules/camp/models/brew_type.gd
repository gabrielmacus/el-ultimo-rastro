class_name BrewType
extends Resource
## Algo que se prepara en la fogata y se guarda, si se sabe cómo.

@export var gives: ResourceType
@export var ingredients: Dictionary[ResourceType, int] = {}
## Lo que hay que haber aprendido.
@export var lore := Lore.Kind.NONE
