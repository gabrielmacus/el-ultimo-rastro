class_name DrawnFighter
extends FighterView
## Alguien dibujado, en la escena de pelea. La regla es una sola para todos: el pie que apoya no se mueve. Avanza en el aire, o
## corriendo con su tranco. Las animaciones de siempre siguen poniendo lo que lanza y los colores; el cuerpo sale de las hojas.

const RUN_SPEED := 620.0       # píxeles por segundo
const TOO_FAR := 1.4           # veces lo que saltó en el video
const CLOSE := 0.5             # píxeles: menos que esto no se movió
const SHADOW_BY_DAY := 0.4
const FORWARD := 2             # filas de la hoja de correr: de costado
const BACKWARD := 6
const CIRCLES: Array[int] = [1, 2]   # filas de la hoja de caminar: avanza en diagonal y retrocede de costado, sin dejar de mirarlo
const LEG := 0.5               # vueltas de la animación en cada mitad del arco
const LEG_TIME := 0.7          # segundos
const LURKS := 1.4             # segundos agazapado en cada punta
const HOLDS := 2.0             # segundos quieto cuando le viene un golpe
const STEP := Vector2(0.7071, -0.7071)   # un metro hacia el costado de la pantalla
const UNDERFOOT: Shader = preload("res://shared/view/underfoot.gdshader")
const SILHOUETTE: Shader = preload("res://shared/view/silhouette.gdshader")

## Qué se ve en cada animación. La que falta usa `idle`, y sigue siendo la misma jugada.
@export var clips: Dictionary[StringName, FighterClip] = {}
## Con qué corre, si tiene que acercarse o cambiar de lugar.
@export var runs: WalkSheet
## Con qué camina, si rodea. Se ve del mismo tamaño que corriendo.
@export var walks: WalkSheet
## Cuánto más grande que su cuadro se ve esa hoja acá.
@export var run_size := 1.0
## Del medio del cuerpo a su frente: hasta ahí llega quien lo ataca.
@export var chest := 30.0

var _clip: FighterClip
var _frame := 0
var _frame_left := 0.0
var _place := Vector2.ZERO    # cuánto se alejó de su lugar
var _from := Vector2.ZERO     # de dónde salió este pedazo
var _way := Vector2.ZERO      # cuánto tiene que avanzar
var _run_to := Vector2.ZERO
var _is_running := false
var _is_busy := false
var _is_gone := false         # terminó con algo que no se deshace: caer, irse
var _run_turns := 0.0
var _arc := 0.0               # cuánto lleva del arco: 0 en su lugar, 2 en la otra punta
var _arc_to := 0.0
var _lurks_for := randf() * LURKS
var _last_position: Vector2
var _time := randf() * TAU

@onready var _drawing: Node2D = $Drawing
@onready var _picture: Sprite2D = $Drawing/Picture
@onready var _underfoot: Sprite2D = $Drawing/Underfoot
@onready var _cast: Sprite2D = $Drawing/Cast


func _ready() -> void:
	super()
	_last_position = position
	_shadow.hide()
	_body.hide()
	_underfoot.material = _with(UNDERFOOT)
	(_underfoot.material as ShaderMaterial).set_shader_parameter("slack", 14.0)
	_cast.material = _with(SILHOUETTE)
	_begin(_clip_of(_pose))


func _process(delta: float) -> void:
	_drawing.modulate = _body.modulate
	var moved := (position - _last_position) * Vector2(signf(scale.x), 1)
	_last_position = position
	if _is_running:
		_run(delta)
	elif not _is_busy and moved.length() > CLOSE:
		_show_run(moved)
	elif not _is_busy and not _is_gone and _circle(delta):
		pass
	else:
		_advance(delta)
	_drawing.position = _place
	_time += delta
	# Esperando, respira
	_drawing.scale.y = 1.0 if _is_busy or _is_gone else 1 + sin(_time * WalkerSprite.BREATHS) * WalkerSprite.BREATH


func take_pose(pose: StringName) -> void:
	await settle()
	if _is_gone:
		return
	super(pose)
	_pose = pose
	if _clip != _clip_of(pose):
		_begin(_clip_of(pose))


func act(animation: StringName, color := Color.WHITE) -> void:
	await settle()
	if _is_gone:
		return
	_do(animation)
	_props.modulate = color
	z_index = 1
	var hit := time_to_hit(animation)
	# Los colores y lo que lanza, a tiempo con el golpe dibujado
	var ahead := hit - super.time_to_hit(animation) if _player.has_animation(animation) else 0.0
	if ahead > 0:
		get_tree().create_timer(ahead).timeout.connect(_accompany.bind(animation))
	else:
		_accompany(animation)
	await get_tree().create_timer(hit).timeout


