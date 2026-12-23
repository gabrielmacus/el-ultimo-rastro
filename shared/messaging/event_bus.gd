class_name EventBus
extends RefCounted
## Avisa cada evento a quienes escuchan su clase, en el orden en que se suscribieron. Quien publica espera a
## que terminen todos.

static var _subscribers: Dictionary[Script, Array] = {}


static func subscribe(event_type: Script, callback: Callable) -> void:
	if not _subscribers.has(event_type):
		_subscribers[event_type] = []
	_subscribers[event_type].append(callback)


static func unsubscribe(event_type: Script, callback: Callable) -> void:
	if _subscribers.has(event_type):
		_subscribers[event_type].erase(callback)


static func publish(event: GameEvent) -> void:
	var event_type: Script = event.get_script()
	if not _subscribers.has(event_type):
		return
	# Se recorre una copia: así quien escucha puede desuscribirse sin saltear al siguiente
	for callback: Callable in _subscribers[event_type].duplicate():
		callback.call(event)


static func clear() -> void:
	_subscribers.clear()
