extends GutTest


func test_duration_reads_like_people_say_it() -> void:
	assert_eq(GameTime.duration(10), "10 min")
	assert_eq(GameTime.duration(60), "1 h")
	assert_eq(GameTime.duration(90), "1 h 30")
