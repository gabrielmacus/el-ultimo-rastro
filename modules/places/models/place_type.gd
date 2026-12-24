class_name PlaceType
extends Resource
## Ficha de un lugar del mapa: qué se encuentra y qué se puede hacer ahí.

@export var id: StringName
@export var display_name: String
## Lo que dice el cartel: "Hablar con un odrakai". Con alguien con nombre no hace falta.
@export var verb: String
@export_multiline var text: String
## Si los que cuidan a la planta lo vigilan. Entonces no se gasta hasta que se pasa.
@export var is_guarded := false
## Lo que se lee cuando ya no queda nadie vigilando.
@export_multiline var text_alone: String
@export var options: Array[PlaceOption] = []
@export_group("Si vive gente")
## Entonces no se gasta: se puede volver, y cada opción se elige una vez por lugar.
@export var is_lived_in := false
## Lo que se lee al volver, según lo que recuerdan (`Remember` de lo que pasó). Vale lo último de la lista que haya pasado.
@export var again: Dictionary[StringName, String] = {}
## No se deja ver nadie hasta que recuerden esto. Vacío = se los ve siempre.
@export var hides_until: StringName
@export_group("")
## Con quién se está, si es alguien con nombre.
@export var person: PersonType
## Lo que intercambia la gente de ahí. En cada mapa ofrece algunos. Vacío = no hay con quién.
@export var trades: Array[TradeType] = []
