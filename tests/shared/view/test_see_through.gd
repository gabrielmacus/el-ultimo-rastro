extends GutTest
## Lo alto deja ver a quien pasa por detrás.

var _see: SeeThrough
var _tree: StillSprite
var _walker: Node2D


func before_each() -> void:
	add_child_autofree(ShadowLayer.new())
	_see = add_child_autofree(SeeThrough.new())
	_see.set_physics_process(false)
	_tree = _still(Image.create_empty(300, 400, false, Image.FORMAT_RGBA8))
	_walker = add_child_autofree(Node2D.new())
	SeeThrough.keep_seen(_walker, true)


func test_it_clears_only_with_someone_behind() -> void:
	for case: Array in [[Vector2(0, -40), true], [Vector2(0, 20), false], [Vector2(300, -40), false]]:
		_walker.position = case[0]
		_see.look()
		assert_eq(_tree.is_clear, case[1], str(case[0]))


func test_it_comes_back_little_by_little() -> void:
	_walker.position = Vector2(0, -40)
	_see.look()
	await wait_seconds(StillSprite.FADE / 2)
	assert_between(_tree.modulate.a, StillSprite.CLEAR + 0.01, 0.99)
	await wait_seconds(StillSprite.FADE)
	assert_almost_eq(_tree.modulate.a, StillSprite.CLEAR, 0.01)
	_walker.position = Vector2(300, 0)
	_see.look()
	await wait_seconds(StillSprite.FADE * 1.5)
	assert_almost_eq(_tree.modulate.a, 1.0, 0.01)


func test_at_the_edge_it_does_not_blink() -> void:
	var changes := 0
	var before := _tree.is_clear
	var edge := _edge()
	for i in 40:
		_walker.position = Vector2(edge + (2 if i % 2 == 0 else -2), -40)
		_see.look()
		changes += int(_tree.is_clear != before)
		before = _tree.is_clear
	assert_lt(changes, 2)


func test_who_does_not_matter_does_not_clear_it() -> void:
	SeeThrough.keep_seen(_walker, false)
	_walker.position = Vector2(0, -40)
	_see.look()
	assert_false(_tree.is_clear)


func test_beside_the_trunk_nothing_is_hidden() -> void:
	# Copa arriba y un tronco fino: al lado del tronco se lo ve igual
	var image := Image.create_empty(400, 600, false, Image.FORMAT_RGBA8)
	image.fill_rect(Rect2i(0, 0, 400, 250), Color.GREEN)
	image.fill_rect(Rect2i(190, 250, 20, 350), Color.BROWN)
	var palm := _still(image)
	palm.position = Vector2(1000, 0)
	assert_false(palm.hides(Vector2(1040, -5)))
	assert_true(palm.hides(Vector2(1040, -100)))


func test_the_shadow_stays_the_same() -> void:
	_walker.position = Vector2(0, -40)
	_see.look()
	await wait_seconds(StillSprite.FADE * 1.5)
	for shadow: CastShadow in ShadowLayer.under(_tree).get_children():
		assert_eq(shadow.modulate.a, 1.0)


func test_something_low_never_clears() -> void:
	var bush := _still(Image.create_empty(60, 60, false, Image.FORMAT_RGBA8))
	assert_false(bush.is_in_group(SeeThrough.COVERS))


# El borde donde empieza a taparlo
func _edge() -> float:
	for x in range(0, 300):
		if not _tree.hides(Vector2(x, -40)):
			return x
	return 0


func _still(image: Image) -> StillSprite:
	if image.is_invisible():
		image.fill(Color.WHITE)
	var still := StillSprite.new()
	still.pictures = [ImageTexture.create_from_image(image)]
	add_child_autofree(still)
	return still
