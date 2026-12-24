class_name PlaceType
extends Resource
## Ficha de un lugar del mapa: qué se encuentra y qué se puede hacer ahí.

@export var id: StringName
@export var display_name: String
## Lo que dice el cartel: "Hablar con un cuidador". Con alguien con nombre no hace falta.
@export var verb: String
@export_multiline var text: String
@export var options: Array[PlaceOption] = []
## Con quién se está, si es alguien con nombre.
@export var person: PersonType
## Lo que intercambia la gente de ahí. En cada mapa ofrece algunos. Vacío = no hay con quién.
@export var trades: Array[TradeType] = []
