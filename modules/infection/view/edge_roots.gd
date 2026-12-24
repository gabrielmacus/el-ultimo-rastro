class_name EdgeRoots
extends Control
## Las raíces que le van tapando la vista desde los bordes, cuando la infección ya está avanzada. Provisorias. Se dibujan todas de una vez.

const FROM := 3          # desde qué paso
const FIRST := 1.5       # con cuánto empiezan, para que se noten
const APART := 80.0      # píxeles entre una y otra
const LONG := 58.0       # hasta dónde entran, por cada paso
const PIECES := 7
const BARK := Color("15100b")
const LIVE := Color("4a1a2a")   # la punta
const GROWS := 1.2       # segundos

var _reach := 0.0:       # cuántos pasos se ven
	set(value):
		_reach = value
		queue_redraw()


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)


func show_level(level: int) -> void:
	create_tween().set_trans(Tween.TRANS_SINE).tween_property(self, "_reach", reach_at(level), GROWS)


static func reach_at(level: int) -> float:
	return FIRST + level - FROM if level >= FROM else 0.0


## Se cierran un instante.
func clench() -> void:
	var usual := _reach
	var move := create_tween()
	move.tween_property(self, "_reach", usual + 0.8, 0.12)
	move.tween_property(self, "_reach", usual, 0.55)


func _draw() -> void:
	if _reach <= 0:
		return
	var all := Mosaic.new()
	var random := RandomNumberGenerator.new()
	random.seed = 5   # siempre las mismas
	var round_trip := 2 * (size.x + size.y)
	for i in int(round_trip / APART):
		var along := (i + random.randf_range(0.1, 0.9)) * APART
		_grow(all, along, random)
	all.draw(self)


# Entra desde el borde, torciéndose y afinándose, con una raicita a cada lado
func _grow(all: Mosaic, along: float, random: RandomNumberGenerator) -> void:
	var from := Vector2(along, 0)
	var way := Vector2.DOWN
	if along > 2 * size.x + size.y:
		from = Vector2(0, along - 2 * size.x - size.y)
		way = Vector2.RIGHT
	elif along > size.x + size.y:
		from = Vector2(along - size.x - size.y, size.y)
		way = Vector2.UP
	elif along > size.x:
		from = Vector2(size.x, along - size.x)
		way = Vector2.LEFT
	var piece := LONG * _reach * random.randf_range(0.45, 1.2) / PIECES
	way = way.rotated(random.randf_range(-0.6, 0.6))
	var thick := random.randf_range(13, 24)
	for i in PIECES:
		var part := float(i) / PIECES
		var to := from + way * piece
		all.line(from, to, BARK.lerp(LIVE, part), maxf(thick * (1 - part), 3))
		if i in [2, 4]:
			all.line(from, from + way.rotated(0.9 if i == 2 else -0.9) * piece * 1.6, BARK.lerp(LIVE, part), 4)
		from = to
		way = way.rotated(random.randf_range(-0.45, 0.45))
