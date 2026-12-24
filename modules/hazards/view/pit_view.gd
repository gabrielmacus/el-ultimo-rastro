class_name PitView
extends Node2D
## Un pozo de caza. Tapado son hojas secas, como tantas otras, pero demasiado juntas y con las puntas de las ramas que las
## sostienen: se nota si uno mira bien. Cuando alguien cae queda abierto, y sigue siendo un pozo.

const SPIKED_COVER: Texture2D = preload("res://modules/ruins/view/pictures/spike_pit_cover.png")
const HOLLOW_COVER: Texture2D = preload("res://modules/ruins/view/pictures/hollow_pit_cover.png")
const BONES: Texture2D = preload("res://modules/ruins/view/pictures/bones_1.png")
const BONES_AT := Vector2(20, 7)   # a un costado: se los ve antes de pisar
const SPIKED: Texture2D = preload("res://modules/ruins/view/pictures/spike_pit.png")
const HOLLOW: Texture2D = preload("res://modules/ruins/view/pictures/hollow_pit.png")
const RIM := 1.13          # el borde de tierra, por fuera del hueco
const FLY: Texture2D = preload("res://modules/ruins/view/pictures/fly.png")   # con las alas arriba, y abajo
const FLAPS := 14.0        # veces por segundo
const FLIES := 4
const MARKS := 6
const BLOWN: Array[Texture2D] = [
	preload("res://modules/ruins/view/pictures/loose_leaf_1.png"), preload("res://modules/ruins/view/pictures/loose_leaf_2.png"),
	preload("res://modules/ruins/view/pictures/loose_leaf_3.png")]
const RUBBLE: Array[Texture2D] = [preload("res://modules/world/view/things/rock_1.png"), preload("res://modules/world/view/things/rock_2.png"), preload("res://modules/world/view/things/rock_3.png")]
# Los pinchos de adelante, en puntos de su dibujo: van por encima del que cayó.
# No puede ser `const`: Godot 4.7.2 guarda mal una lista de listas de puntos, y a veces dibujaba cualquier cosa
static var _front_spikes: Array[PackedVector2Array] = [
	PackedVector2Array([Vector2(88, 71), Vector2(93, 78), Vector2(93, 121), Vector2(84, 121), Vector2(84, 80)]),
	PackedVector2Array([Vector2(129, 98), Vector2(135, 106), Vector2(136, 132), Vector2(127, 132), Vector2(126, 106)]),
	PackedVector2Array([Vector2(200, 83), Vector2(204, 91), Vector2(203, 128), Vector2(194, 128), Vector2(196, 92)]),
]

const MARKED_FROM := 3.4   # metros del borde a las ramitas que lo señalan

var hazard: HazardData
## Si quien juega sabe leer las señas que dejaron alrededor.
var is_read := false:
	set(value):
		is_read = value
		_marks.queue_redraw()

var _front := Node2D.new()
var _marks := Node2D.new()
var _moving := Node2D.new()   # lo que delata qué hay abajo
var _seconds := 0.0
var _was_open := false
var _was_filled := false


func _ready() -> void:
	z_index = -1
	y_sort_enabled = true
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_front.z_index = 1   # a la altura de las personas: el orden lo da el lugar
	_front.position.y = 2
	_front.draw.connect(_draw_front)
	add_child(_front)
	_marks.draw.connect(_draw_marks)
	add_child(_marks)
	_moving.draw.connect(_draw_moving)
	add_child(_moving)


func _process(delta: float) -> void:
	if hazard.is_open != _was_open or hazard.is_filled != _was_filled:
		_was_open = hazard.is_open
		_was_filled = hazard.is_filled
		queue_redraw()
		_front.queue_redraw()
		_marks.queue_redraw()
	_seconds += delta
	_moving.queue_redraw()


