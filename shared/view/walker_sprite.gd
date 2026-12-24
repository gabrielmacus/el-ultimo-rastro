class_name WalkerSprite
extends Node2D
## El dibujo animado de alguien que camina, persona o animal. Se le dice hacia dónde va; los pasos avanzan con los
## metros que se movió de verdad, para que no patine: si choca, se queda quieto. Si su ficha
## (WalkSheet) tiene otra para ir más rápido, cambia sola.

## Se apoyó un pie: una vez por pisada, caminando o corriendo.
signal stepped

const ALL := &"walkers"
const PEEKS := 15.0  # píxeles que asoma la cabeza por encima del medio del pozo: menos que su borde de atrás
const STRUGGLES := 9.0     # qué tan rápido forcejea
const LYING := Color(0.5, 0.47, 0.47)   # abajo hay poca luz
const HOLE: Shader = preload("res://shared/view/hole.gdshader")
const INNER := Vector2(43.2, 21.0)   # píxeles por metro del hueco, sin el borde de tierra
const LAYS_FOR := 0.8      # segundos tendido antes de reaccionar
const RISES := 0.95        # segundos que tarda en trepar, de dos tirones
const HURT := Color(1.8, 0.45, 0.35)
const HURTS := 0.4         # segundos
const LIMP := 5.0        # píxeles que se hunde al pisar con la pierna lastimada
const LEANS := 0.07      # y cuánto se inclina
const LUNGE := 14.0   # píxeles
const LONG := 26.0         # píxeles del medio a las patas, en un cuerpo largo visto de costado
const BODY := 0.6          # qué parte de lo que mide de frente es el cuerpo: lo demás, cola y patas abiertas
const STILL := 0.2         # metros por segundo: más despacio que esto está quieto
const TOO_FAST := 20.0     # metros por segundo: más que esto no caminó, apareció ahí
const FASTEST := 3.0       # vueltas por segundo: más rápido, las piernas no se entienden
const BREATH := 0.015      # cuánto se estira al respirar, quieto
const LIFTED := 3.0        # con más separación que esto está en el aire
const BREATHS := 2.2       # más alto, respira más rápido

const UNDERFOOT: Shader = preload("res://shared/view/underfoot.gdshader")
const SOLE_COVER: Shader = preload("res://shared/view/sole_cover.gdshader")

@export var sheet: WalkSheet

var speed := 0.0   # a cuánto se movió recién, en metros por segundo; 0 = quieto
var is_fighting := false
## Si está metido en un pozo: se lo ve más abajo, y solo por el hueco.
var is_sunk := false
## Si está tendido y no se va a levantar solo.
var is_out := false
## Si renguea.
var is_lame := false
## Lo que se tumba al caer.
var picture := Sprite2D.new()

var _shadow: CastShadow
var _underfoot := Sprite2D.new()   # lo oscuro pegado al pie
var _blades := Sprite2D.new()      # el pasto que le tapa la suela
var _gait: WalkSheet   # la hoja que se está viendo
var _direction := Vector2(1, 1)
var _row := 0
var _is_mirrored := false
var _turns := 0.0   # vueltas de la animación, en cualquier dirección
var _last_place: Vector2
var _is_acting := false   # se ve otra hoja, por ejemplo trabajando
var _lift := 0.0   # cuánto más arriba del piso está, por ejemplo sobre una plataforma
var _depth := 0.0
var _down_for := 0.0    # segundos desde que cayó
var _up_for := 0.0      # y desde que trepa
var _is_dazed := false  # cayó a otro lado: tendido en el piso
var _lies := 0.0        # de 0 a 1: cuánto está tendido
var _hurt := 0.0        # segundos que le queda el destello
var _hole := Vector2.ZERO   # el medio del pozo, en pantalla
var _hole_half := 0.0   # del medio al borde de adelante, en píxeles
var _time := randf() * TAU   # cada uno a su ritmo, para que no parezcan copias


func _ready() -> void:
	add_to_group(ALL)
	picture.hframes = WalkSheet.STEPS + 1
	picture.centered = false
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	picture.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF   # cambia en cada cuadro, no con la física
	_underfoot.show_behind_parent = true
	_add_at_the_feet(_underfoot, UNDERFOOT)
	_add_at_the_feet(_blades, SOLE_COVER)
	add_child(picture)
	_last_place = global_position
	_use(sheet)
	var layer := ShadowLayer.under(self)
	if layer != null:
		_shadow = layer.cast()
		_shadow.move_to(global_position)
	_show_frame()


func _exit_tree() -> void:
	if is_instance_valid(_shadow):
		_shadow.queue_free()


