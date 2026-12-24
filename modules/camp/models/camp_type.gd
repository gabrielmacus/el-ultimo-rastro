class_name CampType
extends Resource
## Ficha del campamento: cuánto lleva armarlo, qué cuesta la fogata de cada noche y cuánto se descansa con ella y sin ella.

## Cuántos minutos del día lleva armarlo.
@export var pitch_minutes := 90
@export var fire_cost: Dictionary[ResourceType, int] = {}
## Lo que se puede cocinar en la fogata.
@export var cooks: Array[ResourceType] = []
## Lo que se puede preparar en la fogata, si se sabe cómo.
@export var brews: Array[BrewType] = []
@export_group("Energía al dormir")
@export var sleep_with_fire := 100
@export var sleep_without_fire := 50
@export_group("Energía por hora de descanso")
@export var rest_with_fire := 10
@export var rest_without_fire := 5
