extends GutTest
## El juego entero, con la física de Godot: caminar, chocar y juntar.

const KEYS: Array[StringName] = [&"move_up", &"move_down", &"move_left", &"move_right"]
const RESOURCES: Array[StringName] = [
	&"wood", &"stone", &"water", &"fiber", &"healing_herb", &"poison_herb", &"fruit",
]

var _main: Main
var _player: PlayerView
var _ground: TileMapLayer
var _map: MapData
var _gathered: Array[ResourceGatheredEvent] = []


func before_each() -> void:
	_gathered.clear()
	_main = (load("res://main.tscn") as PackedScene).instantiate()
	_main.map_seed = 7
	# Sin animales, para que ninguno interrumpa; la prueba del encuentro los pide aparte
	(_main.get_node("Animals") as AnimalsView).animals = {}
	(_main.get_node("Tribes") as TribesView).tribes = []
	# Main limpia el bus al entrar: se escucha apenas entra, antes de que pida el mapa
	_main.tree_entered.connect(_listen)
	add_child_autofree(_main)
	_player = _main.get_node("Player")
	_ground = _main.get_node("Map/Ground")


func after_each() -> void:
	for key: StringName in KEYS + ([&"gather"] as Array[StringName]):
		Input.action_release(key)
	get_tree().paused = false


func after_all() -> void:
	EventBus.clear()


func test_player_begins_at_the_start_of_the_map() -> void:
	assert_almost_eq(_where(), _map.start, Vector2(0.01, 0.01))


func test_tiles_match_the_map() -> void:
	for cell: Vector2i in [Vector2i(3, 40), Vector2i(30, 30), Vector2i(50, 12)] as Array[Vector2i]:
		var on_screen := IsoProjection.to_screen(Vector2(cell) + Vector2(0.5, 0.5))
		var tile := _ground.local_to_map(_ground.to_local(on_screen))
		assert_eq(tile, cell)
		assert_eq(_ground.get_cell_atlas_coords(tile).x, _map.terrain_at(cell) as int)


func test_wandering_never_ends_inside_something_solid() -> void:
	seed(1)
	for i in 40:
		await _hold(KEYS.pick_random(), 40)
		assert_true(_map.is_walkable(Vector2i(_where().floor())), "adentro de algo sólido en %s" % _where())
	assert_gt(_where().distance_to(_map.start), 0.5)


func test_every_resource_can_be_gathered() -> void:
	var found: Dictionary[StringName, bool] = {}
	for thing in _map.things:
		var place := _beside(thing.position)
		if not WorldModule.find_way.is_clear(place, place):
			continue   # un árbol del borde, adentro del matorral
		_player.global_position = IsoProjection.to_screen(place)
		var targets: TargetView = _main.get_node("Targets")
		ActorsModule.place_actor.handle(_player.explorer_id, place)
		targets._physics_process(0)
		if targets.target == null or targets.target.kind != OfferSourcesHandler.KIND:
			continue
		var source := GatheringModule.check_source.handle(_player.explorer_id, targets.target.id)
		if found.has(source.type.resource.id):
			continue
		found[source.type.resource.id] = true
		Input.action_press(&"gather")
		await wait_physics_frames(ceili(maxf(source.type.minutes / GatheringView.MINUTES_PER_SECOND, GatheringView.SHORTEST) * 60) + 3)
		Input.action_release(&"gather")
		await wait_physics_frames(2)

	for id in RESOURCES:
		assert_true(_gathered.any(func(event: ResourceGatheredEvent) -> bool: return event.resource.id == id), id)


