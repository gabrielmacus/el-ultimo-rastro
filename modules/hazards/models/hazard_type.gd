class_name HazardType
extends Resource
## Ficha de un peligro del entorno. Le pasa a cualquiera que esté ahí: explorador, animal o persona.

@export var display_name: String
## Lo que se le dice al explorador cuando le toca.
@export var told: String
## Vida que saca. Al explorador lo deja con 1, salvo que sea mortal.
@export var damage := 4
## Lo mismo para los demás, que son más grandes. 0 = igual que al explorador.
@export var damage_others := 0
## Si puede tumbar al explorador, con las mismas consecuencias que perder una pelea.
@export var is_deadly := false
## Si deja rengo: más despacio hasta curarse en el campamento.
@export var leaves_lame := true
## Metros desde el centro hasta donde alcanza.
@export var radius := 0.7
@export_group("Dónde está")
## Qué hace que alguien, o el tiempo, lo haya dejado en un lugar. Sin motivo, no aparece solo.
@export var motive := Motive.Kind.NONE
## Por qué se lo reconoce antes de pisarlo.
@export var sign_shown := HazardSign.Kind.NONE
@export_group("Si deja atrapado un rato")
## Segundos que tarda en salir un explorador, y los demás.
@export var holds_explorer := 0.0
@export var holds_others := 0.0
@export_group("Si se abre abajo de los pies")
## Segundos que aguanta a alguien encima, sumando las pasadas. 0 = cede enseguida.
@export var bears := 0.0
## Si el explorador cae a otro lugar en vez de quedar atrapado. Una vez abierto, se puede bajar a propósito.
@export var drops := false
@export_group("Si rueda")
## Metros por segundo. 0 = queda en su lugar.
@export var speed := 0.0
## Segundos que tiembla el piso antes de que arranque.
@export var warns_for := 0.0
