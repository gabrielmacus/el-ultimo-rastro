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


# La pantalla no se puede mirar desde acá: sin el color del nodo, lo que se aclara para dejar ver se dibuja entero
func test_the_ground_shade_respects_the_transparency_of_the_node() -> void:
	assert_string_contains(FileAccess.get_file_as_string("res://shared/view/grounded.gdshaderinc"), "tint = COLOR;")
	assert_string_contains(FileAccess.get_file_as_string("res://shared/view/grounded.gdshaderinc"), "* tint;")
