extends GutTest
## Los que viven adentro de una ruina: la estatua que se mueve cuando nadie mira, y los tomados que duermen entre las raíces.

const SEEDS := 40
const LIFE := 20
const RUNS := 4.0      # metros por segundo
const STEP := 0.05     # segundos

var _type: RuinType = load("res://modules/ruins/definitions/buried_ruin.tres")
var _ruins: RuinRepository
var _actors: ActorRepository
var _animals: AnimalRepository
var _health: HealthRepository
var _watch: KeepWatchHandler
var _collapse: RunCollapseHandler
var _guide: GuideAnimalHandler
var _find_way: FindWayHandler
var _finish: FinishEncounterHandler
var _me: int
var _caught: Array[ExplorerCaughtEvent] = []
var _listening: Array[RefCounted] = []


func before_each() -> void:
	EventBus.clear()
	_caught.clear()
	_ruins = RuinRepository.new()
	_actors = ActorRepository.new()
	_animals = AnimalRepository.new()
	_health = HealthRepository.new()
	_me = _actors.add(ActorData.new(Vector2.ZERO, RUNS))
	_health.add(_me, LIFE)
	_ruins.explorers = [_me]
	_animals.explorers = [_me]
	_animals.map = MapData.new(60)
	var grid := WalkGrid.new()
	grid.open(_animals.map)
	_find_way = FindWayHandler.new(grid)
	var get_position := GetPositionHandler.new(_actors)
	var get_health := GetHealthHandler.new(_health)
	var get_day := GetDayHandler.new(DayData.new())
	var random := RandomNumberGenerator.new()
	random.seed = 1
	_guide = GuideAnimalHandler.new(
		_animals, get_position, GetPaceHandler.new(_actors), get_day, GetCampHandler.new(CampData.new()),
		Steering.new(_find_way, random), get_health, random)
	_finish = FinishEncounterHandler.new(_animals, get_day, Clash.new(_animals, get_health, random))
	_watch = KeepWatchHandler.new(_ruins, get_position, AddActorHandler.new(_actors))
	_collapse = RunCollapseHandler.new(_ruins, get_position, get_health)
	var adopt := AdoptDwellerHandler.new(_animals)
	var take := TakeTreasureHandler.new(_ruins)
	var start := StartCollapseHandler.new()
	_listening = [adopt, take, start]
	EventBus.subscribe(RuinDugEvent, func(event: RuinDugEvent) -> void: _find_way.open_inside(event.ruin.bounds(), event.ruin.map))
	EventBus.subscribe(RuinChangedEvent, func(event: RuinChangedEvent) -> void: _find_way.open_inside(event.ruin.bounds(), event.ruin.map))
	EventBus.subscribe(DwellerAppearedEvent, adopt.handle)
	EventBus.subscribe(DwellerStirredEvent, adopt.stir)
	EventBus.subscribe(RuinDugEvent, _watch.appear)
	EventBus.subscribe(TargetUsedEvent, take.handle)
	EventBus.subscribe(TreasureTakenEvent, start.handle)
	EventBus.subscribe(TreasureTakenEvent, _watch.on_treasure_taken)
	EventBus.subscribe(RuinEnteredEvent, _watch.on_entered)
	EventBus.subscribe(RuinCollapsingEvent, _watch.on_collapsing)
	EventBus.subscribe(RuinLeftEvent, _watch.rest)
	EventBus.subscribe(AnimalLeftEvent, _watch.forget)
	EventBus.subscribe(ActorSentEvent, func(event: ActorSentEvent) -> void: _actors.get_actor(event.actor_id).position = event.position)
	EventBus.subscribe(ActorStruckEvent, func(event: ActorStruckEvent) -> void:
		if event.actor_id != _me:
			_animals.remove(event.actor_id)
			EventBus.publish(AnimalLeftEvent.new(event.actor_id)))
	EventBus.subscribe(ExplorerCaughtEvent, func(event: ExplorerCaughtEvent) -> void: _caught.append(event))


func after_all() -> void:
	EventBus.clear()


func test_everyone_is_asleep_and_has_a_place() -> void:
	for ruin_seed in SEEDS:
		var ruin := _dig(ruin_seed)
		assert_eq(ruin.dwellers.size(), 3)
		for dweller in ruin.dwellers:
			assert_eq(_mood(dweller), Mood.Kind.ASLEEP)
			for place in dweller.places:
				assert_true(ruin.is_floor(place))
		assert_gt(_guardian(ruin).places.size(), 2)


