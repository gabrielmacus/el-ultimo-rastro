extends GutTest
## Adentro de cualquier ruina todo está en su lugar: nada sólido se encima con otra cosa ni con una pared, lo que cuelga tiene pared
## detrás, y a todo se llega.

const SEEDS := 30
const TOUCHES := 0.004   # metros cuadrados: rozarse no es encimarse

var _type: RuinType = load("res://modules/ruins/definitions/buried_ruin.tres")
var _ruin: RuinData
var _view: RuinView
var _outside: MapData


func before_each() -> void:
	EventBus.clear()
	for module: String in ["Actors", "Targets", "World", "Energy", "Day", "Gathering", "Camp", "Cards", "Health", "Animals", "Encounters", "Infection",
			"Backpack", "Hazards", "Ruins"]:
		(load("res://modules/%s/%s_module.gd" % [module.to_lower(), module.to_lower()]) as Script).call("register")
	EventBus.subscribe(RuinDugEvent, func(event: RuinDugEvent) -> void: _ruin = event.ruin)


func after_all() -> void:
	EventBus.clear()


func test_nothing_solid_lies_over_anything_else_nor_a_wall() -> void:
	for ruin_seed in SEEDS:
		_open(ruin_seed)
		var solids := _solids()
		assert_gt(solids.size(), 12)
		for one: String in solids:
			for corner in solids[one]:
				assert_true(_ruin.is_floor(corner), "ruina %d: %s se mete en la pared" % [ruin_seed, one])
			for other: String in solids:
				if one < other:
					assert_lt(_shared(solids[one], solids[other]), TOUCHES, "ruina %d: %s encima de %s" % [ruin_seed, one, other])
		_view.free()


func test_roots_do_not_cover_a_loose_slab() -> void:
	for ruin_seed in SEEDS:
		_open(ruin_seed)
		var tangle: RootTangle = _view.find_children("*", "RootTangle", true, false)[0]
		assert_gt(tangle.floors.size(), 0, "ruina %d: sin raíces" % ruin_seed)
		for root in tangle.floors:
			for slab in _ruin.loose_floors:
				assert_gt(root.distance_to(slab), 1.7, "ruina %d" % ruin_seed)
		_view.free()


func test_what_hangs_has_a_whole_wall_behind() -> void:
	for ruin_seed in SEEDS:
		_open(ruin_seed)
		var torches := 0
		for hung: Sprite2D in get_tree().get_nodes_in_group(StoneWork.HUNG):
			var name_of := hung.texture.resource_path.get_file()
			torches += int(name_of == "wall_torch.png")
			if name_of.begins_with("door_slab"):
				continue   # esa tapa el paso
			var is_left: bool = hung.get_meta(&"is_left")
			var along := Vector2.RIGHT if is_left else Vector2.DOWN
			var half: float = hung.get_meta(&"wide", hung.texture.get_width() * StoneWork.SIZE / IsoProjection.HALF_TILE.x) / 2 - 0.05
			for side: float in [-half, 0, half]:
				var foot := (hung.get_meta(&"foot") as Vector2) + along * side
				assert_true(_view._is_tall(foot, is_left, 0), "ruina %d: %s sin pared detrás" % [ruin_seed, name_of])
		assert_gt(torches, 0, "ruina %d: el pasillo quedó a oscuras" % ruin_seed)
		_view.free()


func test_the_three_signs_are_there_and_hide_nothing() -> void:
	for ruin_seed in SEEDS:
		_open(ruin_seed)
		var stones := _view.find_children("*", "SignStone", false, false)
		assert_eq(stones.size(), 3, "ruina %d" % ruin_seed)
		for stone: SignStone in stones:
			for treasure in _ruin.treasures:
				assert_false(_view._hides(IsoProjection.to_world(stone.position), treasure.position), "ruina %d: una piedra tapa lo que se saca" % ruin_seed)
		_view.free()


