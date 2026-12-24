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
const LEVEL := 12      # píxeles de alto de cada renglón de `fronts`
const NOTHING := -999.0   # a esa altura no hay cuerpo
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
## Los cuadros en que amaga sin llegar a tocar: en cada uno el otro se echa atrás.
@export var feints: PackedInt32Array = []
## Hasta dónde llega adelante en el cuadro del golpe, contado desde donde está parado: la garra, la boca o el arma.
@export var reach := 0.0
## Entre qué alturas está lo que pega, en ese cuadro.
@export var strikes_from := 0.0
@export var strikes_to := 0.0
## Hasta dónde llega el cuerpo hacia adelante, por cuadro y por renglón desde el piso. Lo mide `contacto.py`.
@export var levels := 0
@export var fronts: PackedInt32Array = []
## Cuánto avanzó de verdad en el video; con menos, para atrás. Solo se traslada para ese lado. Bastante más lejos que esto no es un salto creíble: antes se acerca corriendo.
@export var distance := 0.0
## Lo que tiene en la mano en el dibujo, con el nombre que usan las fichas.
@export var holds: StringName


func moves() -> bool:
	return Phase.AIR in phases


## Qué parte del camino lleva hecha en ese cuadro: solo avanza en el aire. Si no salta, ya está donde pega.
func way_done(frame: int) -> float:
	if not moves():
		return 1.0
	var flown := 0
	for i in frame + 1:
		flown += 1 if phases[i] == Phase.AIR else 0
	return float(flown) / phases.count(Phase.AIR)


## Lo mismo para la profundidad: se pone a la altura del otro para cuando le pega.
func depth_done(frame: int) -> float:
	return minf(way_done(frame) / way_done(hit), 1) if hit >= 0 and way_done(hit) > 0 else way_done(frame)


## El frente del cuerpo entre esas alturas, o NOTHING si ahí no hay nada: un golpe alto le pasa por arriba al que está agazapado.
func front_at(frame: int, low: float, high: float) -> float:
	var front := NOTHING
	# Los renglones que entran enteros; si es más fino que eso, el que lo tiene en el medio
	var from := ceili(low / LEVEL)
	var to := int(high / LEVEL)
	if to <= from:
		from = int((low + high) / 2 / LEVEL)
		to = from + 1
	for level in range(from, mini(to, levels)):
		front = maxf(front, fronts[frame * levels + level])
	return front


## Lo más alto que llega el cuerpo en ese cuadro.
func height_of(frame: int) -> float:
	for level in range(levels - 1, -1, -1):
		if fronts[frame * levels + level] > NOTHING:
			return (level + 1) * LEVEL
	return 0


func seconds_of(frame: int) -> float:
	return 1 / (FILMED * PACE[phases[frame]]) + (FREEZE if frame == hit else 0.0)


func seconds_between(first: int, last: int) -> float:
	var total := 0.0
	for i in range(first, last):
		total += seconds_of(i)
	return total
