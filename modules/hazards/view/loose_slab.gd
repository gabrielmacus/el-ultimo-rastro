class_name LooseSlab
extends Node2D
## Una losa floja: rajada, y un poco hundida. Con alguien encima tiembla y se raja más; cuando cede queda el hueco.

const HALF := Vector2(34, 17)   # píxeles por metro de radio
const WHOLE: Texture2D = preload("res://modules/ruins/view/pictures/slab_cover.png")
const BROKEN: Texture2D = preload("res://modules/ruins/view/pictures/slab_broken.png")
const CRACK := Color("1c1813")
const RAYS := 7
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
	var half := HALF * hazard.type.radius * 1.15
	var picture := BROKEN if hazard.is_open else WHOLE
	var size := picture.get_size() * StillSprite.SIZE
	draw_texture_rect(picture, Rect2(-size / 2, size), false, Color.WHITE)
	if hazard.is_open or _shown <= 0:
		return
	# Con alguien encima, las rajaduras salen del medio, y son más largas cuanto más aguantó
	for i in RAYS:
		var angle := TAU * i / RAYS + 0.35 * sin(hazard.id * 2.0 + i * 5.0)
		var reach := 0.62 + 0.1 * (hash([hazard.id, i]) % 4) + 0.3 * clampf(_shown, 0, 1)
		var from := Vector2.ZERO
		for step in 3:
			var part := reach * (step + 1) / 3.0
			var to := Vector2.from_angle(angle + 0.22 * sin(i * 3.0 + step * 2.0)) * half * part * 0.8
			draw_line(from, to, CRACK, 2 if step > 0 else 3)
			from = to
