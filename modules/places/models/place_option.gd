class_name PlaceOption
extends Resource
## Algo que se puede hacer en un lugar: lo que cuesta seguro y lo que puede pasar.

enum Watch { ANY, WATCHED, ALONE }
enum Hour { ANY, DAY, NIGHT }

@export var text: String
@export_group("Lo que cuesta")
@export var resources: Dictionary[ResourceType, int] = {}
@export var energy := 0
@export var minutes := 0
## Cómo lo tiene que recibir la tribu de ahí, por lo menos. Lo que piden los que confían del todo no se ve hasta entonces.
@export var least := Attitude.Kind.HOSTILE
## Y como mucho: a un amigo no se le roba. Más allá, la opción no se ve.
@export var most := Attitude.Kind.KIN
## Hay que saber dónde está la ruina de la zona.
@export var needs_ruin := false
## Cuánta confianza se tiene que haber ganado por lo que hizo, sin contar la primera impresión.
@export var earned := 0
## Solo si alguien vigila el lugar, o solo si no.
@export var watch := Watch.ANY
@export var hour := Hour.ANY
## Solo si la gente recuerda esto, o solo si no. Vale también en otra aldea de los mismos.
@export var after: StringName
@export var unless: StringName
@export_group("Lo que puede pasar")
## Si se dice antes de elegir lo que se va a ganar. En una historia, mejor que no.
@export var tells_gains := true
## Pasa una sola. Con más de una, no se sabe cuál.
@export var outcomes: Array[PlaceOutcome] = []


func is_risky() -> bool:
	return outcomes.size() > 1
