class_name MapView
extends Node2D
## Dibuja el mapa que arman las reglas: pinta el terreno y pone una escena por cada cosa.

@export var size := 84
## Qué cosas reparte el mapa y con qué escena se ve cada una. Se reparten en este orden.
@export var things: Dictionary[ThingKind, PackedScene] = {}

## Los rincones que puede tener una zona. Vacío = todo abierto.
@export var areas: Array[AreaType] = []
## Cuántos lugares únicos hay, además de los que están siempre.
@export var places := 3

@onready var _ground: TileMapLayer = $Ground
@onready var _painted: PaintedGround = $PaintedGround   # lo que se ve del piso, que sigue fuera del mapa
@onready var _water: WaterView = $Water
@onready var _over_shadows: WaterView = $OverShadows   # el agua otra vez, encima de las sombras: ahí se ven menos
@onready var _things: Node2D = $Things
@onready var _stepped: SteppedFloor = $SteppedFloor


func _ready() -> void:
	EventBus.subscribe(MapGeneratedEvent, _on_generated)
	EventBus.subscribe(LoreLearnedEvent, _on_lore_learned)


func _exit_tree() -> void:
	EventBus.unsubscribe(MapGeneratedEvent, _on_generated)
	EventBus.unsubscribe(LoreLearnedEvent, _on_lore_learned)


func generate(map_seed: int) -> void:
	_stepped.forget()
	WorldModule.generate_map.handle(map_seed, size, things.keys(), areas, places)


## Con qué se pinta el piso: lo que se dibuje con esto encima no se distingue de él.
func ground_material() -> Material:
	return ($PaintedGround as PaintedGround).paint


## Saca las plantas de adorno de donde alguien cavó.
func clear_plants(place: Vector2, reach: float) -> void:
	($Undergrowth as UndergrowthView).clear_around(place, reach)


func _on_lore_learned(event: LoreLearnedEvent) -> void:
	if event.lore == Lore.Kind.TRAIL:
		_stepped.is_read = true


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
	var area := PackedVector2Array([Vector2(from, from), Vector2(to, from), Vector2(to, to), Vector2(from, to)].map(IsoProjection.to_screen))
	var kinds := ImageTexture.create_from_image(terrain)
	for material: ShaderMaterial in [_painted.paint, _water.material, _over_shadows.material]:
		material.set_shader_parameter("terrain", kinds)
	_painted.lay(area)
	_water.flow(event.map)
	_over_shadows.flow(event.map)
	_stepped.kind_of = func(place: Vector2) -> FloorKind.Kind:
		if not event.map.has_cell(Vector2i(IsoProjection.to_world(place).floor())):
			return FloorKind.Kind.HARD   # adentro de una ruina
		return FloorKind.Kind.DIRT if event.map.terrain_at(Vector2i(IsoProjection.to_world(place).floor())) == Terrain.Kind.DIRT else FloorKind.Kind.GRASS
	for thing in event.map.things:
		var view: Node2D = things[thing.kind].instantiate()
		view.position = IsoProjection.to_screen(thing.position)
		var picture := view.get_node_or_null("Shape") as StillSprite
		if picture != null:
			picture.look = thing.look
			picture.can_mirror = thing.kind.can_mirror
			picture.is_mirrored = thing.is_mirrored
			picture.is_on_soil = event.map.terrain_at(Vector2i(thing.position.floor())) == Terrain.Kind.DIRT
		var gatherable := view.get_node_or_null("Gatherable") as GatherableView
		if gatherable != null:
			gatherable.width = thing.reach()
		if thing.kind.raised != null:
			var floor_view := RaisedFloor.new()
			floor_view.ground = thing.kind.raised
			view.add_child(floor_view)
		if not thing.kind.bases.is_empty():
			var obstacle := ObstacleView.new()
			obstacle.outlines = thing.outlines()
			view.add_child(obstacle)
		_things.add_child(view)
		if thing.kind.contact == Contact.Kind.SOFT and picture != null:
			SoftThings.add(self, picture.as_soft(thing.kind.bend))
