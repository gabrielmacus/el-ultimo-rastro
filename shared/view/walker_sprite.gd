class_name WalkerSprite
extends Node2D
## El dibujo animado de alguien que camina, persona o animal. Se le dice hacia dónde va; los pasos avanzan con los
## metros que se movió de verdad, para que no patine: si choca, se queda quieto. Si su ficha
## (WalkSheet) tiene otra para ir más rápido, cambia sola.

const LUNGE := 14.0   # píxeles
const STILL := 0.2         # metros por segundo: más despacio que esto está quieto
const FASTEST := 3.0       # vueltas por segundo: más rápido, las piernas no se entienden
const SHADOW := Color(0, 0, 0, 0.3)

@export var sheet: WalkSheet
@export var shadow_radius := 0.33   # metros

var speed := 0.0   # a cuánto se movió recién, en metros por segundo; 0 = quieto
var is_fighting := false
## Lo que se tumba al caer: la sombra queda en el piso.
var picture := Sprite2D.new()

var _gait: WalkSheet   # la hoja que se está viendo
var _direction := Vector2(1, 1)
var _row := 0
var _is_mirrored := false
var _turns := 0.0   # vueltas de la animación, en cualquier dirección
var _last_place: Vector2
var _time := 0.0


func _ready() -> void:
	picture.hframes = WalkSheet.STEPS + 1
	picture.centered = false
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(picture)
	_last_place = global_position
	_use(sheet)
	_show_frame()


# Va con la física, que es cuando se mueve quien lo lleva
func _physics_process(delta: float) -> void:
	var meters := IsoProjection.to_world(global_position - _last_place).length()
	_last_place = global_position
	speed = meters / delta if meters / delta > STILL else 0.0
	var gait := sheet.gait_at(speed, _gait)
	if gait != _gait:
		_use(gait)
	_turns = _turns + minf(meters / _gait.stride_of(_row), FASTEST * delta) if speed > 0 else 0.0


func _process(delta: float) -> void:
	_time += delta
	# Al pelear con otro se le va encima y vuelve
	var ahead := IsoProjection.to_screen(_direction).normalized()
	picture.position = ahead * maxf(0, sin(_time * 12)) * LUNGE if is_fighting else Vector2.ZERO
	_show_frame()


func _draw() -> void:
	draw_colored_polygon(IsoProjection.circle_to_screen(shadow_radius), SHADOW)


## Hacia dónde mira, en el plano del mundo.
func face(direction: Vector2) -> void:
	_direction = direction
	_row = sheet.row_toward(direction, _row)
	_is_mirrored = sheet.is_mirrored_toward(direction, _is_mirrored)


## La velocidad que lleva en pantalla, para mirar hacia ahí. Quieto, sigue mirando para el mismo lado.
func walk(velocity: Vector2) -> void:
	if velocity.length() > 1:
		face(IsoProjection.to_world(velocity))


## Queda como está: ni camina ni pelea.
func stop() -> void:
	set_process(false)
	set_physics_process(false)
	picture.position = Vector2.ZERO


# Los pasos siguen por donde iban: todas las hojas arrancan con el mismo pie
func _use(gait: WalkSheet) -> void:
	_gait = gait
	picture.texture = gait.texture
	picture.vframes = gait.rows
	picture.offset = -gait.feet
	picture.scale = Vector2.ONE * gait.size


func _show_frame() -> void:
	picture.scale.x = -_gait.size if _is_mirrored else _gait.size
	picture.frame_coords = Vector2i(sheet.column_at(_turns) if speed > 0 else 0, _row)
