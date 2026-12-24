extends GutTest
## Los peligros del entorno: a cualquiera le pasa lo mismo.

const HERE := Vector2(20, 20)
const EXPLORER_HEALTH := 20

var _actors: ActorRepository
var _health: HealthRepository
var _hazards: HazardRepository
var _run: RunHazardsHandler
var _condition: GetConditionHandler
var _pace: GetPaceHandler
var _me: int
var _animal: int
var _pit: HazardType = load("res://modules/hazards/definitions/hunting_pit.tres")
var _rock: HazardType = load("res://modules/hazards/definitions/rolling_rock.tres")
var _struck: Array[ActorStruckEvent] = []
var _listening: Array[RefCounted] = []   # el bus no los retiene


func before_each() -> void:
	EventBus.clear()
	_struck.clear()
	_actors = ActorRepository.new()
	_health = HealthRepository.new()
	_hazards = HazardRepository.new()
	_hazards.map = MapData.new(60)
	_condition = GetConditionHandler.new(_actors)
	_pace = GetPaceHandler.new(_actors)
	_run = RunHazardsHandler.new(_hazards, GetPositionHandler.new(_actors), GetHealthHandler.new(_health))
	var suffer := SufferHazardHandler.new(_actors)
	var change := ChangeHealthHandler.new(_health)
	_listening = [suffer, change]
	EventBus.subscribe(ActorFellEvent, suffer.fall)
	EventBus.subscribe(ActorStruckEvent, suffer.handle)
	EventBus.subscribe(ActorSentEvent, func(event: ActorSentEvent) -> void: _actors.get_actor(event.actor_id).position = event.position)
	EventBus.subscribe(ActorSentEvent, suffer.land_elsewhere)
	EventBus.subscribe(ActorStruckEvent, func(event: ActorStruckEvent) -> void:
		_struck.append(event)
		change.handle(event.actor_id, -event.damage))
	EventBus.subscribe(ActorClimbedEvent, suffer.climb)
	EventBus.subscribe(ActorFreedEvent, suffer.let_go)
	_me = _actors.add(ActorData.new(HERE, 4))
	_health.add(_me, EXPLORER_HEALTH)
	_hazards.explorers = [_me]
	_animal = _actors.add(ActorData.new(HERE + Vector2(10, 0), 4))
	_health.add(_animal, 30)
	_hazards.others = {_animal: &"wild"}


func after_all() -> void:
	EventBus.clear()


func test_a_pit_holds_whoever_steps_on_it_for_a_while() -> void:
	for id: int in [_me, _animal]:
		var place := _actors.get_actor(id).position
		var pit := _hazards.add(_pit, place)
		_fall()

		assert_eq(_struck.back().actor_id, id)
		assert_true(_condition.is_held(id))
		assert_eq(_pace.handle(id), 0.0, "adentro no se camina")
		assert_true(pit.is_open, "ahora se ve")
	_climb_out(_me, _pit.holds_explorer)
	assert_false(_condition.is_held(_me))
	assert_true(_condition.is_held(_animal), "a un animal le cuesta más salir")
	_climb_out(_animal, _pit.holds_others)
	assert_false(_condition.is_held(_animal))


func test_an_open_pit_catches_you_every_time() -> void:
	var pit := _hazards.add(_pit, HERE)
	_health.change_maximum(_me, 100)
	_health.change(_me, 100)
	for time in 3:
		var before := _health.health_of(_me)
		_actors.get_actor(_me).position = HERE + Vector2(pit.hole() - 0.05, 0) * (0.5 if time == 0 else 1.0)
		_fall()
		assert_eq(_struck.size(), time + 1, "vez %d" % (time + 1))
		assert_eq(_health.health_of(_me), before - _pit.damage, "siempre lastima lo mismo")
		assert_true(_condition.is_down(_me))
		_climb_out(_me, _pit.holds_explorer)
		assert_false(_condition.is_held(_me))


func test_the_pit_an_animal_opened_catches_the_explorer() -> void:
	var pit := _hazards.add(_pit, HERE + Vector2(10, 0))
	pit.side = &"wild"
	_hazards.others[_animal] = &"other"
	_fall()
	assert_true(pit.is_open)
	assert_eq(_struck.back().actor_id, _animal)
	_actors.get_actor(_me).position = pit.position
	_fall()
	assert_eq(_struck.back().actor_id, _me)
	var neighbor := _actors.add(ActorData.new(pit.position, 4))
	_health.add(neighbor, 40)
	_hazards.others[neighbor] = &"wild"
	_fall()
	assert_eq(_struck.back().actor_id, neighbor, "abierto, también los que lo cavaron")


