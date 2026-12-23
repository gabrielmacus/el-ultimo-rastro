class_name RaisedGround
extends Resource
## Una superficie más alta que el piso, a la que se sube solo por sus accesos. En metros desde donde se apoya la cosa.

const PIECE := 0.1   # metros: de a cuánto se recorre el borde
const THICK := 0.1

@export var outline := PackedVector2Array()
@export var height := 0.35
@export var accesses: Array[GroundAccess] = []


## Cuánto más alto que el piso se está ahí. En un acceso crece con lo que se lleva subido.
func height_at(place: Vector2) -> float:
	for access in accesses:
		if access.has(place):
			return height * access.climbed_at(place)
	return height if Geometry2D.is_point_in_polygon(place, outline) else 0.0


func is_slope(place: Vector2) -> bool:
	return accesses.any(func(access: GroundAccess) -> bool: return access.has(place))


## Lo que frena: todo el borde menos los accesos, y los costados de cada acceso.
func walls() -> Array[PackedVector2Array]:
	var found: Array[PackedVector2Array] = []
	for i in outline.size():
		var from := outline[i]
		var to := outline[(i + 1) % outline.size()]
		var outward := (to - from).orthogonal().normalized()
		if Geometry2D.is_point_in_polygon((from + to) / 2 + outward * 0.01, outline):
			outward = -outward
		var pieces := maxi(1, ceili(from.distance_to(to) / PIECE))
		var start := -1
		for piece in pieces + 1:
			var is_wall := piece < pieces and not _is_open(from.lerp(to, (piece + 0.5) / pieces))
			if is_wall and start < 0:
				start = piece
			elif not is_wall and start >= 0:
				found.append(_wall(from.lerp(to, float(start) / pieces), from.lerp(to, float(piece) / pieces), height, height, outward))
				start = -1
	for access in accesses:
		var side := access.foot.direction_to(access.top).orthogonal()
		for outward: Vector2 in [side, -side]:
			var shift := outward * access.width / 2
			found.append(_wall(access.foot + shift, access.top + shift, 0, height, outward))
	return found


func _is_open(place: Vector2) -> bool:
	return accesses.any(func(access: GroundAccess) -> bool: return access.is_in_line(place) and access.climbed_at(place) > 0 and access.climbed_at(place) < 2)


# De atrás, la piedra tapa el piso hasta donde llega su altura: ahí tampoco se puede estar parado
func _wall(from: Vector2, to: Vector2, from_height: float, to_height: float, outward: Vector2) -> PackedVector2Array:
	var behind := maxf(0, outward.dot(IsoProjection.behind(1).normalized()))
	var corners := PackedVector2Array([from, to, to + outward * THICK, from + outward * THICK])
	if behind > 0:
		corners.append(to + IsoProjection.behind(to_height))
		corners.append(from + IsoProjection.behind(from_height))
	var wall := Geometry2D.convex_hull(corners)
	wall.remove_at(wall.size() - 1)   # repite el primero
	return wall
