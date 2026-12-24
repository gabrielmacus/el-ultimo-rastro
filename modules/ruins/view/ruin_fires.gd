class_name RuinFires
extends Node2D
## Los fuegos de la entrada de una ruina: los mantienen los Cuidadores. El resplandor se nota desde antes de verla, y de noche
## alumbran. Si la entrada se viene abajo, se apagan.

const EVERY := 0.09      # segundos entre un temblor y otro
const BY_DAY := 0.55     # cuánto se nota el resplandor
const BY_NIGHT := 0.55
const NEAR := 1400.0     # píxeles: más lejos, la luz no llega a la pantalla

const GROUP := &"fires"

var _next := 0.0

@onready var _halo: Sprite2D = $Halo
@onready var _light: PointLight2D = $Light   # su imagen es mucho más grande que lo que alumbra: así no corta los dibujos que van juntos


func _ready() -> void:
	add_to_group(GROUP)


func _process(delta: float) -> void:
	_next -= delta
	if _next > 0:
		return
	_next = EVERY
	var dark := DaylightView.dark
	var trembles := randf_range(0.88, 1.0)
	_halo.modulate.a = lerpf(BY_DAY, BY_NIGHT, dark) * trembles
	var from_view := get_canvas_transform() * global_position - get_viewport_rect().size / 2
	_light.visible = dark > 0 and from_view.length() < NEAR * get_canvas_transform().get_scale().x
	_light.energy = dark * trembles

