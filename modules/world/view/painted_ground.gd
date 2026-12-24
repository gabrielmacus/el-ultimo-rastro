class_name PaintedGround
extends Node2D
## El piso, ya pintado. Calcular cada punto es lo que más le pesa a la placa, y casi nada cambia: se pinta una vez, de a
## pedazos, cuando la cámara se acerca, y después es solo una imagen. El agua se mueve, así que esa se sigue pintando siempre.

const DOT := 0.68       # el cuadradito del piso, el mismo de ground.gdshader: un punto de la imagen por cada uno
const DOTS := 512       # de lado, cada pedazo
const SIDE := DOT * DOTS
const MARGIN := 120.0   # píxeles alrededor de lo que se ve: se pinta antes de que haga falta

## Con qué se pinta.
@export var paint: ShaderMaterial

var area := PackedVector2Array()   # hasta dónde hay piso

var _patches: Dictionary[Vector2i, SubViewport] = {}
var _views: Dictionary[Vector2i, Sprite2D] = {}


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = 100   # después de la cámara


## Otro mapa: lo pintado ya no sirve.
func lay(new_area: PackedVector2Array) -> void:
	area = new_area
	for cell: Vector2i in _patches.keys():
		_drop(cell)


func count() -> int:
	return _patches.size()


func _process(_delta: float) -> void:
	if area.is_empty() or MapCurtain.is_closed:
		return
	var seen := (get_canvas_transform().affine_inverse() * get_viewport_rect())
	var near := _cells_in(seen.grow(MARGIN))
	var kept := _cells_in(seen.grow(MARGIN + SIDE))
	for cell: Vector2i in _patches.keys():
		if not kept.has_point(cell):
			_drop(cell)
	for x in range(near.position.x, near.end.x):
		for y in range(near.position.y, near.end.y):
			if not _patches.has(Vector2i(x, y)):
				_paint(Vector2i(x, y))


func _paint(cell: Vector2i) -> void:
	var corner := Vector2(cell) * SIDE
	var easel := SubViewport.new()
	easel.size = Vector2i(DOTS, DOTS)
	easel.disable_3d = true
	easel.transparent_bg = true
	easel.gui_disable_input = true
	easel.render_target_update_mode = SubViewport.UPDATE_ONCE
	var ground := Polygon2D.new()
	ground.polygon = area
	ground.material = paint
	easel.add_child(ground)
	add_child(easel)
	easel.canvas_transform = Transform2D(0, Vector2.ONE / DOT, 0, -corner / DOT)
	var view := Sprite2D.new()
	view.texture = easel.get_texture()
	view.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	view.centered = false
	view.scale = Vector2.ONE * DOT
	view.position = corner
	add_child(view)
	_patches[cell] = easel
	_views[cell] = view


func _drop(cell: Vector2i) -> void:
	_views[cell].queue_free()
	_patches[cell].queue_free()
	_views.erase(cell)
	_patches.erase(cell)


static func _cells_in(view: Rect2) -> Rect2i:
	var from := Vector2i((view.position / SIDE).floor())
	return Rect2i(from, Vector2i((view.end / SIDE).floor()) - from + Vector2i.ONE)
