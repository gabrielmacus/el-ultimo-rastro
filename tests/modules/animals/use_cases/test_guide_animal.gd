extends GutTest

## Todos con la vida entera, salvo que la prueba diga otra cosa.
class FullHealth:
	extends GetHealthHandler

	var left: Dictionary[int, int] = {}
	var _animals: AnimalRepository

	func _init(animals: AnimalRepository) -> void:
		_animals = animals

	func handle(actor_id: int) -> int:
		return left.get(actor_id, _animals.get_animal(actor_id).type.health)


const HERE := Vector2(20, 20)

var _actors: ActorRepository
var _animals: AnimalRepository
var _day: DayData
var _camp: CampData
var _guide: GuideAnimalHandler
var _grid: WalkGrid
var _me: int
var _animal: int
var _random: RandomNumberGenerator
var _luck_to_walk: RandomNumberGenerator
var _health: GetHealthHandler
var _caught: Array[ExplorerCaughtEvent] = []


func before_each() -> void:
	EventBus.clear()
	_caught.clear()
	EventBus.subscribe(ExplorerCaughtEvent, func(event: ExplorerCaughtEvent) -> void: _caught.append(event))
	_actors = ActorRepository.new()
	_animals = AnimalRepository.new()
	_day = DayData.new()
	_camp = CampData.new()
	_me = _actors.add(ActorData.new(HERE, 4))
	_animals.explorers = [_me]
	_grid = WalkGrid.new()
	_random = RandomNumberGenerator.new()
	_luck_to_walk = RandomNumberGenerator.new()
	_health = FullHealth.new(_animals)
	_guide = GuideAnimalHandler.new(
		_animals, GetPositionHandler.new(_actors), GetPaceHandler.new(_actors), GetDayHandler.new(_day), GetCampHandler.new(_camp),
		Steering.new(FindWayHandler.new(_grid), _luck_to_walk),
		_health, _random)
	_animal = _actors.add(ActorData.new(HERE, 4))
	_animals.add(_animal, AnimalData.new(AnimalType.new()))


func after_all() -> void:
	EventBus.clear()


func test_chases_who_it_sees() -> void:
	_put(5)

	assert_eq(_guide.handle(_animal, 0.1), Vector2(-4, 0))
	assert_eq(_mood(), Mood.Kind.CHASING)


func test_goes_around_what_is_in_the_way() -> void:
	_grid.open(MapData.new(40))
	_grid.add(_circle(HERE + Vector2(2.5, 0), 1.2))
	_put(5)

	for i in 200:
		_walk(0.05)
		assert_gt(_where().distance_to(HERE + Vector2(2.5, 0)), 1.2)
		if not _caught.is_empty():
			break

	assert_eq(_caught.size(), 1)


func test_running_away_does_not_end_against_a_wall() -> void:
	_animals.get_animal(_animal).type.temper = Temper.Kind.FLEES
	_grid.open(MapData.new(40))
	for i in 7:
		_grid.add(_circle(HERE + Vector2(5, i - 3), 0.5))
	_put(3)

	for i in 60:
		_walk(0.05)

	assert_gt(_where().distance_to(HERE), 5.0)


func test_a_felled_tree_no_longer_is_in_the_way() -> void:
	_grid.open(MapData.new(40))
	var tree := _grid.add(_circle(HERE + Vector2(2.5, 0), 0.5))
	_put(5)
	assert_ne(_guide.handle(_animal, 0.3), Vector2(-4, 0))

	_grid.remove(tree)

	assert_eq(_guide.handle(_animal, 0.3), Vector2(-4, 0))


func test_sees_further_at_night() -> void:
	_put(9)
	_guide.handle(_animal, 0.1)
	assert_ne(_mood(), Mood.Kind.CHASING)

	_day.minutes = DayPhase.NIGHT_START
	_guide.handle(_animal, 0.1)

	assert_eq(_mood(), Mood.Kind.CHASING)


