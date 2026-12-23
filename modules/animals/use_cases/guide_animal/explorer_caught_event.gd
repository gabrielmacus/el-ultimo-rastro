class_name ExplorerCaughtEvent
extends GameEvent
## Uno o más animales alcanzaron a un explorador.

var explorer_id: int
var animals: Dictionary[int, AnimalType]   # el que lo alcanzó, primero
var saved: Array[int]   # con quiénes estaban peleando, que no están en contra del explorador
var ally_id: int   # quien se pone de su lado
var ally: AnimalType   # null = nadie


func _init(caught_id: int, hunters: Dictionary[int, AnimalType], left_out: Array[int] = [],
		friend_id := 0, friend: AnimalType = null,
) -> void:
	explorer_id = caught_id
	animals = hunters
	saved = left_out
	ally_id = friend_id
	ally = friend
