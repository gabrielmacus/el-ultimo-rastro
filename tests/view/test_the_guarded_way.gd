extends GutTest
## El paso a la otra zona lo cuidan los que cuidan a la planta. Hay varias maneras de pasar, y siempre queda una. Con el juego de verdad.

const ROOT: PlaceType = preload("res://modules/places/definitions/mother_root.tres")
const NIGHT := DayPhase.NIGHT_START + 10

var _main: Node
var _player: PlayerView
var _me: int
var _tribes: TribeRepository
var _caught: Array[ExplorerCaughtEvent] = []


func before_each() -> void:
	_main = (load("res://main.tscn") as PackedScene).instantiate()
	_main.set("map_seed", 7)
	add_child(_main)
	_player = _main.get_node("Player")
	_me = _player.explorer_id
	_tribes = TribesModule.get_guards._tribes
	_caught.clear()
	EventBus.subscribe(ExplorerCaughtEvent, func(event: ExplorerCaughtEvent) -> void: _caught.append(event))
	await wait_physics_frames(3)


func after_each() -> void:
	get_tree().paused = false
	_main.free()


func test_two_of_those_who_tend_the_plant_guard_it_and_stay_there() -> void:
	assert_eq(_tribes.guards.size(), 2)
	for id in _tribes.guards:
		assert_eq(_tribes.tribe_of(id).bond, Bond.Kind.TENDS)
		assert_lt(ActorsModule.get_position.handle(id).distance_to(_tribes.post), 5.0)
	assert_eq(_tribes.count(true), PopulateTribesHandler.RESIDENTS, "aparte de los de la aldea")
	await wait_physics_frames(60)
	for id in _tribes.guards:
		assert_lt(ActorsModule.get_position.handle(id).distance_to(AnimalsModule.guide_animal._animals.get_animal(id).home), 1.0)


func test_by_day_you_can_ask_bring_a_flower_or_fight() -> void:
	_enter()
	assert_eq(_offered(), ["root_ask", "root_flower", "root_force"])
	assert_eq(_possible(), ["root_force"], "sin nada, solo a la fuerza")
	_tribes.opinions[_tribes.guardian].trust = 2
	assert_eq(_possible(), ["root_ask", "root_force"])
	GatheringModule._bring_resources.handle({load("res://modules/gathering/definitions/resources/moon_flower.tres"): 1} as Dictionary[ResourceType, int])
	assert_eq(_possible(), ["root_ask", "root_flower", "root_force"])


func test_looking_infected_is_not_enough_to_be_let_through() -> void:
	EventBus.publish(InfectionSpreadEvent.new(_me, 4, 0, null))
	InfectionModule.get_infection._infections.grow(_me, null)
	InfectionModule.get_infection._infections.grow(_me, null)
	assert_gte(TribesModule.get_attitude.handle(_tribes.guardian, _me), Attitude.Kind.FRIENDLY)
	_enter()
	assert_does_not_have(_possible(), "root_ask", "hay que haber hecho algo por ellos")


func test_at_night_you_can_try_to_slip_by() -> void:
	DayModule.get_day.handle().minutes = NIGHT
	_enter()
	assert_eq(_offered(), ["root_ask", "root_flower", "root_sneak"])
	assert_has(_possible(), "root_sneak")


func test_forcing_it_is_a_fight_with_all_of_them_and_the_way_stays() -> void:
	_enter()
	PlacesModule.choose_option.handle(_option("root_force"))
	PlacesModule.leave_place.handle()
	assert_eq(_caught.size(), 1)
	assert_eq(_caught[0].animals.size(), 2)
	assert_eq(JourneyModule.get_zone.handle(), 1, "todavía no pasó")
	for id: int in _tribes.guards.duplicate():
		EventBus.publish(AnimalFellEvent.new(_me, id, _tribes.guardian.fighter))
	_enter()
	assert_false(PlacesModule.can_choose.is_watched())
	assert_eq(_offered(), ["root_pass"], "sin nadie, se pasa")
	assert_eq(_possible(), ["root_pass"])


## Aunque los Odrakai lo quieran muerto, de día, de noche o sin nadie, siempre hay por dónde.
func test_being_their_enemy_never_closes_the_way() -> void:
	_tribes.opinions[_tribes.guardian].trust = -5
	_enter()
	assert_has(_possible(), "root_force")
	DayModule.get_day.handle().minutes = NIGHT
	assert_has(_possible(), "root_sneak")
	for id: int in _tribes.guards.duplicate():
		EventBus.publish(AnimalFellEvent.new(_me, id, _tribes.guardian.fighter))
	assert_eq(_possible(), ["root_pass"])


