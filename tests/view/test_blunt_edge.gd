extends GutTest
## El machete sin filo se ve sin leer nada: en la carta, en la mano, al volver de la pelea y en el campamento.

const MACHETE := "res://modules/cards/definitions/cards/machete.tres"

var _main: Node
var _player: PlayerView
var _view: WornToolView
var _card: CardData


func before_each() -> void:
	_main = (load("res://main.tscn") as PackedScene).instantiate()
	_main.set("map_seed", 7)
	add_child(_main)
	_player = _main.get_node("Player")
	_view = _main.get_node("WornTool")
	for card in CardsModule.get_cards.handle(_player.explorer_id):
		if card.type == load(MACHETE):
			_card = card
	await wait_physics_frames(3)


func after_each() -> void:
	get_tree().paused = false
	_main.free()


func test_he_looks_at_it_once_when_the_fight_is_over() -> void:
	_card.wear.uses_left = 1
	get_tree().paused = true   # en la pelea
	EventBus.publish(CardPlayedEvent.new(_player.explorer_id, _card, false))
	await wait_process_frames(3)
	assert_false(_view.visible, "todavía no")
	get_tree().paused = false
	await wait_process_frames(3)
	assert_true(_view.visible)
	assert_true(get_tree().paused)
	for i in 400:
		if not get_tree().paused:
			break
		await wait_process_frames(1)
	assert_false(get_tree().paused, "y sigue el juego")
	assert_false(_view.visible)
	EventBus.publish(CardPlayedEvent.new(_player.explorer_id, _card, false))
	await wait_process_frames(3)
	assert_false(_view.visible, "ya lo sabe")


func test_the_picture_of_the_card_changes() -> void:
	var view: CardView = (load("res://modules/cards/view/card.tscn") as PackedScene).instantiate()
	add_child_autofree(view)
	view.show_card(_card, false)
	assert_null(view._drawing.material)
	_card.wear.uses_left = 0
	view.show_card(_card, false)
	assert_not_null(view._drawing.material)


func test_sharpening_goes_first_only_when_it_is_needed() -> void:
	var camp: CampView = _main.find_children("*", "CampView", true, false)[0]
	CampModule.pitch_camp.handle(_player.explorer_id, IsoProjection.to_world(_player.global_position), camp.type)
	assert_false(_first(camp).begins_with("Afilar"))
	_card.wear.uses_left = 0
	camp._refresh()
	assert_true(_first(camp).begins_with("Afilar"))


func _first(camp: CampView) -> String:
	return (camp._options.get_child(0) as Button).text
