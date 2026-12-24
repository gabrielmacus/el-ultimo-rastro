class_name DrawnFighter
extends FighterView
## Alguien dibujado, en la escena de pelea. La regla es una sola para todos: el pie que apoya no se mueve. Avanza en el aire, o
## corriendo con su tranco. Las animaciones de siempre siguen poniendo lo que lanza y los colores; el cuerpo sale de las hojas.

const SPROUTS_IN := 0.16   # segundos que tarda en salir del piso
const SPROUTS_FOR := 0.7   # y lo que se queda
const SPROUTS_AHEAD := 8.0  # píxeles: delante de los pies, no detrás
const TOO_FAR := 1.4           # veces lo que saltó en el video
const SHADOW_FILLS := 70.0     # píxeles: los huecos más angostos que esto no se ven en la sombra
const SINKS := 20.0            # píxeles que la garra o el arma entra en el otro: así se ve que toca
const CLOSE := 0.5             # píxeles: menos que esto no se movió
const SHADOW_BY_DAY := 0.4
const FORWARD := 2             # fila de la hoja de caminar o correr: de costado, hacia el otro
const ROUND: Array[int] = [2, 1, 0, 7, 6, 5, 4, 3]   # filas de la hoja de caminar: va, gira, vuelve y gira. Siempre hacia donde mira
const LEGS: Array[int] = [2, 6]   # las que camina de largo
const LEG := 0.4               # metros: no lo saca de su círculo
const BEND := 0.06             # metros que avanza en cada dirección al girar
const SLOWLY := 0.7            # metros por segundo
const TURN := 0.07             # segundos en cada dirección al girar en el lugar
const LURKS := 0.8             # segundos agazapado antes de dar la vuelta
const FLINCHES := 7            # cuadros que tarda en reaccionar a un golpe del mapa
const THROWN: Array[NodePath] = [^"Dart", ^"Roots"]   # lo que vuela y lo que atrapa
const AIMED_AT := Vector2(585, -88)   # dónde está parado el otro en las animaciones
const HOLDS := 2.0             # segundos quieto cuando le viene un golpe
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
## A cuánto va de un lado a otro, en píxeles por segundo.
@export var run_speed := 620.0
## Si respira mientras espera. Una estatua, no.
@export var breathes := true
## Cómo se ve lo que lanza o lo que atrapa al otro, según lo que tiene en la mano. Sin dibujo, la forma provisoria.
@export var thrown: Dictionary[StringName, Texture2D] = {}

var _clip: FighterClip
var _frame := 0
var _frame_left := 0.0
var _place := Vector2.ZERO    # cuánto se alejó de su lugar
var _from := Vector2.ZERO     # de dónde salió este pedazo
var _way := Vector2.ZERO      # cuánto tiene que avanzar
var _run_to := Vector2.ZERO
var _is_running := false
var _is_going_back := false   # ya pegó, y vuelve a su lugar mirando hacia donde va
var _is_busy := false
var _is_gone := false         # terminó con algo que no se deshace: caer, irse
var _run_turns := 0.0
var _walked := 0.0            # metros que lleva de la vuelta, si rodea
var _is_circling := false
var _has_circled := false     # una sola vez: después espera agazapado
var _is_walking := false
var _row := FORWARD           # hacia dónde mira mientras rodea
var _turn_left := 0.0
var _step := 1                # al mecerse va y viene
var _lurks_for := LURKS
var _last_position: Vector2
var _time := randf() * TAU
var _is_on_map := false
var _ends_at := -1             # en una pelea del mapa: hasta qué cuadro sigue, y se queda ahí. -1 = lo de siempre
var _stance: StringName       # cómo se quedó: lo que sigue puede tener su versión, como "parry_cover"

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
	(_cast.material as ShaderMaterial).set_shader_parameter("fills", SHADOW_FILLS)
	_begin(_clip_of(_pose))


