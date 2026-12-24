class_name WaterView
extends Node2D
## El agua, que se mueve. Se pinta solo donde hay, y no en toda la pantalla.

const SHORE := 1   # metros alrededor: hasta ahí puede correrse la orilla
const BLOCK := 12  # metros: cada bloque se dibuja de una vez, y los que quedan fuera de la pantalla no se dibujan


var _shapes: Array[Mosaic] = []


func flow(map: MapData) -> void:
	_shapes.clear()
	for old in get_children():
		old.queue_free()
	for x in range(0, map.size, BLOCK):
		for y in range(0, map.size, BLOCK):
			_add_block(map, Rect2i(x, y, BLOCK, BLOCK).intersection(Rect2i(0, 0, map.size, map.size)))


func _add_block(map: MapData, block: Rect2i) -> void:
	var shape := Mosaic.new()
	var is_dry := true
	for y in range(block.position.y, block.end.y):
		var from := -1
		for x in range(block.position.x, block.end.x + 1):
			var is_wet := x < block.end.x and _is_wet(map, Vector2i(x, y))
			if is_wet and from < 0:
				from = x
			elif not is_wet and from >= 0:
				var strip := Rect2(from, y, x - from, 1)
				shape.polygon(PackedVector2Array([strip.position, Vector2(strip.end.x, strip.position.y), strip.end, Vector2(strip.position.x, strip.end.y)].map(IsoProjection.to_screen)), Color.WHITE)
				is_dry = false
				from = -1
	if is_dry:
		return
	var view := Node2D.new()
	view.use_parent_material = true
	view.draw.connect(shape.draw.bind(view))
	_shapes.append(shape)
	add_child(view)


static func _is_wet(map: MapData, cell: Vector2i) -> bool:
	for x in range(-SHORE, SHORE + 1):
		for y in range(-SHORE, SHORE + 1):
			var near := cell + Vector2i(x, y)
			if Rect2i(0, 0, map.size, map.size).has_point(near) and map.terrain_at(near) == Terrain.Kind.WATER:
				return true
	return false
