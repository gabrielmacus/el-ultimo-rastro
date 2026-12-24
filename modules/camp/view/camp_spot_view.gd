class_name CampSpotView
extends Node2D
## El campamento en el mapa: queda donde se armó, choca y ofrece volver a entrar.

@export var explorer: PlayerView

var _obstacle_id: int
var _fire_id: int

@onready var _fire: Node2D = $Fire
@onready var _prompt: Label = $Prompt
@onready var _collision: CollisionPolygon2D = $Tent/Collision
@onready var _fire_collision: CollisionPolygon2D = $Fire/Body/Collision


func _ready() -> void:
	hide()
	_prompt.text = TouchControls.key("[C] ") + "Campamento"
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
	_put_out()


func _on_pitched(event: CampPitchedEvent) -> void:
	global_position = IsoProjection.to_screen(event.position)
	_put_out()
	_collision.disabled = false
	WorldModule.remove_obstacle.handle(_obstacle_id)
	_obstacle_id = _block(_collision)
	show()


# Para que los que caminan solos lo rodeen
func _block(collision: CollisionPolygon2D) -> int:
	var outline := PackedVector2Array()
	for corner in collision.polygon:
		outline.append(IsoProjection.to_world(collision.to_global(corner)))
	return WorldModule.add_obstacle.handle(outline)


func _on_fire_lit(_event: FireLitEvent) -> void:
	_fire.show()
	_fire_collision.disabled = false
	_fire_id = _block(_fire_collision)


func _on_fire_went_out(_event: FireWentOutEvent) -> void:
	_put_out()


func _put_out() -> void:
	_fire.hide()
	_fire_collision.disabled = true
	WorldModule.remove_obstacle.handle(_fire_id)
