class_name CampSpotView
extends Node2D
## El campamento en el mapa: queda donde se armó, choca y ofrece volver a entrar.

@export var explorer: PlayerView

var _obstacle_id: int

@onready var _fire: Node2D = $Fire
@onready var _prompt: Label = $Prompt
@onready var _collision: CollisionPolygon2D = $Tent/Collision


func _ready() -> void:
	hide()
	EventBus.subscribe(MapGeneratedEvent, _on_map_generated)
	EventBus.subscribe(CampPitchedEvent, _on_pitched)
	EventBus.subscribe(FireLitEvent, _on_fire_lit)
	EventBus.subscribe(FireWentOutEvent, _on_fire_went_out)


func _exit_tree() -> void:
	EventBus.unsubscribe(MapGeneratedEvent, _on_map_generated)
	EventBus.unsubscribe(CampPitchedEvent, _on_pitched)
	EventBus.unsubscribe(FireLitEvent, _on_fire_lit)
	EventBus.unsubscribe(FireWentOutEvent, _on_fire_went_out)


func _process(_delta: float) -> void:
	_prompt.visible = not CampModule.is_camping.handle() \
		and CampModule.is_near_camp.handle(IsoProjection.to_world(explorer.global_position))


func _on_map_generated(_event: MapGeneratedEvent) -> void:
	hide()
	_collision.disabled = true
	WorldModule.remove_obstacle.handle(_obstacle_id)


func _on_pitched(event: CampPitchedEvent) -> void:
	global_position = IsoProjection.to_screen(event.position)
	_fire.hide()
	_collision.disabled = false
	_block_way()
	show()


# Para que los animales rodeen la carpa
func _block_way() -> void:
	WorldModule.remove_obstacle.handle(_obstacle_id)
	var corners: Array[Vector2] = []
	var center := Vector2.ZERO
	for corner in _collision.polygon:
		corners.append(IsoProjection.to_world(_collision.to_global(corner)))
		center += corners[-1] / _collision.polygon.size()
	var radius := 0.0
	for corner in corners:
		radius = maxf(radius, corner.distance_to(center))
	_obstacle_id = WorldModule.add_obstacle.handle(center, radius)


func _on_fire_lit(_event: FireLitEvent) -> void:
	_fire.show()


func _on_fire_went_out(_event: FireWentOutEvent) -> void:
	_fire.hide()


func _draw() -> void:
	# La carpa: un frente y un costado
	draw_colored_polygon([Vector2(-92, -4), Vector2(-66, -52), Vector2(-46, 6)], Color(0.78, 0.68, 0.45))
	draw_colored_polygon([Vector2(-46, 6), Vector2(-66, -52), Vector2(-36, -58), Vector2(-14, -8)], Color(0.6, 0.5, 0.32))
	draw_colored_polygon([Vector2(-74, -1), Vector2(-66, -34), Vector2(-59, 2)], Color(0.2, 0.17, 0.12))