func test_loses_track_when_far() -> void:
	_put(5)
	_guide.handle(_animal, 0.1)
	_put(8)
	_guide.handle(_animal, 0.1)
	assert_eq(_mood(), Mood.Kind.CHASING, "ya lo venía siguiendo")

	_put(12)
	_guide.handle(_animal, 0.1)

	assert_ne(_mood(), Mood.Kind.CHASING)


func test_catches_up_close() -> void:
	_put(0.8)

	_guide.handle(_animal, 0.1)

	assert_eq(_caught.size(), 1)
	assert_eq(_caught[0].explorer_id, _me)


func test_the_ones_that_chase_together_catch_together() -> void:
	var other := _actors.add(ActorData.new(HERE + Vector2(4, 0), 4))
	_animals.add(other, AnimalData.new(AnimalType.new()))
	_guide.handle(other, 0.1)
	_put(0.8)

	_guide.handle(_animal, 0.1)

	assert_eq(_caught[0].animals.keys(), [_animal, other])


func test_the_fire_keeps_it_away() -> void:
	_camp.position = HERE
	_camp.has_fire = true
	_put(0.8)

	var velocity := _guide.handle(_animal, 0.1)

	assert_eq(_caught.size(), 0)
	assert_gt(velocity.x, 0.0)


func test_after_a_fight_it_leaves_and_then_ignores_you_unless_you_touch_it() -> void:
	var finish := FinishEncounterHandler.new(
		_animals, GetDayHandler.new(_day), Clash.new(_animals, _health, RandomNumberGenerator.new()))
	var encounter := EncounterData.new(_me, [FoeData.new(_animal, AnimalType.new())], [], RandomNumberGenerator.new())
	finish.handle(EncounterEndedEvent.new(encounter, EncounterResult.Kind.FLED))
	_put(0.8)
	assert_eq(_guide.handle(_animal, 0.1), Vector2(4, 0), "se va rápido")
	assert_eq(_caught.size(), 0)

	_put(10)
	_guide.handle(_animal, 0.1)
	_put(4)
	_guide.handle(_animal, 0.1)
	assert_eq(_mood(), Mood.Kind.ROAMING, "te ve y no te persigue")
	_put(0.8)
	_guide.handle(_animal, 0.1)
	assert_eq(_caught.size(), 1, "si lo tocás, pelea")


func test_when_the_calm_is_over_it_chases_again() -> void:
	_animals.get_animal(_animal).calm_until = 90
	_put(5)
	_guide.handle(_animal, 0.1)
	assert_eq(_mood(), Mood.Kind.ROAMING)

	_day.minutes = 91
	_guide.handle(_animal, 0.1)

	assert_eq(_mood(), Mood.Kind.CHASING)


func test_one_that_defends_warns_before_attacking() -> void:
	_animals.get_animal(_animal).type.temper = Temper.Kind.DEFENDS
	_put(5)
	assert_eq(_guide.handle(_animal, 0.1), Vector2.ZERO)
	assert_eq(_mood(), Mood.Kind.WARNING)

	_put(2.5)
	_guide.handle(_animal, 0.1)
	assert_eq(_mood(), Mood.Kind.CHASING)
	_put(5)
	_guide.handle(_animal, 0.1)

	assert_eq(_mood(), Mood.Kind.CHASING, "ya se enojó")


func test_one_that_flees_runs_away_but_can_be_caught() -> void:
	_animals.get_animal(_animal).type.temper = Temper.Kind.FLEES
	_put(5)
	assert_eq(_guide.handle(_animal, 0.1), Vector2(4, 0))

	_put(0.8)
	_guide.handle(_animal, 0.1)

	assert_eq(_caught.size(), 1)


func test_another_one_comes_only_when_missing_and_never_on_top_of_you() -> void:
	var appeared: Array[AnimalAppearedEvent] = []
	EventBus.subscribe(AnimalAppearedEvent, func(event: AnimalAppearedEvent) -> void: appeared.append(event))
	_animals.map = MapData.new(40)
	_animals.types = [AnimalType.new()]
	var populate := PopulateHandler.new(
		_animals, AddActorHandler.new(_actors), GetPositionHandler.new(_actors), RandomNumberGenerator.new())

	populate.handle()
	populate.handle()

	assert_eq(appeared.size(), 1)
	assert_gte(appeared[0].position.distance_to(HERE), PopulateHandler.NEAREST)


