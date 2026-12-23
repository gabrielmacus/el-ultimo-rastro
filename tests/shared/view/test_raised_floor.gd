extends GutTest
## Se sube y se baja de una plataforma: solo cambia dónde se dibuja.


func test_who_steps_on_it_goes_up_little_by_little_and_comes_down() -> void:
	var raised := RaisedFloor.new()
	raised.outline = [Vector2(-50, -25), Vector2(50, -25), Vector2(50, 25), Vector2(-50, 25)]
	add_child_autofree(raised)
	var walker := WalkerSprite.new()
	walker.sheet = WalkSheet.new()
	walker.position = Vector2(-60, 0)
	add_child_autofree(walker)
	walker.set_physics_process(false)
	var heights: Array[float] = []
	for i in 60:
		walker.position.x += 2
		walker._physics_process(1.0 / 60)
		walker._process(1.0 / 60)
		heights.append(-walker.picture.position.y)
	assert_eq(heights[0], 0.0)
	assert_eq(heights[30], raised.height, "arriba")
	assert_between(heights[5], 0.1, raised.height - 0.1, "subiendo")
	for i in 20:
		walker.position.x += 2
		walker._physics_process(1.0 / 60)
		walker._process(1.0 / 60)
	assert_eq(walker.picture.position.y, 0.0, "abajo")
	assert_eq(walker.position.y, 0.0, "para las reglas no se movió")
