class_name CardView
extends Button
## Una carta en la mano: lo que hace siempre y, abajo, contra qué rinde más.

@onready var _title: Label = $Rows/Title
@onready var _picture: ColorRect = $Rows/Picture
@onready var _effect: Label = $Rows/Effect
@onready var _rule: Label = $Rows/Rule
@onready var _uses: Label = $Rows/Uses


func show_card(card: CardData) -> void:
	_title.text = card.type.display_name
	_picture.color = card.type.color
	_effect.text = CardText.effect(card.type, card.damage())
	_rule.text = CardText.rule(card.type)
	_rule.visible = _rule.text != ""
	_uses.text = CardText.uses(card)
