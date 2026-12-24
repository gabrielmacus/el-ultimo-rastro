class_name FighterClip
extends Resource
## Un pedazo de una hoja, para una acción o para una forma de esperar.

@export var sheet: ActionSheet
@export var first := 0
## -1 = hasta el final.
@export var last := -1
## Si vuelve a empezar. Si no, se queda en el último cuadro.
@export var loops := false
## Si se queda así hasta que le digan cómo esperar, por ejemplo cubierto.
@export var stays := false
## Si, mientras espera así, rodea al otro: va y vuelve caminando una vez, y se agazapa.
@export var circles := false
## Si, mientras espera así, se mece: va y viene despacio entre esos cuadros, sin levantar los pies.
@export var sways := false
## Si se acerca caminando hasta donde llega el golpe, y pega plantado. Quien salta se acerca igual.
@export var walks_up := false
## Si el dibujo ya muestra todo: no se le suman las formas provisorias.
@export var is_whole := false
## Lo que sale del piso, donde está el otro, en el cuadro del golpe: unas raíces, por ejemplo.
@export var sprouts: Texture2D
## Con qué le pega, en cambio, a quien está más abajo que esto: agazapado, o más bajo.
@export var low: FighterClip
## Lo que hace enseguida después, por ejemplo volver a su lugar.
@export var then: FighterClip


func end() -> int:
	return last if last >= 0 else sheet.phases.size() - 1


## Si va hasta el otro: caminando antes, o en un salto.
func moves() -> bool:
	return walks_up or range(first, end() + 1).any(func(frame: int) -> bool: return sheet.phases[frame] == ActionSheet.Phase.AIR)


## Cuánto dura un cuadro al mecerse. En las puntas se demora.
func sway_seconds(frame: int) -> float:
	return 0.6 if frame in [first, end()] else 0.12


## Segundos hasta el golpe, o -1 si en este pedazo no pega.
func time_to_hit() -> float:
	return sheet.seconds_between(first, sheet.hit) if sheet.hit >= first and sheet.hit <= end() else -1.0


func length() -> float:
	return sheet.seconds_between(first, end() + 1) + (then.length() if then != null else 0.0)
