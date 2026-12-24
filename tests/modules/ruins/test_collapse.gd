extends GutTest
## La huida: al sacar la máscara la ruina se cae desde el fondo hacia la salida. Se gana corriendo, sin reflejos, y nunca encierra.

const SEEDS := 60
const LIFE := 20
const RUNS := 4.0   # metros por segundo

var _type: RuinType = load("res://modules/ruins/definitions/buried_ruin.tres")
var _ruins: RuinRepository
var _actors: ActorRepository
var _health: HealthRepository
var _run: RunCollapseHandler
var _me: int
var _other: int
var _struck: Array[ActorStruckEvent] = []
var _listening: Array[RefCounted] = []


func before_each() -> void:
	EventBus.clear()
	_struck.clear()
	_ruins = RuinRepository.new()
	_actors = ActorRepository.new()
	_health = HealthRepository.new()
	_me = _actors.add(ActorData.new(Vector2.ZERO, RUNS))
	_other = _actors.add(ActorData.new(Vector2.ZERO, RUNS))
	_health.add(_me, LIFE)
	_health.add(_other, LIFE)
	_ruins.explorers = [_me]
	var get_health := GetHealthHandler.new(_health)
	_run = RunCollapseHandler.new(_ruins, GetPositionHandler.new(_actors), get_health)
	var take := TakeTreasureHandler.new(_ruins)
	var start := StartCollapseHandler.new()
	var crawl := CrawlOutHandler.new(_ruins, get_health)
	_listening = [take, start, crawl]
	EventBus.subscribe(TargetUsedEvent, take.handle)
	EventBus.subscribe(TreasureTakenEvent, start.handle)
	EventBus.subscribe(ActorStruckEvent, func(event: ActorStruckEvent) -> void:
		_struck.append(event)
		_health.change(event.actor_id, -event.damage))
	EventBus.subscribe(ActorStruckEvent, crawl.handle)
	EventBus.subscribe(ActorSentEvent, func(event: ActorSentEvent) -> void: _actors.get_actor(event.actor_id).position = event.position)


func after_all() -> void:
	EventBus.clear()


func test_only_what_holds_the_ruin_brings_it_down() -> void:
	var ruin := _dig(1)
	_take(ruin, 0)
	_take(ruin, 2)
	assert_null(ruin.collapse)
	_take(ruin, 1)
	assert_not_null(ruin.collapse)


## Quien arranca enseguida sale sin un rasguño, y corre un buen rato.
func test_running_gets_you_out_unharmed() -> void:
	var shortest := INF
	var longest := 0.0
	for ruin_seed in SEEDS:
		var ruin := _escape(ruin_seed)
		var seconds := _run_out(ruin, RUNS, 1.5)
		assert_eq(_struck.size(), 0, "ruina %d" % ruin_seed)
		shortest = minf(shortest, seconds)
		longest = maxf(longest, seconds)
	gut.p("De la máscara a la salida: de %.1f a %.1f segundos" % [shortest, longest])
	assert_gt(shortest, 14.0)
	assert_lt(longest, 30.0)


## Quien se queda mirando tres segundos y va rengo recibe algún golpe, pero también sale.
func test_even_slow_and_lame_you_get_out() -> void:
	for ruin_seed in SEEDS:
		var ruin := _escape(ruin_seed)
		_run_out(ruin, RUNS * GetPaceHandler.LAME, 3)
		assert_gt(_health_of(_me), CrawlOutHandler.LAST, "ruina %d" % ruin_seed)


func test_standing_still_ends_crawling_out_with_nothing() -> void:
	var ruin := _escape(1)
	_wait(60)
	assert_eq(ruin.inside.size(), 0)
	assert_eq(_health_of(_me), 1)
	assert_false(ruin.treasures[1].is_taken)
	assert_null(ruin.collapse, "se puede volver por ella")
	ruin.inside = [_me]
	_take(ruin, 1)
	assert_not_null(ruin.collapse, "y vuelve a caerse")


## Si cede una losa en plena huida, abajo todavía aguanta y hay lugar para volver a subir.
func test_falling_below_does_not_doom_you() -> void:
	for ruin_seed in SEEDS:
		var ruin := _escape(ruin_seed)
		_wait(6)
		_struck.clear()
		_actors.get_actor(_me).position = ruin.landing
		_run_out(ruin, RUNS, 0.5)
		assert_lt(_struck.size(), 2, "ruina %d" % ruin_seed)


func test_it_falls_on_anyone() -> void:
	var ruin := _escape(1)
	_ruins.others = [_other]
	_actors.get_actor(_other).position = ruin.treasures[1].position
	_run_out(ruin, RUNS, 1)
	assert_eq(_health_of(_other), 0)


func _health_of(id: int) -> int:
	return GetHealthHandler.new(_health).handle(id)


func _dig(ruin_seed: int) -> RuinData:
	var map := MapData.new(60)
	map.start = Vector2(ruin_seed, 1)
	map.things = [ThingPlacement.new(_type.door, Vector2(20, 20))]
	DigRuinsHandler.new(_ruins).handle(map, [_type])
	_ruins.ruins[0].inside = [_me]
	return _ruins.ruins[0]


func _escape(ruin_seed: int) -> RuinData:
	_struck.clear()
	_health.change(_me, LIFE)
	var ruin := _dig(ruin_seed)
	_actors.get_actor(_me).position = ruin.treasures[1].position
	_take(ruin, 1)
	return ruin


func _take(ruin: RuinData, which: int) -> void:
	var treasure := ruin.treasures[which]
	EventBus.publish(TargetUsedEvent.new(_me, TargetData.new(OfferTreasuresHandler.KIND, treasure.id, treasure.position)))


func _wait(seconds: float) -> void:
	for i in roundi(seconds / 0.05):
		_run.handle(0.05)


# Va siempre a la celda de al lado que queda más cerca de la salida. Devuelve los segundos
func _run_out(ruin: RuinData, speed: float, thinks: float) -> float:
	_wait(thinks)
	var seconds := thinks
	while not ruin.inside.is_empty() and seconds < 90:
		var place := _actors.get_actor(_me).position
		if place.distance_to(ruin.way_out) < RunRuinsHandler.WAY_OUT:
			break
		var here := ruin.cell_at(place)
		var next := here
		for side: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			if _steps(ruin, here + side) < _steps(ruin, next):
				next = here + side
		_actors.get_actor(_me).position = place.move_toward(ruin.origin + Vector2(next) + Vector2(0.5, 0.5), speed * 0.05) if next != here else ruin.way_out
		_run.handle(0.05)
		seconds += 0.05
	return seconds


# De abajo se sale hacia arriba aunque la sala entera aguante lo mismo
func _steps(ruin: RuinData, cell: Vector2i) -> float:
	if not ruin.has_meta(&"steps"):
		ruin.set_meta(&"steps", StartCollapseHandler.new()._steps_from(ruin, ruin.cell_at(ruin.way_out)))
	var steps: Dictionary = ruin.get_meta(&"steps")
	return steps.get(cell, INF)
