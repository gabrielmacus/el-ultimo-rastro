extends GutTest
## A quién no puede esconder un árbol.

var _main: Main


func before_each() -> void:
	_main = (load("res://main.tscn") as PackedScene).instantiate()
	_main.map_seed = 7
	add_child_autofree(_main)


func after_all() -> void:
	EventBus.clear()


func test_the_explorer_is_always_seen() -> void:
	assert_true(_main.get_node("Player").is_in_group(SeeThrough.SEEN))


func test_an_animal_is_seen_only_while_it_warns_or_chases() -> void:
	var animal: AnimalView = _main.get_node("Animals").find_children("*", "AnimalView", true, false)[0]
	for case: Array in [[Mood.Kind.CHASING, true], [Mood.Kind.ROAMING, false], [Mood.Kind.WARNING, true]]:
		animal._show_mood(case[0])
		assert_eq(animal.is_in_group(SeeThrough.SEEN), case[1])
