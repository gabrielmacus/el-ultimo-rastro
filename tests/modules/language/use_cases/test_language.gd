extends GutTest
## El idioma de las tribus, con los módulos juntos.

const PLACE := 1

var _me: int
var _water := ResourceType.new()
var _fruit := ResourceType.new()
var _meat := ResourceType.new()
var _trade: TradeType


func before_each() -> void:
	EventBus.clear()
	ActorsModule.register()
	TargetsModule.register()
	EnergyModule.register()
	DayModule.register()
	GatheringModule.register()
	CampModule.register()
	CardsModule.register()
	LanguageModule.register()
	LanguageModule.set_words.handle([_word(_water), _word(_fruit), _word(_meat)])
	_trade = TradeType.new()
	_trade.asks = _water
	_trade.amount = 2
	_trade.resources = {_meat: 1}
	var kit := StartingKit.new()
	kit.resources = {_water: 2, _fruit: 1}
	_me = ActorsModule.add_explorer.handle(Vector2.ZERO, 4, kit)


func after_all() -> void:
	EventBus.clear()


func test_showing_what_they_ask_for_trades_and_teaches_both_words() -> void:
	LanguageModule.offer_item.handle(_me, _talk(), _trade, _water)

	assert_eq(GatheringModule.count_resource.handle(_water), 0)
	assert_eq(GatheringModule.count_resource.handle(_meat), 1)
	assert_true(_knows(_water))
	assert_true(_knows(_meat))
	assert_does_not_have(_talk().trades, _trade, "ya está hecho")


func test_a_wrong_guess_costs_patience_and_nothing_else() -> void:
	for i in 5:
		LanguageModule.offer_item.handle(_me, _talk(), _trade, _fruit)

	assert_eq(_talk().patience, 0)
	assert_eq(GatheringModule.count_resource.handle(_fruit), 1)
	assert_false(_knows(_water))
	LanguageModule.offer_item.handle(_me, _talk(), _trade, _water)
	assert_eq(GatheringModule.count_resource.handle(_water), 2, "ya no quieren saber nada")


func test_guessing_right_teaches_even_without_enough() -> void:
	_trade.amount = 3

	LanguageModule.offer_item.handle(_me, _talk(), _trade, _water)

	assert_true(_knows(_water))
	assert_false(_knows(_meat))
	assert_eq(GatheringModule.count_resource.handle(_water), 2)
	assert_eq(_talk().patience, TalkData.PATIENCE)


func test_the_best_trades_need_you_to_understand() -> void:
	var card := CardType.new()
	var better := TradeType.new()
	better.asks = _fruit
	better.card = card
	better.words_needed = 2
	var talk := LanguageModule.start_talk.handle(PLACE, [better, _trade])
	LanguageModule.offer_item.handle(_me, talk, better, _fruit)
	assert_eq(GatheringModule.count_resource.handle(_fruit), 1)

	LanguageModule.offer_item.handle(_me, talk, _trade, _water)
	LanguageModule.offer_item.handle(_me, talk, better, _fruit)

	assert_eq(CardsModule.get_cards.handle(_me)[0].type, card)


func test_there_is_always_one_to_start_with_and_one_to_learn_for() -> void:
	var trades: Array[TradeType] = []
	for i in 10:
		var trade := TradeType.new()
		trade.words_needed = 0 if i < 5 else 2
		trades.append(trade)

	for place in range(10, 40):
		var offered := LanguageModule.start_talk.handle(place, trades).trades
		assert_eq(offered.size(), StartTalkHandler.OFFERS)
		assert_eq(offered[0].words_needed, 0)
		assert_eq(offered[-1].words_needed, 2)


func test_drawings_teach_words() -> void:
	var outcome := PlaceOutcome.new()
	outcome.teaches = 2
	outcome.shows_writing = true
	assert_false(LanguageModule.has_read_ruins.handle())

	EventBus.publish(OptionChosenEvent.new(
		_me, PlaceData.new(PLACE, PlaceType.new(), Vector2.ZERO), PlaceOption.new(), outcome))

	var known := [_water, _fruit, _meat].filter(_knows)
	assert_eq(known.size(), 2)
	assert_true(LanguageModule.has_read_ruins.handle())


func _talk() -> TalkData:
	return LanguageModule.start_talk.handle(PLACE, [_trade])


func _knows(meaning: ResourceType) -> bool:
	return LanguageModule.knows_word.handle(LanguageModule.get_word.handle(meaning))


func _word(meaning: ResourceType) -> WordType:
	var word := WordType.new()
	word.meaning = meaning
	return word
