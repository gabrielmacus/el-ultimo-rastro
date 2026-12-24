extends GutTest
## La mesa con los módulos juntos, como en el juego.

var _me: int
var _animal: int
var _type: AnimalType
var _wood: ResourceType
var _meat: ResourceType
var _poison: StatusType = load("res://modules/cards/definitions/statuses/poisoned.tres")
var _lurking: StatusType = load("res://modules/cards/definitions/statuses/lurking.tres")
var _scared: StatusType = load("res://modules/cards/definitions/statuses/scared.tres")
var _weak: StatusType = load("res://modules/cards/definitions/statuses/weak.tres")
var _trapped: StatusType = load("res://modules/cards/definitions/statuses/trapped.tres")
var _ended: Array[EncounterEndedEvent] = []


func before_each() -> void:
	EventBus.clear()
	_ended.clear()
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
	EventBus.subscribe(EncounterEndedEvent, func(event: EncounterEndedEvent) -> void: _ended.append(event))
	_wood = ResourceType.new()
	_meat = ResourceType.new()
	_type = AnimalType.new()
	_type.health = 24
	_type.moves = [_move(7)]
	_type.loot = {_meat: 2}


func after_all() -> void:
	EventBus.clear()


func test_you_see_four_cards_and_play_two() -> void:
	_meet([_card(1), _card(1), _card(1), _card(1), _card(1), _card(1)])
	assert_eq(_table().hand.size(), 4)

	for i in 3:
		EncountersModule.play_card.handle(_table().hand[0])

	assert_eq(_life(_animal), 22)
	assert_eq(_table().hand.size(), 2)


func test_what_was_done_is_told_before_its_consequences() -> void:
	var told: Array[String] = []
	EventBus.subscribe(CardPlayedEvent, func(_event: CardPlayedEvent) -> void: told.append("carta"))
	EventBus.subscribe(AnimalActedEvent, func(_event: AnimalActedEvent) -> void: told.append("animal"))
	EventBus.subscribe(ActorHurtEvent, func(event: ActorHurtEvent) -> void: told.append("veneno" if event.is_poison else "golpe"))
	var dart := _card(1)
	dart.statuses = {_poison: 3}
	_meet([dart])

	EncountersModule.play_card.handle(_table().hand[0])
	EncountersModule.end_turn.handle()

	assert_eq(told, ["carta", "golpe", "animal", "golpe", "veneno"] as Array[String])


func test_the_animal_does_what_it_announced() -> void:
	_meet([_card(1)])
	assert_eq(_foe().expected_damage(), 7)

	EncountersModule.end_turn.handle()

	assert_eq(_life(_me), 13)


func test_blocking_stops_damage_only_that_turn() -> void:
	var cover := CardType.new()
	cover.uses = 0
	cover.block = 5
	_meet([cover])
	EncountersModule.play_card.handle(_table().hand[0])
	EncountersModule.end_turn.handle()
	assert_eq(_life(_me), 18)

	EncountersModule.end_turn.handle()

	assert_eq(_life(_me), 11)


func test_scaring_cancels_the_move_and_what_it_was_preparing() -> void:
	var circle := _move(0)
	circle.on_itself = {_lurking: 4}
	_type.moves = [circle]
	var torch := CardType.new()
	torch.uses = 0
	torch.statuses = {_scared: 1}
	_meet([torch])
	EncountersModule.end_turn.handle()
	assert_eq(_foe().statuses.amount_of(_lurking), 4)

	EncountersModule.play_card.handle(_table().hand[0])
	EncountersModule.end_turn.handle()

	assert_eq(_foe().statuses.amount_of(_lurking), 0)
	assert_eq(_life(_me), 20)


func test_a_card_is_worth_double_against_its_gesture() -> void:
	_type.moves = [_strike(7)]
	_meet([_counter(5, 50)])

	EncountersModule.play_card.handle(_table().hand[0])

	assert_eq(_life(_animal), 14)
	assert_eq(_foe().expected_damage(), 3, "además le frena la mitad del golpe")


