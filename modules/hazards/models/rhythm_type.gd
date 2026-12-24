class_name RhythmType
extends Resource
## Ficha del ritmo de una zona: cada cuánto le pasa algo a quien la recorre. Vale para cualquier peligro que se reparta por el mapa.

## Metros a los que ya se siente que hay algo.
@export var notices_from := 7.0
## Metros de calma que hay que caminar, por lo menos, entre un peligro y el que sigue.
@export var calm := 26.0
## Metros caminados sin que pase nada que ya aburren: recién ahí hace falta algo más.
@export var dull := 34.0
