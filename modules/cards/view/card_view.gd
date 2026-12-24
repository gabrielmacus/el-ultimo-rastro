class_name CardView
extends Button
## Una carta en la mano: lo que hace siempre y, abajo, contra qué rinde más si ya se descubrió, o una pista.

const WRITING_TIME := 0.7
const WORN: Shader = preload("res://modules/cards/view/worn_picture.gdshader")

@onready var _title: Label = $Rows/Title
@onready var _picture: ColorRect = $Rows/Picture
@onready var _drawing: TextureRect = $Rows/Picture/Drawing
@onready var _effect: Label = $Rows/Effect
@onready var _rule: Label = $Rows/Rule
@onready var _uses: Label = $Rows/Uses

var _was_known := true


func show_card(card: CardData, is_known: bool) -> void:
	_title.text = card.type.display_name
	_drawing.texture = card.type.picture
	_drawing.material = _worn() if card.is_worn_out() else null
	_picture.color = card.type.color if card.type.picture == null else ThingPicture.PAPER
	_effect.text = CardText.effect(card.type, card.damage())
	_rule.text = CardText.under(card.type, is_known)
	_rule.visible = _rule.text != ""
	_rule.theme_type_variation = &"Learned" if is_known else &"Hint"
	if is_known and not _was_known:
		_write()
	_was_known = is_known
	_uses.text = CardText.uses(card)


static func _worn() -> ShaderMaterial:
	var look := ShaderMaterial.new()
	look.shader = WORN
	return look


## Recién descubierta, la regla se escribe a la vista.
func _write() -> void:
	_rule.visible_ratio = 0
	_rule.create_tween().tween_property(_rule, "visible_ratio", 1.0, WRITING_TIME)
