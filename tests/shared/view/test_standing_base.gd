extends GutTest
## Dónde toca el piso un dibujo sale de sus píxeles, y adentro la sombra va para el lado contrario al fuego.


func test_a_block_stands_on_the_middle_of_its_base() -> void:
	var base := StandingBase.new(_block())
	assert_almost_eq(base.foot, Vector2(50, 90), Vector2(1, 2), "el medio queda a la altura de las esquinas de los costados")


func test_what_sticks_out_above_is_not_the_base() -> void:
	var image := _block()
	image.fill_rect(Rect2i(0, 10, 100, 20), Color.WHITE)   # una bandeja arriba, más ancha
	assert_almost_eq(StandingBase.new(image).foot, StandingBase.new(_block()).foot, Vector2.ONE)


func test_an_empty_edge_below_does_not_lift_it() -> void:
	var image := _block()
	var taller := Image.create(100, 130, false, Image.FORMAT_RGBA8)
	taller.blit_rect(image, Rect2i(0, 0, 100, 105), Vector2i.ZERO)
	assert_almost_eq(StandingBase.new(taller).foot, StandingBase.new(image).foot, Vector2.ONE)


func test_inside_the_shadow_goes_away_from_the_fire() -> void:
	var lit := LitPlace.new(Rect2(0, 0, 20, 20), [Vector2(5, 5)])
	for around: Vector2 in [Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT, Vector2.UP]:
		var reach := lit.reach_at(Vector2(5, 5) + around)
		assert_gt((reach * Vector2(1, -1)).dot(IsoProjection.to_screen(around)), 0.0, str(around))
	assert_eq(lit.reach_at(Vector2(19, 19)), LitPlace.DIM, "lejos de todo fuego, apenas al pie")


# Un cubo visto de arriba: 40 de ancho, y la esquina de adelante 10 más abajo que las de los costados
func _block() -> Image:
	var image := Image.create(100, 105, false, Image.FORMAT_RGBA8)
	for x in range(30, 71):
		image.fill_rect(Rect2i(x, 30, 1, 70 - absi(x - 50) / 2), Color.WHITE)
	return image
