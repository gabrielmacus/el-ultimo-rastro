extends GutTest
## Los pedazos: lo lejano no se dibuja, lo cercano sí.

func test_only_what_is_near_the_camera_is_there_to_be_drawn() -> void:
	var patches: Patches = add_child_autofree(Patches.new())
	var near := Node2D.new()
	var far := Node2D.new()
	patches.at(Vector2(50, 50)).add_child(near)
	patches.at(Vector2(9000, 50)).add_child(far)
	await wait_process_frames(2)
	assert_true(near.is_visible_in_tree())
	assert_false(far.is_visible_in_tree())

	var camera := _camera()
	camera.position = Vector2(9000, 50)
	add_child_autofree(camera)
	camera.make_current()
	await wait_process_frames(3)
	assert_false(near.is_visible_in_tree())
	assert_true(far.is_visible_in_tree())
	assert_eq(patches.all().size(), 2)


func test_nothing_on_the_screen_is_ever_missing() -> void:
	var patches: Patches = add_child_autofree(Patches.new())
	var camera := _camera()
	add_child_autofree(camera)
	camera.make_current()
	for x in 12:
		for y in 12:
			patches.at(Vector2(x, y) * 300 + Vector2(20, 20))
	for place: Vector2 in [Vector2(700, 700), Vector2(1023, 1025), Vector2(2000, 900)] as Array[Vector2]:
		camera.position = place
		await wait_process_frames(3)
		var seen := patches.get_canvas_transform().affine_inverse() * patches.get_viewport_rect()
		for corner: Vector2 in [seen.position, seen.end, Vector2(seen.position.x, seen.end.y), seen.get_center()]:
			assert_true(patches.at(corner).visible, "falta %s" % corner)


func _camera() -> Camera2D:
	var camera := Camera2D.new()
	camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	return camera
