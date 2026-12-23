extends GutTest


func test_one_meter_is_half_a_tile_to_each_side() -> void:
	assert_eq(IsoProjection.to_screen(Vector2(1, 0)), Vector2(32, 16))
	assert_eq(IsoProjection.to_screen(Vector2(0, 1)), Vector2(-32, 16))


func test_going_and_coming_back_gives_the_same_point() -> void:
	var point := Vector2(12.5, -3.25)

	assert_almost_eq(IsoProjection.to_world(IsoProjection.to_screen(point)), point, Vector2(0.001, 0.001))