func test_every_card_does_what_it_says() -> void:
	_type.moves = [_strike(8)]
	_meet([_counter(5, 50), _counter(5, 50)])

	for card: CardData in _table().hand.duplicate():
		EncountersModule.play_card.handle(card)

	assert_eq(_life(_animal), 4, "la segunda también vale el doble")
	assert_eq(_foe().expected_damage(), 2)


func test_the_right_card_can_stop_the_move() -> void:
	_type.moves = [_strike(11)]
	_meet([_counter(1, 100)])

	EncountersModule.play_card.handle(_table().hand[0])
	EncountersModule.end_turn.handle()

	assert_eq(_life(_me), 20)
	assert_false(_foe().lost_move, "el turno siguiente vuelve a atacar")


func test_a_counter_can_hurt_with_a_card_that_does_not() -> void:
	_type.moves = [_strike(7)]
	var torch := _counter(0, 0)
	torch.counter_damage = 6
	torch.statuses = {_scared: 1}
	_meet([torch])

	EncountersModule.play_card.handle(_table().hand[0])

	assert_eq(_life(_animal), 18)
	assert_true(_foe().lost_move)


func test_against_another_gesture_a_card_does_the_usual() -> void:
	var leap := _move(7)
	leap.gesture = Gesture.Kind.LEAP
	_type.moves = [leap]
	_meet([_counter(5, 100)])

	EncountersModule.play_card.handle(_table().hand[0])

	assert_eq(_life(_animal), 19)
	assert_eq(_foe().expected_damage(), 7)


func test_preparing_makes_only_the_next_blow_stronger() -> void:
	var circle := _move(0)
	circle.on_itself = {_lurking: 4}
	_type.moves = [circle, _move(7)]
	_meet([_card(1)])
	if _foe().next_move != circle:
		EncountersModule.end_turn.handle()
	var before := _life(_me)
	EncountersModule.end_turn.handle()
	assert_eq(_foe().expected_damage(), 11)

	EncountersModule.end_turn.handle()

	assert_eq(_life(_me), before - 11)
	assert_eq(_foe().statuses.amount_of(_lurking), 0)


func test_a_roar_takes_a_play_away_next_turn_only() -> void:
	var roar := _move(0)
	roar.on_explorer = {_scared: 1}
	_type.moves = [roar, _move(0)]
	_meet([_card(1)])
	if _foe().next_move != roar:
		EncountersModule.end_turn.handle()

	EncountersModule.end_turn.handle()
	assert_eq(_table().plays_left, 1)
	EncountersModule.end_turn.handle()
	assert_eq(_table().plays_left, 2)


func test_poison_hurts_every_turn() -> void:
	var dart := CardType.new()
	dart.statuses = {_poison: 3}
	_type.moves = [_move(0)]
	_meet([dart])
	EncountersModule.play_card.handle(_table().hand[0])

	EncountersModule.end_turn.handle()
	EncountersModule.end_turn.handle()

	assert_eq(_life(_animal), 18)


func test_a_status_means_the_same_for_both() -> void:
	var claw := _move(7)
	claw.on_explorer = {_weak: 1, _poison: 2}
	_type.moves = [claw]
	var mud := _card(0)
	mud.statuses = {_weak: 2}
	_meet([_card(10), mud])

	_play(mud)
	assert_eq(_foe().expected_damage(), 3, "débil, pega la mitad")
	EncountersModule.end_turn.handle()
	assert_eq(_life(_me), 15, "el golpe y el veneno")
	assert_eq(_foe().expected_damage(), 3, "le dura dos turnos")
	_play(_type_with_damage())

	assert_eq(_life(_animal), 19, "débil, pegás la mitad")


