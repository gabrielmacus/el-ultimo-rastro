class_name RootHole
extends Node2D
## Un hueco en el piso, entre raíces. Provisorio.

const WIDE := 0.62    # metros
const HOLE := Color("050806")
const BARK := Color("4b3a26")
const LIVE := Color("8fd08a")
const ROOTS := 9


func _draw() -> void:
	draw_colored_polygon(IsoProjection.circle_to_screen(WIDE + 0.12), BARK.darkened(0.5))
	draw_colored_polygon(IsoProjection.circle_to_screen(WIDE), HOLE)
	var random := RandomNumberGenerator.new()
	random.seed = 3
	for i in ROOTS:
		var way := Vector2.from_angle(TAU * i / ROOTS + random.randf_range(-0.2, 0.2))
		var from := IsoProjection.to_screen(way * (WIDE + random.randf_range(0.25, 0.6)))
		var middle := IsoProjection.to_screen(way.rotated(0.2) * WIDE)
		var to := IsoProjection.to_screen(way.rotated(0.35) * WIDE * 0.45) + Vector2(0, 5)
		draw_polyline(PackedVector2Array([from, middle, to]), BARK, random.randf_range(4, 7))
		draw_circle(to, 2, LIVE)
