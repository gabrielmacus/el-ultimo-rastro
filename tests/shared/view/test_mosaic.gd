extends GutTest
## Muchas formas juntas en un solo dibujo.


func test_every_shape_is_there_and_covers_what_it_should() -> void:
	var mosaic := Mosaic.new()
	mosaic.rect(Rect2(0, 0, 4, 2), Color.RED)
	mosaic.line(Vector2(0, 10), Vector2(10, 10), Color.BLUE, 2)
	mosaic.polygon([Vector2.ZERO, Vector2(3, 0), Vector2(4, 2), Vector2(2, 4), Vector2(0, 3)], Color.GREEN)
	assert_eq(mosaic.size(), 2 + 2 + 3)
	assert_almost_eq(_area(mosaic, 0, 2), 8.0, 0.01)
	assert_almost_eq(_area(mosaic, 2, 4), 20.0, 0.01, "una línea de 10 de largo y 2 de ancho")


func _area(mosaic: Mosaic, from: int, to: int) -> float:
	var total := 0.0
	for i in range(from, to):
		var a := mosaic._points[mosaic._triangles[i * 3]]
		total += absf((mosaic._points[mosaic._triangles[i * 3 + 1]] - a).cross(mosaic._points[mosaic._triangles[i * 3 + 2]] - a)) / 2
	return total
