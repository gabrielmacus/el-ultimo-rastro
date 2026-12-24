extends GutTest
## Lo duro frena, lo blando no, y nada queda encerrado. Con las fichas y los dibujos de verdad.

const SOLID: Array[StringName] = [
	&"tree", &"rock", &"vines", &"fallen_log", &"village", &"sealed_ruin", &"shrine", &"abandoned_camp", &"mother_root", &"moon_ruin", &"fruit_bush", &"rooted_body",
]
const SOFT: Array[StringName] = [&"healing_herb", &"poison_herb", &"shore"]

var _view: MapView
var _map: MapData


func before_each() -> void:
	EventBus.clear()
	EventBus.subscribe(MapGeneratedEvent, func(event: MapGeneratedEvent) -> void: _map = event.map)
	_view = autofree((load("res://modules/world/view/map.tscn") as PackedScene).instantiate())


func after_all() -> void:
	EventBus.clear()


func test_hard_things_stop_you_and_soft_ones_do_not() -> void:
	var ids: Array[StringName] = []
	for kind: ThingKind in _view.things:
		ids.append(kind.id)
		assert_eq(kind.bases.is_empty(), kind.id in SOFT, kind.id)
		var grid := WalkGrid.new()
		grid.open(MapData.new(20))
		var thing := ThingPlacement.new(kind, Vector2(10, 10))
		for outline in thing.outlines():
			grid.add(outline)
			var middle := Vector2.ZERO
			for point in outline:
				middle += point / outline.size()
			assert_false(grid.is_clear(middle, middle + Vector2(0.01, 0)), kind.id)
	for id in SOLID + SOFT:
		assert_has(ids, id)


func test_everything_says_how_it_answers_to_who_steps_on_it() -> void:
	for kind: ThingKind in _view.things:
		assert_ne(kind.contact, Contact.Kind.UNSET, "%s: falta `Contact` en su ficha" % kind.id)
		assert_eq(kind.contact == Contact.Kind.RAISED, kind.raised != null, "%s: lo elevado tiene sus accesos" % kind.id)
		assert_eq(kind.contact in [Contact.Kind.SOLID, Contact.Kind.RAISED], not kind.bases.is_empty(), "%s: lo que frena tiene su base" % kind.id)
	for plant in (_view.get_node("Undergrowth") as UndergrowthView).plants:
		assert_true(plant.contact in [Contact.Kind.SOFT, Contact.Kind.FLAT], "%s: las de adorno no frenan" % plant.resource_path)


func test_every_picture_has_its_base_and_it_is_as_wide_as_the_drawing() -> void:
	for kind: ThingKind in _view.things:
		if kind.bases.is_empty():
			continue
		var scene: Node = autofree(_view.things[kind].instantiate())
		var shape: StillSprite = scene.get_node("Shape")
		assert_eq(kind.bases.size(), shape.pictures.size(), "%s: una base por dibujo" % kind.id)
		for i in shape.pictures.size():
			var drawn := _width_below(shape, i)
			var base := _width_of(kind.bases[i])
			assert_between(base / drawn, 0.55, 1.25, "%s, dibujo %d: la base mide %d y lo dibujado %d" % [kind.id, i + 1, base, drawn])


func test_everything_can_be_reached_in_any_map() -> void:
	var trees := 0
	var shores: Array[bool] = []
	for map_seed in range(1, 31):
		GenerateMapHandler.new().handle(map_seed, 60, _view.things.keys())
		var grid := WalkGrid.new()
		grid.open(_map)
		for thing in _map.things:
			for outline in thing.outlines():
				grid.add(outline)
		var reached := grid.reached_from(_map.start)
		for thing in _map.things:
			trees += int(thing.kind.id == &"tree")
			if thing.kind.raised != null:
				assert_true(reached.has(Vector2i((thing.position / WalkGrid.STEP).round())), "mapa %d: no se sube a %s" % [map_seed, thing.kind.id])
			if _map.terrain_at(Vector2i(thing.position.floor())) == Terrain.Kind.THICKET:
				continue
			var reach := OfferPlacesHandler.REACH if thing.kind.amount > 0 else maxf(FindSourceHandler.REACH, thing.reach() + FindSourceHandler.FROM_EDGE)
			if thing.kind.only_on_shore:   # el río tiene muchas orillas: alguna puede quedar detrás de un árbol
				shores.append(_is_near(thing.position, reach, reached))
			elif not _is_near(thing.position, reach, reached):
				fail_test("mapa %d: no se llega a %s en %s" % [map_seed, thing.kind.id, thing.position])
	gut.p("árboles por mapa: %d" % (trees / 30.0))
	assert_gt(trees, 0)
	assert_gt(shores.count(true), shores.size() * 0.9)


func _is_near(place: Vector2, reach: float, reached: Dictionary[Vector2i, bool]) -> bool:
	var points := ceili(reach / WalkGrid.STEP)
	var middle := Vector2i((place / WalkGrid.STEP).round())
	for x in range(-points, points + 1):
		for y in range(-points, points + 1):
			var point := middle + Vector2i(x, y)
			if reached.has(point) and (Vector2(point) * WalkGrid.STEP).distance_to(place) <= reach:
				return true
	return false


# Lo más ancho de lo dibujado cerca del piso, en píxeles del juego
func _width_below(shape: StillSprite, index: int) -> float:
	var image := shape.pictures[index].get_image()
	var from := image.get_width()
	var to := 0
	for y in range(image.get_height() - roundi(minf(image.get_height() * 0.42, 120)), image.get_height(), 3):
		for x in image.get_width():
			if image.get_pixel(x, y).a > 0.5:
				from = mini(from, x)
				to = maxi(to, x)
	return (to - from) * StillSprite.SIZE


func _width_of(base: SolidBase) -> float:
	var from := INF
	var to := -INF
	for outline in base.outlines:
		for point in outline:
			var x := IsoProjection.to_screen(point).x
			from = minf(from, x)
			to = maxf(to, x)
	return to - from