func _process(delta: float) -> void:
	_drawing.modulate = _body.modulate
	var moved := (position - _last_position) * Vector2(signf(scale.x), 1)
	_last_position = position
	if _is_running:
		_run(delta)
	elif _is_going_back:
		_go_back(delta)
	elif not _is_busy and moved.length() > CLOSE:
		_show_run(moved)
	elif not _is_busy and not _is_gone and _circle(delta):
		pass
	else:
		_advance(delta)
	_drawing.position = _place
	_time += delta
	# Esperando, respira
	_drawing.scale.y = 1.0 if _is_busy or _is_gone or not breathes else 1 + sin(_time * WalkerSprite.BREATHS) * WalkerSprite.BREATH


func take_pose(pose: StringName) -> void:
	await settle()
	if _is_gone:
		return
	super(pose)
	_props.visible = false   # esperando no se usan las formas provisorias
	_pose = pose
	if _clip != _clip_of(pose):
		_has_circled = false
		_lurks_for = LURKS * randf_range(0.5, 1.5)   # no todos a la vez
		_begin(_clip_of(pose))
	if pose == &"idle":
		_stance = &""


func act(animation: StringName, color := Color.WHITE) -> void:
	_is_circling = false
	await settle()
	if _is_gone:
		return
	_do(animation)
	_props.modulate = Color.WHITE if thrown.has(holding) else color
	_props.visible = not _clip_of(animation).is_whole
	_draw_thrown()
	if _clip_of(animation).stays and clips.has(StringName("%s_%s" % [animation, holding])):
		_stance = holding
	elif _clip_of(animation).stays and not clips.has(StringName("%s_%s" % [animation, _stance])):
		_stance = animation
	z_index = 0 if _is_on_map else 1
	var hit := time_to_hit(animation)
	if _clip_of(animation).sprouts != null and is_instance_valid(rival):
		_sprout(_clip_of(animation).sprouts, hit)
	# Los colores y lo que lanza, a tiempo con el golpe dibujado
	var ahead := hit - super.time_to_hit(animation) if _player.has_animation(animation) else 0.0
	if ahead > 0:
		get_tree().create_timer(ahead).timeout.connect(_accompany.bind(animation))
	else:
		_accompany(animation)
	await get_tree().create_timer(hit).timeout


func act_last(color := Color.WHITE) -> void:
	# Cae donde lo agarró el golpe, pero no en el aire
	_is_circling = false
	while _is_running or (_is_busy and _clip.sheet.phases[_frame] == ActionSheet.Phase.AIR):
		await get_tree().process_frame
	if _is_gone:
		return
	_is_gone = true
	_is_going_back = false
	_row = FORWARD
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
		_run_to = _place + Vector2(-_forward() * run_speed * 1.2, 0)
	await settle()


func time_to_hit(animation: StringName) -> float:
	var clip := _clip_of(animation)
	var own := clip.time_to_hit()
	if own < 0:
		return super(animation) if _player.has_animation(animation) else clip.length()
	if not clip.moves():
		return own
	return own + maxf(_way_to_rival(clip.sheet).length() - clip.sheet.distance * TOO_FAR, 0) / run_speed


func settle() -> void:
	while _is_busy or (_row != FORWARD and not _is_circling) or (_acting != &"" and _player.current_animation == _acting):
		await get_tree().process_frame
	z_index = 0


func step_time(distance: float) -> float:
	return maxf(distance / run_speed, super(distance))


func holds_with(animation: StringName) -> bool:
	return _clip_of(animation).stays


func hold_still() -> Vector2:
	_is_circling = false
	_lurks_for = HOLDS
	return global_position + _on_round() * scale


func body_position() -> Vector2:
	return _drawing.global_position


