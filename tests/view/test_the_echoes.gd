extends GutTest
## Los enraizados del camino y la pared tallada: están donde se pasa, se llega y cuentan algo. Con el juego de verdad.

var _main: Node
var _me: int


func after_each() -> void:
	get_tree().paused = false
	_main.free()


func test_there_are_three_by_the_way() -> void:
	assert_eq(_places(&"rooted_body").size(), 3)


func test_listening_leaves_a_clue_and_costs_life() -> void:
	var before: int = HealthModule.get_health.handle(_me)
	var body := _places(&"rooted_body")[0]
	_choose(body, 0)
	assert_eq(CluesModule.get_clues.handle(load("res://modules/clues/definitions/questions/why.tres") as ClueQuestion).size(), 1)
	assert_eq(HealthModule.get_health.handle(_me), before - 2)
	assert_eq(_places(&"rooted_body").size(), 2, "se escucha una vez")


func test_the_carved_wall_is_at_the_bottom_of_the_ruin() -> void:
	var ruin := RuinsModule.find_ruin._ruins.ruins[0]
	var wall := _places(&"mural")
	assert_eq(wall.size(), 1)
	assert_true(ruin.rooms[RuinPlan.Room.DEEPEST].grow(0.1).has_point(wall[0].position))


## Los del camino no se levantan: pelear es cosa de los que respiran, adentro de la ruina.
func test_the_ones_by_the_way_are_not_alive() -> void:
	for body in _places(&"rooted_body"):
		for option in body.type.options:
			assert_true(option.outcomes.all(func(outcome: PlaceOutcome) -> bool: return outcome.ambush == null))


func before_each() -> void:
	_main = (load("res://main.tscn") as PackedScene).instantiate()
	_main.set("map_seed", 7)
	add_child(_main)
	_me = (_main.get_node("Player") as PlayerView).explorer_id
	await wait_physics_frames(3)


func _places(id: StringName) -> Array[PlaceData]:
	return PlacesModule.find_place._places._places.filter(func(place: PlaceData) -> bool: return place.type.id == id)


func _choose(place: PlaceData, option: int) -> void:
	PlacesModule.enter_place.handle(_me, place.id)
	PlacesModule.choose_option.handle(place.type.options[option])
	PlacesModule.leave_place.handle()
