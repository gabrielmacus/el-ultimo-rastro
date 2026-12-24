class_name TribeType
extends Resource
## Ficha de una tribu.

## En plural: "Los Odrakai".
@export var display_name: String
@export var bond := Bond.Kind.HIDES
## Uno de ellos, si hay que pelear. También dice a qué velocidad camina y hasta dónde ve.
@export var fighter: AnimalType
## Lo que se puede hacer al hablar con uno que anda por el mapa.
@export var meeting: PlaceType
## Su aldea, cuando la zona es de ellos.
@export var village: PlaceType
@export_group("Cómo se los reconoce")
@export var cloth := Color.WHITE
@export var feathers := Color.WHITE


## Si alguno de ellos puede dar algo que achica la infección.
func has_cure() -> bool:
	return cure() != null


## Eso que dan, o null.
func cure() -> ResourceType:
	for option in meeting.options if meeting != null else ([] as Array[PlaceOption]):
		for outcome in option.outcomes:
			for resource in outcome.resources:
				if resource.cures_infection:
					return resource
	return null
