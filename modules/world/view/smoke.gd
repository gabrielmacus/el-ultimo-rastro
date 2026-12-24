class_name Smoke
extends Node2D
## Una columna de humo que asoma por encima de los árboles: donde hay fuego, se nota antes de llegar.

const PUFFS := 16
const CORNERS := 32
const TALL := 330.0     # píxeles
const LASTS := 9.0      # segundos que tarda en subir
const DRIFT := 70.0     # cuánto se la lleva el viento
const TINT := Color(0.8, 0.82, 0.8)

var _time := 0.0


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	var puffs := Mosaic.new()   # todo junto: es un solo dibujo
	for i in PUFFS:
		var part := fposmod(_time / LASTS + float(i) / PUFFS, 1.0)
		var sway := sin(_time * 0.6 + part * 5 + i * 0.4) * 9 * part
		var at := Vector2(part * part * DRIFT + sway, -part * TALL)
		var round_puff := PackedVector2Array()
		for corner in CORNERS:
			round_puff.append(at + Vector2.from_angle(TAU * corner / CORNERS) * lerpf(5, 24, part))
		puffs.polygon(round_puff, Color(TINT, 0.24 * sin(sqrt(part) * PI)))
	puffs.draw(self)