func test_trapped_nobody_can_hit() -> void:
	var grab := _move(7)
	grab.on_explorer = {_trapped: 1}
	_type.moves = [grab]
	var net := _card(0)
	net.statuses = {_trapped: 1}
	_meet([_card(10), net])
	EncountersModule.end_turn.handle()
	assert_false(_table().can_play(_table().hand.filter(func(card: CardData) -> bool: return card.type != net)[0]))

	_play(net)
	assert_true(_foe().lost_move)
	EncountersModule.end_turn.handle()

	assert_eq(_life(_me), 13)
	assert_false(_foe().lost_move, "duraba un turno")
	_play(_type_with_damage())
	assert_eq(_life(_animal), 14)


func test_a_blow_stopped_whole_leaves_nothing() -> void:
	var claw := _move(7)
	claw.on_explorer = {_weak: 1}
	_type.moves = [claw]
	var shield := _card(0)
	shield.block = 9
	_meet([shield])

	_play(shield)
	EncountersModule.end_turn.handle()

	assert_eq(_table().statuses.amount_of(_weak), 0)


func test_winning_lets_you_choose_one_card() -> void:
	_type.rewards = [_card(1), _card(2), _card(3), _card(4)]
	_meet([_card(30)])
	EncountersModule.play_card.handle(_table().hand[0])
	var offered := EncountersModule.get_reward.handle()
	assert_eq(offered.size(), 3)

	EncountersModule.take_reward.handle(offered[1])
	EncountersModule.take_reward.handle(offered[0])

	assert_eq(CardsModule.get_cards.handle(_me).size(), 2, "una sola")
	assert_eq(CardsModule.get_cards.handle(_me)[1].type, offered[1])


func test_against_two_each_one_acts_and_you_choose_who_to_hit() -> void:
	var second := _meet_two([_card(5), _card(5), _card(5), _card(5)])
	assert_eq(_table().plays_left, 3, "una carta más, para que tenga respuesta")

	EncountersModule.play_card.handle(_table().hand[0], second)
	EncountersModule.end_turn.handle()

	assert_eq(_life(second), 19)
	assert_eq(_life(_animal), 24)
	assert_eq(_life(_me), 6, "pegan los dos")


func test_what_blocks_is_shared_between_the_blows() -> void:
	var shield := _card(0)
	shield.block = 9
	_meet_two([shield])
	assert_eq(_table().damage_to_take(), 14)

	_play(shield)
	assert_eq(_table().damage_to_take(), 5)
	EncountersModule.end_turn.handle()

	assert_eq(_life(_me), 15)


func test_the_fight_goes_on_until_the_last_one_falls() -> void:
	var second := _meet_two([_card(30), _card(30)])

	EncountersModule.play_card.handle(_table().hand[0], second)
	assert_eq(GatheringModule.count_resource.handle(_meat), 2, "lo del primero ya es tuyo")
	assert_eq(_table().foes.size(), 1)
	EncountersModule.flee.handle()

	assert_eq(_ended[0].result, EncounterResult.Kind.FLED)
	assert_eq(_ended[0].standing, [_animal] as Array[int])


func test_fleeing_from_two_only_the_strongest_reaches_you() -> void:
	_meet_two([_card(1)])

	EncountersModule.flee.handle()

	assert_eq(_life(_me), 13)


func test_those_of_different_sides_also_go_for_each_other() -> void:
	var other := _meet_brawl([])
	_table().foes[0].target_id = other
	_table().foes[1].target_id = 0
	assert_eq(_table().damage_to_take(), 7, "solo lo que va contra vos")

	EncountersModule.end_turn.handle()

	assert_eq(_life(_me), 13)
	assert_eq(_life(other), 17)
	assert_eq(_life(_animal), 24)


func test_everyone_can_be_the_target() -> void:
	var other := _meet_brawl([])
	var seen: Dictionary[int, bool] = {}
	for i in 60:
		_table().begin_turn()
		seen[_table().foes[0].target_id] = true

	assert_eq(seen.size(), 2)
	assert_true(seen.has(0) and seen.has(other))