## En el mapa: del tamaño de quien camina, mirando para el mismo lado y con la sombra y la luz de ahí.
func stand_on_map(walker: WalkerSprite, minutes_since_dawn: float) -> void:
	_is_on_map = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	position = walker.floor_lift()
	_last_position = position
	scale = Vector2.ONE * _size_beside(walker)
	if walker.faces_right() != (_forward() > 0):
		scale.x = -scale.x
	light_from(minutes_since_dawn)
	_cast.modulate = Color(ShadowLayer.COLOR, ShadowLayer.strength_at(minutes_since_dawn))
	_cast.z_as_relative = false
	_cast.z_index = -2


# Un cuerpo largo mide de costado lo mismo que en su hoja de caminar. Una persona no se puede medir así: cambia de postura
func _size_beside(walker: WalkerSprite) -> float:
	var walking := Footing.of(walker.sheet.texture, WalkSheet.STEPS + 1, walker.sheet.rows)
	var idle := _clip_of(&"idle").sheet
	var standing := Footing.of(idle.texture, idle.columns, idle.rows)
	if not walker.sheet.is_long or walking.lengths.is_empty() or standing.lengths.is_empty():
		return runs.size / run_size
	return walking.lengths[FORWARD] * walker.sheet.size / standing.lengths[0]


## Si no está haciendo nada: ni atacando ni recibiendo un golpe.
func is_still() -> bool:
	return not _is_busy


## Si se alejó de su lugar como para volver de un salto.
func is_away() -> bool:
	return _place.x * _forward() > runs.size * 100


## Cómo espera de acá en más, sin interrumpir lo que está haciendo.
func set_guard(pose: StringName) -> void:
	_pose = pose
	if not _is_busy:
		_begin(_clip_of(pose))


## Pelea del mapa: ataca ya, esté en lo que esté, y se queda cuerpo a cuerpo. `is_quick` saltea el aviso. `share` es qué parte
## del camino hace: menos de 1 si el otro también viene. Devuelve los segundos hasta el golpe.
func strike(animation: StringName, is_quick: bool, share := 1.0) -> float:
	var clip := _clip_of(animation)
	_interrupt(clip, clip.end())
	if is_quick:
		_frame = maxi(clip.sheet.phases.find(ActionSheet.Phase.PUSH), clip.first)
		_frame_left = clip.sheet.seconds_of(_frame)
	_way.x *= share
	return clip.sheet.seconds_between(_frame, clip.sheet.hit)


func strike_time(animation: StringName, is_quick: bool) -> float:
	var clip := _clip_of(animation)
	var from := maxi(clip.sheet.phases.find(ActionSheet.Phase.PUSH), clip.first) if is_quick else clip.first
	return clip.sheet.seconds_between(from, clip.sheet.hit)


## Recibe el golpe en ese mismo cuadro, y queda listo para contestar.
func flinch() -> void:
	var clip := _clip_of(&"hurt")
	_interrupt(clip, clip.first + FLINCHES)


## Se echa atrás en su lugar, si no está haciendo otra cosa.
func shy_away() -> void:
	if not _is_busy and not _is_gone:
		flinch()


## Salta para atrás esa distancia, en píxeles suyos. Negativa: hasta su lugar.
func spring_back(distance := -1.0) -> void:
	var back := clips[&"leap"].then
	_interrupt(back, back.end())
	_frame = maxi(back.sheet.phases.find(ActionSheet.Phase.PUSH), back.first)
	_frame_left = back.sheet.seconds_of(_frame)
	_way = -_place if distance < 0 else Vector2(-_forward() * distance, 0)


func _interrupt(clip: FighterClip, ends_at: int) -> void:
	_is_busy = true
	_is_running = false
	_is_circling = false
	_begin(clip)
	# Sin volver a pararse derecho: del golpe pasa a estar en guardia
	while clip.moves() and clip.sheet.phases[ends_at] == ActionSheet.Phase.STILL:
		ends_at -= 1
	_ends_at = ends_at


