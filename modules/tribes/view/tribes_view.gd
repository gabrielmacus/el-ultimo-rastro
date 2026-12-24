class_name TribesView
extends Node2D
## Pone en pantalla la gente de las tribus.

const REMEDY_AT := Vector2(2.2, 1.6)   # metros desde la aldea: adelante de las chozas

@export var explorer: PlayerView
@export var tribes: Array[TribeType] = []
@export var tribesman_scene: PackedScene
## Dónde vive la tribu dueña de la zona.
@export var home: ThingKind
## Por dónde se pasa a la otra zona: ahí hay siempre alguien cuidando.
@export var way_out: ThingKind

## Cómo es la aldea de cada una.
@export var villages: Dictionary[TribeType, PackedScene] = {}

var _stand: RemedyStand
var _village: Node2D


func _ready() -> void:
	EventBus.subscribe(MapGeneratedEvent, _on_map_generated)
	EventBus.subscribe(TribesmanAppearedEvent, _on_appeared)


func _exit_tree() -> void:
	EventBus.unsubscribe(MapGeneratedEvent, _on_map_generated)
	EventBus.unsubscribe(TribesmanAppearedEvent, _on_appeared)


func _on_map_generated(event: MapGeneratedEvent) -> void:
	TribesModule.settle_tribes.handle(event.map, tribes, home, way_out)
	if is_instance_valid(_stand):
		_stand.queue_free()
	if is_instance_valid(_village):
		_village.queue_free()
	var owner_now := TribesModule.get_host.handle(null)
	for thing in event.map.things:
		if thing.kind != home or owner_now == null:
			continue
		_village = villages[owner_now].instantiate()
		_village.position = IsoProjection.to_screen(thing.position)
		get_parent().add_child(_village)   # como las cosas del mapa: tapa y se la tapa
		if owner_now.has_cure():
			_stand = RemedyStand.new()
			_stand.remedy = owner_now.cure()
			_stand.position = IsoProjection.to_screen(thing.position + REMEDY_AT)
			get_parent().add_child(_stand)


func _on_appeared(event: TribesmanAppearedEvent) -> void:
	var view: TribesmanView = tribesman_scene.instantiate()
	view.tribesman_id = event.id
	view.tribe = event.tribe
	view.is_posted = event.is_posted
	view.explorer_id = explorer.explorer_id
	view.position = IsoProjection.to_screen(event.position)
	add_child(view)
