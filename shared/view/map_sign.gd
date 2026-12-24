class_name MapSign
extends Sprite2D
## Lo que se le ve arriba a alguien o a algo en el mapa. Un símbolo por significado: lo que invita va en un papelito, y lo que
## amenaza, sin papel. Aparece con un saltito y queda quieto.

enum Kind { UNKNOWN, STORY, TALK, WATCHING, HUNTING }

const SHEET: Texture2D = preload("res://shared/view/theme/map_signs.png")
const NONE := -1
const SIZE := 1.7
const HOP := 7.0   # píxeles

## Qué muestra al empezar.
@export var kind := Kind.UNKNOWN

var _shown := NONE
var _tween: Tween


func _ready() -> void:
	texture = SHEET
	hframes = Kind.size()
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	scale = Vector2.ONE * SIZE
	z_index = 10
	# Se lee igual de noche
	var unshaded := CanvasItemMaterial.new()
	unshaded.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = unshaded
	if visible:
		tell(kind)


## Muestra un símbolo, o ninguno.
func tell(what: int) -> void:
	if what == _shown:
		return
	_shown = what
	visible = what != NONE
	if what == NONE:
		return
	frame = what
	if _tween != null:
		_tween.kill()
	offset.y = 0
	_tween = create_tween()
	_tween.tween_property(self, "offset:y", -HOP, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tween.tween_property(self, "offset:y", 0.0, 0.16).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
