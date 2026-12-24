class_name GatherableView
extends Node2D
## Hace que la escena donde está se pueda juntar: la da de alta y la saca cuando se agota.

const ALL := &"gatherables"
const SHAKE := 0.035   # cuánto se inclina con cada golpe
const SHAKES := 0.45   # segundos

@export var type: ResourceSourceType

## Metros desde el centro hasta el borde, si no se atraviesa: se junta desde ahí.
var width := 0.0

var _source_id: int


func _ready() -> void:
	add_to_group(ALL)
	_source_id = GatheringModule.add_source.handle(type, IsoProjection.to_world(global_position), width)
	var shape := owner.get_node_or_null("Shape") as Node2D
	TargetView.show_as(OfferSourcesHandler.KIND, _source_id, shape if shape != null else self)
	EventBus.subscribe(SourceDepletedEvent, _on_depleted)


func _exit_tree() -> void:
	EventBus.unsubscribe(SourceDepletedEvent, _on_depleted)


## Un golpe lo sacude: se inclina desde la base y vuelve, cada vez menos.
func shake(source_id: int, side: float) -> void:
	var shape := owner.get_node_or_null("Shape") as Node2D
	if source_id != _source_id or shape == null:
		return
	var sway := func(done: float) -> void: shape.skew = side * SHAKE * sin(done * TAU * 2) * (1 - done)
	shape.create_tween().tween_method(sway, 0.0, 1.0, SHAKES)


func _on_depleted(event: SourceDepletedEvent) -> void:
	if event.source_id == _source_id:
		owner.queue_free()