# Ya estaban ahí, pero solo las ve quien aprendió: están más lejos que las hojas y se notan antes
func _draw_marks() -> void:
	if not is_read or hazard.is_filled:
		return
	var twigs := Mosaic.new()
	for i in MARKS:
		var away := Vector2.from_angle(TAU * i / MARKS) * (hazard.hole() + MARKED_FROM)
		Twigs.add(twigs, away, -away.normalized())
	twigs.draw(_marks)


func _half() -> Vector2:
	return Vector2(45, 22.6) * hazard.hole()


func _draw() -> void:
	if hazard.is_filled:
		_draw_rubble()
		return
	if hazard.is_open:
		_draw_hole()
		return
	var cover := SPIKED_COVER if hazard.type.sign_shown == HazardSign.Kind.BONES else HOLLOW_COVER
	var size := cover.get_size() * StillSprite.SIZE
	draw_texture_rect(cover, Rect2(-size / 2, size), false)
	if hazard.type.sign_shown == HazardSign.Kind.BONES:
		var bones := BONES.get_size() * StillSprite.SIZE
		draw_texture_rect(BONES, Rect2(BONES_AT - bones / 2, bones), false)


# Moscas sobre los huesos, u hojas que levanta el aire que sale de abajo
func _draw_moving() -> void:
	if hazard.type.sign_shown == HazardSign.Kind.BONES:
		if hazard.is_open:
			return   # los huesos se fueron abajo, y las moscas también
		for i in FLIES:
			var turn := _seconds * (2.3 + 0.7 * i) + i * 2.0
			var at := Vector2(cos(turn) * (10 + 5 * i), -16 + sin(turn * 1.7) * 7)
			var one := Vector2(FLY.get_width() / 2.0, FLY.get_height())
			_moving.draw_texture_rect_region(FLY, Rect2(at, one * StillSprite.SIZE), Rect2(Vector2(one.x * (int(_seconds * FLAPS + i) % 2), 0), one))
	elif hazard.type.sign_shown == HazardSign.Kind.DRAFT and not hazard.is_filled:
		for i in 6:
			var part := fposmod(_seconds * 0.45 + i / 6.0, 1)
			var at := Vector2(sin(part * 9 + i * 2) * 9 + (i - 2.5) * 6, -part * 46)
			var leaf := BLOWN[i % BLOWN.size()]
			_moving.draw_set_transform(at, sin(part * 9 + i) * 0.9, Vector2.ONE * StillSprite.SIZE)
			_moving.draw_texture(leaf, -leaf.get_size() / 2, Color(Color.WHITE, sin(part * PI)))


func _draw_hole() -> void:
	var picture := SPIKED if hazard.type.sign_shown == HazardSign.Kind.BONES else HOLLOW
	var size := _half() * 2 * RIM
	draw_texture_rect(picture, Rect2(-size / 2, size), false)


func _draw_front() -> void:
	if not hazard.is_open or hazard.type.sign_shown != HazardSign.Kind.BONES:
		return
	var size := _half() * 2 * RIM
	for spike in _front_spikes:
		var points := PackedVector2Array()
		var uvs := PackedVector2Array()
		for point in spike:
			uvs.append(point / SPIKED.get_size())
			points.append((uvs[-1] - Vector2.ONE / 2) * size - _front.position)
		_front.draw_colored_polygon(points, Color.WHITE, uvs, SPIKED)


# Se derrumbó lo de abajo: quedó lleno de piedras y hojas
func _draw_rubble() -> void:
	var size := HOLLOW_COVER.get_size() * StillSprite.SIZE
	draw_texture_rect(HOLLOW_COVER, Rect2(-size / 2, size), false)
	for i in 5:
		var rock := RUBBLE[i % RUBBLE.size()]
		var wide := Vector2(26 - i * 2, (26 - i * 2) * rock.get_height() / float(rock.get_width()))
		draw_texture_rect(rock, Rect2(Vector2(-22 + i * 11, -7 + (i * 7) % 12) - wide / 2, wide), false)
