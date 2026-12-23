class_name TradeView
extends Control
## Los intercambios con una tribu. Hablan en su idioma: se ve el símbolo y el gesto, y hay que darse cuenta de qué
## piden y mostrarles eso.

signal closed

## Lo que se puede llevar, en este orden.
@export var items: Array[ResourceType] = []

## Con quién se habla.
var villager: VillagerShape

var _explorer_id: int
var _place: PlaceData
var _talk: TalkData
var _chosen: TradeType
var _learned: Array[String] = []

@onready var _bubble: PanelContainer = $Stage/Bubble
@onready var _sides: HBoxContainer = $Stage/Bubble/Sides
@onready var _clue: Label = $Speech/Clue
@onready var _offers: HBoxContainer = $Offers
@onready var _answer: PanelContainer = $Answer
@onready var _items: HFlowContainer = $Answer/Rows/Items
@onready var _patience: Label = $Patience
@onready var _close: Button = $Close


func _ready() -> void:
	hide()
	_close.pressed.connect(_on_close_pressed)
	EventBus.subscribe(ItemOfferedEvent, _on_offered)
	EventBus.subscribe(WordLearnedEvent, _on_learned)


func _exit_tree() -> void:
	EventBus.unsubscribe(ItemOfferedEvent, _on_offered)
	EventBus.unsubscribe(WordLearnedEvent, _on_learned)


func open(explorer_id: int, place: PlaceData) -> void:
	_explorer_id = explorer_id
	_place = place
	_learned.clear()
	_move_arm(-1.2)
	_talk = LanguageModule.start_talk.handle(place.id, place.type.trades)
	_chosen = null
	_refresh()
	if not _talk.trades.is_empty() and _talk.patience > 0:
		_clue.text = "Te muestran lo que tienen. Elegí un intercambio."
	show()


func _on_close_pressed() -> void:
	if _chosen != null and _talk.patience > 0:
		open(_explorer_id, _place)
		return
	hide()
	closed.emit()


func _refresh() -> void:
	for child in _offers.get_children() + _items.get_children() + _sides.get_children():
		child.get_parent().remove_child(child)
		child.queue_free()
	var is_answering := _chosen != null and _talk.patience > 0
	_offers.visible = not is_answering
	_answer.visible = is_answering
	_bubble.visible = is_answering
	_patience.text = "Paciencia: " + "●".repeat(_talk.patience) + "○".repeat(TalkData.PATIENCE - _talk.patience)
	if _talk.patience == 0:
		_clue.text = "Se cansaron. Te dan la espalda y guardan todo."
	elif _talk.trades.is_empty() and _learned.is_empty():
		_clue.text = "Ya no tienen más para darte."
	if is_answering:
		_fill_sides(_sides, _chosen)
		for item in items:
			var amount := GatheringModule.count_resource.handle(item)
			if amount > 0:
				_items.add_child(_item(item, amount))
		return
	for trade in _talk.trades:
		_offers.add_child(_offer(trade))


func _offer(trade: TradeType) -> Button:
	var button := Button.new()
	button.custom_minimum_size = Vector2(250, 0)
	button.focus_mode = Control.FOCUS_NONE
	button.disabled = not LanguageModule.can_trade.handle(_talk, trade)
	button.pressed.connect(func() -> void:
		_chosen = trade
		_clue.text = LanguageModule.get_word.handle(trade.asks).clue
		_move_arm(0.5)
		_refresh())
	var rows := VBoxContainer.new()
	rows.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 10)
	rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rows.alignment = BoxContainer.ALIGNMENT_CENTER
	button.add_child(rows)
	if button.disabled and _talk.patience > 0:
		rows.add_child(_label("Te hablan, pero todavía no los entendés.\n\nNecesitás saber %d palabras" % trade.words_needed))
		return button
	var sides := HBoxContainer.new()
	sides.alignment = BoxContainer.ALIGNMENT_CENTER
	sides.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sides.add_theme_constant_override("separation", 18)
	_fill_sides(sides, trade)
	rows.add_child(sides)
	return button


func _fill_sides(sides: HBoxContainer, trade: TradeType) -> void:
	sides.add_child(_side("Te piden", trade.asks, trade.amount))
	for resource in trade.resources:
		sides.add_child(_side("Te dan", resource, trade.resources[resource]))
	if trade.card != null:
		sides.add_child(_label("Te dan\n\nCarta:\n%s" % trade.card.display_name))


func _side(title: String, resource: ResourceType, amount: int) -> Control:
	var rows := VBoxContainer.new()
	rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rows.add_child(_label(title))
	rows.add_child(GlyphView.of(LanguageModule.get_word.handle(resource), 48))
	rows.add_child(_label("× %d" % amount))
	return rows


func _label(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x = 84
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", 16)
	return label


func _item(item: ResourceType, amount: int) -> Button:
	var button := Button.new()
	button.text = "%s × %d" % [item.display_name, amount]
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_color_override("font_color", item.color.lightened(0.45))
	button.custom_minimum_size.y = 42
	button.pressed.connect(_show_them.bind(item))
	return button


func _show_them(item: ResourceType) -> void:
	_learned.clear()
	LanguageModule.offer_item.handle(_explorer_id, _talk, _chosen, item)


func _on_learned(event: WordLearnedEvent) -> void:
	_learned.append(event.word.meaning.display_name.to_lower())


func _on_offered(event: ItemOfferedEvent) -> void:
	match event.answer:
		TradeAnswer.Kind.REFUSED:
			_shake()
			_clue.text = "Niegan con la cabeza. No era eso.\n" + LanguageModule.get_word.handle(event.trade.asks).clue
		TradeAnswer.Kind.NOT_ENOUGH:
			_clue.text = "Asienten: era eso. Pero quieren %d." % event.trade.amount
		TradeAnswer.Kind.ACCEPTED:
			_chosen = null
			_move_arm(-1.2)
			_clue.text = "Sonríen. %s." % " y ".join(_received(event.trade))
	if not _learned.is_empty():
		_clue.text += "\nAprendiste a decir: %s." % ", ".join(_learned)
	_refresh()


func _received(trade: TradeType) -> Array[String]:
	var parts: Array[String] = []
	for resource in trade.resources:
		parts.append("Te dan %d %s" % [trade.resources[resource], resource.display_name.to_lower()])
	if trade.card != null:
		parts.append("Te dan la carta %s" % trade.card.display_name)
	return parts


func _move_arm(angle: float) -> void:
	create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(villager, "arm", angle, 0.35)


func _shake() -> void:
	var tween := create_tween()
	for side: float in [-0.08, 0.08, -0.05, 0.0]:
		tween.tween_property(villager, "rotation", side, 0.08)
