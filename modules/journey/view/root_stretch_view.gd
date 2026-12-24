class_name RootStretchView
extends Node2D
## Un tramo de raíz: levanta la tierra al salir, corre medio enterrado, se abre en raicitas y se vuelve a meter.
## La savia corre hacia la raíz madre. Lo quieto se pinta una vez, cuando la cámara se acerca, y después es una sola imagen.

const TEXTURE: Texture2D = preload("res://modules/journey/view/guide_root.png")
const SHADER: Shader = preload("res://modules/journey/view/buried_root.gdshader")
const THICK := Vector2(9, 24)       # píxeles, según la fuerza
const FORK_EVERY := 1.3             # metros entre una raicita y la siguiente
const FORK := Vector2(0.7, 1.7)     # metros que miden
const REST := 3.0                   # segundos entre una gota de savia y la siguiente
const EARTH: Array[Color] = [Color("4d3f2a"), Color("3d3324"), Color("5a4a30"), Color("2c2a1e")]
const SHADE := Color(0.02, 0.05, 0.04, 0.34)
const STONES: Array[Texture2D] = [preload("res://modules/world/view/things/rock_1.png"), preload("res://modules/world/view/things/rock_2.png")]
const STONE := Vector2(13, 20)       # píxeles de ancho
const SPROUT := Color("6fb648")
const SKIN := Color(0.5, 0.72, 0.58)   # el verde oscuro de la raíz madre
const DETAIL := 2.7                 # puntos de la imagen por píxel: los que tiene la pantalla de un celular
const DOT := 2.0                    # píxeles de cada terrón

static var _premultiplied: CanvasItemMaterial

var stretch: RootStretch
var soil: RootSoil

var _line: PackedVector2Array   # píxeles, desde su principio
var _forks: Array[PackedVector2Array] = []
var _random := RandomNumberGenerator.new()
var _luck := 0         # para que al volver a pintarse salga igual
var _time := 0.0
var _thick := 0.0
var _area: Rect2       # píxeles, desde su principio
var _easel: SubViewport
var _view: Sprite2D


func _ready() -> void:
	_random.seed = hash(stretch.points[0])
	_time = _random.randf_range(0, 20)
	var first := IsoProjection.to_screen(stretch.points[0])
	for point in stretch.points:
		_line.append(IsoProjection.to_screen(point) - first)
	_thick = lerpf(THICK.x, THICK.y, stretch.strength)
	var meters := stretch.points.size() * SpreadRootsHandler.STEP
	for i in floori(meters / FORK_EVERY):
		_fork(clampf((i + _random.randf_range(0.3, 0.9)) * FORK_EVERY / meters, 0.15, 0.8), 1 if i % 2 == 0 else -1)
	_luck = _random.state
	_area = Rect2(_line[0], Vector2.ZERO)
	for line: PackedVector2Array in [_line] + _forks:
		for point in line:
			_area = _area.expand(point)
	_area = _area.grow(_thick * 1.5 + 8 + STONE.y)


## Dónde está, en píxeles del mapa.
func area() -> Rect2:
	return Rect2(position + _area.position, _area.size)


func is_painted() -> bool:
	return _view != null


## Se pinta al acercarse la cámara, y se olvida cuando ya quedó lejos.
func come_near(is_near: bool, is_kept: bool) -> void:
	if is_near and _view == null:
		_paint()
	elif not is_kept and _view != null:
		_view.queue_free()
		_easel.queue_free()
		_view = null


func _paint() -> void:
	_random.state = _luck
	_easel = SubViewport.new()
	_easel.size = Vector2i((_area.size * DETAIL).ceil())
	_easel.disable_3d = true
	_easel.transparent_bg = true
	_easel.gui_disable_input = true
	_easel.render_target_update_mode = SubViewport.UPDATE_ONCE
	var ground := Node2D.new()
	ground.draw.connect(_draw_ground.bind(ground, _thick))
	_easel.add_child(ground)
	for fork in _forks:
		_add_line(fork, _thick * 0.6, true)
	_add_line(_line, _thick, stretch.is_born)
	if soil.is_fenced and not stretch.is_born:
		_fence(_thick)
	if soil.has_sprouts:
		var marks := Node2D.new()
		marks.draw.connect(_draw_marks.bind(marks, _thick))
		_easel.add_child(marks)
	add_child(_easel)
	_easel.canvas_transform = Transform2D(0, Vector2.ONE * DETAIL, 0, -_area.position * DETAIL)
	_view = Sprite2D.new()
	_view.texture = _easel.get_texture()
	_view.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_view.centered = false
	_view.scale = Vector2.ONE / DETAIL
	_view.position = _area.position
	_view.material = _soaked()
	add_child(_view)


# Lo pintado sobre transparente ya trae el color multiplicado por lo que tapa
static func _soaked() -> CanvasItemMaterial:
	if _premultiplied == null:
		_premultiplied = CanvasItemMaterial.new()
		_premultiplied.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	return _premultiplied


func _process(delta: float) -> void:
	_time += delta


