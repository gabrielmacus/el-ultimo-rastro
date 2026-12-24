class_name RuinDoor
extends Node2D
## La entrada de una ruina en el mapa. Cuando se viene abajo, quedan escombros delante de la boca.

const RUBBLE: Texture2D = preload("res://modules/world/view/things/rock_2.png")
const MOUTH := Vector2(9, -12)   # píxeles

var is_shut := false:
	set(value):
		is_shut = value
		var fires := get_node_or_null(^"../Fires") as Node2D
		if fires != null:
			fires.visible = not is_shut   # quedaron abajo de los escombros
		queue_redraw()


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	EventBus.subscribe(RuinShutEvent, _on_shut)


func _exit_tree() -> void:
	EventBus.unsubscribe(RuinShutEvent, _on_shut)


func _on_shut(event: RuinShutEvent) -> void:
	if event.ruin.door.distance_to(IsoProjection.to_world(global_position)) < 1:
		is_shut = true


func _draw() -> void:
	if is_shut:
		var size := RUBBLE.get_size() * StillSprite.SIZE
		draw_texture_rect(RUBBLE, Rect2(MOUTH + Vector2(-size.x / 2, -size.y * 0.72), size), false)
