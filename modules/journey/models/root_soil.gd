class_name RootSoil
extends Resource
## Ficha de cómo crecen las raíces de la planta en la tierra de una tribu, según su vínculo con ella.

@export var bond := Bond.Kind.HIDES
## Metros entre una mata y otra al lado de la raíz madre.
@export var near_gap := 2.5
## Metros entre una mata y otra lejos de ella. Hasta esa distancia, siempre hay alguna a la vista.
@export var far_gap := 7.0
## Largo de las raíces: 1 es el normal.
@export var growth := 1.0
@export_group("Cómo se ven")
@export var tint := Color.WHITE
@export var sap := Color("b6ff7a")
## Metros por segundo a los que corre la savia.
@export var pace := 1.2
## Con un cerco de piedras alrededor.
@export var is_fenced := false
## Con brotes nuevos encima.
@export var has_sprouts := false
