class_name RootPatchView
extends Node2D
## Una mata de raíces: varias que se juntan en una punta gruesa, del lado de la raíz madre. La savia corre hacia ahí.

const TEXTURE: Texture2D = preload("res://modules/journey/view/guide_root.png")
const POINTS := 9
const SPREAD := 0.45                # radianes entre una raíz y la de al lado
const LONG := Vector2(1.0, 2.4)     # metros, según la fuerza
const THICK := Vector2(5, 13)       # píxeles, según la fuerza
const WAVE := 0.16                  # metros: cuánto serpentean
const REST := 1.5                   # segundos entre una gota de savia y la siguiente
const STONES := 9
const STONE := Color("b9b3a0")
const SPROUT := Color("8fe05a")

static var _taper: Curve

var patch: RootPatch
var soil: RootSoil

var _strands: Array[PackedVector2Array] = []
var _length: float
var _time := 0.0
var _lights: Node2D


func _ready() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = hash(patch.position)
	_time = random.randf_range(0, 10)
	_length = lerpf(LONG.x, LONG.y, patch.strength) * soil.growth
	var count := 2 + roundi(patch.strength * 3)
	for i in count:
		_strands.append(_strand((i - (count - 1) / 2.0) * SPREAD, random))
	for strand in _strands:
		_line(strand, Color(0.02, 0.08, 0.09, 0.4), null, 1.25, Vector2(2, 3))
	for strand in _strands:
		_line(strand, soil.tint, TEXTURE, 1.0, Vector2.ZERO)
	# Va encima de las raíces
	_lights = Node2D.new()
	_lights.draw.connect(_draw_lights)
	add_child(_lights)


func _process(delta: float) -> void:
	_time += delta
	_lights.queue_redraw()


# De la punta fina a la gruesa, en píxeles
func _strand(angle: float, random: RandomNumberGenerator) -> PackedVector2Array:
	var back := -patch.toward.rotated(angle)
	var long := _length * random.randf_range(0.7, 1.0)
	var phase := random.randf_range(0, TAU)
	var points := PackedVector2Array()
	for i in POINTS:
		var far := 1 - float(i) / (POINTS - 1)
		var meters := patch.toward * _length / 2 + back * long * far
		meters += back.orthogonal() * sin(phase + far * 5) * WAVE * far
		points.append(IsoProjection.to_screen(meters))
	return points


func _line(points: PackedVector2Array, color: Color, texture: Texture2D, wider: float, offset: Vector2) -> void:
	if _taper == null:
		_taper = Curve.new()
		_taper.add_point(Vector2(0, 0.2))
		_taper.add_point(Vector2(1, 1))
	var line := Line2D.new()
	line.points = points
	line.position = offset
	line.width = lerpf(THICK.x, THICK.y, patch.strength) * wider
	line.width_curve = _taper
	line.default_color = color
	line.texture = texture
	line.texture_mode = Line2D.LINE_TEXTURE_TILE
	line.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	line.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	line.joint_mode = Line2D.LINE_JOINT_ROUND
	line.begin_cap_mode = Line2D.LINE_CAP_ROUND
	line.end_cap_mode = Line2D.LINE_CAP_ROUND
	add_child(line)


func _draw_lights() -> void:
	var trip := _length / soil.pace
	for i in _strands.size():
		var along := fmod(_time + i * 0.4, trip + REST) / trip
		if along < 1:
			var place := along * (POINTS - 1)
			var index := floori(place)
			var at := _strands[i][index].lerp(_strands[i][index + 1], place - index)
			var size := lerpf(1.5, 3.0, patch.strength * along)
			_lights.draw_circle(at, size * 2.2, Color(soil.sap, soil.sap.a * 0.25))
			_lights.draw_circle(at, size, soil.sap)
		if soil.has_sprouts:
			var foot := _strands[i][POINTS / 2]
			_lights.draw_line(foot, foot + Vector2(-3, -7), SPROUT, 2)
			_lights.draw_line(foot, foot + Vector2(3, -5), SPROUT, 2)
	if soil.is_fenced:
		for i in STONES:
			var at := IsoProjection.to_screen(Vector2.from_angle(TAU * i / STONES) * (_length / 2 + 0.35))
			_lights.draw_circle(at + Vector2(1, 2), 4, Color(0, 0, 0, 0.35))
			_lights.draw_circle(at, 3.5, STONE)
