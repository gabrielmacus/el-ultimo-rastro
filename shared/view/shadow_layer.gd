class_name ShadowLayer
extends Node2D
## Las sombras de todo lo que está parado en el mapa. Van juntas en una sola capa, encima del piso y debajo de las cosas: así
## donde se tocan no se oscurecen de más. Se dibujan aparte, en una hoja con menos detalle que la pantalla: un CanvasGroup obliga
## a copiar la pantalla entera, y en un celular eso cuesta mucho. Todas caen para el mismo lado, y la hora dice cuánto se estiran.

const COLOR := Color(0.02, 0.08, 0.09)
const DAY := 12 * 60.0       # minutos con sol
const DUSK := 2 * 60.0       # lo que tarda en irse la luz
const DAWN := 45.0           # y lo que tarda en venir: empieza antes de que amanezca
const BY_DAY := 0.52
const BY_NIGHT := 0.14
const LONG := Vector2(1.0, 0.45)    # cuánto se corre y cuánto sube la sombra por cada píxel de alto
const SHORT := Vector2(0.35, 0.28)
const INSIDE := 0.42         # bajo techo, a cualquier hora
const DETAIL := 0.5          # puntos de la hoja por cada punto de la pantalla
const NOTICEABLE := 0.01     # con menos cambio, no se tocan

static var _current: ShadowLayer

var _reach := SHORT
var _strength := BY_DAY
var _lit_places: Array[LitPlace] = []
var _still := Patches.new()   # las de lo que no se mueve
var _sheet := SubViewport.new()
var _view := Sprite2D.new()


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = 100   # después de la cámara
	_sheet.disable_3d = true
	_sheet.transparent_bg = true
	_sheet.gui_disable_input = true
	_sheet.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_sheet)
	_sheet.add_child(_still)
	_view.texture = _sheet.get_texture()
	_view.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_view.centered = false
	_view.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF   # va con la cámara, cuadro a cuadro
	add_child(_view)


func _enter_tree() -> void:
	_current = self


func _exit_tree() -> void:
	if _current == self:
		_current = null


## La del mapa donde está eso, o nada: lo que se ve en una ventana o en una escena de cerca no hace sombra en el mapa.
static func under(thing: CanvasItem) -> ShadowLayer:
	return _current if _current != null and thing.get_canvas() == _current.get_canvas() else null


## La hora que se está viendo.
static func shine_at(minutes_since_dawn: float) -> void:
	if _current != null:
		_current.shine(minutes_since_dawn)


## Un lugar bajo techo, con sus fuegos.
func light_inside(place: LitPlace) -> void:
	_lit_places.append(place)
	for shadow in all():
		shadow.stretch(reach_for(shadow.position))


func leave_dark(place: LitPlace) -> void:
	_lit_places.erase(place)


## Cuánto se estira la sombra de lo que está ahí: con el sol, o con los fuegos de adentro.
func reach_for(place: Vector2) -> Vector2:
	var inside := _place_at(place)
	return _reach if inside == null else inside.reach_at(IsoProjection.to_world(place))


func _place_at(place: Vector2) -> LitPlace:
	for lit in _lit_places:
		if lit.area.has_point(IsoProjection.to_world(place)):
			return lit
	return null


## Una sombra nueva. Quien la pide la mueve, y la saca al irse.
func cast() -> CastShadow:
	return _add_to(_sheet)


## La de algo que no se mueve de ahí.
func cast_still(place: Vector2) -> CastShadow:
	var shadow := _add_to(_still.at(place))
	shadow.move_to(place)
	shadow.stretch(reach_for(place))
	return shadow


func _add_to(parent: Node) -> CastShadow:
	var shadow := CastShadow.new()
	parent.add_child(shadow)
	shadow.stretch(_reach)
	return shadow


# La hoja mira lo mismo que la pantalla
func _process(_delta: float) -> void:
	_sheet.render_target_update_mode = SubViewport.UPDATE_DISABLED if MapCurtain.is_closed or not is_visible_in_tree() else SubViewport.UPDATE_ALWAYS
	_follow_lamps()
	var screen := get_viewport().get_screen_transform().get_scale() * get_viewport_rect().size
	_sheet.size = Vector2i((screen * DETAIL).ceil()).max(Vector2i(2, 2))
	var shrink := Vector2(_sheet.size) / get_viewport_rect().size
	_sheet.canvas_transform = Transform2D(0, shrink, 0, Vector2.ZERO) * get_canvas_transform()
	_view.global_transform = get_canvas_transform().affine_inverse() * Transform2D(0, Vector2.ONE / shrink, 0, Vector2.ZERO)


# Lo que se mueve adentro cambia de sombra a cada paso, y al salir vuelve a la del sol
func _follow_lamps() -> void:
	var middle := get_canvas_transform().affine_inverse() * (get_viewport_rect().size / 2)
	_view.modulate = Color(COLOR, _strength if _place_at(middle) == null else INSIDE)
	if _lit_places.is_empty():
		return
	for child in _sheet.get_children():
		var shadow := child as CastShadow
		if shadow != null:
			shadow.stretch(reach_for(shadow.position))


func shine(minutes_since_dawn: float) -> void:
	_strength = strength_at(minutes_since_dawn)
	var reach := reach_at(minutes_since_dawn)
	if reach.distance_to(_reach) < NOTICEABLE:
		return
	_reach = reach
	for shadow in all():
		shadow.stretch(reach_for(shadow.position))


func all() -> Array[CastShadow]:
	var found: Array[CastShadow] = []
	found.assign((_sheet.get_children() + _still.all()).filter(func(child: Node) -> bool: return child is CastShadow))
	return found


## Larga cuando el sol está bajo, corta al mediodía.
static func reach_at(minutes_since_dawn: float) -> Vector2:
	return LONG.lerp(SHORT, sin(clampf(minutes_since_dawn / DAY, 0, 1) * PI))


static func strength_at(minutes_since_dawn: float) -> float:
	var night_left := DayData.MINUTES_PER_DAY - minutes_since_dawn
	var rising := smoothstep(DAWN, -DAWN / 2, night_left) if minutes_since_dawn > DAY + DUSK else smoothstep(-DAWN, DAWN / 2, minutes_since_dawn)
	var setting := smoothstep(DAY + DUSK, DAY, minutes_since_dawn)
	return lerpf(BY_NIGHT, BY_DAY, rising if minutes_since_dawn > DAY + DUSK else minf(rising, setting))
