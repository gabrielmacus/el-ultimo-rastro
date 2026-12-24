extends GutTest
## Nada parece flotar. Adentro de una ruina, lo parado se apoya donde dice su dibujo y oscurece el piso; lo colgado toca una pared.
## Afuera, lo sólido tiene su sombra y su dibujo llega hasta el borde de abajo. Vale para lo que se sume después.

const SEEDS := 6
const NEAR := 1.0   # píxel

var _type: RuinType = load("res://modules/ruins/definitions/buried_ruin.tres")
var _ruin: RuinData
var _view: RuinView


func before_each() -> void:
	EventBus.clear()
	for module: String in ["Actors", "Targets", "World", "Energy", "Day", "Gathering", "Camp", "Cards", "Health", "Animals", "Encounters", "Infection",
			"Backpack", "Hazards", "Ruins"]:
		(load("res://modules/%s/%s_module.gd" % [module.to_lower(), module.to_lower()]) as Script).call("register")
	EventBus.subscribe(RuinDugEvent, func(event: RuinDugEvent) -> void: _ruin = event.ruin)


func after_all() -> void:
	EventBus.clear()


func test_everything_inside_is_held_by_the_floor_or_a_wall() -> void:
	for ruin_seed in SEEDS:
		_open(ruin_seed)
		var checked := 0
		for thing: Node in _view.find_children("*", "", true, false):
			if thing is StillSprite or thing is SignStone:
				assert_eq(_why_it_floats(thing as Node2D), "", "ruina %d" % ruin_seed)
				checked += 1
			elif thing is Sprite2D and thing.name != &"Shade":
				assert_eq(_why_it_is_loose(thing as Sprite2D), "", "ruina %d" % ruin_seed)
				checked += 1
		assert_gt(checked, 20)
		_view.free()


## Así estaban antes: la prueba los tiene que ver.
func test_it_notices_what_floats() -> void:
	_open(1)
	var bare := StillSprite.new()
	bare.pictures = [StoneWork.picture("push_column")]
	bare.look = 0
	bare.has_shadow = false
	bare.sink = 6
	_view.add_child(bare)
	assert_ne(_why_it_floats(bare), "")
	bare.add_child(StandingBase.shade_under(bare.picture_now(), StillSprite.SIZE))
	assert_string_contains(_why_it_floats(bare), "corrido", "tiene lo oscuro, pero se apoya mal")
	var loose := StoneWork.put(_view, StoneWork.picture("relief_1_left"), Vector2.ZERO)
	assert_ne(_why_it_is_loose(loose), "")
	_view.free()


func test_what_is_solid_outside_has_its_shadow_and_reaches_the_ground() -> void:
	var map: Node = (load("res://modules/world/view/map.tscn") as PackedScene).instantiate()
	var checked := 0
	for holder: Node in map.find_children("*", "", true, false) + [map]:
		if not "things" in holder:
			continue
		var things := holder.get("things") as Dictionary
		for kind: ThingKind in things:
			if kind.contact != Contact.Kind.SOLID:
				continue
			var one := (things[kind] as PackedScene).instantiate()
			var shapes := one.find_children("*", "StillSprite", true, false).filter(func(shape: StillSprite) -> bool: return shape.has_shadow)
			assert_gt(shapes.size(), 0, "%s: sin sombra" % kind.resource_path.get_file())
			for shape: StillSprite in shapes:
				for picture in shape.pictures:
					var image := StandingBase.image_of(picture)
					assert_almost_eq(float(image.get_used_rect().end.y), float(image.get_height()), NEAR, "%s: vacío abajo" % picture.resource_path.get_file())
					checked += 1
			one.free()
	map.free()
	assert_gt(checked, 10)


# Lo parado: vacío si está bien apoyado
func _why_it_floats(thing: Node2D) -> String:
	var still := thing as StillSprite
	var picture := still.picture_now() if still != null else (thing as SignStone)._stone()
	var name_of := picture.resource_path.get_file()
	if not thing.has_node("Shade") or (thing.get_node("Shade") as Sprite2D).texture == null:
		return "%s: no oscurece el piso" % name_of
	var base := StandingBase.new(StandingBase.image_of(picture))   # medido de nuevo, del archivo
	if still != null and still.foot_now().distance_to(base.foot) * StillSprite.SIZE > NEAR:
		return "%s: corrido %s" % [name_of, (still.foot_now() - base.foot) * StillSprite.SIZE]
	return ""


# Lo demás: o va en el piso, o cuelga de una pared que está justo atrás
func _why_it_is_loose(sprite: Sprite2D) -> String:
	var name_of := sprite.texture.resource_path.get_file()
	if sprite.is_in_group(StoneWork.LAID):
		return ""
	if not sprite.has_meta(&"foot"):
		return "%s: ni en el piso ni en una pared" % name_of
	if sprite.is_in_group(StoneWork.HUNG) and not sprite.has_node("Shade"):
		return "%s: no le hace sombra a la pared" % name_of
	var foot := sprite.get_meta(&"foot") as Vector2
	var is_left: bool = sprite.get_meta(&"is_left")
	var back := (Vector2.UP if is_left else Vector2.LEFT) * 0.2
	if not name_of.begins_with("door_slab") and (_ruin.is_floor(foot + back) or not _ruin.is_floor(foot - back)):
		return "%s: no toca la pared" % name_of
	if absf(sprite.position.x - IsoProjection.to_screen(foot).x) > NEAR:
		return "%s: corrido de donde cuelga" % name_of
	return ""


func _open(ruin_seed: int) -> void:
	var outside := MapData.new(20)
	outside.start = Vector2(ruin_seed, 1)
	outside.things.append(ThingPlacement.new(_type.door, Vector2(10, 10)))
	RuinsModule.dig_ruins.handle(outside, [_type])
	_view = RuinView.new()
	_view.ruin = _ruin
	for treasure in _ruin.treasures:
		_view.pictures[treasure.type] = StoneWork.picture("offering")
	_view.rubble = [preload("res://modules/world/view/things/rock_2.png")]
	add_child(_view)
