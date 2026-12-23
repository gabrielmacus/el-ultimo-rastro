extends GutTest
## Dónde pisa cada cuadro: de ahí nace la sombra.

const USUAL := Vector2(9, 9)


func test_it_finds_the_lowest_point_of_each_frame() -> void:
	var footing := Footing.new(_two_steps(), 2, 1)
	assert_eq(footing.point(0, USUAL), Vector2(5, 18))
	assert_eq(footing.point(1, USUAL), Vector2(13, 14))


func test_the_shadow_only_separates_in_the_air() -> void:
	var footing := Footing.new(_two_steps(), 2, 1)
	assert_eq(footing.gap(0), 0.0)
	assert_gt(footing.gap(1), 0.0)


func test_without_a_picture_it_uses_the_usual_point() -> void:
	assert_eq(Footing.new(null, 2, 1).point(0, USUAL), USUAL)


func test_only_a_long_body_steps_at_two_heights_and_only_in_diagonal() -> void:
	var walk := WalkSheet.new()
	assert_eq(walk.slope_of(1), 0.0)
	walk.is_long = true
	assert_ne(walk.slope_of(1), 0.0)
	assert_eq(walk.slope_of(2), 0.0)


# Dos cuadros de 20 x 20: uno pisa y el otro salta
func _two_steps() -> Image:
	var image := Image.create_empty(40, 20, false, Image.FORMAT_RGBA8)
	image.fill_rect(Rect2i(4, 4, 2, 14), Color.WHITE)
	image.fill_rect(Rect2i(32, 2, 2, 12), Color.WHITE)
	return image
