class_name SignStone
extends Node2D
## Una piedra parada con un signo de las tribus tallado. Puede tener al lado el dibujo de lo que nombra, o una palanca.

const LEVER_SIZE := 0.5      # más grande que lo demás: el signo se tiene que poder leer
const WIDE_SIZE := 0.42
const LEVER_HALF := 20.0     # píxeles: la mitad de lo que ocupa en el piso
const WIDE_HALF := 27.0
const LEVER_FACE := Rect2(25, 16, 33, 84)    # la parte lisa, en la imagen
const WIDE_FACE := Rect2(28, 16, 104, 82)
const CARVED := Color("2a2119")
const EDGE := Color("d8c7a4")      # la luz en el borde del tallado
const LIT := Color(1.0, 0.82, 0.55)   # la luz que la deja leer

var word: WordType
var shows_picture := false
var has_lever := false
var _shadow: CastShadow
var is_down := false:
	set(value):
		is_down = value
		queue_redraw()


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(RuinView.glow(Vector2.UP * 26, 0.6, LIT, 0.6))
	add_child(StandingBase.shade_under(_stone(), _size()))
	var layer := ShadowLayer.under(self)
	if layer == null:
		return
	_shadow = layer.cast_still(global_position)
	_shadow.show_picture(_stone(), StandingBase.of(_stone()).foot, _size(), false)
	visibility_changed.connect(func() -> void: _shadow.visible = is_visible_in_tree())


func _exit_tree() -> void:
	if is_instance_valid(_shadow):
		_shadow.queue_free()


func _stone() -> Texture2D:
	return StoneWork.picture("sign_stone_wide" if not has_lever else "sign_lever_down" if is_down else "sign_lever_up")


func _size() -> float:
	return LEVER_SIZE if has_lever else WIDE_SIZE


func _draw() -> void:
	var stone := _stone()
	var scaled := _size()
	var size := stone.get_size() * scaled
	var corner := -StandingBase.of(stone).foot * scaled
	draw_texture_rect(stone, Rect2(corner, size), false)
	var area := LEVER_FACE if has_lever else WIDE_FACE
	var face := Rect2(corner + area.position * scaled, area.size * scaled)
	var glyph := face.size.x if has_lever else face.size.x / 2 - 3
	var from := face.position + Vector2(0, (face.size.y - glyph) / 2)
	for shade: Array in [[EDGE, 1.2], [CARVED, 0.0]]:
		for stroke in word.strokes:
			var line := PackedVector2Array()
			for point in stroke:
				line.append(from + point * glyph + Vector2.ONE * (shade[1] as float))
			draw_polyline(line, shade[0] as Color, 2.6)
	if shows_picture:
		draw_texture_rect(word.meaning.picture, Rect2(from + Vector2(glyph + 6, 0), Vector2.ONE * glyph), false)
