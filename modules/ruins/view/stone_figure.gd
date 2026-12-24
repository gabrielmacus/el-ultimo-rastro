class_name StoneFigure
extends Node2D
## Una estatua de piedra con cara de jaguar. Forma provisoria hasta que tenga su dibujo.

const STONE := Color("877a66")
const LIGHT := Color("a89a82")
const SHADE := Color("5a4f41")
const HOLLOW := Color("1c1712")
const EYES := Color("ffb52e")

var is_mirrored := false
const WAKES := 1.5     # cuánto tarda en encenderse la mirada, por segundo
const STEP := 0.09     # radianes que se bambolea al caminar
const STRIDE := 9.0    # qué tan seguido pisa

## Cuánto le brillan los ojos, de 0 a 1.
var eyes := 0.0:
	set(value):
		if value != eyes:
			eyes = value
			queue_redraw()


# La que cuida la ruina es una estatua más hasta que despierta
func _process(delta: float) -> void:
	var holder := get_parent() as AnimalView
	if holder == null:
		set_process(false)
		return
	var is_awake := ActorsModule.get_position != null and AnimalsModule.get_mood.handle(holder.animal_id) != Mood.Kind.ASLEEP
	eyes = move_toward(eyes, 1.0 if is_awake else 0.0, delta * WAKES)
	var step := sin(Time.get_ticks_msec() / 1000.0 * STRIDE) if not holder.velocity.is_zero_approx() else 0.0
	rotation = step * STEP
	position.y = -absf(step) * 4


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0, Vector2(-1 if is_mirrored else 1, 1))
	_block(Rect2(-19, -9, 38, 11), SHADE)
	_block(Rect2(-15, -31, 12, 23), STONE.darkened(0.1))
	_block(Rect2(3, -31, 12, 23), STONE.darkened(0.18))
	_block(Rect2(-17, -60, 34, 31), STONE)
	_block(Rect2(-24, -58, 9, 28), STONE.darkened(0.08))
	_block(Rect2(15, -58, 9, 28), STONE.darkened(0.25))
	draw_rect(Rect2(-9, -52, 18, 3), SHADE)
	draw_rect(Rect2(-9, -45, 18, 3), SHADE)
	_block(Rect2(-14, -83, 28, 24), LIGHT.darkened(0.08))
	_block(Rect2(-16, -90, 9, 9), STONE)
	_block(Rect2(7, -90, 9, 9), STONE.darkened(0.15))
	draw_rect(Rect2(-9, -66, 18, 4), HOLLOW)
	for tooth: float in [-7.0, -1.0, 5.0]:
		draw_rect(Rect2(tooth, -66, 2, 3), LIGHT)
	for side: float in [-9.0, 3.0]:
		draw_rect(Rect2(side, -77, 6, 5), HOLLOW)
		if eyes > 0:
			draw_rect(Rect2(side + 1, -76, 4, 3), Color(EYES, eyes))


func _block(area: Rect2, color: Color) -> void:
	draw_rect(area.grow(1.5), HOLLOW)
	draw_rect(area, color)
	draw_rect(Rect2(area.position, Vector2(area.size.x, 2)), color.lightened(0.25))
	draw_rect(Rect2(area.position + Vector2(area.size.x - 3, 2), Vector2(3, area.size.y - 2)), color.darkened(0.2))
