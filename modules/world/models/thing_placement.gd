class_name ThingPlacement
extends RefCounted
## Una cosa puesta en el mapa.

var kind: ThingKind
var position: Vector2   # metros
var look: int           # cuál de sus dibujos le toca: siempre el mismo para el mismo lugar
var is_mirrored := false


func _init(thing_kind: ThingKind, thing_position: Vector2) -> void:
	kind = thing_kind
	position = thing_position
	look = hash(position) % maxi(1, kind.bases.size())
	is_mirrored = kind.can_mirror and hash(position + Vector2.ONE) % 2 == 1


## Por dónde no se puede pasar, en metros del mapa. Vacío si se atraviesa.
func outlines() -> Array[PackedVector2Array]:
	var found: Array[PackedVector2Array] = []
	if kind.bases.is_empty():
		return found
	for base in kind.bases[look].outlines:
		var outline := PackedVector2Array()
		for point in base:
			outline.append(position + (Vector2(point.y, point.x) if is_mirrored else point))   # espejado en pantalla
		found.append(outline)
	if kind.raised != null:
		for wall in kind.raised.walls():
			found.append(Transform2D(0, position) * wall)
	return found


## Si, para quien mira, tapa algo que está ahí y mide ese radio. En metros.
func hides(place: Vector2, radius: float) -> bool:
	var from := place - position
	var behind := -(from.x + from.y) / sqrt(2)
	var beside := absf(from.x - from.y) / sqrt(2)
	if kind.hides_until == 0 or behind + radius < 0 or behind - radius > kind.hides_until:
		return false
	return beside < radius + (kind.hides_beside if behind + radius > kind.hides_after else ThingKind.STEM)


## Metros desde donde se apoya hasta su borde más lejano.
func reach() -> float:
	var farthest := 0.0
	for outline in outlines():
		for point in outline:
			farthest = maxf(farthest, point.distance_to(position))
	return farthest
