class_name AnimalMove
extends Resource
## Ficha de algo que un animal hace en su turno. Se anuncia antes, para poder decidir.

@export var display_name: String
## Lo que se ve venir: "Se agazapa para saltar".
@export var warning: String
## Qué clase de gesto es: hay cartas que rinden más contra cada uno.
@export var gesture := Gesture.Kind.NONE
## El nombre de una animación de su escena de pelea. La misma con `_ready` es la pose con la que se la ve venir, y con
## `_countered`, cómo le sale si una carta lo lastima en su momento.
@export var animation: StringName
@export var damage := 0
## Los estados en los que queda él mismo, y cuánto de cada uno.
@export var on_itself: Dictionary[StatusType, int] = {}
## Los que le deja al explorador, si el golpe no se frena entero.
@export var on_explorer: Dictionary[StatusType, int] = {}
