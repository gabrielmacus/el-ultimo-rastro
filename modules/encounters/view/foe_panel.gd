class_name FoePanel
extends Control
## Lo que se lee de un animal en la pelea: su vida, sus estados y, si hace falta, un aviso. Si hay varios, también es
## donde se elige contra cuál va una carta.

signal chosen

## Bien arriba, para no tapar la cabeza de nadie. El que cae debajo de lo que se va contando, un poco más abajo.
const BOX_TOP := 8.0
const TOLD_UNTIL := 556.0
const UNDER_TOLD := 90.0
## Cuando hay lugar, del medio del que está parado al cartel: así no le tapa la cabeza ni al más alto.
const BESIDE := 62.0
const BESIDE_SIZE := 0.9

@onready var box: StatusBox = $Box
@onready var _target: Button = $Target


func _ready() -> void:
	_target.pressed.connect(chosen.emit)
	set_choosable(false)


## Arriba del que está parado ahí, o a su lado si está solo.
func stand_over(center: float, width: float, is_alone := false) -> void:
	box.scale = Vector2.ONE * minf(1, width / box.size.x)
	var left := center - box.size.x * box.scale.x / 2
	if is_alone and width > box.size.x:
		box.scale = Vector2.ONE * BESIDE_SIZE
		left = center + BESIDE
	box.position = Vector2(left, UNDER_TOLD if left < TOLD_UNTIL else BOX_TOP)
	_target.position = Vector2(center - width / 2, box.position.y - 8)
	_target.size = Vector2(width, 340 - box.position.y)


## Sin nada para leer: solo el recuadro para elegir a quien está ahí.
func stand_as_target(place: Rect2) -> void:
	box.hide()
	_target.position = place.position
	_target.size = place.size


func set_choosable(can_be: bool) -> void:
	_target.visible = can_be
