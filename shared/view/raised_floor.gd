class_name RaisedFloor
extends Node2D
## Una superficie más alta que el piso, a la que se sube caminando: una plataforma, un escalón ancho. Solo cambia dónde se
## dibuja al que está encima; para las reglas, sigue en el mismo lugar.

const ALL := &"raised_floors"

## El borde, en píxeles desde este nodo, medido en el piso.
@export var outline := PackedVector2Array()
## Cuánto sube, en píxeles.
@export var height := 8.0


func _ready() -> void:
	add_to_group(ALL)


## Cuánto más arriba que el piso se está en ese lugar.
static func height_at(tree: SceneTree, place: Vector2) -> float:
	for raised: RaisedFloor in tree.get_nodes_in_group(ALL):
		if Geometry2D.is_point_in_polygon(place - raised.global_position, raised.outline):
			return raised.height
	return 0.0
