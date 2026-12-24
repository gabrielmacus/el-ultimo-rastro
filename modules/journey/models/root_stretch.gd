class_name RootStretch
extends RefCounted
## Un tramo de raíz que asoma: sale de la tierra, corre un poco y se vuelve a meter. Es parte de una raíz larga que va por debajo.

var points: PackedVector2Array   # metros; el último es el que está más cerca de la raíz madre
var strength: float              # de 0 a 1
var is_born: bool                # si sale de la raíz madre: de ese lado no se mete en la tierra


func _init(stretch_points: PackedVector2Array, stretch_strength: float, born: bool) -> void:
	points = stretch_points
	strength = stretch_strength
	is_born = born
