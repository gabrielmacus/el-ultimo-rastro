class_name MemoryType
extends Resource
## Ficha de un recuerdo de la planta: se ve al pasar de una zona a otra.

@export_multiline var text: String
## Su dibujo. Es la ruta: se carga al mostrarlo.
@export_file("*.png") var picture: String
