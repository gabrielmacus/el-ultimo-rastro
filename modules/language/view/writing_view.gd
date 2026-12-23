class_name WritingView
extends HFlowContainer
## Un texto con palabras de las tribus entre llaves: lo que ya se entiende va en palabras, y el resto en símbolos.

const SIZE := 19
const GAP := 6


static func of(text: String, words: Array[WordType], color := Color.WHITE) -> WritingView:
	var view := WritingView.new()
	view.add_theme_constant_override("h_separation", GAP)
	view.write(text, words, color)
	return view


func write(text: String, words: Array[WordType], color := Color.WHITE) -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	for piece in text.replace("{", " {").replace("}", "} ").split(" ", false):
		if piece.begins_with("{"):
			var word := _find(piece.trim_prefix("{").trim_suffix("}"), words)
			if LanguageModule.knows_word.handle(word):
				_add_text(word.meaning.display_name.to_lower(), GlyphView.INK)
			else:
				add_child(_small(word))
		else:
			_add_text(piece, color)


func _find(id: String, words: Array[WordType]) -> WordType:
	for word in words:
		if word.id == id:
			return word
	return null


func _small(word: WordType) -> GlyphView:
	var view := GlyphView.of(word, 30)
	view.custom_minimum_size.x = 34
	return view


func _add_text(text: String, color: Color) -> void:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", SIZE)
	label.add_theme_color_override("font_color", color)
	add_child(label)
