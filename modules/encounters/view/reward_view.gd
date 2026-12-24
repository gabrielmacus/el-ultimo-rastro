class_name RewardView
extends Control
## Las cartas que se pueden ganar, lado a lado. Avisa cuál se eligió; no la entrega.

signal closed(chosen: CardType)   # null = ninguna

@export var card_scene: PackedScene

@onready var _cards: HBoxContainer = $Cards
@onready var _none: Button = $None


func _ready() -> void:
	_none.pressed.connect(_choose.bind(null))


func offer(types: Array[CardType], explorer_id: int) -> void:
	for type in types:
		var view: CardView = card_scene.instantiate()
		_cards.add_child(view)
		view.show_card(CardData.new(type), CardsModule.knows_rule.handle(explorer_id, type))
		view.pressed.connect(_choose.bind(type))
	modulate.a = 0
	show()
	create_tween().tween_property(self, "modulate:a", 1.0, 0.25)


func _choose(type: CardType) -> void:
	hide()
	closed.emit(type)
