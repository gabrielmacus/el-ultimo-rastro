class_name LooseSlab
extends Node2D
## Una losa floja: rajada, y un poco hundida. Con alguien encima tiembla y se raja más; cuando cede queda el hueco.

const WHOLE: Texture2D = preload("res://modules/ruins/view/pictures/slab_cover.png")
const CRACKED: Texture2D = preload("res://modules/ruins/view/pictures/slab_cracked.png")   # con alguien encima
const BROKEN: Texture2D = preload("res://modules/ruins/view/pictures/slab_broken.png")
const TREMBLE := 1.6   # píxeles

var hazard: HazardData

var _shown := -1.0


func _ready() -> void:
	z_index = -2
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func _process(_delta: float) -> void:
	var now := 2.0 if hazard.is_open else hazard.borne / hazard.type.bears
	if now == _shown:
		position = IsoProjection.to_screen(hazard.position)
		return
	if _shown >= 0 and not hazard.is_open:
		position = IsoProjection.to_screen(hazard.position) + Vector2(randf_range(-TREMBLE, TREMBLE), 0)
	_shown = now
	queue_redraw()


func _draw() -> void:
	var picture := BROKEN if hazard.is_open else CRACKED if _shown > 0 else WHOLE
	var size := picture.get_size() * StillSprite.SIZE
	draw_texture_rect(picture, Rect2(-size / 2, size), false, RuinView.tint_of(get_tree(), hazard.position))