# Va con la física, que es cuando se mueve quien lo lleva
func _physics_process(delta: float) -> void:
	var moved := IsoProjection.to_world(global_position - _last_place)
	var meters := moved.length()
	_last_place = global_position
	_sink(delta)
	_lift = RaisedFloor.height_at(get_tree(), global_position) - _depth
	if is_instance_valid(_shadow):
		_shadow.move_to(global_position + Vector2.UP * _lift)
	speed = meters / delta if meters / delta > STILL else 0.0
	# Si algo lo desvía, mira para donde va de verdad
	if speed > 0 and speed < TOO_FAST:
		face(moved)
	if is_sunk:
		speed = 0.0   # forcejea, no camina
		if sheet.is_long:
			face(Vector2.ONE)   # de costado no entraría
	_tell_hole(global_position.y)
	var gait := sheet.gait_at(speed, _gait)
	if gait != _gait and _is_acting:
		_gait = gait   # la hoja que se ve es la del gesto: esta, cuando termine
	elif gait != _gait:
		_use(gait)
	var before := _turns
	_turns = _turns + minf(meters / _gait.stride_of(_row), FASTEST * delta) if speed > 0 else 0.0
	if speed > 0:
		for i in _gait.footfalls_between(before, _turns):
			stepped.emit()
			SteppedFloor.step(get_tree(), _foot())


func _process(delta: float) -> void:
	_time += delta
	if _is_acting:
		picture.position = Vector2.UP * _lift
		return
	# Al pelear con otro se le va encima y vuelve
	var ahead := IsoProjection.to_screen(_direction).normalized()
	picture.position = ahead * maxf(0, sin(_time * 12)) * LUNGE if is_fighting else Vector2.ZERO
	picture.position.y -= _lift
	# Uno de los dos pasos es corto y cae
	var limp := maxf(0, sin(_turns * TAU)) if is_lame and speed > 0 else 0.0
	picture.position.y += limp * LIMP
	picture.rotation = limp * LEANS * (-1 if _is_mirrored else 1)
	if is_sunk and _down_for > RunHazardsHandler.LANDS + LAYS_FOR:
		var pull := sin(_time * STRUGGLES) * maxf(0, sin(_time * 1.7) + 0.4)
		picture.position.x += pull * 2
		picture.rotation = pull * 0.05
	var breath := sin(_time * BREATHS) * BREATH if speed == 0 and not is_fighting else 0.0
	picture.scale.y = _gait.size * (1 + breath)
	_show_frame()
	_lay_down(delta)


# Cae cada vez más rápido y se frena de golpe. Sale de a tirones
func _sink(delta: float) -> void:
	var deep := maxf(_height() - PEEKS, 0)
	if is_sunk:
		var was := _down_for
		_down_for += delta
		_up_for = 0
		_depth = deep * minf(1, pow(_down_for / RunHazardsHandler.LANDS, 2))
		if was < RunHazardsHandler.LANDS and _down_for >= RunHazardsHandler.LANDS:
			_hurt = HURTS
		return
	_down_for = 0
	if _depth > 0:
		_up_for += delta
		var part := minf(1, _up_for / RISES)
		_depth = deep * (1 - part + sin(part * TAU * 2) / (TAU * 2))


# Tendido: el golpe lo deja así, quieto, y recién después reacciona
func _lay_down(delta: float) -> void:
	var is_lying := is_out or _is_dazed or (is_sunk and _down_for >= RunHazardsHandler.LANDS and _down_for < RunHazardsHandler.LANDS + LAYS_FOR)
	_lies = move_toward(_lies, 1.0 if is_lying else 0.0, delta / (0.07 if is_lying else 0.35))
	_hurt = maxf(0, _hurt - delta)
	picture.modulate = Color.WHITE.lerp(LYING, _lies * (1.0 if _is_clipped() else 0.2)).lerp(HURT, _hurt / HURTS)
	if _lies > 0:
		picture.position = picture.position.lerp(_lying_at(), _lies)
		picture.rotation = lerpf(picture.rotation, _lying_turn(), _lies)


# Los que andan en cuatro patas quedan echados; los demás, acostados
func _lying_turn() -> float:
	return 0.25 if sheet.is_long else -PI / 2


# En un pozo, en el fondo; si no, en el piso donde está. El de cuatro patas, con las patas tapadas por el borde de adelante
func _lying_at() -> Vector2:
	if not _is_clipped():
		return Vector2.UP * _lift + Vector2.DOWN.rotated(_lying_turn()) * _height() * 0.42
	if sheet.is_long:
		return _hole - global_position + Vector2.DOWN * (_hole_half + _height() * 0.15)
	return _hole - global_position + Vector2(0, 7) + Vector2.DOWN.rotated(_lying_turn()) * _height() * 0.42


