class_name WornToolView
extends Sprite2D
## Al volver de la pelea en que un arma quedó sin filo, el explorador la levanta y la mira. El juego se frena un momento, y cualquier
## tecla lo saltea. No dice nada: se ve en la hoja.

const WORN: Shader = preload("res://modules/cards/view/worn_picture.gdshader")
const HAND := Vector2(26, -112)   # en píxeles del dibujo, desde los pies
const GRIP := Vector2(-52, 48)    # del medio de la carta a donde se agarra
const LOOKING := 0.3              # en qué parte del gesto se queda
const SIZE := 0.34
const TURNS := 0.5                # cuánto la gira para mirarla de los dos lados

@export var explorer: PlayerView

var _waiting: CardData
var _playing: Tween

@onready var _shape: PlayerSprite = explorer.get_node("Shape")


func _ready() -> void:
	material = ShaderMaterial.new()
	(material as ShaderMaterial).shader = WORN
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	offset = -GRIP
	z_index = 1
	hide()
	EventBus.subscribe(CardWornOutEvent, _on_worn_out)


func _exit_tree() -> void:
	EventBus.unsubscribe(CardWornOutEvent, _on_worn_out)


# Espera a estar de vuelta en el mapa, y entero. Si mientras tanto la arregló, no hay nada que mirar
func _process(_delta: float) -> void:
	if _waiting == null or _playing != null or get_tree().paused or ActorsModule.get_condition.is_held(explorer.explorer_id):
		return
	var card := _waiting
	_waiting = null
	if card.is_worn_out():
		_look_at(card)


func _input(event: InputEvent) -> void:
	if _playing != null and event.is_pressed() and not event.is_echo():
		get_viewport().set_input_as_handled()
		_playing.custom_step(60)


func _look_at(card: CardData) -> void:
	get_tree().paused = true
	_shape.process_mode = Node.PROCESS_MODE_ALWAYS
	explorer.work(&"reach", Vector2.RIGHT, LOOKING)
	texture = card.type.picture
	global_position = _shape.global_position + HAND * _shape.sheet.size
	rotation = 0
	scale = Vector2.ONE * SIZE
	show()
	_playing = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_playing.tween_interval(0.45)
	_playing.tween_property(self, "rotation", -TURNS, 0.35).set_trans(Tween.TRANS_SINE)
	_playing.tween_interval(0.35)
	_playing.tween_property(self, "rotation", TURNS / 2, 0.3).set_trans(Tween.TRANS_SINE)
	_playing.tween_interval(0.35)
	_playing.tween_callback(_finish)


func _finish() -> void:
	_playing = null
	hide()
	explorer.stop_working()
	_shape.process_mode = Node.PROCESS_MODE_INHERIT
	get_tree().paused = false


func _on_worn_out(event: CardWornOutEvent) -> void:
	if event.explorer_id == explorer.explorer_id:
		_waiting = event.card
