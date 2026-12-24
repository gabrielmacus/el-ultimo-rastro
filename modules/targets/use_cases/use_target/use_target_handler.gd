class_name UseTargetHandler
extends RefCounted
## Se apretó la tecla de acción: se usa lo que estaba elegido, y eso queda fijo hasta soltarla.

var _board: TargetBoard


func _init(board: TargetBoard) -> void:
	_board = board


func handle(explorer_id: int) -> void:
	if _board.current == null or _board.is_in_use:
		return
	_board.is_in_use = true
	EventBus.publish(TargetUsedEvent.new(explorer_id, _board.current))


func release() -> void:
	if not _board.is_in_use:
		return
	_board.is_in_use = false
	EventBus.publish(TargetReleasedEvent.new())