func test_letting_go_of_the_key_cancels_the_work() -> void:
	for thing in _map.things:
		var place := _beside(thing.position)
		if thing.kind.id != &"fallen_log" or not WorldModule.find_way.is_clear(place, place):
			continue
		_player.global_position = IsoProjection.to_screen(place)
		ActorsModule.place_actor.handle(_player.explorer_id, place)
		var targets: TargetView = _main.get_node("Targets")
		targets._physics_process(0)
		if targets.target != null and targets.target.kind == OfferSourcesHandler.KIND \
				and GatheringModule.check_source.handle(_player.explorer_id, targets.target.id).type.resource.id == &"wood":
			break   # al lado de otros hay algo más a mano
	await wait_physics_frames(2)
	Input.action_press(&"gather")
	await wait_physics_frames(30)
	assert_true((_main.get_node("Gathering/Bar") as Control).visible)
	Input.action_release(&"gather")
	await wait_physics_frames(3)

	assert_eq(_gathered.size(), 0)
	assert_false((_main.get_node("Gathering/Bar") as Control).visible)


func test_a_log_that_was_chopped_disappears() -> void:
	var things: Node = _main.get_node("Map/Things")
	var before := things.get_child_count()
	for thing in _map.things:
		if thing.kind.id == &"fallen_log":
			GatheringModule.gather_resource.handle(_player.explorer_id, GatheringModule.find_source.handle(_player.explorer_id, thing.position).id)
			break
	await wait_physics_frames(2)

	assert_eq(things.get_child_count(), before - 1)


func test_chopping_a_log_costs_more_than_filling_water() -> void:
	var cost: Dictionary[StringName, int] = {}
	for thing in _map.things:
		var source := GatheringModule.find_source.handle(_player.explorer_id, thing.position)
		if source == null or cost.has(source.type.resource.id):
			continue
		var before := EnergyModule.get_energy.handle(_player.explorer_id)
		GatheringModule.gather_resource.handle(_player.explorer_id, source.id)
		cost[source.type.resource.id] = before - EnergyModule.get_energy.handle(_player.explorer_id)

	assert_gt(cost[&"water"], 0)
	assert_gt(cost[&"wood"], cost[&"water"])


func test_camping_stops_the_day_and_the_player_until_leaving() -> void:
	await _pitch_camp()
	assert_true(CampModule.is_camping.handle())
	var minutes := DayModule.get_day.handle().minutes
	var place := _where()

	Input.action_press(&"move_up")
	await _frames(10)
	Input.action_release(&"move_up")
	assert_eq(DayModule.get_day.handle().minutes, minutes)
	assert_eq(_where(), place)

	await _tap(&"camp")
	await _frames(5)
	assert_false(CampModule.is_camping.handle())
	assert_gt(DayModule.get_day.handle().minutes, minutes)


func test_sleeping_from_the_panel_starts_another_day() -> void:
	DayModule.advance_day.handle(DayPhase.DUSK_START)
	await _pitch_camp()

	(_main.get_node("Screen/Camp/Panel/Rows/Sleep") as Button).pressed.emit()

	assert_eq(DayModule.get_day.handle().number(), 2)
	assert_false(get_tree().paused)
	assert_true((_main.get_node("CampSpot") as Node2D).visible, "el campamento queda armado")
	await _frames(3)
	assert_true((_main.get_node("CampSpot/Prompt") as Label).is_visible_in_tree(), "ofrece volver a entrar")
	await _tap(&"camp")
	assert_true(CampModule.is_camping.handle(), "se puede volver a entrar")


func test_letting_go_cancels_the_camp() -> void:
	_player.global_position = IsoProjection.to_screen(_clear_place())
	await _tap(&"camp")
	await _frames(3)

	assert_false(CampModule.is_camping.handle())
	assert_false((_main.get_node("CampSpot") as Node2D).visible)


func test_the_backpack_says_what_things_are_for_and_uses_them() -> void:
	var backpack: BackpackView = _main.get_node("Screen/Backpack")
	var fruit: ResourceType = load("res://modules/gathering/definitions/resources/fruit.tres")
	await _tap(&"backpack")
	assert_true(get_tree().paused)
	assert_eq(backpack._name.text, "Fruta")
	assert_true(backpack._use.disabled)
	assert_eq(backpack._use.text, "Ya tenés toda la energía")
	assert_eq(backpack._cards.get_child_count(), 4, "una de cada clase de carta")

	EventBus.publish(ResourceGatheredEvent.new(_player.explorer_id, 0, fruit, 0, 0, 30, 0))
	backpack._refresh()
	backpack._use.pressed.emit()
	assert_eq(EnergyModule.get_energy.handle(_player.explorer_id), 80)
	assert_eq(GatheringModule.count_resource.handle(fruit), 1)

	await _tap(&"backpack")
	assert_false(get_tree().paused)