func _put(distance: float) -> void:
	_actors.get_actor(_animal).position = HERE + Vector2(distance, 0)


func _mood() -> Mood.Kind:
	return _animals.get_animal(_animal).mood


func _where() -> Vector2:
	return _actors.get_actor(_animal).position


func _walk(delta: float) -> void:
	_actors.get_actor(_animal).position += _guide.handle(_animal, delta) * delta


# --- Entre ellos, con las mismas reglas para todos ---

func test_same_rules_for_everyone() -> void:
	var hunter := _kind(&"wild", Temper.Kind.HUNTS)
	var shy := _kind(&"wild", Temper.Kind.FLEES)
	var guard := _kind(&"north", Temper.Kind.DEFENDS)
	var enemy := _kind(&"south", Temper.Kind.DEFENDS)
	guard.enemies = [&"south"]

	assert_eq(Feeling.between(hunter, guard), Feeling.Kind.ATTACKS)
	assert_eq(Feeling.between(shy, guard), Feeling.Kind.AVOIDS)
	assert_eq(Feeling.between(guard, hunter), Feeling.Kind.GUARDS)
	assert_eq(Feeling.between(guard, enemy), Feeling.Kind.ATTACKS)
	assert_eq(Feeling.between(hunter, shy), Feeling.Kind.IGNORES, "del mismo bando")


func test_a_hunter_fights_a_stranger_and_one_falls() -> void:
	var ended: Array[ClashEndedEvent] = []
	EventBus.subscribe(ClashEndedEvent, func(event: ClashEndedEvent) -> void: ended.append(event))
	_animals.get_animal(_animal).calm_until = 999
	_put(9)
	var man := _add_man(Vector2(12, 0), Temper.Kind.DEFENDS)

	for i in 100:
		if ended.is_empty():
			_walk_all([_animal, man], 0.1)

	assert_eq(ended.size(), 1)
	assert_false(_animals.has_animal(ended[0].loser_id))
	assert_eq(_animals.get_animal(ended[0].winner_id).rival, 0)
	assert_gt(_animals.quiet_until, 0.0, "la próxima no es enseguida")


func test_those_who_walk_together_help_each_other() -> void:
	_animals.get_animal(_animal).calm_until = 999
	_animals.get_animal(_animal).type.health = 15
	_put(12)
	var one := _add_man(Vector2(13, 0), Temper.Kind.DEFENDS)
	var friend := _add_man(Vector2(18, 0), Temper.Kind.DEFENDS)
	var shy := _add_man(Vector2(13, 4), Temper.Kind.FLEES)
	Clash.new(_animals, _health, RandomNumberGenerator.new()).start(_animal, one, 0)

	_walk_all([_animal, one, friend, shy], 3)

	assert_eq(_animals.get_animal(friend).rival, _animal)
	assert_lt(_place(friend).distance_to(_where()), Clash.APART + 0.5)
	assert_eq(_animals.get_animal(shy).rival, 0, "el que escapa, escapa")


func test_outnumbered_it_runs_and_nobody_falls() -> void:
	_animals.get_animal(_animal).calm_until = 999
	_put(12)
	var one := _add_man(Vector2(13, 0), Temper.Kind.DEFENDS)
	var friend := _add_man(Vector2(18, 0), Temper.Kind.DEFENDS)
	Clash.new(_animals, _health, RandomNumberGenerator.new()).start(_animal, one, 0)

	_walk_all([_animal, one, friend], 1)

	assert_eq(_mood(), Mood.Kind.LEAVING)
	assert_eq(_animals.ids().size(), 3)
	assert_eq(_animals.get_animal(friend).rival, 0, "no lo corren")