func test_running_nearby_wakes_a_sleeper_but_walking_softly_does_not() -> void:
	var ruin := _dig(1)
	var sleeper := _sleeper(ruin)
	_stand(sleeper.places[0] + _towards_middle(ruin, sleeper) * 3)
	_walk(true)
	_let_pass(ruin, 3)
	assert_eq(_mood(sleeper), Mood.Kind.ASLEEP)
	_walk(false)
	_let_pass(ruin, AnimalData.STIRS * 0.7)
	assert_gt(_animals.get_animal(sleeper.id).unrest, 0.5, "se inquieta")
	_actors.get_actor(_me).is_walking = false
	_let_pass(ruin, 3)
	assert_eq(_animals.get_animal(sleeper.id).unrest, 0.0, "y con el silencio se vuelve a dormir")
	assert_true(_animals.get_animal(sleeper.id).is_asleep)
	_walk(false)
	_let_pass(ruin, AnimalData.STIRS + 0.1)
	_actors.get_actor(_me).is_walking = false
	assert_eq(_mood(sleeper), Mood.Kind.ASLEEP, "primero se levanta")
	_let_pass(ruin, 2)
	assert_eq(_mood(sleeper), Mood.Kind.CHASING)
	_let_pass(ruin, 3)
	assert_eq(_caught.size(), 1)


func test_standing_still_does_not_wake_anyone_but_touching_does() -> void:
	var ruin := _dig(1)
	var sleeper := _sleeper(ruin)
	_stand(sleeper.places[0] + _towards_middle(ruin, sleeper) * 2)
	_let_pass(ruin, 3)
	assert_eq(_mood(sleeper), Mood.Kind.ASLEEP)
	_stand(sleeper.places[0] + _towards_middle(ruin, sleeper) * 1.0)
	_let_pass(ruin, 2.5)
	assert_eq(_caught.size(), 1)


## Nunca se la ve moverse, y cuando el explorador llega al fondo ya está ahí.
func test_the_statue_moves_only_when_unseen() -> void:
	for ruin_seed in SEEDS:
		var ruin := _dig(ruin_seed)
		var statue := _guardian(ruin)
		var first := statue.places[0]
		_stand(first + Vector2(1, 1))
		_watch.handle()
		assert_eq(_place(statue), first, "a la vista no se mueve")
		_stand(ruin.rooms[RuinPlan.Room.HALFWAY].get_center())
		_watch.handle()
		assert_ne(_place(statue), first, "ruina %d" % ruin_seed)
		assert_true(ruin.rooms[RuinPlan.Room.DEEPEST].has_point(_place(statue)))
		assert_eq(_mood(statue), Mood.Kind.ASLEEP, "todavía es una estatua")


## Despierta con el derrumbe y persigue, pero quien corre siempre llega antes. Y los que duermen tampoco lo alcanzan.
func test_whoever_runs_escapes_from_everyone() -> void:
	var closest := INF
	for ruin_seed in SEEDS:
		var ruin := _dig(ruin_seed)
		var statue := _guardian(ruin)
		_stand(ruin.rooms[RuinPlan.Room.HALFWAY].get_center())
		_watch.handle()
		_stand(ruin.treasures[1].position)
		_take(ruin, 1)
		assert_true(statue.is_awake)
		var steps := StartCollapseHandler.new()._steps_from(ruin, ruin.cell_at(ruin.way_out))
		_let_pass(ruin, 1.2)
		var seconds := 0.0
		_walk(false)
		while _place_of(_me).distance_to(ruin.way_out) > RunRuinsHandler.WAY_OUT and seconds < 60 and _caught.is_empty():
			_actors.get_actor(_me).position = _next(ruin, steps, RUNS * STEP)
			_let_pass(ruin, STEP)
			seconds += STEP
			if _animals.has_animal(statue.id) and seconds > 2:
				closest = minf(closest, _place(statue).distance_to(_place_of(_me)))
		assert_lt(_place(statue).distance_to(_place_of(_me)), 16.0, "lo sigue hasta la puerta, ruina %d" % ruin_seed)
		assert_true(_caught.is_empty(), "ruina %d a los %.1f s" % [ruin_seed, seconds])
	gut.p("Lo más cerca que estuvo: %.1f m" % closest)
	assert_lt(closest, 7.0, "se la tiene que sentir cerca")


