@tool
class_name ClosedRoots
extends Node2D
## Las raíces que se cruzan delante de la entrada y la cierran, con un hueco en forma de flor. Se abren cuando se elige algo que
## abre el paso. Están hechas con un pedazo del mismo dibujo, doblado, para que sean las mismas raíces.

const SOURCE: Array[Vector2] = [Vector2(288, 132), Vector2(256, 190), Vector2(241, 260), Vector2(241, 330), Vector2(262, 400), Vector2(300, 455)]
const WIDTH := 38.0   # píxeles de la imagen
const LIT := Color(1.35, 1.35, 1.3)   # están más afuera que las otras
const DOT := 5.0   # el cuadradito
const PIECES := 14
const OPENS_IN := 0.9   # segundos
const NICHE := Vector2(352, 300)
const PETALS := 5
const GLOW := Color("e9f4ff")
const HOLLOW := Color("071009")
# De dónde a dónde va cada una, con su comba, en píxeles de la imagen. No es `const` por lo mismo que en PitView
static var _ways: Array[PackedVector2Array] = [
	PackedVector2Array([Vector2(300, 140), Vector2(300, 260), Vector2(318, 380), Vector2(306, 470)]),
	PackedVector2Array([Vector2(425, 165), Vector2(396, 260), Vector2(410, 380), Vector2(392, 485)]),
	PackedVector2Array([Vector2(262, 215), Vector2(320, 250), Vector2(385, 350), Vector2(452, 420)]),
	PackedVector2Array([Vector2(446, 225), Vector2(390, 270), Vector2(330, 340), Vector2(262, 400)]),
	PackedVector2Array([Vector2(262, 345), Vector2(320, 420), Vector2(385, 440), Vector2(450, 365)]),
	PackedVector2Array([Vector2(340, 150), Vector2(352, 200), Vector2(345, 250), Vector2(352, 292)]),
]

@export var picture: Texture2D
## Cuánto queda por debajo del punto donde se apoya, igual que en su dibujo.
@export var sink := 5.0

var _opened := 0.0


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if not Engine.is_editor_hint():
		EventBus.subscribe(OptionChosenEvent, _on_option_chosen)


func _exit_tree() -> void:
	if not Engine.is_editor_hint():
		EventBus.unsubscribe(OptionChosenEvent, _on_option_chosen)


func _on_option_chosen(event: OptionChosenEvent) -> void:
	if event.outcome == null or not event.outcome.opens_way:
		return
	var open := func(done: float) -> void:
		_opened = done
		queue_redraw()
	create_tween().tween_method(open, 0.0, 1.0, OPENS_IN)


func _draw() -> void:
	var foot := Vector2(picture.get_width() / 2.0, picture.get_height() - sink / StillSprite.SIZE)
	draw_set_transform(-foot * StillSprite.SIZE, 0, Vector2.ONE * StillSprite.SIZE)
	for way in _ways:
		_draw_root(way, WIDTH + 7, Color(0.02, 0.06, 0.04, 0.75 * (1 - _opened)))
		_draw_root(way, WIDTH, LIT)
	if _opened == 0:
		_draw_niche()


# Se retira desde el medio hacia las puntas
func _draw_root(way: PackedVector2Array, width: float, color: Color) -> void:
	for half: Vector2 in [Vector2(0, 0.5 - _opened / 2), Vector2(0.5 + _opened / 2, 1)]:
		if half.y - half.x < 0.02:
			continue
		var points := PackedVector2Array()
		var uvs := PackedVector2Array()
		for side: float in [-0.5, 0.5]:
			var edge := PackedVector2Array()
			var edge_uvs := PackedVector2Array()
			for i in PIECES + 1:
				var part := lerpf(half.x, half.y, float(i) / PIECES)
				edge.append(_point(way, part) + _across(way, part) * side * width)
				edge_uvs.append((_point(PackedVector2Array(SOURCE), part) + _across(PackedVector2Array(SOURCE), part) * side * WIDTH) / picture.get_size())
			if side > 0:
				edge.reverse()
				edge_uvs.reverse()
			points.append_array(edge)
			uvs.append_array(edge_uvs)
		if width > WIDTH:
			draw_colored_polygon(points, color)
		else:
			draw_colored_polygon(points, color, uvs, picture)


func _draw_niche() -> void:
	for x in range(-8, 9):
		for y in range(-8, 9):
			var at := Vector2(x, y) * DOT
			if at.length() > 37:
				continue
			var petal := absf(cos(PETALS * (at.angle() + PI / 2) / 2)) * 17 + 12
			var color := HOLLOW
			if at.length() < petal and at.length() > 7:
				color = HOLLOW.lerp(GLOW, 0.9 - 0.45 * at.length() / petal)
			draw_rect(Rect2(NICHE + at - Vector2.ONE * DOT / 2, Vector2.ONE * DOT), color)


# Una curva suave por todos los puntos
func _point(way: PackedVector2Array, part: float) -> Vector2:
	var at := part * (way.size() - 1)
	var i := mini(int(at), way.size() - 2)
	return way[i].cubic_interpolate(way[i + 1], way[maxi(i - 1, 0)], way[mini(i + 2, way.size() - 1)], at - i)


func _across(way: PackedVector2Array, part: float) -> Vector2:
	return _point(way, maxf(part - 0.02, 0)).direction_to(_point(way, minf(part + 0.02, 1))).orthogonal()
