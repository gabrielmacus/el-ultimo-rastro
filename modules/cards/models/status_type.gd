class_name StatusType
extends Resource
## Ficha de un estado: algo que le queda encima a cualquiera de los dos en una pelea. Lo pone una carta o la jugada
## de un animal, y vale lo mismo para ambos.

@export var id: StringName
@export var display_name: String
@export var color := Color.WHITE
## Qué significa para el animal: "no te ataca". Con %d, se escribe ahí el número.
@export var on_animal: String
## Y para el explorador: "jugás una carta menos".
@export var on_explorer: String
## Si el número son los turnos que dura. Si no, es su fuerza, y no se va solo.
@export var lasts_turns := true
@export_group("Lo que hace")
## Pierde el número en vida cada turno.
@export var drains := false
## Cuánto de su golpe le queda, en porcentaje. Con 0 no puede pegar.
@export var hit_percent := 100
## Cuántas cosas menos hace. El animal hace una sola por turno; el explorador siempre puede al menos una.
@export var actions_lost := 0
## Si tiene a otro con quien pelearse, en vez de quedarse sin hacer nada se va contra ese.
@export var turns_away := false
## Su próximo golpe suma el número, y se le va.
@export var powers_next_hit := false
## Todos sus golpes suman el número.
@export var powers_every_hit := false
