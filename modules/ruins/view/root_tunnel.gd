class_name RootTunnel
extends RootHole
## El túnel del fondo de la ruina, por donde se pasa a otra zona. Lo tapa el derrumbe.

var ruin: RuinData

var _place_id := 0


func _ready() -> void:
	var place := ruin.passage()
	position = IsoProjection.to_screen(place)
	z_index = -1   # es un hueco: se pisa por encima
	_place_id = PlacesModule.add_place.handle(ruin.type.passage, place)
	TargetView.show_as(OfferPlacesHandler.KIND, _place_id, self)
	EventBus.subscribe(RuinCollapsingEvent, _on_collapsing)


func _exit_tree() -> void:
	EventBus.unsubscribe(RuinCollapsingEvent, _on_collapsing)


func _on_collapsing(event: RuinCollapsingEvent) -> void:
	if event.ruin == ruin:
		PlacesModule.remove_place.handle(_place_id)
		hide()

