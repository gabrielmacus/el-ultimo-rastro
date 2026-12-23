extends GutTest
## Cómo caen las sombras según la hora.


func test_shadows_are_longest_when_the_sun_is_low() -> void:
	var noon := ShadowLayer.reach_at(6 * 60)
	assert_gt(ShadowLayer.reach_at(30).x, noon.x * 2)
	assert_gt(ShadowLayer.reach_at(11.5 * 60).x, noon.x * 2)


func test_at_night_they_almost_disappear() -> void:
	assert_lt(ShadowLayer.strength_at(16 * 60), ShadowLayer.strength_at(6 * 60) / 2)


func test_they_change_little_by_little_all_day_long() -> void:
	for minute in 24 * 60:
		var next := fmod(minute + 1, 24 * 60)
		assert_almost_eq(ShadowLayer.strength_at(next), ShadowLayer.strength_at(minute), 0.02)
		assert_almost_eq(ShadowLayer.reach_at(next), ShadowLayer.reach_at(minute), Vector2(0.02, 0.02))


func test_a_shadow_leaves_with_its_owner() -> void:
	var layer: ShadowLayer = add_child_autofree(ShadowLayer.new())
	var tree := StillSprite.new()
	tree.pictures = [PlaceholderTexture2D.new()]
	add_child(tree)
	assert_eq(layer.get_child_count(), 1)
	tree.free()
	await wait_physics_frames(2)
	assert_eq(layer.get_child_count(), 0)