## La sombra cae según la hora, como en el mapa.
func light_from(minutes_since_dawn: float) -> void:
	var reach := ShadowLayer.reach_at(minutes_since_dawn)
	_cast.transform = Transform2D(Vector2.RIGHT, Vector2(-reach.x * _forward() * signf(scale.x), reach.y), Vector2.ZERO)
	_cast.modulate = Color(ShadowLayer.COLOR, SHADOW_BY_DAY * ShadowLayer.strength_at(minutes_since_dawn) / ShadowLayer.BY_DAY)


func show_infection(level: int) -> void:
	super(level)
	if _picture.material != null:
		(_picture.material as ShaderMaterial).set_shader_parameter("level", float(level))


# Las animaciones siguen moviendo las formas de siempre: el dibujo va adentro, en su lugar, y todo cae donde está el otro
func _draw_thrown() -> void:
	var picture: Texture2D = thrown.get(holding)
	_props.position = to_local(rival.hold_still()) - AIMED_AT if picture != null and is_instance_valid(rival) else Vector2.ZERO
	for path in THROWN:
		var spot := _props.get_node_or_null(path) as Node2D
		if spot == null:
			continue
		var drawn := spot.get_node_or_null(^"Drawn") as Sprite2D
		if drawn == null:
			drawn = Sprite2D.new()
			drawn.name = "Drawn"
			drawn.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			spot.add_child(drawn)
		drawn.texture = picture
		for shape: Node2D in spot.get_children():
			shape.visible = (shape == drawn) == (picture != null)
		spot.self_modulate.a = 0.0 if picture != null else 1.0
		if picture != null and path == ^"Roots":   # se apoya en el piso
			drawn.offset.y = -picture.get_height() / 2.0


# Sale del piso, a los pies del otro, y se vuelve a meter
func _sprout(picture: Texture2D, hit: float) -> void:
	var drawn := Sprite2D.new()
	drawn.texture = picture
	drawn.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	drawn.offset.y = -picture.get_height() / 2.0
	drawn.scale.y = 0
	drawn.position = to_local(rival.hold_still()) + Vector2(0, SPROUTS_AHEAD)
	add_child(drawn)
	var grows := drawn.create_tween()
	grows.tween_interval(maxf(hit - SPROUTS_IN, 0))
	grows.tween_property(drawn, "scale:y", 1.0, SPROUTS_IN).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	grows.tween_interval(SPROUTS_FOR)
	grows.tween_property(drawn, "scale:y", 0.0, SPROUTS_IN * 2)
	grows.tween_callback(drawn.queue_free)


func _accompany(animation: StringName) -> void:
	var held := StringName("%s_%s" % [animation, holding])
	_start(held if _player.has_animation(held) else animation)
	_player.queue(&"idle")


func _do(animation: StringName) -> void:
	_is_busy = true
	_is_circling = false
	var clip := _clip_of(animation)
	if clip.moves():
		_walked = 0   # al terminar vuelve a su lugar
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
	_ends_at = -1
	_frame = clip.first
	_frame_left = clip.sheet.seconds_of(_frame)
	_from = _place
	_way = Vector2.ZERO
	if clip.moves() and _is_busy:
		# El que pega avanza hasta el otro; el que no, vuelve a su lugar
		_way = (_way_to_rival(clip.sheet) if clip.sheet.hit >= 0 else _on_round()) - _place
	_step = 1
	if not _is_circling:
		_show(clip.sheet)


func _advance(delta: float) -> void:
	if _picture.texture != _clip.sheet.texture:
		_show(_clip.sheet)   # venía corriendo
	_frame_left -= delta
	while _frame_left <= 0:
		if _clip.sways and not _is_busy:
			if _frame + _step < _clip.first or _frame + _step > _clip.end():
				_step = -_step
			_frame += _step
			_frame_left += _clip.sway_seconds(_frame)
			continue
		elif _ends_at >= 0 and _frame >= _ends_at:
			_is_busy = false
			_begin(_clip_of(_pose))
			return
		elif _frame < _clip.end():
			_frame += 1
			if _is_busy and _frame in _clip.sheet.feints and rival is DrawnFighter:
				(rival as DrawnFighter).shy_away()
		elif _is_busy and _clip.then != null:
			_begin(_clip.then)
			return
		elif _is_busy and not _is_gone and _clip.moves() and _clip.sheet.hit >= 0:
			_is_going_back = true
			return
		elif _is_busy and not _is_gone:
			_is_busy = false
			_place = _on_round()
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
	_place = _from + _way * Vector2(_clip.sheet.way_done(_frame), _clip.sheet.depth_done(_frame))
	_show(_clip.sheet)


