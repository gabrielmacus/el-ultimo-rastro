class_name LitPlace
extends RefCounted
## Un lugar bajo techo: ahí no llega el sol, y las sombras salen de sus fuegos.

const LONG := 0.55     # metros de sombra por cada metro de alto
const FAR := 9.0       # metros: más lejos, un fuego no cuenta
const HERE := 0.35     # metros: lo que está en el mismo lugar que el fuego es el fuego
const DIM := Vector2(0.2, 0.18)   # donde no llega ningún fuego, apenas al pie
const TALL := 39.0     # píxeles que ocupa un metro de alto

var area: Rect2                  # metros
var lamps := PackedVector2Array()


func _init(its_area: Rect2, its_lamps: PackedVector2Array) -> void:
	area = its_area
	lamps = its_lamps


## Cuánto se corre y cuánto sube la sombra de lo que está ahí, por cada píxel de alto. Lejos de los fuegos o entre varios es más corta.
func reach_at(place: Vector2) -> Vector2:
	var away := Vector2.ZERO
	var nearest := FAR
	for lamp in lamps:
		var far := lamp.distance_to(place)
		if far > HERE and far < FAR:
			away += (place - lamp) / far * pow(1 - far / FAR, 2) / far
			nearest = minf(nearest, far)
	if away.is_zero_approx():
		return DIM
	var strong := minf(away.length() * nearest * 2, 1.0) * smoothstep(FAR, FAR * 0.6, nearest)
	return DIM.lerp(IsoProjection.to_screen(away.normalized() * LONG) / TALL * Vector2(1, -1), strong)