func test_whoever_falls_is_replaced_in_the_morning() -> void:
	EventBus.publish(AnimalFellEvent.new(_me, _tribes.guards[0], _tribes.guardian.fighter))
	assert_eq(_tribes.guards.size(), 1)
	EventBus.publish(DayStartedEvent.new())
	assert_eq(_tribes.guards.size(), 2)


## Aunque lo quieran lejos: de noche, despacio, no lo oyen. Corriendo, sí.
func test_at_night_they_only_hear_you() -> void:
	DayModule.get_day.handle().minutes = NIGHT
	var animals := AnimalsModule.guide_animal._animals
	animals.quiet_until = INF
	var guard := _tribes.guards[0]
	animals.get_animal(guard).welcome = Feeling.Kind.GUARDS
	var beside := ActorsModule.get_position.handle(guard) + Vector2(2, 0)
	for is_quiet: bool in [true, false] as Array[bool]:
		ActorsModule.place_actor.handle(_me, beside)
		ActorsModule.move_actor.handle(_me, Vector2.RIGHT, is_quiet)
		AnimalsModule.guide_animal.handle(guard, 0.1)
		assert_eq(animals.get_animal(guard).mood == Mood.Kind.ROAMING, is_quiet)


## Pase lo que pase con ellos, por el fondo de la ruina siempre se sale, y con lo que se sacó.
func test_the_tunnel_at_the_bottom_of_the_ruin_leads_out_too() -> void:
	var ruin := RuinsModule.find_ruin._ruins.ruins[0]
	EventBus.publish(ActorSentEvent.new(_me, ruin.passage()))
	await wait_physics_frames(2)
	assert_eq(RuinsModule.find_ruin.handle(_me), ruin)
	ruin.carried.append(ruin.treasures[0])
	var here := PlacesModule._offer_places.handle(ruin.passage()).filter(func(offer: TargetData) -> bool:
		return PlacesModule.find_place.handle(offer.id).type == ruin.type.passage)
	assert_eq(here.size(), 1)
	PlacesModule.enter_place.handle(_me, here[0].id)
	var option := ruin.type.passage.options[0]
	assert_true(PlacesModule.can_choose.handle(option), "no pide nada")
	var left: Array[RuinLeftEvent] = []
	EventBus.subscribe(RuinLeftEvent, func(event: RuinLeftEvent) -> void: left.append(event))
	PlacesModule.choose_option.handle(option)
	PlacesModule.leave_place.handle()
	assert_eq(JourneyModule.get_zone.handle(), 2)
	_main.call("_open_map", 8)
	assert_null(RuinsModule.find_ruin.handle(_me))
	assert_eq(left.size(), 1)
	assert_false(left[0].was_thrown_out)
	assert_false(left[0].resources.is_empty() and left[0].cards.is_empty(), "con lo suyo")


func test_the_collapse_buries_the_tunnel() -> void:
	var ruin := RuinsModule.find_ruin._ruins.ruins[0]
	EventBus.publish(RuinCollapsingEvent.new(ruin))
	assert_false(PlacesModule._offer_places.handle(ruin.passage()).any(func(offer: TargetData) -> bool:
		return PlacesModule.find_place.handle(offer.id).type == ruin.type.passage))


## Al aparecer en otro lado con un gesto a medias, no se mezclan dos dibujos.
func test_appearing_elsewhere_does_not_break_a_gesture() -> void:
	var shape: PlayerSprite = _player.get_node("Shape")
	_player.work(&"pick_up", Vector2.RIGHT, 0.4)
	var drawn := shape.picture.texture
	_player.global_position += Vector2(900, 0)
	for i in 4:
		await wait_physics_frames(1)
		assert_eq(shape.picture.texture, drawn)
	_player.stop_working()
	assert_ne(shape.picture.texture, drawn)


func _enter() -> void:
	PlacesModule.enter_place._places.current = null
	var here := PlacesModule._offer_places.handle(_tribes.post)
	assert_eq(PlacesModule.find_place.handle(here[0].id).type, ROOT)
	PlacesModule.enter_place._places.outcome = null
	PlacesModule.enter_place._places.visitor_id = _me
	PlacesModule.enter_place._places.current = PlacesModule.find_place.handle(here[0].id)


func _offered() -> Array:
	return ROOT.options.filter(PlacesModule.can_choose.is_offered).map(_name)


func _possible() -> Array:
	return ROOT.options.filter(func(option: PlaceOption) -> bool:
		return PlacesModule.can_choose.is_offered(option) and PlacesModule.can_choose.handle(option)).map(_name)


func _name(option: PlaceOption) -> String:
	return option.text.trim_prefix("@")


func _option(called: String) -> PlaceOption:
	return ROOT.options.filter(func(option: PlaceOption) -> bool: return _name(option) == called)[0]
