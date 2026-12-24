class_name TreasureType
extends Resource
## Ficha de algo que se puede sacar de una ruina. Sacarlo la despierta.

## Con artículo: "la flor de luna".
@export var display_name: String
## El cartel: "Cortar la flor de luna".
@export var verb: String
## El movimiento con que se saca, y lo que tiene en la mano: `hands` si nada.
@export var gesture: StringName
@export var held: StringName
@export var resources: Dictionary[ResourceType, int] = {}
@export var cards: Array[CardType] = []
## Cuánto despierta a la ruina.
@export var wakes := 1
## Si no es de la ruina: lo dejó alguien. Es de quien lo encuentra, ahí mismo, y no despierta nada.
@export var is_left_behind := false
## Un dibujo que se encuentra ahí. Queda en el cuaderno.
@export var sketch: SketchType
## Cuánto ocupa en el piso, en metros desde el centro: ahí no se pisa. Con 0 se pasa por encima.
@export var base := 0.0
## Si al sacarlo se viene abajo el paso por donde se llegó, y se abre otro.
@export var brings_down := false
