class_name RootSignsView
extends Node2D
## Las raíces de la planta que asoman en el piso, por matas.

## De dónde salen todas.
@export var heart: ThingKind
## Alrededor de qué otras cosas hay más.
@export var echoes: Array[ThingKind] = []
## Cómo crecen según de quién es la tierra.
@export var soils: Array[RootSoil] = []


func _ready() -> void:
	EventBus.subscribe(MapGeneratedEvent, _on_map_generated)


func _exit_tree() -> void:
	EventBus.unsubscribe(MapGeneratedEvent, _on_map_generated)


# Recién cuando todos recibieron el mapa se sabe de quién es la tierra
func _on_map_generated(event: MapGeneratedEvent) -> void:
	_spread.call_deferred(event.map)


func _spread(map: MapData) -> void:
	for old in get_children():
		remove_child(old)
		old.queue_free()
	var soil := JourneyModule.spread_roots.soil_of(soils)
	for patch in JourneyModule.spread_roots.handle(map, heart, echoes, soil):
		var view := RootPatchView.new()
		view.patch = patch
		view.soil = soil
		view.position = IsoProjection.to_screen(patch.position)
		add_child(view)