func test_scaring_one_sends_it_against_the_other() -> void:
	var scare := _card(0)
	scare.statuses = {_scared: 1}
	var other := _meet_brawl([scare])
	_table().foes[0].target_id = 0
	_table().foes[1].target_id = _animal

	EncountersModule.play_card.handle(_table().hand[0], _animal)
	assert_eq(_table().foes[0].target_id, other)
	EncountersModule.end_turn.handle()

	assert_eq(_life(_me), 20)
	assert_eq(_life(other), 17)


func test_one_can_bring_the_other_down() -> void:
	var fallen: Array[AnimalFellEvent] = []
	EventBus.subscribe(AnimalFellEvent, func(event: AnimalFellEvent) -> void: fallen.append(event))
	var other := _meet_brawl([])
	EventBus.publish(ActorHurtEvent.new(other, 20))
	_table().foes[0].target_id = other
	_table().foes[1].target_id = 0

	EncountersModule.end_turn.handle()

	assert_eq(fallen.size(), 1)
	assert_eq(fallen[0].by, _type)
	assert_eq(_life(_me), 20, "no llegó a pegarte")
	assert_eq(_table().foes.size(), 1)


func test_who_loses_its_target_does_nothing_that_turn() -> void:
	var other := _meet_brawl([_card(30)])
	_table().foes[0].target_id = other
	_table().foes[1].target_id = 0

	EncountersModule.play_card.handle(_table().hand[0], other)
	assert_true(_foe().lost_move)
	EncountersModule.end_turn.handle()

	assert_eq(_life(_me), 20)
	assert_false(_foe().lost_move, "en el siguiente va contra vos")


func test_fleeing_while_they_fight_is_free_and_they_go_on() -> void:
	var other := _meet_brawl([])
	_table().foes[0].target_id = other
	_table().foes[1].target_id = _animal

	EncountersModule.flee.handle()

	assert_eq(_life(_me), 20)
	assert_true(_ended[0].are_rivals)
	assert_eq(AnimalsModule.get_mood.handle(_animal), Mood.Kind.CLASHING)
	assert_eq(AnimalsModule.get_mood.handle(other), Mood.Kind.CLASHING)
	AnimalsModule.guide_animal.handle(_animal, 0.1)
	assert_null(_table(), "no te vuelven a agarrar enseguida")


func test_an_ally_hits_first_and_can_be_the_target() -> void:
	var friend := _meet_with_ally([])
	_foe().target_id = friend

	EncountersModule.end_turn.handle()

	assert_eq(_life(_animal), 17)
	assert_eq(_life(friend), 17)
	assert_eq(_life(_me), 20)


func test_you_choose_who_you_take_care_of() -> void:
	var shield := _card(0)
	shield.block = 5
	shield.counters = Gesture.Kind.STRIKE
	shield.counter_prevents = 50
	_type.moves = [_strike(14)]
	var friend := _meet_with_ally([shield, shield])
	_foe().target_id = friend

	EncountersModule.play_card.handle(_table().hand[0])
	assert_eq(_foe().strength, 100, "te cubriste vos, y no iba contra vos")
	EncountersModule.play_card.handle(_table().hand[0], friend)
	EncountersModule.end_turn.handle()

	assert_eq(_life(friend), 22)
	assert_eq(_life(_me), 20)


func test_you_can_heal_your_ally() -> void:
	var bandage := _card(0)
	bandage.heal = 7
	var friend := _meet_with_ally([bandage])
	EventBus.publish(ActorHurtEvent.new(friend, 10))

	EncountersModule.play_card.handle(_table().hand[0], friend)

	assert_eq(_life(friend), 21)


func test_a_fallen_ally_is_gone_for_good_and_gives_nothing() -> void:
	var friend := _meet_with_ally([])
	EventBus.publish(ActorHurtEvent.new(friend, 20))
	_foe().target_id = friend

	EncountersModule.end_turn.handle()

	assert_null(_table().ally)
	assert_false(AnimalsModule._ambush._animals.has_animal(friend))
	assert_eq(GatheringModule.count_resource.handle(_meat), 0)
	assert_eq(_foe().target_id, 0)


