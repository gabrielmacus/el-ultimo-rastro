class_name WaterView
extends Node2D
## El agua, que se mueve. Se pinta solo donde hay, y no en toda la pantalla.

const SHORE := 1   # metros alrededor: hasta ahí puede correrse la orilla


func flow(map: MapData) -> void:
	for old in get_children():
		old.queue_free()
	# De a tiras: las que quedan fuera de la pantalla no se dibujan
	for y in map.size:
		var from := -1
		for x in map.size + 1:
			var is_wet := x < map.size and _is_wet(map, Vector2i(x, y))
			if is_wet and from < 0:
				from = x
			elif not is_wet and from >= 0:
				_add_strip(Rect2(from, y, x - from, 1))
				from = -1


func _add_strip(strip: Rect2) -> void:
	var view := Polygon2D.new()
	view.use_parent_material = true
	view.polygon = PackedVector2Array([strip.position, Vector2(strip.end.x, strip.position.y), strip.end, Vector2(strip.position.x, strip.end.y)].map(IsoProjection.to_screen))
	add_child(view)


static func _is_wet(map: MapData, cell: Vector2i) -> bool:
	for x in range(-SHORE, SHORE + 1):
		for y in range(-SHORE, SHORE + 1):
			var near := cell + Vector2i(x, y)
			if Rect2i(0, 0, map.size, map.size).has_point(near) and map.terrain_at(near) == Terrain.Kind.WATER:
				return true
	return false
