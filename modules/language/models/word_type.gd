class_name WordType
extends Resource
## Ficha de una palabra de las tribus: cómo se escribe y qué quiere decir. Por ahora todas nombran una cosa.

@export var id: StringName
@export var meaning: ResourceType
## Los trazos del símbolo, en un cuadrado de 0 a 1.
@export var strokes: Array[PackedVector2Array] = []
## Lo que hace quien la dice, para que se pueda adivinar: "Se toca los labios y mira hacia el río".
@export_multiline var clue: String