func test_an_ally_can_finish_the_fight() -> void:
	_meet_with_ally([])
	EventBus.publish(ActorHurtEvent.new(_animal, 20))

	EncountersModule.end_turn.handle()

	assert_eq(_ended[0].result, EncounterResult.Kind.WON)


func test_a_scared_ally_loses_its_move_and_a_scared_foe_goes_for_him() -> void:
	var friend := _meet_with_ally([])
	_table().ally.statuses.add(_scared, 1)
	assert_true(_table().ally.lost_move)
	_foe().target_id = 0
	_foe().statuses.add(_scared, 1)
	_table().turn_away(_foe())
	assert_eq(_foe().target_id, friend)


func test_if_you_flee_your_ally_goes_on_alone() -> void:
	var friend := _meet_with_ally([])

	EncountersModule.flee.handle()

	assert_eq(_ended[0].ally_id, friend)
	assert_eq(AnimalsModule.get_mood.handle(friend), Mood.Kind.CLASHING)
	assert_eq(AnimalsModule.get_mood.handle(_animal), Mood.Kind.CLASHING)


func test_a_worn_out_card_leaves_the_deck() -> void:
	_meet([_card(1, 1), _card(1, 0)])
	for card: CardData in _table().hand.duplicate():
		EncountersModule.play_card.handle(card)
	assert_eq(CardsModule.get_cards.handle(_me).size(), 1)

	EncountersModule.end_turn.handle()

	assert_eq(_table().hand.size(), 1, "la gastada no vuelve a salir")


func test_winning_gives_the_loot_and_the_animal_is_gone() -> void:
	_meet([_card(30)])

	EncountersModule.play_card.handle(_table().hand[0])

	assert_eq(_ended[0].result, EncounterResult.Kind.WON)
	assert_null(_table())
	assert_eq(GatheringModule.count_resource.handle(_meat), 2)
	assert_eq(AnimalsModule.get_mood.handle(_animal), Mood.Kind.ROAMING)


func test_fleeing_takes_the_blow_and_an_hour() -> void:
	_meet([_card(1)])

	EncountersModule.flee.handle()

	assert_eq(_ended[0].result, EncounterResult.Kind.FLED)
	assert_eq(_life(_me), 13)
	assert_eq(DayModule.get_day.handle().minutes, 60.0)
	assert_ne(AnimalsModule.guide_animal.handle(_animal, 0.1), Vector2.ZERO, "se aleja y no vuelve a atacar enseguida")
	assert_null(_table())


func test_losing_costs_half_of_everything_and_the_day() -> void:
	_type.moves = [_move(50)]
	_meet([_card(1)])

	EncountersModule.end_turn.handle()

	assert_eq(_ended[0].result, EncounterResult.Kind.LOST)
	assert_eq(GatheringModule.count_resource.handle(_wood), 2)
	assert_eq(DayModule.get_day.handle().number(), 2)
	assert_eq(_life(_me), 10)


func test_the_deck_keeps_coming_back() -> void:
	_type.moves = [_move(0)]
	_meet([_card(0, 0), _card(0, 0), _card(0, 0), _card(0, 0), _card(0, 0)])

	for i in 10:
		EncountersModule.end_turn.handle()
		assert_eq(_table().hand.size(), 4)


func test_cards_you_do_not_play_stay_in_your_hand() -> void:
	_type.moves = [_move(0)]
	_meet([_card(0), _card(0), _card(0), _card(0), _card(0), _card(0)])
	var kept := _table().hand.slice(1)

	EncountersModule.play_card.handle(_table().hand[0])
	EncountersModule.end_turn.handle()

	assert_eq(_table().hand.slice(0, 3), kept)
	assert_eq(_table().hand.size(), 4)


