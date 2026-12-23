extends GutTest
## Las pistas: cuál se encuentra, cuándo alcanza para entender algo, y que las de las fichas no dejen a nadie trabado.

const CLUES := "res://modules/clues/definitions/clues/"
const MOTHER_ROOT := preload("res://modules/places/definitions/mother_root.tres")
const PAGE := preload("res://modules/clues/view/clues_page.tscn")

var _what := ClueQuestion.new()
var _where := ClueQuestion.new()
var _found: Array[ClueType] = []


func before_each() -> void:
	_found.clear()
	EventBus.clear()
	CluesModule.register()
	EventBus.subscribe(ClueFoundEvent, func(event: ClueFoundEvent) -> void: _found.append(event.clue))


func after_all() -> void:
	EventBus.clear()


func test_a_place_gives_one_clue_and_never_the_same() -> void:
	var clues: Array[ClueType] = [_clue(_what), _clue(_what)]
	for i in 3:
		_choose(clues)

	assert_eq(_found, clues)


func test_it_is_about_what_is_least_understood() -> void:
	var about_where := _clue(_where)
	_choose([_clue(_what)])

	_choose([_clue(_what), about_where])

	assert_eq(_found[-1], about_where)


func test_enough_clues_answer_a_question_wherever_they_come_from() -> void:
	_choose([_clue(_what)])
	assert_false(CluesModule.is_answered.handle(_what))

	_choose([_clue(_what)])

	assert_true(CluesModule.is_answered.handle(_what))
	assert_false(CluesModule.is_answered.handle(_where))


func test_a_place_without_clues_leaves_nothing() -> void:
	_choose([])

	assert_eq(_found.size(), 0)


func test_what_was_found_goes_from_zone_to_zone() -> void:
	_choose([_clue(_what)])

	EventBus.publish(MapGeneratedEvent.new(null))

	assert_eq(CluesModule.get_clues.handle(_what).size(), 1)


func test_following_the_mother_roots_is_enough_to_understand_everything() -> void:
	var questions := _questions()
	for zone in questions.size() * 2:
		_choose(MOTHER_ROOT.options[0].outcomes[0].clues)

	for question in questions:
		assert_true(CluesModule.is_answered.handle(question), question.title)


func test_every_clue_is_complete_and_somewhere() -> void:
	var placed: Array[ClueType] = []
	for file in ResourceLoader.list_directory("res://modules/places/definitions"):
		for option in (load("res://modules/places/definitions/" + file) as PlaceType).options:
			for outcome in option.outcomes:
				placed.append_array(outcome.clues)
	for file in ResourceLoader.list_directory(CLUES):
		var clue: ClueType = load(CLUES + file)
		assert_ne(clue.text, "", file)
		assert_ne(clue.note, "", file)
		assert_has(_questions(), clue.question, file)
		assert_has(placed, clue, file)


func test_there_is_a_goal_for_each_thing_understood() -> void:
	var page: CluesPage = autofree(PAGE.instantiate())

	assert_eq(page.goals.size(), page.questions.size() + 1)


func _questions() -> Array[ClueQuestion]:
	return (autofree(PAGE.instantiate()) as CluesPage).questions


func _clue(question: ClueQuestion) -> ClueType:
	var clue := ClueType.new()
	clue.question = question
	return clue


func _choose(clues: Array[ClueType]) -> void:
	var outcome := PlaceOutcome.new()
	outcome.clues = clues
	EventBus.publish(OptionChosenEvent.new(1, null, null, outcome))
