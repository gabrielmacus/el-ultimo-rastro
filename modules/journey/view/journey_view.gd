class_name JourneyView
extends CanvasLayer
## El paso de una zona a otra: la planta muestra un recuerdo, y al terminar ya se está en otro lado.

## Está todo tapado: es el momento de cambiar el mapa.
signal crossing

const FADE := 0.6

## Uno por cada paso, en este orden. Después se repite el último.
@export var memories: Array[MemoryType] = []

@onready var _veil: Control = $Veil
@onready var _memory: Control = $Veil/Memory
@onready var _picture: TextureRect = $Veil/Memory/Picture
@onready var _text: Label = $Veil/Memory/Text
@onready var _continue: Button = $Veil/Memory/Continue
@onready var _title: Label = $Veil/Title


func _ready() -> void:
	_veil.hide()
	EventBus.subscribe(ZoneReachedEvent, _on_zone_reached)


func _exit_tree() -> void:
	EventBus.unsubscribe(ZoneReachedEvent, _on_zone_reached)


func _on_zone_reached(event: ZoneReachedEvent) -> void:
	get_tree().paused = true
	var memory := memories[mini(event.zone - 2, memories.size() - 1)]
	_picture.texture = load(memory.picture)
	_text.text = memory.text
	_title.hide()
	_continue.disabled = false
	_memory.modulate.a = 0
	_memory.show()
	_veil.modulate.a = 0
	_veil.show()
	await _fade(_veil, 1)
	await _fade(_memory, 1)
	await _continue.pressed
	_continue.disabled = true
	await _fade(_memory, 0)
	_memory.hide()
	_picture.texture = null
	crossing.emit()
	_title.text = "Zona %d\nTierra de %s" % [event.zone, _owners()]
	_title.show()
	await get_tree().create_timer(1.0).timeout
	await _fade(_veil, 0)
	_veil.hide()
	get_tree().paused = false


func _owners() -> String:
	var tribe := TribesModule.get_host.handle(null)
	return "nadie" if tribe == null else tribe.display_name.replace("Los ", "los ")


func _fade(part: Control, alpha: float) -> void:
	var tween := create_tween()
	tween.tween_property(part, "modulate:a", alpha, FADE)
	await tween.finished
