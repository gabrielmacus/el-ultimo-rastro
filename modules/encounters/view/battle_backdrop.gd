@tool
class_name BattleBackdrop
extends Control
## Fondo provisorio de la pelea: un claro en la jungla. Todo se mide desde el borde de abajo, para que coincida con
## donde pisan los que pelean.

const HORIZON := 420.0
const SKY := Color("cfe8c0")
const HAZE := Color("7fb98a")
const GROUND_FAR := Color("6fa04f")
const GROUND_NEAR := Color("35602f")


func _ready() -> void:
	resized.connect(queue_redraw)


func _draw() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 4
	var horizon := size.y - HORIZON
	_gradient(Rect2(0, 0, size.x, horizon + 20), HAZE, SKY)
	# Cuanto más cerca, más oscuros y más anchos los troncos
	_draw_trees(random, horizon + 6, 26, 9, Color("8cbf90"))
	_draw_trees(random, horizon + 14, 15, 20, Color("5b9468"))
	_draw_trees(random, horizon + 26, 8, 36, Color("38694a"))
	_gradient(Rect2(0, horizon + 18, size.x, HORIZON), GROUND_FAR, GROUND_NEAR)
	_draw_bushes(random, horizon + 24)
	var middle := Vector2(size.x / 2, size.y)
	_draw_clearing(middle + Vector2(254, -318), 200)
	_draw_clearing(middle + Vector2(-286, -218), 190)
	_draw_grass(random, horizon + 50)
	_draw_canopy(random)


func _gradient(area: Rect2, top: Color, bottom: Color) -> void:
	draw_polygon([
		area.position, area.position + Vector2(area.size.x, 0), area.end, area.position + Vector2(0, area.size.y),
	], [top, top, bottom, bottom])


func _draw_trees(random: RandomNumberGenerator, floor_y: float, count: int, width: float, color: Color) -> void:
	for i in count:
		var x := (i + random.randf_range(0.1, 0.9)) * size.x / count
		var thick := width * random.randf_range(0.7, 1.3)
		var lean := random.randf_range(-20, 20)
		draw_colored_polygon([
			Vector2(x + lean - thick / 2, -10), Vector2(x + lean + thick / 2, -10),
			Vector2(x + thick * 0.55, floor_y - thick), Vector2(x + thick * 1.1, floor_y),
			Vector2(x - thick * 1.1, floor_y), Vector2(x - thick * 0.55, floor_y - thick),
		], color)


func _draw_bushes(random: RandomNumberGenerator, floor_y: float) -> void:
	for i in 26:
		var x := (i + random.randf()) * size.x / 26
		var color := Color("2f6440").lightened(random.randf_range(0, 0.14))
		for j in 7:
			_draw_leaf(Vector2(x, floor_y), -PI / 2 + (j - 3) * 0.42, random.randf_range(34, 62), color)


func _draw_clearing(center: Vector2, radius: float) -> void:
	draw_set_transform(center, 0, Vector2(1, 0.24))
	draw_circle(Vector2.ZERO, radius, Color("5b7d3a"), true, -1, true)
	draw_circle(Vector2.ZERO, radius * 0.93, Color("a98a55"), true, -1, true)
	draw_circle(Vector2(0, -6), radius * 0.8, Color("bb9c66"), true, -1, true)
	draw_set_transform(Vector2.ZERO)


func _draw_grass(random: RandomNumberGenerator, from_y: float) -> void:
	for i in 70:
		var place := Vector2(random.randf() * size.x, random.randf_range(from_y, size.y))
		var length := remap(place.y, from_y, size.y, 8, 22)
		for angle: float in [-2.0, -1.57, -1.1]:
			draw_line(place, place + Vector2.from_angle(angle) * length, Color("86b35a", 0.55), 2, true)


func _draw_canopy(random: RandomNumberGenerator) -> void:
	for i in 34:
		var x := (i + random.randf()) * size.x / 34
		# Más hojas en las puntas, para que el centro quede abierto
		var edge := absf(x / size.x - 0.5) * 2
		var length := random.randf_range(40, 70) + 110 * edge * edge
		_draw_leaf(Vector2(x, -14), PI / 2 + random.randf_range(-0.5, 0.5), length, Color("1c4630").lightened(random.randf() * 0.08))


func _draw_leaf(root: Vector2, angle: float, length: float, color: Color) -> void:
	var ahead := Vector2.from_angle(angle) * length
	var side := ahead.orthogonal() * 0.16
	draw_colored_polygon([
		root, root + ahead * 0.35 + side, root + ahead * 0.7 + side * 0.7, root + ahead,
		root + ahead * 0.7 - side * 0.7, root + ahead * 0.35 - side,
	], color)
