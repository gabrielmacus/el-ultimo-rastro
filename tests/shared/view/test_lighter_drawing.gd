extends GutTest
## Lo que hace que se dibuje más liviano, sin que cambie lo que se ve.


func after_each() -> void:
	MapCurtain.open()


func test_the_ground_is_painted_only_near_the_camera() -> void:
	var ground := PaintedGround.new()
	ground.paint = ShaderMaterial.new()
	add_child_autofree(ground)
	ground._process(0)
	assert_eq(ground.count(), 0, "sin mapa no hay nada que pintar")
	ground.lay(PackedVector2Array([Vector2(-9000, 0), Vector2(9000, 0), Vector2(0, 9000)]))
	ground._process(0)
	var seen := get_viewport().get_visible_rect().size
	assert_gt(ground.count(), 0)
	assert_lt(ground.count(), ceili(seen.x / PaintedGround.SIDE + 3) * ceili(seen.y / PaintedGround.SIDE + 3))


func test_what_the_camera_left_behind_is_let_go() -> void:
	var ground := PaintedGround.new()
	ground.paint = ShaderMaterial.new()
	add_child_autofree(ground)
	ground.lay(PackedVector2Array([Vector2.ZERO, Vector2.ONE, Vector2.DOWN]))
	ground._process(0)
	var before := ground.count()
	for step in 40:
		get_viewport().canvas_transform.origin.x -= PaintedGround.SIDE
		ground._process(0)
	get_viewport().canvas_transform = Transform2D.IDENTITY
	assert_lt(ground.count(), before * 3)


func test_moving_water_covers_every_wet_meter() -> void:
	WorldModule.register()
	var kept: Array[MapData] = []
	var keep := func(event: MapGeneratedEvent) -> void: kept.append(event.map)
	EventBus.subscribe(MapGeneratedEvent, keep)
	WorldModule.generate_map.handle(7, 60, [] as Array[ThingKind])
	EventBus.unsubscribe(MapGeneratedEvent, keep)
	var map := kept[0]
	var water: WaterView = add_child_autofree(WaterView.new())
	water.flow(map)
	for x in map.size:
		for y in map.size:
			if map.terrain_at(Vector2i(x, y)) == Terrain.Kind.WATER:
				var place := IsoProjection.to_screen(Vector2(x, y) + Vector2(0.5, 0.5))
				assert_true(water.get_children().any(func(strip: Polygon2D) -> bool: return Geometry2D.is_point_in_polygon(place, strip.polygon)))


func test_two_pictures_never_share_a_place() -> void:
	var shelf := PaintedThings._shelf
	var tall := PaintedThings._tall
	var places: Array[Rect2i] = []
	for i in 60:
		var place := PaintedThings._find_place(Vector2i(60 + i * 7 % 300, 50 + i * 13 % 400))
		if place.size == Vector2i.ZERO:
			continue
		assert_true(Rect2i(Vector2i.ZERO, PaintedThings.SIZE).encloses(place))
		for other in places:
			assert_false(other.grow(1).intersects(place))
		places.append(place)
	assert_gt(places.size(), 30)
	PaintedThings._shelf = shelf
	PaintedThings._tall = tall


func test_the_map_can_be_put_away_and_brought_back() -> void:
	var map: Node2D = add_child_autofree(Node2D.new())
	var cover := CanvasLayer.new()
	map.add_child(cover)
	MapCurtain.close(cover)
	assert_true(MapCurtain.is_closed)
	assert_true(map.visible, "para el juego sigue visible")
	MapCurtain.open()
	assert_false(MapCurtain.is_closed)


func test_the_meter_is_off_until_asked() -> void:
	var main: Node = (load("res://main.tscn") as PackedScene).instantiate()
	var meter: SpeedMeter = main.get_node("Meter/SpeedMeter")
	assert_false(meter.visible)
	for path: NodePath in meter.suspects.values():
		assert_not_null(meter.get_node_or_null(path), path)
	main.free()
	for error: GutTrackedError in get_errors():
		error.handled = true   # la cámara avisa que va con la física
