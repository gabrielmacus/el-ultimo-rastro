@tool
class_name ObstacleView
extends StaticBody2D
## Algo que no se atraviesa (un árbol, una roca). Choca por su base, en metros: el dibujo puede ser más alto sin
## cambiar por dónde se camina. También avisa a las reglas, para que los animales lo rodeen.

@export var base_radius := 0.4:
	set(value):
		base_radius = value
		_update_base()


var _id: int


func _ready() -> void:
	_update_base()
	if not Engine.is_editor_hint():
		_id = WorldModule.add_obstacle.handle(IsoProjection.to_world(global_position), base_radius)


func _exit_tree() -> void:
	if not Engine.is_editor_hint():
		WorldModule.remove_obstacle.handle(_id)


func _update_base() -> void:
	if is_node_ready():
		($Collision as CollisionPolygon2D).polygon = IsoProjection.circle_to_screen(base_radius)