# La gente de la aldea se queda afuera: no interrumpe
func _settle() -> void:
	var view: TribesView = _main.get_node("Tribes")
	view.tribes = [load("res://modules/tribes/definitions/tender.tres") as TribeType, load("res://modules/tribes/definitions/burner.tres") as TribeType]
	EventBus.unsubscribe(TribesmanAppearedEvent, view._on_appeared)
	_main._open_map(7)


func test_a_place_is_visited_and_something_happens() -> void:
	_settle()
	var village := _map.things.filter(func(thing: ThingPlacement) -> bool: return thing.kind.id == &"village")
	_player.global_position = IsoProjection.to_screen((village[0] as ThingPlacement).position + Vector2(0, 2))
	await _frames(2)
	assert_true((_main.get_node("Targets/Screen/Slip/Prompt") as Control).is_visible_in_tree())
	await _tap(&"gather")
	await _until(func() -> bool: return _main.get_node("Places").get_child(0) is PlaceSceneView)
	var place: PlaceSceneView = _main.get_node("Places").get_child(0)
	assert_true(get_tree().paused)
	assert_eq(place._options.get_child_count(), 3)

	(place._options.get_child(0) as OptionView).pressed.emit()
	assert_eq(TribesModule.get_opinion.handle(TribesModule.get_host.handle(null)).trust, 2, "por sentarse con ellos")
	place._leave.pressed.emit()
	await _until(func() -> bool: return not get_tree().paused)

	assert_eq(PlacesModule._offer_places.handle(_where()).size(), 1, "vive gente: se puede volver")


func test_a_clue_is_told_in_the_place_and_kept_in_the_backpack() -> void:
	var ruin := _map.things.filter(func(thing: ThingPlacement) -> bool: return thing.kind.id == &"sealed_ruin")
	_player.global_position = IsoProjection.to_screen((ruin[0] as ThingPlacement).position + Vector2(0, 2))
	await _frames(2)
	await _tap(&"gather")
	await _until(func() -> bool: return _main.get_node("Places").get_child(0) is PlaceSceneView)
	var place: PlaceSceneView = _main.get_node("Places").get_child(0)
	(place._options.get_child(1) as OptionView).pressed.emit()
	assert_string_contains(place._gains.text, "Una pista nueva")
	place._leave.pressed.emit()
	await _until(func() -> bool: return not get_tree().paused)

	await _tap(&"backpack")
	var page: CluesPage = _main.get_node("Screen/Backpack/Window/Panel/Rows/Tabs/Rastro")
	(page.get_parent() as TabContainer).current_tab = page.get_index()
	await _frames(2)
	assert_eq((page._rows.get_child(0) as Label).text, page.goals[0], "todavía no entendió nada")
	assert_eq((page._rows.get_child(1) as Label).text, page.questions[0].title)
	assert_true(page._drawing.visible)
	await _tap(&"backpack")


