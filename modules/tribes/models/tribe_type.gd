class_name TribeType
extends Resource
## Ficha de una tribu.

## En plural: "Los Cuidadores".
@export var display_name: String
@export var bond := Bond.Kind.HIDES
## Uno de ellos, si hay que pelear. También dice a qué velocidad camina y hasta dónde ve.
@export var fighter: AnimalType
## Lo que se puede hacer al hablar con uno que anda por el mapa.
@export var meeting: PlaceType
@export_group("Cómo se los reconoce")
@export var cloth := Color.WHITE
@export var feathers := Color.WHITE
