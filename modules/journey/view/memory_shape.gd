class_name MemoryShape
extends Control
## Dibujo provisorio de un recuerdo: la planta, del tamaño que tenía, y la gente alrededor, como pintados en una pared.

const PAINT := Color("d9c08a")
const ROOT := Color("4c9a3a")
const SAP := Color("b6ff7a")

var memory: MemoryType:
	set(value):
		memory = value
		queue_redraw()


func _draw() -> void:
	if memory == null:
		return
	var foot := Vector2(size.x / 2, size.y - 30)
	draw_line(foot - Vector2(360, 0), foot + Vector2(360, 0), Color(PAINT, 0.35), 3, true)
	_draw_plant(foot)
	for i in memory.people:
		# Uno a cada lado, cada vez más lejos
		var side := -1.0 if i % 2 == 0 else 1.0
		var far := 70 + memory.growth * 120 + floorf(i / 2.0) * 58
		_draw_person(foot + Vector2(side * far, 0), -side)


func _draw_plant(foot: Vector2) -> void:
	var height := 26 + memory.growth * 190
	var top := foot - Vector2(0, height)
	draw_circle(top, 26 + memory.growth * 60, Color(SAP, 0.12), true, -1, true)
	var branches := 2 + roundi(memory.growth * 8)
	for i in branches:
		var lean := lerpf(-1, 1, i / (branches - 1.0))
		var reach := height * 0.75
		var root := PackedVector2Array([
			foot + Vector2(lean * reach, 4), foot + Vector2(lean * reach * 0.6, -height * 0.18),
			foot + Vector2(lean * reach * 0.2, -height * 0.5), top])
		draw_polyline(root, ROOT.darkened(0.35), 4 + memory.growth * 6, true)
		draw_polyline(root, ROOT, 2 + memory.growth * 3, true)
	draw_circle(top, 9 + memory.growth * 15, ROOT.darkened(0.3), true, -1, true)
	draw_circle(top, 6 + memory.growth * 11, SAP, true, -1, true)


## Con los brazos hacia la planta.
func _draw_person(foot: Vector2, way: float) -> void:
	draw_circle(foot + Vector2(0, -62), 9, PAINT, true, -1, true)
	draw_line(foot + Vector2(0, -54), foot + Vector2(0, -24), PAINT, 6, true)
	for side: float in [-9.0, 9.0]:
		draw_line(foot + Vector2(0, -25), foot + Vector2(side, 0), PAINT, 5, true)
	draw_line(foot + Vector2(0, -48), foot + Vector2(way * 24, -62), PAINT, 4, true)
	draw_line(foot + Vector2(0, -46), foot + Vector2(way * 25, -48), PAINT, 4, true)
