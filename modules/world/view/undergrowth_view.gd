class_name UndergrowthView
extends Node2D
## El sotobosque: plantas de adorno repartidas por el mapa. El mismo mapa tiene siempre las mismas.

const BY_A_TREE := 1.8     # metros
const CLEAR := 0.9         # metros libres alrededor de lo que se junta, para que se lo distinga
const SINK := 3.0          # píxeles que se hunde en el piso

@export var plants: Array[WildPlant] = []
@export var tree: ThingKind

@onready var _flat: Node2D = $Flat


func _ready() -> void:
	EventBus.subscribe(MapGeneratedEvent, _on_generated)


func _exit_tree() -> void:
	EventBus.unsubscribe(MapGeneratedEvent, _on_generated)


func _on_generated(event: MapGeneratedEvent) -> void:
	for old in get_children() + _flat.get_children():
		if old != _flat:
			old.queue_free()
	var random := RandomNumberGenerator.new()
	random.seed = hash([event.map.start, event.map.things.size()])
	var by_trees := _cells_near(event.map, func(thing: ThingPlacement) -> float: return BY_A_TREE if thing.kind == tree else 0.0)
	var cleared := _cells_near(event.map, func(thing: ThingPlacement) -> float: return 0.0 if thing.kind == tree else maxf(CLEAR, thing.kind.clearing * 0.6))
	for x in event.map.size:
		for y in event.map.size:
			var cell := Vector2i(x, y)
			if cleared.has(cell):
				continue
			for plant in plants:
				var chance: float = plant.chances.get(event.map.terrain_at(cell), 0.0)
				if random.randf() < chance * (plant.by_a_tree if by_trees.has(cell) else 1.0):
					_grow(plant, Vector2(cell) + Vector2(random.randf(), random.randf()), random.randf() < 0.5)


# Las celdas que quedan a menos de esa distancia de cada cosa
func _cells_near(map: MapData, reach_of: Callable) -> Dictionary[Vector2i, bool]:
	var cells: Dictionary[Vector2i, bool] = {}
	for thing in map.things:
		var reach: float = reach_of.call(thing)
		var corner := Vector2i((thing.position - Vector2.ONE * reach).floor())
		for x in ceili(reach * 2) + 1:
			for y in ceili(reach * 2) + 1:
				var cell := corner + Vector2i(x, y)
				if reach > 0 and thing.position.distance_to(Vector2(cell) + Vector2(0.5, 0.5)) <= reach:
					cells[cell] = true
	return cells


func _grow(plant: WildPlant, place: Vector2, is_mirrored: bool) -> void:
	var view := Sprite2D.new()
	view.texture = plant.picture
	view.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	view.centered = false
	view.flip_h = is_mirrored
	view.scale = Vector2.ONE * StillSprite.SIZE
	view.offset = Vector2(-plant.picture.get_width() / 2.0, SINK / StillSprite.SIZE - plant.picture.get_height())
	view.position = IsoProjection.to_screen(place)
	(_flat if plant.is_flat else self as Node2D).add_child(view)
