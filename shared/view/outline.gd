class_name Outline
extends Node2D
## Un contorno fino que late despacio, sobre la silueta de algo del mapa. Sirve para cualquier cosa dibujada con un StillSprite o
## un WalkerSprite. Va por encima de todo: se ve aunque una planta tape esa cosa en parte.

const EDGE: Shader = preload("res://shared/view/outline.gdshader")
const COLOR := Color("fff3cf")     # el crema del cuaderno
const OFF := Color("b9ad93")       # lo que ahora no se puede usar
const MARGIN := 4.0                # píxeles de la imagen que el borde sale de ella
const PULSE := 3.0
const OVER := 9                     # por encima de las plantas y debajo del cartel
const TILE: Array[Vector2] = [Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2(0.5, 0.5), Vector2(-0.5, 0.5), Vector2(-0.5, -0.5)]

var is_available := true

var _thing: Node2D
var _time := 0.0
var _color := COLOR
var _edges: Array[Variant] = []   # uno por dibujo; se va con el dibujo si lo sacan del mapa


## Qué se resalta. Null: nada.
func follow(thing: Node2D) -> void:
	if thing == _thing and (thing != null or not visible):
		return
	_thing = thing
	_time = 0
	visible = thing != null
	_fit()


func _exit_tree() -> void:
	for edge: Variant in _edges:
		if is_instance_valid(edge):
			(edge as Node).queue_free()


func _process(delta: float) -> void:
	if not is_instance_valid(_thing):
		follow(null)
		return
	_time += delta
	_color = COLOR if is_available else OFF
	_color.a = (0.85 if is_available else 0.45) + 0.15 * cos(_time * PULSE)
	_fit()


func _draw() -> void:
	# Lo que no tiene dibujo propio, como la orilla: el pedazo de piso donde está
	if is_instance_valid(_thing) and drawings_of(_thing).is_empty():
		var corners := PackedVector2Array()
		for corner in TILE:
			corners.append(_thing.global_position + IsoProjection.to_screen(corner))
		draw_polyline(corners, _color, 1.0)


## Todo lo dibujado que hay en una escena.
static func drawings_of(thing: Node) -> Array[Node2D]:
	var found: Array[Node2D] = []
	if thing is StillSprite or thing is WalkerSprite:
		found.append(thing as Node2D)
		return found
	for child in thing.get_children():
		found.append_array(drawings_of(child))
	return found


func _fit() -> void:
	queue_redraw()
	var drawings: Array[Node2D] = []
	if is_instance_valid(_thing):
		drawings = drawings_of(_thing)
	for i in drawings.size():
		if drawings[i] is StillSprite:
			_trace_still(_edge(i, drawings[i]), drawings[i] as StillSprite)
		else:
			var picture := (drawings[i] as WalkerSprite).picture
			_trace_walker(_edge(i, picture), picture)
	for i in range(drawings.size(), _edges.size()):
		if is_instance_valid(_edges[i]):
			(_edges[i] as Sprite2D).hide()


# Va adentro de lo que resalta, para moverse con eso
func _edge(i: int, drawing: Node2D) -> Sprite2D:
	if i == _edges.size():
		_edges.append(null)
	if not is_instance_valid(_edges[i]):
		_edges[i] = _new_edge()
	var edge: Sprite2D = _edges[i]
	if edge.get_parent() != drawing:
		if edge.get_parent() != null:
			edge.get_parent().remove_child(edge)
		drawing.add_child(edge)
	edge.show()
	edge.self_modulate = _color
	return edge


func _new_edge() -> Sprite2D:
	var edge := Sprite2D.new()
	edge.material = ShaderMaterial.new()
	(edge.material as ShaderMaterial).shader = EDGE
	edge.centered = false
	edge.region_enabled = true
	edge.z_index = OVER
	edge.z_as_relative = false
	edge.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	return edge


func _trace_still(edge: Sprite2D, still: StillSprite) -> void:
	var picture := still.picture_now()
	_trace(edge, picture, Rect2(Vector2.ZERO, picture.get_size()), -still.foot_now())
	edge.scale = Vector2(-StillSprite.SIZE if still.is_mirrored_now() else StillSprite.SIZE, StillSprite.SIZE)
	_tell(edge, &"lean", still.lean)
	var soft := still.material as ShaderMaterial
	var wind: Variant = soft.get_shader_parameter(&"wind") if soft != null else null
	_tell(edge, &"wind", wind if wind != null else 0.0)


func _trace_walker(edge: Sprite2D, picture: Sprite2D) -> void:
	var size := picture.texture.get_size() / Vector2(picture.hframes, picture.vframes)
	_trace(edge, picture.texture, Rect2(Vector2(picture.frame_coords) * size, size), picture.offset)
	edge.scale = Vector2.ONE
	_tell(edge, &"lean", 0.0)
	_tell(edge, &"wind", 0.0)


func _trace(edge: Sprite2D, picture: Texture2D, cell: Rect2, offset: Vector2) -> void:
	edge.texture = picture
	edge.region_rect = cell.grow(MARGIN)
	edge.offset = offset - Vector2.ONE * MARGIN
	var size := picture.get_size()
	_tell(edge, &"cell", Vector4(cell.position.x / size.x, cell.position.y / size.y, cell.end.x / size.x, cell.end.y / size.y))


func _tell(edge: Sprite2D, what: StringName, value: Variant) -> void:
	(edge.material as ShaderMaterial).set_shader_parameter(what, value)