func test_who_trusts_you_takes_the_one_that_chases_you_off_you() -> void:
	_put(6)
	var friend := _add_man(Vector2(6, 3), Temper.Kind.DEFENDS)
	_animals.get_animal(friend).welcome = Feeling.Kind.GREETS

	_walk_all([_animal, friend], 1.2)

	assert_eq(_caught.size(), 0)
	assert_eq(_animals.get_animal(_animal).rival, friend)


func test_a_hostile_one_does_not_help_you() -> void:
	_put(6)
	_animals.quiet_until = 999
	var man := _add_man(Vector2(7, 3), Temper.Kind.DEFENDS)

	_walk_all([_animal, man], 0.5)

	assert_eq(_animals.get_animal(man).rival, 0)


func test_the_one_that_hunted_eats_and_leaves_you_alone_unless_you_touch_it() -> void:
	_animals.get_animal(_animal).type.health = 15
	_it_will_win()
	_animals.get_animal(_animal).type.eats_prey = true
	_put(5)
	var man := _add_man(Vector2(6, 0), Temper.Kind.DEFENDS)
	Clash.new(_animals, _health, RandomNumberGenerator.new()).start(_animal, man, 0)

	_walk_all([_animal, man], Clash.SECONDS + 1)
	assert_eq(_mood(), Mood.Kind.EATING)
	_day.minutes = 60
	_walk_all([_animal], 0.5)
	assert_eq(_mood(), Mood.Kind.ROAMING, "ya comió")
	_put(0.8)
	_walk_all([_animal], 0.1)

	assert_gt(_caught.size(), 0)


func test_fighting_one_brings_his_friends() -> void:
	_put(30)
	var one := _add_man(Vector2(0.8, 0), Temper.Kind.DEFENDS)
	var friend := _add_man(Vector2(5, 0), Temper.Kind.DEFENDS)

	_walk_all([one], 0.05)

	assert_eq(_caught[0].animals.keys(), [one, friend])


func test_if_one_falls_the_others_go_on_until_a_side_is_left() -> void:
	_animals.get_animal(_animal).calm_until = 999
	_animals.get_animal(_animal).type.health = 15
	_it_will_win()
	_put(12)
	var one := _add_man(Vector2(13, 0), Temper.Kind.DEFENDS)
	var friend := _add_man(Vector2(14, 0), Temper.Kind.DEFENDS)
	Clash.new(_animals, _health, RandomNumberGenerator.new()).start(_animal, one, 0)

	_walk_all([_animal, one, friend], Clash.SECONDS + 1.5)
	assert_false(_animals.has_animal(one))
	assert_eq(_animals.get_animal(_animal).rival, friend)
	_walk_all([_animal, friend], Clash.SECONDS + 1)

	assert_false(_animals.has_animal(friend))
	assert_eq(_animals.get_animal(_animal).rival, 0)


func test_one_that_flees_runs_from_anyone() -> void:
	_animals.get_animal(_animal).type.temper = Temper.Kind.FLEES
	_put(9)
	var man := _add_man(Vector2(12, 0), Temper.Kind.DEFENDS)

	_walk_all([_animal], 2)

	assert_gt(_where().distance_to(_place(man)), 5.0)


func test_nobody_fights_if_there_is_no_one_to_see_it() -> void:
	_put(40)
	var man := _add_man(Vector2(43, 0), Temper.Kind.DEFENDS)

	_guide.handle(_animal, 0.1)

	assert_eq(_mood(), Mood.Kind.ROAMING)
	assert_eq(_animals.get_animal(man).rival, 0)


func test_touching_one_of_two_that_fight_brings_both() -> void:
	_put(0.8)
	var man := _add_man(Vector2(1.8, 0), Temper.Kind.DEFENDS)
	Clash.new(_animals, _health, RandomNumberGenerator.new()).start(_animal, man, 0)

	_guide.handle(_animal, 0.1)

	assert_eq(_caught[0].animals.keys(), [_animal, man])
	assert_eq(_animals.get_animal(man).rival, 0)


