class_name OldPaving
extends Node2D
## Pedazos sueltos del empedrado de un lugar antiguo, comidos por el pasto. No marcan un camino: dicen que ahí hubo algo.
## Son de la misma piedra que la plataforma de la ruina.

const STONE: Texture2D = preload("res://modules/world/view/things/moon_ruin.png")
const PAINT: Shader = preload("res://modules/world/view/old_paving.gdshader")
const FROM: Array[Rect2] = [Rect2(48, 186, 200, 112), Rect2(492, 186, 200, 112)]   # de esa imagen, el empedrado de cada rampa
const CLEAR := 0.6   # metros: ningún pedazo cae sobre algo duro ni sobre el agua

static var _paint: ShaderMaterial   # el mismo para todos

## Cuántos pedazos hay, y entre qué distancias del centro, en metros.
@export var pieces := 2
@export var nearest := 0.3
@export var farthest := 1.6
## Hacia dónde están, en metros. Vacío = alrededor.
@export var towards := PackedVector2Array()


func _ready() -> void:
	z_index = -3
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if _paint == null:
		_paint = ShaderMaterial.new()
		_paint.shader = PAINT
	material = _paint


## Dónde va cada pedazo, contado desde acá, en metros. En el mismo lugar, siempre los mismos.
func spots() -> PackedVector2Array:
	var here := IsoProjection.to_world(global_position)
	var random := RandomNumberGenerator.new()
	random.seed = hash(Vector2i(global_position))
	var found := PackedVector2Array()
	for i in pieces:
		for attempt in 8:
			var part := (i + random.randf()) / pieces   # cada vez más lejos, y más separados
			var far := lerpf(nearest, farthest, part * part)
			var way := Vector2.from_angle(random.randf() * TAU) if towards.is_empty() \
				else towards[i % towards.size()].normalized().rotated(random.randf_range(-0.5, 0.5))
			var spot := here + way * far
			if WorldModule.find_way.is_clear(spot - Vector2(CLEAR, 0), spot + Vector2(CLEAR, 0)):
				found.append(way * far)
				break
	return found


func _draw() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = hash(Vector2i(global_position)) + 1
	for spot in spots():
		var from := FROM[random.randi() % FROM.size()]
		var half := from.size * StillSprite.SIZE * random.randf_range(0.8, 1.25) / 2
		var luck := random.randf()
		var side := -1.0 if random.randf() < 0.5 else 1.0
		var points := PackedVector2Array()
		var colors := PackedColorArray()
		var uvs := PackedVector2Array()
		for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
			points.append(IsoProjection.to_screen(spot) + (corner * 2 - Vector2.ONE) * half * Vector2(side, 1))
			colors.append(Color(corner.x, corner.y, luck))
			uvs.append((from.position + corner * from.size) / STONE.get_size())
		draw_polygon(points, colors, uvs, STONE)
