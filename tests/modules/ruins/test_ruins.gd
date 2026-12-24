extends GutTest
## Una ruina por dentro: siempre se sale, despierta con lo que se saca, y lo sacado es de uno recién afuera.

const SEEDS := 300
const ME := 1

var _type: RuinType = load("res://modules/ruins/definitions/buried_ruin.tres")
var _ruins: RuinRepository
var _actors: ActorRepository
var _run: RunRuinsHandler
var _take: TakeTreasureHandler
var _me: int
var _left: Array[RuinLeftEvent] = []
var _traps: Array[TrapSetEvent] = []
var _shut := 0
var _listening: Array[RefCounted] = []   # el bus no los retiene


func before_each() -> void:
	EventBus.clear()
	_left.clear()
	_traps.clear()
	_shut = 0
	_ruins = RuinRepository.new()
	_actors = ActorRepository.new()
	_me = _actors.add(ActorData.new(Vector2.ZERO, 4))
	_ruins.explorers = [_me]
	_run = RunRuinsHandler.new(_ruins, GetPositionHandler.new(_actors))
	_take = TakeTreasureHandler.new(_ruins)
	var enter := EnterRuinHandler.new(_ruins)
	_listening = [enter]
	EventBus.subscribe(ActorSentEvent, func(event: ActorSentEvent) -> void: _actors.get_actor(event.actor_id).position = event.position)
	EventBus.subscribe(ActorSentEvent, enter.handle)
	EventBus.subscribe(RuinLeftEvent, func(event: RuinLeftEvent) -> void: _left.append(event))
	EventBus.subscribe(TrapSetEvent, func(event: TrapSetEvent) -> void: _traps.append(event))
	EventBus.subscribe(RuinShutEvent, func(_event: RuinShutEvent) -> void: _shut += 1)


func after_all() -> void:
	EventBus.clear()


func test_everything_can_be_reached_and_left_whatever_falls() -> void:
	for ruin_seed in SEEDS:
		var ruin := _dig(ruin_seed)
		_check_ways(ruin, "ruina %d" % ruin_seed)
		var mask := ruin.treasures[1]
		ruin.inside = [_me]
		_use(mask)
		_check_ways(ruin, "ruina %d con el paso derrumbado" % ruin_seed)


## Al fondo se llega por la sala que se cierra; al volver, ese paso ya no está y el que estaba tapado sí.
func test_the_deepest_room_is_reached_one_way_and_left_another() -> void:
	for ruin_seed in SEEDS:
		var ruin := _dig(ruin_seed)
		var mask := ruin.treasures[1]
		assert_eq(ruin.way_back(mask.position).map(func(hall: HallData) -> int: return hall.to).has(RuinPlan.Room.CLOSING), true)
		ruin.inside = [_me]
		_use(mask)
		for hall in ruin.way_back(mask.position):
			assert_false(RuinPlan.Room.CLOSING in [hall.from, hall.to], "ruina %d" % ruin_seed)


func test_no_two_ruins_are_laid_out_alike() -> void:
	var seen: Dictionary[String, bool] = {}
	for ruin_seed in 30:
		seen[str(_dig(ruin_seed).rooms)] = true
	assert_gt(seen.size(), 25)


func test_a_loose_slab_never_lies_where_you_arrive_nor_blocks_a_way() -> void:
	for ruin_seed in SEEDS:
		var ruin := RuinData.new()
		ruin.type = _type
		var random := RandomNumberGenerator.new()
		random.seed = ruin_seed
		var plan := RuinPlan.new(random)
		plan.lay(ruin)
		var slabs := plan.loose_floors()
		slabs.append_array(ruin.spare_floors)
		for slab in slabs:
			assert_true(ruin.is_floor(slab), "ruina %d: losa en la pared" % ruin_seed)
			for spot: Vector2 in [ruin.landing, ruin.arrival, ruin.way_out]:
				assert_gt(slab.distance_to(spot), 1.5, "ruina %d" % ruin_seed)
			for treasure in ruin.treasures:
				assert_gt(slab.distance_to(treasure.position), _type.loose_floor.radius + 0.3, "ruina %d" % ruin_seed)


func test_walking_into_the_door_leads_inside_and_back_out() -> void:
	var ruin := _dig(1)
	_go(ruin.door)
	assert_eq(_ruins.around(_me), ruin)
	assert_eq(_where(), ruin.arrival)
	_go(ruin.way_out)
	assert_null(_ruins.around(_me))
	assert_gt(_where().distance_to(ruin.door), RunRuinsHandler.DOOR, "no vuelve a entrar sin querer")
	assert_eq(_shut, 0, "con las manos vacías se puede volver")
	_go(ruin.door)
	assert_eq(_ruins.around(_me), ruin)


