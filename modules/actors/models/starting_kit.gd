class_name StartingKit
extends Resource
## Ficha de lo que un explorador trae de entrada. Son cartas y recursos comunes: valen igual que los que consiga.

@export var cards: Array[CardType] = []
@export var resources: Dictionary[ResourceType, int] = {}
## Con cuánta infección empieza. Ningún remedio la baja de ahí.
@export var infection := 0
