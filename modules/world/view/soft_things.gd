class_name SoftThings
extends Node2D
## Todo lo blando del mapa. Solo se ocupa de lo que tiene a alguien adentro o cerca; el resto está quieto.

const ALL := &"soft_things"
const CELL := 64.0   # píxeles

## Cuánto se mueven todas las plantas cuando alguien pasa: 0 = nada, 1 = lo normal, 2 = el doble.
@export_range(0, 3, 0.1) var strength := 1.0
## Cuánto las mece el viento cuando no pasa nadie: 0 = nada.
@export_range(0, 0.3, 0.01) var wind := 0.06

var _cells: Dictionary[Vector2i, Array] = {}
var _moving: Dictionary[SoftThing, bool] = {}


func _ready() -> void:
	add_to_group(ALL)
	EventBus.subscribe(MapGeneratedEvent, _on_generated)


func _exit_tree() -> void:
	EventBus.unsubscribe(MapGeneratedEvent, _on_generated)


## Suma una cosa blanda al mapa donde está ese nodo.
static func add(near: Node, thing: SoftThing) -> void:
	var all: SoftThings = near.get_tree().get_first_node_in_group(ALL)
	if all == null:
		return
	if all.wind > 0:
		thing.wave(all.wind)
	var cell := _cell_of(thing.place)
	if not all._cells.has(cell):
		all._cells[cell] = []
	all._cells[cell].append(thing)


## Un golpe sacude lo que está al lado. `side` es para dónde: -1 izquierda, 1 derecha.
static func shake(near: Node, place: Vector2, side: float) -> void:
	var all: SoftThings = near.get_tree().get_first_node_in_group(ALL)
	if all == null:
		return
	var cell := _cell_of(place)
	for x in range(-1, 2):
		for y in range(-1, 2):
			for thing: SoftThing in all._cells.get(cell + Vector2i(x, y), []):
				if not thing.is_gone() and thing.touches(place):
					thing.push(side * all.strength)
					all._moving[thing] = true


func _process(delta: float) -> void:
	var inside: Dictionary[SoftThing, Array] = {}
	for walker: WalkerSprite in get_tree().get_nodes_in_group(WalkerSprite.ALL):
		if not walker.is_visible_in_tree():
			continue
		var cell := _cell_of(walker.feet())
		for x in range(-1, 2):
			for y in range(-1, 2):
				for thing: SoftThing in _cells.get(cell + Vector2i(x, y), []):
					if thing.touches(walker.feet_near(thing.place)) and not thing.is_gone():
						if not inside.has(thing):
							inside[thing] = []
						inside[thing].append(walker)
	for thing in inside:
		_moving[thing] = true
	for thing: SoftThing in _moving.keys():
		var walkers: Array[WalkerSprite] = []
		walkers.assign(inside.get(thing, []))
		if thing.is_gone():
			thing.join()
			_moving.erase(thing)
		elif not thing.sway(walkers, self, minf(delta, 0.05), strength):
			_moving.erase(thing)


func _on_generated(_event: MapGeneratedEvent) -> void:
	for thing in _moving:
		thing.join()
	_moving.clear()
	_cells.clear()


static func _cell_of(place: Vector2) -> Vector2i:
	return Vector2i((place / CELL).floor())
