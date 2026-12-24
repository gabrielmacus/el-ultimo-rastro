class_name BonePile
extends Node2D
## Los restos de alguien que no salió.

const BONE := Color("d8caa8")
const SHADE := Color("8f8064")
const HOLLOW := Color("241d16")

var look := 0


func _draw() -> void:
	var side := -1.0 if look % 2 == 0 else 1.0
	for i in 4:
		var from := Vector2(side * (4 + i * 5), -3 - i % 2)
		draw_line(from + Vector2(0, 2), from + Vector2(side * 3, -8), SHADE, 4)
		draw_line(from, from + Vector2(side * 3, -9), BONE, 2)
	draw_line(Vector2(side * 2, 3), Vector2(side * 26, 0), BONE, 3)
	draw_line(Vector2(side * -4, 6), Vector2(side * 14, 8), SHADE, 3)
	var skull := Vector2(side * -9, -5)
	draw_circle(skull, 7.5, SHADE)
	draw_circle(skull + Vector2(-0.5, -1), 6.5, BONE)
	draw_rect(Rect2(skull + Vector2(-3, 4), Vector2(6, 4)), BONE)
	draw_rect(Rect2(skull + Vector2(-4, -2), Vector2(3, 3)), HOLLOW)
	draw_rect(Rect2(skull + Vector2(1, -2), Vector2(3, 3)), HOLLOW)