func test_you_can_swap_one_card_per_turn() -> void:
	_type.moves = [_move(0)]
	_meet([_card(0), _card(0), _card(0), _card(0), _card(0)])
	var left := _table().hand[0]
	var stays := _table().hand[1]

	EncountersModule.swap_card.handle(left)
	EncountersModule.swap_card.handle(stays)

	assert_does_not_have(_table().hand, left)
	assert_has(_table().hand, stays)
	assert_eq(_table().hand.size(), 4)
	assert_eq(_table().plays_left, 2)
	EncountersModule.end_turn.handle()
	assert_true(_table().can_swap())


func test_without_another_card_there_is_nothing_to_swap() -> void:
	_meet([_card(0)])

	EncountersModule.swap_card.handle(_table().hand[0])

	assert_false(_table().can_swap())
	assert_eq(_table().hand.size(), 1)


func _meet(cards: Array[CardType]) -> void:
	var kit := StartingKit.new()
	kit.cards = cards
	kit.resources = {_wood: 5}
	var map := MapData.new(40)
	map.start = Vector2(20, 20)
	EventBus.publish(MapGeneratedEvent.new(map))
	_me = ActorsModule.add_explorer.handle(map.start, 4, kit)
	EventBus.subscribe(AnimalAppearedEvent, func(event: AnimalAppearedEvent) -> void: _animal = event.animal_id)
	AnimalsModule.start_populating.handle(map, [_type])
	ActorsModule.place_actor.handle(_animal, map.start + Vector2(0.5, 0))
	AnimalsModule.guide_animal.handle(_animal, 0.1)


## Dos que no son del mismo bando.
func _meet_brawl(cards: Array[CardType]) -> int:
	var stranger: AnimalType = _type.duplicate()
	stranger.side = &"other"
	return _meet_two(cards, stranger)


func _meet_two(cards: Array[CardType], second_type := _type) -> int:
	_meet([])
	EncountersModule.get_encounter._encounters.current = null
	var first := _animal
	var second := ActorsModule.add_actor.handle(Vector2(21, 20), 4)
	EventBus.publish(AnimalAppearedEvent.new(second, second_type, Vector2(21, 20)))
	_animal = first
	for type in cards:
		EventBus.publish(RewardTakenEvent.new(_me, type))
	AnimalsModule._ambush._animals.add(second, AnimalData.new(second_type))
	EventBus.publish(ExplorerCaughtEvent.new(_me, {_animal: _type, second: second_type}))
	return second


func _meet_with_ally(cards: Array[CardType]) -> int:
	var friend: AnimalType = _type.duplicate()
	friend.side = &"other"
	_meet_two(cards)
	EncountersModule.get_encounter._encounters.current = null
	var id := ActorsModule.add_actor.handle(Vector2(22, 20), 4)
	EventBus.publish(AnimalAppearedEvent.new(id, friend, Vector2(22, 20)))
	_animal = AnimalsModule._ambush._animals.ids()[0]
	AnimalsModule._ambush._animals.add(id, AnimalData.new(friend))
	EventBus.publish(ExplorerCaughtEvent.new(_me, {_animal: _type}, [], id, friend))
	return id


func _play(type: CardType) -> void:
	for card: CardData in _table().hand.duplicate():
		if card.type == type:
			EncountersModule.play_card.handle(card)


func _type_with_damage() -> CardType:
	return _table().hand.filter(func(card: CardData) -> bool: return card.type.damage > 0)[0].type


func _foe() -> FoeData:
	return _table().foes[0]


func _table() -> EncounterData:
	return EncountersModule.get_encounter.handle()


func _life(actor_id: int) -> int:
	return HealthModule.get_health.handle(actor_id)


func _card(damage: int, uses: int = 0) -> CardType:
	var type := CardType.new()
	type.damage = damage
	type.uses = uses
	return type


func _counter(damage: int, prevents: int) -> CardType:
	var type := _card(damage)
	type.counters = Gesture.Kind.STRIKE
	type.counter_prevents = prevents
	return type


func _strike(damage: int) -> AnimalMove:
	var move := _move(damage)
	move.gesture = Gesture.Kind.STRIKE
	return move


func _move(damage: int) -> AnimalMove:
	var move := AnimalMove.new()
	move.damage = damage
	return move