func test_the_mother_root_takes_you_to_another_zone_with_what_you_carry() -> void:
	var wood: ResourceType = load("res://modules/gathering/definitions/resources/wood.tres")
	var flower: ResourceType = load("res://modules/gathering/definitions/resources/moon_flower.tres")
	GatheringModule._bring_resources.handle({wood: 3, flower: 1})
	CampModule.get_camp.handle().has_fire = true
	var cards := CardsModule.get_cards.handle(_player.explorer_id).size()
	var first := _map
	var root := first.things.filter(func(thing: ThingPlacement) -> bool: return thing.kind.id == &"mother_root")
	_player.global_position = IsoProjection.to_screen((root[0] as ThingPlacement).position + Vector2(0, 2))
	await _frames(2)
	await _tap(&"gather")
	await _until(func() -> bool: return _main.get_node("Places").get_child(0) is PlaceSceneView)
	var place: PlaceSceneView = _main.get_node("Places").get_child(0)
	(place._options.get_child(0) as OptionView).pressed.emit()
	place._leave.pressed.emit()

	var journey: JourneyView = _main.get_node("Journey")
	await _until(func() -> bool: return journey._memory.is_visible_in_tree() and journey._memory.modulate.a == 1)
	journey._continue.pressed.emit()
	await _until(func() -> bool: return not get_tree().paused)

	assert_ne(_map, first)
	assert_eq(JourneyModule.get_zone.handle(), 2)
	assert_almost_eq(_where(), _map.start, Vector2(0.01, 0.01))
	assert_eq(_main.get_node("Map/Things").get_child_count(), _map.things.size(), "del mapa anterior no queda nada")
	assert_eq(GatheringModule.count_resource.handle(wood), 3)
	assert_eq(GatheringModule.count_resource.handle(flower), 1, "sin nadie cuidando, no hizo falta")
	assert_eq(CardsModule.get_cards.handle(_player.explorer_id).size(), cards)
	assert_false(CampModule.get_camp.handle().has_fire, "el campamento quedó atrás")
	var found := 0
	for thing in _map.things:
		found += PlacesModule._offer_places.handle(thing.position).filter(
			func(place: TargetData) -> bool: return place.position.distance_to(thing.position) < 0.01).size()
	var pictures := (_main.get_node("Places") as PlacesView).pictures.keys().map(func(type: PlaceType) -> StringName: return type.id)
	var places := _map.things.filter(func(thing: ThingPlacement) -> bool: return thing.kind.id in pictures).size()
	assert_gt(places, 2)
	assert_eq(found, places, "los lugares de este mapa, y ninguno del anterior")


func test_a_new_map_has_its_own_roots_on_the_floor() -> void:
	await get_tree().process_frame
	var signs := _main.get_node("RootSigns")
	assert_gt(signs.get_child_count(), 20)
	var old := signs.get_child(0)
	_main._open_map(8)
	await get_tree().process_frame
	assert_gt(signs.get_child_count(), 20)
	assert_false(is_instance_valid(old) and old.is_inside_tree(), "las del mapa anterior se van")


func test_the_mother_root_can_always_be_reached() -> void:
	for map_seed in range(1, 26):
		_main._open_map(map_seed)
		await get_tree().process_frame   # para que suelte el mapa anterior
		var root := _map.things.filter(func(thing: ThingPlacement) -> bool: return thing.kind.id == &"mother_root")
		assert_eq(root.size(), 1, "mapa %d" % map_seed)
		var way := WorldModule.trace_way.handle(_map.start, (root[0] as ThingPlacement).position)
		assert_lt(way[-1].distance_to((root[0] as ThingPlacement).position), 2.5, "mapa %d" % map_seed)


