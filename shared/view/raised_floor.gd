class_name RaisedFloor
extends Node2D
## Una superficie elevada en el mapa. Solo dice cuánto más arriba se dibuja al que está encima; para las reglas, sigue en
## el mismo lugar.

const ALL := &"raised_floors"

var ground: RaisedGround


func _ready() -> void:
	add_to_group(ALL)


## Cuántos píxeles más arriba que el piso se está en ese lugar.
static func height_at(tree: SceneTree, place: Vector2) -> float:
	for raised: RaisedFloor in tree.get_nodes_in_group(ALL):
		var height := raised.ground.height_at(IsoProjection.to_world(place - raised.global_position))
		if height > 0:
			return IsoProjection.rise(height)
	return 0.0
