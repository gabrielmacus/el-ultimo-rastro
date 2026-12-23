extends GutTest
## Las plantas de adorno: solo se ven.

var _main: Main
var _map: MapData


func before_each() -> void:
	_main = (load("res://main.tscn") as PackedScene).instantiate()
	_main.map_seed = 7
	_main.tree_entered.connect(func() -> void: EventBus.subscribe(MapGeneratedEvent, func(event: MapGeneratedEvent) -> void: _map = event.map))
	add_child_autofree(_main)


func after_all() -> void:
	EventBus.clear()


func test_they_leave_room_around_what_can_be_gathered() -> void:
	var view: UndergrowthView = _main.get_node("Map/Undergrowth")
	assert_gt(view.get_child_count(), 100)
	for child in view.get_children():
		if child is Sprite2D:
			var place := IsoProjection.to_world((child as Sprite2D).position)
			var cell := Vector2(Vector2i(place)) + Vector2(0.5, 0.5)
			for thing in _map.things:
				if thing.kind != view.tree and cell.distance_to(thing.position) < UndergrowthView.CLEAR:
					fail_test("una planta tapa algo en %s" % place)
					return


func test_the_same_map_always_has_the_same_plants() -> void:
	var view: UndergrowthView = _main.get_node("Map/Undergrowth")
	var before := view.get_child(view.get_child_count() - 1)
	var place := (before as Node2D).position
	EventBus.publish(MapGeneratedEvent.new(_map))
	await wait_physics_frames(2)
	assert_eq((view.get_child(view.get_child_count() - 1) as Node2D).position, place)
