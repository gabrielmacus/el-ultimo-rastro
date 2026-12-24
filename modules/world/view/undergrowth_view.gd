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

var _standing := Patches.new()
var _lying := Patches.new()
var _shadows: Array[CastShadow] = []
var _grown: Dictionary[Sprite2D, CastShadow] = {}   # cada planta con su sombra, si tiene

@onready var _flat: Node2D = $Flat
@onready var _floor: SteppedFloor = $"../SteppedFloor"


func _ready() -> void:
	_standing.y_sort_enabled = true
	add_child(_standing)
	_flat.add_child(_lying)
	EventBus.subscribe(MapGeneratedEvent, _on_generated)


func _exit_tree() -> void:
	EventBus.unsubscribe(MapGeneratedEvent, _on_generated)


func _on_generated(event: MapGeneratedEvent) -> void:
	for shadow in _shadows:
		if is_instance_valid(shadow):
			shadow.queue_free()
	_shadows.clear()
	_grown.clear()
	_standing.clear()
	_lying.clear()
	var random := RandomNumberGenerator.new()
	random.seed = hash([event.map.start, event.map.things.size()])
	var by_trees := _cells_near(event.map, func(thing: ThingPlacement) -> float: return BY_A_TREE if thing.kind == tree else 0.0)
	var cleared := _cells_near(event.map, func(thing: ThingPlacement) -> float: return 0.0 if thing.kind == tree else maxf(maxf(CLEAR, thing.kind.clearing * 0.8), 0.0 if thing.kind.raised == null else thing.reach() + CLEAR))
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
					_grow(plant, Vector2(cell) + Vector2(random.randf(), random.randf()), random.randf() < 0.5, event.map.terrain_at(cell))


## Todas las plantas, también las que ahora no se ven por estar lejos.
func grown() -> Array[Node]:
	return _standing.all()


## Saca las plantas de ahí: alguien cavó. En metros.
func clear_around(place: Vector2, reach: float) -> void:
	for view: Sprite2D in _grown:
		if IsoProjection.to_world(view.position).distance_to(place) < reach:
			view.hide()
			if _grown[view] != null:
				_grown[view].hide()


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


func _grow(plant: WildPlant, place: Vector2, is_mirrored: bool, ground: Terrain.Kind) -> void:
	var view := Sprite2D.new()
	view.texture = plant.picture
	view.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	view.centered = false
	view.material = StillSprite.ground_material(ground == Terrain.Kind.DIRT)
	view.scale = Vector2(-1 if is_mirrored else 1, 1) * StillSprite.SIZE
	view.offset = Vector2(-plant.picture.get_width() / 2.0, SINK / StillSprite.SIZE - plant.picture.get_height())
	view.position = IsoProjection.to_screen(place)
	_grown[view] = null
	(_lying if plant.contact == Contact.Kind.FLAT else _standing).at(view.position).add_child(view)
	if plant.is_litter:
		var wide := plant.picture.get_size() * StillSprite.SIZE
		_floor.add_litter(Rect2(view.position + Vector2(-wide.x / 2, SINK - wide.y), wide))
	if plant.contact == Contact.Kind.SOFT and ground != Terrain.Kind.THICKET:
		SoftThings.add(self, SoftThing.new(view, plant.picture, -view.offset, is_mirrored, view.material, view.global_position, plant.bend))
	PaintedThings.dress(view, plant.picture, ground == Terrain.Kind.DIRT, _wear.bind(view))
	# En el matorral están amontonadas: no se distinguiría
	var layer := ShadowLayer.under(self)
	if layer == null or plant.contact == Contact.Kind.FLAT or ground == Terrain.Kind.THICKET:
		return
	var shadow := layer.cast_still(view.position)
	shadow.show_picture(plant.picture, -view.offset, StillSprite.SIZE, is_mirrored)
	_grown[view] = shadow
	_shadows.append(shadow)


# Pudo irse con el mapa anterior antes de que la pinten
static func _wear(place: Rect2i, plant: Variant) -> void:
	if not is_instance_valid(plant):
		return
	var view: Sprite2D = plant
	view.texture = PaintedThings.texture
	view.region_enabled = true
	view.region_rect = place
	view.offset -= Vector2.ONE * PaintedThings.MARGIN
	view.material = PaintedThings.material


func _plant_tree(cell: Vector2i) -> void:
	var view := StillSprite.new()
	view.pictures = far_trees
	view.can_mirror = true
	view.position = IsoProjection.to_screen(Vector2(cell) + Vector2(0.5, 0.5))
	_standing.at(view.position).add_child(view)
