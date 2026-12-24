class_name AreaType
extends Resource
## Ficha de un tipo de rincón de la zona (un claro, selva cerrada...): cómo es el piso, qué hay de más y qué se encuentra.

@export var id: StringName
## Cuánto sale, comparado con los demás. 0 = solo donde lo pide otra cosa.
@export var weight := 1.0
## Qué parte del piso es pasto alto, de 0 a 1.
@export_range(0, 1) var tall_grass := 0.4
## Cuántas veces más (o menos) hay de cada cosa. Lo que no está vale 1.
@export var plenty: Dictionary[ThingKind, float] = {}
## Qué lugares únicos pueden estar acá.
@export var hosts: Array[ThingKind] = []
## Solo en los rincones que dan al río.
@export var by_water := false
## Metros de senderos pisados que salen de acá: donde vive gente, se nota antes de llegar.
@export var trodden := 0
## Si acá puede empezar el explorador.
@export var can_start := false
## Si conviene que quede de paso, entre el comienzo y la salida.
@export var is_on_the_way := false
## Si es donde está la salida, lejos del comienzo. Hay uno solo.
@export var is_far_end := false
## Si va en el rincón que queda a trasmano: lejos del comienzo y de la salida, y no de paso. Ahí está lo que hace falta para seguir.
@export var is_aside := false