func _run(delta: float) -> void:
	var before := _place
	_place = _place.move_toward(_run_to, run_speed * delta)
	_show_run(_place - before)
	if _place != _run_to:
		return
	_is_running = false
	if _is_gone:
		_is_busy = false
		_drawing.hide()
	else:
		_begin(_clip)


# Si lo que hizo no trae su propia vuelta: gira, camina hasta su lugar y vuelve a mirar al otro
func _go_back(delta: float) -> void:
	var way := _on_round() - _place
	if way.length() > CLOSE:
		var row := runs.row_toward(IsoProjection.to_world(way * Vector2(_forward(), 1)), _row)
		if _turns_to(row, delta, runs, run_size):
			return
		_run_turns += run_speed * delta / (_toward(row) * runs.stride_of(row) / runs.size * run_size).length()
		_place = _place.move_toward(_on_round(), run_speed * delta)
		_draw_step(runs, run_size)
	elif not _turns_to(FORWARD, delta, runs, run_size):
		_is_going_back = false
		_is_busy = false
		_place = _on_round()
		_begin(_clip_of(_pose))


## Rodea: va y vuelve caminando una vez, y espera agazapado de cara al otro. Falso si está quieto: ahí se ve su pose.
func _circle(delta: float) -> bool:
	if walks == null:
		return false
	if not _is_circling:
		_is_walking = false
		if _turns_to(FORWARD, delta, walks, _walk_size()):
			return true
		_lurks_for -= delta
		_is_circling = _lurks_for <= 0 and (_walked > 0 or (_clip.circles and not _has_circled))
		return false
	if not _is_walking and _turns_to(_row_at(_walked), delta, walks, _walk_size()):
		return true
	_is_walking = true
	_row = _row_at(_walked)
	_run_turns += SLOWLY * delta / walks.stride_of(_row)
	_walked += SLOWLY * delta
	if _walked >= LEGS.size() * LEG + (ROUND.size() - LEGS.size()) * BEND:
		_walked = 0
		_is_circling = false
		_has_circled = true
	_place = _on_round()
	_from = _place
	_way = Vector2.ZERO
	_draw_step(walks, _walk_size())
	return true


## Gira en el lugar, pasando por las direcciones del medio. Falso si ya mira para ahí.
func _turns_to(row: int, delta: float, sheet: WalkSheet, size: float) -> bool:
	if _row == row:
		return false
	_turn_left -= delta
	if _turn_left <= 0:
		_turn_left = TURN
		_row = posmod(_row + (1 if posmod(row - _row, sheet.rows) <= sheet.rows / 2 else -1), sheet.rows)
	_dye_with(sheet.mask)
	_draw_frame(sheet.texture, WalkSheet.STEPS + 1, sheet.rows, _row * (WalkSheet.STEPS + 1), sheet.feet, size)
	return _row != row


func _row_at(walked: float) -> int:
	for row in ROUND:
		walked -= LEG if row in LEGS else BEND
		if walked < 0:
			return row
	return ROUND[-1]


## Hasta dónde llegó rodeando. Cada tramo tiene uno igual al revés: termina donde empezó.
func _on_round() -> Vector2:
	var place := Vector2.ZERO
	var left := _walked
	for row in ROUND:
		var meters := minf(left, LEG if row in LEGS else BEND)
		place += _toward(row) * meters
		left -= meters
	return place * run_size / runs.size * Vector2(_forward(), 1)


