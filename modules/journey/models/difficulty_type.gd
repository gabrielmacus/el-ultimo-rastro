class_name DifficultyType
extends Resource
## Ficha de una dificultad. Por ahora solo cambia qué pasa cuando la infección le gana al explorador.

@export var display_name: String
## Una frase simple, con su clave en los textos de historia.
@export var told: StringName
## Se empieza de cero. Si no, se repite la zona con otro mapa.
@export var starts_over := false
