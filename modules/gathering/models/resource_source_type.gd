class_name ResourceSourceType
extends Resource
## Ficha de algo de donde se saca un recurso: qué da, cuánto y cuántas veces.

@export var resource: ResourceType
## Cuánto da cada vez.
@export var amount := 1
## Cuántas veces se puede usar (0 = no se agota).
@export var uses := 1
## Cuánta energía cuesta cada vez (la barra entera es 100).
@export var energy_cost := 0
## Cuántos minutos del día lleva cada vez.
@export var minutes := 10
## Lo que hace el jugador: "Talar", "Picar".
@export var verb: String
## Si era de alguien, de qué bando.
@export var belongs_to: StringName