func test_someone_from_a_tribe_can_be_talked_to_or_fights() -> void:
	var tender: TribeType = load("res://modules/tribes/definitions/tender.tres")
	var burner: TribeType = load("res://modules/tribes/definitions/burner.tres")
	(_main.get_node("Tribes") as TribesView).tribes = [tender, burner]
	_main._open_map(9)
	var people: Array[TribesmanView] = []
	for child in _main.get_node("Tribes").get_children():
		if not (child as TribesmanView).is_posted:
			people.append(child as TribesmanView)
	assert_eq(people.size(), 5)
	AnimalsModule.guide_animal._animals.quiet_until = INF   # que no se busquen entre ellos

	var friend: TribesmanView = people.filter(func(man: TribesmanView) -> bool: return man.tribe == burner)[0]
	var foe: TribesmanView = people.filter(func(man: TribesmanView) -> bool: return man.tribe == tender)[0]
	# Algo muy malo les hizo
	TribesModule.get_opinion.handle(tender).trust = -OpinionData.LIMIT
	EventBus.publish(InfectionSpreadEvent.new(_player.explorer_id, 1, 0, null))
	await _frames(2)
	await _until(func() -> bool: return not get_tree().paused)   # mientras lo siente, el juego se frena
	var place := _clear_place()
	_player.global_position = IsoProjection.to_screen(place)
	# Con un enemigo cerca, el amigo no charla: lo defiende
	for man: TribesmanView in people:
		if man.tribe == tender:
			man.global_position = IsoProjection.to_screen(_map.start)
	friend.global_position = _player.global_position + Vector2(40, 0)
	await _frames(3)
	assert_eq(PlacesModule.find_place.handle(PlacesModule._offer_places.handle(_where())[0].id).type, burner.meeting)

	friend.global_position = IsoProjection.to_screen(_map.start)
	foe.global_position = _player.global_position + Vector2(20, 0)
	await _until(func() -> bool: return EncountersModule.get_encounter.handle() != null)
	assert_eq(EncountersModule.get_encounter.handle().foes[0].type, tender.fighter)
	var battle := await _opened_battle()
	await _until((battle.get_node("Actions") as Control).is_visible_in_tree)
	EncountersModule.flee.handle()
	await _until(func() -> bool: return battle._continue.visible)
	battle._continue.pressed.emit()
	await _until(func() -> bool: return not get_tree().paused)
	await _frames(2)
	assert_eq(AnimalsModule.get_mood.handle(foe.tribesman_id), Mood.Kind.LEAVING)


func test_everything_the_tribes_name_has_its_word() -> void:
	for file in DirAccess.get_files_at("res://modules/language/definitions/trades"):
		var trade: TradeType = load("res://modules/language/definitions/trades/" + file)
		for thing: ResourceType in [trade.asks] + trade.resources.keys():
			assert_not_null(LanguageModule.get_word.handle(thing), "%s: %s" % [file, thing.display_name])


func test_you_trade_in_the_village() -> void:
	_settle()
	TribesModule.get_opinion.handle(TribesModule.get_host.handle(null)).trust = 2   # con quien no confían no hacen tratos
	var village := _map.things.filter(func(thing: ThingPlacement) -> bool: return thing.kind.id == &"village")
	_player.global_position = IsoProjection.to_screen((village[0] as ThingPlacement).position + Vector2(0, 2))
	await _frames(2)
	await _tap(&"gather")
	await _until(func() -> bool: return _main.get_node("Places").get_child(0) is PlaceSceneView)
	var place: PlaceSceneView = _main.get_node("Places").get_child(0)

	place._talk.pressed.emit()
	assert_true(place._trade.visible)
	var trade := place._trade._talk.trades[0]
	GatheringModule._bring_resources.handle({trade.asks: 5})
	(place._trade._offers.get_child(0) as Button).pressed.emit()
	place._trade._show_them(trade.asks)

	assert_true(LanguageModule.knows_word.handle(LanguageModule.get_word.handle(trade.asks)))
	place._trade._close.pressed.emit()
	assert_false(place._trade.visible)


func test_everything_you_can_carry_says_what_it_is_for() -> void:
	var backpack: BackpackView = _main.get_node("Screen/Backpack")
	for file in DirAccess.get_files_at("res://modules/gathering/definitions/resources"):
		var item: ResourceType = load("res://modules/gathering/definitions/resources/" + file)
		assert_ne(item.description, "", item.display_name)
		assert_has(backpack.items, item, item.display_name)


func test_a_jaguar_that_catches_you_takes_you_to_the_battle_scene() -> void:
	var battle := await _start_battle()
	assert_true(get_tree().paused)
	assert_eq(battle.get_node("Hand").get_child_count(), 4)
	await _tap(&"camp")
	assert_false(CampModule.is_camping.handle(), "en la pelea no se acampa")

	(battle.get_node("Actions/Flee") as Button).pressed.emit()
	var next: Button = battle.get_node("Continue")
	await _until(next.is_visible_in_tree)
	assert_true(get_tree().paused, "espera a que se lea cómo terminó")
	next.pressed.emit()
	await _until(func() -> bool: return not get_tree().paused)

	assert_false(is_instance_valid(battle), "se vuelve al mapa")


