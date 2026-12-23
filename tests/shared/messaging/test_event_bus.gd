extends GutTest


class PingEvent:
	extends GameEvent


class PongEvent:
	extends GameEvent


var _calls: Array[String] = []


func before_each() -> void:
	EventBus.clear()
	_calls.clear()


func after_all() -> void:
	EventBus.clear()


func test_publish_calls_subscribers_in_order() -> void:
	EventBus.subscribe(PingEvent, func(_event: PingEvent) -> void: _calls.append("a"))
	EventBus.subscribe(PingEvent, func(_event: PingEvent) -> void: _calls.append("b"))

	EventBus.publish(PingEvent.new())

	assert_eq(_calls, ["a", "b"] as Array[String])


func test_publish_only_reaches_that_event() -> void:
	EventBus.subscribe(PongEvent, func(_event: PongEvent) -> void: _calls.append("pong"))

	EventBus.publish(PingEvent.new())

	assert_eq(_calls.size(), 0)


func test_subscriber_can_unsubscribe_while_listening() -> void:
	EventBus.subscribe(PingEvent, _listen_once)
	EventBus.subscribe(PingEvent, func(_event: PingEvent) -> void: _calls.append("next"))

	EventBus.publish(PingEvent.new())
	EventBus.publish(PingEvent.new())

	assert_eq(_calls, ["once", "next", "next"] as Array[String])


func _listen_once(_event: PingEvent) -> void:
	_calls.append("once")
	EventBus.unsubscribe(PingEvent, _listen_once)