## Si algo lo tiene atrapado, o renguea.
func feel(id: int) -> void:
	var condition := ActorsModule.get_condition
	is_sunk = condition.is_down(id)
	is_lame = condition.is_lame(id)
	if condition.is_dazed(id) and not _is_dazed:
		_depth = 0   # cayó a otro lado
		_hurt = HURTS
		_lies = 1
	_is_dazed = condition.is_dazed(id)
	if is_sunk:
		stop_acting()
	if is_sunk and not _is_clipped():
		_open_hole(condition.held_at(id), condition.held_wide(id))


## Cae al fondo de un pozo y no se levanta más. En metros.
func lie_in(place: Vector2, wide: float) -> void:
	stop()
	is_sunk = true
	_open_hole(place, wide)
	_tell_hole(-INF)
	if sheet.is_long:
		face(Vector2(1, -1))   # tumbado de costado
	_use(sheet)
	picture.frame_coords = Vector2i(0, _row)
	picture.scale = Vector2(-sheet.size if _is_mirrored else sheet.size, sheet.size) * 0.85
	var tween := create_tween().set_parallel().set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	picture.modulate = HURT
	tween.tween_property(picture, "position", _lying_at(), 0.08)
	tween.tween_property(picture, "rotation", _lying_turn(), 0.08)
	tween.tween_property(picture, "modulate", LYING, HURTS)


func _height() -> float:
	var height := Footing.of(sheet.texture, picture.hframes, sheet.rows).height * sheet.size if sheet.texture != null else 0.0
	return height if height > 0 else 60.0   # sin pantalla no hay imagen


func _is_clipped() -> bool:
	return _hole != Vector2.ZERO


func _open_hole(place: Vector2, wide: float) -> void:
	_hole = IsoProjection.to_screen(place)
	_hole_half = INNER.y * wide
	if picture.material == null:
		picture.material = ShaderMaterial.new()
		(picture.material as ShaderMaterial).shader = HOLE
	(picture.material as ShaderMaterial).set_shader_parameter("hole_at", _hole)
	(picture.material as ShaderMaterial).set_shader_parameter("hole_half", INNER * wide)


# Lo que está más abajo que el piso se ve solo por el hueco. Al terminar de salir, se ve todo
func _tell_hole(ground: float) -> void:
	if not _is_clipped():
		return
	var look := picture.material as ShaderMaterial
	look.set_shader_parameter("ground_at", ground)
	if is_sunk or _depth > 2:
		return
	_hole = Vector2.ZERO
	look.set_shader_parameter("hole_half", Vector2.ZERO)
	if look.shader == HOLE:
		picture.material = null


## Dónde pisa, en pantalla: ahí se decide qué lo tapa.
func feet() -> Vector2:
	return global_position


## Lo mismo, pero lo más cerca de ese lugar: un cuerpo largo pisa adelante y atrás.
func feet_near(place: Vector2) -> Vector2:
	var half := absf(IsoProjection.to_screen(_direction).normalized().x) * LONG if sheet.is_long else 0.0
	return global_position + Vector2(clampf(place.x - global_position.x, -half, half), 0)


## Hacia dónde empuja lo que atraviesa, en pantalla. Quieto, nada.
func push() -> Vector2:
	return IsoProjection.to_screen(_direction).normalized() if speed > 0 else Vector2.ZERO


## Hacia dónde mira, en el plano del mundo.
func face(direction: Vector2) -> void:
	_direction = direction
	_row = sheet.row_toward(direction, _row)
	_is_mirrored = sheet.is_mirrored_toward(direction, _is_mirrored)


## Si se lo ve de cara a la derecha de la pantalla.
func faces_right() -> bool:
	return IsoProjection.to_screen(_direction).x > 0


## Lo que lo sube el piso donde está parado, si es elevado.
func floor_lift() -> Vector2:
	return Vector2.UP * _lift


## La velocidad que lleva en pantalla, para mirar hacia ahí. Quieto, sigue mirando para el mismo lado.
func walk(velocity: Vector2) -> void:
	if velocity.length() > 1:
		face(IsoProjection.to_world(velocity))


## Queda como está: ni camina ni pelea.
func stop() -> void:
	set_process(false)
	set_physics_process(false)
	picture.position = Vector2.UP * _lift
	picture.scale.y = _gait.size
	if is_instance_valid(_shadow):
		_shadow.hide()
	_underfoot.hide()
	_blades.hide()


