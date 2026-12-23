extends GutTest


func test_roots_are_the_first_impression() -> void:
	assert_eq(_at_first(Bond.Kind.TENDS, true), Attitude.Kind.FRIENDLY)
	assert_eq(_at_first(Bond.Kind.TENDS, false), Attitude.Kind.HOSTILE)
	assert_eq(_at_first(Bond.Kind.BURNS, true), Attitude.Kind.HOSTILE)
	assert_eq(_at_first(Bond.Kind.BURNS, false), Attitude.Kind.FRIENDLY)
	assert_eq(_at_first(Bond.Kind.HIDES, true), Attitude.Kind.NEUTRAL)


func test_what_you_do_can_turn_any_first_impression() -> void:
	assert_eq(Attitude.of(-Attitude.ROOTS + OpinionData.LIMIT), Attitude.Kind.FRIENDLY)
	assert_eq(Attitude.of(Attitude.ROOTS - OpinionData.LIMIT), Attitude.Kind.HOSTILE)


func _at_first(bond: Bond.Kind, has_roots: bool) -> Attitude.Kind:
	return Attitude.of(Attitude.at_first(bond, has_roots))
