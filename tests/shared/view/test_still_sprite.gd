extends GutTest
## Qué dibujo le toca a cada cosa quieta.


func test_a_place_always_gets_the_same_picture() -> void:
	assert_eq(StillSprite.pick(Vector2i(320, -48), 4), StillSprite.pick(Vector2i(320, -48), 4))


func test_all_the_pictures_are_used() -> void:
	var used: Dictionary[int, int] = {}
	for x in 200:
		var pick := StillSprite.pick(Vector2i(x * 37, x * 11), 4)
		used[pick] = used.get(pick, 0) + 1
	assert_eq(used.size(), 4)
	assert_gt(used.values().min() as int, 25, "ninguno casi no sale")
