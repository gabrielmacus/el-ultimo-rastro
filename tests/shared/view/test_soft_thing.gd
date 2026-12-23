extends GutTest
## Una planta se abre para quien entra, le tapa los pies, y vuelve a ser un solo dibujo cuando se va.

var _layer: Node2D
var _plant: StillSprite
var _walker: WalkerSprite


func before_each() -> void:
	_layer = add_child_autofree(Node2D.new())
	_plant = StillSprite.new()
	var picture := PlaceholderTexture2D.new()
	picture.size = Vector2(120, 100)
	_plant.pictures = [picture]
	add_child_autofree(_plant)
	_walker = WalkerSprite.new()
	_walker.sheet = WalkSheet.new()
	add_child_autofree(_walker)


func test_who_is_inside_stands_between_the_two_halves() -> void:
	var soft := _plant.as_soft()
	_walker.position = Vector2(2, -5)
	assert_true(soft.touches(_walker.feet()))
	assert_true(soft.sway([_walker], _layer, 0.02))
	assert_eq(_layer.get_child_count(), 2)
	assert_lt((_layer.get_child(0) as Node2D).position.y, _walker.position.y, "lo de atrás")
	assert_gt((_layer.get_child(1) as Node2D).position.y, _walker.position.y, "lo de adelante")
	assert_eq(_plant.self_modulate.a, 0.0, "no se dibuja dos veces")


func test_it_closes_again_when_nobody_is_left() -> void:
	var soft := _plant.as_soft()
	for i in 20:
		soft.sway([_walker], _layer, 0.02)
	var still_moving := true
	for i in 200:
		still_moving = still_moving and soft.sway([], _layer, 0.02)
	assert_false(still_moving)
	assert_eq(_plant.self_modulate.a, 1.0)
	await wait_physics_frames(1)
	assert_eq(_layer.get_child_count(), 0)


func test_from_far_away_it_does_not_care() -> void:
	var soft := _plant.as_soft()
	for place: Vector2 in [Vector2(60, 0), Vector2(0, 40), Vector2(0, -60)]:
		assert_false(soft.touches(place), str(place))
