class_name SketchView
extends CanvasLayer
## Muestra un dibujo de otro explorador al encontrarlo. Después queda en el cuaderno.

const WIDE := 640.0

@onready var _place: CenterContainer = $Veil/Place
@onready var _continue: Button = $Veil/Continue


func _ready() -> void:
	hide()
	_continue.pressed.connect(_close)
	EventBus.subscribe(BelongingsFoundEvent, _on_found)


func _exit_tree() -> void:
	EventBus.unsubscribe(BelongingsFoundEvent, _on_found)


## Una hoja con el dibujo y lo que dice al pie. También se usa en el cuaderno.
static func page(sketch: SketchType, wide: float) -> Control:
	var sheet := PanelContainer.new()
	sheet.theme_type_variation = &"Slip"
	var rows := VBoxContainer.new()
	sheet.add_child(rows)
	var picture := TextureRect.new()
	picture.texture = sketch.picture
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.custom_minimum_size = Vector2(wide, wide * sketch.picture.get_height() / sketch.picture.get_width())
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	rows.add_child(picture)
	var caption := Ink.write(sketch.caption, &"Hint")
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rows.add_child(caption)
	return sheet


func _on_found(event: BelongingsFoundEvent) -> void:
	if event.treasure.type.sketch == null or get_tree().paused:
		return
	for old in _place.get_children():
		old.queue_free()
	_place.add_child(page(event.treasure.type.sketch, WIDE))
	get_tree().paused = true
	show()


func _unhandled_input(event: InputEvent) -> void:
	if visible and (event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_cancel")):
		get_viewport().set_input_as_handled()
		_close()


func _close() -> void:
	hide()
	get_tree().paused = false
