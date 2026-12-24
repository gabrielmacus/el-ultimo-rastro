class_name PitView
extends Node2D
## Un pozo de caza. Tapado son hojas secas, como tantas otras, pero demasiado juntas y con las puntas de las ramas que las
## sostienen: se nota si uno mira bien. Cuando alguien cae queda abierto, y cuando sale, se lo rodea.

const LEAVES: Texture2D = preload("res://modules/world/view/undergrowth/leaf_litter.png")
const PILES: Array[Vector2] = [Vector2(-7, -5), Vector2(8, -3), Vector2(-3, 4), Vector2(5, 7)]   # píxeles del juego
const STICKS: Array[Vector2] = [Vector2(-27, -8), Vector2(24, 9), Vector2(-12, 14), Vector2(26, -8)]   # de a pares
const BARK := Color("5a4128")
const DARK_BARK := Color("2a1c10")
const EDGE := Color("4d3a24")
const EDGE_LIT := Color("7a5c38")
const WALL := Color("33241a")
const DEPTH := Color("0b0806")
const DOT := 1.0           # el cuadradito
const WIDE := 1.35         # cuánto más ancho se ve que lo que atrapa: el que pisa el borde también resbala
const LIP := WalkerSprite.SUNK + 6   # píxeles que tapa el piso de adelante: todo lo que se hundió, hasta los pies
const LIP_WIDE := 22.0     # y para cada lado: lo que ocupa una persona. Más ancho, taparía lo que hay adelante
const BONE := Color("d9cfb4")
const BONE_DARK := Color("8d8064")
const FLY := Color("14100c")
const FLIES := 4
const BLOWN: Array[Color] = [Color("a8863f"), Color("7f8a3a"), Color("8a5a30")]   # hojas
const SPIKE := Color("9a8358")
const LET_OUT := 0.5       # metros desde el borde hasta quien ya salió

var hazard: HazardData
## El material del piso, para tapar las piernas de quien está adentro.
var ground: Material

var _lip := Polygon2D.new()
var _moving := Node2D.new()   # lo que delata qué hay abajo
var _seconds := 0.0
var _was_open := false
var _is_shut := false


func _ready() -> void:
	z_index = -1
	y_sort_enabled = true
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_lip.material = ground
	_lip.z_index = 1   # a la altura de las personas: el orden lo da el lugar
	_lip.position.y = _half().y
	var arc := PackedVector2Array()
	for i in 17:
		var side := cos(PI * i / 16)
		var x := side * LIP_WIDE
		arc.append(Vector2(x, sqrt(maxf(0, 1 - pow(x / _half().x, 2))) * _half().y - _half().y))
	arc.append(Vector2(-LIP_WIDE, LIP - _half().y))
	arc.append(Vector2(LIP_WIDE, LIP - _half().y))
	_lip.polygon = arc
	_lip.hide()
	add_child(_lip)
	_moving.draw.connect(_draw_moving)
	add_child(_moving)
	EventBus.subscribe(ActorFreedEvent, _on_freed)


func _exit_tree() -> void:
	EventBus.unsubscribe(ActorFreedEvent, _on_freed)


## Alguien quedó adentro.
func open() -> void:
	_lip.show()


func _process(delta: float) -> void:
	if hazard.is_open != _was_open:
		_was_open = hazard.is_open
		queue_redraw()
	_seconds += delta
	_moving.queue_redraw()


# Recién cuando no queda nadie encima se vuelve algo que se rodea: si no, lo dejaría encerrado
func _physics_process(_delta: float) -> void:
	if not hazard.is_open or _is_shut or _lip.visible or hazard.leads_to != HazardData.NOWHERE:
		return
	var reach := hazard.type.radius * WIDE + LET_OUT
	for walker: WalkerSprite in get_tree().get_nodes_in_group(WalkerSprite.ALL):
		if IsoProjection.to_world(walker.global_position).distance_to(hazard.position) < reach:
			return
	_is_shut = true
	var outline := PackedVector2Array()
	for i in 12:
		outline.append(hazard.position + Vector2.from_angle(TAU * i / 12) * hazard.type.radius)
	var obstacle := ObstacleView.new()
	obstacle.outlines = [outline]
	add_child(obstacle)


func _on_freed(event: ActorFreedEvent) -> void:
	if event.actor_id in hazard.struck:
		_lip.hide()