func test_you_climb_out_on_the_side_you_came_from_and_stay_out() -> void:
	var pit := _hazards.add(_pit, HERE)
	for way: Vector2 in [Vector2.RIGHT, Vector2.UP, Vector2(-1, 1).normalized()] as Array[Vector2]:
		_actors.get_actor(_me).position = HERE + way * 0.5
		_health.change(_me, EXPLORER_HEALTH)
		_struck.clear()
		_climb_out(_me, _pit.holds_explorer)
		assert_false(_condition.is_held(_me))
		assert_gt(_place_of_me().distance_to(HERE), pit.hole(), "queda parado afuera")
		assert_gt((_place_of_me() - HERE).dot(way), 0.0)
		_run_for(1)
		assert_eq(_struck.size(), 1, "quieto, no vuelve a caer")


func test_those_who_dug_the_pit_know_where_it_is() -> void:
	var pit := _hazards.add(_pit, HERE + Vector2(10, 0))
	pit.side = &"wild"
	_fall()

	assert_eq(_struck.size(), 0)
	_hazards.others[_animal] = &"other"
	_fall()
	assert_eq(_struck.size(), 1)


func test_the_rock_warns_and_then_runs_over_everyone_on_its_way() -> void:
	_roll(HERE - Vector2(9, 0), HERE + Vector2(16, 0))
	_run.handle(_rock.warns_for - 0.1)
	assert_eq(_struck.size(), 0)
	_run.handle(0.2)
	_run_for(8)

	assert_eq(_struck.map(func(event: ActorStruckEvent) -> int: return event.actor_id), [_me, _animal], "una vez a cada uno")
	assert_eq(_health.health_of(_animal), 30 - _rock.damage)
	assert_true(_condition.is_lame(_animal))
	assert_false(_condition.is_held(_me), "la piedra no deja atrapado")


func test_stepping_aside_is_enough() -> void:
	_roll(HERE - Vector2(9, 0), HERE + Vector2(8, 0))
	_actors.get_actor(_me).position += Vector2(0, 1.5)
	_run_for(8)

	assert_eq(_struck.size(), 0)


func test_a_rock_never_kills_the_explorer() -> void:
	_health.change(_me, 2 - EXPLORER_HEALTH)
	_roll(HERE - Vector2(3, 0), HERE + Vector2(3, 0))
	_run_for(5)
	assert_eq(_health.health_of(_me), 1)


func test_the_spikes_beat_an_explorer_who_was_already_hurt() -> void:
	var beaten: Array[ExplorerBeatenEvent] = []
	EventBus.subscribe(ExplorerBeatenEvent, func(event: ExplorerBeatenEvent) -> void: 
		beaten.append(event)
		_actors.get_actor(event.explorer_id).position = Vector2(40, 40))   # despierta en otro lado
	_health.change(_me, _pit.damage - EXPLORER_HEALTH)
	_hazards.add(_pit, HERE)
	_fall()
	assert_eq(_health.health_of(_me), 0)
	assert_eq(beaten.size(), 0, "primero se lo ve tendido")
	assert_eq(_pace.handle(_me), 0.0)
	_run_for(RunHazardsHandler.LIES + 0.2)
	assert_eq(beaten.size(), 1, "y es la misma derrota que en una pelea")
	assert_false(_condition.is_held(_me))


func test_the_spikes_never_beat_an_explorer_with_all_the_health() -> void:
	var worst := EXPLORER_HEALTH - 2 * 3   # de la marca con que empieza a la última
	assert_lt(_pit.damage, worst)
	assert_gt(_pit.damage, EXPLORER_HEALTH / 2, "pero cuesta caro")


func test_nobody_falls_and_leaves_as_if_nothing() -> void:
	_health.change_maximum(_animal, 100)
	_health.change(_animal, 100)
	for id: int in [_me, _animal]:
		var before := _health.health_of(id)
		var pit := _hazards.add(_pit, _actors.get_actor(id).position)
		_run.handle(0.1)
		assert_eq(_health.health_of(id), before, "todavía está cayendo")
		assert_eq(_pace.handle(id), 0.0)
		_climb_out(id, _pit.holds_explorer if id == _me else _pit.holds_others)
		assert_false(_condition.is_held(id))
		assert_lt(_health.health_of(id), before, "sale lastimado")
		assert_lt(_pace.handle(id), 1.0, "y más lento")
		_hazards.hazards.erase(pit)


func test_a_rock_that_kills_an_animal_leaves_what_it_drops() -> void:
	var animals := AnimalRepository.new()
	animals.add(_animal, AnimalData.new(load("res://modules/animals/definitions/jaguar.tres") as AnimalType))
	_health.change(_animal, 1 - 30)
	var crushed: Array[AnimalCrushedEvent] = []
	EventBus.subscribe(AnimalCrushedEvent, func(event: AnimalCrushedEvent) -> void: crushed.append(event))
	var crush := BeCrushedHandler.new(animals, GetHealthHandler.new(_health), GetPositionHandler.new(_actors))
	EventBus.subscribe(ActorStruckEvent, crush.handle)
	_hazards.add(_pit, HERE + Vector2(10, 0))
	_fall()

	assert_eq(crushed.size(), 1)
	assert_not_null(crushed[0].dropped)
	var pit := _hazards.hazards[0]
	assert_eq(crushed[0].hazard, pit, "se lo ve en ese pozo")
	assert_gt(crushed[0].position.distance_to(pit.position), pit.hole(), "lo que deja, afuera")
	assert_lt(crushed[0].position.distance_to(pit.position), pit.hole() + 1)
	assert_false(animals.has_animal(_animal))


