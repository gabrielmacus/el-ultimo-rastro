class_name SolidSpot
extends ObstacleView
## Un obstáculo redondo donde esté el nodo: para lo que se agrega a mano en una escena del mapa.

const SIDES := 8

## Metros.
@export var radius := 0.35


func _ready() -> void:
	var outline := PackedVector2Array()
	for i in SIDES:
		outline.append(IsoProjection.to_world(global_position) + Vector2.from_angle(TAU * i / SIDES) * radius)
	outlines = [outline]
	super()
