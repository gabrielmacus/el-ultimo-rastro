class_name PitView
extends Node2D
## Un pozo de caza. Tapado son hojas secas, como tantas otras, pero demasiado juntas y con las puntas de las ramas que las
## sostienen: se nota si uno mira bien. Cuando alguien cae queda abierto, y cuando sale, se lo rodea.

const SPIKED_COVER: Texture2D = preload("res://modules/ruins/view/pictures/spike_pit_cover.png")
const HOLLOW_COVER: Texture2D = preload("res://modules/ruins/view/pictures/hollow_pit_cover.png")
const BONES: Texture2D = preload("res://modules/ruins/view/pictures/bones_1.png")
const BONES_AT := Vector2(20, 7)   # a un costado: se los ve antes de pisar
const SPIKED: Texture2D = preload("res://modules/ruins/view/pictures/spike_pit.png")
const HOLLOW: Texture2D = preload("res://modules/ruins/view/pictures/hollow_pit.png")
const RIM := 1.13          # el borde de tierra, por fuera del hueco
const WIDE := 1.35         # cuánto más ancho se ve que lo que atrapa: el que pisa el borde también resbala
const LIP := WalkerSprite.SUNK + 6   # píxeles que tapa el piso de adelante: todo lo que se hundió, hasta los pies
const LIP_WIDE := 22.0     # y para cada lado: lo que ocupa una persona. Más ancho, taparía lo que hay adelante
const FLY: Texture2D = preload("res://modules/ruins/view/pictures/fly.png")   # con las alas arriba, y abajo
const FLAPS := 14.0        # veces por segundo
const FLIES := 4
const BLOWN: Array[Texture2D] = [
	preload("res://modules/ruins/view/pictures/loose_leaf_1.png"), preload("res://modules/ruins/view/pictures/loose_leaf_2.png"),
	preload("res://modules/ruins/view/pictures/loose_leaf_3.png")]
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
	elif hazard.type.sign_shown == HazardSign.Kind.DRAFT and (not hazard.is_open or hazard.leads_to != HazardData.NOWHERE):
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
