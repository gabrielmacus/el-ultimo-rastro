class_name ResourceType
extends Resource
## Ficha de un recurso. Todos son la misma clase con distintos datos: uno nuevo es una ficha nueva.

@export var id: StringName
@export var display_name: String
## Su dibujo. Sin él, se ve un cuadrado de este color.
@export var picture: Texture2D
@export var color := Color.WHITE
## Para pedir "cualquier comida" o "cualquier hierba" sin importar cuál.
@export var family: StringName
## Cuánto se puede llevar (0 = sin tope).
@export var max_carried := 0
## De dónde sale y para qué sirve, en una o dos frases.
@export_multiline var description: String
@export_group("Usarlo desde la mochila")
## Lo que dice el botón: "Comer".
@export var use_name := "Usar"
## Cuánta energía da.
@export var energy_when_used := 0
## Cuánta vida da.
@export var health_when_used := 0
## Cuánta vida da si se lo cocina en la fogata. Da también la energía de siempre.
@export var health_when_cooked := 0
## Si hace retroceder la infección.
@export var cures_infection := false
