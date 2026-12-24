class_name ClueQuestion
extends Resource
## Ficha de algo que el explorador quiere entender. Con pistas suficientes, saca su conclusión.

## Qué parte del dibujo antiguo completa.
enum Part { HEART, PLACE, WAY, NONE }

@export var id: StringName
@export var title: String
## Lo que anota al entenderlo, en primera persona.
@export_multiline var conclusion: String
## Cuántas pistas hacen falta, vengan de donde vengan.
@export var needed := 2
@export var part := Part.HEART