func test_a_friendly_one_takes_your_side_and_is_saved() -> void:
	_put(0.8)
	var man := _add_man(Vector2(1.8, 0), Temper.Kind.DEFENDS)
	_animals.get_animal(man).welcome = Feeling.Kind.GREETS
	Clash.new(_animals, _health, RandomNumberGenerator.new()).start(_animal, man, 0)

	_guide.handle(_animal, 0.1)

	assert_eq(_caught[0].animals.keys(), [_animal])
	assert_eq(_caught[0].saved, [man] as Array[int])
	assert_eq(_caught[0].ally_id, man)
	assert_eq(_animals.get_animal(man).rival, 0)


func test_nobody_takes_your_side_if_far_or_if_it_runs_from_everyone() -> void:
	_put(0.8)
	for man: int in [_add_man(Vector2(12, 0), Temper.Kind.DEFENDS), _add_man(Vector2(3, 0), Temper.Kind.FLEES)]:
		_animals.get_animal(man).welcome = Feeling.Kind.GREETS

	_guide.handle(_animal, 0.1)

	assert_null(_caught[0].ally)


func test_a_friendly_one_comes_to_talk_and_then_goes_on() -> void:
	_put(30)
	var man := _add_man(Vector2(5, 0), Temper.Kind.DEFENDS)
	_animals.get_animal(man).welcome = Feeling.Kind.GREETS

	_walk_all([man], 5)
	assert_lt(_place(man).distance_to(HERE), 2.6)
	_walk_all([man], 5)

	assert_eq(_caught.size(), 0)
	assert_gt(_animals.get_animal(man).calm_until, 0.0)


func test_it_greets_once_and_only_if_it_trusts_you() -> void:
	_put(30)
	var greeted: Array[int] = []
	EventBus.subscribe(AnimalGreetedEvent, func(event: AnimalGreetedEvent) -> void: greeted.append(event.animal_id))
	var friend := _add_man(Vector2(5, 0), Temper.Kind.DEFENDS)
	var stranger := _add_man(Vector2(0, 2), Temper.Kind.DEFENDS)
	_animals.get_animal(friend).welcome = Feeling.Kind.GREETS
	_animals.get_animal(stranger).welcome = Feeling.Kind.IGNORES

	_walk_all([friend, stranger], 10)

	assert_eq(greeted, [friend] as Array[int])


func test_who_does_not_trust_you_notices_you_once() -> void:
	_put(30)
	var noticed := _listen_to_notices()
	var friend := _add_man(Vector2(5, 0), Temper.Kind.DEFENDS)
	_animals.get_animal(friend).welcome = Feeling.Kind.GREETS
	var hostile := _add_man(Vector2(-5, 0), Temper.Kind.DEFENDS)
	var doubtful := _add_man(Vector2(0, 5.5), Temper.Kind.DEFENDS)
	_animals.get_animal(doubtful).welcome = Feeling.Kind.IGNORES

	for i in 3:
		for id: int in [friend, hostile, doubtful]:
			_guide.handle(id, 0.1)

	assert_eq(noticed, [[hostile, ExplorerNoticedEvent.Why.SPOTTED], [doubtful, ExplorerNoticedEvent.Why.SPOTTED]])


func test_it_notices_when_you_come_too_close() -> void:
	_put(30)
	var hostile := _add_man(Vector2(-5, 0), Temper.Kind.DEFENDS)
	var doubtful := _add_man(Vector2(0, 5), Temper.Kind.DEFENDS)
	_animals.get_animal(doubtful).welcome = Feeling.Kind.IGNORES
	for id: int in [hostile, doubtful]:
		_guide.handle(id, 0.1)
	var noticed := _listen_to_notices()
	_actors.get_actor(hostile).position = HERE + Vector2(-2.5, 0)
	_actors.get_actor(doubtful).position = HERE + Vector2(0, 2)

	for i in 3:
		for id: int in [hostile, doubtful]:
			_guide.handle(id, 0.1)

	assert_eq(noticed, [[hostile, ExplorerNoticedEvent.Why.CHASED], [doubtful, ExplorerNoticedEvent.Why.TOO_CLOSE]])