## Muestra un cuadro de otra hoja en lugar de caminar, hasta `stop_acting`. `foot` es dónde está parado en ese cuadro.
func act_out(texture: Texture2D, columns: int, rows: int, foot: Vector2, frame: int, is_mirrored: bool) -> void:
	_is_acting = true
	picture.texture = texture
	picture.offset = -foot
	picture.scale = Vector2(-sheet.size if is_mirrored else sheet.size, sheet.size)
	for one: Sprite2D in [picture, _underfoot, _blades]:
		one.texture = texture
		one.hframes = columns
		one.vframes = rows
		one.offset = -foot
	picture.frame = frame
	_drop_shadow(foot, is_mirrored, 0)


func stop_acting() -> void:
	if not _is_acting:
		return
	_is_acting = false
	for one: Sprite2D in [picture, _underfoot, _blades]:
		one.frame = 0
		one.hframes = WalkSheet.STEPS + 1
	_use(_gait)
	_show_frame()


# Los pasos siguen por donde iban: todas las hojas arrancan con el mismo pie
func _use(gait: WalkSheet) -> void:
	_gait = gait
	picture.texture = gait.texture
	picture.vframes = gait.rows
	picture.offset = -gait.feet
	picture.scale = Vector2.ONE * gait.size
	for extra: Sprite2D in [_underfoot, _blades]:
		extra.texture = gait.texture
		extra.vframes = gait.rows
		extra.offset = -gait.feet
	# El pasto, menos: si no, le pinta la panza
	(_underfoot.material as ShaderMaterial).set_shader_parameter("slack", 40.0 if gait.is_long else 10.0)
	(_blades.material as ShaderMaterial).set_shader_parameter("slack", 20.0 if gait.is_long else 10.0)


func _show_frame() -> void:
	picture.scale.x = -_gait.size if _is_mirrored else _gait.size
	picture.frame_coords = Vector2i(sheet.column_at(_turns) if speed > 0 else 0, _row)
	_drop_shadow(_gait.feet, _is_mirrored, _gait.slope_of(_row), _across())


func _drop_shadow(foot: Vector2, is_mirrored: bool, slope: float, across := Vector2.ZERO) -> void:
	if _is_clipped() and is_instance_valid(_shadow):
		_shadow.hide()   # adentro no hay sol
		_underfoot.hide()
		_blades.hide()
	elif is_instance_valid(_shadow):
		_shadow.visible = is_visible_in_tree()
		_shadow.follow(picture, is_mirrored, slope, across)
		_darken_underfoot(foot)
	else:
		_underfoot.hide()
		_blades.hide()


# De un costado del cuerpo al otro, sobre el piso: lo que mide visto de frente
func _across() -> Vector2:
	if not sheet.is_long:
		return Vector2.ZERO
	var width := Footing.of(sheet.texture, picture.hframes, sheet.rows).width * sheet.size * BODY
	return IsoProjection.to_screen(Vector2.from_angle(-PI / 4 - _row * PI / 4)) / IsoProjection.to_screen(Vector2.from_angle(-PI / 4)).length() * width


# Solo bajo el pie que pisa: en el aire, nada
func _darken_underfoot(foot: Vector2) -> void:
	var footing := Footing.of(picture.texture, picture.hframes, picture.vframes)
	_underfoot.frame = picture.frame
	_underfoot.visible = footing.gap(picture.frame) < LIFTED
	var row_top := picture.frame_coords.y * picture.texture.get_height() / float(picture.vframes)
	_blades.frame = picture.frame
	_blades.visible = _underfoot.visible and SteppedFloor.kind_at(get_tree(), global_position) == FloorKind.Kind.GRASS
	for extra: Sprite2D in [_underfoot, _blades]:
		(extra.material as ShaderMaterial).set_shader_parameter("floor_at", row_top + footing.point(picture.frame, foot).y)


func _add_at_the_feet(extra: Sprite2D, shader: Shader) -> void:
	extra.hframes = picture.hframes
	extra.centered = false
	extra.material = ShaderMaterial.new()
	(extra.material as ShaderMaterial).shader = shader
	picture.add_child(extra)


# El pie que está apoyado, en pantalla
func _foot() -> Vector2:
	if picture.texture == null:
		return global_position
	var point := Footing.of(picture.texture, picture.hframes, picture.vframes).point(picture.frame, _gait.feet) - _gait.feet
	return global_position + point * _gait.size * Vector2(-1 if _is_mirrored else 1, 1)