func test_what_you_take_is_yours_only_outside_and_the_door_falls() -> void:
	var ruin := _dig(1)
	_go(ruin.door)
	_use(ruin.treasures[0])
	assert_eq(_left.size(), 0)
	_go(ruin.way_out)
	assert_eq(_left[0].resources, _type.halfway.resources)
	assert_eq(_shut, 1)
	_go(ruin.door)
	assert_null(_ruins.around(_me), "no se vuelve a entrar")


func test_each_thing_taken_wakes_the_ruin_further() -> void:
	var ruin := _dig(1)
	_go(ruin.door)
	_wait(30)
	assert_eq(_traps.size(), 0, "dormida no hace nada")
	_go(ruin.rooms[RuinPlan.Room.HALFWAY].get_center())
	_use(ruin.treasures[0])
	_wait(2)
	assert_eq(_traps.size(), 1, "rueda una piedra")
	assert_eq(_closed(ruin), [ruin.halls[RuinPlan.Hall.FAR]], "solo el que estaba tapado de entrada")
	_use(ruin.treasures[1])
	assert_eq(_closed(ruin), [ruin.halls[RuinPlan.Hall.OUT]], "se derrumba por donde llegó, y se abre el otro")
	assert_eq(_traps.size(), 1 + ruin.spare_floors.size(), "y se aflojan más losas")
	_check_ways(ruin, "con el paso derrumbado")


func test_the_rock_comes_from_the_far_end() -> void:
	var ruin := _dig(3)
	_go(ruin.door)
	ruin.awake = 1
	var hall := ruin.halls[0]
	_go(hall.ends[0])
	_wait(20)
	assert_eq(_traps[0].way[0], hall.ends[1])


## Desde cualquier lugar del pasillo da tiempo a meterse en un nicho o a salir, aunque se vaya rengo.
func test_the_rock_always_leaves_time_to_get_aside() -> void:
	for ruin_seed in SEEDS:
		var ruin := _dig(ruin_seed)
		for hall in ruin.halls:
			if not hall.rolls:
				continue
			var along := (hall.ends[1] - hall.ends[0]).normalized()
			var refuges := PackedVector2Array([hall.ends[0] - along * 1.5, hall.ends[1] + along * 1.5])
			for step in range(0, ceili(hall.length() * 2)):
				for side: int in [-1, 1]:
					var niche := hall.ends[0] + along * step * 0.5 + along.orthogonal() * side * 1.5
					if ruin.is_floor(niche + along * 0.4) and ruin.is_floor(niche - along * 0.4):
						refuges.append(niche)
			for step in range(0, ceili(hall.length() * 2)):
				var place := hall.ends[0] + along * step * 0.5
				var walk := INF
				for refuge in refuges:
					walk = minf(walk, place.distance_to(refuge) - 0.5)   # alcanza con quedar fuera de su ancho
				var from := maxf(place.distance_to(hall.ends[0]), place.distance_to(hall.ends[1]))
				var arrives := _type.rock.warns_for + maxf(0, from - _type.rock.radius) / _type.rock.speed
				assert_lt(walk / (4 * GetPaceHandler.LAME), arrives, "ruina %d, a %.1f m de la boca" % [ruin_seed, step * 0.5])


func test_a_passing_rock_breaks_the_cracked_wall() -> void:
	var ruin := _dig(5)
	_go(ruin.door)
	ruin.awake = 1
	var cells: Array[Vector2i] = ruin.crack.duplicate()
	assert_false(ruin.map.is_walkable(cells[0]))
	ruin.rock = HazardData.new(1, _type.rock, ruin.origin + Vector2(cells[0]) + Vector2(0.5, 0.5))
	_run.handle(0.1)
	assert_false(ruin.map.is_walkable(cells[0]), "todavía no arrancó")
	ruin.rock.waits = 0
	_run.handle(0.1)
	for cell: Vector2i in cells:
		assert_true(ruin.map.is_walkable(cell))


