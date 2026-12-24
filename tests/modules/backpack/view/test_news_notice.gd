extends GutTest
## Los avisos salen de a uno, y lo urgente no espera ni deja nada esperando.

var _notice: NewsNotice


func before_each() -> void:
	_notice = (load("res://modules/backpack/view/news_notice.tscn") as PackedScene).instantiate()
	add_child_autofree(_notice)


func test_notices_wait_their_turn() -> void:
	_notice.tell("uno", "", Ink.GREEN)
	_notice.tell("dos", "", Ink.GREEN)
	_notice._process(0)
	_notice._process(0)
	assert_eq(_notice._title.text, "uno")


func test_what_is_urgent_takes_the_place_of_what_is_shown() -> void:
	_notice.tell("uno", "", Ink.GREEN)
	_notice._process(0)
	_notice.warn("¡Corré!", "", Ink.RED)
	assert_eq(_notice._title.text, "¡Corré!")


func test_nothing_that_was_waiting_comes_after_something_urgent() -> void:
	_notice.tell("uno", "", Ink.GREEN)
	_notice.tell("dos", "", Ink.GREEN)
	EventBus.publish(OpinionChangedEvent.new(TribeType.new(), Deed.Kind.TRADED, 0, 1))
	_notice.warn("¡Corré!", "", Ink.RED)
	_notice._showing.custom_step(10)
	_notice._process(0)
	assert_false(_notice.visible)


func test_what_happens_after_something_urgent_is_told() -> void:
	_notice.warn("¡Corré!", "", Ink.RED)
	_notice.tell("Saliste", "", Ink.GREEN)
	_notice._showing.custom_step(10)
	_notice._process(0)
	assert_eq(_notice._title.text, "Saliste")