func test_everything_is_reached_around_the_solid_things() -> void:
	for ruin_seed in SEEDS:
		_open(ruin_seed)
		var grid := WalkGrid.new()
		grid.open(_ruin.map)
		var solids := _solids()
		for one: String in solids:
			var outline := PackedVector2Array()
			for corner in solids[one]:
				outline.append(corner - _ruin.origin)
			grid.add(outline)
		var places: PackedVector2Array = [_ruin.way_out, _ruin.landing]
		for mechanism in _ruin.chamber.mechanisms:
			places.append(mechanism.position)
		for treasure in _ruin.treasures:
			places.append(treasure.position)
		for place in places:
			var way := grid.way(_ruin.arrival - _ruin.origin, place - _ruin.origin)
			assert_lt((way[-1] if not way.is_empty() else Vector2.INF).distance_to(place - _ruin.origin), 1.3, "ruina %d: no se llega" % ruin_seed)
		_view.free()


## Antes de la sala que se cierra se ve lo que hace.
func test_the_spikes_are_seen_before_the_chamber() -> void:
	for ruin_seed in SEEDS:
		_open(ruin_seed)
		assert_eq(_view.find_children("*", "Sprite2D", true, false).filter(func(sprite: Sprite2D) -> bool:
			return sprite.is_in_group(StoneWork.HUNG) and sprite.texture.resource_path.get_file().begins_with("spike_wall_bones")).size(), 1, "ruina %d" % ruin_seed)
		_view.free()


## La estatua que se movió deja su pedestal vacío y marcas en el piso, y todo eso se va cuando vuelve.
func test_a_statue_that_moved_leaves_a_trail() -> void:
	_open(3)
	var trail: GuardianTrail = _view.find_children("*", "GuardianTrail", true, false)[0]
	assert_eq(trail.get_child_count(), 0)
	for dweller in _ruin.dwellers:
		dweller.stands = 1 if dweller.is_guardian() else 0
	await wait_physics_frames(2)
	assert_gt(trail.get_child_count(), 4)
	for dweller in _ruin.dwellers:
		dweller.stands = 0
	await wait_physics_frames(2)
	assert_eq(trail.get_child_count(), 0)
	_view.free()


## La puerta se ve siempre: por eso no hace falta un cartel.
func test_the_way_out_is_always_on_a_wall_that_faces_you() -> void:
	for ruin_seed in SEEDS:
		_open(ruin_seed)
		assert_eq(_view.find_children("*", "Sprite2D", true, false).filter(func(sprite: Sprite2D) -> bool:
			return sprite.is_in_group(StoneWork.HUNG) and sprite.texture.resource_path.get_file().begins_with("door_open")).size(), 1)
		_view.free()


func _open(ruin_seed: int) -> void:
	_outside = MapData.new(20)
	_outside.start = Vector2(ruin_seed, 1)
	_outside.things.append(ThingPlacement.new(_type.door, Vector2(10, 10)))
	RuinsModule.dig_ruins.handle(_outside, [_type])
	_view = RuinView.new()
	_view.ruin = _ruin
	for treasure in _ruin.treasures:
		_view.pictures[treasure.type] = StoneWork.picture("offering")
	_view.rubble = [preload("res://modules/world/view/things/rock_2.png")]
	add_child(_view)


# Lo que ocupa cada cosa, en metros. Las losas flojas no son sólidas, pero nada va encima de ellas
func _solids() -> Dictionary[String, PackedVector2Array]:
	var found: Dictionary[String, PackedVector2Array] = {}
	for body: Node2D in get_tree().get_nodes_in_group(StoneWork.SOLIDS):
		var outline := PackedVector2Array()
		for corner in (body.get_node("Base") as CollisionPolygon2D).polygon:
			outline.append(IsoProjection.to_world(body.global_position + corner))
		found["%s %d" % [(body.get_parent().get_script() as Script).get_global_name() if body.get_parent().get_script() != null else &"Treasure", found.size()]] = outline
	for slab in _ruin.loose_floors:
		found["Slab %d" % found.size()] = _circle(slab, 0.75)
	for dweller in _ruin.dwellers:
		for place in dweller.places:
			if dweller.is_guardian() or place == dweller.places[0]:
				found["Dweller %d" % found.size()] = _circle(place, 0.3)
	return found


func _circle(middle: Vector2, radius: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in 12:
		points.append(middle + Vector2.from_angle(TAU * i / 12) * radius)
	return points


func _shared(one: PackedVector2Array, other: PackedVector2Array) -> float:
	var area := 0.0
	for part in Geometry2D.intersect_polygons(one, other):
		for i in part.size():
			area += part[i].cross(part[(i + 1) % part.size()]) / 2
	return absf(area)
