class_name StoryPersonView
extends Node2D
## Alguien de una historia, esperando en el mapa. Se lo distingue de los demás por el nombre y el signo.

const BOUNCE := 5.0   # píxeles

var person: PersonType

var _time := 0.0

@onready var _shape: TribesmanSprite = $Shape
@onready var _name: Label = $Name
@onready var _sign: Label = $Sign
@onready var _sign_height := _sign.position.y


func _ready() -> void:
	_shape.wear(person.tribe)
	_name.text = person.display_name


func _process(delta: float) -> void:
	_time += delta
	_sign.position.y = _sign_height - absf(sin(_time * 3)) * BOUNCE
