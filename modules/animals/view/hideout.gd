class_name Hideout
extends Node2D
## Uno que acecha escondido: casi no se lo ve. Hojas que se mueven y, de a ratos, dos ojos.

const LEAVES: Array[Texture2D] = [
	preload("res://modules/world/view/undergrowth/tall_blades.png"),
	preload("res://modules/world/view/undergrowth/fern_1.png"),
	preload("res://modules/world/view/undergrowth/fern_2.png"),
]
const PLACES: Array[Vector2] = [Vector2(-17, -7), Vector2(16, -6), Vector2(1, -9), Vector2(-24, 2), Vector2(-9, 5), Vector2(9, 6), Vector2(23, 3)]
const EYES := Color("ffb62e")
const PUPIL := Color("2a1500")
const EYE_AT := Vector2(0, -19)
const APART := 3.5        # píxeles del medio a cada ojo
const APPEARS := 3.0      # qué tan rápido lo tapan las hojas
const RUSTLES := 0.13     # cuánto se inclinan cuando se arrastra
const BLINKS_EVERY := 2.7   # segundos
const BLINKS_FOR := 0.16

var is_hidden := false
var is_moving := false
## Hacia dónde mira, en pantalla.
var looks := Vector2.ZERO

var _time := randf() * 10
var _shown := 0.0
var _moves := 0.0
var _leaves: Array[Sprite2D] = []
var _eyes := Node2D.new()


func _ready() -> void:
	for i in PLACES.size():
		var leaf := Sprite2D.new()
		leaf.texture = LEAVES[i % LEAVES.size()]
		leaf.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		leaf.centered = false
		leaf.offset = Vector2(-leaf.texture.get_width() / 2.0, 6 - leaf.texture.get_height())
		leaf.scale = Vector2(-1 if i % 2 == 1 else 1, 1) * StillSprite.SIZE
		leaf.position = PLACES[i]
		leaf.material = StillSprite.ground_material(false)
		_leaves.append(leaf)
		add_child(leaf)
		if i == 2:   # unas atrás y otras adelante
			_eyes.material = CanvasItemMaterial.new()
			(_eyes.material as CanvasItemMaterial).light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
			_eyes.draw.connect(_draw_eyes)
			add_child(_eyes)
	hide()


func _process(delta: float) -> void:
	_time += delta
	_shown = move_toward(_shown, 1.0 if is_hidden else 0.0, APPEARS * delta)
	_moves = lerpf(_moves, 1.0 if is_moving else 0.15, 1 - exp(-6 * delta))
	visible = _shown > 0
	modulate.a = _shown
	for i in _leaves.size():
		_leaves[i].skew = sin(_time * 9 + i * 1.7) * RUSTLES * _moves
	_eyes.visible = is_hidden and fmod(_time, BLINKS_EVERY) > BLINKS_FOR
	_eyes.queue_redraw()


func _draw_eyes() -> void:
	var middle := EYE_AT + Vector2(looks.x * 3, looks.y * 1.5).round()
	for side: float in [-APART, APART]:
		var at := middle + Vector2(side, 0)
		_eyes.draw_rect(Rect2(at + Vector2(-2, -1), Vector2(4, 2)), EYES)
		_eyes.draw_rect(Rect2(at + Vector2(-1, -2), Vector2(2, 4)), EYES)
		_eyes.draw_rect(Rect2(at + Vector2(-0.5, -1.5), Vector2(1, 3)), PUPIL)