func _half() -> Vector2:
	return Vector2(45, 22.6) * hazard.type.radius * WIDE


func _draw() -> void:
	if hazard.is_open:
		_draw_hole()
		return
	for i in range(0, STICKS.size(), 2):
		_draw_stick(STICKS[i], STICKS[i + 1])
	for i in PILES.size():
		var size := LEAVES.get_size() * StillSprite.SIZE * Vector2(1.0 if i % 2 == 0 else -1.0, 1.0)
		draw_set_transform(PILES[i], 0, Vector2(signf(size.x), 1))
		draw_texture_rect(LEAVES, Rect2(-size.abs() / 2, size.abs()), false)
	draw_set_transform(Vector2.ZERO)
	if hazard.type.sign_shown == HazardSign.Kind.BONES:
		_draw_bone(Vector2(-24, 8), Vector2(-10, 13))
		_draw_bone(Vector2(13, 11), Vector2(24, 5))
		draw_rect(Rect2(-6, -14, 9, 7), BONE_DARK)
		draw_rect(Rect2(-6, -15, 9, 6), BONE)
		draw_rect(Rect2(-4, -12, 2, 2), DEPTH)
		draw_rect(Rect2(0, -12, 2, 2), DEPTH)


func _draw_stick(from: Vector2, to: Vector2) -> void:
	draw_line(from, to, DARK_BARK, 4)
	draw_line(from, to, BARK, 2)


func _draw_bone(from: Vector2, to: Vector2) -> void:
	draw_line(from + Vector2(0, 1), to + Vector2(0, 1), BONE_DARK, 3)
	draw_line(from, to, BONE, 2)
	for end: Vector2 in [from, to] as Array[Vector2]:
		draw_rect(Rect2(end - Vector2(2, 2), Vector2(4, 4)), BONE)


# Moscas sobre los huesos, u hojas que levanta el aire que sale de abajo
func _draw_moving() -> void:
	if hazard.type.sign_shown == HazardSign.Kind.BONES:
		for i in FLIES:
			var turn := _seconds * (2.3 + 0.7 * i) + i * 2.0
			var at := Vector2(cos(turn) * (10 + 5 * i), -16 + sin(turn * 1.7) * 7)
			_moving.draw_rect(Rect2(at.round(), Vector2(3, 2)), FLY)
	elif hazard.type.sign_shown == HazardSign.Kind.DRAFT and (not hazard.is_open or hazard.leads_to != HazardData.NOWHERE):
		for i in 6:
			var part := fposmod(_seconds * 0.45 + i / 6.0, 1)
			var at := Vector2(sin(part * 9 + i * 2) * 9 + (i - 2.5) * 6, -part * 46)
			var color := BLOWN[i % BLOWN.size()]
			color.a = sin(part * PI)
			_moving.draw_rect(Rect2(at.round(), Vector2(5, 3) if sin(part * 20 + i) > 0 else Vector2(3, 4)), color)


# De a cuadraditos, como los demás dibujos: el borde de tierra, la pared de atrás y el fondo
func _draw_hole() -> void:
	var half := _half()
	for y in range(-ceili(half.y) - 4, ceili(half.y) + 5):
		for x in range(-ceili(half.x) - 6, ceili(half.x) + 7):
			var at := Vector2(x, y)
			var rough := 0.05 * sin(at.angle() * 3 + hazard.id) + 0.035 * sin(at.angle() * 9)
			var out := (at / half).length() + rough
			if out > 1.13:
				continue
			var color := DEPTH
			if out > 1.0:
				color = EDGE_LIT if y > 0 and hash(Vector2i(x, y)) % 3 > 0 else EDGE
			elif y < half.y * (0.15 - 0.5 * absf(x) / half.x):
				color = WALL.lerp(DEPTH, clampf((y / half.y + 1) * 0.9, 0, 1))
			draw_rect(Rect2(at * DOT, Vector2.ONE * DOT), color)
	if hazard.type.sign_shown == HazardSign.Kind.BONES:
		for i in 5:
			var foot := Vector2((i - 2) * half.x * 0.32, half.y * (0.35 if i % 2 == 0 else 0.6))
			draw_colored_polygon(PackedVector2Array([foot + Vector2(-3, 0), foot + Vector2(0, -15), foot + Vector2(3, 0)]), SPIKE)