# Sale para el lado contrario a la raíz madre, como se abre cualquier raíz
func _fork(part: float, side: int) -> void:
	var index := roundi(part * (stretch.points.size() - 1))
	var from := stretch.points[index]
	var back := stretch.points[mini(index + 1, stretch.points.size() - 1)].direction_to(stretch.points[maxi(index - 1, 0)])
	var way := back.rotated(side * _random.randf_range(0.45, 0.85))
	var long := lerpf(FORK.x, FORK.y, stretch.strength) * _random.randf_range(0.7, 1.2)
	var bend := side * _random.randf_range(-0.25, 0.4)
	var points := PackedVector2Array()
	for i in 7:
		var far := i / 6.0
		points.append(IsoProjection.to_screen(from + way.rotated(bend * far) * long * far) - IsoProjection.to_screen(stretch.points[0]))
	points.reverse()
	_forks.append(points)


func _add_line(points: PackedVector2Array, thick: float, is_joined: bool) -> void:
	var line := Line2D.new()
	var look := ShaderMaterial.new()
	look.shader = SHADER
	look.set_shader_parameter("seed", _random.randf_range(0, 50))
	look.set_shader_parameter("wide", thick)
	look.set_shader_parameter("joined", is_joined)
	look.set_shader_parameter("long", _length_of(points))
	line.material = look
	line.points = points
	line.width = thick
	line.default_color = soil.tint * SKIN
	line.texture = TEXTURE
	line.texture_mode = Line2D.LINE_TEXTURE_STRETCH
	line.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	line.joint_mode = Line2D.LINE_JOINT_ROUND
	_easel.add_child(line)


# La tierra levantada: mucha donde sale y donde se mete, y un poco a los costados
func _draw_ground(on: Node2D, thick: float) -> void:
	for line: PackedVector2Array in [_line] + _forks:
		var wide := thick if line == _line else thick * 0.5
		for i in line.size():
			var edge := minf(i, line.size() - 1 - i) / maxf(1, line.size() / 2.0)
			on.draw_circle(line[i] + Vector2(0, 1), wide * lerpf(0.35, 0.62, edge), Color(SHADE, SHADE.a * 0.5))
	for i in _line.size():
		_earth(on, _line[i], Vector2(thick * 0.75, thick * 0.45), 7)
	for tip: Vector2 in ([_line[0]] if stretch.is_born else [_line[0], _line[-1]]):
		_earth(on, tip, Vector2(thick * 1.25, thick * 0.65), 80)


func _earth(on: Node2D, at: Vector2, size: Vector2, count: int) -> void:
	for i in count:
		var place := at + Vector2.from_angle(_random.randf() * TAU) * _random.randf() * size
		on.draw_rect(Rect2((place / DOT).floor() * DOT, Vector2(DOT * _random.randi_range(1, 2), DOT)), EARTH[_random.randi() % EARTH.size()])


## `drop` es un círculo blanco.
func draw_sap(on: Node2D, drop: Texture2D) -> void:
	var trip := _line.size() * SpreadRootsHandler.STEP / soil.pace
	var along := fmod(_time, trip + REST) / trip
	if along >= 1:
		return
	# Se enciende al salir de la tierra y se apaga al meterse
	var glow := sin(along * PI)
	for tail in 4:
		var place := clampf(along - tail * 0.05, 0, 0.999) * (_line.size() - 1)
		var at := _line[floori(place)].lerp(_line[floori(place) + 1], fmod(place, 1.0))
		var wide := Vector2.ONE * _thick * (0.14 - tail * 0.02) * 2
		on.draw_texture_rect(drop, Rect2(position + at - wide / 2, wide), false, Color(soil.sap, soil.sap.a * glow * (0.55 - tail * 0.12)))


# Piedras arrimadas alrededor, donde sale y donde se mete: alguien las puso
func _fence(thick: float) -> void:
	for tip: Vector2 in [_line[0], _line[-1]]:
		var out := (tip - _line[_line.size() / 2]).angle()
		for i in 5:
			var picture := STONES[_random.randi() % STONES.size()]
			var view := Sprite2D.new()
			view.texture = picture
			view.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			view.scale = Vector2.ONE * _random.randf_range(STONE.x, STONE.y) / picture.get_width()
			var way := Vector2.from_angle(out + (i - 2) * 0.62 + _random.randf_range(-0.12, 0.12))
			view.position = tip + way * Vector2(thick * 1.5 + 8, thick * 0.8 + 6)
			view.material = StillSprite.ground_material(false)
			_easel.add_child(view)


func _draw_marks(on: Node2D, thick: float) -> void:
	for i in range(1, _line.size() - 1, 2):
		var side := _line[i - 1].direction_to(_line[i + 1]).orthogonal()
		if soil.has_sprouts and i % 4 == 1:
			var foot := _line[i].round()
			on.draw_rect(Rect2(foot + Vector2(0, -6), Vector2(2, 6)), SPROUT.darkened(0.3))
			on.draw_rect(Rect2(foot + Vector2(-4, -8), Vector2(4, 3)), SPROUT)
			on.draw_rect(Rect2(foot + Vector2(2, -9), Vector2(4, 3)), SPROUT.lightened(0.1))


func _length_of(points: PackedVector2Array) -> float:
	var long := 0.0
	for i in range(1, points.size()):
		long += points[i - 1].distance_to(points[i])
	return long
