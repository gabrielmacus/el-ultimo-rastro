class_name NotebookView
extends VBoxContainer
## El cuaderno: las palabras de las tribus, lo que está escrito en las ruinas con lo que se entiende hasta ahora, y los dibujos
## que dejaron otros.

const SKETCH_WIDE := 250.0   # píxeles

## Todas las palabras, en este orden.
@export var words: Array[WordType] = []
@export var inscription: InscriptionType

@onready var _words: GridContainer = $Words
@onready var _about: Label = $About
@onready var _writing: WritingView = $Writing
@onready var _sketches: HFlowContainer = $Sketches


func _ready() -> void:
	LanguageModule.set_words.handle(words)
	visibility_changed.connect(refresh)


func refresh() -> void:
	if not is_visible_in_tree():
		return
	for child in _words.get_children():
		child.queue_free()
	for word in words:
		_words.add_child(GlyphView.of(word, 62))
	_about.text = "Escrito en la ruina:" if LanguageModule.has_read_ruins.handle() \
		else "Las palabras se aprenden intercambiando con las tribus y mirando los dibujos de las ruinas."
	if LanguageModule.has_read_ruins.handle():
		_writing.write(inscription.text, words)
	for child in _sketches.get_children():
		child.queue_free()
	for sketch in CluesModule.get_sketches.handle():
		_sketches.add_child(SketchView.page(sketch, SKETCH_WIDE))
