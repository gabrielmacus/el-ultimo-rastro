class_name RuinDoor
extends Node2D
## La entrada de una ruina en el mapa: un hueco entre las losas, con escalones que bajan. Cuando se viene abajo, quedan escombros.

const HALF := Vector2(27, 13.5)    # píxeles
const DARK := Color("07080a")
const STEPS: Array[Color] = [Color("6b6150"), Color("453f35"), Color("26231e")]
const RIM := Color("a4957b")
const RIM_DARK := Color("4a4234")
const RUBBLE: Texture2D = preload("res://modules/world/view/things/rock_2.png")

var is_shut := false:
	set(value):
		is_shut = value
		queue_redraw()


func _ready() -> void:
	z_index = -2   # por encima de las losas y por debajo de quien camina
	EventBus.subscribe(RuinShutEvent, _on_shut)


func _exit_tree() -> void:
	EventBus.unsubscribe(RuinShutEvent, _on_shut)


func _on_shut(event: RuinShutEvent) -> void:
	if event.ruin.door.distance_to(IsoProjection.to_world(global_position)) < 1:
		is_shut = true


func _draw() -> void:
	_draw_diamond(HALF + Vector2(7, 3.5), Vector2(0, 2), RIM_DARK)
	_draw_diamond(HALF + Vector2(6, 3), Vector2.ZERO, RIM)
	_draw_diamond(HALF, Vector2.ZERO, DARK)
	# Tres escalones que bajan hacia el fondo
	for i in STEPS.size():
		var near := 1.0 - i * 0.27
		var next := near - 0.2
		draw_colored_polygon(PackedVector2Array([
			Vector2(-HALF.x * (1 - near), HALF.y * near), Vector2(HALF.x * (1 - near), HALF.y * near),
			Vector2(HALF.x * (1 - next), HALF.y * next), Vector2(-HALF.x * (1 - next), HALF.y * next)]), STEPS[i])
	if is_shut:
		var size := RUBBLE.get_size() * StillSprite.SIZE
		draw_texture_rect(RUBBLE, Rect2(Vector2(-size.x / 2, -size.y * 0.72), size), false)


func _draw_diamond(half: Vector2, at: Vector2, color: Color) -> void:
	draw_colored_polygon(PackedVector2Array([
		at + Vector2(-half.x, 0), at + Vector2(0, -half.y), at + Vector2(half.x, 0), at + Vector2(0, half.y)]), color)