func test_a_card_is_played_from_the_hand_and_cannot_be_rushed() -> void:
	var battle := await _start_battle()
	var encounter := EncountersModule.get_encounter.handle()
	var cards: Array[Node] = battle.get_node("Hand").get_children()

	(cards[0] as Button).pressed.emit()
	(cards[1] as Button).pressed.emit()
	(battle.get_node("Actions/EndTurn") as Button).pressed.emit()
	assert_eq(encounter.plays_left, 1, "mientras se ve una jugada no se puede hacer otra")

	await _until((battle.get_node("Actions") as Control).is_visible_in_tree)
	assert_eq(battle.get_node("Hand").get_child_count(), 3)


func test_a_card_says_its_rule_and_the_screen_what_you_achieved() -> void:
	var battle := await _start_battle()
	var encounter := EncountersModule.get_encounter.handle()
	encounter.foes[0].next_move = encounter.foes[0].type.moves[1]
	encounter.hand = [CardData.new(load("res://modules/cards/definitions/cards/machete.tres"))]
	var hand: HandView = battle.get_node("Hand")
	hand.deal(encounter.hand)
	battle._let_choose(encounter)
	var rule: Label = hand.get_child(-1).get_node("Rows/Rule")
	assert_eq(rule.text, encounter.hand[0].type.hint, "sin haberlo probado, solo una pista")

	hand.chosen.emit(encounter.hand[0])
	await _until((battle.get_node("Actions") as Control).is_visible_in_tree)
	assert_eq((battle.get_node("Achievement") as Label).text, "¡Doble daño!")
	assert_eq(HealthModule.get_health.handle(encounter.foes[0].id), encounter.foes[0].type.health - 10)


func test_listening_puts_a_card_in_your_hand_and_leaves_its_mark() -> void:
	var battle := await _start_battle()
	var listen: Button = battle.get_node("Actions/Listen")
	assert_false(listen.visible, "la planta todavía no le habló")
	EventBus.publish(ActorHurtEvent.new(_player.explorer_id, 12))
	EventBus.publish(TurnStartedEvent.new())
	await _until((battle.get_node("Actions") as Control).is_visible_in_tree)
	assert_true(listen.visible)

	listen.pressed.emit()
	await _until((battle.get_node("Actions") as Control).is_visible_in_tree)

	assert_eq(battle.get_node("Hand").get_child_count(), 5)
	assert_true(listen.disabled, "ya tiene una en la mano")
	assert_eq((battle.get_node("Scenery/Stage/Explorer/Body/Shape") as ExplorerFighterShape).infection, 3)
	assert_eq((battle.get_node("ExplorerBox/Rows/Bar/Amount") as Label).text, "8/18")


func test_against_two_you_pick_who_the_card_goes_to() -> void:
	var battle := await _start_battle_against_two()
	var actions: Control = battle.get_node("Actions")
	var encounter := EncountersModule.get_encounter.handle()
	encounter.hand = [CardData.new(load("res://modules/cards/definitions/cards/fang.tres"))]
	var hand: HandView = battle.get_node("Hand")
	hand.deal(encounter.hand)

	hand.chosen.emit(encounter.hand[0])
	assert_eq(encounter.plays_left, 3, "falta decir contra quién")
	(battle.get_node("Panels").get_child(1).get_node("Target") as Button).pressed.emit()
	await _until(actions.is_visible_in_tree)

	assert_eq(HealthModule.get_health.handle(98), encounter.foes[0].type.health)
	assert_lt(HealthModule.get_health.handle(99), encounter.foes[1].type.health)