func act_last(color := Color.WHITE) -> void:
	# Cae donde lo agarró el golpe, pero no en el aire
	while _is_running or (_is_busy and _clip.sheet.phases[_frame] == ActionSheet.Phase.AIR):
		await get_tree().process_frame
	if _is_gone:
		return
	_is_gone = true
	_props.modulate = color
	_do(&"fall")
	_start(&"hurt")
	await settle()


func leave(animation: StringName) -> void:
	await settle()
	if _is_gone:
		return
	_is_gone = true
	if clips.has(animation):
		_do(animation)
	else:
		_is_busy = true
		_is_running = true
		_run_to = _place + Vector2(-_forward() * RUN_SPEED * 1.2, 0)
	await settle()


func time_to_hit(animation: StringName) -> float:
	var clip := _clip_of(animation)
	var own := clip.time_to_hit()
	if own < 0:
		return super(animation) if _player.has_animation(animation) else clip.length()
	return own + maxf(_way_to_rival(clip.sheet).length() - clip.sheet.distance * TOO_FAR, 0) / RUN_SPEED


func settle() -> void:
	while _is_busy or (_acting != &"" and _player.current_animation == _acting):
		await get_tree().process_frame
	z_index = 0


func step_time(distance: float) -> float:
	return maxf(distance / RUN_SPEED, super(distance))


func holds_with(animation: StringName) -> bool:
	return _clip_of(animation).stays


func hold_still() -> Vector2:
	_arc_to = _arc
	_lurks_for = HOLDS
	return position + _place * scale


func body_position() -> Vector2:
	return _drawing.global_position


## La sombra cae según la hora, como en el mapa.
func light_from(minutes_since_dawn: float) -> void:
	var reach := ShadowLayer.reach_at(minutes_since_dawn)
	_cast.transform = Transform2D(Vector2.RIGHT, Vector2(-reach.x * _forward() * signf(scale.x), reach.y), Vector2.ZERO)
	_cast.modulate = Color(ShadowLayer.COLOR, SHADOW_BY_DAY * ShadowLayer.strength_at(minutes_since_dawn) / ShadowLayer.BY_DAY)


func show_infection(level: int) -> void:
	super(level)
	if _picture.material != null:
		(_picture.material as ShaderMaterial).set_shader_parameter("level", float(level))


func _accompany(animation: StringName) -> void:
	_start(animation)
	_player.queue(&"idle")


func _do(animation: StringName) -> void:
	_is_busy = true
	_arc_to = _arc
	var clip := _clip_of(animation)
	if clip.sheet.moves():
		_arc = 0   # al terminar vuelve a su lugar
		_arc_to = 0
		# Si está muy lejos para un salto creíble, primero se acerca corriendo
		var way := _way_to_rival(clip.sheet)
		var extra := way.length() - clip.sheet.distance * TOO_FAR
		if extra > 0:
			_is_running = true
			_run_to = way.normalized() * extra
			_clip = clip
			return
	_begin(clip)


func _begin(clip: FighterClip) -> void:
	_clip = clip
	_frame = clip.first
	_frame_left = clip.sheet.seconds_of(_frame)
	_from = _place
	_way = Vector2.ZERO
	if clip.sheet.moves() and _is_busy:
		# El que pega avanza hasta el otro; el que no, vuelve a su lugar
		_way = (_way_to_rival(clip.sheet) if clip.sheet.hit >= 0 else _on_arc()) - _place
	_show(clip.sheet)


func _advance(delta: float) -> void:
	if _picture.texture != _clip.sheet.texture:
		_show(_clip.sheet)   # venía corriendo
	_frame_left -= delta
	while _frame_left <= 0:
		if _frame < _clip.end():
			_frame += 1
		elif _is_busy and _clip.then != null:
			_begin(_clip.then)
			return
		elif _is_busy and not _is_gone:
			_is_busy = false
			_place = _on_arc()
			if not _clip.stays:
				_begin(_clip_of(_pose))
				return
			_frame_left = 0
			break
		elif _clip.loops:
			_frame = _clip.first
		else:
			_is_busy = false
			_frame_left = 0
			break
		_frame_left += _clip.sheet.seconds_of(_frame)
	_place = _from + _way * _clip.sheet.way_done(_frame)
	_show(_clip.sheet)


func _run(delta: float) -> void:
	var before := _place
	_place = _place.move_toward(_run_to, RUN_SPEED * delta)
	_show_run(_place - before)
	if _place != _run_to:
		return
	_is_running = false
	if _is_gone:
		_is_busy = false
		_drawing.hide()
	else:
		_begin(_clip)


