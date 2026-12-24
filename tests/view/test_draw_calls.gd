extends GutTest
## Cuántos dibujos hace falta mandar en cada cuadro: es lo que más le pesa a un celular. Sin pantalla no se dibuja nada, así que
## solo mide si se corre con ventana (sin `--headless`). Sin quienes caminan: cuántos hay a la vista cambia cada vez.

const LIMIT := 150

var _main: Main


func before_each() -> void:
	_main = (load("res://main.tscn") as PackedScene).instantiate()
	_main.set("map_seed", 7)
	add_child(_main)
	await wait_physics_frames(3)


func after_each() -> void:
	get_tree().paused = false
	_main.free()


func test_the_start_and_each_village_are_light_to_draw() -> void:
	if DisplayServer.get_name() == "headless":
		pass_test("sin pantalla no se mide")
		return
	get_window().size = Vector2i(1920, 1080)
	await _fits("el comienzo")
	var player: PlayerView = _main.get_node("Player")
	var view: TribesView = _main.get_node("Tribes")
	for tribe: String in ["tender", "burner", "hidden"]:
		var other := "burner" if tribe == "tender" else "tender"
		view.tribes = [load("res://modules/tribes/definitions/%s.tres" % tribe) as TribeType, load("res://modules/tribes/definitions/%s.tres" % other) as TribeType]
		_main._open_map(7)
		EventBus.publish(ActorSentEvent.new(player.explorer_id, TribesModule.get_guards._tribes.home + Vector2(2.5, 3)))
		await _fits("la aldea de " + tribe)


func _fits(where: String) -> void:
	await wait_seconds(1.5)
	for walker: WalkerSprite in _main.find_children("*", "WalkerSprite", true, false):
		walker.visible = walker is PlayerSprite
	await wait_process_frames(2)
	var most := 0
	for i in 20:
		await wait_process_frames(1)
		most = maxi(most, int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
	gut.p("%s: %d dibujos" % [where, most])
	assert_between(most, 1, LIMIT, where)
