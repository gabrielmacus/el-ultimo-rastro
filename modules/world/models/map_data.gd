class_name MapData
extends RefCounted
## Un mapa cuadrado, de un metro por celda: su terreno, lo que hay encima y dónde empieza el jugador.

var size: int
var start := Vector2.ZERO
var things: Array[ThingPlacement] = []
var areas: Array[ZoneArea] = []   # sus rincones, si tiene

var _terrain := PackedByteArray()


func _init(map_size: int) -> void:
	size = map_size
	_terrain.resize(size * size)


func has_cell(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.y >= 0 and cell.x < size and cell.y < size


## Fuera del mapa todo es matorral: no se camina.
func terrain_at(cell: Vector2i) -> Terrain.Kind:
	return _terrain[cell.y * size + cell.x] as Terrain.Kind if has_cell(cell) else Terrain.Kind.THICKET


func set_terrain(cell: Vector2i, kind: Terrain.Kind) -> void:
	_terrain[cell.y * size + cell.x] = kind


func is_walkable(cell: Vector2i) -> bool:
	return Terrain.is_walkable(terrain_at(cell))


## Si ahí hay una escalera o una rampa.
func is_slope(position: Vector2) -> bool:
	return things.any(func(thing: ThingPlacement) -> bool:
		return thing.kind.raised != null and thing.kind.raised.is_slope(position - thing.position))
