class_name RuinTrack
extends Node2D
## El rastro que muestran los varkai: ramitas quebradas en el piso, que apuntan hacia la ruina. Provisorio.

const EVERY := 2.4        # metros
const LONG := 0.55        # metros
const BARK := Color("e0c48a")

var _signs := PackedVector2Array()   # metros: dónde está cada una, y hacia dónde apunta


func _ready() -> void:
	EventBus.subscribe(MapGeneratedEvent, _on_map_generated)
	EventBus.subscribe(RuinRevealedEvent, _on_revealed)


func _exit_tree() -> void:
	EventBus.unsubscribe(MapGeneratedEvent, _on_map_generated)
	EventBus.unsubscribe(RuinRevealedEvent, _on_revealed)


func _draw() -> void:
	for i in range(0, _signs.size(), 2):
		var tip := _signs[i] + _signs[i + 1] * LONG
		for side: float in [-2.5, 2.5]:
			draw_line(IsoProjection.to_screen(tip), IsoProjection.to_screen(tip + _signs[i + 1].rotated(side) * LONG), BARK, 3)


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
