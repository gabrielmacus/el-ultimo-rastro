class_name AnimalActedEvent
extends GameEvent
## El animal hizo lo que había anunciado, o perdió la jugada.

var animal_id: int
var move: AnimalMove
var damage: int   # el que no se frenó
var lost_move: bool
var target_id: int   # 0 = el explorador


func _init(id: int, done: AnimalMove, damage_done: int, did_nothing: bool, against_id := 0) -> void:
	animal_id = id
	move = done
	damage = damage_done
	lost_move = did_nothing
	target_id = against_id
