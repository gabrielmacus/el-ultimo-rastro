class_name StoryPersonView
extends Node2D
## Alguien de una historia, esperando en el mapa. Se lo distingue de los demás por el nombre y la pluma.

var person: PersonType

@onready var _shape: TribesmanSprite = $Shape
@onready var _name: Label = $Name


func _ready() -> void:
	_shape.wear(person.tribe)
	_name.text = person.display_name
