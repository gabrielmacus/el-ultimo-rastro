class_name RootSignsView
extends Node2D
## Las raíces de la planta que asoman en el piso: tramos de una misma planta.

## De dónde salen todas.
@export var heart: ThingKind
## Alrededor de qué otras cosas hay más.
@export var echoes: Array[ThingKind] = []
## Cómo crecen según de quién es la tierra.
@export var soils: Array[RootSoil] = []

const MARGIN := 120.0   # píxeles alrededor de lo que se ve: se pinta antes de que haga falta
const DUG := 60.0       # píxeles por metro alrededor de un pozo
const DROP := 32        # puntos de lado de la gota

var _stretches: Array[RootStretchView] = []
var _sap := Node2D.new()   # la de todas, encima
var _drop: ImageTexture


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = 100   # después de la cámara


func _ready() -> void:
	_drop = _round()
	_sap.draw.connect(_draw_sap)
	EventBus.subscribe(MapGeneratedEvent, _on_map_generated)
	EventBus.subscribe(HazardLaidEvent, _on_hazard_laid)


func _exit_tree() -> void:
	EventBus.unsubscribe(MapGeneratedEvent, _on_map_generated)
	EventBus.unsubscribe(HazardLaidEvent, _on_hazard_laid)


# Recién cuando todos recibieron el mapa se sabe de quién es la tierra
func _on_map_generated(event: MapGeneratedEvent) -> void:
	_spread.call_deferred(event.map)


# Quien cavó un pozo ahí sacó también las raíces
func _on_hazard_laid(event: HazardLaidEvent) -> void:
	var hole := Rect2(IsoProjection.to_screen(event.hazard.position), Vector2.ZERO).grow(event.hazard.hole() * DUG)
	for one: RootStretchView in _stretches.duplicate():
		if one.area().intersects(hole):
			_stretches.erase(one)
			one.queue_free()


func _spread(map: MapData) -> void:
	for old in get_children():
		remove_child(old)
		if old != _sap:
			old.queue_free()
	_stretches.clear()
	var soil := JourneyModule.spread_roots.soil_of(soils)
	for stretch in JourneyModule.spread_roots.handle(map, heart, echoes, soil):
		var view := RootStretchView.new()
		view.stretch = stretch
		view.soil = soil
		view.position = IsoProjection.to_screen(stretch.points[0])
		add_child(view)
		_stretches.append(view)
	add_child(_sap)


func _process(_delta: float) -> void:
	if MapCurtain.is_closed:
		return
	var seen := get_canvas_transform().affine_inverse() * get_viewport_rect()
	for stretch in _stretches:
		stretch.come_near(seen.grow(MARGIN).intersects(stretch.area()), seen.grow(MARGIN * 3).intersects(stretch.area()))
	_sap.queue_redraw()


func _draw_sap() -> void:
	for stretch in _stretches:
		if stretch.is_painted():
			stretch.draw_sap(_sap, _drop)


# Un círculo como imagen: así todas las gotas se dibujan juntas
static func _round() -> ImageTexture:
	var image := Image.create_empty(DROP, DROP, false, Image.FORMAT_RGBA8)
	for x in DROP:
		for y in DROP:
			var far := Vector2(x + 0.5, y + 0.5).distance_to(Vector2.ONE * DROP / 2)
			image.set_pixel(x, y, Color(1, 1, 1, clampf(DROP / 2.0 - far, 0, 1)))
	return ImageTexture.create_from_image(image)
