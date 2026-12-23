class_name BattleTransition
extends Control
## Tapa la pantalla con franjas que entran de los dos lados, y la destapa.

const STRIPES := 10
const TIME := 0.4
const COLOR := Color("0b1410")

## 0 = se ve todo, 1 = tapado.
var progress := 0.0:
	set(value):
		progress = value
		queue_redraw()


func cover() -> void:
	mouse_filter = MOUSE_FILTER_STOP
	await _go_to(1)


func uncover() -> void:
	await _go_to(0)
	mouse_filter = MOUSE_FILTER_IGNORE


func _go_to(value: float) -> void:
	var tween := create_tween().set_trans(Tween.TRANS_QUAD)
	tween.tween_property(self, "progress", value, TIME)
	await tween.finished


func _draw() -> void:
	var height := size.y / STRIPES
	for i in STRIPES:
		var width := size.x * progress
		draw_rect(Rect2(0.0 if i % 2 == 0 else size.x - width, i * height, width, height + 1), COLOR)
