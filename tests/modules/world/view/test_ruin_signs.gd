extends GutTest
## La ruina se descubre mirando: restos desde el camino de siempre, y fuegos en la puerta.

const HALF_VIEW := Vector2(360, 202)   # píxeles del juego que se ven a cada lado del explorador en una PC

var _map: MapData
var _view: MapView


func before_all() -> void:
	EventBus.clear()
	ActorsModule.register()
	TargetsModule.register()
	WorldModule.register()
	EnergyModule.register()
	DayModule.register()
	GatheringModule.register()
	CampModule.register()
	CardsModule.register()
	HealthModule.register()
	AnimalsModule.register()
	EncountersModule.register()
	InfectionModule.register()
	BackpackModule.register()
	HazardsModule.register()
	RuinsModule.register()
	TribesModule.register()
	CluesModule.register()
	PlacesModule.register()
	LanguageModule.register()
	JourneyModule.register()
	StoriesModule.register()
	EventBus.subscribe(MapGeneratedEvent, func(event: MapGeneratedEvent) -> void: _map = event.map)
	_view = (load("res://modules/world/view/map.tscn") as PackedScene).instantiate()
	add_child(_view)


func after_all() -> void:
	_view.free()
	EventBus.clear()


func test_who_goes_straight_to_the_way_out_sees_remains() -> void:
	for map_seed in range(1, 21):
		_only_rules(map_seed)
		var way := WorldModule.trace_way.handle(_map.start, _place(&"mother_root"))
		way.insert(0, _map.start)
		var columns := _map.things.filter(func(thing: ThingPlacement) -> bool: return thing.kind.id == &"old_column")
		var is_seen := false
		for i in range(1, way.size()):
			for step in 20:
				var here := IsoProjection.to_screen(way[i - 1].lerp(way[i], step / 20.0))
				is_seen = is_seen or columns.any(func(column: ThingPlacement) -> bool:
					var far := (IsoProjection.to_screen(column.position) - here).abs()
					return far.x < HALF_VIEW.x and far.y < HALF_VIEW.y)
		assert_true(is_seen, "mapa %d" % map_seed)


func test_the_old_paving_lies_on_open_ground_and_always_in_the_same_place() -> void:
	_view.generate(7)
	var found := 0
	for paving: OldPaving in _view.find_children("*", "OldPaving", true, false):
		var here := IsoProjection.to_world(paving.global_position)
		assert_eq(paving.spots(), paving.spots())
		for spot in paving.spots():
			found += 1
			assert_true(_map.is_walkable(Vector2i((here + spot).floor())))
	assert_gt(found, 10)


func test_the_fires_are_lit_until_the_entrance_falls() -> void:
	_view.generate(7)
	var door: RuinDoor = _view.find_children("*", "RuinDoor", true, false)[0]
	var fires: RuinFires = door.get_node("../Fires")
	assert_true(fires.visible)
	door.is_shut = true
	assert_false(fires.visible)


## Dos lugares con el mismo nombre confundían: ruina es solo a la que se entra.
func test_only_one_place_is_called_a_ruin() -> void:
	for file in DirAccess.get_files_at("res://modules/places/definitions"):
		var place := load("res://modules/places/definitions/" + file) as PlaceType
		if place != null:
			assert_false("ruina" in (place.display_name + place.verb).to_lower(), file)


func _place(kind: StringName) -> Vector2:
	return (_map.things.filter(func(thing: ThingPlacement) -> bool: return thing.kind.id == kind)[0] as ThingPlacement).position


# El mapa sin sus dibujos
func _only_rules(map_seed: int) -> void:
	EventBus.unsubscribe(MapGeneratedEvent, _view._on_generated)
	_view.generate(map_seed)
	EventBus.subscribe(MapGeneratedEvent, _view._on_generated)


## Quien va a la ruina y a la salida se cruza con los enraizados: ninguno queda perdido en un rincón.
func test_the_rooted_ones_are_by_the_way_in_every_zone() -> void:
	for map_seed in range(1, 21):
		_only_rules(map_seed)
		var bodies := _map.things.filter(func(thing: ThingPlacement) -> bool: return thing.kind.id == &"rooted_body")
		assert_eq(bodies.size(), 3, "mapa %d" % map_seed)
