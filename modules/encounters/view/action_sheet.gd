class_name ActionSheet
extends Resource
## Ficha de una acción dibujada: su hoja y qué está haciendo el cuerpo en cada cuadro. La arma
## `comfy/herramientas/accion_al_juego.py` midiendo los pies en el video. Vale para cualquiera: no dice quién es ni a quién le pega.

enum Phase { STILL, WINDUP, PUSH, AIR, IMPACT, RECOVER }

const FILMED := 24.0   # cuadros por segundo del video
## Cuánto más rápido que lo filmado va cada parte. El aviso, lento; el golpe, rápido.
const PACE: Dictionary[Phase, float] = {
	Phase.STILL: 1.6, Phase.WINDUP: 1.1, Phase.PUSH: 1.25, Phase.AIR: 1.25, Phase.IMPACT: 1.2, Phase.RECOVER: 1.8,
}
const FREEZE := 0.1    # segundos que se clava en el cuadro del golpe

@export var texture: Texture2D
## Si se tiñe: rojo donde va el color de la tela y verde donde va el de las plumas.
@export var mask: Texture2D
@export var columns := 8
@export var rows := 1
## Dónde está parado, en píxeles de su cuadro. Mientras un pie apoya, este punto no se mueve.
@export var foot: Vector2
@export var phases: Array[Phase] = []
## El cuadro del golpe, o -1 si no pega.
@export var hit := -1
## Hasta dónde llega adelante cuando cae, contado desde donde está parado: la garra o el arma.
@export var reach := 0.0
## Cuánto avanzó de verdad en el video; con menos, para atrás. Solo se traslada para ese lado. Bastante más lejos que esto no es un salto creíble: antes se acerca corriendo.
@export var distance := 0.0
## Lo que tiene en la mano en el dibujo, con el nombre que usan las fichas.
@export var holds: StringName


func moves() -> bool:
	return Phase.AIR in phases


## Qué parte del camino lleva hecha en ese cuadro: solo avanza en el aire.
func way_done(frame: int) -> float:
	var flown := 0
	for i in frame + 1:
		flown += 1 if phases[i] == Phase.AIR else 0
	return float(flown) / maxi(phases.count(Phase.AIR), 1)


func seconds_of(frame: int) -> float:
	return 1 / (FILMED * PACE[phases[frame]]) + (FREEZE if frame == hit else 0.0)


func seconds_between(first: int, last: int) -> float:
	var total := 0.0
	for i in range(first, last):
		total += seconds_of(i)
	return total
