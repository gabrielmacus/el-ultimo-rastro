extends GutTest
## Quien sube a algo elevado se dibuja más arriba, de a poco, y vuelve a bajar.


func test_who_climbs_goes_up_little_by_little_and_comes_down() -> void:
	var access := GroundAccess.new()
	access.foot = Vector2(2, 0)
	access.top = Vector2(1, 0)
	var raised := RaisedFloor.new()
	raised.ground = RaisedGround.new()
	raised.ground.outline = [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]
	raised.ground.accesses = [access]
	add_child_autofree(raised)
	var walker := WalkerSprite.new()
	walker.sheet = WalkSheet.new()
	add_child_autofree(walker)
	walker.set_physics_process(false)
	var before := 0.0
	for meters: float in range(60).map(func(i: int) -> float: return 2.5 - i * 0.04):
		walker.position = IsoProjection.to_screen(Vector2(maxf(meters, 0.5), 0))
		walker._physics_process(1.0 / 60)
		walker._process(1.0 / 60)
		var lift := -walker.picture.position.y
		assert_between(lift - before, 0.0, 1.0, "sin saltos, a %.2f m" % meters)
		before = lift
	assert_almost_eq(before, IsoProjection.rise(raised.ground.height), 0.01, "arriba")
	walker.position = IsoProjection.to_screen(Vector2(3, 0))
	walker._physics_process(1.0 / 60)
	walker._process(1.0 / 60)
	assert_eq(walker.picture.position.y, 0.0, "abajo")
