class_name MemoryType
extends Resource
## Ficha de un recuerdo de la planta: se ve al pasar de una zona a otra.

@export_multiline var text: String
@export_group("El dibujo")
## Cuánto había crecido la planta: 0 = una semilla, 1 = como ahora.
@export_range(0, 1) var growth := 0.0
## Cuánta gente tenía alrededor.
@export var people := 0
