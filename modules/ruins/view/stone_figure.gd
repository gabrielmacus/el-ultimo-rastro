class_name StoneFigure
extends Node2D
## La estatua que cuida la ruina: igual a las otras hasta que despierta. Forma provisoria hasta que tenga su dibujo.

const EYES := Color("ffb52e")
const EYES_AT: Array[Vector2] = [Vector2(47, 37), Vector2(68, 37)]   # en la imagen
const WAKES := 1.5     # cuánto tarda en encenderse la mirada, por segundo
const STEP := 0.09     # radianes que se bambolea al caminar
const STRIDE := 9.0    # qué tan seguido pisa

## Cuánto le brillan los ojos, de 0 a 1.
var eyes := 0.0:
	set(value):
		if value != eyes:
			eyes = value
			queue_redraw()


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(StandingBase.shade_under(StoneWork.picture("entrance_statue_1"), StoneWork.SIZE))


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
	var stone := StoneWork.picture("entrance_statue_1")
	var size := stone.get_size() * StoneWork.SIZE
	var corner := -StandingBase.of(stone).foot * StoneWork.SIZE
	draw_texture_rect(stone, Rect2(corner, size), false)
	if eyes > 0:
		for eye in EYES_AT:
			draw_circle(corner + eye * StoneWork.SIZE, 3.2, Color(EYES, eyes * 0.35))
			draw_rect(Rect2(corner + eye * StoneWork.SIZE - Vector2(1.5, 1), Vector2(3, 2)), Color(EYES, eyes))