func test_after_a_fight_it_is_stunned_and_comes_back() -> void:
	var ruin := _dig(1)
	var sleeper := _sleeper(ruin)
	_animals.get_animal(sleeper.id).is_asleep = false
	_stand(sleeper.places[0] + _towards_middle(ruin, sleeper) * 0.8)
	_let_pass(ruin, 0.1)
	assert_eq(_caught.size(), 1)
	var encounter := EncounterData.new(_me, [FoeData.new(sleeper.id, sleeper.type)], [], RandomNumberGenerator.new())
	_finish.handle(EncounterEndedEvent.new(encounter, EncounterResult.Kind.FLED, 0))
	_caught.clear()
	_let_pass(ruin, 3)
	assert_eq(_caught.size(), 0, "da tiempo a irse")
	_let_pass(ruin, 2)
	assert_eq(_caught.size(), 1)


func test_when_the_explorer_leaves_they_go_back_to_sleep() -> void:
	var ruin := _dig(1)
	var sleeper := _sleeper(ruin)
	_animals.get_animal(sleeper.id).wake()
	_actors.get_actor(sleeper.id).position = ruin.arrival
	RuinExit.leave(_me, ruin, true)
	assert_eq(_place(sleeper), sleeper.places[0])
	_let_pass(ruin, 3)
	assert_eq(_mood(sleeper), Mood.Kind.ASLEEP)
	assert_eq(ruin.inside.size(), 0)


func _dig(ruin_seed: int) -> RuinData:
	for id in _animals.ids():
		_animals.remove(id)
	_find_way.forget_insides()
	var map := MapData.new(60)
	map.start = Vector2(ruin_seed, 1)
	map.things = [ThingPlacement.new(_type.door, Vector2(20, 20))]
	DigRuinsHandler.new(_ruins).handle(map, [_type])
	var ruin := _ruins.ruins[0]
	ruin.inside = [_me]
	EventBus.publish(RuinEnteredEvent.new(_me, ruin))
	_stand(ruin.arrival)
	return ruin


func _guardian(ruin: RuinData) -> DwellerData:
	return ruin.dwellers.filter(func(one: DwellerData) -> bool: return one.is_guardian())[0]


func _sleeper(ruin: RuinData) -> DwellerData:
	return ruin.dwellers.filter(func(one: DwellerData) -> bool: return not one.is_guardian())[0]


func _mood(dweller: DwellerData) -> Mood.Kind:
	return _animals.get_animal(dweller.id).mood


func _place(dweller: DwellerData) -> Vector2:
	return _place_of(dweller.id)


func _place_of(id: int) -> Vector2:
	return _actors.get_actor(id).position


func _towards_middle(ruin: RuinData, dweller: DwellerData) -> Vector2:
	return dweller.places[0].direction_to(ruin.rooms[RuinPlan.Room.LOOSE].get_center())


func _stand(place: Vector2) -> void:
	_actors.get_actor(_me).position = place
	_actors.get_actor(_me).is_walking = false


func _walk(is_quiet: bool) -> void:
	_actors.get_actor(_me).is_walking = true
	_actors.get_actor(_me).is_quiet = is_quiet


func _take(ruin: RuinData, which: int) -> void:
	var treasure := ruin.treasures[which]
	EventBus.publish(TargetUsedEvent.new(_me, TargetData.new(OfferTreasuresHandler.KIND, treasure.id, treasure.position)))


func _let_pass(ruin: RuinData, seconds: float) -> void:
	for i in maxi(1, roundi(seconds / STEP)):
		_collapse.handle(STEP)
		for dweller in ruin.dwellers:
			if _caught.is_empty() and _animals.has_animal(dweller.id):
				var actor := _actors.get_actor(dweller.id)
				var next := actor.position + _guide.handle(dweller.id, STEP) * STEP
				if ruin.is_floor(next):
					actor.position = next


func _next(ruin: RuinData, steps: Dictionary[Vector2i, float], reach: float) -> Vector2:
	var place := _place_of(_me)
	var here := ruin.cell_at(place)
	var next := here
	for side: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		if steps.get(here + side, INF) < steps.get(next, INF):
			next = here + side
	return place.move_toward(ruin.origin + Vector2(next) + Vector2(0.5, 0.5) if next != here else ruin.way_out, reach)
