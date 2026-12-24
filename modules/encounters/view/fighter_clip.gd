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
## Si, mientras espera así, rodea al otro: unos pasos en arco, y vuelve.
@export var circles := false
## Lo que hace enseguida después, por ejemplo volver a su lugar.
@export var then: FighterClip


func end() -> int:
	return last if last >= 0 else sheet.phases.size() - 1


## Segundos hasta el golpe, o -1 si en este pedazo no pega.
func time_to_hit() -> float:
	return sheet.seconds_between(first, sheet.hit) if sheet.hit >= first and sheet.hit <= end() else -1.0


func length() -> float:
	return sheet.seconds_between(first, end() + 1) + (then.length() if then != null else 0.0)
