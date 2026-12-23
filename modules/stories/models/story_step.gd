class_name StoryStep
extends Resource
## Un paso de una historia: con quién hay que encontrarse y qué se puede hacer. Sin escena, es un final.

@export var id: StringName
## Lo que se anota al llegar a este paso, escrito por el explorador: qué pasó y a quién busca. El primero va vacío.
@export_multiline var note: String
## El encuentro. Lo que pasa con cada opción dice a qué paso va (`Next Step`).
@export var scene: PlaceType
## Cuántas zonas más adelante aparece. Con 0, en la misma.
@export var zones_later := 0
## Cuántas zonas espera desde que aparece. Con 0, siempre.
@export var waits_zones := 0
## A qué paso va si se cansó de esperar.
@export var if_late: StringName
