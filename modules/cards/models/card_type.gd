class_name CardType
extends Resource
## Ficha de una carta. Un arma, una cura o una defensa son la misma clase, venga de donde venga: lo que hace sale
## de sus datos.

const COUNTER_TIMES := 2   # cuánto rinde contra el gesto indicado

@export var id: StringName
@export var display_name: String
## Cuántas veces se puede usar cada una (0 = no se gasta).
@export var uses := 1
## Cuántas cartas da el objeto. Comparten el desgaste, así que si son varias tiene que poder arreglarse.
@export var copies := 1
## Su dibujo. Sin él, se ve un cuadrado de este color.
@export var picture: Texture2D
@export var color := Color.WHITE
## Qué hace el explorador al jugarla: el nombre de una animación de `explorer_fighter.tscn`.
@export var animation: StringName = &"strike"
## Lo que tiene en la mano al jugarla. El dibujo de su movimiento tiene que mostrar eso.
@export var held: StringName
@export_group("Arreglarla")
## Con qué se deja como nueva en el campamento. Si tiene, gastada no se pierde: pega la mitad.
@export var repair_cost: Dictionary[ResourceType, int] = {}
## Cómo se dice arreglarla: "Afilar".
@export var repair_name: String
## Cómo se dice que está gastada: "Sin filo".
@export var worn_name: String
@export_group("Lo que hace")
@export var damage := 0
## Cuánto daño frena en este turno.
@export var block := 0
@export var heal := 0
## Los estados que le deja al animal, y cuánto de cada uno.
@export var statuses: Dictionary[StatusType, int] = {}
## Si alcanza a todos los que están en contra, y no a uno.
@export var reaches_all := false
@export_group("En su momento")
## Contra qué gesto rinde más: su daño y lo que le saca por turno valen el doble, y suma lo de abajo.
@export var counters := Gesture.Kind.NONE
## Lo que se lee hasta descubrirlo: orienta sin decir la regla.
@export var hint: String
## Daño que hace de más. Para las que solas no lastiman, como la antorcha.
@export var counter_damage := 0
## Cuánto de su golpe evita, en porcentaje. Con 100 pierde la jugada.
@export var counter_prevents := 0
## Cómo se mueve el explorador. Vacío = como siempre con esa carta.
@export var counter_animation: StringName


## Con qué animación se juega, según si es su momento.
func act(is_counter: bool) -> StringName:
	return counter_animation if is_counter and counter_animation != &"" else animation


## Cuánto de un estado deja, según si es su momento.
func amount_of(status: StatusType, is_counter: bool) -> int:
	return statuses[status] * (COUNTER_TIMES if is_counter and status.drains else 1)


## Si hay que decir contra quién. Las que curan o defienden no, y las que alcanzan a todos tampoco.
func needs_target() -> bool:
	return attacks() and not reaches_all


## Si le hace algo a los que están en contra.
func attacks() -> bool:
	return damage > 0 or counter_damage > 0 or not statuses.is_empty()