func _listen_to_notices() -> Array[Array]:
	var noticed: Array[Array] = []
	EventBus.subscribe(ExplorerNoticedEvent, func(event: ExplorerNoticedEvent) -> void: noticed.append([event.animal_id, event.why]))
	return noticed


func test_those_who_walk_together_stay_together() -> void:
	_put(30)
	var one := _add_man(Vector2(12, 0), Temper.Kind.DEFENDS)
	var other := _add_man(Vector2(15, 0), Temper.Kind.DEFENDS)

	for id: int in [one, other]:
		_animals.get_animal(id).welcome = Feeling.Kind.IGNORES

	_walk_all([one, other], 5)   # antes de llegar al explorador, que los hace parar

	assert_lt(_place(one).distance_to(_place(other)), 3.0)


# Busca una suerte que le dé dos peleas ganadas seguidas
func _it_will_win() -> void:
	for luck in 1000:
		_random.seed = luck
		if _random.randf() < 0.4 and _random.randf() < 0.4:
			_random.seed = luck
			return


func _kind(side: StringName, temper: Temper.Kind) -> AnimalType:
	var type := AnimalType.new()
	type.side = side
	type.temper = temper
	return type


func _add_man(from_me: Vector2, temper: Temper.Kind) -> int:
	var man := AnimalData.new(_kind(&"north", temper))
	man.is_person = true
	man.welcome = Feeling.Kind.GUARDS
	man.type.walks_together = true
	var id := _actors.add(ActorData.new(HERE + from_me, 4))
	_animals.add(id, man)
	return id


func _place(id: int) -> Vector2:
	return _actors.get_actor(id).position


func _walk_all(who: Array[int], seconds: float) -> void:
	for i in roundi(seconds / 0.05):
		for id: int in who:
			if _animals.has_animal(id):
				_actors.get_actor(id).position += _guide.handle(id, 0.05) * 0.05



func test_the_way_never_squeezes_through_a_corner() -> void:
	# Un óvalo grande en el medio: caminando con cuerpo, se llega a todos lados sin tocarlo
	_grid.open(MapData.new(40))
	var tree := _circle(Vector2(20, 20), 1.1)
	_grid.add(tree)
	var find := FindWayHandler.new(_grid)
	for i in 24:
		var place := Vector2(20, 20) + Vector2.from_angle(TAU * i / 24) * 3
		var goal := Vector2(20, 20) - Vector2.from_angle(TAU * i / 24 + 0.2) * 3
		for step in 200:
			place = place.move_toward(find.handle(place, goal), 0.07)
			if place.distance_to(Vector2(20, 20)) < 1.1 + 0.3:
				fail_test("roza el árbol en %s" % place)
				return
		assert_almost_eq(place, goal, Vector2(0.05, 0.05))


func _circle(center: Vector2, radius: float) -> PackedVector2Array:
	var outline := PackedVector2Array()
	for i in 12:
		outline.append(center + Vector2.from_angle(TAU * i / 12) * radius)
	return outline


func test_between_two_that_scare_it_does_not_go_back_and_forth() -> void:
	_grid.open(MapData.new(40))
	_animals.get_animal(_animal).type.temper = Temper.Kind.FLEES
	_put(2)
	var other := _add_man(Vector2(4, 0.3), Temper.Kind.DEFENDS)
	_animals.get_animal(other).type.sight = 0
	var turns := 0
	var before := Vector2.ZERO

	for i in 40:
		var way := _guide.handle(_animal, 0.05).normalized()
		_actors.get_actor(_animal).position += way * 0.2
		if way.dot(before) < -0.3:
			turns += 1
		before = way

	assert_lt(turns, 2)
	assert_gt(minf(_where().distance_to(HERE), _where().distance_to(_place(other))), 5.0)


