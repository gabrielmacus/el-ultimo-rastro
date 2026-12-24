@tool
class_name CarvedStone
extends StillSprite
## Una piedra parada con un signo de las tribus tallado, a la vista de cualquiera que llegue.

const FACE := Rect2(48, 22, 64, 64)   # donde se talla, en la imagen
const CARVED := Color("2a2119")
const LIT := Color("d8c7a4")   # la luz en el borde del tallado

@export var word: WordType

var _carving := Node2D.new()   # aparte: la piedra se pinta junto con las demás cosas


func _ready() -> void:
	super()
	_carving.draw.connect(_carve)
	add_child(_carving)


func _carve() -> void:
	if word == null:
		return
	_carving.draw_set_transform(-foot_now() * SIZE, 0, Vector2.ONE * SIZE)
	var carved := Mosaic.new()   # todo junto: es un solo dibujo
	for shade: Array in [[LIT, 3.0], [CARVED, 0.0]]:
		for stroke in word.strokes:
			for i in range(1, stroke.size()):
				carved.line(_on_face(stroke[i - 1], shade[1] as float), _on_face(stroke[i], shade[1] as float), shade[0] as Color, 6.0)
	carved.draw(_carving)


func _on_face(point: Vector2, moved: float) -> Vector2:
	return FACE.position + point * FACE.size + Vector2.ONE * moved