func test_a_counter_against_one_of_two_does_not_freeze_the_battle() -> void:
	var battle := await _start_battle_against_two()
	var actions: Control = battle.get_node("Actions")
	var encounter := EncountersModule.get_encounter.handle()
	var puma := encounter.foes[1]
	puma.next_move = puma.type.moves[1]
	encounter.hand = [CardData.new(load("res://modules/cards/definitions/cards/machete.tres"))]
	battle._let_choose(encounter)

	EncountersModule.play_card.handle(encounter.hand[0], puma.id)
	assert_true(battle._is_showing)
	await _until(actions.is_visible_in_tree)

	assert_eq(HealthModule.get_health.handle(99), puma.type.health - 10)


func test_winning_a_fight_offers_cards_to_choose() -> void:
	var battle := await _start_battle()
	var encounter := EncountersModule.get_encounter.handle()
	EventBus.publish(ActorHurtEvent.new(encounter.foes[0].id, encounter.foes[0].type.health - 1))
	encounter.hand = [CardData.new(load("res://modules/cards/definitions/cards/machete.tres"))]
	(battle.get_node("Hand") as HandView).deal(encounter.hand)
	EncountersModule.play_card.handle(encounter.hand[0])
	var reward: RewardView = battle.get_node("Reward")
	await _until(reward.is_visible_in_tree)
	var before := CardsModule.get_cards.handle(_player.explorer_id).size()
	assert_eq(reward.get_node("Cards").get_child_count(), 3)

	(reward.get_node("Cards").get_child(0) as Button).pressed.emit()
	await _until((battle.get_node("Continue") as Button).is_visible_in_tree)

	assert_gt(CardsModule.get_cards.handle(_player.explorer_id).size(), before)


func test_every_card_and_move_has_its_animation() -> void:
	var explorer := _animations_of("res://modules/encounters/view/explorer_fighter.tscn")
	for file in DirAccess.get_files_at("res://modules/cards/definitions/cards"):
		var card: CardType = load("res://modules/cards/definitions/cards/" + file)
		assert_true(explorer.has_animation(card.animation), "%s: %s" % [card.display_name, card.animation])
		assert_true(card.counter_animation == &"" or explorer.has_animation(card.counter_animation), card.display_name)
	var fighters := (_main.get_node("Encounters") as EncountersView).fighters
	for type in fighters:
		var animal := _animations_of(fighters[type].resource_path)
		for move in type.moves:
			assert_true(animal.has_animation(move.animation), move.display_name)
			assert_true(animal.has_animation(move.animation + FighterView.READY), move.display_name)
			assert_true(animal.has_animation(move.animation + FighterView.COUNTERED), move.display_name)


func test_losing_takes_you_back_to_where_you_started() -> void:
	_player.global_position = IsoProjection.to_screen(_clear_place())
	var jaguar := _bring_jaguar()
	jaguar.global_position = _player.global_position + Vector2(30, 0)
	await _frames(15)
	assert_not_null(EncountersModule.get_encounter.handle())
	while EncountersModule.get_encounter.handle() != null:
		EncountersModule.end_turn.handle()

	assert_almost_eq(_where(), _map.start, Vector2(0.01, 0.01))


## Lo que asusta a todos se ve en todos, y no solo en uno.
func test_scaring_everyone_makes_all_of_them_recoil() -> void:
	var battle := await _start_battle_against_two()
	var card := CardData.new(load("res://modules/cards/definitions/cards/stone_mask.tres"))
	EncountersModule.get_encounter.handle().hand.append(card)
	EncountersModule.play_card.handle(card, 0)
	var recoiled: Dictionary[int, bool] = {}
	await _until(func() -> bool:
		for id in battle._animals:
			var foe: DrawnFighter = battle._animals[id]
			if foe._is_busy and foe._clip == foe.clips[&"flinch"]:
				recoiled[id] = true
		return recoiled.size() == 2)
	assert_eq(recoiled.size(), 2)
	await _until((battle.get_node("Actions") as Control).is_visible_in_tree)