func test_the_last_of_your_life_puts_you_outside_with_nothing() -> void:
	var ruin := _dig(1)
	var health := HealthRepository.new()
	health.add(_me, 20)
	var crawl := CrawlOutHandler.new(_ruins, GetHealthHandler.new(health))
	_go(ruin.door)
	_use(ruin.treasures[0])
	var struck := ActorStruckEvent.new(_me, HazardData.new(1, _type.rock, _where()), 7, 0)
	crawl.handle(struck)
	assert_eq(_left.size(), 0, "todavía tiene vida")
	health.change(_me, -19)
	crawl.handle(struck)
	assert_true(_left[0].was_thrown_out)
	assert_true(_left[0].resources.is_empty())
	assert_false(ruin.treasures[0].is_taken, "quedó donde estaba")
	assert_eq(_shut, 0, "se puede volver a intentar")


func test_the_card_is_nowhere_else() -> void:
	var card := _type.deepest.cards[0]
	for folder: String in ["res://modules/animals/definitions", "res://modules/cards/definitions/recipes", "res://modules/language/definitions/trades", "res://modules/places/definitions", "res://modules/tribes/definitions", "res://modules/stories/definitions"]:
		for file in DirAccess.get_files_at(folder):
			if file.ends_with(".tres"):
				assert_false(FileAccess.get_file_as_string(folder + "/" + file).contains(card.resource_path), file)


## Lo que dejó otro explorador no es de la ruina: sirve ahí mismo, no la despierta, se saca una sola vez y no se pierde al salir a la rastra.
func test_what_someone_left_behind_is_yours_at_once() -> void:
	var found: Array[BelongingsFoundEvent] = []
	EventBus.subscribe(BelongingsFoundEvent, func(event: BelongingsFoundEvent) -> void: found.append(event))
	for ruin_seed in 30:
		found.clear()
		var ruin := _dig(ruin_seed)
		var backpack: TreasureData = ruin.treasures.filter(func(one: TreasureData) -> bool: return one.type.is_left_behind)[0]
		assert_true(ruin.rooms[RuinPlan.Room.DOOR].has_point(backpack.position))
		ruin.inside = [_me]
		_use(backpack)
		_use(backpack)
		assert_eq(found.size(), 1)
		assert_eq(ruin.awake, 0)
		assert_eq(ruin.carried.size(), 0)
		RuinExit.leave(_me, ruin, true)
		assert_true(backpack.is_taken, "no vuelve a llenarse")
		assert_false(ruin.is_shut, "y se puede volver a entrar")


## No alcanza como premio para irse: solo ayuda a seguir.
func test_the_backpack_is_worth_less_than_anything_of_the_ruin() -> void:
	var bag := _type.belongings
	assert_true(bag.resources.is_empty())
	assert_eq(bag.cards.size(), 1)
	var common: CardType = load("res://modules/cards/definitions/cards/bandage.tres")
	assert_lt(bag.cards[0].heal * bag.cards[0].uses, common.heal * common.uses)
	assert_not_null(bag.sketch)


func _closed(ruin: RuinData) -> Array[HallData]:
	return ruin.halls.filter(func(hall: HallData) -> bool: return hall.is_closed)


func _dig(ruin_seed: int) -> RuinData:
	var kind := ThingPlacement.new(_type.door, Vector2(20, 20))
	var map := MapData.new(60)
	map.start = Vector2(ruin_seed, 1)
	map.things = [kind]
	DigRuinsHandler.new(_ruins).handle(map, [_type])
	_traps.clear()
	return _ruins.ruins[0]


# Desde la puerta se llega a todo, sin contar las paredes ni pasar en diagonal entre dos
func _check_ways(ruin: RuinData, which: String) -> void:
	var seen: Dictionary[Vector2i, bool] = {}
	var pending: Array[Vector2i] = [Vector2i((ruin.way_out - ruin.origin).floor())]
	while not pending.is_empty():
		var cell: Vector2i = pending.pop_back()
		if seen.has(cell) or not ruin.map.is_walkable(cell):
			continue
		seen[cell] = true
		for side: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			pending.append(cell + side)
	var spots: Array[Vector2] = [ruin.arrival, ruin.landing]
	for treasure in ruin.treasures:
		spots.append(treasure.position)
	var missing := spots.filter(func(spot: Vector2) -> bool: return not seen.has(Vector2i((spot - ruin.origin).floor())))
	assert_eq(missing, [], which)


func _go(place: Vector2) -> void:
	_actors.get_actor(_me).position = place
	_run.handle(0.01)


func _wait(seconds: float) -> void:
	for i in roundi(seconds / 0.1):
		_run.handle(0.1)


func _use(treasure: TreasureData) -> void:
	_take.handle(TargetUsedEvent.new(_me, TargetData.new(OfferTreasuresHandler.KIND, treasure.id, treasure.position)))


func _where() -> Vector2:
	return _actors.get_actor(_me).position
