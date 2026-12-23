class_name InfectionSpreadEvent
extends GameEvent
## La infección avanzó en un explorador: recibe una carta, y pierde vida máxima.

var explorer_id: int
var level: int
var health_cost: int
var gift: CardType


func _init(id: int, new_level: int, cost: int, given: CardType) -> void:
	explorer_id = id
	level = new_level
	health_cost = cost
	gift = given