func _walk_size() -> float:
	return run_size * walks.size / runs.size


## Un cuadro de la corrida, según cuánto avanzó de verdad y para dónde.
func _show_run(moved: Vector2) -> void:
	_row = runs.row_toward(IsoProjection.to_world(moved * Vector2(_forward(), 1)), FORWARD)
	_run_turns += moved.length() / (_toward(_row) * runs.stride_of(_row) / runs.size * run_size).length()
	_draw_step(runs, run_size)
	_row = FORWARD


func _draw_step(sheet: WalkSheet, size: float) -> void:
	_dye_with(sheet.mask)
	_draw_frame(sheet.texture, WalkSheet.STEPS + 1, sheet.rows, _row * (WalkSheet.STEPS + 1) + sheet.column_at(_run_turns), sheet.feet, size)


## Un metro hacia donde mira esa fila, en pantalla y sin espejar.
func _toward(row: int) -> Vector2:
	return IsoProjection.to_screen(Vector2.from_angle(PI / 4 - row * PI / 4))


func _show(sheet: ActionSheet) -> void:
	_dye_with(sheet.mask)
	_draw_frame(sheet.texture, sheet.columns, sheet.rows, _frame, sheet.foot, 1)
	if _picture.material != null:
		var skin: ShaderMaterial = _picture.material
		skin.set_shader_parameter("is_blunt", sheet.holds in blunt)
		skin.set_shader_parameter("cell", sheet.texture.get_size() / Vector2(sheet.columns, sheet.rows))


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
	# En el mapa se contestan de cerca: el otro puede no estar en su lugar
	var there_is := rival.body_position() if _is_on_map else rival.hold_still()
	var apart := (there_is - global_position) / scale
	var size := absf(scale.y)
	var front := rival.front_at(sheet.strikes_from * size, sheet.strikes_to * size) / size
	# En el cuadro del golpe tiene que estar tocándolo; si todavía está en el aire, sigue un poco más
	var there := apart.x - _forward() * (sheet.reach + front - SINKS)
	return Vector2(_place.x + (there - _place.x) / sheet.way_done(sheet.hit), apart.y)


## Hasta dónde llega su cuerpo a esas alturas, en píxeles. Si por ahí pasa por arriba, lo más alto que tenga.
func front_at(low: float, high: float) -> float:
	var size := absf(scale.y)
	var front := _clip.sheet.front_at(_frame, low / size, high / size)
	if front == ActionSheet.NOTHING:
		var top := _clip.sheet.height_of(_frame)
		front = _clip.sheet.front_at(_frame, top - ActionSheet.LEVEL * 2, top)
	return front * size


## Si un golpe entre esas alturas le da.
func is_at(low: float, high: float) -> bool:
	var size := absf(scale.y)
	return _clip.sheet.front_at(_frame, low / size, high / size) > ActionSheet.NOTHING


func _forward() -> float:
	return signf(_drawing.scale.x)


## Lo que se ve en una animación. A quien le ganan de mano se lo ve recibir el golpe, salvo que el otro lo espere: ahí llega.
func _clip_of(animation: StringName) -> FighterClip:
	if animation.ends_with(COUNTERED):
		return _clip_of(StringName(animation.trim_suffix(COUNTERED))) if is_awaited else clips[&"hurt"]
	var usual: FighterClip = clips.get(StringName("%s_%s" % [animation, _stance]), clips.get(animation, clips[&"idle"]))
	var clip: FighterClip = clips.get(StringName("%s_%s" % [animation, holding]), usual)
	var size := absf(scale.y)
	if clip.low != null and rival != null and not rival.is_at(clip.sheet.strikes_from * size, clip.sheet.strikes_to * size):
		return clip.low
	return clip


func _with(shader: Shader) -> ShaderMaterial:
	var own := ShaderMaterial.new()
	own.shader = shader
	return own
