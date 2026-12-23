class_name StoriesPage
extends ScrollContainer
## La página de las historias, como un diario: lo que pasó en cada una y, resaltado, en qué quedó.

const PAST := Color("a9b8ac")
const OVER := Color("ffe08a")

@onready var _rows: VBoxContainer = $Rows


func _ready() -> void:
	visibility_changed.connect(refresh)


func refresh() -> void:
	if not is_visible_in_tree():
		return
	for child in _rows.get_children():
		_rows.remove_child(child)
		child.queue_free()
	var stories := StoriesModule.get_stories.handle()
	if stories.is_empty():
		_add("Acá se anota lo que te pide la gente. Buscá a quien tenga un \"!\" arriba.", 18, PAST)
	# Las que siguen, primero
	stories.sort_custom(func(a: StoryData, b: StoryData) -> bool: return b.is_over and not a.is_over)
	for story in stories:
		_add(story.type.title + ("  ·  terminada" if story.is_over else ""), 24, OVER)
		for i in story.notes.size():
			_add(story.notes[i], 18, Color.WHITE if i == story.notes.size() - 1 else PAST)
		_add("", 10, PAST)


func _add(text: String, font_size: int, color: Color) -> void:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	_rows.add_child(label)