func test_the_spikes_can_kill_a_jaguar_but_not_the_explorer() -> void:
	var jaguar: AnimalType = load("res://modules/animals/definitions/jaguar.tres")
	assert_gt(_pit.damage_others, jaguar.health / 2, "conviene llevarlo hasta ahí")
	_hazards.add(_pit, HERE + Vector2(10, 0))
	_fall()
	assert_eq(_health.health_of(_animal), 0)
	_hazards.add(_pit, HERE)
	_fall()
	assert_eq(_health.health_of(_me), EXPLORER_HEALTH - _pit.damage)


func test_a_hollow_pit_sends_the_explorer_down_and_stays_open() -> void:
	var hollow: HazardType = load("res://modules/hazards/definitions/hollow_pit.tres")
	var sent: Array[ActorSentEvent] = []
	EventBus.subscribe(ActorSentEvent, func(event: ActorSentEvent) -> void: sent.append(event))
	var pit := _hazards.add(hollow, HERE)
	pit.leads_to = Vector2(300, 300)
	_fall()
	assert_eq(sent.size(), 1)
	assert_eq(sent[0].position, pit.leads_to)
	assert_true(_condition.is_dazed(_me), "queda aturdido un momento")
	assert_lt(_health.health_of(_me), EXPLORER_HEALTH)
	_run_for(RunHazardsHandler.DAZED + 0.1)
	assert_false(_condition.is_held(_me))
	var before := _health.health_of(_me)
	_actors.get_actor(_me).position = HERE
	_fall()
	assert_eq(sent.size(), 2, "abierto, se baja a propósito")
	assert_eq(_health.health_of(_me), before, "y sin golpe")
	_run_for(RunHazardsHandler.DAZED + 0.1)
	_actors.get_actor(_me).position = HERE
	ShutHollowHandler.new(_hazards).handle(Rect2(290, 290, 40, 40))
	_fall()
	assert_eq(sent.size(), 2, "derrumbada, ya no se baja")
	assert_true(pit.is_filled, "y se ve tapado")


func test_a_loose_slab_bears_you_a_moment() -> void:
	var slab_type: HazardType = load("res://modules/hazards/definitions/loose_floor.tres")
	var creaks: Array[FloorCreakedEvent] = []
	EventBus.subscribe(FloorCreakedEvent, func(event: FloorCreakedEvent) -> void: creaks.append(event))
	var slab := _hazards.add(slab_type, HERE)
	slab.leads_to = Vector2(300, 300)
	_run.handle(slab_type.bears / 2)
	assert_eq(creaks.size(), 1, "avisa")
	assert_eq(_struck.size(), 0)
	_run.handle(slab_type.bears)
	_fall()
	assert_eq(_struck.size(), 1)


func test_the_limp_goes_away_in_the_camp() -> void:
	EventBus.clear()
	ActorsModule.register()
	for cure: GameEvent in [RestedEvent.new(60, 10), SleptEvent.new(50), WokeUpEvent.new(HERE)] as Array[GameEvent]:
		var id := ActorsModule.add_actor.handle(HERE, 4)
		EventBus.publish(ExplorerJoinedEvent.new(id, null))
		EventBus.publish(ActorStruckEvent.new(id, HazardData.new(1, _rock, HERE), 1, 0))
		assert_almost_eq(ActorsModule.get_pace.handle(id), GetPaceHandler.LAME, 0.001)
		EventBus.publish(cure)
		assert_eq(ActorsModule.get_pace.handle(id), 1.0)


# Lo que tarda en llegar al fondo
func _fall() -> void:
	_run_for(RunHazardsHandler.LANDS + 0.1)


# Hasta que sale, moviéndose como en el juego
func _climb_out(id: int, seconds: float) -> void:
	for i in roundi((RunHazardsHandler.LANDS + seconds + 0.1) / 0.02):
		_run.handle(0.02)
		_actors.get_actor(id).position += _condition.slips(id) * 0.02


func _place_of_me() -> Vector2:
	return _actors.get_actor(_me).position


func _roll(from: Vector2, to: Vector2) -> void:
	var rock := _hazards.add(_rock, from)
	rock.way = [from, to]


func _run_for(seconds: float) -> void:
	for i in roundi(seconds / 0.05):
		_run.handle(0.05)

