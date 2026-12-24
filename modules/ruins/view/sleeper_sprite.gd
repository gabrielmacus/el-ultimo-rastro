class_name SleeperSprite
extends WalkerSprite
## Alguien que duerme hasta que algo lo despierta: se levanta de a poco, pose por pose, y camina con su hoja de siempre.

const SLOWER := 0.55   # dormido, respira más lento
const LIGHTS := 1.5    # cuánto tarda en encenderse, por segundo

@export var rest: RestSheet
## Si respira. Una estatua, no.
@export var breathes := true
## Cómo se lo ve dormido.
@export var asleep_tint := Color.WHITE
@export_group("Lo que le brilla")
@export var glow := Color(0.7, 1.0, 0.45)
## Dónde, en píxeles del juego desde donde pisa.
@export var glow_at := Vector2(0, -26)
@export var glow_width := 0.6
## Cuánto le brilla dormido y despierto.
@export var glow_asleep := 0.4
@export var glow_awake := 0.55

## Dormido, pero algo lo inquieta: mueve la cabeza. Lo dice quien lo lleva.
var is_stirring := false

var _holder: AnimalView
var _light: PointLight2D
var _has_slept := false   # lo que lo tiene quieto es que recién despierta, y no un golpe


func _ready() -> void:
	super()
	_holder = get_parent() as AnimalView
	_light = RuinView.glow(glow_at, glow_width, glow, glow_asleep)
	add_child(_light)


func _process(delta: float) -> void:
	if _holder != null and AnimalsModule.get_mood != null:
		_rest(delta)
	super(delta)
	if not breathes:
		picture.scale.y = sheet.size
	elif _is_acting:
		picture.scale.y = sheet.size * (1 + sin(_time * BREATHS * SLOWER) * BREATH)


func _rest(delta: float) -> void:
	var id := _holder.animal_id
	var left := AnimalsModule.get_mood.still_for(id)
	var is_asleep := left == INF
	_light.energy = move_toward(_light.energy, glow_asleep if is_asleep else glow_awake, delta * LIGHTS)
	picture.self_modulate = picture.self_modulate.lerp(asleep_tint if is_asleep else Color.WHITE, minf(1, delta * 3))
	if left <= 0:
		stop_acting()
		return
	var pose := rest.stunned(_bed())
	if is_asleep:
		_has_slept = true
		pose = rest.stirring(_bed()) if is_stirring else rest.asleep(_bed())
	elif _has_slept:
		pose = rest.rising(_bed(), left / AnimalData.GETS_UP)
	act_out(rest.texture, rest.columns, 1, rest.foot, pose, false)


# De qué forma duerme: cada uno, la suya
func _bed() -> int:
	return _holder.animal_id


func stop_acting() -> void:
	_has_slept = false
	super()
