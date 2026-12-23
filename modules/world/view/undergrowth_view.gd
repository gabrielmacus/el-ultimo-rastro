class_name UndergrowthView
extends Node2D
## El sotobosque: plantas de adorno repartidas por el mapa. El mismo mapa tiene siempre las mismas.

const BY_A_TREE := 1.8     # metros
const CLEAR := 0.9         # metros libres alrededor de lo que se junta, para que se lo distinga
const BEYOND := 13         # metros que sigue la selva fuera del mapa: hasta donde llega a verse
const THIN_AFTER := 3      # metros: más lejos del borde hay la mitad de plantas
const TREES := 0.07        # árboles por metro, fuera del mapa
const START := 4.5         # metros libres donde aparece el explorador
const SINK := 3.0          # píxeles que se hunde en el piso

@export var plants: Array[WildPlant] = []
@export var tree: ThingKind
## Los árboles de más allá del borde: solo se ven.
@export var far_trees: Array[Texture2D] = []

var _on_ground := ShaderMaterial.new()

@onready var _flat: Node2D = $Flat


func _ready() -> void:
	_on_ground.shader = StillSprite.GROUNDED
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
	for x in range(-BEYOND, event.map.size + BEYOND):
		for y in range(-BEYOND, event.map.size + BEYOND):
			var cell := Vector2i(x, y)
			var outside := maxi(maxi(-x, x - event.map.size + 1), maxi(-y, y - event.map.size + 1))
			if outside > 0 and random.randf() < TREES:
				_plant_tree(cell)
			if outside > THIN_AFTER and (x + y) % 2 == 0:
				continue
			if cleared.has(cell) or event.map.start.distance_to(Vector2(cell)) < START:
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
	view.material = _on_ground
	view.scale = Vector2(-1 if is_mirrored else 1, 1) * StillSprite.SIZE
	view.offset = Vector2(-plant.picture.get_width() / 2.0, SINK / StillSprite.SIZE - plant.picture.get_height())
	view.position = IsoProjection.to_screen(place)
	(_flat if plant.is_flat else self as Node2D).add_child(view)


func _plant_tree(cell: Vector2i) -> void:
	var view := StillSprite.new()
	view.pictures = far_trees
	view.can_mirror = true
	view.position = IsoProjection.to_screen(Vector2(cell) + Vector2(0.5, 0.5))
	add_child(view)
