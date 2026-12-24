class_name AddOfferHandler
extends RefCounted
## Un módulo tiene cosas para usar con la tecla de acción. Da la consulta que dice cuáles están al alcance.

var _board: TargetBoard


func _init(board: TargetBoard) -> void:
	_board = board


func handle(offer: Callable) -> void:
	_board.offers.append(offer)