func test_one_that_gets_nowhere_tries_another_way() -> void:
	for luck in 100:
		_luck_to_walk.seed = luck
		_animals.get_animal(_animal).tries_for = 0
		_animals.get_animal(_animal).detours_for = 0
		_animals.get_animal(_animal).looks_in = 0
		_put(5)
		var ways: Array[Vector2] = []

		for i in 40:   # camina, pero algo que las reglas no ven no lo deja
			ways.append(_guide.handle(_animal, 0.05).normalized())

		assert_eq(ways[0], Vector2(-1, 0))
		assert_true(ways.any(func(way: Vector2) -> bool: return way.distance_to(Vector2(-1, 0)) > 0.7), "suerte %d" % luck)
	for i in 20:
		_walk(0.05)
	assert_eq(_mood(), Mood.Kind.CHASING)


func test_they_stand_face_to_face_a_jump_apart() -> void:
	_animals.get_animal(_animal).calm_until = 999
	_put(12)
	var man := _add_man(Vector2(12, 2), Temper.Kind.DEFENDS)
	Clash.new(_animals, _health, RandomNumberGenerator.new()).start(_animal, man, 0)

	_walk_all([_animal, man], 2)

	assert_almost_eq(_place(man).distance_to(_where()), Clash.APART, 0.5)
	var apart := IsoProjection.to_screen(_place(man) - _where())
	assert_lt(absf(apart.y), 15.0, "a la misma altura de la pantalla")


## A mitad de la pelea a veces cambian de lado, caminando alrededor: nunca se atraviesan.
func test_they_may_circle_to_the_other_side() -> void:
	_animals.get_animal(_animal).calm_until = 999
	_put(12)
	var man := _add_man(Vector2(14, 0), Temper.Kind.DEFENDS)
	Clash.new(_animals, _health, RandomNumberGenerator.new()).start(_animal, man, 0)
	for id: int in [_animal, man]:
		_animals.get_animal(id).circles = true
	_walk_all([_animal, man], Clash.CIRCLES_AT - 0.1)
	var before := _place(man) - _where()
	var nearest := 99.0
	for i in 20:
		_walk_all([_animal, man], (Clash.CIRCLES_FOR + 0.5) / 20)
		nearest = minf(nearest, _place(man).distance_to(_where()))

	assert_lt((_place(man) - _where()).normalized().dot(before.normalized()), -0.8)
	assert_gt(nearest, 1.8)


func test_the_last_blow_is_told_before_the_fall() -> void:
	var decided: Array[ClashDecidedEvent] = []
	var ended: Array[ClashEndedEvent] = []
	EventBus.subscribe(ClashDecidedEvent, func(event: ClashDecidedEvent) -> void: decided.append(event))
	EventBus.subscribe(ClashEndedEvent, func(event: ClashEndedEvent) -> void: ended.append(event))
	_animals.get_animal(_animal).calm_until = 999
	_put(12)
	var man := _add_man(Vector2(14, 0), Temper.Kind.DEFENDS)
	Clash.new(_animals, _health, RandomNumberGenerator.new()).start(_animal, man, 0)

	_walk_all([_animal, man], Clash.SECONDS - Clash.LAST_BLOW + 0.3)
	assert_eq(decided.size(), 1)
	assert_eq(ended.size(), 0)
	_walk_all([_animal, man], Clash.LAST_BLOW)

	assert_eq(decided.size(), 1)
	assert_eq(ended[0].loser_id, decided[0].loser_id)


func test_with_less_life_left_it_falls_more_often() -> void:
	var falls := 0
	for i in 60:
		before_each()
		_random.seed = i
		_animals.get_animal(_animal).calm_until = 999
		_put(12)
		var man := _add_man(Vector2(14, 0), Temper.Kind.DEFENDS)
		(_health as FullHealth).left = {_animal: 3}
		Clash.new(_animals, _health, RandomNumberGenerator.new()).start(_animal, man, 0)
		_walk_all([_animal, man], Clash.SECONDS + 0.3)
		falls += 0 if _animals.has_animal(_animal) else 1

	assert_gt(falls, 45)


