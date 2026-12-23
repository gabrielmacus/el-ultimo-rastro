class_name ShadowLayer
extends CanvasGroup
## Las sombras de todo lo que está parado en el mapa. Van juntas en una sola capa, encima del piso y debajo de las cosas: así
## donde se tocan no se oscurecen de más. Todas caen para el mismo lado, y la hora dice cuánto se estiran.

const COLOR := Color(0.02, 0.08, 0.09)
const DAY := 12 * 60.0       # minutos con sol
const DUSK := 2 * 60.0       # lo que tarda en irse la luz
const DAWN := 45.0           # y lo que tarda en venir: empieza antes de que amanezca
const BY_DAY := 0.52
const BY_NIGHT := 0.14
const LONG := Vector2(1.0, 0.45)    # cuánto se corre y cuánto sube la sombra por cada píxel de alto
const SHORT := Vector2(0.35, 0.28)
const NOTICEABLE := 0.01     # con menos cambio, no se tocan

static var _current: ShadowLayer

var _reach := SHORT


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


## Una sombra nueva. Quien la pide la mueve, y la saca al irse.
func cast() -> CastShadow:
	var shadow := CastShadow.new()
	add_child(shadow)
	shadow.stretch(_reach)
	return shadow


func shine(minutes_since_dawn: float) -> void:
	self_modulate = Color(COLOR, strength_at(minutes_since_dawn))
	var reach := reach_at(minutes_since_dawn)
	if reach.distance_to(_reach) < NOTICEABLE:
		return
	_reach = reach
	for shadow: CastShadow in get_children():
		shadow.stretch(_reach)


## Larga cuando el sol está bajo, corta al mediodía.
static func reach_at(minutes_since_dawn: float) -> Vector2:
	return LONG.lerp(SHORT, sin(clampf(minutes_since_dawn / DAY, 0, 1) * PI))


static func strength_at(minutes_since_dawn: float) -> float:
	var night_left := DayData.MINUTES_PER_DAY - minutes_since_dawn
	var rising := smoothstep(DAWN, -DAWN / 2, night_left) if minutes_since_dawn > DAY + DUSK else smoothstep(-DAWN, DAWN / 2, minutes_since_dawn)
	var setting := smoothstep(DAY + DUSK, DAY, minutes_since_dawn)
	return lerpf(BY_NIGHT, BY_DAY, rising if minutes_since_dawn > DAY + DUSK else minf(rising, setting))
