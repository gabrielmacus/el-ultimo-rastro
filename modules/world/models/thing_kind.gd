class_name ThingKind
extends Resource
## Ficha de algo que el mapa reparte solo (árboles, rocas, plantas): dónde aparece y cuánto.

@export var id: StringName
## Probabilidad de que haya una en cada metro cuadrado, según el terreno.
@export var chances: Dictionary[Terrain.Kind, float] = {}
## Metros libres hasta la cosa más cercana.
@export var spacing := 1.0
## Solo en las orillas: pegada a un lugar por donde se camina.
@export var only_on_shore := false
@export_group("Lugares únicos")
## Si es mayor que 0, hay exactamente esta cantidad, escondidas en cualquier lado donde se camine.
@export var amount := 0
## Metros mínimos hasta el comienzo.
@export var far_from_start := 0.0
## Metros a su alrededor donde no crece nada.
@export var clearing := 0.0
