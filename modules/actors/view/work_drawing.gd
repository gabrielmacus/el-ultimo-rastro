class_name WorkDrawing
extends Resource
## Cómo se ve un trabajo en el mapa: una hoja hacia abajo y otra hacia arriba de la pantalla. Para la izquierda se espejan.

@export var down: ActionSheet
@export var up: ActionSheet


func toward(direction: Vector2) -> ActionSheet:
	return up if direction.y < 0 else down


## En qué parte del movimiento llega el golpe, de 0 a 1.
func hit_at() -> float:
	return down.seconds_between(0, down.hit) / down.seconds_between(0, down.phases.size())


## El cuadro que toca. El golpe cae a la vez en las dos hojas, tarde lo que tarde cada una.
static func frame_at(sheet: ActionSheet, progress: float, hits_at: float) -> int:
	var hit := sheet.seconds_between(0, sheet.hit)
	var all := sheet.seconds_between(0, sheet.phases.size())
	var time := progress / hits_at * hit if progress < hits_at else hit + (progress - hits_at) / (1 - hits_at) * (all - hit)
	for frame in sheet.phases.size():
		time -= sheet.seconds_of(frame)
		if time < -0.0001:
			return frame
	return sheet.phases.size() - 1
