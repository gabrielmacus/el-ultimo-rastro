class_name SolidBase
extends Resource
## Lo que un dibujo apoya en el piso y no se atraviesa: uno o varios contornos, en metros desde donde se apoya.
## Salen del dibujo, con `comfy/herramientas/bases.py`.

@export var outlines: Array[PackedVector2Array] = []
