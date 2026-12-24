class_name RemedyStand
extends Node2D
## El remedio que tiene la tribu dueña de la zona, a la vista de cualquiera que se acerque a la aldea. Provisorio: el dibujo de su ficha.

const BOWL := Color("5a3d28")
const LIGHT := Color(0.55, 0.9, 0.4)

var remedy: ResourceType

var _time := 0.0


func _ready() -> void:
	var picture := Sprite2D.new()
	picture.texture = remedy.picture
	picture.scale = Vector2.ONE * 34.0 / remedy.picture.get_height()
	picture.position = Vector2(0, -24)
	add_child(picture)


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	for ring in 5:
		draw_circle(Vector2(0, -20), (30 + sin(_time * 2) * 4) * (ring + 1) / 5, Color(LIGHT, 0.05))
	draw_set_transform(Vector2.ZERO, 0, Vector2(1, 0.5))
	draw_circle(Vector2(0, -6), 17, BOWL)
	draw_circle(Vector2(0, -12), 13, BOWL.darkened(0.4))
	draw_set_transform(Vector2.ZERO)
