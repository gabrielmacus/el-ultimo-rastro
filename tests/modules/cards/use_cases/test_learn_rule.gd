extends GutTest
## La regla de una carta no se sabe de entrada: se descubre la primera vez que rinde.

const ME := 1
const CARDS := "res://modules/cards/definitions/cards/"

var _learned: LearnedRuleRepository
var _learn: LearnRuleHandler
var _knows: KnowsRuleHandler
var _machete: CardType = load(CARDS + "machete.tres")
var _spear: CardType = load(CARDS + "spear.tres")


func before_each() -> void:
	EventBus.clear()
	_learned = LearnedRuleRepository.new()
	_learn = LearnRuleHandler.new(_learned)
	_knows = KnowsRuleHandler.new(_learned)


func after_all() -> void:
	EventBus.clear()


func test_it_is_learned_the_first_time_it_works_and_told_once() -> void:
	var told: Array[RuleLearnedEvent] = []
	EventBus.subscribe(RuleLearnedEvent, func(event: RuleLearnedEvent) -> void: told.append(event))
	_play(_machete, false)
	assert_false(_knows.handle(ME, _machete), "jugarla en otro momento no enseña nada")
	_play(_machete, true)
	_play(_machete, true)
	assert_true(_knows.handle(ME, _machete))
	assert_eq(told.size(), 1)


func test_each_one_knows_only_what_they_found_out_about_that_card() -> void:
	_play(_machete, true)
	assert_false(_knows.handle(ME, _spear))
	assert_false(_knows.handle(ME + 1, _machete))


func test_the_card_hints_until_it_is_known() -> void:
	assert_eq(CardText.under(_machete, false), _machete.hint)
	assert_eq(CardText.under(_machete, true), CardText.rule(_machete))


func test_every_card_with_a_moment_hints_without_telling() -> void:
	for file: String in ResourceLoader.list_directory(CARDS):
		var type: CardType = load(CARDS + file)
		assert_eq(type.hint != "", type.counters != Gesture.Kind.NONE, "%s: la pista va si tiene su momento" % type.id)
		assert_lt(type.hint.length(), 46, "%s: la pista entra en la carta" % type.id)
		for words: String in ["daño", "golpear", "saltar", "rodea", "rugir"]:
			assert_false(words in type.hint, "%s: la pista no dice la regla" % type.id)


func _play(type: CardType, is_counter: bool) -> void:
	_learn.handle(CardPlayedEvent.new(ME, CardData.new(type), is_counter))
