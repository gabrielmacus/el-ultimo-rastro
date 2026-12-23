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
	var soft := _plant.as_soft(12.0)
	_walker.position = Vector2(2, -5)
	assert_true(soft.touches(_walker.feet()))
	assert_true(soft.sway([_walker], _layer, 0.02))
	assert_eq(_layer.get_child_count(), 2)
	assert_lt((_layer.get_child(0) as Node2D).position.y, _walker.position.y, "lo de atrás")
	assert_gt((_layer.get_child(1) as Node2D).position.y, _walker.position.y, "lo de adelante")
	assert_eq(_plant.self_modulate.a, 0.0, "no se dibuja dos veces")


func test_it_closes_again_when_nobody_is_left() -> void:
	var soft := _plant.as_soft(12.0)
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
	var soft := _plant.as_soft(12.0)
	for place: Vector2 in [Vector2(60, 0), Vector2(0, 40), Vector2(0, -60)]:
		assert_false(soft.touches(place), str(place))


func test_it_never_jumps_even_if_who_is_inside_turns_around() -> void:
	var soft := _plant.as_soft(12.0)
	var last := 0.0
	var most := 0.0
	for i in 200:
		_walker.speed = 0.0 if i > 90 and i < 120 else 4.0
		_walker.walk(Vector2(100, 0) if i < 60 else Vector2(-100, 0))
		var inside: Array[WalkerSprite] = []
		if i < 160:
			inside.append(_walker)
		soft.sway(inside, _layer, 1.0 / 60)
		if _layer.get_child_count() == 0:
			break
		var lean: float = ((_layer.get_child(0) as Sprite2D).material as ShaderMaterial).get_shader_parameter("lean")
		assert_lt(absf(lean - last) * StillSprite.SIZE, 2.5, "menos de dos píxeles y medio por cuadro")
		last = lean
		most = maxf(most, absf(lean) * StillSprite.SIZE)
	assert_between(most, 8.0, 12.0 * SoftThing.MOST)


func test_a_runner_moves_it_more_than_who_walks() -> void:
	var leans: Array[float] = []
	for speed: float in [1.5, 4.0]:
		var soft := _plant.as_soft(12.0)
		_walker.speed = speed
		_walker.walk(Vector2(100, 0))
		for i in 60:
			soft.sway([_walker], _layer, 1.0 / 60)
		leans.append(((_layer.get_child(-1) as Sprite2D).material as ShaderMaterial).get_shader_parameter("lean"))
	assert_gt(leans[1], leans[0] * 1.5)
