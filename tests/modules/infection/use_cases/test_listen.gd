extends GutTest
## Escuchar a la infección en plena pelea, con los módulos juntos.

var _me: int
var _animal: int
var _type: AnimalType
var _gift: CardType


func before_each() -> void:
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
	_gift = CardType.new()
	_gift.uses = 2
	_gift.damage = 6
	_gift.statuses = {load("res://modules/cards/definitions/statuses/scared.tres"): 1}
	_type = AnimalType.new()
	_type.moves = [AnimalMove.new(), AnimalMove.new(), AnimalMove.new()]
	var map := MapData.new(40)
	_me = ActorsModule.add_explorer.handle(map.start, 4, StartingKit.new())
	EventBus.subscribe(AnimalAppearedEvent, func(event: AnimalAppearedEvent) -> void: _animal = event.animal_id)
	AnimalsModule.start_populating.handle(map, [_type])


func after_all() -> void:
	EventBus.clear()


func test_it_gives_you_a_card_to_use_right_away() -> void:
	_meet()
	InfectionModule.listen.handle(_me, _gift)
	assert_eq(_table().hand.size(), 1)
	assert_eq(CardsModule.get_cards.handle(_me).size(), 1, "y queda en el mazo")

	EncountersModule.play_card.handle(_table().hand[0])

	assert_true(_table().foes[0].lost_move)
	assert_eq(HealthModule.get_health.handle(_animal), _type.health - 6)


func test_the_plant_speaks_only_when_you_are_about_to_lose() -> void:
	var spoke: Array[int] = []
	EventBus.subscribe(PlantSpokeEvent, func(event: PlantSpokeEvent) -> void: spoke.append(event.explorer_id))
	EventBus.publish(ExplorerCaughtEvent.new(_me, {_animal: _type}))
	assert_false(InfectionModule.can_listen.handle(_me, _gift), "todavía no la conoce")

	EventBus.publish(ActorHurtEvent.new(_me, 10))
	EncountersModule.end_turn.handle()
	EncountersModule.end_turn.handle()

	assert_eq(spoke, [_me] as Array[int], "una sola vez")
	assert_true(InfectionModule.can_listen.handle(_me, _gift))


func test_it_costs_health_forever() -> void:
	_meet()
	InfectionModule.listen.handle(_me, _gift)
	assert_eq(HealthModule.get_health.handle(_me), 18)

	EventBus.publish(SleptEvent.new(100))

	assert_eq(HealthModule.get_maximum.handle(_me), 18)
	assert_eq(HealthModule.get_health.handle(_me), 18)
	assert_eq(InfectionModule.get_infection.handle(_me), 1)


## Lo que trae de entrada no se va con nada, y cada zona suma un paso hasta el tope.
func test_it_grows_with_each_zone_and_never_goes_below_the_start() -> void:
	var kit := StartingKit.new()
	kit.infection = 1
	var other := ActorsModule.add_explorer.handle(Vector2.ZERO, 4, kit)
	assert_eq(InfectionModule.get_infection.handle(other), 1)
	assert_eq(HealthModule.get_maximum.handle(other), 20)
	assert_false(InfectionModule.get_infection.can_recede(other))
	for zone in range(2, 10):
		EventBus.publish(ZoneReachedEvent.new(zone))
	assert_eq(InfectionModule.get_infection.handle(other), InfectionRepository.MAXIMUM)
	assert_eq(HealthModule.get_maximum.handle(other), 12)
	assert_eq(CardsModule.get_cards.handle(other).size(), 0, "sola no regala nada")
	var remedy := ResourceType.new()
	remedy.cures_infection = true
	for i in 9:
		EventBus.publish(ItemUsedEvent.new(other, remedy))
	assert_eq(InfectionModule.get_infection.handle(other), 1)
	assert_eq(HealthModule.get_maximum.handle(other), 20)


## El paso con el que se empieza no costó vida, y tampoco la devuelve.
func test_the_first_mark_can_shrink_without_changing_the_health() -> void:
	var kit := StartingKit.new()
	kit.infection = 2
	var other := ActorsModule.add_explorer.handle(Vector2.ZERO, 4, kit)
	assert_eq(HealthModule.get_maximum.handle(other), 20)
	assert_true(InfectionModule.get_infection.can_recede(other), "un remedio ya sirve en la primera zona")
	var remedy := ResourceType.new()
	remedy.cures_infection = true
	EventBus.publish(ItemUsedEvent.new(other, remedy))
	assert_eq(InfectionModule.get_infection.handle(other), 1)
	assert_eq(HealthModule.get_maximum.handle(other), 20)
	for zone in range(2, 10):
		EventBus.publish(ZoneReachedEvent.new(zone))
	assert_eq(HealthModule.get_maximum.handle(other), 14)


func test_sleeping_gives_no_life() -> void:
	EventBus.publish(ActorHurtEvent.new(_me, 5))
	EventBus.publish(ActorHurtEvent.new(_animal, 3))
	EventBus.publish(SleptEvent.new(100))
	assert_eq(HealthModule.get_health.handle(_me), 15)
	assert_eq(HealthModule.get_health.handle(_animal), _type.health, "un animal sí se repone")


func test_you_cannot_listen_with_its_card_in_hand_nor_out_of_a_fight() -> void:
	InfectionModule.listen.handle(_me, _gift)
	assert_eq(InfectionModule.get_infection.handle(_me), 0, "no hay pelea")

	_meet()
	InfectionModule.listen.handle(_me, _gift)
	InfectionModule.listen.handle(_me, _gift)

	assert_eq(InfectionModule.get_infection.handle(_me), 1)


func test_it_never_takes_more_than_half() -> void:
	_gift.uses = 1
	_gift.damage = 0
	for i in 8:
		_meet()
		InfectionModule.listen.handle(_me, _gift)
		if not _table().hand.is_empty():
			EncountersModule.play_card.handle(_table().hand[0])
		EncountersModule.flee.handle()

	assert_eq(HealthModule.get_maximum.handle(_me), 10)
	_meet()
	assert_false(InfectionModule.can_listen.handle(_me, _gift))


func _meet() -> void:
	EventBus.publish(ExplorerCaughtEvent.new(_me, {_animal: _type}))
	# Ya le habló alguna vez
	InfectionModule._tempt._infections.tempt(_me)


func _table() -> EncounterData:
	return EncountersModule.get_encounter.handle()