## Rodea mientras espera. Falso si está quieto: ahí se ve su pose.
func _circle(delta: float) -> bool:
	if walks == null:
		return false
	_lurks_for -= delta
	if _arc == _arc_to and _lurks_for <= 0:
		_arc_to = 2.0 if _clip.circles and _arc == 0 else 0.0
		_lurks_for = LURKS
	if _arc == _arc_to:
		return false
	_lurks_for = LURKS * randf_range(0.7, 1.3)
	_arc = move_toward(_arc, _arc_to, delta / LEG_TIME)
	_place = _on_arc()
	_from = _place
	_way = Vector2.ZERO
	var row := CIRCLES[0] if _arc < 1 else CIRCLES[1]
	_dye_with(walks.mask)
	var turns := (_arc if _arc < 1 else 2 - _arc) * LEG
	_draw_frame(walks.texture, WalkSheet.STEPS + 1, walks.rows, row * (WalkSheet.STEPS + 1) + walks.column_at(turns), walks.feet, _walk_size())
	return true


## Dónde lo deja el arco: avanza en diagonal hacia el otro y después retrocede derecho, con el largo de sus pasos.
func _on_arc() -> Vector2:
	if walks == null:
		return Vector2.ZERO
	var place := _leg(CIRCLES[0]) * minf(_arc, 1) - _leg(CIRCLES[1]) * maxf(_arc - 1, 0)
	return place * Vector2(_forward(), 1)


func _leg(row: int) -> Vector2:
	return IsoProjection.to_screen(Vector2.from_angle(PI / 4 - row * PI / 4)) * walks.stride_of(row) * LEG / walks.size * _walk_size()


func _walk_size() -> float:
	return run_size * walks.size / runs.size


## Un cuadro de la corrida, según cuánto avanzó de verdad.
func _show_run(moved: Vector2) -> void:
	var stride := IsoProjection.to_screen(STEP * runs.stride_of(FORWARD)).length() / runs.size * run_size
	_run_turns += moved.length() / stride
	var row := FORWARD if moved.x * _forward() >= 0 else BACKWARD
	_dye_with(runs.mask)
	_draw_frame(runs.texture, WalkSheet.STEPS + 1, runs.rows, row * (WalkSheet.STEPS + 1) + runs.column_at(_run_turns), runs.feet, run_size)


func _show(sheet: ActionSheet) -> void:
	_dye_with(sheet.mask)
	_draw_frame(sheet.texture, sheet.columns, sheet.rows, _frame, sheet.foot, 1)


## Los colores van en su escena; qué parte se tiñe lo dice cada hoja.
func _dye_with(mask: Texture2D) -> void:
	if mask != null:
		(_picture.material as ShaderMaterial).set_shader_parameter("mask", mask)


func _draw_frame(texture: Texture2D, columns: int, rows: int, frame: int, foot: Vector2, size: float) -> void:
	for sprite: Sprite2D in [_picture, _underfoot, _cast]:
		if sprite.texture != texture:
			sprite.frame = 0
			sprite.texture = texture
			sprite.hframes = columns
			sprite.vframes = rows
		sprite.frame = frame
		sprite.offset = -foot
	_picture.scale = Vector2.ONE * size
	_underfoot.scale = Vector2.ONE * size
	var row_top := frame / columns * texture.get_height() / float(rows)
	(_underfoot.material as ShaderMaterial).set_shader_parameter("floor_at", row_top + foot.y)


## Cuánto hay hasta donde tiene que caer para llegarle justo con la garra o el arma.
func _way_to_rival(sheet: ActionSheet) -> Vector2:
	if rival == null:
		return Vector2(sheet.distance * _forward(), 0)
	var apart := (rival.hold_still() - position) / scale
	return Vector2(apart.x - _forward() * (sheet.reach + rival.front() / absf(scale.x)), apart.y)


func front() -> float:
	return chest * absf(scale.x)


func _forward() -> float:
	return signf(_drawing.scale.x)


## Lo que se ve en una animación. A quien le ganan de mano se lo ve recibir el golpe, salvo que el otro lo espere: ahí llega.
func _clip_of(animation: StringName) -> FighterClip:
	if animation.ends_with(COUNTERED):
		return _clip_of(StringName(animation.trim_suffix(COUNTERED))) if is_awaited else clips[&"hurt"]
	return clips.get(animation, clips[&"idle"])


func _with(shader: Shader) -> ShaderMaterial:
	var own := ShaderMaterial.new()
	own.shader = shader
	return own
