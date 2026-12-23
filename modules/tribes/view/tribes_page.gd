class_name TribesPage
extends VBoxContainer
## La página de las tribus: cómo recibe cada una al explorador y lo último que recuerda de él.

const PICTURE := Vector2(90, 118)
const SHEET: WalkSheet = preload("res://modules/tribes/view/tribesman_sheet.tres")

@export var tribes: Array[TribeType] = []

var explorer_id: int


func _ready() -> void:
	visibility_changed.connect(refresh)


func refresh() -> void:
	if not is_visible_in_tree():
		return
	for child in get_children():
		remove_child(child)
		child.queue_free()
	for tribe in tribes:
		add_child(_row_of(tribe))


func _row_of(tribe: TribeType) -> Control:
	var attitude := TribesModule.get_attitude.handle(tribe, explorer_id)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	var picture := Control.new()
	picture.custom_minimum_size = PICTURE
	var shape := TribesmanSprite.new()
	shape.sheet = SHEET
	shape.shadow_radius = 0   # no está en el mapa
	shape.wear(tribe)
	shape.position = Vector2(PICTURE.x / 2, PICTURE.y - 8)
	shape.scale = Vector2.ONE * 1.5
	picture.add_child(shape)
	row.add_child(picture)
	var lines := VBoxContainer.new()
	lines.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lines.alignment = BoxContainer.ALIGNMENT_CENTER
	lines.add_theme_constant_override("separation", 2)
	row.add_child(lines)
	var place := "  ·  esta es su tierra" if TribesModule.get_host.handle(null) == tribe else ""
	lines.add_child(_line(tribe.display_name + place, 17, Color("c9d6c9")))
	lines.add_child(_line(OpinionText.TITLES[attitude], 24, OpinionText.COLORS[attitude]))
	lines.add_child(_line(OpinionText.MEANINGS[attitude], 17, Color.WHITE))
	lines.add_child(_line(OpinionText.memory(TribesModule.get_opinion.handle(tribe)), 16, Color("c9d6c9")))
	return row


func _line(text: String, size_in_points: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", size_in_points)
	label.add_theme_color_override("font_color", color)
	return label
