class_name MapView
extends Node2D
## Dibuja el mapa que arman las reglas: pinta el terreno y pone una escena por cada cosa.

@export var size := 60
## Qué cosas reparte el mapa y con qué escena se ve cada una. Se reparten en este orden.
@export var things: Dictionary[ThingKind, PackedScene] = {}

@onready var _ground: TileMapLayer = $Ground
@onready var _beyond: Polygon2D = $Beyond   # el piso que sigue fuera del mapa: solo se ve
@onready var _things: Node2D = $Things


func _ready() -> void:
	EventBus.subscribe(MapGeneratedEvent, _on_generated)


func _exit_tree() -> void:
	EventBus.unsubscribe(MapGeneratedEvent, _on_generated)


func generate(map_seed: int) -> void:
	WorldModule.generate_map.handle(map_seed, size, things.keys())


func _on_generated(event: MapGeneratedEvent) -> void:
	for old in _things.get_children():
		_things.remove_child(old)
		old.queue_free()
	var terrain := Image.create_empty(event.map.size, event.map.size, false, Image.FORMAT_R8)
	for x in event.map.size:
		for y in event.map.size:
			var cell := Vector2i(x, y)
			_ground.set_cell(cell, 0, Vector2i(event.map.terrain_at(cell), 0))
			terrain.set_pixel(x, y, Color8(event.map.terrain_at(cell), 0, 0))
	var from := float(-UndergrowthView.BEYOND - 6)
	var to := event.map.size - from
	_beyond.polygon = PackedVector2Array([Vector2(from, from), Vector2(to, from), Vector2(to, to), Vector2(from, to)].map(IsoProjection.to_screen))
	(_ground.material as ShaderMaterial).set_shader_parameter("terrain", ImageTexture.create_from_image(terrain))
	for thing in event.map.things:
		var view: Node2D = things[thing.kind].instantiate()
		view.position = IsoProjection.to_screen(thing.position)
		_things.add_child(view)
