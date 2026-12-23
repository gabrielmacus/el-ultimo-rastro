class_name NotebookView
extends VBoxContainer
## El cuaderno: las palabras de las tribus, y lo que está escrito en las ruinas con lo que se entiende hasta ahora.

## Todas las palabras, en este orden.
@export var words: Array[WordType] = []
@export var inscription: InscriptionType

@onready var _words: GridContainer = $Words
@onready var _about: Label = $About
@onready var _writing: HFlowContainer = $Writing


func _ready() -> void:
	LanguageModule.set_words.handle(words)
	visibility_changed.connect(refresh)


func refresh() -> void:
	if not is_visible_in_tree():
		return
	for child in _words.get_children() + _writing.get_children():
		child.queue_free()
	for word in words:
		_words.add_child(GlyphView.of(word, 62))
	_about.text = "Escrito en la ruina:" if LanguageModule.has_read_ruins.handle() \
		else "Las palabras se aprenden intercambiando con las tribus y mirando los dibujos de las ruinas."
	if LanguageModule.has_read_ruins.handle():
		_write()


# Lo que ya se entiende va en palabras, y el resto en símbolos
func _write() -> void:
	for piece in inscription.text.replace("{", " {").replace("}", "} ").split(" ", false):
		if piece.begins_with("{"):
			var word := _find(piece.trim_prefix("{").trim_suffix("}"))
			if LanguageModule.knows_word.handle(word):
				_add_text(word.meaning.display_name.to_lower(), GlyphView.INK)
			else:
				_writing.add_child(_small(word))
		else:
			_add_text(piece, Color.WHITE)


func _find(id: String) -> WordType:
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
	label.add_theme_font_size_override("font_size", 19)
	label.add_theme_color_override("font_color", color)
	_writing.add_child(label)