# Primero se traen los dibujos, con la pantalla tapada
func _opened_battle() -> BattleView:
	for i in 1000:
		if _main.get_node("Encounters").get_child(0) is BattleView:
			break
		OS.delay_msec(5)   # las pruebas corren más rápido que el reloj, y el disco no
		await get_tree().process_frame
	return _main.get_node("Encounters").get_child(0)


func _start_battle() -> BattleView:
	_bring_jaguar().global_position = _player.global_position + Vector2(30, 0)
	await _until(func() -> bool: return EncountersModule.get_encounter.handle() != null)
	var battle := await _opened_battle()
	await _until((battle.get_node("Actions") as Control).is_visible_in_tree)
	return battle


## Un jaguar (98) y un puma (99).
func _start_battle_against_two() -> BattleView:
	var jaguar: AnimalType = load("res://modules/animals/definitions/jaguar.tres")
	var puma: AnimalType = load("res://modules/animals/definitions/puma.tres")
	(_main.get_node("Animals") as AnimalsView).animals = {
		jaguar: load("res://modules/animals/view/jaguar.tscn"), puma: load("res://modules/animals/view/puma.tscn")}
	EventBus.publish(AnimalAppearedEvent.new(98, jaguar, Vector2.ZERO))
	EventBus.publish(AnimalAppearedEvent.new(99, puma, Vector2.ZERO))
	EventBus.publish(ExplorerCaughtEvent.new(_player.explorer_id, {98: jaguar, 99: puma}))
	var battle := await _opened_battle()
	await _until((battle.get_node("Actions") as Control).is_visible_in_tree)
	return battle


func _until(condition: Callable) -> void:
	for i in 900:
		if condition.call():
			return
		await get_tree().physics_frame
	fail_test("nunca pasó lo que se esperaba")


func _animations_of(scene: String) -> AnimationPlayer:
	var fighter: Node = autofree((load(scene) as PackedScene).instantiate())
	return fighter.get_node("Animations")


func _bring_jaguar() -> AnimalView:
	var animals: AnimalsView = _main.get_node("Animals")
	var jaguar: AnimalType = load("res://modules/animals/definitions/jaguar.tres")
	animals.animals = {jaguar: load("res://modules/animals/view/jaguar.tscn")}
	AnimalsModule.start_populating.handle(_map, [jaguar])
	return animals.get_child(-1)


# El agua se junta desde la orilla
# Lo más cerca que se puede estar parado
func _beside(place: Vector2) -> Vector2:
	for ring in 12:
		for i in 16:
			var spot := place + Vector2.from_angle(TAU * i / 16) * ring * 0.25
			if WorldModule.find_way.is_clear(spot, spot + Vector2(0.01, 0)):
				return spot
	return place


func _clear_place() -> Vector2:
	for x in _map.size:
		for y in _map.size:
			var place := Vector2(x, y) + Vector2(0.5, 0.5)
			if _map.is_walkable(Vector2i(x, y)) and WorldModule.find_way.is_clear(place, place) and GatheringModule.find_source.handle(_player.explorer_id, place) == null:
				return place
	return Vector2.ZERO


# Con el juego en pausa no sirve la espera de GUT, que también se frena
func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame


func _pitch_camp() -> void:
	_player.global_position = IsoProjection.to_screen(_clear_place())
	await _press(&"camp", true)
	await _frames(ceili(CampView.PITCH_SECONDS * 60) + 5)
	await _press(&"camp", false)


func _press(action: StringName, is_pressed: bool) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = is_pressed
	Input.parse_input_event(event)
	await _frames(2)


func _tap(action: StringName) -> void:
	await _press(action, true)
	await _press(action, false)


func _listen() -> void:
	EventBus.subscribe(MapGeneratedEvent, func(event: MapGeneratedEvent) -> void: _map = event.map)
	EventBus.subscribe(ResourceGatheredEvent, func(event: ResourceGatheredEvent) -> void: _gathered.append(event))


func _hold(key: StringName, frames: int) -> void:
	Input.action_press(key)
	await wait_physics_frames(frames)
	Input.action_release(key)


func _where() -> Vector2:
	return IsoProjection.to_world(_player.global_position)
