class_name RuinType
extends Resource
## Ficha de una ruina que se recorre por dentro: qué hay en cada sala, qué la hace despertar y cuánto. Cómo quedan las salas
## sale de la semilla (RuinPlan).

## Qué cosa del mapa es su entrada: se entra caminando hasta el medio.
@export var door: ThingKind
@export_group("Lo que se puede sacar")
## A mitad de camino: lo que hace falta.
@export var halfway: TreasureType
## Al fondo: lo que vale el riesgo.
@export var deepest: TreasureType
## En la sala de abajo, a la que también se cae desde afuera.
@export var below: TreasureType
## En la entrada: lo que dejó otro que no salió.
@export var belongings: TreasureType
## Al fondo: por dónde se sale a otra zona sin pasar por el mapa. Sin ficha, no hay.
@export var passage: PlaceType
## Al fondo, tallado en la pared: una parte de lo que pasó.
@export var mural: PlaceType
@export_group("Lo que pasa adentro")
@export var rock: HazardType
@export var loose_floor: HazardType
## Con cuánto despierta empiezan a rodar piedras, y cada cuántos segundos. Más despierta, más seguido.
@export var rolls_at := 1
@export var rolls_every := 11.0
@export var never_sooner := 6.0
## Lo que cae cuando se saca lo que la sostenía: con qué velocidad avanza hacia la salida y cuánto avisa antes.
@export var ceiling: HazardType
@export_group("Quiénes viven adentro")
## La estatua que cambia de lugar cuando nadie mira, y despierta con el derrumbe.
@export var guardian: AnimalType
## Los que duermen en la sala de las raíces, uno por lugar.
@export var sleepers: Array[AnimalType] = []
@export_group("La sala que se cierra")
## Con qué velocidad avanzan las paredes y cuánto avisan antes. Sin ficha, es una sala común.
@export var walls: HazardType
## Las palabras que pueden llevar las palancas: salen tres.
@export var signs: Array[WordType] = []
