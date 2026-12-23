class_name Terrain
extends RefCounted
## Qué hay en el piso de cada metro cuadrado. El orden es el de los tiles en la imagen.

enum Kind { GRASS, TALL_GRASS, DIRT, WATER, THICKET }


static func is_walkable(kind: Kind) -> bool:
	return kind != Kind.WATER and kind != Kind.THICKET
