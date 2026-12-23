extends GutTest
## Qué archivo le toca a un sonido.


func test_the_same_file_never_comes_twice_in_a_row() -> void:
	var sound := SoundType.new()
	sound.files = [AudioStreamWAV.new(), null, AudioStreamWAV.new(), AudioStreamWAV.new()]
	var previous: AudioStream = null
	for i in 60:
		var file := sound.file_after(previous)
		assert_not_null(file)
		assert_ne(file, previous)
		previous = file


func test_with_only_one_it_repeats() -> void:
	var sound := SoundType.new()
	sound.files = [AudioStreamWAV.new()]
	assert_eq(sound.file_after(sound.files[0]), sound.files[0])


func test_without_files_there_is_none() -> void:
	assert_null(SoundType.new().file_after(null))
