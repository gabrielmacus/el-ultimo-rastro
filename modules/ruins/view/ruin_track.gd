class_name RuinTrack
extends Node2D
## El rastro que muestran los varkai: ramitas quebradas en el piso, que apuntan hacia la ruina. Provisorio.

const EVERY := 2.4        # metros

var _signs := PackedVector2Array()   # metros: dónde está cada una, y hacia dónde apunta


func _ready() -> void:
	EventBus.subscribe(MapGeneratedEvent, _on_map_generated)
	EventBus.subscribe(RuinRevealedEvent, _on_revealed)


func _exit_tree() -> void:
	EventBus.unsubscribe(MapGeneratedEvent, _on_map_generated)
	EventBus.unsubscribe(RuinRevealedEvent, _on_revealed)


func _draw() -> void:
	var twigs := Mosaic.new()
	for i in range(0, _signs.size(), 2):
		Twigs.add(twigs, _signs[i], _signs[i + 1])
	twigs.draw(self)


func _on_map_generated(_event: MapGeneratedEvent) -> void:
	_signs.clear()
	queue_redraw()


func _on_revealed(event: RuinRevealedEvent) -> void:
	_signs.clear()
	var last := ActorsModule.get_position.handle(event.explorer_id)
	for point in WorldModule.trace_way.handle(last, event.ruin.door):
		var toward := last.direction_to(point)
		for i in floori(last.distance_to(point) / EVERY):
			last += toward * EVERY
			_signs.append_array([last, toward])
	queue_redraw()
