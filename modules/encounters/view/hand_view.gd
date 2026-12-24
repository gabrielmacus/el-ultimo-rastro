class_name HandView
extends Control
## La mano de cartas, en abanico al borde de la pantalla. Avisa cuál se eligió; no la juega.

signal chosen(card: CardData)

const GAP := 142.0
const WIDTH := 520.0   # si son muchas, se juntan para no tapar los botones
const TILT := 0.045
const TIME := 0.22

@export var card_scene: PackedScene

var explorer_id: int
var _is_open := false
var _hovered: CardView
var _views: Dictionary[CardData, CardView] = {}


## Suma las cartas que faltan, de a una. Las que ya estaban se quedan.
func deal(cards: Array[CardData]) -> void:
	for card in cards:
		if _views.has(card):
			continue
		var view: CardView = card_scene.instantiate()
		add_child(view)
		_show(view, card)
		view.pivot_offset = Vector2(view.custom_minimum_size.x / 2, view.custom_minimum_size.y)
		view.position = Vector2(size.x + 200, size.y)
		view.pressed.connect(_on_pressed.bind(card))
		view.mouse_entered.connect(_on_hovered.bind(view))
		view.mouse_exited.connect(_on_unhovered.bind(view))
		_views[card] = view


## Arriba para elegir, o escondida mientras pasa algo.
func open(can_choose: Callable) -> void:
	_is_open = true
	for card in _views:
		_views[card].disabled = not can_choose.call(card)
		_show(_views[card], card)   # otra carta del mismo objeto lo pudo gastar
	_arrange()


func close() -> void:
	_is_open = false
	_hovered = null
	for view: CardView in _views.values():
		view.disabled = true
	_arrange()


## La carta jugada va al centro, se muestra y desaparece.
func throw(card: CardData) -> void:
	if not _views.has(card):
		return
	var view := _views[card]
	_views.erase(card)
	close()
	view.z_index = 5
	var tween := view.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(view, "position", Vector2(size.x / 2 - view.pivot_offset.x, -150), TIME)
	tween.parallel().tween_property(view, "rotation", 0.0, TIME)
	tween.parallel().tween_property(view, "scale", Vector2.ONE * 1.1, TIME)
	tween.tween_interval(0.25)
	tween.tween_property(view, "modulate:a", 0.0, 0.12)
	await tween.finished
	view.queue_free()


## La carta que se deja baja y desaparece.
func put_away(card: CardData) -> void:
	if not _views.has(card):
		return
	var view := _views[card]
	_views.erase(card)
	if _hovered == view:
		_hovered = null
	view.disabled = true
	var tween := view.create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tween.tween_property(view, "position:y", size.y + 30, TIME)
	await tween.finished
	view.queue_free()


func _on_pressed(card: CardData) -> void:
	if _is_open:
		chosen.emit(card)


func _on_hovered(view: CardView) -> void:
	if _is_open:
		_hovered = view
		_arrange()


func _on_unhovered(view: CardView) -> void:
	if _hovered == view:
		_hovered = null
		_arrange()


func _arrange() -> void:
	var index := 0
	var gap := minf(GAP, WIDTH / maxi(1, _views.size() - 1))
	for view: CardView in _views.values():
		var side := index - (_views.size() - 1) / 2.0
		var place := Vector2(size.x / 2 + side * gap - view.pivot_offset.x, side * side * 5)
		var is_lifted := view == _hovered
		if not _is_open:
			place.y = size.y + 30
		elif is_lifted:
			place.y -= 24
		view.z_index = 1 if is_lifted else 0
		var tween := view.create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tween.tween_property(view, "position", place, TIME).set_delay(0.0 if is_lifted else index * 0.02)
		tween.tween_property(view, "rotation", 0.0 if is_lifted else side * TILT, TIME)
		tween.tween_property(view, "scale", Vector2.ONE * (1.1 if is_lifted else 1.0), TIME)
		index += 1


func _show(view: CardView, card: CardData) -> void:
	view.show_card(card, CardsModule.knows_rule.handle(explorer_id, card.type))
