class_name StoriesPage
extends ScrollContainer
## La página de las historias, como un diario: lo que pasó en cada una y, resaltado, en qué quedó.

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
		_add("Acá se anota lo que te pide la gente. Buscá a quien tenga una pluma arriba.", &"Label", Ink.FAINT)
	# Las que siguen, primero
	stories.sort_custom(func(a: StoryData, b: StoryData) -> bool: return b.is_over and not a.is_over)
	for story in stories:
		_add(story.type.title + ("  ·  terminada" if story.is_over else ""), &"Title", Ink.PLAIN)
		for i in story.notes.size():
			_add(story.notes[i], &"Label", Ink.RED if i == story.notes.size() - 1 else Ink.FAINT)
		_add("", &"Hint", Ink.FAINT)


func _add(text: String, style: StringName, color: Color) -> void:
	var label := Ink.write(text, style, color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_rows.add_child(label)
