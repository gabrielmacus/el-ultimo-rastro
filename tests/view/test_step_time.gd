extends GutTest
## Cuánto trabajo hay en cada paso del juego. Con más de 16 ms el juego no llega y se ve a los saltos.

const LIMIT := 4.0   # ms: un cuarto de un paso. Hoy es alrededor de 1
const ROUNDS := 12

var _main: Node


func before_each() -> void:
	_main = (load("res://main.tscn") as PackedScene).instantiate()
	_main.set("map_seed", 7)
	add_child(_main)
	await wait_physics_frames(3)


func after_each() -> void:
	get_tree().paused = false
	_main.free()


func test_the_first_zone_fits_in_a_step() -> void:
	_fits("la primera zona")


func test_the_zone_of_each_tribe_fits_in_a_step() -> void:
	var view: TribesView = _main.get_node("Tribes")
	for tribe: String in ["tender", "burner", "hidden"]:
		var other := "burner" if tribe == "tender" else "tender"
		view.tribes = [load("res://modules/tribes/definitions/%s.tres" % tribe) as TribeType, load("res://modules/tribes/definitions/%s.tres" % other) as TribeType]
		(_main as Main)._open_map(7)
		await wait_physics_frames(3)
		_fits("la zona de " + tribe)


# Se queda con la vuelta más rápida: así no depende de qué más esté haciendo la computadora
func _fits(where: String) -> void:
	var walkers := _main.find_children("*", "CharacterBody2D", true, false)
	assert_gt(walkers.size(), 8, "tiene que haber gente y animales")
	var best := INF
	for i in ROUNDS:
		var from := Time.get_ticks_usec()
		for walker in walkers:
			if is_instance_valid(walker) and walker.has_method("_physics_process"):
				walker.call("_physics_process", 1.0 / 60)
		best = minf(best, (Time.get_ticks_usec() - from) / 1000.0)
	gut.p("%s: %.2f ms por paso, con %d" % [where, best, walkers.size()])
	assert_lt(best, LIMIT, where)