## Termina como termine la pelea del explorador, los que quedan y son enemigos la siguen: nadie se va.
func test_who_stays_with_your_friend_goes_on_fighting() -> void:
	for result: EncounterResult.Kind in [EncounterResult.Kind.FLED, EncounterResult.Kind.LOST]:
		before_each()
		_animals.get_animal(_animal).type.health = 14   # poco para el otro: por su cuenta no se le plantaría
		_put(1)
		var other := _actors.add(ActorData.new(HERE + Vector2(1, 1), 4))
		_animals.add(other, AnimalData.new(AnimalType.new()))
		var friend := _add_man(Vector2(-1, 0), Temper.Kind.DEFENDS)
		var pal := _add_man(Vector2(-2, 0), Temper.Kind.DEFENDS)
		_animals.get_animal(friend).welcome = Feeling.Kind.GREETS
		_finish([_animal, other], result, friend)
		_actors.get_actor(_me).position = HERE + Vector2(30, 0)

		_walk_all([_animal, other, friend, pal], 2)

		assert_eq(_mood(), Mood.Kind.CLASHING)
		assert_eq(_animals.get_animal(_animal).rival, friend)
		assert_eq(_animals.get_animal(other).rival, friend)
		_walk_all([_animal, other, friend, pal], Clash.SECONDS * 2 + 4)
		assert_true(not _animals.has_animal(friend) or not (_animals.has_animal(_animal) or _animals.has_animal(other)),
			"hasta que queda un solo lado")


func test_you_can_go_back_into_that_fight() -> void:
	_put(1)
	var friend := _add_man(Vector2(-1, 0), Temper.Kind.DEFENDS)
	_animals.get_animal(friend).welcome = Feeling.Kind.GREETS
	_finish([_animal], EncounterResult.Kind.FLED, friend)

	_walk_all([_animal, friend], 0.2)
	assert_eq(_caught.size(), 0, "recién saliste: no te agarra de nuevo")
	_actors.get_actor(_me).position = HERE + Vector2(6, 0)
	_walk_all([_animal, friend], 0.2)
	_actors.get_actor(_me).position = _where()
	_walk_all([_animal, friend], 0.1)

	assert_gt(_caught.size(), 0)
	assert_eq(_caught[0].ally_id, friend)


func test_if_you_win_nobody_goes_on() -> void:
	_put(1)
	var friend := _add_man(Vector2(-1, 0), Temper.Kind.DEFENDS)
	_finish([], EncounterResult.Kind.WON, friend)

	_walk_all([friend], 0.5)

	assert_eq(_animals.get_animal(friend).rival, 0)


func test_goes_round_a_pit_it_can_see() -> void:
	var pit := HazardData.new(1, load("res://modules/hazards/definitions/hunting_pit.tres") as HazardType, HERE + Vector2(20, 0))
	_animals.holes = [pit]
	_put(20)
	var animal := _animals.get_animal(_animal)
	for is_seen: bool in [true, false]:
		pit.is_open = is_seen
		var fell := false
		for start in 8:
			_actors.get_actor(_animal).position = pit.position + Vector2.from_angle(TAU * start / 8) * 2
			for i in 100:
				animal.direction = _where().direction_to(pit.position)
				animal.decides_in = 1
				_actors.get_actor(_animal).position += _guide.handle(_animal, 0.05) * 0.05
				fell = fell or _where().distance_to(pit.position) < pit.hole()
		assert_eq(fell, not is_seen, "a la vista, lo rodea" if is_seen else "tapado, no sabe que está")


func _finish(standing: Array[int], result: EncounterResult.Kind, friend: int) -> void:
	var foes: Array[FoeData] = []
	for id in standing:
		foes.append(FoeData.new(id, _animals.get_animal(id).type))
	var encounter := EncounterData.new(
		_me, foes, [], RandomNumberGenerator.new(), FoeData.new(friend, _animals.get_animal(friend).type))
	FinishEncounterHandler.new(_animals, GetDayHandler.new(_day), Clash.new(_animals, _health, RandomNumberGenerator.new())) \
		.handle(EncounterEndedEvent.new(encounter, result))
